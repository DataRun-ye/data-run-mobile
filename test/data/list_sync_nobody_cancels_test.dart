import 'package:datarunmobile/core/auth/session_operation_tracker.dart';
import 'package:datarunmobile/core/http/http_client.dart';
import 'package:datarunmobile/core/settings/app_settings.dart';
import 'package:datarunmobile/core/sync/model/sync_progress_event.dart';
import 'package:datarunmobile/core/sync/sync_metadata_repository.dart';
import 'package:datarunmobile/core/sync_manager/sync_manager.dart';
import 'package:datarunmobile/data/record_placement.dart';
import 'package:datarunmobile/database/app_database.dart';
import 'package:datarunmobile/database/shared/submission_status.dart';
import 'package:datarunmobile/datasource/remote_data_sources/reference_entry_datasource.dart';
import 'package:datarunmobile/features/form_submission/application/form_scope.dart';
import 'package:datarunmobile/features/form_submission/application/reference_field_service.dart';
import 'package:dio/dio.dart';
import 'package:drift/drift.dart' show Value;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/placement_forms.dart';
import '../support/records_harness.dart';

/// Decision D1 (a), 2026-12-21: a sync run nobody cancels, as a run behind
/// the home is, may drop from a place's list the entries the server no
/// longer lists, under the three guards that remain once the person's
/// cancel is gone:
/// 1. only what was on the phone, unused by records not yet sent, when the
///    run began (its snapshot);
/// 2. no record not yet sent uses it, read inside the place's replace;
/// 3. no form is open.
/// Each case below is something the person does on the phone while the
/// run is on, just as the place East's list is asked for, between the
/// snapshot and East's replace. Every place, name and value is invented.
void main() {
  late AppDatabase db;
  late _ListsServer server;

  setUp(() async {
    db = AppDatabase(executor: NativeDatabase.memory(), userId: 'd1-test');
    await storeListForm(db);
    for (final (assignment, place) in [
      ('a-east', 'ou-east'),
      ('a-north', 'ou-north'),
    ]) {
      await storeTestAssignment(db,
          assignment: assignment, orgUnit: place, team: 'team-7');
      await grantForm(db, assignment, listForm);
    }
    // On the phone before the run. The server lists sEast000001 only.
    await storeEntry(db, 'sEast000001', 'ou-east');
    await storeEntry(db, 'sEast000002', 'ou-east');
    await storeEntry(db, 'pEast000001', 'ou-east', addedOnPhone: true);
    server = _ListsServer({
      'a-east': [('sEast000001', 'ou-east')],
      'a-north': const [],
    });
  });

  tearDown(() async {
    await closeFormScope('rec00000009');
    await db.close();
  });

  /// A sync run nobody cancels: the session's sync, started behind the
  /// home, the person working meanwhile.
  Future<SyncManager> runNobodyCancels() async {
    final sync = SyncManager(
      operationTracker: SessionOperationTracker(),
      settings: _NoSettings(),
      metadata: _NoRecord(),
      resources: [
        ReferenceEntryDatasource(db, server, anyFormOpen: anyFormOpen),
      ],
    );
    await sync.syncAll();
    expect(sync.globalState.overallState, SyncProgressState.SUCCEEDED);
    await sync.onDispose();
    return sync;
  }

  Future<Set<String>> entries(String place) async => {
        for (final entry in await (db.select(db.referenceEntries)
              ..where((e) => e.orgUnitUid.equals(place)))
            .get())
          entry.uid,
      };

  Future<void> record(String id, List<String> rows,
          {String assignment = 'a-east',
          InstanceSyncStatus state = InstanceSyncStatus.draft}) =>
      db.into(db.dataInstances).insertOnConflictUpdate(
            DataInstancesCompanion.insert(
              id: id,
              formTemplate: listForm,
              templateVersion: testVersionId(listForm, 1),
              assignment: Value(assignment),
              syncState: state,
              isToUpdate: state == InstanceSyncStatus.synced,
              formData: Value({
                'main': {'workDay': '2026-05-01'},
                'visits': {
                  'rows': [
                    for (final (i, entry) in rows.indexed)
                      {'_id': 'row$i', '_index': i + 1, 'entry': entry},
                  ],
                },
              }),
            ),
          );

  /// What a send that the server accepted leaves on the phone.
  Future<void> sent(String id) =>
      (db.update(db.dataInstances)..where((r) => r.id.equals(id))).write(
          DataInstancesCompanion(
              syncState: const Value(InstanceSyncStatus.synced),
              isToUpdate: const Value(true),
              lastSyncDate: Value(DateTime.now().toUtc())));

  test(
      'what nothing uses, which the server no longer lists, goes: a run '
      'nobody cancels drops it', () async {
    await runNobodyCancels();

    expect(await entries('ou-east'), {'sEast000001'});
  });

  test('a household added while the run is on stays (guard 1)', () async {
    server.beforeAnswer = (assignment) async {
      if (assignment != 'a-east') return;
      await ReferenceFieldService(db, uidGenerator: () => 'pEast000009').create(
          orgUnitUid: 'ou-east', displayName: 'Household Added During Run');
    };

    await runNobodyCancels();

    expect(await entries('ou-east'), contains('pEast000009'));
  });

  test(
      'a draft saved while the run is on keeps the entry it picks, one the '
      'server no longer lists (guard 2)', () async {
    server.beforeAnswer = (assignment) async {
      if (assignment == 'a-east') await record('rec00000001', ['sEast000002']);
    };

    await runNobodyCancels();

    expect(await entries('ou-east'), {'sEast000001', 'sEast000002'});
  });

  test(
      'a form open while the run is on keeps every entry, its picks unsaved '
      '(guard 3); the next run drops what nothing uses', () async {
    server.beforeAnswer = (assignment) async {
      if (assignment == 'a-east') {
        await openFormScope('rec00000009', (_) async {});
      }
    };

    await runNobodyCancels();
    expect(await entries('ou-east'),
        {'sEast000001', 'sEast000002', 'pEast000001'});

    await closeFormScope('rec00000009');
    server.beforeAnswer = null;
    await runNobodyCancels();
    expect(await entries('ou-east'), {'sEast000001'});
  });

  test(
      'a record not yet sent when the run began, sent while it is on, keeps '
      'its entries (guard 1)', () async {
    await record('rec00000001', ['sEast000002', 'pEast000001'],
        state: InstanceSyncStatus.finalized);
    server.beforeAnswer = (assignment) async {
      if (assignment == 'a-east') await sent('rec00000001');
    };

    await runNobodyCancels();

    expect(await entries('ou-east'),
        {'sEast000001', 'sEast000002', 'pEast000001'});
  });

  test(
      'a draft saved and moved to another place while the run is on keeps '
      'the entry it takes along (guard 1 or guard 2, either alone)', () async {
    server.beforeAnswer = (assignment) async {
      if (assignment != 'a-east') return;
      await record('rec00000001', ['pEast000001']);
      await RecordPlacement(db)
          .move(recordId: 'rec00000001', toAssignment: 'a-north');
    };

    await runNobodyCancels();

    expect(await entries('ou-north'), {'pEast000001'},
        reason: 'it went with the record, and stays');
    expect(await entries('ou-east'), {'sEast000001'});
  });

  test(
      'a draft saved and split to another place while the run is on keeps '
      'the entries of both records (guards 1 and 2)', () async {
    server.beforeAnswer = (assignment) async {
      if (assignment != 'a-east') return;
      await record('rec00000001', ['sEast000002', 'pEast000001']);
      await RecordPlacement(db).split(
        recordId: 'rec00000001',
        repeatPath: listRows,
        rowKeys: {'row1'},
        toAssignment: 'a-north',
      );
    };

    await runNobodyCancels();

    expect(await entries('ou-north'), {'pEast000001'},
        reason: 'it went with the new record, and stays');
    expect(await entries('ou-east'), {'sEast000001', 'sEast000002'},
        reason: 'the record left in East still uses it');
  });

  test(
      'the residual: a record made while the run is on with an entry the '
      'server no longer lists, sent and accepted before that place\'s '
      'replace, loses the entry on the phone; a list that names it again '
      'brings it back', () async {
    server.beforeAnswer = (assignment) async {
      if (assignment != 'a-east') return;
      await record('rec00000001', ['sEast000002']);
      await sent('rec00000001');
    };

    await runNobodyCancels();
    expect(await entries('ou-east'), {'sEast000001'},
        reason: 'no guard holds: the entry was in the snapshot, no record '
            'not yet sent uses it, no form is open');

    // The server, given the record, lists the entry again.
    server
      ..beforeAnswer = null
      ..lists['a-east'] = [
        ('sEast000001', 'ou-east'),
        ('sEast000002', 'ou-east'),
      ];
    await runNobodyCancels();
    expect(await entries('ou-east'), {'sEast000001', 'sEast000002'});
  });
}

