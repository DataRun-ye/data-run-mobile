import 'dart:convert';

import 'package:datarunmobile/app/di/injection.dart';
import 'package:datarunmobile/core/auth/auth_manager.dart';
import 'package:datarunmobile/core/exception/http_errors.dart';
import 'package:datarunmobile/core/http/http_client.dart';
import 'package:datarunmobile/core/logging/new_app_logging.dart';
import 'package:datarunmobile/core/user_session/user_session.dart';
import 'package:injectable/injectable.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// What an activity opens on ([AppSettings.home]).
enum HomeLayout {
  /// The activity's forms: the home.
  forms,

  /// The activity's place list, opened over the home, as the app opened an
  /// activity before 6.1.3.
  places,
}

/// The settings the server names for the app, each typed, with a default
/// built into the app: what the app does when the server names none, names
/// a value the app cannot use, or cannot be reached. The contract is in
/// `docs/agent-context/03-config-fetching.md` ("Server-Named Settings").
///
/// A setting comes with its feature: none is read before the feature it
/// switches exists on the phone.
class AppSettings {
  const AppSettings({
    this.moveSplit = true,
    this.startConfirmation = true,
    this.home = HomeLayout.forms,
    this.syncIntervalHours = 24,
    this.share = true,
    this.backgroundSync = true,
  });

  /// Reads the server's object: each known name in its own type, anything
  /// else its default; a name the app does not know is ignored.
  factory AppSettings.fromJson(Map<String, dynamic> json) {
    bool? flag(String name) =>
        switch (json[name]) { bool value => value, _ => null };
    final hours = switch (json['syncIntervalHours']) {
      int value => value,
      double value when value == value.truncateToDouble() => value.toInt(),
      _ => null,
    };
    return AppSettings(
      moveSplit: flag('moveSplit') ?? defaults.moveSplit,
      startConfirmation:
          flag('startConfirmation') ?? defaults.startConfirmation,
      home: switch (json['home']) {
        'forms' => HomeLayout.forms,
        'places' => HomeLayout.places,
        _ => defaults.home,
      },
      syncIntervalHours: hours != null &&
              hours >= minSyncIntervalHours &&
              hours <= maxSyncIntervalHours
          ? hours
          : defaults.syncIntervalHours,
      share: flag('share') ?? defaults.share,
      backgroundSync: flag('backgroundSync') ?? defaults.backgroundSync,
    );
  }

  /// The settings when the server named none.
  static const defaults = AppSettings();

  static const minSyncIntervalHours = 1;
  static const maxSyncIntervalHours = 720;

  /// Off hides a record's move and split.
  final bool moveSplit;

  /// Off makes a new record without the question that confirms its place.
  final bool startConfirmation;

  /// What an activity opens on.
  final HomeLayout home;

  /// The time after a sync when the next one is due, in hours: 1 to 720.
  final int syncIntervalHours;

  Duration get syncInterval => Duration(hours: syncIntervalHours);

  /// Off hides «مشاركة»: the summary's and the records table's.
  final bool share;

  /// On, a sync due at start, or when the app returns from the
  /// background, runs behind the screens. Off, a sync due at start opens
  /// the sync screen and blocks, and none starts by itself otherwise;
  /// unlike 6.1.2, a run that did not complete is not due again before its
  /// wait (`SyncScheduler.retryWait`), so a failing sync does not block
  /// every start. The session's first sync not done blocks at start
  /// (online) either way; on, it also runs behind the screens when the app
  /// returns once its wait has passed.
  final bool backgroundSync;
}

/// The settings features read, at once: the active session's stored
/// settings ([AppSettingsStore.current]), or the defaults where no store is
/// registered.
AppSettings get appSettings => appLocator.isRegistered<AppSettingsStore>()
    ? appLocator<AppSettingsStore>().current
    : AppSettings.defaults;

/// The server's last answer for the active session, kept on the phone and
/// read without waiting.
///
/// Kept per session ([UserSession.localId]), as the sync's own record is: the
/// server answers for the account it is asked as, and a practice session
/// keeps its own.
@injectable
class AppSettingsStore {
  AppSettingsStore(this._prefs) : _activeSession = _currentSession;

  /// For tests: reads the active session from [activeSession].
  AppSettingsStore.forSession(this._prefs, this._activeSession);

  /// Keyed by this name, ':' and the session's [UserSession.localId].
  static const String key = 'app_settings';

  final SharedPreferences _prefs;
  final UserSession? Function() _activeSession;

  static UserSession? _currentSession() =>
      appLocator.isRegistered<AuthManager>()
          ? appLocator<AuthManager>().activeUserSession
          : null;

  /// The settings of the server's last answer; the defaults before any.
  AppSettings get current {
    final session = _activeSession();
    final stored =
        session == null ? null : _prefs.getString('$key:${session.localId}');
    if (stored == null) return AppSettings.defaults;
    try {
      return switch (jsonDecode(stored)) {
        Map<String, dynamic> answer => AppSettings.fromJson(answer),
        _ => AppSettings.defaults,
      };
    } on FormatException {
      return AppSettings.defaults;
    }
  }

  /// Keeps [answer], the server's whole object, for the active session,
  /// name by name: a value JSON cannot hold (a number too large, read as
  /// infinity) leaves out its own name only, which then reads as its
  /// default; the others are kept.
  Future<void> keep(Map<String, dynamic> answer) async {
    final session = _activeSession();
    if (session == null) return;
    final kept = <String, dynamic>{};
    for (final MapEntry(key: name, :value) in answer.entries) {
      try {
        jsonEncode(value);
        kept[name] = value;
      } on JsonUnsupportedObjectError {
        logInfo('App settings: $name cannot be kept; it reads as its default');
      }
    }
    await _prefs.setString('$key:${session.localId}', jsonEncode(kept));
  }
}

/// Reads the server's settings (`GET /api/v1/appSettings`) and keeps them.
@injectable
class AppSettingsReader {
  AppSettingsReader(this._client, this._store);

  static const String resourceName = 'appSettings';

  final HttpClient<dynamic> _client;
  final AppSettingsStore _store;

  /// Asks the server for its settings and keeps an answer that is a JSON
  /// object. Any error, a 404 included (servers before the route answer
  /// 404), and any other answer keep the settings as they were: the last
  /// answer kept, or the defaults.
  ///
  /// Throws only what stops a sync run wherever it is found, the read
  /// being the run's first request: a revoked session
  /// ([RevokeTokenException]) and a server not reached
  /// ([isConnectionFailure]: no connection, a timeout).
  Future<void> refresh() async {
    try {
      final response =
          await _client.request(resourceName: resourceName, method: 'get');
      final answer = response.data;
      if (answer is Map) {
        await _store.keep(Map<String, dynamic>.from(answer));
      } else {
        logInfo('App settings: the answer is not an object; kept as they were');
      }
    } on RevokeTokenException {
      rethrow;
    } catch (error) {
      if (isConnectionFailure(error)) rethrow;
      logInfo('App settings not read; kept as they were', source: error);
    }
  }
}
