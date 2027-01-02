import 'package:datarunmobile/database/app_database.dart';
import 'package:drift/drift.dart';

/// Whether a form's grant on an assignment lets the person make a new
/// record of it there: the add or the edit permission. It is the rule the
/// server applies to an uploaded record (`AssignmentFormAccessService
/// .canSubmitData`, server 6.5.12), which refuses any other (E4122).
///
/// The server also sends grants that only let the person view the form's
/// records (`getAccessibleForms`): their form shows its records and is
/// never offered to add.
bool grantAllowsAdding(AssignmentForm grant) =>
    grant.canAddSubmissions == true || grant.canEditSubmissions == true;

/// [grantAllowsAdding] as a condition on the stored grants.
Expression<bool> grantAllowsAddingWhere($AssignmentFormsTable grants) =>
    grants.canAddSubmissions.equals(true) |
    grants.canEditSubmissions.equals(true);

/// Whether [assignmentId]'s grant of [formId] lets the person make a new
/// record there ([grantAllowsAdding]); false when there is no grant.
Future<bool> canAddRecord(
  AppDatabase db, {
  required String assignmentId,
  required String formId,
}) async {
  final grants = db.assignmentForms;
  final grant = await (db.select(grants)
        ..where((g) =>
            g.assignment.equals(assignmentId) & g.form.equals(formId)))
      .getSingleOrNull();
  return grant != null && grantAllowsAdding(grant);
}
