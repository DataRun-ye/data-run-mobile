import 'dart:async';

import 'package:datarunmobile/generated/l10n.dart';
import 'package:flutter/material.dart';
import 'package:injectable/injectable.dart';

@lazySingleton
class ConfirmationService {
  Future<bool> confirmAndExecute({
    required BuildContext context,
    required String title,
    required String body,
    required String confirmLabel,
    required FutureOr<void> Function() action,
  }) =>
      withConfirmation(
        context: context,
        title: title,
        body: body,
        confirmLabel: confirmLabel,
        onConfirmed: action,
      );
}

/// Shows a confirmation dialog: true once confirmed, false on its cancel
/// or when it is dismissed. Its cancel says [cancelLabel], or «إلغاء» when
/// none is given: a question about an edit not saved names the way back to
/// it, «متابعة التعديل». Its body is whole, scrolling within half the
/// window where it is longer. It reads its words and its room from its own
/// context, and its buttons close it from there, so it closes wherever it
/// was pushed and follows its window as that changes.
Future<bool> askToConfirm({
  required BuildContext context,
  required String title,
  required String body,
  required String confirmLabel,
  String? cancelLabel,
}) async =>
    await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(title),
        content: ConstrainedBox(
          constraints: BoxConstraints(
              maxHeight: MediaQuery.sizeOf(dialogContext).height * 0.5),
          // The body whole, in the dialog's words: where it is longer than
          // its room, it scrolls, never cut at a number of lines.
          child: SingleChildScrollView(child: Text(body)),
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(false),
              child: Text(cancelLabel ?? S.of(dialogContext).cancel)),
          ElevatedButton(
              onPressed: () => Navigator.of(dialogContext).pop(true),
              child: Text(confirmLabel)),
        ],
      ),
    ) ??
    false;

/// Shows a confirmation dialog and, if confirmed, runs [onConfirmed].
/// Returns true if the action ran, false otherwise.
Future<bool> withConfirmation({
  required BuildContext context,
  required String title,
  required String body,
  required String confirmLabel,
  required FutureOr<void> Function() onConfirmed,
}) async {
  if (!await askToConfirm(
      context: context, title: title, body: body, confirmLabel: confirmLabel)) {
    return false;
  }
  await onConfirmed();
  return true;
}
