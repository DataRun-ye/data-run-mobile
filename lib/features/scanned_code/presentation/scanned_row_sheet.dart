import 'dart:async';
import 'dart:math' as math;

import 'package:datarunmobile/core/common/unsaved_input.dart';
import 'package:datarunmobile/features/form_submission/application/element/form_element.dart';
import 'package:datarunmobile/features/scanned_code/application/label_count_validator.dart';
import 'package:datarunmobile/features/scanned_code/application/scan_fills.dart';
import 'package:datarunmobile/features/scanned_code/application/scanned_rows.dart';
import 'package:datarunmobile/features/scanned_code/application/typed_count.dart';
import 'package:datarunmobile/features/scanned_code/application/unsaved_scan_input.dart';
import 'package:datarunmobile/features/scanned_code/presentation/code_text.dart';
import 'package:datarunmobile/features/scanned_code/presentation/label_date.dart';
import 'package:datarunmobile/features/scanned_code/presentation/reveal_whole.dart';
import 'package:datarunmobile/features/scanned_code/presentation/row_sheet_room.dart';
import 'package:datarunmobile/generated/l10n.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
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
/// A count typed and not saved ([countUnsaved]) never goes without a
/// question: every way out («إغلاق», back, the scrim, Escape, a drag down,
/// a screen reader's tap on the drag handle) asks [askToLeaveUnsaved]
/// first, and «حذف الصف» asks [askToDeleteUnsaved]; with nothing changed,
/// each closes at once.
///
/// The headline and «إغلاق» stay in view over the details, the actions
/// under them, and the details scroll between, with a scrollbar, where the
/// sheet is shorter than they are (a small phone at a large text); each
/// detail's label and value read as one. The count stands whole in view,
/// its helper line with it, in every frame as the sheet opens, as the
/// keyboard rises, as a part's height changes (the text's size, the
/// count's message) and as a save fails; where the view is shorter than
/// it, from its top.
/// Where the sheet is short, under the keyboard or in a short window,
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

  /// The count's field.
  static const countKey = ValueKey('ScannedRowSheet.count');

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
/// close it. A drag down and back close it as ever, asking first where a
/// count typed is not saved ([GuardsSheetClose]).
class _RowSheetRoute extends ModalBottomSheetRoute<RowSheetResult>
    with GuardsSheetClose<RowSheetResult> {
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

  /// The view of the details, whose height a page of the keyboard's keys
  /// moves them by.
  final _viewport = GlobalKey();

  NormalizedCode? get _code => widget.rows.codeOf(widget.row);

  bool get _counts =>
      _code?.level == CodeLevel.logisticUnit &&
      widget.rows.countsIn(widget.row);

  /// Whether the box holds a count «حفظ» has not applied to the row.
  bool get _unsaved =>
      _counts &&
      countUnsaved(stored: widget.rows.countOf(widget.row), typed: _count.text);

  /// The record's count field, whose rules the box keeps: its formatters
  /// as the person types (Arabic digits become 0-9, as in every number box
  /// of the form) and its validators at «حفظ».
  FieldInstance<dynamic> get _countField =>
      ScanFillScope.field(widget.row, widget.rows.targets.countId!)!;

  @override
  void dispose() {
    _count.dispose();
    _focus.dispose();
    _details.dispose();
    super.dispose();
  }

  /// The count typed, checked as typed entry checks a typed bale's
  /// ([typedCountProblem]): by the count field's own validators, and by the
  /// record's bound of the row's label, its messages the form's; an empty
  /// box asks for the count.
  int? _checked() {
    final text = _count.text;
    if (typedCountProblem(_countField.template, text, label: _code)
        case final problem?) {
      setState(() => _error = problem);
      return null;
    }
    return int.parse(text.trim());
  }

  void _save() {
    final count = _checked();
    if (count == null) {
      final field = _focus.context;
      // The focus in the count and its keyboard up, as a tap on the field
      // brings them: a keyboard the person hid keeps the field's focus, so
      // only the field's own request shows it again (TextField.focusNode).
      field?.findAncestorStateOfType<EditableTextState>()?.requestKeyboard();
      // The count into view with its message, wherever the person scrolled
      // the details: any of the count shows it whole ([_SheetViewport]),
      // and the message's own height is the view's to follow as it lays
      // the message out.
      field?.findRenderObject()?.showOnScreen();
      return;
    }
    Navigator.of(context).pop(RowCounted(count));
  }

  /// «حذف الصف»: the row goes, with «تراجع» to put it back as the record
  /// holds it; a count typed and not saved, which «تراجع» would not put
  /// back, asks first.
  Future<void> _delete() async {
    if (_unsaved && !await askToDeleteUnsaved(context)) return;
    if (mounted) Navigator.of(context).pop(const RowDeleted());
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
      padding: const EdgeInsetsDirectional.fromSTEB(24, 8, 24, 16),
      child: Row(
        children: [
          TextButton.icon(
            style: TextButton.styleFrom(foregroundColor: colors.error),
            onPressed: _delete,
            icon: const Icon(Icons.delete_outline),
            label: Text(s.scanDeleteRow),
          ),
          const Spacer(),
          if (_counts) FilledButton(onPressed: _save, child: Text(s.save)),
        ],
      ),
    );
    final header = Padding(
      padding: const EdgeInsets.symmetric(horizontal: 24),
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
            // As back: it asks first where a count is not saved.
            onPressed: () => Navigator.of(context).maybePop(),
            tooltip: s.close,
            icon: const Icon(Icons.close),
          ),
        ],
      ),
    );
    // Each detail's label and value one node for a screen reader, so that
    // the label is read with its value, a detail cut at the edge too.
    final details = Padding(
      padding: const EdgeInsetsDirectional.fromSTEB(24, 16, 24, 0),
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
          if (_counts) const SizedBox(height: 24),
        ],
      ),
    );
    final count = !_counts
        ? null
        : Padding(
            padding: const EdgeInsets.symmetric(horizontal: 24),
            child: TextField(
              key: ScannedRowSheet.countKey,
              controller: _count,
              focusNode: _focus,
              autofocus: true,
              keyboardType: TextInputType.number,
              inputFormatters: _countField.inputFormatters,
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
                // As the scan field's and the typed entry's: a message
                // whole at a large text.
                errorMaxLines: 3,
                border: const OutlineInputBorder(),
              ),
            ),
          );
    // Above the keyboard, and above the navigation bar where no keyboard
    // covers it: a modal sheet runs under the bar, its content left to keep
    // clear of it (ModalBottomSheetRoute.useSafeArea, bottom_sheet.dart
    // L1020-L1035). The padding left is the bar's less what the keyboard
    // covers (MediaQueryData, media_query.dart L157-L162), so the two make
    // the larger of the keyboard and the bar.
    final sheet = Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      child: SafeArea(
        top: false,
        child: Scrollbar(
          controller: _details,
          thumbVisibility: true,
          child: Scrollable(
            controller: _details,
            // The sheet's scrollbar alone: on a desktop the scroll behaviour
            // adds one of its own (MaterialScrollBehavior.buildScrollbar),
            // which a scroll view that draws its own turns off, as PageView
            // and NestedScrollView do (page_view.dart L1025,
            // nested_scroll_view.dart L503-L504).
            scrollBehavior:
                ScrollConfiguration.of(context).copyWith(scrollbars: false),
            // A page of the keyboard's keys is 0.8 of what the view shows
            // between the parts that stay, as ScrollAction's is 0.8 of a
            // scroll view's own height (scrollable_helpers.dart L435-L438):
            // the view's dimension is the sheet's, for the scrollbar's track.
            incrementCalculator: (details) => switch (details.type) {
              ScrollIncrementType.line => 50,
              ScrollIncrementType.page => 0.8 *
                  (_viewport.currentContext!.findRenderObject()!
                          as _RenderSheetViewport)
                      ._view
                      .height,
            },
            viewportBuilder: (context, offset) => _SheetViewport(
              key: _viewport,
              offset: offset,
              header: header,
              details: details,
              count: count,
              // The details' last 16 dp, under the count where there is one.
              foot: const SizedBox(height: 16),
              actions: actions,
            ),
          ),
        ),
      ),
    );
    // The guard follows the box as it is typed in; the sheet is not built
    // again for it.
    return ValueListenableBuilder(
      valueListenable: _count,
      builder: (context, _, sheet) =>
          UnsavedInputGuard(unsaved: _unsaved, child: sheet!),
      child: sheet,
    );
  }
}

