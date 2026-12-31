import 'package:datarunmobile/core/logging/new_app_logging.dart';
import 'package:datarunmobile/database/app_database.dart';
import 'package:datarunmobile/features/form_submission/application/element/form_element.dart';
import 'package:datarunmobile/features/form_submission/application/element/form_instance.dart';
import 'package:datarunmobile/features/form_submission/application/hidden_stored_content.dart';
import 'package:datarunmobile/features/form_submission/application/repeat_row_edit_session.dart';
import 'package:datarunmobile/generated/l10n.dart';
import 'package:flutter/material.dart';

/// What the person answers when a save would delete content a rule hides.
enum HiddenContentAnswer {
  /// Save: nothing would be deleted, or «احذفها واحفظ».
  save,

  /// «متابعة التعديل», the default, a tap outside or back: nothing is
  /// written; the form or the row stays open as it was.
  keepEditing,

  /// «اخرج دون حفظ», offered on the form screen's back, and on its save
  /// button when the question cannot be computed: nothing is written and
  /// the form closes; the record stays as last saved.
  leaveUnsaved,
}

/// Before a save of [formInstance]: when it would delete repeat rows the
/// record holds as stored that a rule now hides
/// ([FormInstance.hiddenContentIn]; a hidden field's value goes silently),
/// asks, naming each ([HiddenContentSaveDialog]). Within a row ([within],
/// the row editor), only what lies inside that row. Answers
/// [HiddenContentAnswer.save] at once when nothing would be deleted, with
/// the record as stored: read once, for the question and the save that
/// follows at once. With [leaving] (the form screen's back) it also offers
/// to leave without saving.
///
/// When the question cannot be computed (the record cannot be read back,
/// or holds what the form cannot walk), nothing is saved: the person is
/// told so ([HiddenContentCheckFailedDialog]), and, on the form screen
/// ([formScreen]), offered to leave without saving; never a button that
/// does nothing.
Future<({HiddenContentAnswer answer, DataInstance? stored})> _ask(
    BuildContext context, FormInstance formInstance,
    {bool leaving = false,
    bool formScreen = false,
    RepeatItemInstance? within}) async {
  final DataInstance? stored;
  final List<HiddenStoredContent> hidden;
  try {
    stored = await formInstance.readStored();
    hidden = formInstance.hiddenContentIn(stored, within: within);
  } catch (error, stackTrace) {
    logError('A save could not tell what it would delete; nothing was saved',
        data: {'error': '$error'}, stackTrace: stackTrace);
    if (!context.mounted) {
      return (answer: HiddenContentAnswer.keepEditing, stored: null);
    }
    final answer = await showDialog<HiddenContentAnswer>(
      context: context,
      builder: (_) => HiddenContentCheckFailedDialog(leaving: formScreen),
    );
    return (answer: answer ?? HiddenContentAnswer.keepEditing, stored: null);
  }
  if (hidden.isEmpty) return (answer: HiddenContentAnswer.save, stored: stored);
  if (!context.mounted) {
    return (answer: HiddenContentAnswer.keepEditing, stored: null);
  }
  final answer = await showDialog<HiddenContentAnswer>(
    context: context,
    builder: (_) => HiddenContentSaveDialog(hidden: hidden, leaving: leaving),
  );
  // The person took their time: the save reads the record again.
  return (answer: answer ?? HiddenContentAnswer.keepEditing, stored: null);
}

/// The row editor's save of [session]'s row: asks first about what lies
/// inside the row ([_ask]), then saves on [HiddenContentAnswer.save],
/// keeping all else as stored. A row of a row saves with its row
/// ([enclosingSession]), later, so only the outer row's save asks. Returns
/// whether it saved; the row editor stays open when not.
Future<bool> saveRowAskingFirst(
    BuildContext context, RepeatRowEditSession session,
    {RepeatRowEditSession? enclosingSession}) async {
  if (enclosingSession != null) {
    await session.save(enclosingSession: enclosingSession);
    return true;
  }
  // Only what lies inside the row: its save keeps all else as stored.
  final (:answer, :stored) =
      await _ask(context, session.formInstance, within: session.item);
  if (answer != HiddenContentAnswer.save) return false;
  await session.save(stored: stored);
  return true;
}

/// A change to [row] saved apart from its editor (the scan screen's count,
/// its row never open for editing): asks first about what lies inside the
/// row ([_ask]), then saves on [HiddenContentAnswer.save], keeping all else
/// as stored. Returns whether it saved.
Future<bool> saveRowChangeAskingFirst(BuildContext context,
    FormInstance formInstance, RepeatItemInstance row) async {
  final (:answer, :stored) = await _ask(context, formInstance, within: row);
  if (answer != HiddenContentAnswer.save) return false;
  await formInstance.saveFormData(stored: stored, within: row);
  return true;
}

/// The form screen's save (its save button, and back with errors or edits,
/// [leaving]): asks first ([_ask]), then saves on
/// [HiddenContentAnswer.save]. Returns the answer; the form stays open,
/// unsaved, on [HiddenContentAnswer.keepEditing].
Future<HiddenContentAnswer> saveFormAskingFirst(
    BuildContext context, FormInstance formInstance,
    {bool leaving = false}) async {
  final (:answer, :stored) =
      await _ask(context, formInstance, leaving: leaving, formScreen: true);
  if (answer == HiddenContentAnswer.save) {
    await formInstance.saveFormData(stored: stored);
  }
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

/// Says that a save could not tell what it would delete, so saved nothing,
/// and what to do. «متابعة التعديل» is the default; with [leaving] (the
/// form screen), «اخرج دون حفظ» too.
class HiddenContentCheckFailedDialog extends StatelessWidget {
  const HiddenContentCheckFailedDialog({super.key, this.leaving = false});

  final bool leaving;

  @override
  Widget build(BuildContext context) {
    final s = S.of(context);
    final colors = Theme.of(context).colorScheme;
    return AlertDialog(
      key: const ValueKey('hidden-content-check-failed'),
      scrollable: true,
      icon: Icon(Icons.error_outline, color: colors.error),
      title: Text(s.hiddenCheckFailedTitle),
      content: Text(s.hiddenCheckFailedBody),
      actionsOverflowDirection: VerticalDirection.up,
      actions: [
        if (leaving)
          TextButton(
            key: const ValueKey('hidden-content-leave'),
            onPressed: () =>
                Navigator.of(context).pop(HiddenContentAnswer.leaveUnsaved),
            child: Text(s.hiddenDropLeave),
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
