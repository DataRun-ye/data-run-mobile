import 'package:datarunmobile/features/form_submission/application/element/form_instance.dart';
import 'package:datarunmobile/features/form_submission/application/hidden_stored_content.dart';
import 'package:datarunmobile/generated/l10n.dart';
import 'package:flutter/material.dart';

/// What the person answers when a save would delete content a rule hides.
enum HiddenContentAnswer {
  /// Save: nothing would be deleted, or «احذفها واحفظ».
  save,

  /// «متابعة التعديل», the default, a tap outside or back: nothing is
  /// written; the form or the row stays open as it was.
  keepEditing,

  /// «اخرج دون حفظ», offered on the form screen's back only: nothing is
  /// written and the form closes; the record stays as last saved.
  leaveUnsaved,
}

/// Before a save of [formInstance]: when it would delete content the record
/// holds as stored that a rule now hides ([FormInstance.hiddenStoredContent]),
/// asks, naming each ([HiddenContentSaveDialog]). Answers
/// [HiddenContentAnswer.save] at once when nothing would be deleted. With
/// [leaving] (the form screen's back) it also offers to leave without
/// saving.
Future<HiddenContentAnswer> askBeforeDeletingHidden(
    BuildContext context, FormInstance formInstance,
    {bool leaving = false}) async {
  final hidden = await formInstance.hiddenStoredContent();
  if (hidden.isEmpty) return HiddenContentAnswer.save;
  if (!context.mounted) return HiddenContentAnswer.keepEditing;
  final answer = await showDialog<HiddenContentAnswer>(
    context: context,
    builder: (_) => HiddenContentSaveDialog(hidden: hidden, leaving: leaving),
  );
  return answer ?? HiddenContentAnswer.keepEditing;
}

/// The row editor's save: whether to save ([askBeforeDeletingHidden]),
/// at once when nothing would be deleted, else only on «احذفها واحفظ».
Future<bool> confirmSaveDeletingHidden(
        BuildContext context, FormInstance formInstance) async =>
    await askBeforeDeletingHidden(context, formInstance) ==
    HiddenContentAnswer.save;

/// The form screen's save (its save button, and back with errors or edits,
/// [leaving]): asks first ([askBeforeDeletingHidden]), then saves on
/// [HiddenContentAnswer.save]. Returns the answer; the form stays open,
/// unsaved, on [HiddenContentAnswer.keepEditing].
Future<HiddenContentAnswer> saveFormAskingFirst(
    BuildContext context, FormInstance formInstance,
    {bool leaving = false}) async {
  final answer =
      await askBeforeDeletingHidden(context, formInstance, leaving: leaving);
  if (answer == HiddenContentAnswer.save) await formInstance.saveFormData();
  return answer;
}

/// Says what a save would delete because a rule hides it: each element by
/// its label, a repeat's rows or the rows a field goes from, a section's
/// repeats with their rows, and the fields whose answers hide it; then how
/// to keep it. «متابعة التعديل» is the default. With [leaving], «اخرج دون
/// حفظ» too, and what it keeps.
class HiddenContentSaveDialog extends StatelessWidget {
  const HiddenContentSaveDialog(
      {super.key, required this.hidden, this.leaving = false});

  final List<HiddenStoredContent> hidden;

  /// The form screen's back asks: leaving without saving is offered.
  final bool leaving;

  static String line(HiddenStoredContent content, S s) {
    final element = content.isRepeat
        ? '${content.label} (${s.hiddenDropRows(content.rows)})'
        : content.rows > 0
            ? '${content.label} ${s.hiddenDropInRows(content.rows)}'
            : content.label;
    // A section names the repeats in it, each with the rows that go.
    final repeats = content.repeats;
    final what = repeats.isEmpty
        ? element
        : '$element: ${[
            for (final repeat in repeats)
              '${repeat.label} (${s.hiddenDropRows(repeat.rows)})',
          ].join(s.listSeparator)}';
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
          const SizedBox(height: 12),
          Text(s.hiddenDropKeepHow),
          if (leaving) ...[
            const SizedBox(height: 8),
            Text(s.hiddenDropLeaveNote),
          ],
        ],
      ),
      // Stacked on a narrow screen, the default reads first.
      actionsOverflowDirection: VerticalDirection.up,
      actions: [
        if (leaving)
          TextButton(
            key: const ValueKey('hidden-content-leave'),
            onPressed: () =>
                Navigator.of(context).pop(HiddenContentAnswer.leaveUnsaved),
            child: Text(s.hiddenDropLeave),
          ),
        TextButton(
          key: const ValueKey('hidden-content-delete-and-save'),
          style: TextButton.styleFrom(foregroundColor: colors.error),
          onPressed: () => Navigator.of(context).pop(HiddenContentAnswer.save),
          child: Text(s.hiddenDropDeleteAndSave),
        ),
        FilledButton(
          key: const ValueKey('hidden-content-keep-editing'),
          autofocus: true,
          onPressed: () =>
              Navigator.of(context).pop(HiddenContentAnswer.keepEditing),
          child: Text(s.hiddenDropKeepEditing),
        ),
      ],
    );
  }
}