/// The sheet's parts in the order they stand, each in one place of
/// [_SheetViewport] for as long as the sheet is open: the header, the
/// details, the count (a bale's whose count the scan fills), the details'
/// foot and the actions.
enum _Part { header, details, count, foot, actions }

/// The sheet's headline with «إغلاق» (the header), its details with the
/// count and their foot, and its actions, in one view that scrolls
/// ([offset], from its [Scrollable]).
///
/// What scrolls is decided as the view is laid out, from the room it is
/// given and the heights its parts take in it ([rowSheetScrolling]): a
/// part that stays is painted over or under the details, which scroll
/// between; a part that does not scrolls with them. The decision moves no
/// part from where it stands in the tree: each keeps its elements, its
/// focus and its screen reader's node.
///
/// The [count] comes into view whole, or from its top where the view is
/// shorter than it ([revealWhole]), in the layout itself, so in the frame
/// of the change: as the sheet opens, as the room shrinks (the keyboard
/// rising, the window shortening) and as a part's height changes (the
/// text's size, the count's message). Where the count stood so as the
/// layout before left it, it is kept so (the room growing, a part that
/// stayed now scrolling or the other way); where the person scrolled it
/// away, their scroll is kept, as a text field's caret is brought back
/// only as the keyboard rises. Whatever else brings any of the count into
/// view (the keyboard's Tab, its caret, a screen reader) brings it whole by
/// the same rule ([_RenderSheetViewport.getOffsetToReveal]).
class _SheetViewport
    extends SlottedMultiChildRenderObjectWidget<_Part, RenderBox> {
  const _SheetViewport({
    super.key,
    required this.offset,
    required this.header,
    required this.details,
    required this.count,
    required this.foot,
    required this.actions,
  });

  final ViewportOffset offset;
  final Widget header;
  final Widget details;

  /// The count's field, whose height the decision of what scrolls keeps
  /// room for first; none on a row without a count.
  final Widget? count;
  final Widget foot;
  final Widget actions;

  @override
  Iterable<_Part> get slots => _Part.values;

  @override
  Widget? childForSlot(_Part slot) => switch (slot) {
        _Part.header =>
          _Stays(child: Semantics(container: true, child: header)),
        _Part.details => details,
        _Part.count => count,
        _Part.foot => foot,
        _Part.actions =>
          _Stays(child: Semantics(container: true, child: actions)),
      };

  @override
  _RenderSheetViewport createRenderObject(BuildContext context) =>
      _RenderSheetViewport(offset: offset);

  @override
  void updateRenderObject(
          BuildContext context, _RenderSheetViewport renderObject) =>
      renderObject.offset = offset;

  @override
  SlottedRenderObjectElement<_Part, RenderBox> createElement() =>
      _SheetViewportElement(this);
}

