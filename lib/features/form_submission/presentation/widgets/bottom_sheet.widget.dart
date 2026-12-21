import 'package:datarunmobile/data/model/bottom_sheet_content_model.data.dart';
import 'package:datarunmobile/features/form_submission/presentation/widgets/form_completion_dialog.dart';
import 'package:datarunmobile/generated/l10n.dart';
import 'package:flutter/material.dart';

class QBottomSheetDialog extends StatelessWidget {
  const QBottomSheetDialog({
    super.key,
    required this.completionDialogModel,
    this.onItemWithErrorClicked,
  });

  final FormCompletionDialog completionDialogModel;
  final Function(String? path)? onItemWithErrorClicked;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    // Fields to check first: the sheet's sign is the error's; ready to mark
    // final, the primary's.
    final errors = completionDialogModel.mainButton.action ==
        FormBottomDialogActionType.CheckFields;

    return Padding(
      padding: const EdgeInsets.all(16.0),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          Icon(
            completionDialogModel.bottomSheetContentModel.icon,
            size: 30,
            color: errors ? cs.error : cs.primary,
          ),
          const SizedBox(height: 8),
          Text(
            completionDialogModel.bottomSheetContentModel.title,
            style: Theme.of(context).textTheme.titleLarge,
          ),
          const SizedBox(height: 30),
          Flexible(
            child: SingleChildScrollView(
              child: Padding(
                padding: const EdgeInsets.all(8.0),
                child: Column(
                  children: [
                    // A repeat that shows and holds no row, named before the
                    // record is marked final with the next step: a soft
                    // warning, never a block (temporary, until a form can
                    // declare a minimum), in the scheme's tertiary pair, as the
                    // login's notice, not the error's. They scroll with the
                    // rest: several, at a large text size, outgrew the sheet.
                    for (final label in completionDialogModel.emptyRepeats)
                      Container(
                        key: ValueKey('empty-repeat-$label'),
                        margin: const EdgeInsets.only(bottom: 8),
                        padding: const EdgeInsets.symmetric(
                            horizontal: 12, vertical: 8),
                        decoration: BoxDecoration(
                          color: cs.tertiaryContainer,
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Row(
                          children: [
                            Icon(Icons.info_outline,
                                color: cs.onTertiaryContainer),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(S.of(context).repeatEmpty(label),
                                  style:
                                      TextStyle(color: cs.onTertiaryContainer)),
                            ),
                          ],
                        ),
                      ),
                    ...switch (
                        completionDialogModel.bottomSheetContentModel.body) {
                      MessageBody(:final message) => [
                          Text(
                            message,
                            style: const TextStyle(fontSize: 16.0),
                          )
                        ],
                      ErrorsBody(:final fieldsWithIssues) =>
                        fieldsWithIssues.entries.toList().map((sectionEntry) {
                          final sectionName = sectionEntry.key;
                          final fieldErrors = sectionEntry.value;

                          return ExpansionTile(
                            initiallyExpanded: true,
                            title: Text(
                              sectionName,
                              style: TextStyle(
                                  color: cs.error, fontWeight: FontWeight.bold),
                            ),
                            children: fieldErrors.map((fieldEntry) {
                              return ListTile(
                                dense: true,
                                leading: Icon(Icons.error, color: cs.error),
                                title: GestureDetector(
                                  onTap: () {
                                    Feedback.wrapForTap(
                                        onItemWithErrorClicked
                                            ?.call(fieldEntry.fieldPath),
                                        context);
                                    // onItemWithErrorClicked
                                    //     ?.call(fieldEntry.fieldPath);
                                  },
                                  child: Wrap(
                                    spacing: 4,
                                    runSpacing: 4,
                                    children: [
                                      Text('${fieldEntry.fieldName}: ',
                                          style: Theme.of(context)
                                              .textTheme
                                              .labelLarge),
                                      Text('${fieldEntry.message}',
                                          style: Theme.of(context)
                                              .textTheme
                                              .bodyMedium
                                              ?.copyWith(color: cs.error)),
                                    ],
                                  ),
                                ),
                              );
                            }).toList(),
                          );
                        }).toList(),
                      _ => const <Widget>[],
                    },
                  ],
                ),
              ),
            ),
          ),
          const SizedBox(height: 20),
          // Buttons with spacing
          Wrap(
            // mainAxisAlignment: MainAxisAlignment.spaceEvenly,
            spacing: 4,
            runSpacing: 4,
            children: <Widget>[
              _buildButton(context, completionDialogModel.secondaryButton,
                  primary: false),
              _buildButton(context, completionDialogModel.mainButton,
                  primary: true),
            ],
          ),
          const SizedBox(height: 10),
        ],
      ),
    );
  }

  /// The record's next step is the one primary, a filled button in the
  /// scheme's primary pair; the way out an outlined one. Both take the
  /// theme's colours, readable as painted in either theme (white on green
  /// and on grey read under 3:1).
  Widget _buildButton(BuildContext context, FormCompletionButton button,
      {required bool primary}) {
    void choose() => Navigator.pop(context, button.action);
    final icon = button.buttonStyle.iconData;
    final label = Text(button.buttonStyle.text);
    if (primary) {
      return icon == null
          ? FilledButton(onPressed: choose, child: label)
          : FilledButton.icon(
              onPressed: choose, icon: Icon(icon), label: label);
    }
    return icon == null
        ? OutlinedButton(onPressed: choose, child: label)
        : OutlinedButton.icon(
            onPressed: choose, icon: Icon(icon), label: label);
  }
}