/// Each assignment's list, one page, after what the person does on the
/// phone just as it is asked for ([beforeAnswer]).
class _ListsServer extends HttpClient<dynamic> {
  _ListsServer(this.lists);

  final Map<String, List<(String, String)>> lists;
  Future<void> Function(String assignment)? beforeAnswer;

  @override
  Future<Response<dynamic>> request({
    required String resourceName,
    String? path,
    required String method,
    Object? data,
    Map<String, dynamic>? headers,
  }) async {
    final assignment = RegExp(r'assignments/([^/]+)/referenceEntries')
        .firstMatch(resourceName)!
        .group(1)!;
    await Future<void>.delayed(const Duration(milliseconds: 5));
    await beforeAnswer?.call(assignment);
    final listed = lists[assignment] ?? const [];
    return Response<dynamic>(
      data: {
        'paged': true,
        'page': 0,
        'totalPages': listed.isEmpty ? 0 : 1,
        'size': ReferenceEntryDatasource.pageSize,
        'referenceEntries': [
          for (final (uid, place) in listed)
            {'uid': uid, 'name': 'Name of $uid', 'orgUnitUid': place},
        ],
      },
      statusCode: 200,
      requestOptions: RequestOptions(path: resourceName),
    );
  }
}

class _NoSettings implements AppSettingsReader {
  @override
  Future<void> refresh() async {}

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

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