/// As every viewport's element: a scroll notification from a scroll view
/// inside it (the count's own text) counts one level deeper as it passes,
/// so that the sheet's scrollbar takes no other view's scroll for its own.
class _SheetViewportElement extends SlottedRenderObjectElement<_Part, RenderBox>
    with NotifiableElementMixin, ViewportElementMixin {
  _SheetViewportElement(_SheetViewport super.widget);
}

/// The header or the actions: where it stays over or under the details,
/// its screen reader's node stands apart from those that scroll, as a
/// pinned header's does ([RenderViewport.excludeFromScrolling]). Each is
/// one container node under the tag, as an app bar is (app_bar.dart
/// L1227-L1228): a screen reader orders the nodes beside the one that
/// scrolls, which is as high as the sheet, by where they stand, so the
/// header's node is read before it and the actions' after it.
class _Stays extends SingleChildRenderObjectWidget {
  const _Stays({required super.child});

  @override
  _RenderStays createRenderObject(BuildContext context) => _RenderStays();
}

class _RenderStays extends RenderProxyBox {
  bool _stays = false;
  set stays(bool value) {
    if (value == _stays) return;
    _stays = value;
    markNeedsSemanticsUpdate();
  }

  @override
  void describeSemanticsConfiguration(SemanticsConfiguration config) {
    super.describeSemanticsConfiguration(config);
    if (_stays) config.addTagForChildren(RenderViewport.excludeFromScrolling);
  }
}

