import 'package:datarunmobile/database/app_database.dart';
import 'package:datarunmobile/database/shared/submission_status.dart';
import 'package:drift/drift.dart' hide isNull, isNotNull;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';

/// The assignment list reads one row per assignment; the database counts
/// each assignment's granted forms and those stored on the phone.
///
/// Every activity, village, team and form here is invented.
void main() {
  late AppDatabase db;

  setUp(() async {
    db = AppDatabase(executor: NativeDatabase.memory(), userId: 'test-user');
    await db.batch((batch) {
      batch.insert(db.projects,
          ProjectsCompanion.insert(id: 'project', name: 'Project'));
      batch.insertAll(db.activities, [
        ActivitiesCompanion.insert(
            id: 'campaign',
            name: 'Campaign',
            code: const Value('C1'),
            project: 'project'),
        ActivitiesCompanion.insert(
            id: 'other', name: 'Other', project: 'project'),
      ]);
      batch.insert(
          db.teams,
          TeamsCompanion.insert(
              id: 'team-1', activity: 'campaign', code: const Value('7')));
      batch.insertAll(db.orgUnits, [
        for (final v in ['north', 'south', 'east'])
          OrgUnitsCompanion.insert(
              id: v,
              name: 'Village $v',
              code: Value('code-$v'),
              path: v,
              level: 4),
      ]);
      batch.insertAll(db.formTemplates, [
        for (final f in ['form-a', 'form-b'])
          FormTemplatesCompanion.insert(
              id: f, versionUid: '$f-v1', versionNumber: 1, name: f),
      ]);
      batch.insertAll(db.assignments, [
        AssignmentsCompanion.insert(
          id: 'two-of-three',
          activity: 'campaign',
          team: 'team-1',
          orgUnit: 'north',
          syncState: InstanceSyncStatus.synced,
          disabled: const Value(false),
        ),
        AssignmentsCompanion.insert(
          id: 'none',
          activity: 'campaign',
          team: 'team-1',
          orgUnit: 'south',
          syncState: InstanceSyncStatus.synced,
          disabled: const Value(false),
        ),
        AssignmentsCompanion.insert(
          id: 'disabled',
          activity: 'campaign',
          team: 'team-1',
          orgUnit: 'east',
          syncState: InstanceSyncStatus.synced,
          disabled: const Value(true),
        ),
        AssignmentsCompanion.insert(
          id: 'elsewhere',
          activity: 'other',
          team: 'team-1',
          orgUnit: 'east',
          syncState: InstanceSyncStatus.synced,
          disabled: const Value(false),
        ),
      ]);
      batch.insertAll(db.assignmentForms, [
        AssignmentFormsCompanion.insert(
            assignment: 'two-of-three', form: 'form-a'),
        AssignmentFormsCompanion.insert(
            assignment: 'two-of-three', form: 'form-b'),
        // Granted, its form not on the phone yet.
        AssignmentFormsCompanion.insert(
            assignment: 'two-of-three', form: 'form-missing'),
        AssignmentFormsCompanion.insert(
            assignment: 'elsewhere', form: 'form-a'),
      ]);
    });
  });

  tearDown(() => db.close());

  test('each assignment counts its granted forms and those on the phone',
      () async {
    final assignments =
        await db.assignmentsDao.allAssignments(activityId: 'campaign');

    expect({
      for (final a in assignments) a.id: (a.formCount, a.availableFormCount)
    }, {
      'two-of-three': (3, 2),
      'none': (0, 0),
    });
    final north = assignments.singleWhere((a) => a.id == 'two-of-three');
    expect(north.orgUnit.code, 'code-north');
    expect(north.orgUnit.name, 'Village north');
    expect(north.team.code, '7');
    expect(north.activity?.name, 'Campaign');
    expect(north.activity?.code, 'C1');
  });

  test('every activity\'s enabled assignments when none is given', () async {
    final assignments = await db.assignmentsDao.allAssignments();

    expect(assignments.map((a) => a.id),
        unorderedEquals(['two-of-three', 'none', 'elsewhere']));
    expect(
        assignments.singleWhere((a) => a.id == 'elsewhere').availableFormCount,
        1);
  });
}
