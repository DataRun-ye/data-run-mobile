import 'dart:async';

import 'package:datarunmobile/app/di/injection.dart';
import 'package:datarunmobile/core/auth/session_operation_tracker.dart';
import 'package:datarunmobile/core/http/http_client.dart';
import 'package:datarunmobile/core/sync/model/sync_progress_event.dart';
import 'package:datarunmobile/core/settings/app_settings.dart';
import 'package:datarunmobile/core/sync/sync_metadata_repository.dart';
import 'package:datarunmobile/core/sync_manager/sync_manager.dart';
import 'package:datarunmobile/database/app_database.dart';
import 'package:datarunmobile/data/reference_entry_repository.dart';
import 'package:datarunmobile/datasource/remote_data_sources/reference_entry_datasource.dart';
import 'package:datarunmobile/database/shared/submission_status.dart';
import 'package:datarunmobile/features/form_submission/application/form_scope.dart';
import 'package:datarunmobile/features/form_submission/application/reference_field_service.dart';
import 'package:dio/dio.dart';
import 'package:drift/drift.dart' show Value;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  late AppDatabase database;

  setUp(() {
    database = AppDatabase(
      executor: NativeDatabase.memory(),
      userId: 'reference-sync-test-user',
    );
  });

  tearDown(() => database.close());

  test('fetches fixed pages and persists each page without one full list',
      () async {
    final client = _FakeReferenceHttpClient(
      responseForPage: (page) => _pageResponse(
        page: page,
        totalPages: 3,
        itemCount: page < 2 ? 500 : 250,
      ),
    );
    final datasource = _datasource(database, client);

    final returned = await datasource.syncWithRemote();

    expect(returned, isEmpty);
    expect(client.requestedPages, [0, 1, 2]);
    expect(
      client.requestedResources,
      everyElement(contains('size=500')),
    );
    expect(
      await database.select(database.referenceEntries).get(),
      hasLength(1250),
    );
  });

  test('a village whose list fails part way keeps its copy as it was',
      () async {
    await _seedEntry(database, 'x0000000001', 'Household Kept Until Then');
    var failSecondPage = true;
    final client = _FakeReferenceHttpClient(
      responseForPage: (page) {
        if (page == 1 && failSecondPage) {
          throw StateError('connection interrupted');
        }
        return _pageResponse(
          page: page,
          totalPages: 2,
          itemCount: 3,
        );
      },
    );
    final datasource = _datasource(database, client);

    await expectLater(
      datasource.syncWithRemote(),
      throwsA(isA<StateError>()),
    );
    expect(await _uids(database), {'x0000000001'},
        reason: 'a failed fetch changes nothing, not even its first page');
    final failedSummary =
        await database.select(database.syncSummaries).getSingle();
    expect(failedSummary.successCount, 0);
    expect(failedSummary.failureCount, 1);

    failSecondPage = false;
    client.clearRequests();
    await datasource.syncWithRemote();

    expect(client.requestedPages, [0, 1]);
    expect(await _uids(database), hasLength(6));
    expect(await _uids(database), isNot(contains('x0000000001')));
    final successfulSummary =
        await database.select(database.syncSummaries).getSingle();
    expect(successfulSummary.successCount, 6);
    expect(successfulSummary.failureCount, 0);
    expect(successfulSummary.lastSuccessfulSync, isNotNull);
  });

  test(
      "a village's list replaces the phone's copy but keeps what unsent "
      'records use', () async {
    await _seedEntry(database, 'x0000000001', 'Dropped Duplicate Here');
    await _seedEntry(database, 'x0000000002', 'Added On This Phone');
    await _seedEntry(database, 'x0000000003', 'Picked In A Draft');
    await _seedEntry(database, 'x0000000004', 'Picked In A Sent Record');
    await _seedRecord(
        database, 'finalized01', InstanceSyncStatus.finalized, 'x0000000002');
    await _seedRecord(
        database, 'draft000001', InstanceSyncStatus.draft, 'x0000000003');
    await _seedRecord(
        database, 'synced00001', InstanceSyncStatus.synced, 'x0000000004');
    final client = _FakeReferenceHttpClient(
      responseForPage: (page) => _pageResponse(
        page: page,
        totalPages: 1,
        itemCount: 2,
      ),
    );

    await _datasource(database, client).syncWithRemote();

    expect(await _uids(database), {
      'r0000000000',
      'r0000000001',
      'x0000000002',
      'x0000000003',
    });
  });

  test('a successful empty list means the village has none', () async {
    await _seedEntry(database, 'x0000000001', 'Dropped Duplicate Here');
    await _seedEntry(database, 'x0000000002', 'Picked In A Failed Record');
    await _seedRecord(
        database, 'failed00001', InstanceSyncStatus.syncFailed, 'x0000000002');
    final client = _FakeReferenceHttpClient(
      responseForPage: (page) => _pageResponse(
        page: page,
        totalPages: 0,
        itemCount: 0,
      ),
    );

    await _datasource(database, client).syncWithRemote();

    expect(await _uids(database), {'x0000000002'});
  });

  test('a page larger than the page size fails before writing', () async {
    await _seedEntry(database, 'x0000000001', 'Household Kept');
    final client = _FakeReferenceHttpClient(
      responseForPage: (page) => _pageResponse(
        page: page,
        totalPages: 1,
        itemCount: ReferenceEntryDatasource.pageSize + 1,
      ),
    );

    await expectLater(
      _datasource(database, client).syncWithRemote(),
      throwsFormatException,
    );
    expect(await _uids(database), {'x0000000001'});
  });

  test('no eligible scope makes no request and completes successfully',
      () async {
    final client = _FakeReferenceHttpClient(
      responseForPage: (_) => throw StateError('must not fetch'),
    );
    final datasource = ReferenceEntryDatasource(
      database,
      client,
      anyFormOpen: anyFormOpen,
      repository: _FixedScopeRepository(database, const []),
    );

    await datasource.syncWithRemote();

    expect(client.requestedPages, isEmpty);
    final summary = await database.select(database.syncSummaries).getSingle();
    expect(summary.successCount, 0);
    expect(summary.failureCount, 0);
  });

  test('wrong-org response fails without moving or inserting identity',
      () async {
    final client = _FakeReferenceHttpClient(
      responseForPage: (page) => _pageResponse(
        page: page,
        totalPages: 1,
        itemCount: 1,
        orgUnitUid: 'org-2',
      ),
    );
    final datasource = _datasource(database, client);

    await expectLater(
      datasource.syncWithRemote(),
      throwsA(isA<ReferenceEntryScopeConflict>()),
    );
    expect(await database.select(database.referenceEntries).get(), isEmpty);
  });

  test('impossible paging metadata fails instead of truncating the catalog',
      () async {
    final client = _FakeReferenceHttpClient(
      responseForPage: (page) => _pageResponse(
        page: page,
        totalPages: 0,
        itemCount: 1,
      ),
    );
    final datasource = _datasource(database, client);

    await expectLater(
      datasource.syncWithRemote(),
      throwsFormatException,
    );
    expect(await database.select(database.referenceEntries).get(), isEmpty);
  });

  test('fetches several villages at a time, never more than the limit',
      () async {
    final client = _VillagesHttpClient(villages: 10, entriesPerVillage: 3);
    final datasource = ReferenceEntryDatasource(
      database,
      client,
      anyFormOpen: anyFormOpen,
      repository: _FixedScopeRepository(database, client.scopes),
    );

    await datasource.syncWithRemote();

    expect(client.requestedVillages, hasLength(10));
    expect(client.requestedVillages.toSet(), hasLength(10));
    expect(client.maxInFlight, greaterThan(1));
    expect(client.maxInFlight,
        lessThanOrEqualTo(ReferenceEntryDatasource.maxConcurrentScopes));
    expect(
      await database.select(database.referenceEntries).get(),
      hasLength(30),
    );
  });

  test(
      'a household added and saved in a draft while the lists sync stays '
      '(review B1)', () async {
    const household = 'p0000000001';
    final client = _VillagesHttpClient(
      villages: 6,
      entriesPerVillage: 1,
      // The person, on the home screen while the sync carries on, adds a
      // household in village 4 and saves a draft that uses it, just as that
      // village's list is requested.
      beforeAnswer: (village) async {
        if (village != 4) return;
        await ReferenceFieldService(database, uidGenerator: () => household)
            .create(
                orgUnitUid: 'org-4',
                displayName: 'Household Added During Sync');
        await _seedRecord(
            database, 'draft000001', InstanceSyncStatus.draft, household);
      },
    );
    final datasource = ReferenceEntryDatasource(
      database,
      client,
      anyFormOpen: anyFormOpen,
      repository: _FixedScopeRepository(database, client.scopes),
    );

    await datasource.syncWithRemote();

    final draft = await (database.select(database.dataInstances)
          ..where((row) => row.id.equals('draft000001')))
        .getSingle();
    expect(draft.syncState, InstanceSyncStatus.draft);
    expect(
      await ReferenceEntryRepository(database).findUidsUsedByUnsentRecords(),
      contains(household),
    );
    expect(await _uids(database), contains(household),
        reason: 'no household that unsent work uses is dropped');
  });

  test(
      'an entry the server no longer lists stays when a draft saved while '
      'the lists sync picks it', () async {
    final client = _VillagesHttpClient(
      villages: 6,
      entriesPerVillage: 1,
      // On the phone before the sync, no longer listed; a draft that picks
      // one of them is saved just as village 4's list is requested.
      beforeAnswer: (village) async {
        if (village != 4) return;
        await _seedRecord(
            database, 'draft000001', InstanceSyncStatus.draft, 'x0400000001');
      },
    );
    await _seedEntry(database, 'x0400000001', 'Picked In The Draft', 'org-4');
    await _seedEntry(database, 'x0400000002', 'Used By Nothing', 'org-4');

    await ReferenceEntryDatasource(
      database,
      client,
      anyFormOpen: anyFormOpen,
      repository: _FixedScopeRepository(database, client.scopes),
    ).syncWithRemote();

    expect(await _uids(database), contains('x0400000001'));
    expect(await _uids(database), isNot(contains('x0400000002')),
        reason: 'what no work uses is still dropped');
  });

  test('a household added while the lists sync stays before any record uses it',
      () async {
    const household = 'p0000000001';
    final client = _VillagesHttpClient(
      villages: 6,
      entriesPerVillage: 1,
      beforeAnswer: (village) async {
        if (village != 4) return;
        await ReferenceFieldService(database, uidGenerator: () => household)
            .create(
                orgUnitUid: 'org-4',
                displayName: 'Household Added During Sync');
      },
    );

    await ReferenceEntryDatasource(
      database,
      client,
      anyFormOpen: anyFormOpen,
      repository: _FixedScopeRepository(database, client.scopes),
    ).syncWithRemote();

    expect(await _uids(database), contains(household),
        reason: 'it was not on the phone when the sync began');
  });

  test('a list drops nothing while a form is open, whose picks are unsaved',
      () async {
    await appLocator.reset();
    addTearDown(appLocator.reset);
    addTearDown(() => closeFormScope('submission-1'));
    var formOpened = false;
    final client = _VillagesHttpClient(
      villages: 6,
      entriesPerVillage: 1,
      // The person opens a form in village 4 as its list is first requested
      // and picks an entry the server no longer lists; nothing is saved yet.
      beforeAnswer: (village) async {
        if (village != 4 || formOpened) return;
        formOpened = true;
        await openFormScope('submission-1', (_) async {});
      },
    );
    await _seedEntry(
        database, 'x0400000001', 'Picked In The Open Form', 'org-4');
    final datasource = ReferenceEntryDatasource(
      database,
      client,
      anyFormOpen: anyFormOpen,
      repository: _FixedScopeRepository(database, client.scopes),
    );

    await datasource.syncWithRemote();
    expect(await _uids(database), contains('x0400000001'));

    // The form is closed without saving: no work uses the entry any more.
    await closeFormScope('submission-1');
    await datasource.syncWithRemote();
    expect(await _uids(database), isNot(contains('x0400000001')));
  });

  test('one failing village fails the sync and starts no new villages',
      () async {
    final client = _VillagesHttpClient(
      villages: 12,
      entriesPerVillage: 2,
      failingVillage: 1,
    );
    final datasource = ReferenceEntryDatasource(
      database,
      client,
      anyFormOpen: anyFormOpen,
      repository: _FixedScopeRepository(database, client.scopes),
    );

    await expectLater(
      datasource.syncWithRemote(),
      throwsA(isA<StateError>()),
    );
    expect(
      client.requestedVillages.length,
      lessThan(12),
      reason: 'villages after the failure must not start',
    );
  });

  test(
      'a session that ends stops the household lists before the next '
      'village, and replaces none', () async {
    final tracker = SessionOperationTracker();
    final client = _VillagesHttpClient(
      villages: 12,
      entriesPerVillage: 1,
      // Villages 0 to 3 are requested at once; the person logs out as the
      // first answer arrives, before any village's replace.
      beforeAnswer: (village) async {
        if (village == 0) unawaited(tracker.stopAndWaitForIdle());
      },
    );
    for (var village = 0; village < 12; village++) {
      await _seedEntry(database, 'x${village.toString().padLeft(10, '0')}',
          'Household Not Listed Here', 'org-$village');
    }
    final manager = SyncManager(
      operationTracker: tracker,
      metadata: _NoRecord(),
      settings: _NoSettings(),
      resources: [
        ReferenceEntryDatasource(
          database,
          client,
          anyFormOpen: anyFormOpen,
          repository: _FixedScopeRepository(database, client.scopes),
        ),
      ],
    );
    addTearDown(manager.onDispose);

    await manager.syncAll();

    expect(client.requestedVillages, [0, 1, 2, 3],
        reason: 'no village starts once the session ends');
    expect(
      await _uids(database),
      {
        for (var village = 0; village < 12; village++)
          'x${village.toString().padLeft(10, '0')}',
      },
      reason: 'no list is replaced once the session ends, even one in flight',
    );
  });

  test(
      'a cancel that comes while a village\'s replace waits behind another '
      'transaction drops nothing from that village', () async {
    final holding = Completer<void>();
    final release = Completer<void>();
    final client = _VillagesHttpClient(
      villages: 1,
      entriesPerVillage: 1,
      // As the list arrives, a save holds the database: the village's
      // replace waits behind it.
      beforeAnswer: (village) async {
        unawaited(database.transaction(() async {
          holding.complete();
          await release.future;
        }));
        await holding.future;
      },
    );
    await _seedEntry(
        database, 'x0000000000', 'Household Not Listed Here', 'org-0');
    final manager = SyncManager(
      operationTracker: SessionOperationTracker(),
      metadata: _NoRecord(),
      settings: _NoSettings(),
      resources: [
        ReferenceEntryDatasource(
          database,
          client,
          anyFormOpen: anyFormOpen,
          repository: _FixedScopeRepository(database, client.scopes),
        ),
      ],
    );
    addTearDown(manager.onDispose);

    final run = manager.syncAll();
    await holding.future;
    // The answer is in; the replace has passed its check before the
    // transaction and waits for it.
    await Future<void>.delayed(const Duration(milliseconds: 50));
    manager.cancel();
    release.complete();
    await run;

    expect(await _uids(database), contains('x0000000000'),
        reason: 'asked again inside the transaction, the run is cancelled');
  });

  test(
      'the sync screen\'s cancel stops the household lists before the next village',
      () async {
    late final SyncManager manager;
    final client = _VillagesHttpClient(
      villages: 12,
      entriesPerVillage: 1,
      // Villages 0 to 3 are requested at once; the person presses "cancel
      // syncing" as the first answer arrives, before any village's replace.
      beforeAnswer: (village) async {
        if (village == 0) manager.cancel();
      },
    );
    for (var village = 0; village < 12; village++) {
      await _seedEntry(database, 'x${village.toString().padLeft(10, '0')}',
          'Household Not Listed Here', 'org-$village');
    }
    manager = SyncManager(
      operationTracker: SessionOperationTracker(),
      metadata: _NoRecord(),
      settings: _NoSettings(),
      resources: [
        ReferenceEntryDatasource(
          database,
          client,
          anyFormOpen: anyFormOpen,
          repository: _FixedScopeRepository(database, client.scopes),
        ),
      ],
    );
    addTearDown(manager.onDispose);

    await manager.syncAll();

    expect(client.requestedVillages, [0, 1, 2, 3],
        reason: 'no village starts after the cancel');
    expect(
      await _uids(database),
      {
        for (var village = 0; village < 12; village++)
          'x${village.toString().padLeft(10, '0')}',
      },
      reason: 'no list is replaced once cancelled, even one in flight',
    );
    expect(manager.globalState.completed, isTrue);
    expect(
        manager.globalState.overallState, isNot(SyncProgressState.SUCCEEDED));
    expect(manager.retryableResourceCount, 1,
        reason: 'the household lists are synced again next time');
  });
}

