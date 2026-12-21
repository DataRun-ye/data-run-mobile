import 'package:datarunmobile/data/assignment_form_grants.dart';
import 'package:datarunmobile/data/record_placement.dart';
import 'package:datarunmobile/database/app_database.dart';
import 'package:datarunmobile/database/shared/assignment_model.dart';
import 'package:datarunmobile/database/shared/d_identifiable_model.dart';
import 'package:datarunmobile/database/tables/tables.dart';
import 'package:drift/drift.dart';

part 'assignments_dao.g.dart';

@DriftAccessor(tables: [Assignments])
class AssignmentsDao extends DatabaseAccessor<AppDatabase>
    with _$AssignmentsDaoMixin {
  AssignmentsDao(AppDatabase db) : super(db);

  /// Whether the assignment list shows [assignments]' row: one not
  /// disabled. The add rule reads it too (`selectAddTargets`), so the two
  /// cannot part.
  static Expression<bool> listedWhere($AssignmentsTable assignments) =>
      assignments.disabled.equals(true).not();

  /// The list's one fixed order, so it holds still as it is searched:
  /// oldest instance date first, then by place code and id.
  static List<OrderingTerm> listOrder(
          $AssignmentsTable assignments, $OrgUnitsTable orgUnits) =>
      [
        OrderingTerm(
            expression: assignments.instanceDate, nulls: NullsOrder.last),
        OrderingTerm(expression: orgUnits.code, nulls: NullsOrder.last),
        OrderingTerm(expression: assignments.id),
      ];

  /// The enabled assignments, of [activityId] when given, oldest instance
  /// date first, then by village code and id: one row each, with its
  /// village, team and activity, how many forms it is granted, how many of
  /// those are stored on the phone, and how many of those its grant lets
  /// the person add a record of ([grantAllowsAdding]).
  ///
  /// One statement returns one row per assignment; the counts are added up
  /// by the database. The list reads no grant row itself: an activity of
  /// 2,000 assignments holds about 15,000.
  Future<List<AssignmentModel>> allAssignments(
      {String? activityId, String ouSearchFilter = ''}) async {
    final db = attachedDatabase;
    final orgUnits = db.orgUnits;
    final activities = db.activities;
    final teams = db.teams;
    final grants = db.assignmentForms;
    final forms = db.formTemplates;
    final granted = grants.form.count();
    final stored = forms.id.count();
    final addable = forms.id.count(filter: grantAllowsAddingWhere(grants));

    final query = selectOnly(assignments).join([
      RecordPlacement.orgUnitJoin(assignments, orgUnits, useColumns: false),
      leftOuterJoin(activities, activities.id.equalsExp(assignments.activity),
          useColumns: false),
      leftOuterJoin(teams, teams.id.equalsExp(assignments.team),
          useColumns: false),
      leftOuterJoin(grants, grants.assignment.equalsExp(assignments.id),
          useColumns: false),
      leftOuterJoin(forms, forms.id.equalsExp(grants.form), useColumns: false),
    ])
      ..addColumns([
        assignments.id,
        assignments.orgUnit,
        assignments.team,
        assignments.instanceDate,
        orgUnits.code,
        orgUnits.name,
        activities.id,
        activities.code,
        activities.name,
        teams.code,
        granted,
        stored,
        addable,
      ])
      ..where(listedWhere(assignments))
      ..groupBy([assignments.id])
      ..orderBy(listOrder(assignments, orgUnits));
    if (activityId != null) {
      query.where(assignments.activity.equals(activityId));
    }
    if (ouSearchFilter.isNotEmpty) {
      query.where(orgUnits.name.contains(ouSearchFilter));
    }

    // A supervisor also receives the assignments of the teams he manages.
    // Those teams are in the managed-teams table, not among his own teams,
    // and an assignment names them by uid.
    final managedTeamCodes = {
      for (final team in await db.managers.managedTeams.get())
        if (team.uid != null) team.uid!: team.code,
    };

    return query.map((row) {
      final orgUnit = row.read(assignments.orgUnit)!;
      final team = row.read(assignments.team)!;
      final activityId = row.read(activities.id);
      final teamCode = row.read(teams.code) ?? managedTeamCodes[team];
      return AssignmentModel(
        id: row.read(assignments.id)!,
        activity: activityId != null
            ? IdentifiableModel(
                id: activityId,
                code: row.read(activities.code),
                name: row.read(activities.name)!)
            : null,
        // One assignment whose org unit did not arrive must not hide the rest.
        orgUnit: IdentifiableModel(
          id: orgUnit,
          code: row.read(orgUnits.code),
          name: row.read(orgUnits.name) ?? orgUnit,
        ),
        team: IdentifiableModel(
          id: team,
          code: teamCode,
          name: teamCode ?? '',
        ),
        startDate: row.read(assignments.instanceDate),
        formCount: row.read(granted) ?? 0,
        availableFormCount: row.read(stored) ?? 0,
        addableFormCount: row.read(addable) ?? 0,
      );
    }).get();
  }
}
