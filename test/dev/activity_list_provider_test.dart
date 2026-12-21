import 'package:datarunmobile/database/app_database.dart';
import 'package:datarunmobile/database/shared/submission_status.dart';
import 'package:datarunmobile/di/injection.dart';
import 'package:datarunmobile/features/activity/application/activity_list.provider.dart';
import 'package:datarunmobile/features/activity/presentation/activity_card.dart';
import 'package:datarunmobile/features/activity/presentation/activity_list_view.dart';
import 'package:drift/drift.dart'
    show QueryExecutor, QueryInterceptor, Value, ApplyInterceptor;
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/records_harness.dart';

/// The home's activities: each named, and nothing else. A team line and
/// counts of teams and assignments served no decision (98.7 % of users hold
/// one activity and tap it anyway) and cost two assignment reads per
/// activity at every home open. Every name here is invented.
void main() {
  late AppDatabase db;
  late _Statements statements;

  setUp(() async {
    await appLocator.reset();
    statements = _Statements();
    db = AppDatabase(
      executor: NativeDatabase.memory().interceptWith(statements),
      userId: 'test-user',
    );
    appLocator.registerSingleton<AppDatabase>(db);
    await db.into(db.projects).insert(
          ProjectsCompanion.insert(id: 'project-1', name: 'Project'),
        );
    for (final (id, name, disabled) in [
      ('activity-1', 'Survey', false),
      ('activity-2', 'Round two', false),
      ('activity-off', 'Closed', true),
    ]) {
      await db.into(db.activities).insert(ActivitiesCompanion.insert(
            id: id,
            name: name,
            project: 'project-1',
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
            syncState: InstanceSyncStatus.synced,
          ));
    }
  });

  tearDown(() async {
    await db.close();
    await appLocator.reset();
  });

  test('lists every activity by its name and state, reading nothing else',
      () async {
    statements.reads.clear();

    final activities = await loadActivityList(db);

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

  testWidgets('a card names its activity, and nothing about teams or counts',
      (tester) async {
    await pumpRecordsScreen(
      tester,
      const Scaffold(body: ActivityListView()),
      locale: const Locale('ar'),
      screen: const Size(360, 640),
      settle: false,
    );
    for (var i = 0; i < 4; i++) {
      await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 20)));
      await tester.pump();
    }

    expect(find.byType(ActivityCard), findsNWidgets(2),
        reason: 'the enabled activities');
    final card = find.byType(ActivityCard).first;
    expect(
        tester
            .widgetList<Text>(
                find.descendant(of: card, matching: find.byType(Text)))
            .map((text) => text.data),
        ['Survey']);
    expect(find.descendant(of: card, matching: find.byType(Icon)), findsNothing);
    await unmountRecordsScreen(tester);
  });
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
