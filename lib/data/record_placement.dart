import 'package:datarunmobile/data/assignment_form_grants.dart';
import 'package:datarunmobile/database/app_database.dart';
import 'package:drift/drift.dart' show BooleanExpressionOperators;
import 'package:intl/intl.dart';

/// Which place a record and the list entries it uses belong to: the one
/// owner of that question on the phone.
///
/// A record's place is the org unit of its assignment
/// (`data_instances.assignment`, the record's only link to a place; its form
/// data names none). A list entry's place is its `reference_entries`
/// org unit. A record may use only entries of its own place: the upload
/// sends a definition only for those, and the server refuses an entry of
/// another place (E4119).
class RecordPlacement {
  RecordPlacement(this._database);

  static const int _maxLookupIds = 500;

  final AppDatabase _database;

  /// The place of a record made on [assignmentUid]: the org unit of that
  /// assignment. Throws [RecordPlaceUnavailable] when the record has no
  /// assignment or its assignment is not on the phone.
  Future<String> orgUnitOf(String? assignmentUid) async {
    if (assignmentUid == null) {
      throw const RecordPlaceUnavailable('A record without an assignment');
    }
    final orgUnit = (await orgUnitsOf({assignmentUid}))[assignmentUid];
    if (orgUnit == null) {
      throw RecordPlaceUnavailable(
        'Assignment $assignmentUid is not available locally',
      );
    }
    return orgUnit;
  }

  /// The place of each of [assignmentUids] that is on the phone, by
  /// assignment; an assignment not on the phone is left out.
  Future<Map<String, String>> orgUnitsOf(Set<String> assignmentUids) async {
    final orgUnits = <String, String>{};
    final ids = assignmentUids.toList(growable: false);
    for (var start = 0; start < ids.length; start += _maxLookupIds) {
      final end = start + _maxLookupIds;
      final chunk = ids.sublist(start, end > ids.length ? ids.length : end);
      final assignments = _database.assignments;
      final rows = await (_database.selectOnly(assignments)
            ..addColumns([assignments.id, assignments.orgUnit])
            ..where(assignments.id.isIn(chunk)))
          .get();
      for (final row in rows) {
        orgUnits[row.read(assignments.id)!] = row.read(assignments.orgUnit)!;
      }
    }
    return orgUnits;
  }
}

/// A record's place cannot be told: it has no assignment, or its assignment
/// is not on the phone.
class RecordPlaceUnavailable implements Exception {
  const RecordPlaceUnavailable(this.message);

  final String message;

  @override
  String toString() => message;
}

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

/// A team as the app names it: «الفريق» and its code.
String teamLabelOf(String? code) =>
    '${Intl.message('team')} ${code ?? ''}'.trim();
