import 'dart:io';

import 'package:datarunmobile/core/auth/session_operation_tracker.dart';
import 'package:datarunmobile/core/exception/failure_snapshot.dart';
import 'package:datarunmobile/core/http/http_client.dart';
import 'package:datarunmobile/data/record_placement.dart';
import 'package:datarunmobile/data/teams.provider.dart';
import 'package:datarunmobile/database/app_database.dart';
import 'package:datarunmobile/database/shared/submission_status.dart';
import 'package:datarunmobile/datasource/remote_data_sources/reference_entry_datasource.dart';
import 'package:datarunmobile/datasource/remote_data_sources/team_datasource.dart';
import 'package:datarunmobile/di/injection.dart';
import 'package:datarunmobile/features/activity_forms/application/activities.dart';
import 'package:datarunmobile/features/data_instance/application/submission_upload_service.dart';
import 'package:datarunmobile/features/data_instance/presentation/submission_sync_failure_message.dart';
import 'package:datarunmobile/generated/l10n.dart';
import 'package:dio/dio.dart';
import 'package:drift/drift.dart' show Value;
import 'package:drift/native.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

const _changeRefused = 'E4127: This record was already received. Your '
    'change was not saved. Ask your supervisor to correct it.';

/// App 6.1.3 opens a database as app 6.1.2 left it
/// (`test/fixtures/database/app_6.1.2_schema_v7.sql`, written by 6.1.2's own
/// DAO). The refused state is a new value of the stored sync state text; the
/// migrations add the managed teams' uid (schema 8), the marker of a list
/// entry added on the phone (schema 9), which entries 6.1.2 stored do not
/// carry: they count as the server's, and the date a send first carried an
/// entry's definition (schema 10), which only a marked entry takes from the
/// records stored: none of 6.1.2's; schema 11 drops what the app stored and
/// nothing read.
void main() {
  late AppDatabase db;

  setUp(() async {
    await S.load(const Locale('en'));
    db = _open612();
  });

  tearDown(() => db.close());

  Future<Map<String, InstanceSyncStatus>> states() async => {
        for (final row in await db.select(db.dataInstances).get())
          row.id: row.syncState,
      };

  test('opens the 6.1.2 database at schema 11, every record readable',
      () async {
    final version = await db
        .customSelect('PRAGMA user_version;')
        .map((row) => row.read<int>('user_version'))
        .getSingle();
    expect(version, 11);
    expect(db.schemaVersion, 11);
    for (final entry in await db.select(db.referenceEntries).get()) {
      expect(entry.addedOnPhone, isNull, reason: entry.uid);
      expect(entry.definitionSentDate, isNull, reason: entry.uid);
    }

    for (final table in db.allTables) {
      final columns = await db
          .customSelect('PRAGMA table_info("${table.actualTableName}");')
          .map((row) => row.read<String>('name'))
          .get();
      expect(columns.toSet(),
          containsAll(table.$columns.map((column) => column.name)),
          reason: table.actualTableName);
    }

    expect(await states(), {
      'draft000001': InstanceSyncStatus.draft,
      'final000001': InstanceSyncStatus.finalized,
      'synced00001': InstanceSyncStatus.synced,
      'refusedby01': InstanceSyncStatus.syncFailed,
      'failed00001': InstanceSyncStatus.syncFailed,
      'request0001': InstanceSyncStatus.syncFailed,
      'upload00001': InstanceSyncStatus.uploading,
    });
    final refusedBy612 = await db.dataInstancesDao.getById('refusedby01');
    expect(
      FailureSnapshot.tryDecode(refusedBy612!.lastSyncMessage)
          ?.serverFailure
          ?.detail,
      _changeRefused,
    );
    expect(submissionSyncFailureMessage(refusedBy612.lastSyncMessage),
        S.current.refusedChangeNotSaved,
        reason: 'failed under 6.1.2, it shows its code\'s message, which '
            'never says it will not be sent again');
  });

  test(
      'the activity and the place 6.1.2 stored are read, whatever their '
      'translations held', () async {
    // The fixture's activity and village carry translations '{}', no list:
    // a whole row read decoded the column and threw.
    expect([for (final a in await readActivities(db)) a.id], ['activity001']);
    expect([for (final p in await db.select(db.orgUnits).get()) p.id],
        ['village0001']);
  });

  test(
      'schema 10\'s backfill reads no record on a 6.1.2 phone: no entry is '
      'marked added on the phone, so there is nothing to date', () async {
    // The backfill parses each sent record's data, json_valid first; this
    // one counts the records it reads (an application function overloads
    // the built-in one, the same answer for valid data).
    var recordsRead = 0;
    final watched = _open612(
        setup: (raw) => raw.createFunction(
            functionName: 'json_valid',
            function: (arguments) {
              recordsRead++;
              return 1;
            }));
    addTearDown(watched.close);
    expect(
        await watched
            .customSelect('PRAGMA user_version;')
            .map((row) => row.read<int>('user_version'))
            .getSingle(),
        11);
    expect(recordsRead, 0);
  });

  test(
      'a record 6.1.2 ever sent cannot move or split, whatever its state '
      'says; its draft and final record, never sent, can', () async {
    // 6.1.2 wrote the send's date when it marked a record uploading, before
    // the request, and cleared isToUpdate on every failure: the refused,
    // failed and cut-off records may be on the server.
    await db.dataInstancesDao.requeueInterruptedUploads();
    final placement = RecordPlacement(db);
    final canChange = {
      for (final record in await db.select(db.dataInstances).get())
        record.id: RecordPlacement.canChangePlace(record),
    };
    expect(canChange, {
      'draft000001': true,
      'final000001': true,
      'synced00001': false,
      'refusedby01': false,
      'failed00001': false,
      'request0001': false,
      'upload00001': false,
    });
    expect(await placement.splitRepeatsOf('refusedby01'), isEmpty);
  });

  test('records 6.1.2 left unsent are sent; a final refusal stops for good',
      () async {
    expect(await db.dataInstancesDao.requeueInterruptedUploads(), 1);
    final server = _Server()
      ..uploadAnswers.add({
        'created': ['final000001', 'request0001', 'upload00001'],
        'updated': ['failed00001'],
        'failed': {'refusedby01': _changeRefused},
      });
    final uploads = SubmissionUploadService(
      database: db,
      apiClient: server,
      operationTracker: SessionOperationTracker(),
    );
    const all = [
      'draft000001',
      'final000001',
      'synced00001',
      'refusedby01',
      'failed00001',
      'request0001',
      'upload00001',
    ];

    await uploads.upload(all);

    expect(server.sent.single.keys, {
      'final000001',
      'refusedby01',
      'failed00001',
      'request0001',
      'upload00001',
    });
    expect(
      server.sent.single['final000001']!['referenceDefinitions'],
      [
        {'uid': 'house000002', 'name': 'Household 2'},
      ],
      reason: "6.1.2's household list is read as before",
    );
    expect(await states(), {
      'draft000001': InstanceSyncStatus.draft,
      'final000001': InstanceSyncStatus.synced,
      'synced00001': InstanceSyncStatus.synced,
      'refusedby01': InstanceSyncStatus.refused,
      'failed00001': InstanceSyncStatus.synced,
      'request0001': InstanceSyncStatus.synced,
      'upload00001': InstanceSyncStatus.synced,
    });
    await S.load(const Locale('ar'));
    expect(
      submissionSyncFailureMessage(
          (await db.dataInstancesDao.getById('refusedby01'))!.lastSyncMessage),
      S.current.refusedChangeNotSaved,
    );

    await uploads.upload(all);
    expect(server.sent, hasLength(1), reason: 'nothing left to send');
  });

  test("a household list sync keeps the 6.1.2 records' picks until sent",
      () async {
    final server = _Server()
      ..villageList = const ['house000004', 'house000005', 'house000006'];
    final listSync =
        ReferenceEntryDatasource(db, server, anyFormOpen: () => false);

    await listSync.syncWithRemote();
    expect(await _entries(db), {
      'house000001', // the draft's pick
      'house000002', // the finalized record's pick
      'house000003', // the failed and interrupted records' pick
      'house000004',
      'house000005',
      'house000006',
    });

    await (db.update(db.dataInstances)
          ..where((row) => row.id.isNotIn(const ['draft000001'])))
        .write(const DataInstancesCompanion(
            syncState: Value(InstanceSyncStatus.synced)));
    await listSync.syncWithRemote();
    expect(await _entries(db), {
      'house000001',
      'house000004',
      'house000005',
      'house000006',
    });
  });

  test("a supervisor's managed teams get their labels at the first team sync",
      () async {
    // 6.1.2's team sync stores a managed team under the server's internal
    // id, and the assignments name it by its uid. The fixture's activity and
    // village carry translations '{}' (not a list), as 6.1.2 stored them:
    // schema 11 drops the column, which nothing read.
    await db.close();
    db = _open612(extraRows: '''
      INSERT INTO managed_teams (id, code, activity, managed_by)
      VALUES ('$_team573Id', '573', 'activity001', 'team0000001');
      INSERT INTO assignments (id, activity, team, org_unit, sync_state, disabled)
      VALUES ('assignment2', 'activity001', '$_team573Uid', 'village0001',
              'synced', 0);
    ''');
    await appLocator.reset();
    appLocator.registerSingleton<AppDatabase>(db);
    final server = _Server()
      ..teams = [
        {
          'uid': 'team0000001',
          'code': 'S1',
          'activity': {'uid': 'activity001'},
          'managedTeams': [
            {'id': _team573Id, 'uid': _team573Uid, 'code': '573'},
          ],
        },
      ];
    appLocator.registerSingleton<HttpClient<dynamic>>(server);
    final container = ProviderContainer();
    addTearDown(() async {
      container.dispose();
      await appLocator.reset();
    });
    Future<Map<String, String?>> labels() async => {
          for (final a in await db.assignmentsDao.allAssignments())
            a.id: a.team.code,
        };

    expect((await labels())['assignment2'], isNull,
        reason: 'the uid arrives with the next team sync');

    await TeamDatasource().syncWithRemote();

    expect(await labels(), {'assignment1': 'S1', 'assignment2': '573'});
    final teamField = await container
        .read(managedTeamsProvider(assignmentId: 'assignment2').future);
    expect(teamField.map((team) => team.id), [_team573Id],
        reason: 'a Team field still saves the internal id');
  });
}

