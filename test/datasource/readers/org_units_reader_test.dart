import 'package:datarunmobile/app/di/injection.dart';
import 'package:datarunmobile/core/sync/model/sync_progress_event.dart';
import 'package:datarunmobile/database/app_database.dart';
import 'package:datarunmobile/datasource/remote_data_sources/org_unit_datasource.dart';
import 'package:drift/drift.dart' show driftRuntimeOptions;
import 'package:flutter_test/flutter_test.dart';

import 'route_contract.dart';
import 'route_harness.dart';

/// `GET orgUnits?paged=false` (OrgUnitsReader).
void main() {
  Future<List<String>> all(AppDatabase database) async => [
        for (final row in await database.select(database.orgUnits).get()) row.id
      ];

  routeContract(
    sample: 'orgUnits',
    listKey: 'orgUnits',
    resource: OrgUnitDatasource.new,
    answers: (answer) => {'orgUnits': answer},
    storedIds: all,
    // No enum is read: a hierarchy level's type the server may add.
    unknownEnumField: 'hierarchyLevel',
    unknownEnumValue: 'HAMLET',
    optionalField: 'code',
    badRowField: 'path',
  );

  group('orgUnits: the parent', () {
    driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
    late AppDatabase database;

    setUp(() => database = memoryDatabase('org-units-reader'));

    tearDown(() async {
      await database.close();
      await appLocator.reset();
    });

    Future<Map<String, String?>> parents() async => {
          for (final row in await database.select(database.orgUnits).get())
            row.id: row.parent,
        };

    test('a place keeps its parent\'s uid', () async {
      await syncResource(database, OrgUnitDatasource.new,
          {'orgUnits': sampleAnswer('orgUnits')});

      expect(
          await parents(), {'Ou00000000r': null, 'Ou00000001a': 'Ou00000000r'});
    });

    test(
        'a parent without its uid is left out and reported, never its '
        'internal id', () async {
      final answer = sampleAnswer('orgUnits');
      itemsOf(answer, 'orgUnits')[1]['parent'] = {
        'id': '01JF00000000000000000OU001',
        'code': '40',
      };

      final outcome = await syncResource(
          database, OrgUnitDatasource.new, {'orgUnits': answer});

      expect(outcome.state, SyncProgressState.SUCCEEDED);
      expect(await parents(), {'Ou00000000r': null, 'Ou00000001a': null});
      expect(outcome.log.droppedValues, 1);
      expect(outcome.log.summary(), contains('Ou00000001a.parent.uid'));
    });

    test('a label value that is no text is left out, the others kept',
        () async {
      final answer = sampleAnswer('orgUnits');
      itemsOf(answer, 'orgUnits')[1]['label'] = {'ar': 'قرية', 'en': 4001};

      final outcome = await syncResource(
          database, OrgUnitDatasource.new, {'orgUnits': answer});

      expect(outcome.state, SyncProgressState.SUCCEEDED);
      final place = await (database.select(database.orgUnits)
            ..where((row) => row.id.equals('Ou00000001a')))
          .getSingle();
      expect(place.label, {'ar': 'قرية'});
      expect(outcome.log.droppedValues, 1);
    });
  });
}
