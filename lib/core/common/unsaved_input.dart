/// The questions an edit surface asks before a way out drops input not
/// yet applied, one for every surface: before it closes
/// ([askToLeaveUnsaved]), and before «حذف الصف» takes the row with it
/// ([askToDeleteUnsaved]). Material's full-screen dialogs ask so before a
/// discard, and Apple's sheets before a swipe takes changes away.
library;

import 'package:datarunmobile/core/common/confirmation_service.dart';
import 'package:datarunmobile/generated/l10n.dart';
import 'package:flutter/material.dart';

/// The answer to [askToLeaveUnsaved].
enum LeaveUnsavedAnswer {
  /// «متابعة التعديل», a tap outside it or back: the surface stays open,
  /// its input in it.
  keepEditing,

  /// «خروج دون حفظ»: the surface closes, its input not applied.
  leave,

  /// «حفظ», where offered: the surface saves, and closes once saved.
  save,
}

/// «تغييرات غير محفوظة»: whether to leave an edit surface without applying
/// what it holds. «هل تريد الخروج دون حفظ؟», with «متابعة التعديل» and
/// «خروج دون حفظ», and «حفظ» where [canSave]. It asks over the app's whole
/// window, and returns once it has gone from it, so that the surface
/// closes after it.
Future<LeaveUnsavedAnswer> askToLeaveUnsaved(BuildContext context,
    {bool canSave = false}) async {
  final navigator = Navigator.of(context, rootNavigator: true);
  final route = DialogRoute<LeaveUnsavedAnswer>(
    context: context,
    themes: InheritedTheme.capture(from: context, to: navigator.context),
    builder: (dialogContext) {
      final s = S.of(dialogContext);
      void answer(LeaveUnsavedAnswer answer) =>
          Navigator.pop(dialogContext, answer);
      return AlertDialog(
        title: Text(s.unsavedChangesWarning),
        content: Text(s.closeWithoutSaving),
        actions: [
          TextButton(
            onPressed: () => answer(LeaveUnsavedAnswer.keepEditing),
            child: Text(s.keepEditing),
          ),
          TextButton(
            onPressed: () => answer(LeaveUnsavedAnswer.leave),
            child: Text(s.discard),
          ),
          if (canSave)
            FilledButton(
              onPressed: () => answer(LeaveUnsavedAnswer.save),
              child: Text(s.saveAndClose),
            ),
        ],
      );
    },
  );
  final answer = await navigator.push(route);
  await route.completed;
  return answer ?? LeaveUnsavedAnswer.keepEditing;
}

/// «تغييرات غير محفوظة»: whether «حذف الصف» takes the row with an edit not
/// saved, which the delete's «تراجع» does not put back; true once «حذف».
/// «متابعة التعديل» goes back to the edit, as [askToLeaveUnsaved]'s does.
Future<bool> askToDeleteUnsaved(BuildContext context) {
  final s = S.of(context);
  return askToConfirm(
    context: context,
    title: s.unsavedChangesWarning,
    body: s.deleteRowWithoutSaving,
    confirmLabel: s.delete,
    cancelLabel: s.keepEditing,
  );
}
