import 'package:collection/collection.dart';
import 'package:datarunmobile/app/di/injection.dart';
import 'package:datarunmobile/core/util/string_extension.dart';
import 'package:datarunmobile/database/app_database.dart';
import 'package:datarunmobile/database/shared/d_identifiable_model.dart';
import 'package:drift/drift.dart' show BooleanExpressionOperators;
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'teams.provider.g.dart';

class AssignmentFormAvailability {
  const AssignmentFormAvailability({
    required this.assignmentForm,
    required this.isAvailableLocally,
  });

  final AssignmentForm assignmentForm;
  final bool isAvailableLocally;
}

@riverpod
Future<List<AssignmentFormAvailability>> userAvailableForms(
  Ref ref, {
  String? assignment,
}) async {
  List<AssignmentForm> assignmentForms = [];
  if (assignment.isNotNullOrEmpty) {
    assignmentForms.addAll(await appLocator<AppDatabase>()
        .managers
        .assignmentForms
        .filter((f) => f.assignment.id(assignment))
        .get());
  } else {
    assignmentForms
        .addAll(await appLocator<AppDatabase>().managers.assignmentForms.get());
  }

  final userForm = assignmentForms.map((a) => a.form);
  final List<FormTemplate> availableFormTemplates =
      await appLocator<AppDatabase>()
          .managers
          .formTemplates
          .filter((f) => f.id.isIn(userForm))
          .get();

  final List<String> availableForms =
      availableFormTemplates.map((f) => f.id).toList();

  final availableAssignedForms = assignmentForms
      .map((assignmentForm) => AssignmentFormAvailability(
            assignmentForm: assignmentForm,
            isAvailableLocally: availableForms.contains(assignmentForm.form),
          ))
      .sorted((a, b) => a.assignmentForm.form.compareTo(b.assignmentForm.form))
      .toList();

  return availableAssignedForms;
}

@riverpod
Future<List<IdentifiableModel>> teams(Ref ref, {String? activity}) async {
  var query = appLocator<AppDatabase>().managers.teams;

  if (activity.isNotNullOrEmpty) {
    query = query..filter((f) => f.activity.id(activity));
  }

  // A team is named by its code, as the assignments name it
  // (AssignmentsDao.allAssignments); a screen shows it with teamLabelOf.
  return query
      .map((t) => IdentifiableModel(
          id: t.id,
          name: t.code ?? '',
          code: t.code,
          properties: {'activity': t.activity}))
      .get();
}

/// The teams a Team field lists: those managed by the signed-in user's own
/// teams, in the assignment's activity, whatever team the assignment is for.
/// A supervisor also works on the assignments of the teams they manage, and
/// there the assignment's team manages nobody.
///
/// The user's own teams are the stored teams the team sync has not disabled
/// (a team the server no longer gives the user is disabled, while the teams
/// it managed may stay stored).
@riverpod
Future<List<IdentifiableModel>> managedTeams(
  Ref ref, {
  String? assignmentId,
}) async {
  if (!assignmentId.isNotNullOrEmpty) {
    return [];
  }

  final db = appLocator<AppDatabase>();
  final assignment = await db.managers.assignments
      .filter((f) => f.id(assignmentId))
      .getSingleOrNull();
  if (assignment == null) {
    return [];
  }

  final ownTeams = await db.managers.teams
      .filter((f) => f.activity.id(assignment.activity))
      .filter((f) => f.disabled.isNull() | f.disabled(false))
      .map((team) => team.id)
      .get();

  final query = db.managers.managedTeams
      .filter((f) => f.managedBy.id.isIn(ownTeams))
      .filter((f) => f.activity.id(assignment.activity));

  return query
      .map((t) => IdentifiableModel(
          id: t.id,
          name: t.code ?? '',
          code: t.code,
          properties: {'activity': t.activity}))
      .get();
}