Future<void> _seedEntry(
  AppDatabase database,
  String uid,
  String name, [
  String orgUnitUid = 'org-1',
]) =>
    database.into(database.referenceEntries).insert(
          ReferenceEntriesCompanion.insert(
            uid: uid,
            orgUnitUid: orgUnitUid,
            displayName: name,
          ),
        );

Future<void> _seedRecord(
  AppDatabase database,
  String id,
  InstanceSyncStatus state,
  String household,
) =>
    database.into(database.dataInstances).insert(
          DataInstancesCompanion.insert(
            id: id,
            formTemplate: 'form-1',
            templateVersion: 'version-1',
            formData: Value({
              'households': [
                {'_id': 'row-$id', 'household': household},
              ],
            }),
            syncState: state,
            isToUpdate: state == InstanceSyncStatus.synced,
          ),
        );

Future<Set<String>> _uids(AppDatabase database) async => {
      for (final entry
          in await database.select(database.referenceEntries).get())
        entry.uid,
    };

ReferenceEntryDatasource _datasource(
  AppDatabase database,
  HttpClient<dynamic> client,
) {
  return ReferenceEntryDatasource(
    database,
    client,
    anyFormOpen: anyFormOpen,
    repository: _FixedScopeRepository(
      database,
      const [
        ReferenceCatalogScope(
          assignmentUid: 'assignment-1',
          orgUnitUid: 'org-1',
        ),
      ],
    ),
  );
}

