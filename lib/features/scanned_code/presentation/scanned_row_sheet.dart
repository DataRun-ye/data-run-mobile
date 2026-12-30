import 'dart:async';
import 'dart:math' as math;

import 'package:datarunmobile/features/form_submission/application/element/form_element.dart';
import 'package:datarunmobile/features/form_submission/application/element/form_element_validator/form_element_validator.dart';
import 'package:datarunmobile/features/scanned_code/application/scan_fills.dart';
import 'package:datarunmobile/features/scanned_code/application/scanned_rows.dart';
import 'package:datarunmobile/features/scanned_code/presentation/code_text.dart';
import 'package:datarunmobile/features/scanned_code/presentation/label_date.dart';
import 'package:datarunmobile/generated/l10n.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:reactive_forms/reactive_forms.dart';
import 'package:scanned_code/scanned_code.dart';

/// What the row sheet closed with.
sealed class RowSheetResult {
  const RowSheetResult();
}

/// «حفظ» with the count typed.
final class RowCounted extends RowSheetResult {
  const RowCounted(this.count);

  final int count;
}

/// «حذف الصف».
final class RowDeleted extends RowSheetResult {
  const RowDeleted();
}

/// A scanned row's sheet (scan-flow design S7): its headline; its batch,
/// production date, the label's count (a bale's) and how it was entered,
/// each a label above its value; its whole code; for a bale whose count the
/// scan fills, «العدد الموجود» to record an opened bale, and «حفظ»; and
/// «حذف الصف», in the error colour, apart from «حفظ». The count has the
/// focus and is selected as the sheet opens, so the digits typed replace
/// it: an opened bale's count is the row's tap, the digits and «حفظ»
/// (design T2). It changes nothing itself: it closes with what the person
/// chose ([RowSheetResult]).
///
/// The headline and «إغلاق» stay in view over the details, the actions
/// under them, and the details scroll between, with a scrollbar, where the
/// sheet is shorter than they are (a small phone at a large text); each
/// detail's label and value read as one. As the sheet opens, and as the
/// keyboard rises, the count comes into view whole, its helper line with
/// it. Where the sheet is short, under the keyboard or in a short window,
/// the count comes first, then the actions, then the headline: the
/// headline scrolls with the details where the three do not fit in the
/// sheet, and the actions follow the count, a scroll away, where the two do
/// not (the keyboard's done key saves).
class ScannedRowSheet extends StatefulWidget {
  const ScannedRowSheet({
    super.key,
    required this.rows,
    required this.row,
    required this.texts,
    required this.headline,
  });

  final ScannedRows rows;
  final RepeatItemInstance row;
  final CodeTexts texts;

  /// The row's headline, as the list shows it.
  final String headline;

  /// Opens the sheet for [row] over [context]'s screen, as
  /// `showModalBottomSheet` does, but for its barrier's first moment
  /// ([_RowSheetRoute]).
  static Future<RowSheetResult?> open(
    BuildContext context, {
    required ScannedRows rows,
    required RepeatItemInstance row,
    required CodeTexts texts,
    required String headline,
  }) {
    final navigator = Navigator.of(context);
    final localizations = MaterialLocalizations.of(context);
    return navigator.push(_RowSheetRoute(
      builder: (_) => ScannedRowSheet(
          rows: rows, row: row, texts: texts, headline: headline),
      capturedThemes:
          InheritedTheme.capture(from: context, to: navigator.context),
      barrierLabel: localizations.scrimLabel,
      barrierOnTapHint:
          localizations.scrimOnTapHint(localizations.bottomSheetLabel),
      modalBarrierColor: Theme.of(context).bottomSheetTheme.modalBarrierColor,
    ));
  }

  @override
  State<ScannedRowSheet> createState() => _ScannedRowSheetState();
}

/// The row sheet's route, as `showModalBottomSheet` makes it but for its
/// barrier: a tap there closes the sheet only once a double tap's time
/// ([kDoubleTapTimeout]) has passed since it opened. A row opens its sheet
/// once the camera stops, which may be at once, so a double tap's second
/// tap can land on the barrier of the sheet the first opened: it must not
/// close it. A drag down and back close it as ever.
class _RowSheetRoute extends ModalBottomSheetRoute<RowSheetResult> {
  _RowSheetRoute({
    required super.builder,
    required super.capturedThemes,
    required super.barrierLabel,
    required super.barrierOnTapHint,
    required super.modalBarrierColor,
  }) : super(isScrollControlled: true, useSafeArea: true, showDragHandle: true);

  Timer? _opening;
  bool _opened = false;

  @override
  bool get barrierDismissible => _opened && super.barrierDismissible;

  @override
  void install() {
    super.install();
    _opening = Timer(kDoubleTapTimeout, () {
      _opened = true;
      if (isActive) changedInternalState();
    });
  }

  @override
  void dispose() {
    _opening?.cancel();
    super.dispose();
  }
}

