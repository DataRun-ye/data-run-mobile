import 'package:datarunmobile/database/app_database.dart';
import 'package:datarunmobile/features/form_summary/application/summary_labels.dart';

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
/// the activity), granted the form, whose form is stored on the phone (the
/// list's form sheet offers only those). In the list's order.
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
          ..where(grants.form.equals(formId)))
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
