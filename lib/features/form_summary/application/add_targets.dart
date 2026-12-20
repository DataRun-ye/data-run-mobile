import 'package:datarunmobile/data/assignment_form_grants.dart';
import 'package:datarunmobile/database/app_database.dart';
import 'package:datarunmobile/features/form_summary/application/form_summary.dart';
import 'package:datarunmobile/features/form_summary/application/summary_labels.dart';
import 'package:drift/drift.dart' show BooleanExpressionOperators;

/// An assignment a new record of a form can be made on: its place and
/// its team, named as the assignment list names them.
class AddTarget {
  const AddTarget({
    required this.assignment,
    required this.orgUnit,
    required this.orgUnitLabel,
    required this.team,
    required this.teamLabel,
    this.orgUnitCode,
  });

  final String assignment;
  final String orgUnit;
  final String? orgUnitCode;

  /// The place's code and name.
  final String orgUnitLabel;
  final String team;
  final String teamLabel;
}

/// The assignments of [activityId] on which a new record of [formId] can
/// be made, by the assignment list's own rule: an assignment the list
/// shows (its own statement, [AssignmentsDao.allAssignments]: enabled, in
/// the activity), granted the form with a grant that can add a record
/// ([grantAllowsAdding], as the server decides), whose form is stored on
/// the phone (the list's form sheet offers only those). In the list's
/// order.
///
/// No other rule: this is the list's access, not a path around it.
Future<List<AddTarget>> readAddTargets(
  AppDatabase db, {
  required String activityId,
  required String formId,
}) async {
  final stored = await (db.selectOnly(db.formTemplates)
        ..addColumns([db.formTemplates.id])
        ..where(db.formTemplates.id.equals(formId)))
      .getSingleOrNull();
  if (stored == null) return const [];
  final grants = db.assignmentForms;
  final granted = {
    ...await (db.selectOnly(grants)
          ..addColumns([grants.assignment])
          ..where(grants.form.equals(formId) & grantAllowsAddingWhere(grants)))
        .map((row) => row.read(grants.assignment)!)
        .get(),
  };
  if (granted.isEmpty) return const [];
  final listed =
      await db.assignmentsDao.allAssignments(activityId: activityId);
  return [
    for (final assignment in listed)
      if (granted.contains(assignment.id))
        AddTarget(
          assignment: assignment.id,
          orgUnit: assignment.orgUnit.id,
          orgUnitCode: assignment.orgUnit.code,
          orgUnitLabel: [assignment.orgUnit.code, assignment.orgUnit.name]
              .where((part) => part != null && part.isNotEmpty)
              .join(' '),
          team: assignment.team.id,
          teamLabel: teamLabelOf(assignment.team.code),
        ),
  ];
}

/// Where "add" makes a new record from the records behind [row], among the
/// [targets]:
/// - grouped by place, every target of the row's place: a place can carry
///   several of the user's assignments (two teams, or a managed team's), so
///   the place alone names no assignment;
/// - grouped by team, the one target the row's records belong to, when
///   they belong to exactly one; else the targets of the row's team;
/// - grouped by anything else (a day, a field), which names no assignment,
///   every target;
/// - the [totals] row, which names no place or team, every target.
///
/// In each, the targets the row's records sit on come first, then the
/// others in the list's order. None is said; [addOpensAtOnce] tells when
/// one opens without the picker.
List<AddTarget> addCandidates(
    List<AddTarget> targets, SummaryRow row, SummaryKey groupBy,
    {bool totals = false}) {
  List<AddTarget> recordsFirst(Iterable<AddTarget> candidates) => [
        for (final target in candidates)
          if (row.assignments.contains(target.assignment)) target,
        for (final target in candidates)
          if (!row.assignments.contains(target.assignment)) target,
      ];
  if (totals) return recordsFirst(targets);
  bool inGroup(AddTarget target) => switch (groupBy.kind) {
        SummaryKeyKind.orgUnit => target.orgUnit == row.group.id,
        SummaryKeyKind.team => target.team == row.group.id,
        _ => true,
      };
  if (groupBy.kind == SummaryKeyKind.team) {
    final ofRecords = [
      for (final target in targets)
        if (row.assignments.contains(target.assignment)) target,
    ];
    if (ofRecords.length == 1) return ofRecords;
  }
  return recordsFirst(targets.where(inGroup));
}

/// Whether "add" opens the one of [candidates] at once, without the
/// picker: only on a place row whose place has that one candidate and
/// whose records all sit on it. The person then saw its place (the row)
/// and its team (the records'). Any other one candidate (for a team, a day,
/// a field or the [totals], or a place whose records sit on another
/// assignment) is shown in the picker, by place and team, before the form
/// opens, and so is a place with two candidates: the form's screen names
/// only what the place's assignments tell apart.
bool addOpensAtOnce(
        List<AddTarget> candidates, SummaryRow row, SummaryKey groupBy,
        {bool totals = false}) =>
    !totals &&
    groupBy.kind == SummaryKeyKind.orgUnit &&
    candidates.length == 1 &&
    row.assignments.length == 1 &&
    row.assignments.single == candidates.single.assignment;
