import 'package:datarunmobile/commons/custom_widgets/assignment_picker.dart';
import 'package:datarunmobile/data/record_placement.dart';
import 'package:datarunmobile/database/app_database.dart';
import 'package:datarunmobile/generated/l10n.dart';
import 'package:flutter/material.dart';

/// A place as one line of text: its name and code, then its parents, root
/// first.
String placeLineText(PlaceLine line) => [
      line.nameAndCode,
      if (line.parents.isNotEmpty) ' — ${line.parents.join(' › ')}',
    ].join();

/// The record's place on the form screen, whatever its level: its name and
/// code, then its parents. Nothing while it is read, and nothing for a
/// record without a place on the phone.
class RecordPlaceBar extends StatefulWidget {
  const RecordPlaceBar({
    super.key,
    required this.database,
    required this.assignmentId,
  });

  final AppDatabase database;
  final String assignmentId;

  @override
  State<RecordPlaceBar> createState() => _RecordPlaceBarState();
}

class _RecordPlaceBarState extends State<RecordPlaceBar> {
  late Future<PlaceLine?> _line = _read();

  Future<PlaceLine?> _read() =>
      RecordPlacement(widget.database).placeLineOf(
        assignmentId: widget.assignmentId,
      );

  @override
  void didUpdateWidget(RecordPlaceBar oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.assignmentId != widget.assignmentId) {
      _line = _read();
    }
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<PlaceLine?>(
      future: _line,
      builder: (context, snapshot) {
        final line = snapshot.data;
        if (line == null) return const SizedBox.shrink();
        final theme = Theme.of(context);
        final colors = theme.colorScheme;
        final title = line.nameAndCode;
        return Semantics(
          container: true,
          label: '${S.of(context).place}: ${placeLineText(line)}',
          excludeSemantics: true,
          child: Tooltip(
            message: placeLineText(line),
            child: Material(
              key: const ValueKey('record-place-bar'),
              color: colors.secondaryContainer,
              child: Padding(
                padding:
                    const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
                child: Row(
                  children: [
                    Icon(Icons.place_outlined,
                        size: 20, color: colors.onSecondaryContainer),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            title,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: theme.textTheme.titleSmall?.copyWith(
                                color: colors.onSecondaryContainer,
                                fontWeight: FontWeight.bold),
                          ),
                          if (line.parents.isNotEmpty)
                            Text(
                              line.parents.join(' › '),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: theme.textTheme.bodySmall?.copyWith(
                                  color: colors.onSecondaryContainer),
                            ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}

enum _PlaceAnswer { start, another }

/// Before a new record of [formId] is made on [assignmentId]: when its form
/// has a list field and the place has no list from the server on the phone
/// ([RecordPlacement.newRecordNeedsPlaceCheck]), asks once whether the
/// place is right, naming it, with «ابدأ» or «اختر مكانًا آخر»: the
/// assignments the person may add the form on (the add rules), searched by
/// place. A place chosen there is checked the same
/// way. Returns the assignment to make the record on, or null when the
/// person backs out: then no record is made.
Future<String?> confirmNewRecordPlace(
  BuildContext context, {
  required AppDatabase database,
  required String formId,
  required String assignmentId,
}) async {
  final placement = RecordPlacement(database);
  var assignment = assignmentId;
  while (true) {
    if (!await placement.newRecordNeedsPlaceCheck(
        assignmentId: assignment, formId: formId)) {
      return assignment;
    }
    final line = await placement.placeLineOf(assignmentId: assignment);
    if (line == null || !context.mounted) return assignment;
    final answer = await showDialog<_PlaceAnswer>(
      context: context,
      builder: (context) => _PlaceCheckDialog(line: line),
    );
    if (answer == null || !context.mounted) return null;
    if (answer == _PlaceAnswer.start) return assignment;

    final others =
        await placement.otherTargets(assignmentId: assignment, formId: formId);
    if (!context.mounted) return null;
    if (others.isEmpty) {
      ScaffoldMessenger.maybeOf(context)?.showSnackBar(
          SnackBar(content: Text(S.of(context).placeCheckNoOther)));
      continue;
    }
    final picked = await pickAssignment(context, others);
    if (!context.mounted) return null;
    if (picked != null) assignment = picked;
  }
}

class _PlaceCheckDialog extends StatelessWidget {
  const _PlaceCheckDialog({required this.line});

  final PlaceLine line;

  @override
  Widget build(BuildContext context) {
    final s = S.of(context);
    final theme = Theme.of(context);
    return AlertDialog(
      key: const ValueKey('place-check'),
      scrollable: true,
      icon: const Icon(Icons.place_outlined),
      title: Text(s.placeCheckTitle),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(s.placeCheckRecordingIn(placeLineText(line)),
              style: theme.textTheme.titleMedium),
          const SizedBox(height: 12),
          Text(s.placeCheckNoList, style: theme.textTheme.bodyMedium),
        ],
      ),
      actions: [
        TextButton(
          key: const ValueKey('place-check-another'),
          onPressed: () => Navigator.of(context).pop(_PlaceAnswer.another),
          child: Text(s.placeCheckChooseAnother),
        ),
        FilledButton(
          key: const ValueKey('place-check-start'),
          onPressed: () => Navigator.of(context).pop(_PlaceAnswer.start),
          child: Text(s.placeCheckStart),
        ),
      ],
    );
  }
}
