import 'dart:convert';

import 'package:datarunmobile/app/di/injection.dart';
import 'package:datarunmobile/core/auth/auth_manager.dart';
import 'package:datarunmobile/core/sync/stored_form_versions.dart';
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

  /// Cut by the session's end (a logout, a practice day's end, a revoked
  /// session).
  cancelled,

  /// Stopped by the person: the sync's «إيقاف». The drawer says so
  /// («أوقفتَ المزامنة»), apart from a run that failed. Since 6.1.3.
  stopped,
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
  /// its own, so the move does not make the phone look never synced.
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

  /// How many runs started since the last that completed: the wait before
  /// the next automatic run doubles with each (`SyncScheduler.retryWait`).
  /// Since 6.1.3.
  static const String RUNS_SINCE_COMPLETE = 'runs_since_complete';

  /// When each resource last synced (a JSON object of resource names to
  /// milliseconds since the epoch): the status is per resource, so one that
  /// keeps failing does not make the others look old. Since 6.1.3.
  static const String RESOURCES_SYNCED = 'resources_synced';

  /// The resources whose last run did not succeed: the next automatic run
  /// asks only these ([resourcesToRetry]), unless a full one is due. Since
  /// 6.1.3.
  static const String RESOURCES_TO_RETRY = 'resources_to_retry';

  /// The format the session's form versions are stored in
  /// ([StoredFormVersions.format]), recorded by a run in which the step that
  /// stores them succeeded; absent for versions an app up to 6.1.3 stored,
  /// which kept none: format 1.
  static const String FORM_VERSIONS_FORMAT = 'form_versions_format';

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

  /// Records which resources a run [ran] and which of them [succeeded],
  /// among the session's [all]: each one's last sync, those to retry
  /// ([resourcesToRetry]), and, when the forms' step succeeded, the format
  /// their versions are now stored in ([formVersionsBehind]). Returns
  /// whether every one of [all] has synced since its last failure: the
  /// sync is then complete.
  ///
  /// An app before 6.1.3 kept no time per resource ([RESOURCES_SYNCED]),
  /// only its last sync, recorded once every resource had synced: each
  /// resource counts as synced then.
  Future<bool> recordResources({
    required Iterable<String> all,
    required Iterable<String> ran,
    required Set<String> succeeded,
  }) async {
    final session = _activeSession();
    if (session == null) return false;
    final names = all.toSet();
    final now = DateTime.now().millisecondsSinceEpoch;
    final syncedBefore613 =
        _prefs.containsKey(_key(RESOURCES_SYNCED, session.localId))
            ? null
            : getLastSyncTimeMillis();
    final synced = {
      if (syncedBefore613 != null)
        for (final name in names) name: syncedBefore613,
      for (final MapEntry(:key, :value) in _resourcesSynced(session).entries)
        if (names.contains(key)) key: value,
      for (final name in succeeded) name: now,
    };
    final toRetry = {
      ...resourcesToRetry,
      for (final name in ran)
        if (!succeeded.contains(name)) name,
    }
      ..removeAll(succeeded)
      ..retainAll(names);
    await Future.wait([
      _prefs.setString(
          _key(RESOURCES_SYNCED, session.localId), jsonEncode(synced)),
      _prefs.setStringList(
          _key(RESOURCES_TO_RETRY, session.localId), toRetry.toList()),
      if (succeeded.contains(StoredFormVersions.storedBy))
        _prefs.setInt(_key(FORM_VERSIONS_FORMAT, session.localId),
            StoredFormVersions.format),
    ]);
    return toRetry.isEmpty && names.every(synced.containsKey);
  }

  /// Whether the active session's form versions are stored in an older
  /// format than this app's ([FORM_VERSIONS_FORMAT]): they lack what it
  /// reads, so the forms' step is to run again ([resourcesToRetry]). Never
  /// before the session's first sync completes ([isInitialSyncDone]): that
  /// sync runs every resource, and its forms' step, failed, is retried as
  /// any.
  bool get formVersionsBehind {
    final session = _activeSession();
    if (session == null || !isInitialSyncDone) return false;
    final format =
        _prefs.getInt(_key(FORM_VERSIONS_FORMAT, session.localId)) ?? 1;
    return format < StoredFormVersions.format;
  }

  /// Records how the active session's run that started last ended. A
  /// [SyncRunOutcome.complete] run is also its last successful sync, dated
  /// by the resource that synced longest ago ([lastSyncTime]).
  Future<void> recordRunEnd(SyncRunOutcome outcome) async {
    final session = _activeSession();
    if (session == null) return;
    final synced = _resourcesSynced(session).values;
    final completeSince = synced.isEmpty
        ? DateTime.now().millisecondsSinceEpoch
        : synced.reduce((a, b) => a < b ? a : b);
    await Future.wait([
      _prefs.setString(_key(LAST_RUN_OUTCOME, session.localId), outcome.name),
      if (outcome == SyncRunOutcome.complete) ...[
        _prefs.setInt(_key(RUNS_SINCE_COMPLETE, session.localId), 0),
        _prefs.setBool(_key(SYNC_DONE, session.localId), true),
        _prefs.setInt(_key(LAST_SYNC_TIME, session.localId), completeSince),
        _prefs.remove(_choiceKeptUpTo612),
      ],
    ]);
  }

  Map<String, int> _resourcesSynced(UserSession session) {
    final raw = _prefs.getString(_key(RESOURCES_SYNCED, session.localId));
    if (raw == null) return const {};
    try {
      return {
        for (final MapEntry(:key, :value)
            in (jsonDecode(raw) as Map<String, dynamic>).entries)
          if (value is int) key: value,
      };
    } on FormatException {
      return const {};
    }
  }

  /// The resources the active session's next automatic run asks, unless a
  /// full one is due (SyncScheduler.due): those whose last run did not
  /// succeed, and the forms' step while the form versions are stored in an
  /// older format ([formVersionsBehind]). That step fetches them all again,
  /// as a retry of it alone: one request, whose failure waits as any
  /// resource's does, never a full run.
  Set<String> get resourcesToRetry {
    final session = _activeSession();
    if (session == null) return const {};
    return {
      ...?_prefs.getStringList(_key(RESOURCES_TO_RETRY, session.localId)),
      if (formVersionsBehind) StoredFormVersions.storedBy,
    };
  }

  /// When a resource of the active session last synced, whichever: the
  /// phone synced then, even when one resource keeps failing. Before 6.1.3
  /// ([RESOURCES_SYNCED] not kept), the last successful sync.
  DateTime? get latestResourceSync {
    final session = _activeSession();
    if (session == null) return null;
    final synced = _resourcesSynced(session).values;
    if (synced.isEmpty) return lastSyncTime;
    return DateTime.fromMillisecondsSinceEpoch(
        synced.reduce((a, b) => a > b ? a : b));
  }

  /// Records that a sync run of the active session starts now: until it
  /// ends, its outcome is [SyncRunOutcome.started], and it counts among
  /// the [runsSinceComplete] until one completes.
  Future<void> recordAttempt() async {
    final session = _activeSession();
    if (session == null) return;
    await Future.wait([
      _prefs.setInt(_key(LAST_ATTEMPT_TIME, session.localId),
          DateTime.now().millisecondsSinceEpoch),
      _prefs.setInt(
          _key(RUNS_SINCE_COMPLETE, session.localId), runsSinceComplete + 1),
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

  /// How many runs of the active session started since the last that
  /// completed; 0 before any since 6.1.3.
  int get runsSinceComplete {
    final session = _activeSession();
    if (session == null) return 0;
    return _prefs.getInt(_key(RUNS_SINCE_COMPLETE, session.localId)) ?? 0;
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
      _prefs.remove(_key(RESOURCES_SYNCED, localId)),
      _prefs.remove(_key(RESOURCES_TO_RETRY, localId)),
      _prefs.remove(_key(RUNS_SINCE_COMPLETE, localId)),
      _prefs.remove(_key(FORM_VERSIONS_FORMAT, localId)),
    ]);
  }

  /// Since when every resource of the active session has synced: its last
  /// complete run, or the one whose retries completed it.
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
