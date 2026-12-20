import 'package:datarunmobile/data/record_placement.dart';
import 'package:datarunmobile/database/app_database.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/records_harness.dart';

void main() {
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
}
