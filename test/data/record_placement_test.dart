import 'dart:io';

import 'package:datarunmobile/data/record_placement.dart';
import 'package:datarunmobile/database/app_database.dart';
import 'package:datarunmobile/database/shared/submission_status.dart';
import 'package:drift/drift.dart' show Value;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/placement_forms.dart';
import '../support/records_harness.dart';

void main() {
  test(
      'one owner: no code but RecordPlacement derives a place from an '
      'assignment in SQL (the join or the condition on its org unit)', () {
    final derives = RegExp(
        r'equalsExp\([A-Za-z_.]*\.orgUnit\)'
        r'|\.orgUnit\.(equalsExp|equals|isIn|isInQuery)\('
        r'|\b[a-z_]+\.org_unit\b(?!_)');
    final found = <String>[];
    for (final file in Directory('lib')
        .listSync(recursive: true)
        .whereType<File>()
        .where((f) =>
            f.path.endsWith('.dart') &&
            !f.path.endsWith('.g.dart') &&
            !f.path.endsWith('record_placement.dart'))) {
      for (final (i, line) in file.readAsLinesSync().indexed) {
        if (derives.hasMatch(line)) found.add('${file.path}:${i + 1}');
      }
    }
    expect(found, isEmpty,
        reason: 'read the place through RecordPlacement (orgUnitJoin, '
            'recordJoins, recordInPlace)');
  });

  late AppDatabase db;
  late RecordPlacement placement;

  setUp(() async {
    db = AppDatabase(executor: NativeDatabase.memory(), userId: 'placement');
    placement = RecordPlacement(db);
    await storeTestAssignment(db, assignment: 'assignment-1', orgUnit: 'org-1');
    await storeTestAssignment(db, assignment: 'assignment-2', orgUnit: 'org-2');
  });

  tearDown(() => db.close());

  test("a record's place is its assignment's org unit", () async {
    expect(await placement.orgUnitOf('assignment-1'), 'org-1');
    expect(await placement.orgUnitOf('assignment-2'), 'org-2');
  });

  test('a record without an assignment, or with one not on the phone, has '
      'no place', () async {
    await expectLater(placement.orgUnitOf(null),
        throwsA(isA<RecordPlaceUnavailable>()));
    await expectLater(placement.orgUnitOf('assignment-gone'),
        throwsA(isA<RecordPlaceUnavailable>()));
  });

  test('the places of many assignments leave out those not on the phone',
      () async {
    for (var i = 3; i <= 1203; i++) {
      await storeTestAssignment(db,
          assignment: 'assignment-$i', orgUnit: 'org-${i % 7}');
    }
    final places = await placement.orgUnitsOf({
      for (var i = 1; i <= 1203; i++) 'assignment-$i',
      'assignment-gone',
    });
    expect(places, hasLength(1203));
    expect(places['assignment-1'], 'org-1');
    expect(places['assignment-1203'], 'org-${1203 % 7}');
    expect(places.containsKey('assignment-gone'), isFalse);
    expect(await placement.orgUnitsOf({}), isEmpty);
  });

  group('the place line', () {
    setUp(() async {
      await storeTestTeam(db, 'team-7', code: '7');
      await storeListForm(db);
      await storeTestAssignment(db,
          assignment: 'a-east-7', orgUnit: 'ou-east', team: 'team-7');
      await grantForm(db, 'a-east-7', listForm);
      await storeTestPlace(db, 'ou-gov', name: 'Hill Governorate');
      await storeTestPlace(db, 'ou-dist',
          name: 'River District', code: 'D12', level: 2, parents: ['ou-gov']);
      await storeTestPlace(db, 'ou-east',
          name: 'East Bank',
          code: '0415',
          level: 3,
          parents: ['ou-gov', 'ou-dist']);
    });

    test('names the place, its code and its parents, root first', () async {
      final line =
          await placement.placeLineOf(assignmentId: 'a-east-7');
      expect(line!.name, 'East Bank');
      expect(line.code, '0415');
      expect(line.label, '0415 East Bank',
          reason: 'code first, as every list in the app names a place');
      expect(line.parents, ['Hill Governorate', 'River District']);
    });

    test('a place at any level: a district names its governorate', () async {
      await storeTestAssignment(db,
          assignment: 'a-dist', orgUnit: 'ou-dist', team: 'team-7');
      await storeTestPlace(db, 'ou-dist',
          name: 'River District', code: 'D12', level: 2, parents: ['ou-gov']);
      final line =
          await placement.placeLineOf(assignmentId: 'a-dist');
      expect(line!.name, 'River District');
      expect(line.parents, ['Hill Governorate']);
    });

    test('a parent not on the phone is left out', () async {
      await (db.delete(db.orgUnits)..where((r) => r.id.equals('ou-gov'))).go();
      final line =
          await placement.placeLineOf(assignmentId: 'a-east-7');
      expect(line!.parents, ['River District']);
    });

    test('no line for an assignment not on the phone', () async {
      expect(
          await placement.placeLineOf(assignmentId: 'a-gone'),
          isNull);
    });
  });

  group('a new record asks for its place', () {
    /// East and West, each granted both forms to add.
    setUp(() async {
      await storeListForm(db);
      await storeStockForm(db);
      for (final (assignment, place) in [
        ('a-east', 'ou-east'),
        ('a-west', 'ou-west'),
      ]) {
        await storeTestAssignment(db, assignment: assignment, orgUnit: place);
        await grantForm(db, assignment, listForm);
        await grantForm(db, assignment, stockForm);
      }
    });

    Future<bool> asks() => placement.newRecordNeedsPlaceCheck(
        assignmentId: 'a-east', formId: listForm);

    test(
        'not where this phone holds a record of the form in the place, in any '
        'state, on any of its assignments', () async {
      expect(await asks(), isTrue);
      // Another form's record in the place, or the form's elsewhere, do not
      // count.
      await storeTestRecord(db,
          id: 'stock000001', formId: stockForm, assignment: 'a-east', data: {});
      await storeTestRecord(db,
          id: 'west0000001', formId: listForm, assignment: 'a-west', data: {});
      expect(await asks(), isTrue);

      await storeTestAssignment(db,
          assignment: 'a-east-9', orgUnit: 'ou-east', team: 'team-9');
      for (final (state, deleted) in [
        (InstanceSyncStatus.draft, false),
        (InstanceSyncStatus.synced, false),
        (InstanceSyncStatus.synced, true),
      ]) {
        await db.into(db.dataInstances).insert(DataInstancesCompanion.insert(
              id: 'east0000001',
              formTemplate: listForm,
              templateVersion: testVersionId(listForm, 1),
              assignment: const Value('a-east-9'),
              syncState: state,
              isToUpdate: state == InstanceSyncStatus.synced,
              deleted: Value(deleted),
            ));
        expect(await asks(), isFalse, reason: '$state, deleted $deleted');
        await (db.delete(db.dataInstances)
              ..where((r) => r.id.equals('east0000001')))
            .go();
      }
    });

    test(
        'not when the person has no other place for the form: another team\'s '
        'assignment in the same place is none', () async {
      await (db.delete(db.assignmentForms)
            ..where((g) => g.assignment.equals('a-west')))
          .go();
      await storeTestAssignment(db,
          assignment: 'a-east-9', orgUnit: 'ou-east', team: 'team-9');
      await grantForm(db, 'a-east-9', listForm);
      expect(await asks(), isFalse);

      await grantForm(db, 'a-west', listForm, add: false);
      expect(await asks(), isFalse, reason: 'West only views the form');
      await (db.update(db.assignmentForms)
            ..where((g) => g.assignment.equals('a-west')))
          .write(const AssignmentFormsCompanion(
              canAddSubmissions: Value(true)));
      expect(await asks(), isTrue);
    });

    test('for a form with a list field, in a place without a server list',
        () async {
      expect(
          await placement.newRecordNeedsPlaceCheck(
              assignmentId: 'a-east', formId: listForm),
          isTrue);
      // Entries added on this phone are no server list.
      await storeEntry(db, 'e0000000001', 'ou-east', addedOnPhone: true);
      expect(
          await placement.newRecordNeedsPlaceCheck(
              assignmentId: 'a-east', formId: listForm),
          isTrue);
      // Another place's list is not this one's.
      await storeEntry(db, 'e0000000002', 'ou-west');
      expect(
          await placement.newRecordNeedsPlaceCheck(
              assignmentId: 'a-east', formId: listForm),
          isTrue);
    });

    test('not once the place has a server list, nor for a form without a '
        'list field', () async {
      await storeEntry(db, 'e0000000001', 'ou-east');
      expect(
          await placement.newRecordNeedsPlaceCheck(
              assignmentId: 'a-east', formId: listForm),
          isFalse);
      await (db.delete(db.referenceEntries)).go();
      expect(
          await placement.newRecordNeedsPlaceCheck(
              assignmentId: 'a-east', formId: stockForm),
          isFalse);
    });

    test('only the latest version decides', () async {
      await storeTestForm(db, stockForm,
          version: 2,
          sections: [testSection('invoice')],
          fields: [
            testField('one01', 'entry', 'Reference', 'invoice', 'Entry'),
          ]);
      expect(
          await placement.newRecordNeedsPlaceCheck(
              assignmentId: 'a-east', formId: stockForm),
          isTrue);
    });
  });
}
