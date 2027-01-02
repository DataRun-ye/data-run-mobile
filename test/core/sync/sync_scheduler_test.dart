import 'package:datarunmobile/core/auth/session_operation_tracker.dart';
import 'package:datarunmobile/core/network/reactive_connectivity_service.dart';
import 'package:datarunmobile/core/settings/app_settings.dart';
import 'package:datarunmobile/core/sync/stored_form_versions.dart';
import 'package:datarunmobile/core/sync/sync_metadata_repository.dart';
import 'package:datarunmobile/core/sync/model/sync_config.dart';
import 'package:datarunmobile/core/sync/model/sync_progress_event.dart';
import 'package:datarunmobile/core/sync/sync_logger.dart';
import 'package:datarunmobile/core/sync/sync_scheduler.dart';
import 'package:datarunmobile/core/sync_manager/sync_manager.dart';
import 'package:datarunmobile/datasource/abstract_datasource.dart';
import 'package:drift/drift.dart' show Insertable;
import 'package:datarunmobile/core/user_session/user_session.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// When a sync is due: the server's `syncIntervalHours` (24 by default)
/// since the last successful sync, and an hour since the last run started,
/// so a run that did not complete is not tried again at once. The phone
/// has no interval of its own.
void main() {
  const session = UserSession(
    id: 'user-1',
    username: 'field-user',
    userTeamsUIDs: [],
  );

  late SharedPreferences prefs;

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    prefs = await SharedPreferences.getInstance();
  });

  /// A sync this app ran [ago]: the form versions stored in its format.
  Future<void> lastSyncedAgo(Duration ago) => Future.wait([
        prefs.setBool('${SyncMetadataRepository.SYNC_DONE}:field-user', true),
        prefs.setInt('${SyncMetadataRepository.LAST_SYNC_TIME}:field-user',
            DateTime.now().subtract(ago).millisecondsSinceEpoch),
        prefs.setInt(
            '${SyncMetadataRepository.FORM_VERSIONS_FORMAT}:field-user',
            StoredFormVersions.format),
      ]);

  SyncScheduler scheduler({bool online = true}) => SyncScheduler(
        metadataRepo: SyncMetadataRepository.forSession(prefs, () => session),
        connectivity: _Connectivity(online),
        settings: AppSettingsStore.forSession(prefs, () => session),
      );

  test('a day after the last sync, a sync is due by default', () async {
    await lastSyncedAgo(const Duration(hours: 25));
    expect(await scheduler().shouldSync(), isTrue);

    await lastSyncedAgo(const Duration(hours: 23));
    expect(await scheduler().shouldSync(), isFalse);
  });

  test('the server\'s interval decides, never a choice kept on the phone',
      () async {
    // What the Settings screen's dropdown kept before 6.1.3: 15 days.
    await prefs.setInt('sync_interval', 15 * 24 * 60 * 60 * 1000);
    await AppSettingsStore.forSession(prefs, () => session)
        .keep({'syncIntervalHours': 6});

    await lastSyncedAgo(const Duration(hours: 7));
    expect(await scheduler().shouldSync(), isTrue);

    await lastSyncedAgo(const Duration(hours: 5));
    expect(await scheduler().shouldSync(), isFalse);
  });

  test('a successful sync forgets the interval the phone kept up to 6.1.2',
      () async {
    await prefs.setInt('sync_interval', 15 * 24 * 60 * 60 * 1000);

    await SyncMetadataRepository.forSession(prefs, () => session)
        .recordRunEnd(SyncRunOutcome.complete);

    expect(prefs.containsKey('sync_interval'), isFalse);
  });

  Future<void> lastAttemptAgo(Duration ago) => prefs.setInt(
      '${SyncMetadataRepository.LAST_ATTEMPT_TIME}:field-user',
      DateTime.now().subtract(ago).millisecondsSinceEpoch);

  test(
      'a run that did not complete (failed, or cut off) waits an hour before '
      'the next automatic one', () async {
    var asked = 0;
    final sync = SyncManager(
      operationTracker: SessionOperationTracker(),
      settings: _NoSettings(),
      metadata: SyncMetadataRepository.forSession(prefs, () => session),
      resources: [_Failing(() => asked++)],
    );
    addTearDown(sync.onDispose);
    await lastSyncedAgo(const Duration(hours: 25));

    expect(await scheduler().startIfDue(sync), isTrue);
    await _settle(sync);
    expect(asked, 1);
    expect(sync.globalState.overallState, SyncProgressState.FAILED);

    expect(await scheduler().startIfDue(sync), isFalse,
        reason: 'it failed a moment ago');
    await lastAttemptAgo(const Duration(minutes: 59));
    expect(await scheduler().startIfDue(sync), isFalse);
    await lastAttemptAgo(const Duration(minutes: 61));
    expect(await scheduler().startIfDue(sync), isTrue);
    await _settle(sync);
    expect(asked, 2);
  });

  test(
      'the session\'s first sync blocks at start whatever the last attempt; '
      'behind the screens it waits the hour too', () async {
    await lastAttemptAgo(const Duration(minutes: 10));

    expect(await scheduler().shouldSync(), isTrue,
        reason: 'the phone has nothing to work with yet');
    expect(scheduler().isDue, isFalse);
  });

  test('a practice login forgets the last attempt of its session', () async {
    final practice = session.asPractice(DateTime.now());
    final metadata = SyncMetadataRepository.forSession(prefs, () => practice);
    await metadata.recordAttempt();
    expect(metadata.lastAttemptTime, isNotNull);

    await metadata.clearSession(practice.localId);

    expect(metadata.lastAttemptTime, isNull);
  });

  Future<void> lastSyncedIn(Duration ahead) => Future.wait([
        prefs.setBool('${SyncMetadataRepository.SYNC_DONE}:field-user', true),
        prefs.setInt('${SyncMetadataRepository.LAST_SYNC_TIME}:field-user',
            DateTime.now().add(ahead).millisecondsSinceEpoch),
      ]);

  test(
      'a last success dated in the future (the phone\'s clock was ahead, and '
      'is corrected) makes a sync due at once', () async {
    for (final ahead in const [
      Duration(hours: 12),
      Duration(days: 30),
      Duration(days: 365),
    ]) {
      await lastSyncedIn(ahead);
      expect(scheduler().isDue, isTrue, reason: '$ahead ahead');
    }
  });

  test(
      'a run that fails after the clock is corrected backwards says it did '
      'not complete: its outcome is recorded, not read from two clock '
      'stamps', () async {
    await lastSyncedIn(const Duration(days: 30));
    final metadata = SyncMetadataRepository.forSession(prefs, () => session);
    final sync = SyncManager(
      operationTracker: SessionOperationTracker(),
      settings: _NoSettings(),
      metadata: metadata,
      resources: [_Failing(() {})],
    );
    addTearDown(sync.onDispose);

    await sync.syncAll();

    expect(sync.globalState.overallState, SyncProgressState.FAILED);
    expect(metadata.lastRunCompleted, isFalse);
  });

  /// The session's sync over two resources: `projects` succeeds;
  /// `referenceEntries` fails while [listsFail] says so. Each sync is a
  /// new one, as after the app's restart: what it knows comes from the
  /// phone's records.
  late List<String> asked;
  var listsFail = true;
  SyncManager twoResources() {
    final sync = SyncManager(
      operationTracker: SessionOperationTracker(),
      settings: _NoSettings(),
      metadata: SyncMetadataRepository.forSession(prefs, () => session),
      resources: [
        _Scripted('projects', () => asked.add('projects'), fails: () => false),
        _Scripted('referenceEntries', () => asked.add('referenceEntries'),
            fails: () => listsFail),
      ],
    );
    addTearDown(sync.onDispose);
    return sync;
  }

  Future<void> trigger() async {
    final sync = twoResources();
    if (await scheduler().startIfDue(sync)) await _settle(sync);
  }

  test(
      'after a partial run, the next automatic one asks only the resources '
      'that failed, even after the app restarts', () async {
    asked = [];
    listsFail = true;
    // A complete run two hours ago; a sync from the sync screen now, whose
    // lists fail.
    await lastSyncedAgo(const Duration(hours: 2));
    await twoResources().syncAll();
    expect(asked, ['projects', 'referenceEntries']);

    asked.clear();
    listsFail = false;
    await lastAttemptAgo(const Duration(minutes: 61));
    await trigger();

    expect(asked, ['referenceEntries']);
    final metadata = SyncMetadataRepository.forSession(prefs, () => session);
    expect(metadata.lastRunCompleted, isTrue,
        reason: 'every resource has synced since the last complete run');
    expect(DateTime.now().difference(metadata.lastSyncTime!),
        lessThan(const Duration(minutes: 1)));
  });

  test(
      'after a partial run, a full run once the server\'s interval has '
      'passed since every resource last synced', () async {
    asked = [];
    listsFail = true;
    await lastSyncedAgo(const Duration(hours: 25));
    await trigger();
    asked.clear();
    // The interval has passed since the last complete run (25 h ago); the
    // failed resource is not all that is old.
    await lastAttemptAgo(const Duration(minutes: 61));
    await trigger();

    expect(asked, ['projects', 'referenceEntries']);
  });

  test(
      'one resource that keeps failing never makes the phone look never '
      'synced: the last sync is when the others last synced', () async {
    asked = [];
    listsFail = true;
    await lastSyncedAgo(const Duration(days: 5));
    await trigger();

    final metadata = SyncMetadataRepository.forSession(prefs, () => session);
    expect(metadata.lastRunCompleted, isFalse);
    expect(DateTime.now().difference(metadata.lastSyncTime!).inDays, 5,
        reason: 'the last run in which every resource synced');
    expect(DateTime.now().difference(metadata.latestResourceSync!),
        lessThan(const Duration(minutes: 1)),
        reason: 'projects synced just now');
  });

  test(
      'the wait between automatic runs that do not complete doubles: 1, 2, '
      '4, 8 hours, at most the server\'s interval; a complete run starts it '
      'again at an hour', () async {
    var asked = 0;
    var fails = true;
    SyncManager failing() {
      final sync = SyncManager(
        operationTracker: SessionOperationTracker(),
        settings: _NoSettings(),
        metadata: SyncMetadataRepository.forSession(prefs, () => session),
        resources: [
          _Scripted('projects', () => asked++, fails: () => fails),
        ],
      );
      addTearDown(sync.onDispose);
      return sync;
    }

    Future<bool> triggerAfter(Duration sinceLastRun) async {
      await lastAttemptAgo(sinceLastRun);
      final sync = failing();
      final started = await scheduler().startIfDue(sync);
      if (started) await _settle(sync);
      return started;
    }

    await AppSettingsStore.forSession(prefs, () => session)
        .keep({'syncIntervalHours': 6});
    await lastSyncedAgo(const Duration(hours: 7));
    final first = failing();
    expect(await scheduler().startIfDue(first), isTrue);
    await _settle(first);
    expect(asked, 1, reason: 'the first failure');

    for (final (wait, after) in const [
      (Duration(hours: 1), 'one failure'),
      (Duration(hours: 2), 'two failures'),
      (Duration(hours: 4), 'three failures'),
      (Duration(hours: 6), 'four failures: 8 hours, capped at the interval'),
      (Duration(hours: 6), 'five failures'),
    ]) {
      expect(await triggerAfter(wait - const Duration(minutes: 1)), isFalse,
          reason: 'not before $wait after $after');
      expect(await triggerAfter(wait + const Duration(minutes: 1)), isTrue,
          reason: '$wait after $after');
    }
    expect(asked, 6);

    fails = false;
    expect(await triggerAfter(const Duration(hours: 7)), isTrue);
    fails = true;
    await lastSyncedAgo(const Duration(hours: 7));
    expect(await triggerAfter(const Duration(hours: 1, minutes: 1)), isTrue,
        reason: 'the first failure since a complete run');
    expect(await triggerAfter(const Duration(hours: 1, minutes: 1)), isTrue,
        reason: 'one failure since a complete run: an hour');
    expect(await triggerAfter(const Duration(hours: 1, minutes: 1)), isFalse,
        reason: 'two failures: two hours');
  });

  test(
      'a due sync that starts nothing reports no start: a resource to retry '
      'that this app\'s sync does not hold, or the session ending', () async {
    asked = [];
    listsFail = false;
    await lastSyncedAgo(const Duration(hours: 2));
    // A resource an earlier app recorded to retry, which this app's sync
    // does not run.
    await prefs.setStringList(
        '${SyncMetadataRepository.RESOURCES_TO_RETRY}:field-user', ['gone']);
    expect(scheduler().due, DueSync.failed);
    final sync = twoResources();
    expect(await scheduler().startIfDue(sync), isFalse);
    expect(sync.isRunning, isFalse);

    await lastSyncedAgo(const Duration(hours: 25));
    expect(scheduler().due, DueSync.all);
    final tracker = SessionOperationTracker();
    await tracker.stopAndWaitForIdle();
    final ending = SyncManager(
      operationTracker: tracker,
      settings: _NoSettings(),
      metadata: SyncMetadataRepository.forSession(prefs, () => session),
      resources: [
        _Scripted('projects', () => asked.add('projects'), fails: () => false),
      ],
    );
    addTearDown(ending.onDispose);
    expect(await scheduler().startIfDue(ending), isFalse);
    expect(asked, isEmpty);
  });

  test('offline, nothing is due; before the first sync, one is', () async {
    await lastSyncedAgo(const Duration(days: 3));
    expect(await scheduler(online: false).shouldSync(), isFalse);

    await prefs.clear();
    expect(await scheduler().shouldSync(), isTrue);
  });

  group('form versions an app up to 6.1.3 stored, without scan', () {
    /// A sync an app up to 6.1.3 ran [ago]: it kept no format.
    Future<void> syncedByOlderApp(Duration ago) async {
      await lastSyncedAgo(ago);
      await prefs
          .remove('${SyncMetadataRepository.FORM_VERSIONS_FORMAT}:field-user');
    }

    const forms = StoredFormVersions.storedBy;
    var formsFail = false;
    SyncMetadataRepository metadata() =>
        SyncMetadataRepository.forSession(prefs, () => session);

    /// A sync started behind the screens, if one is due, over the forms
    /// (failing while [formsFail] says so) and the place lists; a new
    /// sync each time, as after the app's restart.
    Future<bool> trigger() async {
      final sync = SyncManager(
        operationTracker: SessionOperationTracker(),
        settings: _NoSettings(),
        metadata: metadata(),
        resources: [
          _Scripted(forms, () => asked.add(forms), fails: () => formsFail),
          _Scripted('referenceEntries', () => asked.add('referenceEntries'),
              fails: () => false),
        ],
      );
      addTearDown(sync.onDispose);
      final started = await scheduler().startIfDue(sync);
      if (started) await _settle(sync);
      return started;
    }

    setUp(() {
      asked = [];
      formsFail = false;
    });

    for (final (phone, timesKept) in [
      ('synced by 6.1.3, which kept each resource\'s time', true),
      ('synced before 6.1.3, which kept none', false),
    ]) {
      test(
          'make a run of the forms alone due, though the last sync was '
          'recent: one request ($phone)', () async {
        await syncedByOlderApp(const Duration(hours: 2));
        if (timesKept) {
          final twoHoursAgo = DateTime.now()
              .subtract(const Duration(hours: 2))
              .millisecondsSinceEpoch;
          await prefs.setString(
              '${SyncMetadataRepository.RESOURCES_SYNCED}:field-user',
              '{"$forms": $twoHoursAgo, "referenceEntries": $twoHoursAgo}');
        }
        expect(scheduler().due, DueSync.failed);
        expect(await scheduler().shouldSync(), isTrue);

        expect(await trigger(), isTrue);

        expect(asked, [forms], reason: 'the place lists are not asked again');
        expect(metadata().formVersionsBehind, isFalse);
        expect(metadata().lastRunCompleted, isTrue,
            reason: 'every other resource synced at the last sync');
        expect(DateTime.now().difference(metadata().lastSyncTime!).inHours, 2,
            reason: 'the next full sync is counted from the last one');
        expect(scheduler().due, isNull);
      });
    }

    test(
        'before the session\'s first sync, which stores them, none are behind: '
        'every resource is due', () async {
      expect(scheduler().due, DueSync.all);
      expect(await trigger(), isTrue);
      expect(asked, [forms, 'referenceEntries']);
    });

    test(
        'once the session\'s first sync completes after the update, the '
        'same session\'s sync asks the forms at its next retry: no restart '
        'needed', () async {
      // 6.1.3's first sync of the session, not complete: the forms stored
      // in its format, the place lists to retry.
      final twoHoursAgo = DateTime.now().subtract(const Duration(hours: 2));
      await Future.wait([
        prefs.setString('${SyncMetadataRepository.RESOURCES_SYNCED}:field-user',
            '{"$forms": ${twoHoursAgo.millisecondsSinceEpoch}}'),
        prefs.setStringList(
            '${SyncMetadataRepository.RESOURCES_TO_RETRY}:field-user',
            ['referenceEntries']),
        prefs.setString('${SyncMetadataRepository.LAST_RUN_OUTCOME}:field-user',
            SyncRunOutcome.partial.name),
        prefs.setInt(
            '${SyncMetadataRepository.RUNS_SINCE_COMPLETE}:field-user', 1),
      ]);
      await lastAttemptAgo(const Duration(hours: 2));
      final sync = SyncManager(
        operationTracker: SessionOperationTracker(),
        settings: _NoSettings(),
        metadata: metadata(),
        resources: [
          _Scripted(forms, () => asked.add(forms), fails: () => false),
          _Scripted('referenceEntries', () => asked.add('referenceEntries'),
              fails: () => false),
        ],
      );
      addTearDown(sync.onDispose);

      expect(await scheduler().startIfDue(sync), isTrue);
      await _settle(sync);
      expect(asked, ['referenceEntries']);
      expect(metadata().isInitialSyncDone, isTrue);
      expect(metadata().formVersionsBehind, isTrue,
          reason: 'behind once the first sync is done');

      asked.clear();
      await lastAttemptAgo(const Duration(minutes: 61));
      expect(scheduler().due, DueSync.failed);
      expect(await scheduler().startIfDue(sync), isTrue);
      await _settle(sync);
      expect(asked, [forms]);
      expect(metadata().formVersionsBehind, isFalse);
      expect(scheduler().due, isNull);
    });

    test('wait the hour after a run that started, as any due sync does',
        () async {
      await syncedByOlderApp(const Duration(hours: 2));
      await lastAttemptAgo(const Duration(minutes: 10));
      expect(scheduler().due, isNull);
      await lastAttemptAgo(const Duration(minutes: 61));
      expect(scheduler().due, DueSync.failed);
    });

    test(
        'while the forms\' step keeps failing, each retry asks the forms '
        'alone, the wait doubling as for any resource', () async {
      formsFail = true;
      await syncedByOlderApp(const Duration(hours: 2));
      expect(await trigger(), isTrue);
      expect(asked, [forms]);
      expect(metadata().formVersionsBehind, isTrue,
          reason: 'recorded only by a forms\' step that succeeded');

      for (final (wait, after) in const [
        (Duration(hours: 1), 'one failure'),
        (Duration(hours: 2), 'two failures'),
        (Duration(hours: 4), 'three failures'),
      ]) {
        asked.clear();
        await lastAttemptAgo(wait - const Duration(minutes: 1));
        expect(await trigger(), isFalse, reason: 'not before $wait: $after');
        await lastAttemptAgo(wait + const Duration(minutes: 1));
        expect(await trigger(), isTrue, reason: '$wait: $after');
        expect(asked, [forms], reason: 'after $after');
      }

      formsFail = false;
      asked.clear();
      await lastAttemptAgo(const Duration(hours: 9));
      expect(await trigger(), isTrue);
      expect(asked, [forms]);
      expect(metadata().formVersionsBehind, isFalse);
      expect(scheduler().due, isNull);
    });

    test(
        'once the server\'s interval has passed, a full run is due, the forms '
        'in it', () async {
      await syncedByOlderApp(const Duration(hours: 25));
      expect(scheduler().due, DueSync.all);
      expect(await trigger(), isTrue);
      expect(asked, [forms, 'referenceEntries']);
      expect(metadata().formVersionsBehind, isFalse);
    });

    test('once the forms\' step stored them again, nothing more is due',
        () async {
      await syncedByOlderApp(const Duration(hours: 2));
      await metadata().recordResources(
        all: const [forms],
        ran: const [forms],
        succeeded: const {forms},
      );
      expect(scheduler().due, isNull);
    });
  });
}

