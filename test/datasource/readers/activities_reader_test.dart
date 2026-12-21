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
        'an activity whose project has only its internal id is stored: the '
        'project is not read', () async {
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
    });

    test(
        'an activity\'s label is stored, its text values, as a form\'s; one '
        'without a label stores none; a label of another shape is left out '
        'and the stored one stays', () async {
      Future<Map<String, Object?>> labels() async => {
            for (final activity
                in await database.select(database.activities).get())
              activity.id: activity.label,
          };
      final answer = sampleAnswer('activities');
      await syncResource(
          database, ActivityDatasource.new, {'activities': answer});
      expect(await labels(), {
        'Act0000001a': {'ar': 'حملة الناموسيات', 'en': 'ITN campaign 2026'},
        'Act0000002b': <String, Object?>{},
      });

      // A label of another shape, and one value of another type.
      itemsOf(answer, 'activities').first['label'] = 'حملة';
      itemsOf(answer, 'activities').last['label'] = {'ar': 'وحدات', 'en': 7};
      final outcome = await syncResource(
          database, ActivityDatasource.new, {'activities': answer});
      expect(outcome.state, SyncProgressState.SUCCEEDED);
      expect(await labels(), {
        'Act0000001a': {'ar': 'حملة الناموسيات', 'en': 'ITN campaign 2026'},
        'Act0000002b': {'ar': 'وحدات'},
      });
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