Map<String, dynamic> _pageResponse({
  required int page,
  required int totalPages,
  required int itemCount,
  String orgUnitUid = 'org-1',
}) {
  return {
    'paged': true,
    'page': page,
    'totalPages': totalPages,
    'totalElements': totalPages * itemCount,
    'size': ReferenceEntryDatasource.pageSize,
    'referenceEntries': List.generate(itemCount, (index) {
      final numericId = page * ReferenceEntryDatasource.pageSize + index;
      return {
        'uid': 'r${numericId.toString().padLeft(10, '0')}',
        'name': 'Person Name Number Here $numericId',
        'orgUnitUid': orgUnitUid,
      };
    }),
  };
}

class _FixedScopeRepository extends ReferenceEntryRepository {
  _FixedScopeRepository(super.database, this.scopes);

  final List<ReferenceCatalogScope> scopes;

  @override
  Future<List<ReferenceCatalogScope>> findSyncScopes() async => scopes;
}

class _FakeReferenceHttpClient extends HttpClient<dynamic> {
  _FakeReferenceHttpClient({required this.responseForPage});

  final Map<String, dynamic> Function(int page) responseForPage;
  final List<int> requestedPages = [];
  final List<String> requestedResources = [];

  void clearRequests() {
    requestedPages.clear();
    requestedResources.clear();
  }

