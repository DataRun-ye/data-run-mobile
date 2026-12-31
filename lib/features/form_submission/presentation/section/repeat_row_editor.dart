import 'dart:async';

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
///
/// With [onDelete], the editor offers «حذف الصف» for a row the record holds
/// already (a row just added, [isNew], goes with back). The opener's
/// [confirmDelete], if it asks, asks while the editor is still open: a no
/// leaves the editor as it was, its edit in it. Once yes, or at once
/// without one, the editor closes, an edit not saved goes as a discard
/// takes it ([RepeatRowEditSession.discard]), and [onDelete] deletes the
/// row as the record holds it, as its opener's own delete does: the scan
/// screen's at once, with «تراجع»; the table's once its confirm said yes.
Future<RepeatRowEditResult?> editRepeatRow(
  BuildContext context,
  FormInstance formInstance,
  RepeatSection parent,
  RepeatItemInstance row, {
  required bool isNew,
  bool? formWasDirtyBeforeEdit,
  bool? formWasTouchedBeforeEdit,
  VoidCallback? onRowsChanged,
  Future<bool> Function()? confirmDelete,
  FutureOr<void> Function(RepeatItemInstance row)? onDelete,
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
          final title =
              '${S.of(context).editItem}: ${parent.template.itemTitle ?? parent.label}';

          return EditRowScreen(
            title: title,
            item: row,
            session: session,
            canDelete: onDelete != null && !isNew,
            confirmDelete: confirmDelete,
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
    switch (action) {
      case RepeatRowEditResult.discarded:
        session.discard();
      case RepeatRowEditResult.deleted:
        // The row as the record holds it goes, and an undo puts it back
        // so: an edit not saved is discarded first.
        final stored = session.hasChanges ? session.discard() : null;
        if (stored == null) formInstance.dematerializeRepeatItem(row);
        await onDelete!(stored ?? row);
      case RepeatRowEditResult.saved ||
            RepeatRowEditResult.savedAndAddAnother ||
            null:
        formInstance.dematerializeRepeatItem(row);
    }
    onRowsChanged?.call();
  }
  return action;
}