class _RenderSheetViewport extends RenderBox
    with SlottedContainerRenderObjectMixin<_Part, RenderBox>
    implements RenderAbstractViewport {
  _RenderSheetViewport({required ViewportOffset offset}) : _offset = offset;

  ViewportOffset get offset => _offset;
  ViewportOffset _offset;
  set offset(ViewportOffset value) {
    if (value == _offset) return;
    if (attached) _offset.removeListener(_scrolled);
    _offset = value;
    if (attached) _offset.addListener(_scrolled);
    markNeedsLayout();
  }

  RenderBox get _header => childForSlot(_Part.header)!;
  RenderBox get _actions => childForSlot(_Part.actions)!;

  /// The parts in the order they stand, from the header to the actions.
  List<RenderBox> get _parts => [
        for (final slot in _Part.values)
          if (childForSlot(slot) case final part?) part,
      ];

  /// What scrolls with the details, as last laid out.
  ({bool actions, bool header}) _scrolling = (actions: false, header: false);

  /// How far the details scroll.
  double _maxScroll = 0;

  /// Where the parts that scroll are shown: between the header and the
  /// actions, where they stay.
  Rect _view = Rect.zero;

  /// What the count was last laid out in, and where: the room, every
  /// part's height, and the scrolls that bring its top to the view's top
  /// and its foot to the view's foot; none before the first layout, or
  /// without a count.
  ({
    double room,
    ({
      double header,
      double details,
      double count,
      double foot,
      double actions
    }) heights,
    double top,
    double foot,
  })? _laidOut;

  /// A scroll moves what is painted; the screen reader's nodes follow it
  /// from the Scrollable's own, which marks itself at every scroll
  /// (scrollable.dart L1657, L1669).
  void _scrolled() => markNeedsPaint();

  @override
  void attach(PipelineOwner owner) {
    super.attach(owner);
    _offset.addListener(_scrolled);
  }

  @override
  void detach() {
    _offset.removeListener(_scrolled);
    super.detach();
  }

  @override
  bool get isRepaintBoundary => true;

  @override
  void setupParentData(RenderObject child) {
    // A part's place follows the scroll; it is worked out where it is used.
    if (child.parentData is! ParentData) child.parentData = ParentData();
  }

  bool _scrolls(RenderBox child) => switch (child) {
        _ when child == _header => _scrolling.header,
        _ when child == _actions => _scrolling.actions,
        _ => true,
      };

  /// Where [child] is painted, at the scroll's [pixels]: a part that stays
  /// at its edge of the view, the others where the scroll takes them.
  Offset _placeOf(RenderBox child, [double? pixels]) {
    if (!_scrolls(child)) {
      return Offset(0, child == _header ? 0 : size.height - child.size.height);
    }
    return Offset(0, _startOf(child) - (pixels ?? offset.pixels));
  }

  /// Where [child] starts in what scrolls, the header's top at 0: the
  /// parts before it, one after another.
  double _startOf(RenderBox child) {
    var start = 0.0;
    for (final part in _parts) {
      if (part == child) break;
      start += part.size.height;
    }
    return start;
  }

  @override
  void performLayout() {
    // Whether the count stands where the last layout put it, at the scroll
    // as the person left it: not scrolled away since.
    final last = _laidOut;
    final stood = last != null &&
        offset.hasPixels &&
        (revealWhole(offset.pixels, top: last.top, foot: last.foot) -
                    offset.pixels)
                .abs() <
            precisionErrorTolerance;

    final width = BoxConstraints.tightFor(width: constraints.maxWidth);
    final parts = _parts;
    for (final part in parts) {
      part.layout(width, parentUsesSize: true);
    }
    final count = childForSlot(_Part.count);
    final room = constraints.maxHeight;
    final heights = (
      header: _header.size.height,
      details: childForSlot(_Part.details)!.size.height,
      count: count?.size.height ?? 0,
      foot: childForSlot(_Part.foot)!.size.height,
      actions: _actions.size.height,
    );
    _scrolling = rowSheetScrolling(room,
        count: heights.count, actions: heights.actions, header: heights.header);
    (_header as _RenderStays).stays = !_scrolling.header;
    (_actions as _RenderStays).stays = !_scrolling.actions;

    final whole = parts.fold(0.0, (whole, part) => whole + part.size.height);
    size = constraints.constrain(Size(constraints.maxWidth, whole));
    _view = Rect.fromLTRB(
      0,
      _scrolling.header ? 0 : heights.header,
      size.width,
      size.height - (_scrolling.actions ? 0 : heights.actions),
    );
    _maxScroll = math.max(0, whole - size.height);
    if (offset.hasPixels) {
      if (offset.pixels > _maxScroll) {
        offset.correctBy(_maxScroll - offset.pixels);
      } else if (offset.pixels < 0) {
        offset.correctBy(-offset.pixels);
      }
    }
    _laidOut = null;
    if (count != null && offset.hasPixels) {
      // The scrolls that bring the count's top to the view's top and its
      // foot to the view's foot, by its one rule ([getOffsetToReveal]);
      // the least move between them as showOnScreen makes it
      // (RevealedOffset.clampOffset).
      final top = getOffsetToReveal(count, 0).offset;
      final foot = getOffsetToReveal(count, 1).offset;
      // Into view as the sheet opens, as the room shrinks and as a part's
      // height changes; kept in view where it stood so.
      if (last == null ||
          room < last.room ||
          heights != last.heights ||
          stood) {
        final to = revealWhole(offset.pixels, top: top, foot: foot)
            .clamp(0.0, _maxScroll);
        if (to != offset.pixels) offset.correctBy(to - offset.pixels);
      }
      _laidOut = (room: room, heights: heights, top: top, foot: foot);
    }
    // The sheet's own extent, the parts that stay with it, as RenderViewport
    // reports its own with pinned slivers: the scrollbar's track runs from
    // the top of its box for it, beside the parts that stay. A page of the
    // keyboard's keys is the sheet's to set, from the view's height.
    offset.applyViewportDimension(size.height);
    offset.applyContentDimensions(0, _maxScroll);
  }

  /// Whether what scrolls is cut at the view's edges.
  bool get _clips => _maxScroll > 0 || offset.pixels != 0;

  @override
  void paint(PaintingContext context, Offset offset) {
    void scrolling(PaintingContext context, Offset offset) {
      for (final child in _parts) {
        if (_scrolls(child)) {
          context.paintChild(child, offset + _placeOf(child));
        }
      }
    }

    if (_clips) {
      _clip.layer = context.pushClipRect(
          needsCompositing, offset, _view, scrolling,
          oldLayer: _clip.layer);
    } else {
      _clip.layer = null;
      scrolling(context, offset);
    }
    // The parts that stay, over what scrolls.
    for (final child in [_header, _actions]) {
      if (!_scrolls(child)) {
        context.paintChild(child, offset + _placeOf(child));
      }
    }
  }

  final _clip = LayerHandle<ClipRectLayer>();

  @override
  void dispose() {
    _clip.layer = null;
    super.dispose();
  }

  @override
  void applyPaintTransform(RenderBox child, Matrix4 transform) {
    final place = _placeOf(child);
    transform.translateByDouble(place.dx, place.dy, 0, 1);
  }

  @override
  bool hitTestChildren(BoxHitTestResult result, {required Offset position}) {
    bool hit(RenderBox child) => result.addWithPaintOffset(
          offset: _placeOf(child),
          position: position,
          hitTest: (result, transformed) =>
              child.hitTest(result, position: transformed),
        );
    // Over what scrolls, the parts that stay; what scrolls, only in view.
    for (final child in [_actions, _header]) {
      if (!_scrolls(child) && hit(child)) return true;
    }
    if (!_view.contains(position)) return false;
    for (final child in _parts.reversed) {
      if (_scrolls(child) && hit(child)) return true;
    }
    return false;
  }

  @override
  Rect? describeApproximatePaintClip(RenderObject child) =>
      _clips && _scrolls(child as RenderBox) ? _view : null;

  /// What scrolls, in the tree a screen reader reads as far as it scrolls,
  /// out of view or not ([SingleChildScrollView]'s, from its view).
  @override
  Rect? describeSemanticsClip(RenderObject child) {
    if (!_scrolls(child as RenderBox)) return null;
    return Rect.fromLTRB(_view.left, _view.top - offset.pixels, _view.right,
        _view.bottom + _maxScroll - offset.pixels);
  }

  @override
  void describeSemanticsConfiguration(SemanticsConfiguration config) {
    super.describeSemanticsConfiguration(config);
    // The parts that stay apart from those that scroll ([_Stays]).
    config.addTagForChildren(RenderViewport.useTwoPaneSemantics);
  }

  @override
  void visitChildrenForSemantics(RenderObjectVisitor visitor) {
    // In paint order: what scrolls, then the parts that stay over it.
    for (final child in _parts) {
      if (_scrolls(child)) visitor(child);
    }
    for (final child in [_header, _actions]) {
      if (!_scrolls(child)) visitor(child);
    }
  }

  /// The scroll that shows [target] at [alignment] of the view where it
  /// scrolls, between the parts that stay; where it stays, or where it is
  /// the view itself, the scroll as it is.
  ///
  /// A target in the count, whatever of it is asked for (the line the
  /// focus moves to, the caret, a screen reader's node), shows the count
  /// whole, its helper line or message with it, where the view holds it,
  /// and else from its top. Every reveal of the count comes here: the
  /// view's own as it lays itself out, the focus moving with the
  /// keyboard's keys (Scrollable.ensureVisible), the text field showing
  /// its caret and anything else's showOnScreen ([showOnScreen]).
  @override
  RevealedOffset getOffsetToReveal(RenderObject target, double alignment,
      {Rect? rect, Axis? axis}) {
    if (target == this) {
      return RevealedOffset(offset: offset.pixels, rect: rect ?? paintBounds);
    }
    var part = target;
    while (part.parent != this) {
      part = part.parent!;
    }
    final child = part as RenderBox;
    final count = child == childForSlot(_Part.count);
    final bounds = count
        ? Offset.zero & child.size
        : MatrixUtils.transformRect(
            target.getTransformTo(child), rect ?? target.paintBounds);
    if (!_scrolls(child)) {
      return RevealedOffset(
          offset: offset.pixels, rect: bounds.shift(_placeOf(child)));
    }
    final from = count && bounds.height > _view.height ? 0.0 : alignment;
    final to = _startOf(child) +
        bounds.top -
        _view.top -
        (_view.height - bounds.height) * from;
    return RevealedOffset(offset: to, rect: bounds.shift(_placeOf(child, to)));
  }

  @override
  void showOnScreen({
    RenderObject? descendant,
    Rect? rect,
    Duration duration = Duration.zero,
    Curve curve = Curves.ease,
  }) {
    if (!offset.allowImplicitScrolling) {
      return super.showOnScreen(
          descendant: descendant, rect: rect, duration: duration, curve: curve);
    }
    final shown = RenderViewportBase.showInViewport(
      descendant: descendant,
      viewport: this,
      offset: offset,
      rect: rect,
      duration: duration,
      curve: curve,
    );
    super.showOnScreen(rect: shown, duration: duration, curve: curve);
  }

  // As a scroll view: as wide as its widest part, as high as its parts
  // together; no baseline, which would move as it scrolls.
  @override
  double computeMinIntrinsicWidth(double height) => children.fold(
      0, (width, child) => math.max(width, child.getMinIntrinsicWidth(height)));

  @override
  double computeMaxIntrinsicWidth(double height) => children.fold(
      0, (width, child) => math.max(width, child.getMaxIntrinsicWidth(height)));

  @override
  double computeMinIntrinsicHeight(double width) => children.fold(
      0, (height, child) => height + child.getMinIntrinsicHeight(width));

  @override
  double computeMaxIntrinsicHeight(double width) => children.fold(
      0, (height, child) => height + child.getMaxIntrinsicHeight(width));

  @override
  Size computeDryLayout(BoxConstraints constraints) {
    final parts = BoxConstraints.tightFor(width: constraints.maxWidth);
    final whole = children.fold(
        0.0, (height, child) => height + child.getDryLayout(parts).height);
    return constraints.constrain(Size(constraints.maxWidth, whole));
  }

  @override
  double? computeDryBaseline(
          BoxConstraints constraints, TextBaseline baseline) =>
      null;

  @override
  void debugFillProperties(DiagnosticPropertiesBuilder properties) {
    super.debugFillProperties(properties);
    properties
      ..add(FlagProperty('header',
          value: _scrolling.header, ifTrue: 'header scrolls'))
      ..add(FlagProperty('actions',
          value: _scrolling.actions, ifTrue: 'actions scroll'))
      ..add(DoubleProperty('maxScroll', _maxScroll));
  }
}