  @override
  Future<Response<dynamic>> request({
    required String resourceName,
    String? path,
    required String method,
    Object? data,
    Map<String, dynamic>? headers,
  }) async {
    final match = RegExp(r'[?&]page=(\d+)').firstMatch(resourceName);
    final page = int.parse(match!.group(1)!);
    requestedPages.add(page);
    requestedResources.add(resourceName);
    return Response<dynamic>(
      data: responseForPage(page),
      statusCode: 200,
      requestOptions: RequestOptions(path: resourceName),
    );
  }
}

/// Serves one page per village after a short delay and records how many
/// requests were in flight at once.
class _VillagesHttpClient extends HttpClient<dynamic> {
  _VillagesHttpClient({
    required int villages,
    required this.entriesPerVillage,
    this.failingVillage,
    this.beforeAnswer,
  }) : scopes = List.generate(
          villages,
          (index) => ReferenceCatalogScope(
            assignmentUid: 'assignment-$index',
            orgUnitUid: 'org-$index',
          ),
        );

  final List<ReferenceCatalogScope> scopes;
  final int entriesPerVillage;
  final int? failingVillage;

  /// Runs when a village's list is requested, before the answer: what the
  /// person does on the phone meanwhile.
  final Future<void> Function(int village)? beforeAnswer;
  final List<int> requestedVillages = [];
  int _inFlight = 0;
  int maxInFlight = 0;

