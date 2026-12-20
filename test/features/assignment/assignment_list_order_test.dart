import 'package:datarunmobile/data/teams.provider.dart';
import 'package:datarunmobile/database/app_database.dart';
import 'package:datarunmobile/database/shared/assignment_model.dart';
import 'package:datarunmobile/database/shared/d_identifiable_model.dart';
import 'package:datarunmobile/database/shared/submission_status.dart';
import 'package:datarunmobile/features/assignment/application/assignment_filter.provider.dart';
import 'package:datarunmobile/features/assignment/application/assignment_model.provider.dart';
import 'package:drift/drift.dart' hide isNull, isNotNull;
import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

/// The assignment list keeps one order: the database's, by date, village
/// code and id. A search or a filter only leaves assignments out, so a row
/// never moves while the person types (N1).
///
/// Every activity, village and team here is invented.
void main() {
  const activity = 'activity-1';

  group('the list as filtered', () {
    // 2,000 assignments with nothing to tell them apart but their order, as
    // the database returns them for an activity without dates.
    final stored = List.unmodifiable([
      for (var i = 0; i < 2000; i++)
        AssignmentModel(
          id: 'a$i',
          orgUnit: IdentifiableModel(
              id: 'ou$i',
              code: 'V${i.toString().padLeft(4, '0')}',
              name: 'Village $i'),
          team: IdentifiableModel(id: 'team-1', code: '1', name: '1'),
        ),
    ]);
    final storedIds = [for (final a in stored) a.id];

    ProviderContainer list() {
      final container = ProviderContainer(overrides: [
        assignmentsProvider(activity).overrideWith((ref) async => [...stored]),
        teamsProvider().overrideWith((ref) async => const []),
      ]);
      addTearDown(container.dispose);
      return container;
    }

    Future<List<String>> shown(ProviderContainer container) async => [
          for (final a in await container
              .read(filterAssignmentsProvider(activity).future))
            a.id,
        ];

    test('keeps the stored order and leaves the stored list as it is',
        () async {
      final container = list();
      final cached = await container.read(assignmentsProvider(activity).future);

      expect(await shown(container), storedIds);
      expect([for (final a in cached) a.id], storedIds);
    });

    test(
        'a search keeps the order of what it leaves, and clearing it gives '
        'the same list again', () async {
      final container = list();
      final first = await shown(container);
      final query = container.read(filterQueryProvider.notifier);

      for (final search in ['V1', 'V12', 'V1', '']) {
        query.updateSearchQuery(search);
        final ids = await shown(container);
        expect(
            ids,
            [
              for (final a in stored)
                if (a.orgUnit.code!
                    .toLowerCase()
                    .contains(search.toLowerCase()))
                  a.id,
            ],
            reason: search);
      }
      expect(await shown(container), first);
    });
  });

  group('the database', () {
    late AppDatabase db;

    setUp(() async {
      db = AppDatabase(executor: NativeDatabase.memory(), userId: 'test-user');
      await db.batch((batch) {
        batch.insert(db.projects,
            ProjectsCompanion.insert(id: 'project', name: 'Project'));
        batch.insert(
            db.activities,
            ActivitiesCompanion.insert(
                id: activity, name: 'Campaign', project: 'project'));
        batch.insertAll(db.teams, [
          for (final team in ['team-1', 'team-2'])
            TeamsCompanion.insert(id: team, activity: activity),
        ]);
        // Ids in one order, village codes in the other; a village without
        // a code, a village of two teams, and two assignments with a date.
        final codes = ['V30', 'V20', null, 'V10'];
        batch.insertAll(db.orgUnits, [
          for (final (i, code) in codes.indexed)
            OrgUnitsCompanion.insert(
                id: 'ou$i',
                name: 'Village $i',
                code: Value(code),
                path: 'ou$i',
                level: 4),
          OrgUnitsCompanion.insert(
              id: 'ou-dated', name: 'Dated', path: 'ou-dated', level: 4),
        ]);
        batch.insertAll(db.assignments, [
          for (final (id, orgUnit, team) in [
            ('a0', 'ou0', 'team-1'),
            ('a1', 'ou1', 'team-1'),
            ('a2', 'ou2', 'team-1'),
            ('a3', 'ou3', 'team-1'),
            ('a4', 'ou1', 'team-2'),
          ])
            AssignmentsCompanion.insert(
              id: id,
              activity: activity,
              team: team,
              orgUnit: orgUnit,
              syncState: InstanceSyncStatus.synced,
              disabled: const Value(false),
            ),
          for (final (id, day) in [('d-late', 9), ('d-early', 2)])
            AssignmentsCompanion.insert(
              id: id,
              activity: activity,
              team: 'team-1',
              orgUnit: 'ou-dated',
              syncState: InstanceSyncStatus.synced,
              instanceDate: Value(DateTime.utc(2026, 12, day)),
              disabled: const Value(false),
            ),
        ]);
      });
    });

    tearDown(() => db.close());

    test('returns the assignments by date, then village code, then id',
        () async {
      final assignments =
          await db.assignmentsDao.allAssignments(activityId: activity);

      expect([for (final a in assignments) a.id],
          ['d-early', 'd-late', 'a3', 'a1', 'a4', 'a0', 'a2']);
    });
  });
}
