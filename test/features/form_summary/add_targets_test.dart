import 'package:datarunmobile/data/assignment_form_grants.dart';
import 'package:datarunmobile/data/record_placement.dart';
import 'package:datarunmobile/data/teams.provider.dart';
import 'package:datarunmobile/database/app_database.dart';
import 'package:datarunmobile/di/injection.dart';
import 'package:datarunmobile/features/activity_forms/application/activity_forms.dart';
import 'package:datarunmobile/features/form_summary/application/add_targets.dart';
import 'package:datarunmobile/features/form_summary/application/form_summary.dart';
import 'package:datarunmobile/generated/l10n.dart';
import 'package:drift/drift.dart' show Value;
import 'package:drift/native.dart';
import 'package:flutter/widgets.dart' show Locale;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../support/records_harness.dart';
import '../../support/summary_forms.dart';

/// The assignments a new record of a form can be made on, from a summary
/// row's records table: exactly those on which the assignment list offers
/// the form.
///
/// Every village, team and value here is invented.
void main() {
  late AppDatabase db;

  setUp(() async {
    await appLocator.reset();
    SharedPreferences.setMockInitialValues({});
    db = AppDatabase(executor: NativeDatabase.memory(), userId: 'test-user');
    await registerRecordsServices(db);
  });

  tearDown(() async {
    await db.close();
    await appLocator.reset();
  });

  Future<void> grant(String assignment, String form,
          {bool add = true, bool edit = false}) =>
      db.into(db.assignmentForms).insert(AssignmentFormsCompanion.insert(
            assignment: assignment,
            form: form,
            canAddSubmissions: Value(add),
            canEditSubmissions: Value(edit),
          ));

  test(
      'the assignment list\'s rule: shown in the list, granted the form, the '
      'form stored', () async {
    await storeTestTeam(db, 'team-own', code: '7');
    // A team the user manages: not among his own teams, named by uid.
    await db.into(db.managedTeams).insert(ManagedTeamsCompanion.insert(
          id: 'managed-internal-id',
          uid: const Value('team-managed'),
          code: const Value('12'),
          activity: testActivity,
          managedBy: 'team-own',
        ));
    await storeHouseholdForm(db);
    for (final (assignment, team, disabled, activity) in [
      ('a-open', 'team-own', false, testActivity),
      ('a-managed', 'team-managed', false, testActivity),
      ('a-closed', 'team-own', true, testActivity),
      ('a-other-form', 'team-own', false, testActivity),
      ('a-elsewhere', 'team-own', false, 'activity-2'),
      ('a-edits', 'team-own', false, testActivity),
      ('a-view-grants', 'team-own', false, testActivity),
    ]) {
      await storeTestAssignment(db,
          assignment: assignment,
          orgUnit: 'ou-$assignment',
          orgUnitName: 'Village $assignment',
          orgUnitCode: assignment.length.toString(),
          team: team,
          activity: activity,
          disabled: disabled);
    }
    await grant('a-open', householdForm);
    await grant('a-managed', householdForm);
    await grant('a-closed', householdForm);
    await grant('a-elsewhere', householdForm);
    // Granted a form the phone does not hold.
    await grant('a-other-form', 'form-not-stored');
    // Granted the edit permission alone, which the server takes for a new
    // record; and the view alone, which it refuses (N6).
    await grant('a-edits', householdForm, add: false, edit: true);
    await grant('a-view-grants', householdForm, add: false);

    final targets = await readAddTargets(db,
        activityId: testActivity, formId: householdForm);
    expect(targets.map((t) => t.assignment),
        unorderedEquals(['a-open', 'a-managed', 'a-edits']));
    final managed = targets.singleWhere((t) => t.assignment == 'a-managed');
    expect(managed.teamCode, '12', reason: 'the code alone, plain');
    expect(managed.orgUnitLabel, '9 Village a-managed');

    // The same as the list: each assignment the list shows offers the form
    // in its sheet exactly when it is a target.
    final container = ProviderContainer();
    addTearDown(container.dispose);
    final listed =
        await db.assignmentsDao.allAssignments(activityId: testActivity);
    for (final assignment in listed) {
      final forms = await container
          .read(userAvailableFormsProvider(assignment: assignment.id).future);
      final offered = assignment.addableFormCount > 0 &&
          forms.any((form) =>
              form.isAvailableLocally &&
              grantAllowsAdding(form.assignmentForm) &&
              form.assignmentForm.form == householdForm);
      expect(targets.any((t) => t.assignment == assignment.id), offered,
          reason: assignment.id);
    }

    // A form not stored on the phone has no target.
    expect(
        await readAddTargets(db,
            activityId: testActivity, formId: 'form-not-stored'),
        isEmpty);
  });

  test(
      'one place held by several teams: the picker lists them by team code '
      'in the codes\' order (7, 8, 10, 70), whatever order they are stored in',
      () async {
    await storeHouseholdForm(db);
    for (final (team, code) in [
      ('team-70', '70'),
      ('team-8', '8'),
      ('team-10', '10'),
      ('team-7', '7'),
    ]) {
      await storeTestTeam(db, team, code: code);
      await storeTestAssignment(db,
          assignment: 'a-$team',
          orgUnit: 'ou-north',
          orgUnitName: 'الشمال',
          orgUnitCode: '0412',
          team: team);
      await grant('a-$team', householdForm);
    }

    for (final locale in const [Locale('ar'), Locale('en')]) {
      await S.load(locale);
      final picked = await readNewRecordTargets(db,
          activityId: testActivity, formId: householdForm);
      expect(picked.targets.map((t) => t.team),
          ['team-7', 'team-8', 'team-10', 'team-70'],
          reason: locale.languageCode);
      // The code alone, as the server sends it: no screen's marks.
      expect(picked.targets.map((t) => t.teamCode), ['7', '8', '10', '70'],
          reason: locale.languageCode);
    }
  });

  test(
      'one place held by two teams of one code: the picker lists them in '
      'one order every time, by team id', () async {
    await storeHouseholdForm(db);
    for (final team in ['team-b', 'team-a']) {
      await storeTestTeam(db, team, code: '7');
      await storeTestAssignment(db,
          assignment: 'a-$team',
          orgUnit: 'ou-north',
          orgUnitName: 'الشمال',
          orgUnitCode: '0412',
          team: team);
      await grant('a-$team', householdForm);
    }

    final picked = await readNewRecordTargets(db,
        activityId: testActivity, formId: householdForm);
    expect(picked.targets.map((t) => t.team), ['team-a', 'team-b']);
  });

  test('at 2,000 assignments and 16,000 grants, one read', () async {
    const assignments = 2000;
    await storeTestTeam(db, 'team-own', code: '1');
    await storeHouseholdForm(db);
    await db.batch((batch) {
      batch.insertAll(db.orgUnits, [
        for (var a = 0; a < assignments; a++)
          OrgUnitsCompanion.insert(
              id: 'ou-$a',
              name: 'Village $a',
              code: Value('V$a'),
              path: 'ou-$a',
              level: 4),
      ]);
      batch.insertAll(db.assignments, [
        for (var a = 0; a < assignments; a++)
          AssignmentsCompanion.insert(
            id: 'a-$a',
            activity: testActivity,
            team: 'team-own',
            orgUnit: 'ou-$a',
            disabled: const Value(false),
          ),
      ]);
      batch.insertAll(db.assignmentForms, [
        for (var a = 0; a < assignments; a++)
          for (var f = 0; f < 8; f++)
            AssignmentFormsCompanion.insert(
              assignment: 'a-$a',
              // Every other assignment holds the household form.
              form: f == 0 && a.isEven ? householdForm : 'form-$f',
              canAddSubmissions: const Value(true),
            ),
      ]);
    });

    final watch = Stopwatch()..start();
    final targets = await readAddTargets(db,
        activityId: testActivity, formId: householdForm);
    watch.stop();
    // ignore: avoid_print
    print('add targets at $assignments assignments: '
        '${watch.elapsedMilliseconds} ms');
    expect(targets.length, assignments / 2);
    expect(watch.elapsedMilliseconds, lessThan(2000));
  });

  test(
      'a row\'s candidates, in the targets\' order (the place picker\'s one '
      'rule): a place row\'s every target there; a team row\'s one '
      'assignment its records belong to, else the team\'s; else every one',
      () {
    AddTarget target(String assignment, String orgUnit, String team) =>
        AddTarget(
            assignment: assignment,
            orgUnit: orgUnit,
            orgUnitLabel: orgUnit,
            orgUnitName: orgUnit,
            team: team,
            teamCode: team);
    final targets = [
      target('a-east-7', 'ou-east', 'team-7'),
      target('a-east-9', 'ou-east', 'team-9'),
      target('a-north-7', 'ou-north', 'team-7'),
    ];
    List<String> candidates(
            SummaryKey key, String group, Set<String> assignments) =>
        addCandidates(
                targets,
                SummaryRow(
                    group: GroupValue(id: group, label: group),
                    assignments: assignments),
                key)
            .map((t) => t.assignment)
            .toList();

    // Two teams, one place: East's two, wherever its records sit; the
    // place names no team.
    expect(candidates(SummaryKey.orgUnit, 'ou-east', {'a-east-7'}),
        ['a-east-7', 'a-east-9']);
    expect(candidates(SummaryKey.orgUnit, 'ou-east', {'a-east-9'}),
        ['a-east-7', 'a-east-9']);
    // On both: East's two.
    expect(
        candidates(SummaryKey.orgUnit, 'ou-east', {'a-east-7', 'a-east-9'}),
        ['a-east-7', 'a-east-9']);
    // On an assignment that is no target (disabled): East's targets.
    expect(candidates(SummaryKey.orgUnit, 'ou-east', {'a-closed'}),
        ['a-east-7', 'a-east-9']);
    // A team's records in two villages: the team's assignments.
    expect(
        candidates(SummaryKey.team, 'team-7', {'a-east-7', 'a-north-7'}),
        ['a-east-7', 'a-north-7']);
    // A day names no assignment: every target, even when its records
    // belong to one.
    expect(candidates(SummaryKey.entryDay, '2026-05-01', {'a-east-7'}),
        ['a-east-7', 'a-east-9', 'a-north-7']);
    expect(candidates(SummaryKey.entryDay, '2026-05-01', {'a-north-7'}),
        ['a-east-7', 'a-east-9', 'a-north-7']);
    // A village no target holds: none.
    expect(candidates(SummaryKey.orgUnit, 'ou-closed', {'a-closed'}), isEmpty);

    // Opened at once only on a place row whose place has one candidate and
    // whose records all sit on it: the place and the records' assignment
    // are the ones the person saw. Any other single candidate is shown
    // (N2), and a place two teams hold always is.
    bool atOnce(SummaryKey key, String group, Set<String> assignments,
        {bool totals = false}) {
      final row = SummaryRow(
          group: GroupValue(id: group, label: group),
          assignments: assignments);
      return addOpensAtOnce(
          addCandidates(targets, row, key, totals: totals), row, key,
          totals: totals);
    }

    expect(atOnce(SummaryKey.orgUnit, 'ou-north', {'a-north-7'}), isTrue);
    // A form's empty place (no record) with one target: at once; with two
    // (two teams), shown.
    expect(atOnce(SummaryKey.orgUnit, 'ou-north', {}), isTrue);
    expect(atOnce(SummaryKey.orgUnit, 'ou-east', {}), isFalse);
    // Two teams, one place: never at once, wherever the records sit.
    expect(atOnce(SummaryKey.orgUnit, 'ou-east', {'a-east-7'}), isFalse);
    expect(atOnce(SummaryKey.orgUnit, 'ou-east', {'a-east-9'}), isFalse);
    // Its records on a disabled assignment of its own team: the other
    // team's single target there is shown.
    expect(
        addCandidates(
                [targets.first],
                const SummaryRow(
                    group: GroupValue(id: 'ou-east', label: ''),
                    assignments: {'a-closed'}),
                SummaryKey.orgUnit)
            .map((t) => t.assignment),
        ['a-east-7']);
    expect(
        addOpensAtOnce(
            [targets.first],
            const SummaryRow(
                group: GroupValue(id: 'ou-east', label: ''),
                assignments: {'a-closed'}),
            SummaryKey.orgUnit),
        isFalse);
    // Records on its one target and on a disabled one: shown.
    expect(atOnce(SummaryKey.orgUnit, 'ou-north', {'a-north-7', 'a-closed'}),
        isFalse);
    // A team row whose records sit in one village: that village is not
    // the row's name.
    expect(atOnce(SummaryKey.team, 'team-9', {'a-east-9'}), isFalse);
    // A day, or the totals, names no assignment, even with one target.
    expect(
        addOpensAtOnce([targets.first],
            const SummaryRow(group: GroupValue(id: 'd', label: 'd')),
            SummaryKey.entryDay),
        isFalse);
    expect(
        addOpensAtOnce(
            [targets.first],
            const SummaryRow(
                group: GroupValue(id: '*', label: ''),
                assignments: {'a-east-7'}),
            SummaryKey.orgUnit,
            totals: true),
        isFalse);

    // The totals row names no assignment, grouped by village or team: every
    // target, as a day (N1).
    for (final key in [SummaryKey.orgUnit, SummaryKey.team]) {
      expect(
          addCandidates(
                  targets,
                  const SummaryRow(
                      group: GroupValue(id: '*', label: ''),
                      assignments: {'a-east-7', 'a-north-7'}),
                  key,
                  totals: true)
              .map((t) => t.assignment),
          ['a-east-7', 'a-east-9', 'a-north-7'],
          reason: key.id);
    }
  });
}
