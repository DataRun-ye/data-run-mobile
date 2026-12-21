import 'package:datarunmobile/database/app_database.dart';
import 'package:datarunmobile/database/shared/activity_model.dart';
import 'package:datarunmobile/features/activity_forms/application/activities.dart';
import 'package:drift/drift.dart'
    show QueryExecutor, QueryInterceptor, Value, ApplyInterceptor;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/intl.dart';

/// The home's activities: each named, and nothing else. A team line and
/// counts of teams and assignments served no decision (98.7 % of users hold
/// one activity) and cost two assignment reads per activity at every home
/// open. Every name here is invented.
void main() {
  late AppDatabase db;
  late _Statements statements;

  setUp(() async {
    statements = _Statements();
    db = AppDatabase(
      executor: NativeDatabase.memory().interceptWith(statements),
      userId: 'test-user',
    );
    for (final (id, name, disabled) in [
      ('activity-1', 'Survey', false),
      ('activity-2', 'Round two', false),
      ('activity-off', 'Closed', true),
    ]) {
      await db.into(db.activities).insert(ActivitiesCompanion.insert(
            id: id,
            name: name,
            disabled: Value(disabled),
          ));
    }
    // A team, a managed team and assignments: what the card counted.
    await db.into(db.teams).insert(TeamsCompanion.insert(
        id: 'own-team', activity: 'activity-1', code: const Value('A')));
    await db.into(db.managedTeams).insert(ManagedTeamsCompanion.insert(
          id: 'managed-team',
          uid: const Value('managed-uid'),
          activity: 'activity-1',
          managedBy: 'own-team',
          code: const Value('M'),
        ));
    for (final (id, team) in [('a-1', 'own-team'), ('a-2', 'managed-uid')]) {
      await db.into(db.assignments).insert(AssignmentsCompanion.insert(
            id: id,
            activity: 'activity-1',
            team: team,
            orgUnit: 'place-$id',
          ));
    }
  });

  tearDown(() => db.close());

  test('lists every activity by its name and state, reading nothing else',
      () async {
    statements.reads.clear();

    final activities = await readActivities(db);

    expect(
      activities.map((a) => (a.id, a.displayLabel, a.disabled)),
      [
        ('activity-1', 'Survey', false),
        ('activity-2', 'Round two', false),
        ('activity-off', 'Closed', true),
      ],
    );
    expect(
        statements.reads.where((statement) =>
            statement.contains('assignments') || statement.contains('teams')),
        isEmpty,
        reason: 'no team or assignment is read to list the activities');
  });

  for (final locale in ['ar', 'en']) {
    test(
        'in $locale, a label blank in the person\'s language, or only spaces, '
        'names the activity by its name, never by nothing', () {
      final before = Intl.defaultLocale;
      Intl.defaultLocale = locale;
      addTearDown(() => Intl.defaultLocale = before);
      for (final label in [
        {locale: ''},
        {locale: '   '},
        {'ar': '', 'en': ''},
      ]) {
        expect(
            ActivityModel(id: 'activity-1', name: 'Survey', label: label)
                .displayLabel,
            'Survey',
            reason: '$label');
      }
      expect(
          ActivityModel(
              id: 'activity-1',
              name: 'Survey',
              label: {locale: 'Round one'}).displayLabel,
          'Round one',
          reason: 'a label in the person\'s language is shown');
    });
  }
}

/// Every statement the database ran.
class _Statements extends QueryInterceptor {
  final reads = <String>[];

  @override
  Future<List<Map<String, Object?>>> runSelect(
      QueryExecutor executor, String statement, List<Object?> args) {
    reads.add(statement);
    return executor.runSelect(statement, args);
  }
}
