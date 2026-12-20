import 'package:datarunmobile/data/assignment_form_grants.dart';
import 'package:datarunmobile/database/app_database.dart';
import 'package:datarunmobile/features/form_summary/application/form_summary.dart';
import 'package:datarunmobile/features/form_summary/application/summary_labels.dart';
import 'package:drift/drift.dart' show BooleanExpressionOperators;

/// An assignment a new record of a form can be made on: its village and
/// its team, named as the assignment list names them.
class AddTarget {
  const AddTarget({
    required this.assignment,
    required this.orgUnit,
    required this.villageLabel,
    required this.team,
    required this.teamLabel,
    this.villageCode,
  });

  final String assignment;
  final String orgUnit;
  final String? villageCode;

  /// The village's code and name.
  final String villageLabel;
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
          villageCode: assignment.orgUnit.code,
          villageLabel: [assignment.orgUnit.code, assignment.orgUnit.name]
              .where((part) => part != null && part.isNotEmpty)
              .join(' '),
          team: assignment.team.id,
          teamLabel: teamLabelOf(assignment.team.code),
        ),
  ];
}

/// Where "add" makes a new record from the records behind [row], among the
/// [targets]:
/// - grouped by village or team, the one target the row's records belong
///   to, when they belong to exactly one; else the targets of the row's
///   village or team;
/// - grouped by anything else (a day, a field), which names no assignment,
///   every target;
/// - the [totals] row, which names no village or team, every target.
///
/// None is said; [addOpensAtOnce] tells when one opens without the picker.
List<AddTarget> addCandidates(
    List<AddTarget> targets, SummaryRow row, SummaryKey groupBy,
    {bool totals = false}) {
  if (totals) return targets;
  bool inGroup(AddTarget target) => switch (groupBy.kind) {
        SummaryKeyKind.village => target.orgUnit == row.group.id,
        SummaryKeyKind.team => target.team == row.group.id,
        _ => true,
      };
  final named = groupBy.kind == SummaryKeyKind.village ||
      groupBy.kind == SummaryKeyKind.team;
  if (named) {
    final ofRecords = [
      for (final target in targets)
        if (row.assignments.contains(target.assignment)) target,
    ];
    if (ofRecords.length == 1) return ofRecords;
  }
  return [
    for (final target in targets)
      if (inGroup(target)) target,
  ];
}

/// Whether "add" opens the one of [candidates] at once, without the
/// picker: only on a village row whose records all sit on that very
/// assignment. The person then saw its village (the row) and its team (the
/// records'). Any other one candidate (for a team, a day, a field or the
/// [totals], or a village whose records sit on another assignment) is
/// shown in the picker, by village and team, before the form opens: the
/// form's screen names neither.
bool addOpensAtOnce(
        List<AddTarget> candidates, SummaryRow row, SummaryKey groupBy,
        {bool totals = false}) =>
    !totals &&
    groupBy.kind == SummaryKeyKind.village &&
    candidates.length == 1 &&
    row.assignments.length == 1 &&
    row.assignments.single == candidates.single.assignment;
