import 'dart:io';

import 'package:datarunmobile/data/record_placement.dart';
import 'package:datarunmobile/database/app_database.dart';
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
    setUp(() async {
      await storeListForm(db);
      await storeStockForm(db);
      await storeTestAssignment(db, assignment: 'a-east', orgUnit: 'ou-east');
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
