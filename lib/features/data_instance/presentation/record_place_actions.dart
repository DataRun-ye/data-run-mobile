import 'package:datarunmobile/commons/custom_widgets/assignment_picker.dart';
import 'package:datarunmobile/data/record_placement.dart';
import 'package:datarunmobile/database/app_database.dart';
import 'package:datarunmobile/features/form_submission/presentation/record_place.dart';
import 'package:datarunmobile/generated/l10n.dart';
import 'package:flutter/material.dart';

/// Why a record, or part of it, cannot change place, in the person's
/// language, saying what to do.
String placementBlockText(PlacementBlock block) {
  final s = S.current;
  String names() => block.names.length <= 3
      ? block.names.join('، ')
      : '${block.names.take(3).join('، ')}…';
  return switch (block.kind) {
    PlacementBlockKind.notAllowed => s.placementNotAllowed,
    PlacementBlockKind.unreadable => s.placementUnreadable,
    PlacementBlockKind.notOffered => s.placementNotOffered,
    PlacementBlockKind.placeListEntries => s.placementListEntries(names()),
    PlacementBlockKind.sharedEntries => s.placementSharedEntries(names()),
    PlacementBlockKind.rowsChoice => s.placementRowsChoice,
  };
}

/// Says why the change cannot be made, every reason on its own line.
Future<void> showPlacementBlocks(
    BuildContext context, List<PlacementBlock> blocks) {
  return showDialog<void>(
    context: context,
    builder: (context) => AlertDialog(
      key: const ValueKey('placement-blocked'),
      scrollable: true,
      icon: const Icon(Icons.block),
      title: Text(S.of(context).placementBlockedTitle),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          for (final block in blocks)
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Text(placementBlockText(block)),
            ),
        ],
      ),
      actions: [
        FilledButton(
          onPressed: () => Navigator.of(context).pop(),
          child: Text(MaterialLocalizations.of(context).okButtonLabel),
        ),
      ],
    ),
  );
}

/// Asks to confirm a change of place: [title], what it does ([lines]),
/// cancel or [action]. True when confirmed.
Future<bool> confirmPlacement(
  BuildContext context, {
  required String title,
  required List<String> lines,
  required String action,
  required Key actionKey,
}) async =>
    await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        key: const ValueKey('placement-confirm'),
        scrollable: true,
        icon: const Icon(Icons.edit_location_alt_outlined),
        title: Text(title),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            for (final (i, line) in lines.indexed)
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Text(line,
                    style: i == 0
                        ? Theme.of(context).textTheme.titleMedium
                        : null),
              ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: Text(MaterialLocalizations.of(context).cancelButtonLabel),
          ),
          FilledButton(
            key: actionKey,
            onPressed: () => Navigator.of(context).pop(true),
            child: Text(action),
          ),
        ],
      ),
    ) ??
    false;

/// Moves the record [recordId] to another place, tap by tap: the places the
/// add rules offer its form on, searched by place and team; what blocks
/// it, said plainly; else one confirmation naming the new place and how
/// many entries added on this phone go with it. True when it moved.
Future<bool> moveRecordToAnotherPlace(
  BuildContext context, {
  required AppDatabase database,
  required String recordId,
}) async {
  final placement = RecordPlacement(database);
  final record = await database.dataInstancesDao.getById(recordId);
  if (!context.mounted) return false;
  if (record == null || !RecordPlacement.canChangePlace(record)) {
    await showPlacementBlocks(
        context, const [PlacementBlock(PlacementBlockKind.notAllowed)]);
    return false;
  }
  final targets = record.assignment == null
      ? const <AddTarget>[]
      : await placement.otherTargets(
          assignmentId: record.assignment!, formId: record.formTemplate);
  if (!context.mounted) return false;
  if (targets.isEmpty) {
    ScaffoldMessenger.maybeOf(context)?.showSnackBar(
        SnackBar(content: Text(S.of(context).placeCheckNoOther)));
    return false;
  }
  final target = await pickAssignment(context, targets);
  if (target == null || !context.mounted) return false;

  final plan =
      await placement.planMove(recordId: recordId, toAssignment: target);
  final line = await placement.placeLineOf(assignmentId: target);
  if (!context.mounted) return false;
  if (!plan.allowed || line == null) {
    await showPlacementBlocks(context, plan.blocks);
    return false;
  }
  final s = S.of(context);
  final confirmed = await confirmPlacement(
    context,
    title: s.recordMoveTitle,
    lines: [
      s.recordMoveTo(placeLineText(line)),
      if (plan.movingEntries.isNotEmpty)
        s.recordEntriesGo(plan.movingEntries.length),
    ],
    action: s.recordMoveAction,
    actionKey: const ValueKey('record-move-confirm'),
  );
  if (!confirmed || !context.mounted) return false;
  try {
    await placement.move(recordId: recordId, toAssignment: target);
  } on PlacementBlocked catch (blocked) {
    if (context.mounted) await showPlacementBlocks(context, blocked.blocks);
    return false;
  }
  if (context.mounted) {
    ScaffoldMessenger.maybeOf(context)?.showSnackBar(
        SnackBar(content: Text(s.recordMoved(line.nameAndCode))));
  }
  return true;
}
