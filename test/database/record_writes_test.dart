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
import '../support/records_table_writes.dart';

/// What each statement that writes a record's data writes, column by
/// column: the form's save, the upload as it prepares a record, a move, a
/// split (its new record and its original) and a new draft. The delete of
/// records never sent is pinned in `submission_table_service_test.dart`.
/// Every form, place and value is invented.
void main() {
  group('only the record writer writes the records table', () {
    test(
        'in lib/: a record is made, its data changed and it is deleted '
        'through DataInstancesDao.insertRecord, writeRecord or deleteRecords, '
        'and the DAO\'s other statements write a record\'s state alone', () {
      final found = <RecordsTableWrite>[];
      final reviewed = {..._reviewedReads.keys};
      for (final file in Directory('lib')
          .listSync(recursive: true)
          .whereType<File>()
          .where((f) =>
              f.path.endsWith('.dart') && !f.path.endsWith('.g.dart'))) {
        final path = file.path.replaceAll(r'\', '/');
        reviewed.remove(path);
        found.addAll(scanRecordsTableWrites(path, file.readAsStringSync(),
            reviewedReads: _reviewedReads[path] ?? const {},
            recordWriter: path == _recordWriter));
      }
      expect(found, isEmpty,
          reason: 'write a record through DataInstancesDao.insertRecord, '
              'writeRecord or deleteRecords; custom SQL that reads the table '
              'is listed in _reviewedReads once reviewed');
      expect(reviewed, isEmpty, reason: 'a file of _reviewedReads is gone');
    });

    test(
        'the scan sees the record writer\'s own statements in the DAO, by '
        'the members that hold them', () {
      final dao = File(_recordWriter).readAsStringSync();

      final writes = scanRecordsTableWrites(_recordWriter, dao);

      expect(writes.map((write) => write.member),
          containsAll(['insertRecord', 'writeRecord', 'deleteRecords']));
    });

    test('the scan finds every write of its fixtures, and no read', () {
      for (final (name, source) in _writesOutside) {
        expect(scanRecordsTableWrites('fixture.dart', source), isNotEmpty,
            reason: 'a write: $name');
      }
      for (final (name, source) in _writesInDao) {
        expect(scanRecordsTableWrites('dao.dart', source, recordWriter: true),
            isNotEmpty,
            reason: 'a write in the DAO: $name');
      }
      expect(
          scanRecordsTableWrites('fixture.dart', _reviewedRead,
              reviewedReads: {'usedEntries'}),
          isEmpty,
          reason: 'a reviewed read');
      expect(
          scanRecordsTableWrites('fixture.dart', _gone,
              reviewedReads: {'usedEntries'}),
          isNotEmpty,
          reason: 'a reviewed read that is gone');
      for (final (name, source) in _reads) {
        expect(scanRecordsTableWrites('fixture.dart', source), isEmpty,
            reason: 'a read: $name');
      }
    });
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

    test(
        'writes its new record and its original together, or neither: when '
        'the original\'s write fails, the new record is not made', () async {
      await store('rec00000001', visit([
        row('rowA', 1, 'pEast000001'),
        row('rowB', 2, 'pEast000002'),
      ]));
      final before = await stored('rec00000001');
      await db.customStatement('''
        CREATE TRIGGER original_write_fails
        BEFORE UPDATE ON data_instances WHEN OLD.id = 'rec00000001'
        BEGIN SELECT RAISE(ABORT, 'an invented failure'); END;
      ''');

      await expectLater(
          RecordPlacement(db).split(
            recordId: 'rec00000001',
            repeatPath: listRows,
            rowKeys: {'rowB'},
            toAssignment: 'a-north',
          ),
          throwsA(isA<SqliteException>()));

      final records = await db.select(db.dataInstances).get();
      expect(records.map((record) => record.id), ['rec00000001']);
      expect(changed(before, records.single), isEmpty);
    });
  });

  test(
      'a new draft (DataInstancesDao.createDraft) holds no data, and is dated '
      'as it is made', () async {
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
    expect(made.lastModifiedDate!.isBefore(start), isFalse);
    expect(made.updatedAtClient!.isBefore(start), isFalse);
    expect(made.finishedEntryTime, isNull);
    expect(made.lastSyncDate, isNull);
    expect(made.lastSyncMessage, isNull);
    expect(made.deleted, isFalse);
    expect(made.deletedAt, isNull);
  });
}

/// The records DAO, where the record writer is.
const _recordWriter = 'lib/database/dao/data_submissions_dao.dart';

/// The custom SQL in `lib/` that names the records table and only reads
/// it, by file and member, reviewed: the entries the records not yet sent
/// use, the records that use given entries, and schema 10's dating of the
/// entries sent before it, which writes `reference_entries` alone.
const _reviewedReads = {
  'lib/data/reference_entry_repository.dart': {
    'findUidsUsedByUnsentRecords',
    'findRecordsUsing',
  },
  'lib/database/app_database.dart': {'_dateDefinitionsSentBefore10'},
};

/// Writes of the records table outside the DAO, one way each.
const _writesOutside = [
  ('into(table).insert', r'''
Future<void> f() => db.into(db.dataInstances).insert(c);
'''),
  ('update(table)', r'''
Future<void> f() =>
    (db.update(db.dataInstances)..where((t) => t.id.equals(id))).write(c);
'''),
  ('delete(table)', r'''
Future<void> f() => db.delete(db.dataInstances).go();
'''),
  ('table.insertOne', r'''
Future<void> f() => db.dataInstances.insertOne(c);
'''),
  ('table.insertReturning', r'''
Future<void> f() => db.dataInstances.insertReturning(c);
'''),
  ('table.insertOnConflictUpdate', r'''
Future<void> f() => db.dataInstances.insertOnConflictUpdate(c);
'''),
  ('table.update()', r'''
Future<void> f() =>
    (db.dataInstances.update()..where((t) => t.id.equals(id))).write(c);
'''),
  ('table.deleteWhere', r'''
Future<void> f() => db.dataInstances.deleteWhere((t) => t.id.equals(id));
'''),
  ('table.deleteOne', r'''
Future<void> f() => db.dataInstances.deleteOne(row);
'''),
  ('table.deleteAll', r'''
Future<void> f() => db.dataInstances.deleteAll();
'''),
  ('batch insert', r'''
Future<void> f() => db.batch((b) {
      b.insert(db.dataInstances, c);
    });
'''),
  ('batch insertAll', r'''
void f(Batch b) => b.insertAll(db.dataInstances, [c]);
'''),
  ('batch insertAllOnConflictUpdate', r'''
void f(Batch b) => b.insertAllOnConflictUpdate(db.dataInstances, [c]);
'''),
  ('batch replace', r'''
void f(Batch b) => b.replace(db.dataInstances, c);
'''),
  ('batch update', r'''
void f(Batch b) => b.update(db.dataInstances, c, where: (t) => t.id.equals(id));
'''),
  ('batch deleteWhere', r'''
void f(Batch b) => b.deleteWhere(db.dataInstances, (t) => t.id.equals(id));
'''),
  ('batch deleteAll', r'''
void f(Batch b) => b.deleteAll(db.dataInstances);
'''),
  ('manager update', r'''
Future<void> f() => db.managers.dataInstances
    .filter((f) => f.id(id))
    .update((o) => o(formData: const Value(null)));
'''),
  ('manager delete', r'''
Future<void> f() =>
    db.managers.dataInstances.filter((f) => f.id(id)).delete();
'''),
  ('manager create', r'''
Future<void> f() => db.managers.dataInstances.create((o) => o(id: id));
'''),
  ('a name given the manager', r'''
Future<void> f() {
  final records = db.managers.dataInstances;
  return records.filter((f) => f.id(id)).delete();
}
'''),
  ('SQL', r'''
Future<void> f() =>
    db.customStatement('UPDATE data_instances SET form_data = NULL');
'''),
  ('SQL in lower case', r'''
Future<void> f() =>
    db.customStatement('update data_instances set form_data = null');
'''),
  ('SQL INSERT OR IGNORE', r'''
Future<void> f() => db.customStatement(
    'INSERT OR IGNORE INTO data_instances (id) VALUES (?)', [id]);
'''),
  ('SQL insert or replace', r'''
const sql = 'insert or replace into data_instances (id) values (?)';
'''),
  ('SQL REPLACE INTO', r'''
const sql = 'REPLACE INTO data_instances (id) VALUES (?)';
'''),
  ('SQL UPDATE OR ROLLBACK', r'''
const sql = 'UPDATE OR ROLLBACK data_instances SET form_data = NULL';
'''),
  ('SQL with the name quoted', r'''
const sql = 'DELETE FROM "data_instances" WHERE id = ?';
'''),
  ('SQL in a triple-quoted string', r"""
Future<void> f() => db.customStatement('''
  UPDATE data_instances
  SET form_data = NULL
''');
"""),
  ('SQL in adjacent strings', r'''
Future<void> f() => db.customStatement('DELETE FROM '
    'data_instances WHERE id = ?');
'''),
  ('SQL with the name split across adjacent strings', r'''
const sql = 'DELETE FROM data_' 'instances';
'''),
  ('SQL joined by +', r'''
Future<void> f() => db.customStatement('DELETE FROM ' + 'data_instances');
'''),
  ('SQL with the name split across + strings', r'''
final sql = 'DELETE FROM data_' + 'instances';
'''),
  ('SQL with the table\'s name interpolated', r'''
Future<void> f() => db.customStatement(
    'DELETE FROM ${db.dataInstances.actualTableName} WHERE id = ?');
'''),
  ('SQL with a name interpolated', r'''
Future<void> f(String name) =>
    db.customStatement('DELETE FROM $name WHERE id = ?');
'''),
  ('SQL with a name quoted and interpolated', r'''
Future<void> f(String name) =>
    db.customStatement('UPDATE "$name" SET form_data = NULL');
'''),
  ('SQL with a name added by +', r'''
Future<void> f(String name) => db.customStatement('DELETE FROM ' + name);
'''),
  ('SQL UPDATE with a name added by +', r'''
Future<void> f(String name) =>
    db.customStatement('UPDATE ' + name + ' SET form_data = NULL');
'''),
  ('custom SQL that names the table, not reviewed', r'''
Future<void> f() => db.customSelect('SELECT id FROM data_instances').get();
'''),
  ('custom SQL that says it updates the table', r'''
Future<void> f() => db.customUpdate('UPDATE x SET y = 1',
    updates: {db.dataInstances});
'''),
  ('a typed variable', r'''
Future<void> f() {
  final $DataInstancesTable records = db.dataInstances;
  return db.delete(records).go();
}
'''),
  ('a typed parameter', r'''
Future<void> wipe($DataInstancesTable records) => db.delete(records).go();
'''),
  ('a typed field', r'''
class C {
  late final $DataInstancesTable _records;
  Future<void> f() => db.into(_records).insert(c);
}
'''),
  ('a TableInfo of the table', r'''
Future<void> f(TableInfo<$DataInstancesTable, DataInstance> records) =>
    db.delete(records).go();
'''),
  ('a typed getter', r'''
class C {
  $DataInstancesTable get records => db.dataInstances;
  Future<void> f() => db.into(records).insert(c);
}
'''),
  ('a getter', r'''
class C {
  get records => db.dataInstances;
  Future<void> f() => records.deleteAll();
}
'''),
  ('a variable', r'''
Future<void> f() {
  final records = db.dataInstances;
  return records.insertOne(c);
}
'''),
  ('a name given a name', r'''
Future<void> f() {
  final a = db.dataInstances;
  final b = a;
  return db.delete(b).go();
}
'''),
  ('a drift alias', r'''
Future<void> f() {
  final r = db.alias(db.dataInstances, 'r');
  return (db.update(r)..where((t) => t.id.equals(id))).write(c);
}
'''),
  ('the DAO\'s table', r'''
Future<void> f() => db.dataInstancesDao.table.deleteAll();
'''),
  ('a name given the DAO', r'''
Future<void> f() {
  final dao = db.dataInstancesDao;
  return db.delete(dao.table).go();
}
'''),
  ('a typed DAO', r'''
Future<void> f(DataInstancesDao dao) => dao.table.deleteAll();
'''),
  ('code after a // in a string', r'''
Future<void> f() async {
  final link = 'https://example.org'; await db.delete(db.dataInstances).go();
}
'''),
  ('code after a comment', r'''
Future<void> f() => /* invented */ db.dataInstances.deleteAll();
'''),
];

/// Writes in the DAO outside the record writer, one way each.
const _writesInDao = [
  ('a state write that names the data', r'''
class Dao {
  Future<void> markX(String id) =>
      (update(dataInstances)..where((t) => t.id.equals(id)))
          .write(DataInstancesCompanion(formData: const Value(null)));
}
'''),
  ('a state write of a companion from a row', r'''
class Dao {
  Future<void> put(DataInstance row) =>
      (update(dataInstances)..where((t) => t.id.equals(row.id)))
          .write(row.toCompanion(false));
}
'''),
  ('a row replaced', r'''
class Dao {
  Future<void> put(DataInstance row) => update(dataInstances).replace(row);
}
'''),
  ('an insert outside insertRecord', r'''
class Dao {
  Future<void> make(DataInstancesCompanion c) => into(dataInstances).insert(c);
}
'''),
  ('a delete outside the record writer', r'''
class Dao {
  Future<int> wipe() => delete(dataInstances).go();
}
'''),
  ('deleteNeverSavedDraft deleting a record that holds data', r'''
class Dao {
  Future<int> deleteNeverSavedDraft(String id) =>
      (delete(dataInstances)..where((t) => t.id.equals(id))).go();
}
'''),
  ('a companion that holds data built by a helper', r'''
class Dao {
  DataInstancesCompanion _with(Map<String, dynamic> data) =>
      DataInstancesCompanion(formData: Value(data));
}
'''),
  ('custom SQL', r'''
class Dao {
  Future<void> wipe() => customStatement('DELETE FROM data_instances');
}
'''),
];

/// A custom read of the table, reviewed as `usedEntries`.
const _reviewedRead = r'''
Future<void> usedEntries() =>
    db.customSelect('SELECT id FROM data_instances').get();
''';

/// A member listed as a reviewed read that holds none.
const _gone = r'''
Future<void> usedEntries() async {}
''';

/// Reads of the records table, and writes of other tables.
const _reads = [
  ('a select', r'''
Future<void> f() => db.select(db.dataInstances).get();
'''),
  ('a selectOnly and columns', r'''
Future<void> f() => (db.selectOnly(db.dataInstances)
      ..addColumns([db.dataInstances.id])
      ..where(db.dataInstances.deleted.isNotValue(true) &
          db.dataInstances.updatedAtClient.isNotNull()))
    .get();
'''),
  ('a join', r'''
Future<void> f() => db.select(db.dataInstances).join([
      innerJoin(a, a.id.equalsExp(db.dataInstances.assignment)),
    ]).get();
'''),
  ('the record writer', r'''
Future<void> f() async {
  await db.dataInstancesDao.writeRecord(id, data: data);
  await db.dataInstancesDao.deleteRecords([id]);
  await db.dataInstancesDao.insertRecord(c);
  await db.dataInstancesDao.updateData(id, data: data);
}
'''),
  ('writes of other tables', r'''
Future<void> f() async {
  await db.into(db.assignments).insert(c);
  await db.delete(db.referenceEntries).go();
  await db.referenceEntries.deleteAll();
  await db.customStatement('UPDATE reference_entries SET uid = NULL');
}
'''),
  ('words in text', r'''
const help = 'Update the app, then delete from the list what you insert into it';
final title = 'Update $appName';
const code = 'db.delete(db.dataInstances).go()';
'''),
  ('a manager read', r'''
Future<void> f() => db.managers.dataInstances.filter((f) => f.id(id)).get();
'''),
  ('comments', r'''
// db.delete(db.dataInstances).go();
/// UPDATE data_instances SET form_data = NULL
/* db.dataInstances.deleteAll(); */
void f() {}
'''),
];
