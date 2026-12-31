import 'package:datarunmobile/app/di/injection.dart';
import 'package:datarunmobile/app/stacked/app.router.dart';
import 'package:datarunmobile/commons/custom_widgets/assignment_picker.dart';
import 'package:datarunmobile/commons/custom_widgets/choice_sheet.dart';
import 'package:datarunmobile/core/logging/new_app_logging.dart';
import 'package:datarunmobile/data/record_placement.dart';
import 'package:datarunmobile/database/app_database.dart';
import 'package:datarunmobile/features/activity_forms/application/activity_forms.dart';
import 'package:datarunmobile/features/form_submission/presentation/record_place.dart';
import 'package:datarunmobile/generated/l10n.dart';
import 'package:flutter/material.dart';
import 'package:stacked_services/stacked_services.dart';

/// Why a record, or part of it, cannot change place, in the person's
/// language, saying what to do.
String placementBlockText(PlacementBlock block) {
  final s = S.current;
  String names() => _blockNames(block);
  return switch (block.kind) {
    PlacementBlockKind.notAllowed => s.placementNotAllowed,
    PlacementBlockKind.unreadable => s.placementUnreadable,
    PlacementBlockKind.notOffered => s.placementNotOffered,
    PlacementBlockKind.placeListEntries => s.placementListEntries(names()),
    // Taking rows along helps only when rows staying in the record use the
    // entries; another record's move this one blocks alike.
    PlacementBlockKind.sharedEntries => block.stayingRows
        ? s.placementSharedEntriesRows(names())
        : s.placementSharedEntries(names()),
    PlacementBlockKind.rowsChoice => s.placementRowsChoice,
    PlacementBlockKind.listChanged => s.placementListChanged,
    PlacementBlockKind.rowsVisibility => s.placementRowsVisibility(names()),
  };
}

/// The entries [block] names, in the language's own list: three, then an
/// ellipsis; an entry not on the phone has no name to give, and its id
/// tells the person nothing: it is counted.
String _blockNames(PlacementBlock block) {
  final s = S.current;
  final named = block.names.length <= 3
      ? block.names.join(s.listSeparator)
      : '${block.names.take(3).join(s.listSeparator)}…';
  return [
    if (named.isNotEmpty) named,
    if (block.notOnPhone > 0) s.placementEntriesNotOnPhone(block.notOnPhone),
  ].join(s.listSeparator);
}

/// The whole record cannot move for picks from its place's list ([block]),
/// but rows added on the phone can: says so plainly, and offers «انقل
/// الصفوف المضافة على الهاتف فقط». True when the person takes it.
Future<bool> _offerAddedRows(
        BuildContext context, PlacementBlock block) async =>
    await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        key: const ValueKey('placement-blocked'),
        scrollable: true,
        icon: const Icon(Icons.block),
        title: Text(S.of(context).placementBlockedTitle),
        content:
            Text(S.of(context).placementListEntriesRows(_blockNames(block))),
        actionsOverflowDirection: VerticalDirection.up,
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: Text(MaterialLocalizations.of(context).cancelButtonLabel),
          ),
          FilledButton(
            key: const ValueKey('move-added-rows'),
            onPressed: () => Navigator.of(context).pop(true),
            child: Text(S.of(context).moveAddedRowsOnly),
          ),
        ],
      ),
    ) ??
    false;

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

/// Says that a change of place failed for a reason other than a block (the
/// phone's database refused a read or a write): nothing was changed, as
/// each change is one transaction.
Future<void> showPlacementFailed(BuildContext context) {
  return showDialog<void>(
    context: context,
    builder: (context) => AlertDialog(
      key: const ValueKey('placement-failed'),
      scrollable: true,
      icon: const Icon(Icons.error_outline),
      title: Text(S.of(context).placementBlockedTitle),
      content: Text(S.of(context).placementFailed),
      actions: [
        FilledButton(
          onPressed: () => Navigator.of(context).pop(),
          child: Text(MaterialLocalizations.of(context).okButtonLabel),
        ),
      ],
    ),
  );
}

