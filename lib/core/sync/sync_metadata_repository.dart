import 'package:datarunmobile/app/di/injection.dart';
import 'package:datarunmobile/core/auth/auth_manager.dart';
import 'package:datarunmobile/core/user_session/user_session.dart';
import 'package:injectable/injectable.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// How a session's sync run ended, as it records it at its end: [started]
/// until then, so a run the app's end cut off reads as one that did not
/// complete.
enum SyncRunOutcome {
  /// Started and not ended: on now, or cut off.
  started,

  /// Every resource it ran succeeded.
  complete,

  /// Some resources stored what they fetched, others did not.
  partial,

  /// Nothing stored: the server not reached, or every resource failed.
  failed,

  /// Stopped by the sync screen's cancel or the session's end.
  cancelled,
}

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

  /// How the session's last run ended ([SyncRunOutcome]), recorded by the
  /// run itself: whether it completed is never read from two clock stamps,
  /// which a phone clock corrected backwards would misorder. Since 6.1.3.
  static const String LAST_RUN_OUTCOME = 'last_run_outcome';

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

  /// Records how the active session's run that started last ended; a
  /// [SyncRunOutcome.complete] run is also its last successful sync.
  Future<void> recordRunEnd(SyncRunOutcome outcome) async {
    final session = _activeSession();
    if (session == null) return;
    await Future.wait([
      _prefs.setString(_key(LAST_RUN_OUTCOME, session.localId), outcome.name),
      if (outcome == SyncRunOutcome.complete) ...[
        _prefs.setBool(_key(SYNC_DONE, session.localId), true),
        _prefs.setInt(_key(LAST_SYNC_TIME, session.localId),
            DateTime.now().millisecondsSinceEpoch),
        _prefs.remove(_choiceKeptUpTo612),
      ],
    ]);
  }

  /// Records that a sync run of the active session starts now: until it
  /// ends, its outcome is [SyncRunOutcome.started].
  Future<void> recordAttempt() async {
    final session = _activeSession();
    if (session == null) return;
    await Future.wait([
      _prefs.setInt(_key(LAST_ATTEMPT_TIME, session.localId),
          DateTime.now().millisecondsSinceEpoch),
      _prefs.setString(
          _key(LAST_RUN_OUTCOME, session.localId), SyncRunOutcome.started.name),
    ]);
  }

  /// When the active session's last sync run started; none before 6.1.3.
  DateTime? get lastAttemptTime {
    final session = _activeSession();
    if (session == null) return null;
    final millis = _prefs.getInt(_key(LAST_ATTEMPT_TIME, session.localId));
    return millis == null ? null : DateTime.fromMillisecondsSinceEpoch(millis);
  }

  /// How the active session's last run ended, as it recorded it; null
  /// before any run since 6.1.3.
  SyncRunOutcome? get lastRunOutcome {
    final session = _activeSession();
    if (session == null) return null;
    final name = _prefs.getString(_key(LAST_RUN_OUTCOME, session.localId));
    for (final outcome in SyncRunOutcome.values) {
      if (outcome.name == name) return outcome;
    }
    return null;
  }

  /// Whether the session's last sync run completed: false when it failed,
  /// was cancelled, or was cut off, or while it runs. True before any run,
  /// and for a sync recorded before 6.1.3, which kept no outcome.
  bool get lastRunCompleted =>
      (lastRunOutcome ?? SyncRunOutcome.complete) == SyncRunOutcome.complete;

  /// Forgets a session's sync state, so the app keeps syncing it on start until
  /// a sync completes. A new practice session begins this way: what an earlier
  /// practice day recorded says nothing about the data this one will download.
  Future<void> clearSession(String localId) async {
    await Future.wait([
      _prefs.remove(_key(SYNC_DONE, localId)),
      _prefs.remove(_key(LAST_SYNC_TIME, localId)),
      _prefs.remove(_key(LAST_ATTEMPT_TIME, localId)),
      _prefs.remove(_key(LAST_RUN_OUTCOME, localId)),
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
