import 'package:datarunmobile/commons/custom_widgets/assignment_picker.dart';
import 'package:datarunmobile/commons/custom_widgets/place_label.dart';
import 'package:datarunmobile/core/settings/app_settings.dart';
import 'package:datarunmobile/core/util/place_label.dart';
import 'package:datarunmobile/data/record_placement.dart';
import 'package:datarunmobile/database/app_database.dart';
import 'package:datarunmobile/features/activity_forms/application/activity_forms.dart';
import 'package:datarunmobile/generated/l10n.dart';
import 'package:flutter/material.dart';

/// A place as one line of text a screen shows (a tooltip): its name, then
/// its code, as the screen draws them, then its parents.
String placeLineText(PlaceLine line) => [
      placeShownOf(name: line.displayName, code: line.code),
      if (placeParentsAfter(line) case final parents?) parents,
    ].join();

/// What a screen reader says of a place's line: "name, code", as
/// [PlaceLabel] says it, then its parents.
String placeLineSpoken(PlaceLine line) => [
      placeSpokenOf(name: line.displayName, code: line.code),
      if (placeParentsAfter(line) case final parents?) parents,
    ].join();

/// A place's parents after its name and code in a line, « — …»; null when
/// it has none on the phone.
String? placeParentsAfter(PlaceLine line) =>
    line.parents.isEmpty ? null : ' — ${placeParentsText(line)}';

/// A message that names the place of [line] ([PlaceInText]): its name, its
/// code after it, smaller, then its parents.
PlaceInText placeLineInText(String Function(String place) message,
        PlaceLine line,
        {TextStyle? style}) =>
    PlaceInText(
      message: message,
      name: line.displayName,
      code: line.code,
      after: placeParentsAfter(line),
      style: style,
    );

/// A place's parents as an address reads them: the nearest first, which
/// tells two places of one name apart, the root (which every place on the
/// phone shares) last, where a line cut short drops it.
String placeParentsText(PlaceLine line) =>
    line.parents.reversed.join(S.current.listSeparator);

/// The record's place on the form screen, whatever its level: its name and
/// code ([PlaceLabel]), then its parents, the nearest first. Nothing while
/// it is read, and nothing for a record without a place on the phone.
class RecordPlaceBar extends StatefulWidget {
  const RecordPlaceBar({
    super.key,
    required this.database,
    required this.assignmentId,
    this.initialLine,
  });

  final AppDatabase database;
  final String assignmentId;

  /// The place as read before the form opened: shown on the first frame,
  /// so the form does not jump down when the place arrives.
  final PlaceLine? initialLine;

  @override
  State<RecordPlaceBar> createState() => _RecordPlaceBarState();
}

class _RecordPlaceBarState extends State<RecordPlaceBar>
    with WidgetsBindingObserver {
  late Future<PlaceLine?> _line = _read();

  /// The keyboard is up: one line, the name and code, leaves the form its
  /// room, the name cut before the code. Read from the view, as the Scaffold takes the keyboard out of
  /// its body's media query, and again whenever the view's metrics change.
  /// The bar slides between its two heights, never in one jump.
  bool _compact = false;

  bool _keyboardUp() => View.of(context).viewInsets.bottom > 0;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _compact = _keyboardUp();
  }

  @override
  void didChangeMetrics() {
    if (!mounted) return;
    final compact = _keyboardUp();
    if (compact != _compact) setState(() => _compact = compact);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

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
    final initial = widget.initialLine;
    return FutureBuilder<PlaceLine?>(
      future: _line,
      initialData:
          initial?.assignment == widget.assignmentId ? initial : null,
      builder: (context, snapshot) {
        final line = snapshot.data;
        if (line == null) return const SizedBox.shrink();
        final theme = Theme.of(context);
        final colors = theme.colorScheme;
        // A band under the bar: the secondary container in the light
        // theme; in the dark one, where the containers are mid-tones, a
        // surface container.
        final dark = colors.brightness == Brightness.dark;
        final background =
            dark ? colors.surfaceContainerHigh : colors.secondaryContainer;
        final foreground =
            dark ? colors.onSurface : colors.onSecondaryContainer;
        final compact = _compact;
        return Semantics(
          container: true,
          label: '${S.of(context).place}: ${placeLineSpoken(line)}',
          excludeSemantics: true,
          child: Tooltip(
            message: placeLineText(line),
            child: Material(
              key: const ValueKey('record-place-bar'),
              color: background,
              // As the summary's line slides with the keyboard (02ef1588):
              // the form under the finger moves smoothly.
              child: AnimatedSize(
                duration: const Duration(milliseconds: 200),
                curve: Curves.easeInOut,
                alignment: AlignmentDirectional.topCenter,
                child: Padding(
                  padding: EdgeInsets.symmetric(
                      horizontal: 16, vertical: compact ? 2 : 6),
                  child: Row(
                    children: [
                      Icon(Icons.place_outlined,
                          size: 20, color: foreground),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            PlaceLabel(
                              key: const ValueKey('record-place-name'),
                              name: line.displayName,
                              code: line.code,
                              layout: compact
                                  ? PlaceLabelLayout.oneLine
                                  : PlaceLabelLayout.wrap,
                              style: theme.textTheme.titleSmall?.copyWith(
                                  color: foreground,
                                  fontWeight: FontWeight.bold),
                              background: background,
                            ),
                            if (line.parents.isNotEmpty && !compact)
                              Text(
                                placeParentsText(line),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: theme.textTheme.bodySmall
                                    ?.copyWith(color: foreground),
                              ),
                          ],
                        ),
                      ),
                    ],
                  ),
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

/// Before a new record of [formId] is made on [assignmentId]: when the
/// owner says to ask ([RecordPlacement.newRecordNeedsPlaceCheck]), the
/// place was not just picked from a sheet that named it ([placePicked]) and
/// the server's `startConfirmation` is on ([AppSettings]),
/// asks once whether the place is right, naming it, with «ابدأ» or «اختر
/// مكانًا آخر»: the person's other places for the form
/// ([RecordPlacement.otherPlaces]), searched by place, each named as the
/// question names it, so a place picked there starts at once. A tap
/// outside leaves the question up; back leaves it. Returns the assignment
/// to make the record on, or null when the person backs out: then no
/// record is made.
Future<String?> confirmNewRecordPlace(
  BuildContext context, {
  required AppDatabase database,
  required String formId,
  required String assignmentId,
  bool placePicked = false,
}) async {
  if (placePicked || !appSettings.startConfirmation) return assignmentId;
  final placement = RecordPlacement(database);
  if (!await placement.newRecordNeedsPlaceCheck(
      assignmentId: assignmentId, formId: formId)) {
    return assignmentId;
  }
  final line = await placement.placeLineOf(assignmentId: assignmentId);
  if (line == null || !context.mounted) return assignmentId;
  while (true) {
    final answer = await showDialog<_PlaceAnswer>(
      context: context,
      barrierDismissible: false,
      builder: (context) => _PlaceCheckDialog(line: line),
    );
    if (answer == null || !context.mounted) return null;
    if (answer == _PlaceAnswer.start) return assignmentId;

    final others =
        await placement.otherPlaces(assignmentId: assignmentId, formId: formId);
    final formLabel = await placement.formLabelOf(formId);
    final picking = await orderForPicking(database, others, formId: formId);
    if (!context.mounted) return null;
    final picked = await pickAssignment(context, picking.targets,
        subtitle: formLabel, today: picking.today);
    if (!context.mounted) return null;
    if (picked != null) return picked;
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
          placeLineInText(s.placeCheckRecordingIn, line,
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