AppDatabase _open612({String extraRows = '', DatabaseSetup? setup}) {
  final dump =
      File('test/fixtures/database/app_6.1.2_schema_v7.sql').readAsStringSync();
  return AppDatabase(
    executor: NativeDatabase.memory(setup: (raw) {
      raw.execute(dump);
      if (extraRows.isNotEmpty) raw.execute(extraRows);
      raw.execute('PRAGMA user_version = 7;');
      setup?.call(raw);
    }),
    userId: 'upgrade-test-user',
  );
}

const _team573Id = '01JFZ573000000000000000000';
const _team573Uid = 'Tm573000001';

Future<Set<String>> _entries(AppDatabase db) async =>
    {for (final entry in await db.select(db.referenceEntries).get()) entry.uid};

class _Server extends HttpClient<dynamic> {
  final List<Map<String, dynamic>> uploadAnswers = [];
  final List<Map<String, Map<String, dynamic>>> sent = [];
  List<String> villageList = const [];
  List<Map<String, dynamic>> teams = const [];

  @override
  Future<Response<dynamic>> request({
    required String resourceName,
    String? path,
    required String method,
    Object? data,
    Map<String, dynamic>? headers,
  }) async {
    final Object answer;
    if (resourceName.startsWith('dataSubmission/bulk')) {
      sent.add({
        for (final item in (data! as List).cast<Map<String, dynamic>>())
          item['uid'] as String: item,
      });
      answer = uploadAnswers.removeAt(0);
    } else if (resourceName == 'teams?paged=false') {
      answer = {'teams': teams};
    } else {
      expect(resourceName,
          startsWith('assignments/assignment1/referenceEntries?page=0'));
      answer = {
        'paged': true,
        'page': 0,
        'totalPages': 1,
        'totalElements': villageList.length,
        'size': ReferenceEntryDatasource.pageSize,
        'referenceEntries': [
          for (final uid in villageList)
            {'uid': uid, 'name': 'Household $uid', 'orgUnitUid': 'village0001'},
        ],
      };
    }
    return Response<dynamic>(
      data: answer,
      statusCode: 200,
      requestOptions: RequestOptions(path: resourceName),
    );
  }
}