class _Connectivity implements ConnectivityService {
  _Connectivity(this.online);

  final bool online;

  @override
  Future<bool> get isOnline async => online;

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

/// Lets a run that started behind the screens end.
Future<void> _settle(SyncManager sync) async {
  for (var turn = 0; turn < 50 && sync.isRunning; turn++) {
    await Future<void>.delayed(Duration.zero);
  }
  expect(sync.isRunning, isFalse);
}

/// A resource that fails while [fails] says so.
class _Scripted extends AbstractDatasource<dynamic> {
  _Scripted(this.resourceName, this.onAsked, {required this.fails});

  @override
  final String resourceName;
  final void Function() onAsked;
  final bool Function() fails;

  @override
  Future<List<Insertable<dynamic>>> syncWithRemote({
    SyncConfig? options,
    ProgressCallback? progressCallback,
    bool Function()? isCancelled,
  }) async {
    onAsked();
    progressCallback?.call(SyncProgressEvent(
      resourceName: resourceName,
      syncProgressState:
          fails() ? SyncProgressState.FAILED : SyncProgressState.SUCCEEDED,
      message: fails() ? 'server error' : 'saved',
      percentage: 100,
      completed: true,
    ));
    return const [];
  }
}

/// A resource whose every fetch fails.
class _Failing extends AbstractDatasource<dynamic> {
  _Failing(this.onAsked);

  final void Function() onAsked;

  @override
  String get resourceName => 'projects';

  @override
  Future<List<Insertable<dynamic>>> syncWithRemote({
    SyncConfig? options,
    ProgressCallback? progressCallback,
    bool Function()? isCancelled,
  }) async {
    onAsked();
    progressCallback?.call(const SyncProgressEvent(
      resourceName: 'projects',
      syncProgressState: SyncProgressState.FAILED,
      message: 'server error',
      percentage: 100,
      completed: true,
    ));
    return const [];
  }
}

class _NoSettings implements AppSettingsReader {
  @override
  Future<void> refresh() async {}

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}