  @override
  Future<Response<dynamic>> request({
    required String resourceName,
    String? path,
    required String method,
    Object? data,
    Map<String, dynamic>? headers,
  }) async {
    final village = int.parse(
      RegExp(r'assignments/assignment-(\d+)/')
          .firstMatch(resourceName)!
          .group(1)!,
    );
    requestedVillages.add(village);
    _inFlight++;
    if (_inFlight > maxInFlight) maxInFlight = _inFlight;
    try {
      await Future<void>.delayed(const Duration(milliseconds: 20));
      await beforeAnswer?.call(village);
      if (village == failingVillage) {
        throw StateError('connection interrupted');
      }
      return Response<dynamic>(
        data: {
          'paged': true,
          'page': 0,
          'totalPages': 1,
          'totalElements': entriesPerVillage,
          'size': ReferenceEntryDatasource.pageSize,
          'referenceEntries': List.generate(entriesPerVillage, (index) {
            return {
              'uid': 'r${village.toString().padLeft(2, '0')}'
                  '${index.toString().padLeft(8, '0')}',
              'name': 'Person Name Number Here $village $index',
              'orgUnitUid': 'org-$village',
            };
          }),
        },
        statusCode: 200,
        requestOptions: RequestOptions(path: resourceName),
      );
    } finally {
      _inFlight--;
    }
  }
}

/// A run whose outcome is recorded nowhere: that is not what this tests.
class _NoRecord implements SyncMetadataRepository {
  @override
  Future<void> recordAttempt() async {}

  @override
  Future<void> recordRunEnd(SyncRunOutcome outcome) async {}

  @override
  Future<bool> recordResources({
    required Iterable<String> all,
    required Iterable<String> ran,
    required Set<String> succeeded,
  }) async =>
      false;

  @override
  Set<String> get resourcesToRetry => const {};

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

/// A run without the server's settings: they are not what this tests.
class _NoSettings implements AppSettingsReader {
  @override
  Future<void> refresh() async {}

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}
