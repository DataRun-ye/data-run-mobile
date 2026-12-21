import 'package:datarunmobile/app/di/injection.dart';
import 'package:datarunmobile/core/sync/model/sync_progress_event.dart';
import 'package:datarunmobile/database/app_database.dart';
import 'package:datarunmobile/datasource/remote_data_sources/activity_datasource.dart';
import 'package:drift/drift.dart' show driftRuntimeOptions;
import 'package:flutter_test/flutter_test.dart';

import 'route_contract.dart';
import 'route_harness.dart';

/// `GET activities?paged=false` (ActivitiesReader).
void main() {
  Future<List<String>> all(AppDatabase database) async => [
        for (final row in await database.select(database.activities).get())
          row.id,
      ];

  routeContract(
    sample: 'activities',
    listKey: 'activities',
    resource: ActivityDatasource.new,
    answers: (answer) => {'activities': answer},
    storedIds: all,
    // No enum is read: a status the server may add.
    unknownEnumField: 'status',
    unknownEnumValue: 'ARCHIVED',
    optionalField: 'code',
    badRowField: 'name',
  );

  group('activities: the project', () {
    driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
    late AppDatabase database;

    setUp(() => database = memoryDatabase('activities-reader'));

    tearDown(() async {
      await database.close();
      await appLocator.reset();
    });

    test(
        'an activity whose project has only its internal id is stored, and '
        'no internal id with it', () async {
      final answer = sampleAnswer('activities');
      itemsOf(answer, 'activities').first['project'] = {
        'id': '01JF00000000000000000PRJ02',
      };

      final outcome = await syncResource(
          database, ActivityDatasource.new, {'activities': answer});

      expect(outcome.state, SyncProgressState.SUCCEEDED);
      final activities = await database.select(database.activities).get();
      expect(activities.map((activity) => activity.id),
          containsAll(['Act0000001a', 'Act0000002b']));
      expect(activities.map((activity) => activity.project),
          isNot(contains('01JF00000000000000000PRJ02')));
    });

    test('a disabled activity is stored disabled', () async {
      await syncResource(database, ActivityDatasource.new,
          {'activities': sampleAnswer('activities')});

      final disabled = [
        for (final activity in await database.select(database.activities).get())
          if (activity.disabled == true) activity.id,
      ];
      expect(disabled, ['Act0000002b']);
    });
  });
}
