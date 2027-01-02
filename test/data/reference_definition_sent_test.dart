import 'package:datarunmobile/core/auth/session_operation_tracker.dart';
import 'package:datarunmobile/core/exception/failure_snapshot.dart';
import 'package:datarunmobile/core/http/http_client.dart';
import 'package:datarunmobile/core/sync/sync_summary_model.dart';
import 'package:datarunmobile/data/reference_entry_repository.dart';
import 'package:datarunmobile/database/app_database.dart';
import 'package:datarunmobile/database/shared/submission_status.dart';
import 'package:datarunmobile/features/data_instance/application/reference_upload_payload_builder.dart';
import 'package:datarunmobile/features/data_instance/application/submission_upload_service.dart';
import 'package:dio/dio.dart';
import 'package:drift/drift.dart' show Value;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/placement_forms.dart';
import '../support/records_harness.dart';

/// A list entry's date of the send that first carried its definition
/// (`ReferenceEntries.definitionSentDate`): written with the records' own
/// date, before the request goes out, and never cleared. Every place, name
/// and value is invented.
void main() {
  late AppDatabase db;

  setUp(() async {
    db = AppDatabase(executor: NativeDatabase.memory(), userId: 'sent-test');
    await storeListForm(db);
    for (final (assignment, place) in [
      ('a-east', 'ou-east'),
      ('a-north', 'ou-north'),
    ]) {
      await storeTestAssignment(db,
          assignment: assignment, orgUnit: place, team: 'team-7');
      await grantForm(db, assignment, listForm);
    }
    await storeEntry(db, 'sEast000001', 'ou-east');
    await storeEntry(db, 'pEast000001', 'ou-east', addedOnPhone: true);
    await storeEntry(db, 'pEast000002', 'ou-east', addedOnPhone: true);
    await storeEntry(db, 'pEast000003', 'ou-east', addedOnPhone: true);
    await storeEntry(db, 'sNorth00001', 'ou-north');
    await storeEntry(db, 'pNorth00001', 'ou-north', addedOnPhone: true);
  });

  tearDown(() => db.close());

  /// A final record on [assignment] whose rows use [entries], and whose
  /// first row's nested row uses [member].
  Future<void> record(String id, List<String> entries,
      {String assignment = 'a-east', String? member}) {
    return db.into(db.dataInstances).insert(DataInstancesCompanion.insert(
          id: id,
          formTemplate: listForm,
          templateVersion: testVersionId(listForm, 1),
          assignment: Value(assignment),
          syncState: InstanceSyncStatus.finalized,
          isToUpdate: false,
          formData: Value({
            'main': {'workDay': '2026-05-01'},
            'visits': {
              'rows': [
                for (final (i, entry) in entries.indexed)
                  {
                    '_id': 'row$i',
                    'entry': entry,
                    'count': i,
                    'members': [
                      if (i == 0 && member != null) {'member': member},
                    ],
                  },
              ],
            },
          }),
        ));
  }

  Future<Map<String, DateTime?>> dates() async => {
        for (final e in await db.select(db.referenceEntries).get())
          e.uid: e.definitionSentDate?.toUtc(),
      };

  Future<DateTime> sentOn(String id) async =>
      (await db.dataInstancesDao.getById(id))!.lastSyncDate!.toUtc();

  test(
      'a send dates every entry its upload defines before the request goes '
      'out, with the records\' own date; no other entry', () async {
    await record('rec00000001', ['pEast000001', 'sEast000001'],
        member: 'pEast000002');
    await record('rec00000002', ['pNorth00001'], assignment: 'a-north');
    // A pick of another place's entry: the upload defines none.
    await record('rec00000003', ['sNorth00001']);

    late Map<String, DateTime?> atRequest;
    late Set<String> defined;
    late DateTime sent;
    final server = _Server((data) async {
      atRequest = await dates();
      // The records' own date, as their send wrote it before the request.
      sent = await sentOn('rec00000001');
      expect(await sentOn('rec00000002'), sent);
      defined = {
        for (final item in data)
          for (final d in (item['referenceDefinitions'] as List?) ?? const [])
            (d as Map)['uid'] as String,
      };
      return {
        'created': [for (final item in data) item['uid']],
        'updated': const <String>[],
        'failed': const <String, Object>{},
      };
    });
    await SubmissionUploadService(
      database: db,
      apiClient: server,
      operationTracker: SessionOperationTracker(),
    ).upload(['rec00000001', 'rec00000002', 'rec00000003']);

    expect(defined,
        {'pEast000001', 'sEast000001', 'pEast000002', 'pNorth00001'});
    expect(atRequest, {
      'sEast000001': sent,
      'pEast000001': sent,
      'pEast000002': sent,
      'pEast000003': null, // no record uses it
      'sNorth00001': null, // used in East, where no upload defines it
      'pNorth00001': sent,
    });
    expect(await dates(), atRequest, reason: 'the answer changes no date');
  });

  test(
      'a cut-off send, a lost answer and a refused first send each leave '
      'the date; a later send keeps the first', () async {
    final dao = db.dataInstancesDao;
    await record('cutOff00001', ['pEast000001']);
    await record('lost0000001', ['pEast000002']);
    await record('refused0001', ['pEast000003']);

    await dao.prepareUpload(['cutOff00001']);
    final cutOff = await sentOn('cutOff00001');
    expect(await dao.requeueInterruptedUploads(), 1);

    final lostSend = await dao.prepareUpload(['lost0000001']);
    final lost = await sentOn('lost0000001');
    await dao.markUploadFailed(
        lostSend, FailureSnapshot.fromError(Exception('connection reset')));

    final refusedSend = await dao.prepareUpload(['refused0001']);
    final refused = await sentOn('refused0001');
    await dao.applyUploadResult(
        refusedSend,
        ImportSummaryModel(created: const [], updated: const [], failed: {
          'refused0001': 'E4122: You may not submit this form here',
        }));
    expect((await db.dataInstancesDao.getById('refused0001'))!.syncState,
        InstanceSyncStatus.syncFailed);

    expect(await dates(), {
      'sEast000001': null,
      'pEast000001': cutOff,
      'pEast000002': lost,
      'pEast000003': refused,
      'sNorth00001': null,
      'pNorth00001': null,
    });

    // The cut-off record is sent again, later: its entry keeps the first.
    await Future<void>.delayed(const Duration(milliseconds: 2));
    await dao.prepareUpload(['cutOff00001']);
    expect(await sentOn('cutOff00001'), isNot(cutOff));
    expect((await dates())['pEast000001'], cutOff);
  });

  test(
      'a list sync that lists a dated entry clears its marker, never its '
      'date; the upload defines it as before', () async {
    await record('rec00000001', ['pEast000001']);
    await db.dataInstancesDao.prepareUpload(['rec00000001']);
    await db.dataInstancesDao.requeueInterruptedUploads();
    final sent = await sentOn('rec00000001');

    await ReferenceEntryRepository(db).replaceScope(
      orgUnitUid: 'ou-east',
      entries: const [
        ReferenceEntry(
            uid: 'sEast000001',
            orgUnitUid: 'ou-east',
            displayName: 'Name of sEast000001'),
        ReferenceEntry(
            uid: 'pEast000001',
            orgUnitUid: 'ou-east',
            displayName: 'Name of pEast000001'),
      ],
      droppable: const {},
    );

    final listed = await (db.select(db.referenceEntries)
          ..where((e) => e.uid.equals('pEast000001')))
        .getSingle();
    expect(listed.addedOnPhone, isNull);
    expect(listed.definitionSentDate?.toUtc(), sent);
    final built = await ReferenceUploadPayloadBuilder(db)
        .build([(await db.dataInstancesDao.getById('rec00000001'))!]);
    expect(built.payloads['rec00000001']!['referenceDefinitions'], [
      {'uid': 'pEast000001', 'name': 'Name of pEast000001'},
    ]);
  });
}

/// A server whose answer to an upload is [answer]'s, given the items sent.
class _Server extends HttpClient<dynamic> {
  _Server(this.answer);

  final Future<Map<String, dynamic>> Function(
      List<Map<String, dynamic>> items) answer;

  @override
  Future<Response<dynamic>> request({
    required String resourceName,
    String? path,
    required String method,
    Object? data,
    Map<String, dynamic>? headers,
  }) async {
    expect(resourceName, startsWith('dataSubmission/bulk'));
    return Response<dynamic>(
      data: await answer((data! as List).cast<Map<String, dynamic>>()),
      statusCode: 200,
      requestOptions: RequestOptions(path: resourceName),
    );
  }
}
