import 'dart:io';

import 'package:datarunmobile/core/auth/session_operation_tracker.dart';
import 'package:datarunmobile/core/exception/failure_snapshot.dart';
import 'package:datarunmobile/core/http/http_client.dart';
import 'package:datarunmobile/database/app_database.dart';
import 'package:datarunmobile/database/shared/submission_status.dart';
import 'package:datarunmobile/datasource/remote_data_sources/reference_entry_datasource.dart';
import 'package:datarunmobile/features/data_instance/application/submission_upload_service.dart';
import 'package:datarunmobile/features/data_instance/presentation/submission_sync_failure_message.dart';
import 'package:datarunmobile/generated/l10n.dart';
import 'package:dio/dio.dart';
import 'package:drift/drift.dart' show Value;
import 'package:drift/native.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

const _changeRefused = 'E4127: This record was already received. Your '
    'change was not saved. Ask your supervisor to correct it.';

/// App 6.1.3 opens a database as app 6.1.2 left it
/// (`test/fixtures/database/app_6.1.2_schema_v7.sql`, written by 6.1.2's own
/// DAO): the refused state is a new value of the stored sync state text, so
/// the schema stays 7 and nothing is migrated.
void main() {
  late AppDatabase db;

  setUp(() async {
    await S.load(const Locale('en'));
    final dump = File('test/fixtures/database/app_6.1.2_schema_v7.sql')
        .readAsStringSync();
    db = AppDatabase(
      executor: NativeDatabase.memory(setup: (raw) {
        raw.execute(dump);
        raw.execute('PRAGMA user_version = 7;');
      }),
      userId: 'upgrade-test-user',
    );
  });

  tearDown(() => db.close());

  Future<Map<String, InstanceSyncStatus>> states() async => {
        for (final row in await db.select(db.dataInstances).get())
          row.id: row.syncState,
      };

  test('opens the 6.1.2 database as it is: schema 7, every record readable',
      () async {
    final version = await db
        .customSelect('PRAGMA user_version;')
        .map((row) => row.read<int>('user_version'))
        .getSingle();
    expect(version, 7);
    expect(db.schemaVersion, 7, reason: 'no migration for the refused state');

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
        _changeRefused,
        reason: 'failed under 6.1.2, it is sent again, so it keeps its text');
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
      submissionRefusalMessage(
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
}

Future<Set<String>> _entries(AppDatabase db) async =>
    {for (final entry in await db.select(db.referenceEntries).get()) entry.uid};

class _Server extends HttpClient<dynamic> {
  final List<Map<String, dynamic>> uploadAnswers = [];
  final List<Map<String, Map<String, dynamic>>> sent = [];
  List<String> villageList = const [];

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
