import 'package:datarunmobile/app/di/injection.dart';
import 'package:datarunmobile/core/sync/model/sync_progress_event.dart';
import 'package:datarunmobile/database/app_database.dart';
import 'package:datarunmobile/datasource/remote_data_sources/team_datasource.dart';
import 'package:drift/drift.dart' show driftRuntimeOptions;
import 'package:flutter_test/flutter_test.dart';

import 'route_contract.dart';
import 'route_harness.dart';

/// `GET teams?paged=false` (TeamsReader), with the managed teams.
void main() {
  Future<List<String>> enabled(AppDatabase database) async => [
        for (final row in await (database.select(database.teams)
              ..where((row) => row.disabled.equals(false)))
            .get())
          row.id,
      ];

  Future<List<String>> all(AppDatabase database) async =>
      [for (final row in await database.select(database.teams).get()) row.id];

  routeContract(
    sample: 'teams',
    listKey: 'teams',
    resource: TeamDatasource.new,
    answers: (answer) => {'teams': answer},
    storedIds: all,
    // No enum is read: a grant's permission this app does not know.
    unknownEnumField: 'formPermissions',
    unknownEnumValue: [
      {
        'form': 'Frm0000001a',
        'permissions': ['APPROVE_EVERYTHING'],
      },
    ],
    optionalField: 'code',
    badRowField: 'activity',
  );

  group('teams: the managed teams and the disabled ones', () {
    driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
    late AppDatabase database;

    setUp(() => database = memoryDatabase('teams-reader'));

    tearDown(() async {
      await database.close();
      await appLocator.reset();
    });

    Future<SyncOutcome> sync(Map<String, dynamic> answer) =>
        syncResource(database, TeamDatasource.new, {'teams': answer});

    Future<List<String>> managed() async => [
          for (final row in await database.select(database.managedTeams).get())
            '${row.managedBy} ${row.id} ${row.uid} ${row.code}',
        ]..sort();

    test(
        'a team disabled itself, or in a disabled activity, is disabled; '
        'the other is not', () async {
      await sync(sampleAnswer('teams'));

      expect(await enabled(database), ['Tm00000001a']);
    });

    test(
        'a managed team without its id is skipped and reported; its '
        'managing team\'s stored managed teams stay', () async {
      await sync(sampleAnswer('teams'));
      final answer = sampleAnswer('teams');
      final managing = itemsOf(answer, 'teams').first;
      final managedTeams =
          (managing['managedTeams'] as List).cast<Map<String, dynamic>>();
      managedTeams.first.remove('id');
      managedTeams[1]['code'] = '13b';

      final outcome = await sync(answer);

      expect(outcome.state, SyncProgressState.SUCCEEDED);
      expect(outcome.log.skippedRows, 1);
      expect(await managed(), [
        'Tm00000001a 01JF00000000000000000TM012 Tm00000012b 12',
        'Tm00000001a 01JF00000000000000000TM013 Tm00000013c 13b',
      ]);
    });

    // A team's managed teams are EAGER on the server, so a team that
    // manages none is sent with `[]`; null or no key is a broken answer (a
    // collection made LAZY writes null).
    for (final (what, change) in [
      ('null', (Map<String, dynamic> team) => team['managedTeams'] = null),
      ('absent', (Map<String, dynamic> team) => team.remove('managedTeams')),
    ]) {
      test(
          'a team whose managed teams are $what keeps its stored ones, '
          'reported', () async {
        await sync(sampleAnswer('teams'));
        final answer = sampleAnswer('teams');
        change(itemsOf(answer, 'teams').first);
        // The other team's list is read, so the managed teams are replaced.
        itemsOf(answer, 'teams')[1]['managedTeams'] = [
          {
            'id': '01JF00000000000000000TM015',
            'uid': 'Tm00000015e',
            'code': '15'
          },
        ];

        final outcome = await sync(answer);

        expect(outcome.state, SyncProgressState.SUCCEEDED);
        expect(await managed(), [
          'Tm00000001a 01JF00000000000000000TM012 Tm00000012b 12',
          'Tm00000001a 01JF00000000000000000TM013 Tm00000013c 13',
          'Tm00000014d 01JF00000000000000000TM015 Tm00000015e 15',
        ]);
        expect(outcome.log.skippedRows, 1);
        expect(
            outcome.log.summary(),
            contains('teams.managedTeams Tm00000001a: skipped, '
                'managedTeams is missing'));
      });
    }

    test(
        'no managed team read, every one broken: the managed teams\' step '
        'fails, every stored one kept', () async {
      await sync(sampleAnswer('teams'));
      final answer = sampleAnswer('teams');
      for (final team in itemsOf(answer, 'teams')) {
        for (final managed
            in (team['managedTeams'] as List).cast<Map<String, dynamic>>()) {
          managed.remove('id');
        }
      }

      final outcome = await sync(answer);

      expect(outcome.state, SyncProgressState.PARTIAL_ERROR);
      expect(await managed(), [
        'Tm00000001a 01JF00000000000000000TM012 Tm00000012b 12',
        'Tm00000001a 01JF00000000000000000TM013 Tm00000013c 13',
      ]);
      expect(outcome.log.skippedRows, 2);
    });

    test('a team whose managed teams are [] now manages none', () async {
      await sync(sampleAnswer('teams'));
      final answer = sampleAnswer('teams');
      itemsOf(answer, 'teams').first['managedTeams'] = <Object?>[];

      final outcome = await sync(answer);

      expect(outcome.state, SyncProgressState.SUCCEEDED);
      expect(await managed(), isEmpty);
      expect(outcome.log.isEmpty, isTrue, reason: outcome.log.summary());
    });

    test('a managed team without its uid is stored with none', () async {
      final answer = sampleAnswer('teams');
      ((itemsOf(answer, 'teams').first['managedTeams'] as List).first
              as Map<String, dynamic>)
          .remove('uid');

      final outcome = await sync(answer);

      expect(outcome.state, SyncProgressState.SUCCEEDED);
      expect(await managed(), [
        'Tm00000001a 01JF00000000000000000TM012 null 12',
        'Tm00000001a 01JF00000000000000000TM013 Tm00000013c 13',
      ]);
    });
  });
}