class _ScannedRowSheetState extends State<ScannedRowSheet> {
  /// The count, all of it selected: the digits typed replace it (T2).
  late final _count = () {
    final count = '${widget.rows.countOf(widget.row) ?? ''}';
    return TextEditingController.fromValue(TextEditingValue(
      text: count,
      selection: TextSelection(baseOffset: 0, extentOffset: count.length),
    ));
  }();
  final _focus = FocusNode();
  String? _error;
  final _details = ScrollController();
  final _countKey = GlobalKey();
  final _actionsKey = GlobalKey();
  final _headerKey = GlobalKey();

  /// The heights of the count (none for a row without one), of the
  /// actions and of the headline with «إغلاق», as last laid out; null
  /// until they are ([_place]).
  ({double count, double actions, double header})? _heights;

  /// The keyboard's height as last seen; as the sheet opens, as the
  /// keyboard rises, and as a part's size changes, the count is brought
  /// into view whole ([_revealCount]).
  double _keyboard = 0;
  bool _revealCount = true;

  NormalizedCode? get _code => widget.rows.codeOf(widget.row);

  bool get _counts =>
      _code?.level == CodeLevel.logisticUnit &&
      widget.rows.countsIn(widget.row);

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final keyboard = MediaQuery.viewInsetsOf(context).bottom;
    if (keyboard > _keyboard) _revealCount = true;
    _keyboard = keyboard;
  }

  @override
  void dispose() {
    _count.dispose();
    _focus.dispose();
    _details.dispose();
    super.dispose();
  }

  /// What scrolls with the details in the sheet's [height], the keyboard
  /// up or not: the count keeps its room first, then the actions, then the
  /// headline. The actions follow the count, a scroll away, where the two
  /// are too tall together for the sheet; the headline and «إغلاق» scroll
  /// with the details where the three are. Until they are laid out, both
  /// scroll, where nothing can overflow.
  ({bool actions, bool header}) _scrolling(double height) {
    final heights = _heights;
    if (heights == null) return (actions: true, header: true);
    final (:count, :actions, :header) = heights;
    return (
      actions: count + actions > height,
      header: count + actions + header > height,
    );
  }

  /// A part's size changed as it was laid out: the text's size, its
  /// weight, its words, the count's message under it. The count, the
  /// actions and the headline are measured again once the frame is laid
  /// out, and the room decided again from their new heights ([_place]), as
  /// a keyboard raised makes it; the count then brought into view whole.
  /// The frame the size changed in keeps the room as decided before: the
  /// details, the sheet's one flexible part, give way; it would overflow
  /// only where the headline and the actions alone outgrew the sheet.
  bool _resized(SizeChangedLayoutNotification notification) {
    _revealCount = true;
    WidgetsBinding.instance.addPostFrameCallback((_) => _place());
    return true;
  }

  /// The count, the actions and the headline measured as laid out; then,
  /// the sheet opened, the keyboard risen or a part's size changed, the
  /// count into view.
  void _place() {
    if (!mounted) return;
    final count = _countKey.currentContext?.size?.height ?? 0;
    final actions = _actionsKey.currentContext?.size?.height;
    final header = _headerKey.currentContext?.size?.height;
    if (actions == null || header == null) return;
    final heights = (count: count, actions: actions, header: header);
    if (heights != _heights) {
      setState(() => _heights = heights);
      return;
    }
    if (!_revealCount) return;
    _revealCount = false;
    final shown = _countKey.currentContext?.findRenderObject();
    if (shown == null || !_details.hasClients) return;
    // Whole where the details' room holds it, else from its top.
    final viewport = RenderAbstractViewport.of(shown);
    final position = _details.position;
    final foot = viewport.getOffsetToReveal(shown, 1).offset;
    final top = viewport.getOffsetToReveal(shown, 0).offset;
    _details.jumpTo(math
        .min(math.max(position.pixels, foot), top)
        .clamp(position.minScrollExtent, position.maxScrollExtent));
  }

  /// The count typed, checked by the count field's own validators, its
  /// messages the form's; an empty box asks for the count.
  int? _checked() {
    final s = S.of(context);
    final text = _count.text.trim();
    if (text.isEmpty) {
      setState(() => _error = s.scanCountRequired);
      return null;
    }
    final value = int.tryParse(text);
    final field =
        ScanFillScope.field(widget.row, widget.rows.targets.countId!)!;
    final control = FormControl<int>(
      value: value,
      validators: FieldValidators.getValidators(field.template),
    );
    final errors = value == null ? {'number': true} : control.errors;
    if (errors.isNotEmpty) {
      final MapEntry(:key, value: error) = errors.entries.first;
      final message = validationMessages()[key];
      setState(() => _error = key == 'required' || message == null
          ? s.scanCountRequired
          : message(error));
      return null;
    }
    return value;
  }

  void _save() {
    final count = _checked();
    if (count == null) {
      _focus.requestFocus();
      return;
    }
    Navigator.of(context).pop(RowCounted(count));
  }

  @override
  Widget build(BuildContext context) {
    final s = S.of(context);
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final code = _code;
    final method = widget.rows.methodOf(widget.row);
    final labelCount = code == null ? null : labelCountOf(code);
    String isolated(String text) => '\u2066$text\u2069';
    final pairs = [
      if (code?.data('10') case final batch?) (s.scanBatch, isolated(batch)),
      if (code?.data('11') case final date?)
        (s.scanProductionDate, isolated(labelDate(date) ?? date)),
      if (code?.level == CodeLevel.logisticUnit)
        (
          s.scanOnLabel,
          labelCount == null ? s.scanNotRead : isolated('$labelCount'),
        ),
      if (method != null) (s.scanEntryMethod, widget.texts.methodWord(method)),
    ];
    final label =
        theme.textTheme.labelMedium?.copyWith(color: colors.onSurfaceVariant);
    final value =
        theme.textTheme.titleMedium?.copyWith(color: colors.onSurface);
    final actions = Padding(
      key: _actionsKey,
      padding: const EdgeInsetsDirectional.fromSTEB(24, 8, 24, 16),
      child: SizeChangedLayoutNotifier(
        child: Row(
          children: [
            TextButton.icon(
              style: TextButton.styleFrom(foregroundColor: colors.error),
              onPressed: () => Navigator.of(context).pop(const RowDeleted()),
              icon: const Icon(Icons.delete_outline),
              label: Text(s.scanDeleteRow),
            ),
            const Spacer(),
            if (_counts) FilledButton(onPressed: _save, child: Text(s.save)),
          ],
        ),
      ),
    );
    final header = Padding(
      key: _headerKey,
      padding: const EdgeInsets.symmetric(horizontal: 24),
      child: SizeChangedLayoutNotifier(
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: Padding(
                padding: const EdgeInsets.only(top: 8),
                child: Text(widget.headline, style: theme.textTheme.titleLarge),
              ),
            ),
            IconButton(
              onPressed: () => Navigator.of(context).pop(),
              tooltip: s.close,
              icon: const Icon(Icons.close),
            ),
          ],
        ),
      ),
    );
    // Each detail's label and value one node for a screen reader, so that
    // the label is read with its value, a detail cut at the edge too.
    final details = Padding(
      key: const ValueKey('details'),
      padding: const EdgeInsetsDirectional.fromSTEB(24, 16, 24, 16),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Wrap(
            spacing: 24,
            runSpacing: 16,
            children: [
              for (final (name, text) in pairs)
                MergeSemantics(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(name, style: label),
                      Text(text, style: value),
                    ],
                  ),
                ),
            ],
          ),
          if (widget.rows.valueOf(widget.row) case final stored?) ...[
            const SizedBox(height: 16),
            MergeSemantics(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(s.scanCode, style: label),
                  Directionality(
                    textDirection: TextDirection.ltr,
                    // Breaks only between element strings, never inside one.
                    child: Text(
                      stored
                          .replaceAll(' ', '\u00A0')
                          .replaceAll('(', '\u200B('),
                      style: theme.textTheme.bodyLarge
                          ?.copyWith(fontFamily: 'monospace'),
                    ),
                  ),
                ],
              ),
            ),
          ],
          if (_counts) ...[
            const SizedBox(height: 24),
            SizeChangedLayoutNotifier(
              child: TextField(
                key: _countKey,
                controller: _count,
                focusNode: _focus,
                autofocus: true,
                keyboardType: TextInputType.number,
                inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                textDirection: TextDirection.ltr,
                textInputAction: TextInputAction.done,
                onSubmitted: (_) => _save(),
                onChanged: (_) {
                  if (_error != null) setState(() => _error = null);
                },
                decoration: InputDecoration(
                  labelText: s.scanCountFound,
                  helperText: s.scanCountOnLabel(labelCount == null
                      ? s.scanNotRead
                      : isolated('$labelCount')),
                  errorText: _error,
                  border: const OutlineInputBorder(),
                ),
              ),
            ),
          ],
        ],
      ),
    );
    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      child: NotificationListener<SizeChangedLayoutNotification>(
        onNotification: _resized,
        child: LayoutBuilder(builder: (context, constraints) {
          WidgetsBinding.instance.addPostFrameCallback((_) => _place());
          // Decided as the sheet's room is laid out, so that a room made
          // shorter, by a keyboard or the window, overflows in no frame.
          final scrolling = _scrolling(constraints.maxHeight);
          return Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (!scrolling.header) header,
              // Keyed, as the details are: they and their scroll stay as they
              // are, where they stood, as the headline moves in or out.
              Flexible(
                key: const ValueKey('scroll'),
                child: Scrollbar(
                  controller: _details,
                  thumbVisibility: true,
                  child: SingleChildScrollView(
                    controller: _details,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        if (scrolling.header) header,
                        details,
                        if (scrolling.actions) actions,
                      ],
                    ),
                  ),
                ),
              ),
              if (!scrolling.actions) actions,
            ],
          );
        }),
      ),
    );
  }
}