/// Runs [change], a move or a split tap by tap, and says why it stopped
/// when it throws: what blocks it ([PlacementBlocked]), or that nothing was
/// changed. False then.
Future<bool> _sayingWhyNot(
    BuildContext context, Future<bool> Function() change) async {
  try {
    return await change();
  } on PlacementBlocked catch (blocked) {
    if (context.mounted) await showPlacementBlocks(context, blocked.blocks);
    return false;
  } catch (error, stackTrace) {
    logError('A change of a record\'s place failed',
        data: {'error': '$error'}, stackTrace: stackTrace);
    if (context.mounted) await showPlacementFailed(context);
    return false;
  }
}

/// Runs [work] under a modal progress ([PlacementBusy]): the checks of a
/// move or a split read every record on the phone, and the screen below
/// must take no tap meanwhile. Back does not close it; it closes when
/// [work] ends, however it ends.
Future<T> _whileBusy<T>(BuildContext context, Future<T> Function() work) async {
  final navigator = Navigator.of(context);
  final route = DialogRoute<void>(
    context: context,
    barrierDismissible: false,
    builder: (context) =>
        const PopScope(canPop: false, child: Center(child: PlacementBusy())),
  );
  navigator.push(route);
  try {
    return await work();
  } finally {
    if (route.isActive) navigator.removeRoute(route);
  }
}

/// The progress of a move's or a split's checks, and what it waits for
/// («جارٍ التحقق…»), on a card: drawn on the barrier itself, the progress
/// read 2.5:1 to 2.9:1 in the light theme, under the 3:1 a graphic needs.
class PlacementBusy extends StatelessWidget {
  const PlacementBusy({super.key});

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const CircularProgressIndicator(key: ValueKey('placement-busy')),
            const SizedBox(height: 16),
            Text(S.of(context).placementChecking,
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.bodyLarge),
          ],
        ),
      ),
    );
  }
}

