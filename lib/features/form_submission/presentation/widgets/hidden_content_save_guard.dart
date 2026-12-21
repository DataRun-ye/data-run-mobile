import 'package:datarunmobile/features/form_submission/application/element/form_instance.dart';
import 'package:datarunmobile/features/form_submission/application/hidden_stored_content.dart';
import 'package:datarunmobile/generated/l10n.dart';
import 'package:flutter/material.dart';

/// Before a save of [formInstance]: when it would delete content the record
/// holds as stored that a rule now hides ([FormInstance.hiddenStoredContent]),
/// asks, naming each ([HiddenContentSaveDialog]). Returns whether to save:
/// at once when nothing would be deleted; else only on «احذفها واحفظ».
/// «متابعة التعديل», the default, a tap outside or back: no save.
Future<bool> confirmSaveDeletingHidden(
    BuildContext context, FormInstance formInstance) async {
  final hidden = await formInstance.hiddenStoredContent();
  if (hidden.isEmpty) return true;
  if (!context.mounted) return false;
  final save = await showDialog<bool>(
    context: context,
    builder: (_) => HiddenContentSaveDialog(hidden: hidden),
  );
  return save == true;
}

/// The form screen's save (its save button, and back with errors or
/// edits): asks first ([confirmSaveDeletingHidden]), then saves. Returns
/// whether it saved; the form stays open, unsaved, when not.
Future<bool> saveFormAskingFirst(
    BuildContext context, FormInstance formInstance) async {
  if (!await confirmSaveDeletingHidden(context, formInstance)) return false;
  await formInstance.saveFormData();
  return true;
}

/// Says what a save would delete because a rule hides it: each element by
/// its label, a repeat's rows or the rows a field goes from, and the
/// fields whose answers hide it. «متابعة التعديل» is the default.
class HiddenContentSaveDialog extends StatelessWidget {
  const HiddenContentSaveDialog({super.key, required this.hidden});

  final List<HiddenStoredContent> hidden;

  static String line(HiddenStoredContent content, S s) {
    final what = content.isRepeat
        ? '${content.label} (${s.hiddenDropRows(content.rows)})'
        : content.rows > 0
            ? '${content.label} ${s.hiddenDropInRows(content.rows)}'
            : content.label;
    final by = content.hiddenBy;
    return by.isEmpty
        ? what
        : '$what${s.listSeparator}'
            '${s.hiddenDropBecause(by.join(s.listSeparator))}';
  }

  @override
  Widget build(BuildContext context) {
    final s = S.of(context);
    final colors = Theme.of(context).colorScheme;
    return AlertDialog(
      key: const ValueKey('hidden-content-save'),
      scrollable: true,
      icon: Icon(Icons.warning_amber_rounded, color: colors.error),
      title: Text(s.hiddenDropTitle),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(s.hiddenDropIntro),
          const SizedBox(height: 8),
          for (final content in hidden)
            Padding(
              padding: const EdgeInsetsDirectional.only(top: 6),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('• '),
                  Expanded(child: Text(line(content, s))),
                ],
              ),
            ),
        ],
      ),
      actions: [
        TextButton(
          key: const ValueKey('hidden-content-delete-and-save'),
          style: TextButton.styleFrom(foregroundColor: colors.error),
          onPressed: () => Navigator.of(context).pop(true),
          child: Text(s.hiddenDropDeleteAndSave),
        ),
        FilledButton(
          key: const ValueKey('hidden-content-keep-editing'),
          autofocus: true,
          onPressed: () => Navigator.of(context).pop(false),
          child: Text(s.hiddenDropKeepEditing),
        ),
      ],
    );
  }
}
