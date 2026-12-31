import 'package:datarunmobile/database/app_database.dart';
import 'package:datarunmobile/di/injection.dart';
import 'package:datarunmobile/data/teams.provider.dart';
import 'package:drift/drift.dart' show Value;
import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

/// The teams a Team field lists: those managed by the signed-in user's own
/// teams, in the assignment's activity, whatever team the assignment is for.
///
/// Activity A: supervising teams super-1 (manages field-1 and field-2) and
/// super-2 (manages field-3); stranger-super, not the user's, manages
/// field-9. super-1 also manages other-field in activity B, and super-b
/// manages field-b in activity B.
void main() {
  late AppDatabase db;
  late ProviderContainer container;

  setUp(() async {
    await appLocator.reset();
    db = AppDatabase(executor: NativeDatabase.memory(), userId: 'test-user');
    appLocator.registerSingleton<AppDatabase>(db);
    container = ProviderContainer();

    await db.batch((batch) {
      batch.insertAll(db.assignments, [
        for (final (id, activity, team) in const [
          ('on-super-1', 'activity-a', 'super-1'),
          ('on-super-2', 'activity-a', 'super-2'),
          ('on-field-1', 'activity-a', 'field-1'),
          ('on-field-3', 'activity-a', 'field-3'),
          ('on-field-b', 'activity-b', 'field-b'),
        ])
          AssignmentsCompanion.insert(
            id: id,
            activity: activity,
            team: team,
            orgUnit: 'village-$id',
          ),
      ]);
      batch.insertAll(db.managedTeams, [
        for (final (id, activity, managedBy) in const [
          ('field-1', 'activity-a', 'super-1'),
          ('field-2', 'activity-a', 'super-1'),
          ('field-3', 'activity-a', 'super-2'),
          ('field-9', 'activity-a', 'stranger-super'),
          ('other-field', 'activity-b', 'super-1'),
          ('field-b', 'activity-b', 'super-b'),
        ])
          ManagedTeamsCompanion.insert(
            id: id,
            activity: activity,
            managedBy: managedBy,
          ),
      ]);
    });
  });

  tearDown(() async {
    container.dispose();
    await db.close();
    await appLocator.reset();
  });

  /// The user's own teams, as the team sync stores them.
  Future<void> userTeams(List<(String, String)> teams,
      {Set<String> disabled = const {}}) async {
    await db.batch((batch) {
      batch.insertAll(db.teams, [
        for (final (id, activity) in teams)
          TeamsCompanion.insert(
            id: id,
            activity: activity,
            code: Value(id),
            disabled: Value(disabled.contains(id)),
          ),
      ]);
    });
  }

  Future<List<String>> listed(String assignmentId) async => [
        for (final team in await container
            .read(managedTeamsProvider(assignmentId: assignmentId).future))
          team.id,
      ];

  test('a supervisor on their own team\'s assignment: unchanged', () async {
    await userTeams([('super-1', 'activity-a')]);

    expect(await listed('on-super-1'), ['field-1', 'field-2']);
  });

  test('a supervisor on a managed team\'s assignment: their managed teams',
      () async {
    await userTeams([('super-1', 'activity-a')]);

    expect(await listed('on-field-1'), ['field-1', 'field-2']);
  });

  test('a user in two supervising teams: the union, on any assignment',
      () async {
    await userTeams([('super-1', 'activity-a'), ('super-2', 'activity-a')]);

    for (final assignment in ['on-super-1', 'on-super-2', 'on-field-3']) {
      expect(await listed(assignment),
          unorderedEquals(['field-1', 'field-2', 'field-3']),
          reason: assignment);
    }
  });

  test('a field user who manages no team: none', () async {
    await userTeams([('field-1', 'activity-a')]);

    expect(await listed('on-field-1'), isEmpty);
  });

  test('teams from another activity never appear', () async {
    await userTeams([('super-1', 'activity-a'), ('super-b', 'activity-b')]);

    expect(await listed('on-field-1'), ['field-1', 'field-2']);
    expect(await listed('on-field-b'), ['field-b']);
  });

  test('a team the user no longer belongs to lists nothing', () async {
    // The team sync marks a team the server no longer gives the user as
    // disabled; its managed teams may stay stored.
    await userTeams([('super-1', 'activity-a'), ('super-2', 'activity-a')],
        disabled: {'super-2'});

    expect(await listed('on-field-1'), ['field-1', 'field-2']);
  });

  test('no assignment, or an unknown one: none', () async {
    await userTeams([('super-1', 'activity-a')]);

    expect(await container.read(managedTeamsProvider().future), isEmpty);
    expect(await listed('missing'), isEmpty);
  });

  test(
      'each team comes as its code alone, plain, the user\'s own and the '
      'managed ones: a screen names it from the code', () async {
    await userTeams([('super-1', 'activity-a')]);
    await (db.update(db.managedTeams)..where((t) => t.id.equals('field-1')))
        .write(const ManagedTeamsCompanion(code: Value('10')));

    final managed = await container
        .read(managedTeamsProvider(assignmentId: 'on-field-1').future);
    expect([
      for (final team in managed) (team.id, team.code, team.name)
    ], [
      ('field-1', '10', '10'),
      ('field-2', null, ''),
    ]);
    final own = await container.read(teamsProvider().future);
    expect([
      for (final team in own) (team.id, team.code, team.name)
    ], [
      ('super-1', 'super-1', 'super-1'),
    ]);
  });
}