/// Asks to confirm a change of place: [title], what it does ([lines], a
/// text each, the first in the title's style; a place in them as
/// [placeLineInText] shows it), cancel or [action]. True when confirmed.
Future<bool> confirmPlacement(
  BuildContext context, {
  required String title,
  required List<Widget> lines,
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
                child: i == 0
                    ? DefaultTextStyle.merge(
                        style: Theme.of(context).textTheme.titleMedium,
                        child: line)
                    : line,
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

/// Moves the record [recordId] to another place, tap by tap: the one «نقل»
/// for a whole record or some of its rows.
/// 1. When the form has a repeat with two rows or more, a sheet («نقل
///    السجل») asks what moves: «السجل كله», or «صفوف من "…"» for each such
///    repeat; else the whole record, with no question.
/// 2. Rows: their list, each with a checkbox ([SplitRecordScreen]); all
///    of them ticked moves the whole record, never leaving an empty one.
/// 3. The place ([pickAssignment]).
/// 4. What blocks it, said plainly. When only the place's list holds the
///    whole record back and some rows hold none of its entries, the block
///    offers «نقل الصفوف المضافة على الهاتف فقط»: those rows, ticked.
/// 5. The list's matches, when the new place's list names an added entry.
/// 6. One confirmation: from, to, what moves and what stays.
/// 7. The result, with «فتح السجل».
/// True when something moved; nothing is written before the confirmation.
Future<bool> moveRecordToAnotherPlace(
  BuildContext context, {
  required AppDatabase database,
  required String recordId,
}) =>
    _sayingWhyNot(
        context, () => _move(context, database: database, recordId: recordId));

/// «السجل كله» on the move's sheet.
class _Whole {
  const _Whole();
}

Future<bool> _move(
  BuildContext context, {
  required AppDatabase database,
  required String recordId,
}) async {
  final placement = RecordPlacement(database);
  final record = await database.dataInstancesDao.getById(recordId);
  final blocks = await placement.blocksOf(recordId);
  if (!context.mounted) return false;
  if (record == null || blocks.isNotEmpty) {
    await showPlacementBlocks(
        context,
        blocks.isEmpty
            ? const [PlacementBlock(PlacementBlockKind.notAllowed)]
            : blocks);
    return false;
  }
  // Every repeat holding rows; rows can move apart, from the sheet, only
  // from a repeat of two or more: one to take, one to keep.
  final all = await placement.splitRepeatsOf(recordId);
  final repeats = [
    for (final repeat in all)
      if (repeat.rows.length > 1) repeat,
  ];
  // The place the record is in, named in the sheet's heading.
  final from = await placement.placeLineOf(assignmentId: record.assignment!);
  if (!context.mounted) return false;
  if (repeats.isEmpty) {
    return _moveWhole(context, database: database, record: record);
  }
  final s = S.of(context);
  final choice = await showChoiceSheet<Object>(
    context,
    [
      SheetChoice(
          label: s.moveWholeRecord,
          subtitle: s.moveWholeRecordHint,
          value: const _Whole()),
      for (final repeat in repeats)
        SheetChoice(
            label: s.moveRowsOf(repeat.label),
            subtitle: s.moveRowsHint,
            value: repeat),
    ],
    title: s.recordMoveTitle,
    subtitle: from == null ? null : s.placementFrom(placeLineText(from)),
    subtitleText: from == null ? null : placeLineInText(s.placementFrom, from),
  );
  if (choice == null || !context.mounted) return false;
  if (choice is SplitRepeat) {
    return _moveRows(context,
        database: database, record: record, repeat: choice, all: all);
  }
  return _moveWhole(context,
      database: database, record: record, repeats: repeats, all: all);
}

/// The places [record] may go to, picked: null when there is none (said)
/// or none is picked.
Future<String?> _pickTarget(BuildContext context, RecordPlacement placement,
    AppDatabase database, DataInstance record) async {
  final targets = record.assignment == null
      ? const <AddTarget>[]
      : await placement.placementTargets(
          assignmentId: record.assignment!, formId: record.formTemplate);
  if (!context.mounted) return null;
  if (targets.isEmpty) {
    ScaffoldMessenger.maybeOf(context)?.showSnackBar(
        SnackBar(content: Text(S.of(context).placeCheckNoOther)));
    return null;
  }
  final formLabel = await placement.formLabelOf(record.formTemplate);
  final picking =
      await orderForPicking(database, targets, formId: record.formTemplate);
  if (!context.mounted) return null;
  return pickAssignment(context, picking.targets,
      subtitle: formLabel, today: picking.today);
}

/// Moves the whole [record], to [target] when given, else to the place
/// picked. With [repeats], a block by the place's list alone may offer the
/// rows added on the phone instead ([_offerAddedRows]); [all] are the
/// record's repeats that hold rows.
Future<bool> _moveWhole(
  BuildContext context, {
  required AppDatabase database,
  required DataInstance record,
  List<SplitRepeat> repeats = const [],
  List<SplitRepeat> all = const [],
  String? target,
}) async {
  final placement = RecordPlacement(database);
  final recordId = record.id;
  final to = target ?? await _pickTarget(context, placement, database, record);
  if (to == null || !context.mounted) return false;

  final (plan, from, line) = await _whileBusy(
      context,
      () async => (
            await placement.planMove(recordId: recordId, toAssignment: to),
            await placement.placeLineOf(assignmentId: record.assignment!),
            await placement.placeLineOf(assignmentId: to),
          ));
  if (!context.mounted) return false;
  if (!plan.allowed || line == null || from == null) {
    final onlyList = plan.blocks.isNotEmpty &&
        plan.blocks.every(
            (block) => block.kind == PlacementBlockKind.placeListEntries);
    if (onlyList) {
      for (final repeat in repeats) {
        final movable = await placement.rowsWithoutListPicks(
            recordId: recordId, repeatPath: repeat.path, toAssignment: to);
        if (!context.mounted) return false;
        if (movable.isEmpty || movable.length >= repeat.rows.length) continue;
        if (!await _offerAddedRows(context, plan.blocks.first) ||
            !context.mounted) {
          return false;
        }
        return _moveRows(context,
            database: database,
            record: record,
            repeat: repeat,
            all: all,
            chosen: movable,
            target: to);
      }
    }
    await showPlacementBlocks(context, plan.blocks);
    return false;
  }
  final fromList = await _chooseListMatches(context, plan, line);
  if (fromList == null || !context.mounted) return false;
  final s = S.of(context);
  final confirmed = await confirmPlacement(
    context,
    title: s.recordMoveTitle,
    lines: [
      placeLineInText(s.placementFrom, from),
      placeLineInText(s.recordMoveTo, line),
      Text(s.recordMoveAll),
      for (final entries in _entryLines(s, plan, fromList)) Text(entries),
    ],
    action: s.recordMoveAction,
    actionKey: const ValueKey('record-move-confirm'),
  );
  if (!confirmed || !context.mounted) return false;
  await _whileBusy(
      context,
      () => placement.move(
          recordId: recordId, toAssignment: to, fromList: fromList));
  if (context.mounted) {
    _saidWithOpen(context, placeLineInText(s.recordMoved, line),
        record: record, assignment: to, id: recordId);
  }
  return true;
}

/// Moves rows of [repeat] of [record] into a new record in another place
/// ([SplitRecordScreen]): [chosen] ticked to begin with, the place
/// [target] when already picked. All of them ticked moves the whole
/// record instead, unless another of [all], the record's repeats that hold
/// rows, keeps its own. A row that cannot go to another place (a pick from
/// the place's list) shows, with its reason, and cannot be ticked.
Future<bool> _moveRows(
  BuildContext context, {
  required AppDatabase database,
  required DataInstance record,
  required SplitRepeat repeat,
  List<SplitRepeat> all = const [],
  Set<String> chosen = const {},
  String? target,
}) async {
  final placement = RecordPlacement(database);
  final (movable, from, to) = await _whileBusy(
      context,
      () async => (
            await placement.rowsWithoutListPicks(
                recordId: record.id,
                repeatPath: repeat.path,
                toAssignment: target),
            await placement.placeLineOf(assignmentId: record.assignment!),
            target == null
                ? null
                : await placement.placeLineOf(assignmentId: target),
          ));
  if (!context.mounted) return false;
  final made = await Navigator.of(context).push<Object>(MaterialPageRoute(
    builder: (_) => SplitRecordScreen(
      database: database,
      record: record,
      repeats: [repeat],
      otherRepeats: [
        for (final other in all)
          if (other.path != repeat.path) other,
      ],
      unavailable: {
        for (final row in repeat.rows)
          if (!movable.contains(row.key)) row.key,
      },
      from: from,
      to: to,
      chosen: chosen,
      target: target,
    ),
  ));
  if (made == null || !context.mounted) return false;
  if (made is MoveWholeInstead) {
    return _moveWhole(context,
        database: database, record: record, target: made.target);
  }
  made as SplitMade;
  // The new draft is in the other place's table, out of sight: a way to it.
  _saidWithOpen(context, placeLineInText(S.of(context).splitDone, made.place),
      record: record, assignment: made.assignment, id: made.id);
  return true;
}

/// Says [message], with «فتح السجل» opening the record [id], now on
/// [assignment].
void _saidWithOpen(BuildContext context, Widget message,
    {required DataInstance record,
    required String assignment,
    required String id}) {
  ScaffoldMessenger.maybeOf(context)?.showSnackBar(SnackBar(
    content: message,
    duration: const Duration(seconds: 8),
    action: SnackBarAction(
      label: S.of(context).splitOpenNew,
      onPressed: () =>
          appLocator<NavigationService>().navigateToFormFlowBootstrapper(
        formId: record.formTemplate,
        versionId: record.templateVersion,
        assignmentId: assignment,
        submissionId: id,
      ),
    ),
  ));
}

/// Every row ticked on the rows' screen: the whole record moves, to
/// [target] when already picked.
class MoveWholeInstead {
  const MoveWholeInstead(this.target);

  final String? target;
}

/// The record a split made: its id, its assignment and its place.
typedef SplitMade = ({String id, String assignment, PlaceLine place});

/// What the confirmation says of the entries added on this phone that the
/// change carries: how many go as they are, how many give way to the new
/// place's list.
List<String> _entryLines(S s, PlacementPlan plan, Set<String> fromList) {
  final going = plan.movingEntries.length - fromList.length;
  return [
    if (going > 0) s.recordEntriesGo(going),
    if (fromList.isNotEmpty) s.recordEntriesFromList(fromList.length),
  ];
}

/// When [plan] carries entries added on this phone whose name the new
/// place ([to]) lists, asks for each whether to take the list's entry or
/// keep it new ([ListMatchesScreen]); else asks nothing. The added entries
/// to give way to the list's, or null when the person backs out: then
/// nothing is written.
Future<Set<String>?> _chooseListMatches(
    BuildContext context, PlacementPlan plan, PlaceLine to) async {
  if (plan.listMatches.isEmpty) return const {};
  return Navigator.of(context).push<Set<String>>(MaterialPageRoute(
    builder: (_) => ListMatchesScreen(matches: plan.listMatches, place: to),
  ));
}

/// The entries added on this phone that a move or a split carries to
/// [place], whose name its list holds: each line the added entry and the
/// list's, and «من القائمة» or «عنصر جديد»; «من القائمة للجميع» answers
/// them all. Continues once each has its answer, popping with the added
/// entries to take from the list; back pops with nothing.
class ListMatchesScreen extends StatefulWidget {
  const ListMatchesScreen({
    super.key,
    required this.matches,
    required this.place,
  });

  final List<ListMatch> matches;
  final PlaceLine place;

  @override
  State<ListMatchesScreen> createState() => _ListMatchesScreenState();
}

class _ListMatchesScreenState extends State<ListMatchesScreen> {
  /// Each added entry's answer: true to take the list's entry.
  final Map<String, bool> _fromList = {};

  bool get _answered => widget.matches
      .every((match) => _fromList.containsKey(match.added.uid));

  @override
  Widget build(BuildContext context) {
    final s = S.of(context);
    final theme = Theme.of(context);
    return Scaffold(
      key: const ValueKey('list-matches'),
      appBar: AppBar(title: Text(s.listMatchTitle)),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: _readableWidth),
          child: ListView(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
            children: [
              placeLineInText(s.listMatchIntro, widget.place,
                  style: theme.textTheme.bodyLarge),
              const SizedBox(height: 12),
              for (final match in widget.matches)
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(12),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(s.listMatchAdded(match.added.displayName),
                            style: theme.textTheme.titleSmall),
                        const SizedBox(height: 4),
                        Text(s.listMatchInList(match.listed.displayName)),
                        const SizedBox(height: 8),
                        Wrap(
                          spacing: 8,
                          runSpacing: 4,
                          children: [
                            ChoiceChip(
                              key: ValueKey(
                                  'list-match-from-${match.added.uid}'),
                              label: Text(s.listMatchUseList),
                              selected: _fromList[match.added.uid] == true,
                              onSelected: (_) => setState(
                                  () => _fromList[match.added.uid] = true),
                            ),
                            ChoiceChip(
                              key: ValueKey(
                                  'list-match-keep-${match.added.uid}'),
                              label: Text(s.listMatchKeepNew),
                              selected: _fromList[match.added.uid] == false,
                              onSelected: (_) => setState(
                                  () => _fromList[match.added.uid] = false),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
          child: Wrap(
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: 12,
            runSpacing: 8,
            children: [
              TextButton(
                key: const ValueKey('list-match-all'),
                onPressed: () => setState(() {
                  for (final match in widget.matches) {
                    _fromList[match.added.uid] = true;
                  }
                }),
                child: Text(s.listMatchAllFromList),
              ),
              FilledButton(
                key: const ValueKey('list-match-continue'),
                onPressed: _answered
                    ? () => Navigator.of(context).pop<Set<String>>({
                          for (final MapEntry(:key, :value)
                              in _fromList.entries)
                            if (value) key,
                        })
                    : null,
                child: Text(s.listMatchContinue),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// The rows of a record that move to a new record in another place, by
/// repeat; then the place, a check and a confirmation. Pops with the new
/// record ([SplitMade]) once moved, or with [MoveWholeInstead] when every
/// row the record holds is ticked: the whole record moves then.
class SplitRecordScreen extends StatefulWidget {
  const SplitRecordScreen({
    super.key,
    required this.database,
    required this.record,
    required this.repeats,
    this.otherRepeats = const [],
    this.unavailable = const {},
    this.from,
    this.to,
    this.chosen = const {},
    this.target,
  });

  final AppDatabase database;
  final DataInstance record;
  final List<SplitRepeat> repeats;

  /// The record's other repeats that hold rows: they stay, so every row
  /// of the repeat shown may go without the whole record.
  final List<SplitRepeat> otherRepeats;

  /// The rows, by key, that cannot go to another place (a pick from the
  /// place's list): shown with their reason, never ticked.
  final Set<String> unavailable;

  /// The place the rows leave, named at the top; and the one they go to,
  /// once chosen ([target]).
  final PlaceLine? from;
  final PlaceLine? to;

  /// The rows ticked to begin with: those added on the phone, when the
  /// place's list held the whole record back.
  final Set<String> chosen;

  /// The place already picked, when the whole record's move came first:
  /// «متابعة» goes on to it, with no new pick.
  final String? target;

  @override
  State<SplitRecordScreen> createState() => _SplitRecordScreenState();
}

/// The widest the split screen's rows grow: a line read at a glance, its
/// checkbox near its text.
const _readableWidth = 640.0;

class _SplitRecordScreenState extends State<SplitRecordScreen> {
  late SplitRepeat _repeat = widget.repeats.first;
  late final Set<String> _chosen = {...widget.chosen};
  bool _busy = false;

  bool get _valid => _chosen.isNotEmpty;

  /// Every row of the repeat ticked.
  bool get _allOfRepeat => _chosen.length == _repeat.rows.length;

  /// Every row the record holds ticked: the whole record, never an empty
  /// one left behind.
  bool get _whole => _allOfRepeat && widget.otherRepeats.isEmpty;

  /// Ticking every row can be the whole record: no other repeat holds
  /// rows, and none of these must stay.
  bool get _allCanBeWhole =>
      widget.otherRepeats.isEmpty && widget.unavailable.isEmpty;

  /// What stays when every row of the repeat goes: the other repeats'
  /// rows, by their names.
  String _othersStay(S s) => s.splitRestOthers([
        for (final other in widget.otherRepeats) '"${other.label}"'
      ].join(s.listSeparator));

  Future<void> _choosePlace() async {
    if (_whole) {
      Navigator.of(context).pop<Object>(MoveWholeInstead(widget.target));
      return;
    }
    setState(() => _busy = true);
    try {
      await _sayingWhyNot(context, _split);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  /// True once the rows moved, when the screen has popped.
  Future<bool> _split() async {
    final placement = RecordPlacement(widget.database);
    final target = widget.target ??
        await _pickTarget(context, placement, widget.database, widget.record);
    if (target == null || !mounted) return false;
    final (plan, from, line) = await _whileBusy(
        context,
        () async => (
              await placement.planSplit(
                recordId: widget.record.id,
                repeatPath: _repeat.path,
                rowKeys: _chosen,
                toAssignment: target,
              ),
              await placement.placeLineOf(
                  assignmentId: widget.record.assignment!),
              await placement.placeLineOf(assignmentId: target),
            ));
    if (!mounted) return false;
    if (!plan.allowed || line == null || from == null) {
      await showPlacementBlocks(context, plan.blocks);
      return false;
    }
    final fromList = await _chooseListMatches(context, plan, line);
    if (fromList == null || !mounted) return false;
    final s = S.of(context);
    final confirmed = await confirmPlacement(
      context,
      title: s.recordSplit,
      // Short lines: that it cannot be undone, what goes where, what
      // stays, what to do next, the values the new record leaves empty.
      lines: [
        Text(s.splitCannotUndo),
        placeLineInText(s.placementFrom, from),
        placeLineInText((place) => s.splitTo(_chosen.length, place), line),
        Text(_allOfRepeat
            ? _othersStay(s)
            : s.splitRest(_repeat.rows.length - _chosen.length)),
        Text(s.splitDraftsNext),
        if (plan.leftEmpty.isNotEmpty)
          Text(s.splitLeftEmpty(plan.leftEmpty.join(s.listSeparator))),
        for (final entries in _entryLines(s, plan, fromList)) Text(entries),
      ],
      action: s.splitAction,
      actionKey: const ValueKey('record-split-confirm'),
    );
    if (!confirmed || !mounted) return false;
    final newId = await _whileBusy(
        context,
        () => placement.split(
              recordId: widget.record.id,
              repeatPath: _repeat.path,
              rowKeys: _chosen,
              toAssignment: target,
              fromList: fromList,
            ));
    if (mounted) {
      Navigator.of(context)
          .pop<SplitMade>((id: newId, assignment: target, place: line));
    }
    return true;
  }

  @override
  Widget build(BuildContext context) {
    final s = S.of(context);
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(title: Text(s.recordMoveTitle)),
      // The text and the repeat's choice scroll with the rows: at a large
      // text size on a small phone they would leave the rows no room.
      // On a wide screen the rows keep a readable width, each checkbox
      // near its text.
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: _readableWidth),
          child: ListView.builder(
            itemCount: _repeat.rows.length + 1,
            itemBuilder: (context, i) {
              if (i == 0) {
                final from = widget.from;
                final to = widget.to;
                return Padding(
                  padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      // Where the rows leave, and where they go once the
                      // place is chosen.
                      if (from != null)
                        placeLineInText(s.placementFrom, from,
                            style: theme.textTheme.bodyMedium),
                      if (to != null)
                        placeLineInText(s.recordMoveTo, to,
                            style: theme.textTheme.bodyMedium),
                      if (from != null || to != null) const SizedBox(height: 8),
                      Text(
                          [
                            s.splitChooseRows,
                            if (_allCanBeWhole) s.splitChooseAllIsWhole,
                          ].join(' '),
                          style: theme.textTheme.bodyLarge),
                      if (widget.repeats.length > 1)
                        DropdownButton<SplitRepeat>(
                          key: const ValueKey('split-repeat'),
                          isExpanded: true,
                          value: _repeat,
                          items: [
                            for (final repeat in widget.repeats)
                              DropdownMenuItem(
                                  value: repeat, child: Text(repeat.label)),
                          ],
                          onChanged: (repeat) => setState(() {
                            if (repeat == null || repeat == _repeat) return;
                            _repeat = repeat;
                            _chosen.clear();
                          }),
                        ),
                    ],
                  ),
                );
              }
              final row = _repeat.rows[i - 1];
              if (widget.unavailable.contains(row.key)) {
                // It stays: no checkbox, and why, in words that read on
                // the page (a disabled tile's 38 % would not).
                final muted = theme.textTheme.bodyMedium
                    ?.copyWith(color: theme.colorScheme.onSurfaceVariant);
                return ListTile(
                  key: ValueKey('split-row-${row.key}'),
                  title: Text(
                      row.text.isEmpty ? s.splitRow(row.index) : row.text,
                      style: theme.textTheme.bodyLarge?.copyWith(
                          color: theme.colorScheme.onSurfaceVariant)),
                  subtitle: Text(
                      [
                        if (row.text.isNotEmpty) s.splitRow(row.index),
                        s.splitRowFromList,
                      ].join(' · '),
                      style: muted),
                  trailing: Icon(Icons.lock_outline,
                      color: theme.colorScheme.onSurfaceVariant),
                );
              }
              return CheckboxListTile(
                key: ValueKey('split-row-${row.key}'),
                value: _chosen.contains(row.key),
                onChanged: (on) => setState(() => on == true
                    ? _chosen.add(row.key)
                    : _chosen.remove(row.key)),
                // A row with no values is named by its number once.
                title:
                    Text(row.text.isEmpty ? s.splitRow(row.index) : row.text),
                subtitle: row.text.isEmpty && row.innerRows == 0
                    ? null
                    : Text([
                        if (row.text.isNotEmpty) s.splitRow(row.index),
                        if (row.innerRows > 0) s.splitInnerRows(row.innerRows),
                      ].join(' ')),
              );
            },
          ),
        ),
      ),
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
          child: Wrap(
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: 12,
            runSpacing: 8,
            children: [
              Text(s.splitChosen(_chosen.length, _repeat.rows.length),
                  style: theme.textTheme.titleMedium),
              if (_whole)
                Text(s.recordMoveAll,
                    key: const ValueKey('move-all-rows'),
                    style: theme.textTheme.bodyMedium)
              else if (_allOfRepeat)
                Text(_othersStay(s),
                    key: const ValueKey('move-all-of-repeat'),
                    style: theme.textTheme.bodyMedium),
              FilledButton.icon(
                key: const ValueKey('split-choose-place'),
                onPressed: _valid && !_busy ? _choosePlace : null,
                icon: const Icon(Icons.edit_location_alt_outlined),
                label: Text(
                    widget.target == null ? s.choosePlace : s.moveContinue),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
