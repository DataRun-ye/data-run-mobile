import 'dart:io';

import 'package:collection/collection.dart';
import 'package:datarunmobile/core/data_instance/repeat_metadata_normalizer.dart';
import 'package:datarunmobile/data/record_placement.dart';
import 'package:datarunmobile/database/app_database.dart';
import 'package:datarunmobile/database/shared/submission_status.dart';
import 'package:drift/drift.dart' show Value;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/placement_forms.dart';
import '../support/records_harness.dart';

/// What each statement that writes a record's data writes, column by
/// column: the form's save, the upload as it prepares a record, a move, a
/// split (its new record and its original) and a new draft. The delete of
/// records never sent is pinned in `submission_table_service_test.dart`.
/// Every form, place and value is invented.
void main() {
  test(
      'only the records DAO writes the records table: a record is made, its '
      'data changed and it is deleted through the record writer', () {
    const table = r'dataInstances|dataInstancesDao\.table';
    // A name a file gives the table: `final records = db.dataInstances;`.
    final alias =
        RegExp(r'\b(?:final|var)\s+(\w+)\s*=\s*[\w.]*\b(?:' + table + r')\s*;');
    // A name a file gives the DAO: `final dao = db.dataInstancesDao;`.
    final daoAlias =
        RegExp(r'\b(?:final|var)\s+(\w+)\s*=\s*[\w.]*\bdataInstancesDao\s*;');
    final found = <String>[];
    for (final file in Directory('lib')
        .listSync(recursive: true)
        .whereType<File>()
        .where((f) =>
            f.path.endsWith('.dart') &&
            !f.path.endsWith('.g.dart') &&
            !f.path.endsWith('data_submissions_dao.dart'))) {
      final code = file
          .readAsLinesSync()
          .map((line) => line.replaceFirst(RegExp(r'//.*'), ''))
          .join('\n');
      final names = [
        table,
        for (final match in alias.allMatches(code)) match.group(1)!,
        for (final match in daoAlias.allMatches(code))
          '${match.group(1)}\\.table',
      ].join('|');
      final writes = RegExp(
          // drift: the table is a write's first argument.
          r'\b(?:update|into|delete|deleteWhere|insertAll\w*'
          r'|insertOnConflictUpdate|replace\w*)\(\s*(?:[\w.]*\.)?(?:'
          '$names'
          r')\s*[,)]'
          // drift's managers, and SQL.
          r'|\bmanagers\.dataInstances\b[^;]*\.(?:update|create|bulkCreate'
          r'|delete)\('
          r'|\b(?:UPDATE|INSERT\s+INTO|DELETE\s+FROM|REPLACE\s+INTO)\s+'
          r'data_instances\b');
      for (final match in writes.allMatches(code)) {
        final line = code.substring(0, match.start).split('\n').length;
        found.add('${file.path}:$line');
      }
    }
    expect(found, isEmpty,
        reason: 'write a record through DataInstancesDao.insertRecord, '
            'writeRecord or deleteRecords');
  });

  final collected = DateTime.utc(2026, 5, 1, 7, 30);
  final edited = DateTime.utc(2026, 5, 2, 9);
  late AppDatabase db;

  setUp(() async {
    db = AppDatabase(executor: NativeDatabase.memory(), userId: 'writes');
    await storeListForm(db);
    for (final (assignment, place) in [
      ('a-east', 'ou-east'),
      ('a-north', 'ou-north'),
    ]) {
      await storeTestAssignment(db, assignment: assignment, orgUnit: place);
      await grantForm(db, assignment, listForm);
    }
    await storeEntry(db, 'pEast000001', 'ou-east', addedOnPhone: true);
    await storeEntry(db, 'pEast000002', 'ou-east', addedOnPhone: true);
  });

  tearDown(() => db.close());

  Map<String, dynamic> row(String id, int index, String entry) => {
        '_id': id,
        '_index': index,
        '_parentId': 'rec00000001',
        '_submissionUid': 'rec00000001',
        'entry': entry,
        'count': index,
      };

  Map<String, dynamic> visit(List<Map<String, dynamic>> rows,
          {Map<String, dynamic> extra = const {}}) =>
      {
        ...extra,
        'main': {'workDay': '2026-05-01'},
        'visits': {'rows': rows},
      };

  Future<void> store(
    String id,
    Map<String, dynamic>? data, {
    InstanceSyncStatus state = InstanceSyncStatus.finalized,
    DateTime? lastSyncDate,
    bool isToUpdate = false,
  }) =>
      db.into(db.dataInstances).insert(DataInstancesCompanion.insert(
            id: id,
            formTemplate: listForm,
            templateVersion: testVersionId(listForm, 1),
            assignment: const Value('a-east'),
            syncState: state,
            isToUpdate: isToUpdate,
            startEntryTime: Value(collected),
            finishedEntryTime: Value(edited),
            createdDate: Value(collected),
            lastModifiedDate: Value(edited),
            updatedAtClient: Value(edited),
            lastSyncDate: Value(lastSyncDate),
            lastSyncMessage: const Value('an earlier answer'),
            formData: Value(data),
          ));

  Future<DataInstance> stored(String id) =>
      (db.select(db.dataInstances)..where((r) => r.id.equals(id))).getSingle();

  /// The columns of [after] that differ from [before]'s, by name.
  Set<String> changed(DataInstance before, DataInstance after) {
    final was = before.toJson();
    final now = after.toJson();
    return {
      for (final column in now.keys)
        if (!const DeepCollectionEquality().equals(was[column], now[column]))
          column,
    };
  }

  /// A time no earlier than now, as a stored time compares.
  DateTime startOfWrite() => DateTime.now().toUtc();

  group('the form\'s save (DataInstancesDao.updateData)', () {
    test(
        'writes the data whole, makes the record a draft and dates the '
        'change; nothing else', () async {
      await store('rec00000001', visit([row('rowA', 1, 'pEast000001')]),
          lastSyncDate: edited, isToUpdate: true);
      final before = await stored('rec00000001');
      final start = startOfWrite();
      final data = visit([row('rowB', 1, 'pEast000002')]);

      await db.dataInstancesDao.updateData('rec00000001', data: data);

      final after = await stored('rec00000001');
      expect(changed(before, after),
          {'formData', 'syncState', 'lastModifiedDate', 'updatedAtClient'});
      expect(after.formData, data);
      expect(after.syncState, InstanceSyncStatus.draft);
      expect(after.lastModifiedDate!.isBefore(start), isFalse);
      expect(after.updatedAtClient, after.lastModifiedDate);
    });

    test('without data, leaves the data as stored', () async {
      await store('rec00000001', visit([row('rowA', 1, 'pEast000001')]));
      final before = await stored('rec00000001');

      await db.dataInstancesDao.updateData('rec00000001');

      final after = await stored('rec00000001');
      expect(changed(before, after),
          {'syncState', 'lastModifiedDate', 'updatedAtClient'});
      expect(after.formData, before.formData);
    });
  });

  group('the upload as it prepares a record (DataInstancesDao.prepareUpload)',
      () {
    test(
        'a record whose rows lack metadata is stored with it, dated, as it '
        'is marked uploading; the record sent is the one stored', () async {
      await store('rec00000001', {
        'main': {'workDay': '2026-05-01'},
        'visits': {
          'rows': [
            {'entry': 'pEast000001', 'count': 1},
          ],
        },
      });
      final before = await stored('rec00000001');
      final start = startOfWrite();

      final prepared = await db.dataInstancesDao.prepareUpload(['rec00000001']);

      final after = await stored('rec00000001');
      expect(changed(before, after), {
        'formData',
        'syncState',
        'lastSyncDate',
        'lastSyncMessage',
        'lastModifiedDate',
        'updatedAtClient',
      });
      expect(after.syncState, InstanceSyncStatus.uploading);
      expect(after.lastSyncMessage, isNull);
      expect(after.lastSyncDate!.isBefore(start), isFalse);
      expect(after.lastModifiedDate!.isBefore(start), isFalse);
      expect(after.updatedAtClient, after.lastModifiedDate);
      final storedRow =
          ((after.formData!['visits'] as Map)['rows'] as List).single as Map;
      expect(storedRow[RepeatMetadataNormalizer.idKey], hasLength(26));
      expect(storedRow[RepeatMetadataNormalizer.indexKey], 1);
      expect(storedRow[RepeatMetadataNormalizer.parentIdKey], 'rec00000001');
      expect(
          storedRow[RepeatMetadataNormalizer.submissionUidKey], 'rec00000001');
      expect(prepared.single.formData, after.formData);
    });

    test('a record already complete is not written but for its mark',
        () async {
      await store('rec00000001', visit([row('rowA', 1, 'pEast000001')]));
      final before = await stored('rec00000001');

      await db.dataInstancesDao.prepareUpload(['rec00000001']);

      final after = await stored('rec00000001');
      expect(changed(before, after),
          {'syncState', 'lastSyncDate', 'lastSyncMessage'});
    });
  });

  group('a move (RecordPlacement.move)', () {
    test(
        'changes the assignment and dates the change; the data stays, and '
        'so does the state', () async {
      await store('rec00000001', visit([row('rowA', 1, 'pEast000001')]));
      final before = await stored('rec00000001');
      final start = startOfWrite();

      await RecordPlacement(db)
          .move(recordId: 'rec00000001', toAssignment: 'a-north');

      final after = await stored('rec00000001');
      expect(changed(before, after),
          {'assignment', 'lastModifiedDate', 'updatedAtClient'});
      expect(after.assignment, 'a-north');
      expect(after.lastModifiedDate!.isBefore(start), isFalse);
      expect(after.updatedAtClient, after.lastModifiedDate);
    });

    test('drops an older app\'s place keys from the data with it', () async {
      await store(
          'rec00000001',
          visit([row('rowA', 1, 'pEast000001')],
              extra: {'_orgUnit': 'ou-east', '_username': 'invented-user'}));
      final before = await stored('rec00000001');

      await RecordPlacement(db)
          .move(recordId: 'rec00000001', toAssignment: 'a-north');

      final after = await stored('rec00000001');
      expect(changed(before, after),
          {'assignment', 'formData', 'lastModifiedDate', 'updatedAtClient'});
      expect(after.formData, {
        '_username': 'invented-user',
        ...visit([row('rowA', 1, 'pEast000001')]),
      });
    });
  });

  group('a split (RecordPlacement.split)', () {
    test(
        'makes a new draft of the original\'s form version on the new '
        'assignment, collected when the original was, with the rows and '
        'their metadata made for it', () async {
      await store('rec00000001', visit([
        row('rowA', 1, 'pEast000001'),
        row('rowB', 2, 'pEast000002'),
      ]));
      final start = startOfWrite();

      final newId = await RecordPlacement(db).split(
        recordId: 'rec00000001',
        repeatPath: listRows,
        rowKeys: {'rowB'},
        toAssignment: 'a-north',
      );

      final made = await stored(newId);
      expect(newId, hasLength(11));
      expect(made.formTemplate, listForm);
      expect(made.templateVersion, testVersionId(listForm, 1));
      expect(made.assignment, 'a-north');
      expect(made.syncState, InstanceSyncStatus.draft);
      expect(made.isToUpdate, isFalse);
      expect(made.deleted, isFalse);
      expect(made.deletedAt, isNull);
      expect(made.startEntryTime, collected);
      expect(made.createdDate, collected);
      expect(made.finishedEntryTime, isNull);
      expect(made.lastSyncDate, isNull);
      expect(made.lastSyncMessage, isNull);
      expect(made.lastModifiedDate!.isBefore(start), isFalse);
      expect(made.updatedAtClient, made.lastModifiedDate);
      final rows = (made.formData!['visits'] as Map)['rows'] as List;
      final taken = rows.single as Map;
      expect(taken['entry'], 'pEast000002');
      expect(taken[RepeatMetadataNormalizer.idKey], hasLength(26));
      expect(taken[RepeatMetadataNormalizer.indexKey], 1);
      expect(taken[RepeatMetadataNormalizer.parentIdKey], newId);
      expect(taken[RepeatMetadataNormalizer.submissionUidKey], newId);
    });

    test(
        'leaves the original its other rows, numbered again, a draft, dated; '
        'its assignment stays', () async {
      await store('rec00000001', visit([
        row('rowA', 1, 'pEast000001'),
        row('rowB', 2, 'pEast000002'),
      ]));
      final before = await stored('rec00000001');

      await RecordPlacement(db).split(
        recordId: 'rec00000001',
        repeatPath: listRows,
        rowKeys: {'rowA'},
        toAssignment: 'a-north',
      );

      final after = await stored('rec00000001');
      expect(changed(before, after),
          {'formData', 'syncState', 'lastModifiedDate', 'updatedAtClient'});
      expect(after.syncState, InstanceSyncStatus.draft);
      expect(after.updatedAtClient, after.lastModifiedDate);
      expect(after.formData, visit([
        {...row('rowB', 2, 'pEast000002'), '_index': 1},
      ]));
    });
  });

  test('a new draft (DataInstancesDao.createDraft) holds no data', () async {
    final start = startOfWrite();

    final draft = await db.dataInstancesDao
        .createDraft(templateId: listForm, assignmentId: 'a-east');

    final made = await stored(draft.id);
    expect(made, draft);
    expect(made.id, hasLength(11));
    expect(made.formTemplate, listForm);
    expect(made.templateVersion, testVersionId(listForm, 1));
    expect(made.assignment, 'a-east');
    expect(made.syncState, InstanceSyncStatus.draft);
    expect(made.isToUpdate, isFalse);
    expect(made.formData, isNull);
    expect(made.startEntryTime.isBefore(start), isFalse);
    expect(made.createdDate!.isBefore(start), isFalse);
  });
}
