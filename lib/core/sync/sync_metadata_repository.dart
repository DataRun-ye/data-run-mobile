import 'package:datarunmobile/app/di/injection.dart';
import 'package:datarunmobile/core/auth/auth_manager.dart';
import 'package:datarunmobile/core/user_session/user_session.dart';
import 'package:injectable/injectable.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Whether a session's first sync is done and when its last sync ran.
///
/// Both describe one session's local data, so they are kept per session
/// ([UserSession.localId]): a practice session and the real session of the same
/// account each keep their own, as do two accounts on one phone. The interval
/// between syncs is the server's (`AppSettings.syncIntervalHours`).
@injectable
class SyncMetadataRepository {
  SyncMetadataRepository(this._prefs) : _activeSession = _currentSession;

  /// For tests: reads the active session from [activeSession].
  SyncMetadataRepository.forSession(this._prefs, this._activeSession);

  /// Keys of the per-session values are these names plus ':' and the session's
  /// [UserSession.localId]. Up to 6.1.0 the values were kept once per phone
  /// under the bare names; a real session still reads those until it records
  /// its own, so updating the app does not force a sync.
  static const String LAST_SYNC_TIME = 'last_sync_time';
  static const String SYNC_DONE = 'sync_done';

  /// When the session's last sync run started, whatever became of it: a
  /// run that did not complete waits `SyncScheduler.retryGap` before the
  /// next automatic one. Kept per session only (since 6.1.3).
  static const String LAST_ATTEMPT_TIME = 'last_attempt_time';

  /// The interval the Settings screen's dropdown kept up to 6.1.2; nothing
  /// reads it since 6.1.3, and a successful sync forgets it.
  static const String _choiceKeptUpTo612 = 'sync_interval';

  final SharedPreferences _prefs;
  final UserSession? Function() _activeSession;

  static UserSession? _currentSession() =>
      appLocator.isRegistered<AuthManager>()
          ? appLocator<AuthManager>().activeUserSession
          : null;

  static String _key(String name, String localId) => '$name:$localId';

  /// Records a completed sync for the active session.
  Future<void> recordSuccessfulSync() async {
    final session = _activeSession();
    if (session == null) return;
    await Future.wait([
      _prefs.setBool(_key(SYNC_DONE, session.localId), true),
      _prefs.setInt(_key(LAST_SYNC_TIME, session.localId),
          DateTime.now().millisecondsSinceEpoch),
      _prefs.remove(_choiceKeptUpTo612),
    ]);
  }

  /// Records that a sync run of the active session starts now.
  Future<void> recordAttempt() async {
    final session = _activeSession();
    if (session == null) return;
    await _prefs.setInt(_key(LAST_ATTEMPT_TIME, session.localId),
        DateTime.now().millisecondsSinceEpoch);
  }

  /// When the active session's last sync run started; none before 6.1.3.
  DateTime? get lastAttemptTime {
    final session = _activeSession();
    if (session == null) return null;
    final millis = _prefs.getInt(_key(LAST_ATTEMPT_TIME, session.localId));
    return millis == null ? null : DateTime.fromMillisecondsSinceEpoch(millis);
  }

  /// Whether the session's last sync run completed: false when one started
  /// after the last that completed (it failed, was cancelled, or was cut
  /// off, or it runs now). True before any run, and for a sync recorded
  /// before 6.1.3, which kept no start.
  bool get lastRunCompleted {
    final attempt = lastAttemptTime;
    if (attempt == null) return true;
    final completed = lastSyncTime;
    return completed != null && !completed.isBefore(attempt);
  }

  /// Forgets a session's sync state, so the app keeps syncing it on start until
  /// a sync completes. A new practice session begins this way: what an earlier
  /// practice day recorded says nothing about the data this one will download.
  Future<void> clearSession(String localId) async {
    await Future.wait([
      _prefs.remove(_key(SYNC_DONE, localId)),
      _prefs.remove(_key(LAST_SYNC_TIME, localId)),
      _prefs.remove(_key(LAST_ATTEMPT_TIME, localId)),
    ]);
  }

  DateTime? get lastSyncTime {
    final millis = getLastSyncTimeMillis();
    return millis == null ? null : DateTime.fromMillisecondsSinceEpoch(millis);
  }

  int? getLastSyncTimeMillis() {
    final session = _activeSession();
    if (session == null) return null;
    return _prefs.getInt(_key(LAST_SYNC_TIME, session.localId)) ??
        (session.practice ? null : _prefs.getInt(LAST_SYNC_TIME));
  }

  bool get isInitialSyncDone {
    final session = _activeSession();
    if (session == null) return false;
    return _prefs.getBool(_key(SYNC_DONE, session.localId)) ??
        (!session.practice && (_prefs.getBool(SYNC_DONE) ?? false));
  }
}
