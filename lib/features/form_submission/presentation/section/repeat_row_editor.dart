import 'package:datarunmobile/commons/errors_management/d_exception_reporter.dart';
import 'package:datarunmobile/features/form_submission/application/element/form_element.dart';
import 'package:datarunmobile/features/form_submission/application/element/form_instance.dart';
import 'package:datarunmobile/features/form_submission/application/repeat_row_edit_session.dart';
import 'package:datarunmobile/features/form_submission/presentation/section/edit_row_screen.dart';
import 'package:datarunmobile/features/form_submission/presentation/section/repeat_row_edit_result.dart';
import 'package:datarunmobile/features/form_submission/presentation/section/repeat_row_edit_session_scope.dart';
import 'package:datarunmobile/features/form_submission/presentation/widgets/form_metadata_inherit_widget.dart';
import 'package:datarunmobile/features/form_submission/presentation/widgets/hidden_content_save_guard.dart';
import 'package:datarunmobile/generated/l10n.dart';
import 'package:flutter/material.dart';
import 'package:reactive_forms/reactive_forms.dart';

/// Opens [row] of [parent] in the row editor ([EditRowScreen]), its
/// controls built for it and put away after: the repeat's table opens it,
/// and so does the scan screen for a row the scan could not fill whole.
/// Its save asks first about what a rule would delete inside the row
/// ([saveRowAskingFirst]); [onRowsChanged] follows each save and the
/// editor's close. Returns how it was closed.
Future<RepeatRowEditResult?> editRepeatRow(
  BuildContext context,
  FormInstance formInstance,
  RepeatSection parent,
  RepeatItemInstance row, {
  required bool isNew,
  bool? formWasDirtyBeforeEdit,
  bool? formWasTouchedBeforeEdit,
  VoidCallback? onRowsChanged,
}) async {
  final enclosingSession = RepeatRowEditSessionScope.maybeOf(context);
  formInstance.materializeRepeatItem(row);
  final session = RepeatRowEditSession(
    formInstance: formInstance,
    parent: parent,
    item: row,
    isNew: isNew,
    formWasDirtyBeforeEdit: formWasDirtyBeforeEdit,
    formWasTouchedBeforeEdit: formWasTouchedBeforeEdit,
  );
  RepeatRowEditResult? action;
  final navigator = Navigator.of(context);
  final route = MaterialPageRoute<RepeatRowEditResult>(
    builder: (_) => FormMetadataWidget(
      formMetadata: formInstance.formMetadata,
      child: ReactiveForm(
        formGroup: row.elementControl,
        child: Builder(builder: (context) {
          final title = S
              .of(context)
              .editRowTitle(parent.template.itemTitle ?? parent.label);

          return EditRowScreen(
            title: title,
            item: row,
            session: session,
            onSave: () async {
              // A save of the record deletes what a rule hides; asked
              // first. A row of a row saves with its row, later.
              if (!await saveRowAskingFirst(context, session,
                  enclosingSession: enclosingSession)) {
                return false;
              }
              onRowsChanged?.call();
              return true;
            },
            onSaveError: (error, stackTrace) {
              DExceptionReporter.instance.report(
                error,
                stackTrace: stackTrace,
                showToUser: true,
              );
            },
          );
        }),
      ),
    ),
  );
  try {
    action = await navigator.push(route);
    await route.completed;
  } finally {
    if (action == RepeatRowEditResult.discarded) {
      session.discard();
    } else {
      formInstance.dematerializeRepeatItem(row);
    }
    onRowsChanged?.call();
  }
  return action;
}
