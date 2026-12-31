import 'dart:math' as math;

import 'package:flutter/foundation.dart'
    show ValueListenable, listEquals, precisionErrorTolerance;
import 'package:flutter/gestures.dart' show PointerScrollEvent;
import 'package:flutter/material.dart';
import 'package:flutter/physics.dart' show FrictionSimulation, Simulation;
import 'package:flutter/rendering.dart' show ScrollDirection;
import 'package:flutter/scheduler.dart';
import 'package:flutter/semantics.dart';
import 'package:two_dimensional_scrollables/two_dimensional_scrollables.dart';

/// One column of a [LazyTable]: its width, its header, and what a tap on
/// the header does.
@immutable
class LazyTableColumn {
  const LazyTableColumn({
    required this.width,
    required this.label,
    this.tooltip,
    this.onSort,
    this.numeric = false,
  });

  /// The column's whole width on the screen, its padding included.
  final double width;

  /// The header's content, in the table's heading style. A screen reader
  /// reads its words: a text's whole, past an ellipsis; an icon's
  /// semantic label.
  final Widget label;

  /// The header's words on a long press, when it has them: shown, not
  /// read, as a screen reader reads the [label]'s own words, which it
  /// would else read twice.
  final String? tooltip;

  /// A tap on the header, given the order the rows are then sorted in: a
  /// tap on the column the rows are sorted by turns its order over, a tap
  /// on another sorts by it, ascending, as Material's data table does.
  /// Null: the header takes no tap and keeps no room for the sort arrow.
  final ValueChanged<bool>? onSort;

  /// A column of numbers: its header and its cells at the right edge, in
  /// Arabic as in English, as Material's data table sets numbers.
  final bool numeric;
}

/// The rows' checkboxes of a [LazyTable], in a column of their own before
/// its columns, as Material's data table shows them: a tap on a row's
/// checkbox, or anywhere on the row, ticks or unticks it; the header's
/// ticks every row, or unticks them all when some are ticked.
@immutable
class LazyTableSelection {
  const LazyTableSelection({
    required this.isSelected,
    required this.onChanged,
    this.onChangedAll,
  });

  /// Whether [row] is ticked.
  final bool Function(int row) isSelected;

  /// [row] ticked, or unticked.
  final void Function(int row, bool selected) onChanged;

  /// The header's checkbox: every row ticked, or every row unticked. Null:
  /// [onChanged] of each row that changes.
  final ValueChanged<bool>? onChangedAll;
}

/// A column's share of the room of a [LazyTable] that fills it
/// ([lazyTableWidthsFilling]): a [fixed] width, or a part of the room the
/// fixed ones leave, in proportion to [weight].
typedef LazyTableShare = ({double? fixed, double weight});

/// The columns' widths, their padding included, that fill [room], or
/// [minWidth] when it is wider, as DataTable2 fills it: each column a
/// [LazyTableShare]; none narrower than 50; the table's [horizontalMargin]
/// added to the first and the last, half of it to the first after a
/// [LazyTableSelection]'s column ([selectable]), whose width is the
/// table's own.
///
/// [least] gives each column its least width, its padding but not the
/// margins included: its heading's ([TableHeadings.widthOf] and the column
/// spacing). A column it would share narrower takes that width, and the
/// others share what is left, in proportion; columns that need more than
/// the room together are wider than it, and the table scrolls sideways.
/// [most] gives a column, when not null, the most it takes, the margins
/// not included: the room it scrolls in, beside the pinned columns, so
/// that its heading can show whole; the others share what it leaves, and
/// the table is narrower than [minWidth] when every column is at its most.
/// A column's least wins over its most.
List<double> lazyTableWidthsFilling({
  required double room,
  double? minWidth,
  required List<LazyTableShare> shares,
  required double horizontalMargin,
  bool selectable = false,
  List<double>? least,
  List<double?>? most,
}) {
  if (shares.isEmpty) return const [];
  assert(least == null || least.length == shares.length);
  assert(most == null || most.length == shares.length);
  final margin = horizontalMargin;
  final selection = selectable ? LazyTable.selectionWidth(margin) : 0.0;
  final firstMargin = selectable ? margin / 2 : margin;
  final fixed = shares.fold<double>(0, (sum, s) => sum + (s.fixed ?? 0));
  final free = math.max(0.0,
      math.max(room, minWidth ?? 0) - selection - margin - firstMargin - fixed);
  final widths = [for (final share in shares) share.fixed ?? 0.0];
  // The shared columns take what is free in proportion to their weights;
  // one narrower than its least takes its least, and the others share the
  // rest again; then one wider than its most takes its most, and the
  // others share the rest again.
  final open = [
    for (final (index, share) in shares.indexed)
      if (share.fixed == null) index,
  ];
  double leastOf(int i) => least?[i] ?? 0;
  double mostOf(int i) =>
      math.max(most?[i] ?? double.infinity, leastOf(i));
  var left = free;
  while (open.isNotEmpty) {
    final weights = open.fold<double>(0, (sum, i) => sum + shares[i].weight);
    double shareOf(int i) =>
        weights == 0 ? 0 : left * shares[i].weight / weights;
    final short = [
      for (final i in open)
        if (shareOf(i) < leastOf(i)) i,
    ];
    final long = short.isNotEmpty
        ? const <int>[]
        : [
            for (final i in open)
              if (shareOf(i) > mostOf(i)) i,
          ];
    if (short.isEmpty && long.isEmpty) {
      for (final i in open) {
        widths[i] = shareOf(i);
      }
      break;
    }
    for (final i in short.isNotEmpty ? short : long) {
      widths[i] = short.isNotEmpty ? leastOf(i) : mostOf(i);
      left = math.max(0, left - widths[i]);
      open.remove(i);
    }
  }
  for (var i = 0; i < widths.length; i++) {
    widths[i] = math.max(_minColumnWidth, widths[i]);
  }
  if (widths.length == 1) {
    widths[0] += margin + firstMargin;
  } else {
    widths[0] += firstMargin;
    widths[widths.length - 1] += margin;
  }
  return widths;
}

/// The margin [lazyTableWidthsFilling] adds to column [index] of [count]:
/// at the table's start edge to the first ([selectable]: half of it, after
/// the checkboxes), at its end edge to the last, none to the others. A
/// column's heading has the room it scrolls in less this and its [least]'s
/// column spacing.
double lazyTableEdgeOf(int index,
        {required int count,
        required double horizontalMargin,
        bool selectable = false}) =>
    (index == 0 ? (selectable ? horizontalMargin / 2 : horizontalMargin) : 0) +
    (index == count - 1 ? horizontalMargin : 0);

/// The narrowest a column of [lazyTableWidthsFilling] is.
const _minColumnWidth = 50.0;

/// A table that builds only the cells in view ([TableView]): a page of
/// many rows and columns holds, in its widgets and in the tree read by a
/// screen reader, what the screen shows, and a scroll changes only those
/// cells.
///
/// The header row and the first [pinnedRowCount] rows under it stay at the
/// top; the first [pinnedColumnCount] columns stay at the start edge, the
/// right in Arabic and the left in English, where the table starts and
/// from where it scrolls sideways. The sideways scroll comes to rest with
/// a column's edge at the pinned columns' edge, or at the start edge with
/// none pinned, as a spreadsheet scrolls ([_SidewaysRests]): no column
/// rests half under them. While columns lie beyond its far edge, the table
/// fades out toward that edge; while columns lie before its start, the
/// pinned columns cast a shadow over the columns beside them, as the start
/// edge itself does with none pinned.
///
/// It is drawn as the app's data tables are ([DataTableTheme]): the
/// header in the heading colour and style, a divider over each row under
/// it (or under the header and each row, [showBottomBorder]), the pinned
/// columns in [pinnedColumnsColor], the header over them in [cornerColor];
/// each column padded by [horizontalMargin] at the table's two outer edges
/// and by half the [columnSpacing] between columns. A [selection] adds the
/// rows' checkboxes before the columns, and a ticked row's shade.
class LazyTable extends StatefulWidget {
  const LazyTable({
    super.key,
    required this.columns,
    required this.rowCount,
    required this.cellBuilder,
    required this.headingRowHeight,
    required this.rowHeight,
    this.onRowTap,
    this.onCellTap,
    this.rowDecoration,
    this.rowColor,
    this.selection,
    this.rowSemanticsLabel,
    this.rowSemanticsActions,
    this.pinnedRowCount = 0,
    this.pinnedColumnCount = 0,
    this.sortColumnIndex,
    this.sortAscending = true,
    this.horizontalMargin = 24,
    this.columnSpacing = 56,
    this.pinnedColumnsColor,
    this.cornerColor,
    this.dataTextStyle,
    this.showBottomBorder = false,
    this.decoration,
    this.bottomPadding = 0,
    this.verticalController,
    this.horizontalController,
  })  : assert(pinnedRowCount >= 0 && pinnedRowCount <= rowCount),
        assert(pinnedColumnCount >= 0);

  final List<LazyTableColumn> columns;

  /// The rows under the header.
  final int rowCount;

  /// The content of the cell of [row] (0 is the first row under the
  /// header) in [column], placed at its start, centred in its height.
  final Widget Function(BuildContext context, int row, int column) cellBuilder;

  final double headingRowHeight;

  /// Every row's height under the header.
  final double rowHeight;

  /// What a tap anywhere on [row] does; null where it takes none. With a
  /// [selection], a row it leaves without a tap ticks or unticks.
  final VoidCallback? Function(int row)? onRowTap;

  /// What a tap on the cell of [row] in [column] does, when each cell has
  /// its own: given, it takes the place of [onRowTap] in every cell, and a
  /// null takes no tap there. The row's one node for a screen reader
  /// ([rowSemanticsLabel]) takes the tap of the cell it is on.
  final VoidCallback? Function(int row, int column)? onCellTap;

  /// [row]'s own decoration, in place of its divider and its colour; null
  /// keeps those.
  final Decoration? Function(int row)? rowDecoration;

  /// [row]'s colour in its states (ticked: [WidgetState.selected]), in
  /// place of a ticked row's shade, and its cells' ink; the pinned columns
  /// keep their own colour. Null, or a null colour: none, or the shade of
  /// a ticked row.
  final WidgetStateProperty<Color?>? Function(int row)? rowColor;

  /// The rows' checkboxes, in a column before [columns]; none while the
  /// table has no rows.
  final LazyTableSelection? selection;

  /// What a screen reader says for [row], when given: the row is then one
  /// node, which also takes the row's tap, says whether it is ticked
  /// ([selection]) and offers [rowSemanticsActions]; its cells add none.
  /// The node is on the row's first cell, or, while no column is pinned
  /// and the table is scrolled sideways, its first cell in view. Null: each
  /// cell is a node of its own.
  ///
  /// With an accessibility service on, a scroll updates every node in view
  /// in each frame, and Android's bridge does it on the UI thread: one node
  /// a row, not one a cell, keeps that within a frame on a slow phone.
  final String Function(int row)? rowSemanticsLabel;

  /// What [row]'s one node ([rowSemanticsLabel]) offers a screen reader
  /// besides its tap: what the buttons in its cells do.
  final Map<CustomSemanticsAction, VoidCallback> Function(int row)?
      rowSemanticsActions;

  /// The rows under the header that stay at the top with it.
  final int pinnedRowCount;

  /// The columns that stay at the start edge; with a [selection], its
  /// column stays with them.
  final int pinnedColumnCount;

  /// The column the rows are sorted by, which shows the sort arrow.
  final int? sortColumnIndex;
  final bool sortAscending;

  final double horizontalMargin;
  final double columnSpacing;

  /// The pinned columns' colour under the header.
  final Color? pinnedColumnsColor;

  /// The colour of the header over the pinned columns, and of the pinned
  /// rows' cells in them.
  final Color? cornerColor;

  /// The cells' text style; the theme's data table style when null.
  final TextStyle? dataTextStyle;

  /// A divider under the header and under each row, in place of one over
  /// each row under the header, as a PaginatedDataTable2 draws them.
  final bool showBottomBorder;

  /// The table's own frame, in place of the theme's
  /// ([DataTableThemeData.decoration]).
  final Decoration? decoration;

  /// Room after the last row, so that it can scroll clear of what floats
  /// over the table's end.
  final double bottomPadding;

  final ScrollController? verticalController;
  final ScrollController? horizontalController;

  /// The padding of [column] (0 is the first of the given columns, after
  /// a [selection]'s while the table is [selectable]): the
  /// [horizontalMargin] at the table's two outer edges, half of it after
  /// the selection's column, and half the [columnSpacing] between columns.
  /// A column's content, its heading's included, has its width less this.
  static EdgeInsetsDirectional paddingOf(
    int column, {
    required int columnCount,
    required bool selectable,
    required double horizontalMargin,
    required double columnSpacing,
  }) =>
      EdgeInsetsDirectional.only(
        start: column == 0
            ? (selectable ? horizontalMargin / 2 : horizontalMargin)
            : columnSpacing / 2,
        end: column == columnCount - 1 ? horizontalMargin : columnSpacing / 2,
      );

  /// The width of a [selection]'s column, its padding included: as
  /// Material's data table gives it.
  static double selectionWidth(double horizontalMargin) =>
      horizontalMargin + Checkbox.width + horizontalMargin / 2;

  /// How far in from the far edge the table fades, while columns lie
  /// beyond it: Android's fading edge, sized for numbers at a large text
  /// size.
  static const fadeExtent = 32.0;

  @override
  State<LazyTable> createState() => _LazyTableState();
}

/// The colour of the surface under [context], as it is painted: the
/// nearest [Material] with a colour, its elevation's tint included, as
/// Material 3 paints it; the scheme's surface under none.
Color _surfaceUnder(BuildContext context) {
  final theme = Theme.of(context);
  Color? painted;
  context.visitAncestorElements((element) {
    final material = element.widget;
    if (material is! Material) return true;
    final color = material.color ??
        switch (material.type) {
          MaterialType.canvas => theme.canvasColor,
          MaterialType.card => theme.cardColor,
          _ => null,
        };
    if (color == null) return true;
    painted = theme.useMaterial3
        ? ElevationOverlay.applySurfaceTint(
            color, material.surfaceTintColor, material.elevation)
        : color;
    return false;
  });
  return painted ?? theme.colorScheme.surface;
}

class _LazyTableState extends State<LazyTable> {
  // The scroll bars follow the table's scrolling through these.
  ScrollController? _ownVertical;
  ScrollController? _ownHorizontal;

  ScrollController get _vertical =>
      widget.verticalController ?? (_ownVertical ??= ScrollController());
  ScrollController get _horizontal =>
      widget.horizontalController ?? (_ownHorizontal ??= ScrollController());

  /// Where each of the table's columns ends, from its start edge, as last
  /// built.
  List<double> _columnEnds = const [];

  /// The first column in view, which holds a row's node for a screen
  /// reader while no column is pinned ([LazyTable.rowSemanticsLabel]): the
  /// cells in view are built again when it changes, as the table scrolls
  /// sideways past a column.
  int _leadColumn = 0;

  ScrollController? _followed;

  /// Whether columns lie beyond the far edge, as the sideways scroll last
  /// said: the table then fades out toward it.
  final _beyondEnd = ValueNotifier(false);

  /// Whether columns lie before the start edge, under the pinned ones:
  /// they then cast a shadow over the columns that scroll; with none
  /// pinned, the start edge casts it.
  final _beyondStart = ValueNotifier(false);

  /// The header's and the rows' height, as last built.
  double _rowsExtent = 0;

  /// Where the rows end on the table, from its top, while it paints over
  /// them ([_beyondEnd], [_beyondStart]): the table's height while the
  /// last row ends below it; null while it paints nothing. A scroll down
  /// changes it, and so repaints what it paints, only while the last row
  /// ends on the table.
  final _rowsEnd = ValueNotifier<double?>(null);

  /// Where the sideways scroll comes to rest, as the table last laid out.
  final _rests = _SidewaysRests();
  late final _restingPhysics = _RestingPhysics(_rests);

  /// Follows the sideways scroll's extents beyond its two edges, as it
  /// scrolls and as the table's room or columns change, and where the rows
  /// end as they scroll. The blank room after the last column is not a
  /// column beyond the far edge.
  bool _onScroll(Notification notification) {
    final metrics = switch (notification) {
      ScrollNotification(depth: 0, :final metrics) => metrics,
      ScrollMetricsNotification(depth: 0, :final metrics) => metrics,
      _ => null,
    };
    if (metrics == null) return false;
    if (metrics.axis == Axis.horizontal) {
      _beyondEnd.value =
          metrics.extentAfter - _rests.blank > precisionErrorTolerance;
      _beyondStart.value = metrics.extentBefore > precisionErrorTolerance;
      _updateRowsEnd();
    } else {
      _updateRowsEnd(metrics);
    }
    return false;
  }

  /// [_rowsEnd], the rows scrolled as [rows] says, else as last laid out.
  void _updateRowsEnd([ScrollMetrics? rows]) {
    if (!_beyondEnd.value && !_beyondStart.value) {
      _rowsEnd.value = null;
      return;
    }
    final metrics = rows ?? (_vertical.hasClients ? _vertical.position : null);
    final end = metrics != null && metrics.hasPixels
        ? _rowsExtent - metrics.pixels
        : _rowsExtent;
    // Rows that end below the table: no end to keep to, so a table that
    // grows is drawn to its new height in the frame it grows.
    _rowsEnd.value = math.max(
        0,
        metrics != null &&
                metrics.hasViewportDimension &&
                end >= metrics.viewportDimension
            ? double.infinity
            : end);
  }

  @override
  void initState() {
    super.initState();
    _follow();
  }

  @override
  void didUpdateWidget(LazyTable oldWidget) {
    super.didUpdateWidget(oldWidget);
    _follow();
  }

  /// Follows the sideways scroll for [_leadColumn].
  void _follow() {
    final controller = _horizontal;
    if (identical(controller, _followed)) return;
    _followed?.removeListener(_updateLeadColumn);
    _followed = controller..addListener(_updateLeadColumn);
  }

  void _updateLeadColumn() {
    final controller = _followed;
    if (controller == null || !controller.hasClients) return;
    final offset = controller.offset;
    var lead = 0;
    while (lead < _columnEnds.length - 1 && _columnEnds[lead] <= offset) {
      lead++;
    }
    if (lead == _leadColumn) return;
    if (widget.rowSemanticsLabel == null || widget.pinnedColumnCount > 0) {
      _leadColumn = lead;
      return;
    }
    // A scroll can come during a frame's layout (a table that shrinks):
    // the cells are built again after it.
    if (SchedulerBinding.instance.schedulerPhase ==
        SchedulerPhase.persistentCallbacks) {
      SchedulerBinding.instance.addPostFrameCallback((_) {
        if (mounted) setState(() => _leadColumn = lead);
      });
    } else {
      setState(() => _leadColumn = lead);
    }
  }

  @override
  void dispose() {
    _followed?.removeListener(_updateLeadColumn);
    _beyondEnd.dispose();
    _beyondStart.dispose();
    _rowsEnd.dispose();
    _ownVertical?.dispose();
    _ownHorizontal?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final tableTheme = DataTableTheme.of(context);
    final columns = widget.columns;
    // The checkboxes' column, while there are rows to tick, is the table's
    // first; the given columns follow it.
    final selection = widget.rowCount > 0 ? widget.selection : null;
    final first = selection == null ? 0 : 1;
    final pinnedColumns =
        widget.pinnedColumnCount == 0 ? 0 : first + widget.pinnedColumnCount;
    final divider = Divider.createBorderSide(context,
        width: tableTheme.dividerThickness ?? 1.0);
    final headingColor = tableTheme.headingRowColor?.resolve(const {});
    final headingStyle =
        tableTheme.headingTextStyle ?? theme.textTheme.titleSmall!;
    final dataStyle = widget.dataTextStyle ??
        tableTheme.dataTextStyle ??
        theme.textTheme.bodyMedium!;
    final selectedColor = theme.colorScheme.primary.withValues(alpha: 0.08);
    // The header is the table's row 0; the given rows follow it.
    final pinnedRows = 1 + widget.pinnedRowCount;
    final lastRow = widget.rowCount;
    final margin = widget.horizontalMargin;

    EdgeInsetsDirectional paddingOf(int column) => LazyTable.paddingOf(
          column - first,
          columnCount: columns.length,
          selectable: selection != null,
          horizontalMargin: margin,
          columnSpacing: widget.columnSpacing,
        );
    // A number's column at the right edge, in either direction.
    AlignmentGeometry alignmentOf(int column) =>
        column >= first && columns[column - first].numeric
            ? Alignment.centerRight
            : AlignmentDirectional.centerStart;
    final checkboxPadding =
        EdgeInsetsDirectional.only(start: margin, end: margin / 2);

    // A header's tap and its ink on the table's one surface, under the
    // cells' colours, as on a DataTable2.
    Widget tappable(Widget child, VoidCallback onTap,
            {WidgetStateProperty<Color?>? overlayColor}) =>
        InkWell(onTap: onTap, overlayColor: overlayColor, child: child);

    Color? cornerOr(Color? color, int column) =>
        column < pinnedColumns ? widget.cornerColor ?? headingColor : color;

    Widget header(int column) {
      final Widget label;
      if (selection != null && column == 0) {
        final ticked = [
          for (var row = 0; row < widget.rowCount; row++)
            selection.isSelected(row),
        ];
        final all = ticked.every((ticked) => ticked);
        final some = !all && ticked.any((ticked) => ticked);
        label = Container(
          padding: checkboxPadding,
          alignment: Alignment.center,
          child: Checkbox(
            value: some ? null : all,
            tristate: true,
            // Some ticked: all of them; else as the box turns.
            onChanged: (checked) {
              final tick = some || (checked ?? false);
              if (selection.onChangedAll case final onChangedAll?) {
                onChangedAll(tick);
                return;
              }
              for (var row = 0; row < widget.rowCount; row++) {
                if (ticked[row] != tick) selection.onChanged(row, tick);
              }
            },
          ),
        );
      } else {
        final spec = columns[column - first];
        final onSort = spec.onSort;
        final sorted = widget.sortColumnIndex == column - first;
        Widget content = Container(
          padding: paddingOf(column),
          alignment: alignmentOf(column),
          child: DefaultTextStyle(
            style: headingStyle,
            softWrap: false,
            child: Row(
              // A number's header from the right edge: the arrow before it.
              textDirection: spec.numeric ? TextDirection.rtl : null,
              children: [
                Flexible(child: spec.label),
                if (onSort != null) ...[
                  _SortArrow(visible: sorted, up: widget.sortAscending),
                  const SizedBox(width: _SortArrow.padding),
                ],
              ],
            ),
          ),
        );
        // The label's words are the heading's for a screen reader; the
        // tooltip, read after them, would repeat them.
        if (spec.tooltip case final tooltip?) {
          content = Tooltip(
              message: tooltip, excludeFromSemantics: true, child: content);
        }
        if (onSort != null) {
          content = tappable(
            content,
            () => onSort(!sorted || !widget.sortAscending),
            overlayColor: tableTheme.headingRowColor,
          );
        }
        label = content;
      }
      return DecoratedBox(
        decoration: BoxDecoration(
          color: cornerOr(headingColor, column),
          border: widget.showBottomBorder ? Border(bottom: divider) : null,
        ),
        child: label,
      );
    }

    Widget cell(BuildContext context, int row, int column) {
      final pinnedColumn = column < pinnedColumns;
      final selected = selection?.isSelected(row) ?? false;
      final rowColor = widget.rowColor?.call(row);
      final states = {if (selected) WidgetState.selected};
      final color = pinnedColumn
          ? (row < widget.pinnedRowCount
                  ? widget.cornerColor
                  : widget.pinnedColumnsColor) ??
              (selected ? selectedColor : null)
          : rowColor?.resolve(states) ?? (selected ? selectedColor : null);
      final decoration = widget.rowDecoration?.call(row) ??
          BoxDecoration(
            color: color,
            border: widget.showBottomBorder
                ? Border(bottom: divider)
                : Border(top: divider),
          );
      Widget content = selection != null && column == 0
          ? Container(
              padding: checkboxPadding,
              alignment: Alignment.center,
              child: Checkbox(
                value: selected,
                onChanged: (checked) =>
                    selection.onChanged(row, checked ?? false),
              ),
            )
          : Container(
              padding: paddingOf(column),
              alignment: alignmentOf(column),
              child: DefaultTextStyle(
                style: dataStyle,
                child: widget.cellBuilder(context, row, column - first),
              ),
            );
      final onCellTap = widget.onCellTap;
      final onTap = onCellTap != null && column >= first
          ? onCellTap(row, column - first)
          : widget.onRowTap?.call(row) ??
              (selection == null
                  ? null
                  : () => selection.onChanged(row, !selected));
      Widget tap(Widget child) => onTap == null
          ? child
          : _CellTap(onTap: onTap, overlayColor: rowColor, child: child);
      final rowLabel = widget.rowSemanticsLabel;
      if (rowLabel == null) {
        content = tap(content);
      } else if (column == (pinnedColumns > 0 ? 0 : _leadColumn)) {
        // The row's one node for a screen reader, with its tap, on its
        // first cell; while no column is pinned, on its first cell in view.
        content = Semantics(
          container: true,
          label: rowLabel(row),
          checked: selection != null ? selected : null,
          customSemanticsActions: widget.rowSemanticsActions?.call(row),
          child: tap(ExcludeSemantics(child: content)),
        );
      } else {
        content = ExcludeSemantics(child: tap(content));
      }
      return DecoratedBox(decoration: decoration, child: content);
    }

    // Every column's edges on a grid of 1/64 dp, which the table's sums of
    // widths keep exact: a table as wide as its room does not scroll by a
    // rounding error.
    double onGrid(double extent) => (extent * 64).roundToDouble() / 64;
    final widths = <double>[];
    final ends = <double>[];
    var start = 0.0;
    var end = 0.0;
    for (final width in [
      if (selection != null) LazyTable.selectionWidth(margin),
      for (final column in columns) column.width,
    ]) {
      end += width;
      widths.add(onGrid(end) - onGrid(start));
      ends.add(onGrid(end));
      start = end;
    }
    _columnEnds = ends;
    final rtl = Directionality.of(context) == TextDirection.rtl;
    final pinnedEdge = pinnedColumns == 0 ? 0.0 : ends[pinnedColumns - 1];
    // The scrolling columns' edges, from the scroll's start.
    final edges = [
      0.0,
      for (final end in ends.skip(pinnedColumns)) end - pinnedEdge,
    ];
    // The table in a room [width] wide: the sideways scroll's rests, and the
    // blank room after the last column that takes its end to one.
    Widget table(double width) {
      // New rests settle the scroll as new extents do (the viewport then
      // applies its dimensions anew, and a scroll at rest goes to the
      // nearest rest): with the extents kept, a correction of nothing
      // makes it apply them anew. Columns that change their widths but not
      // their total move their edges, not the scroll's end.
      if (_rests.layOut(edges, width - pinnedEdge) &&
          _horizontal.hasClients &&
          _horizontal.position.hasPixels) {
        _horizontal.position.correctBy(0);
      }
      final blank = _rests.blank;
      return TableView.builder(
        // Only the cells in view, none beyond: with an accessibility service
        // on, every cell built is a node a scroll updates in each frame. The
        // package's TableView (0.5.7) takes the extent only through this
        // deprecated parameter.
        // ignore: deprecated_member_use
        cacheExtent: 0,
        verticalDetails: ScrollableDetails.vertical(controller: _vertical),
        // From the start edge: the right in Arabic, the left in English.
        horizontalDetails: ScrollableDetails(
          direction: rtl ? AxisDirection.left : AxisDirection.right,
          controller: _horizontal,
          physics: _restingPhysics,
        ),
        pinnedRowCount: pinnedRows,
        pinnedColumnCount: pinnedColumns,
        rowCount: 1 + widget.rowCount,
        columnCount: widths.length,
        columnBuilder: (column) => TableSpan(
          extent: FixedTableSpanExtent(widths[column]),
          padding: column == widths.length - 1 && blank > 0
              ? TableSpanPadding(trailing: blank)
              : null,
        ),
        rowBuilder: (row) => TableSpan(
          extent: FixedTableSpanExtent(
              onGrid(row == 0 ? widget.headingRowHeight : widget.rowHeight)),
          // The room after the last row scrolls with the rows; a pinned last
          // row has nothing to scroll clear.
          padding:
              row == lastRow && row >= pinnedRows && widget.bottomPadding > 0
                  ? TableSpanPadding(trailing: widget.bottomPadding)
                  : null,
        ),
        cellBuilder: (context, vicinity) => TableViewCell(
          child: vicinity.row == 0
              ? header(vicinity.column)
              : cell(context, vicinity.row - 1, vicinity.column),
        ),
      );
    }

    // No wider than its columns, from the start edge: any room they do not
    // take stays after the last. Each axis has its bar: both axes report
    // from the one viewport. The vertical one shows while the table
    // scrolls. The sideways one shows at rest too, whenever the columns
    // are wider than the room (Flutter draws none when nothing scrolls):
    // the line goes on past the screen's edge, which nothing else says. It
    // is drawn in the scheme's outline, 3:1 or more on the table's
    // surfaces, as a mark of a component's state needs (WCAG 1.4.11);
    // Android's resting grey reads 1.8:1 on the light surface. Material's
    // Scrollbar takes its colour from its theme only. Under the bars, the
    // far edge fades while columns lie beyond it, as Android fades a
    // scrolling view's edge: a number the edge cuts between its digits
    // then reads as cut, not as a shorter number. It fades into the colour
    // of the surface the table is on, painted over the cells: a mask
    // (ShaderMask) would draw the whole table through a layer of its own
    // in every frame of a scroll. Scrolled from its start, the pinned
    // columns cast a shadow over the columns that pass under them, as a
    // spreadsheet's frozen columns do, so a number half under them is not
    // read as whole either; a line in the outline variant marks their
    // edge, which a shadow on the dark theme's surface does not: in the
    // app's theme, black on near black reads 1.03:1 beside the cells, the
    // line 5.8:1 (light: 1.7:1, and 4.9:1 with the line). Material 3
    // marks the dark theme's layers by tone, not by shadow. With no column
    // pinned, the start edge casts the same shadow while columns lie
    // before it, without the line, as no pinned column has an edge to
    // mark. The start edge does not fade: a column rests with its edge
    // there, its text from that edge in Arabic (a number's too), so a
    // fade would lie over the start of its text at rest; the shadow, 6 dp,
    // lies over its padding.
    final outline = theme.colorScheme.outline;
    final surface = _surfaceUnder(context);
    final rowsExtent = onGrid(widget.headingRowHeight) +
        widget.rowCount * onGrid(widget.rowHeight);
    if (rowsExtent != _rowsExtent) {
      _rowsExtent = rowsExtent;
      _updateRowsEnd();
    }
    return Align(
      alignment: AlignmentDirectional.topStart,
      child: ConstrainedBox(
        constraints: BoxConstraints(
            maxWidth: widths.fold(0.0, (sum, width) => sum + width)),
        // A mouse wheel's step comes to rest on the next column edge its
        // way: one shorter than half a column would else come back. A
        // finger, a trackpad (whose pan is a drag) or the bar's thumb comes
        // to rest on the nearer edge.
        child: Listener(
          onPointerSignal: (event) {
            if (event is PointerScrollEvent) _rests.wheel = true;
          },
          onPointerDown: (_) => _rests.wheel = false,
          onPointerPanZoomStart: (_) => _rests.wheel = false,
          child: Container(
            decoration: widget.decoration ?? tableTheme.decoration,
            child: Scrollbar(
              controller: _vertical,
              notificationPredicate: (notification) =>
                  notification.depth == 0 &&
                  notification.metrics.axis == Axis.vertical,
              child: ScrollbarTheme(
                data: ScrollbarTheme.of(context)
                    .copyWith(thumbColor: WidgetStatePropertyAll(outline)),
                child: Scrollbar(
                  controller: _horizontal,
                  thumbVisibility: true,
                  notificationPredicate: (notification) =>
                      notification.depth == 0 &&
                      notification.metrics.axis == Axis.horizontal,
                  child: NotificationListener<Notification>(
                    onNotification: _onScroll,
                    child: CustomPaint(
                      foregroundPainter: _EdgesPainter(
                        beyondEnd: _beyondEnd,
                        beyondStart: _beyondStart,
                        rowsEnd: _rowsEnd,
                        pinnedEdge: pinnedEdge,
                        surface: surface,
                        shadow: theme.colorScheme.shadow
                            .withValues(alpha: _EdgesPainter.shadowOpacity),
                        edge: theme.colorScheme.outlineVariant,
                        textDirection: Directionality.of(context),
                      ),
                      child: Material(
                        type: MaterialType.transparency,
                        child: LayoutBuilder(
                            builder: (context, constraints) =>
                                table(constraints.maxWidth)),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Where a [LazyTable]'s sideways scroll comes to rest, as a spreadsheet
/// scrolls sideways: a column's edge at the pinned columns' edge, or at
/// the table's start edge with none pinned, so that no column rests half
/// under them, its text cut to read as another. The scroll's end is such
/// an edge too: [blank] room after the last column takes it there. A
/// column wider than the room beside the pinned ones rests anywhere along
/// it, so that every part of it can be read.
///
/// The table lays it out ([layOut]) whenever it lays out its columns, and
/// [_RestingPhysics] reads it as the scroll settles: a Scrollable keeps
/// the physics it was first given while they are of the same type. The
/// table settles the scroll again whenever the rests change.
class _SidewaysRests {
  List<double> _edges = const [0];
  double _room = 0;

  /// The rests, in order: each a stretch, from and to, one point for a
  /// column's edge.
  List<(double, double)> _stretches = const [(0, 0)];

  /// The blank room after the last column.
  double blank = 0;

  /// Whether the last move of the scroll was a mouse wheel's.
  bool wheel = false;

  /// The rests for the scrolling columns' [edges] (where each starts, from
  /// the scroll's start, and where the last ends) in [room] beside the
  /// pinned ones; whether they changed.
  bool layOut(List<double> edges, double room) {
    if (room == _room && listEquals(edges, _edges)) return false;
    _edges = edges;
    _room = room;
    // Where the scroll would end, the last column at the far edge; and
    // the first rest at or after it, the end.
    final flush = math.max(0.0, edges.last - room);
    final stretches = <(double, double)>[];
    for (var i = 0; i + 1 < edges.length; i++) {
      final from = edges[i];
      final to = math.max(from, edges[i + 1] - room);
      if (to >= flush - _onEdge) {
        final end = math.max(from, flush);
        stretches.add((from, end));
        blank = end - flush;
        break;
      }
      stretches.add((from, to));
    }
    if (stretches.isEmpty) {
      stretches.add((0, 0));
      blank = 0;
    }
    if (listEquals(stretches, _stretches)) return false;
    _stretches = stretches;
    return true;
  }

  /// Whether [offset] is a rest, give or take [tolerance].
  bool isRest(double offset, double tolerance) => _stretches.any(
      (rest) => offset >= rest.$1 - tolerance && offset <= rest.$2 + tolerance);

  /// The rest nearest [offset].
  double nearest(double offset) {
    var best = _stretches.first.$1;
    for (final (from, to) in _stretches) {
      final at = offset.clamp(from, to);
      if ((at - offset).abs() < (best - offset).abs()) best = at;
    }
    return best;
  }

  /// The first rest past [offset], by more than [tolerance], toward the
  /// scroll's end ([direction] 1) or its start (-1); the end or the start
  /// past the last.
  double next(double offset, int direction, double tolerance) {
    if (direction > 0) {
      for (final (from, to) in _stretches) {
        if (from > offset + tolerance) return from;
        if (to > offset + tolerance) return to;
      }
      return _stretches.last.$2;
    }
    for (final (from, to) in _stretches.reversed) {
      if (to < offset - tolerance) return to;
      if (from < offset - tolerance) return from;
    }
    return _stretches.first.$1;
  }

  /// A width within which a scroll's end is a column's edge: the table's
  /// grid of 1/64 dp, and a rounding error.
  static const _onEdge = 1 / 64;
}

/// A [LazyTable]'s sideways physics: a scroll comes to rest on one of its
/// [rests], as a picker's wheel settles on an item
/// ([FixedExtentScrollPhysics]). Let go still, jumped to or given new
/// widths, it settles on the nearest rest; flung, on the rest nearest
/// where it would stop by itself, never behind where it was let go, and,
/// too weak to pass the nearest, on the next one its way; stepped by a
/// mouse wheel, on the next rest the step's way.
class _RestingPhysics extends ScrollPhysics {
  const _RestingPhysics(this.rests, {super.parent});

  final _SidewaysRests rests;

  @override
  _RestingPhysics applyTo(ScrollPhysics? ancestor) =>
      _RestingPhysics(rests, parent: buildParent(ancestor));

  @override
  Simulation? createBallisticSimulation(
      ScrollMetrics position, double velocity) {
    final pixels = position.pixels;
    // Out of range, or headed out of it: the platform's own ballistics,
    // which stop at the scroll's start or its end, both rests.
    if ((velocity <= 0 && pixels <= position.minScrollExtent) ||
        (velocity >= 0 && pixels >= position.maxScrollExtent)) {
      return super.createBallisticSimulation(position, velocity);
    }
    final tolerance = toleranceFor(position);
    // Off the rest by less than the tolerance (a fling's friction stops
    // within a pixel of it, 0.17 dp at 3 pixels a dp), a spring still
    // takes it there: only on it is the column's edge at the edge.
    Simulation? settleOn(double rest) =>
        (rest - pixels).abs() < precisionErrorTolerance &&
                velocity.abs() < tolerance.velocity
            ? null
            : ScrollSpringSimulation(spring, pixels, rest, velocity,
                tolerance: tolerance);
    if (velocity.abs() < tolerance.velocity) {
      // A wheel's step: the scroll moved toward its end ([reverse]) or
      // its start.
      final step = rests.wheel && position is ScrollPosition
          ? switch (position.userScrollDirection) {
              ScrollDirection.reverse => 1,
              ScrollDirection.forward => -1,
              ScrollDirection.idle => 0,
            }
          : 0;
      return settleOn(step == 0 || rests.isRest(pixels, tolerance.distance)
          ? rests.nearest(pixels)
          : rests.next(pixels, step, tolerance.distance));
    }
    final natural = super.createBallisticSimulation(position, velocity);
    final stop = natural?.x(double.infinity) ?? pixels;
    if (stop <= position.minScrollExtent || stop >= position.maxScrollExtent) {
      return natural;
    }
    final rest = rests.nearest(stop);
    final direction = velocity.sign.toInt();
    if ((rest - pixels) * direction < tolerance.distance) {
      return settleOn(rests.next(pixels, direction, tolerance.distance));
    }
    return FrictionSimulation.through(
        pixels, rest, velocity, tolerance.velocity * velocity.sign);
  }
}

/// What a [LazyTable] paints over its cells, under its scroll bars, over
/// the rows only: while columns lie beyond the far edge ([beyondEnd]), the
/// edge (the left in Arabic, the right in English) fading into the
/// [surface] the table is on, whole [LazyTable.fadeExtent] in from it;
/// while columns lie before the start edge ([beyondStart]), the pinned
/// columns' [shadow] over the columns beside them, [shadowExtent] wide,
/// and a line in [edge] along them, 1 dp wide; with none pinned, the same
/// shadow from the start edge, without the line. It paints again only
/// when one of them changes, or where the rows end ([rowsEnd]).
class _EdgesPainter extends CustomPainter {
  _EdgesPainter({
    required this.beyondEnd,
    required this.beyondStart,
    required this.rowsEnd,
    required this.pinnedEdge,
    required this.surface,
    required this.shadow,
    required this.edge,
    required this.textDirection,
  }) : super(repaint: Listenable.merge([beyondEnd, beyondStart, rowsEnd]));

  final ValueListenable<bool> beyondEnd;
  final ValueListenable<bool> beyondStart;

  /// Where the rows end, from the table's top; null while nothing is
  /// painted.
  final ValueListenable<double?> rowsEnd;

  /// Where the pinned columns end, from the start edge; 0 for none.
  final double pinnedEdge;
  final Color surface;
  final Color shadow;
  final Color edge;
  final TextDirection textDirection;

  /// The pinned columns' shadow: its width, and its opacity at their edge.
  static const shadowExtent = 6.0;
  static const shadowOpacity = 0.25;

  @override
  void paint(Canvas canvas, Size size) {
    final fade = beyondEnd.value;
    final shade = beyondStart.value;
    final rowsEnd = this.rowsEnd.value;
    if ((!fade && !shade) || rowsEnd == null) return;
    final bottom = math.min(size.height, rowsEnd);
    if (bottom <= 0) return;
    final ltr = textDirection == TextDirection.ltr;
    // [extent] wide from [start] dp in from the start edge, toward the end.
    Rect band(double start, double extent) => ltr
        ? Rect.fromLTRB(start, 0, start + extent, bottom)
        : Rect.fromLTRB(
            size.width - start - extent, 0, size.width - start, bottom);
    // [from] at the band's start, [to] at its end.
    void paintBand(Rect rect, Color from, Color to) => canvas.drawRect(
          rect,
          Paint()
            ..shader = LinearGradient(
              begin: AlignmentDirectional.centerStart,
              end: AlignmentDirectional.centerEnd,
              colors: [from, to],
            ).createShader(rect, textDirection: textDirection),
        );
    if (shade) {
      paintBand(
          band(pinnedEdge, shadowExtent), shadow, shadow.withValues(alpha: 0));
      if (pinnedEdge > 0) {
        canvas.drawRect(band(pinnedEdge, 1), Paint()..color = edge);
      }
    }
    if (fade) {
      final extent = math.min(LazyTable.fadeExtent, size.width);
      paintBand(band(size.width - extent, extent), surface.withValues(alpha: 0),
          surface);
    }
  }

  @override
  bool shouldRepaint(_EdgesPainter oldDelegate) =>
      oldDelegate.beyondEnd != beyondEnd ||
      oldDelegate.beyondStart != beyondStart ||
      oldDelegate.rowsEnd != rowsEnd ||
      oldDelegate.pinnedEdge != pinnedEdge ||
      oldDelegate.surface != surface ||
      oldDelegate.shadow != shadow ||
      oldDelegate.edge != edge ||
      oldDelegate.textDirection != textDirection;
}

/// The header's arrow beside the column the rows are sorted by: up for
/// ascending, turned over for descending; hidden, its room kept, on the
/// other columns.
class _SortArrow extends StatelessWidget {
  const _SortArrow({required this.visible, required this.up});

  final bool visible;
  final bool up;

  static const size = 16.0;

  /// The room after the arrow.
  static const padding = 2.0;

  static const _duration = Duration(milliseconds: 150);

  @override
  Widget build(BuildContext context) => AnimatedOpacity(
        opacity: visible ? 1 : 0,
        duration: _duration,
        curve: Curves.fastOutSlowIn,
        // Raised a little to sit on the header text's baseline.
        child: Transform.translate(
          offset: const Offset(0, -1.5),
          child: AnimatedRotation(
            turns: up ? 0 : 0.5,
            duration: _duration,
            curve: Curves.easeIn,
            child: const Icon(Icons.arrow_upward, size: size),
          ),
        ),
      );
}

/// A row's cell's tap ([LazyTable.onRowTap], a tick), with the ink an
/// InkWell draws: the pressed shade and the splash, on the table's one
/// surface, in [overlayColor] when given. An InkWell a cell would also take
/// focus, hover and keys, which a row's cell does not, and cost a frame
/// its time each time a row scrolls into view.
///
/// The ink starts when the tap is the cell's, as an InkWell's does for a
/// quick tap: a button in the cell (an edit, a checkbox) keeps its tap and
/// its own ink, and the cell draws none under it.
class _CellTap extends StatefulWidget {
  const _CellTap({
    required this.onTap,
    required this.child,
    this.overlayColor,
  });

  final VoidCallback onTap;
  final WidgetStateProperty<Color?>? overlayColor;
  final Widget child;

  @override
  State<_CellTap> createState() => _CellTapState();
}

class _CellTapState extends State<_CellTap> {
  /// Where the tap went down, in the cell.
  Offset? _down;

  /// The ink still drawn, removed with the cell.
  final _ink = <InkFeature>{};

  void _tap() {
    final box = context.findRenderObject()! as RenderBox;
    final material = Material.of(context);
    final theme = Theme.of(context);
    final direction = Directionality.of(context);
    final pressed = widget.overlayColor?.resolve(const {WidgetState.pressed});
    late final InteractiveInkFeature splash;
    splash = theme.splashFactory.create(
      controller: material,
      referenceBox: box,
      position: _down ?? box.paintBounds.center,
      color: pressed ?? theme.splashColor,
      containedInkWell: true,
      textDirection: direction,
      onRemoved: () => _ink.remove(splash),
    );
    late final InkHighlight highlight;
    highlight = InkHighlight(
      controller: material,
      referenceBox: box,
      color: pressed ?? theme.highlightColor,
      textDirection: direction,
      fadeDuration: const Duration(milliseconds: 200),
      onRemoved: () => _ink.remove(highlight),
    );
    _ink
      ..add(splash)
      ..add(highlight);
    // Pressed, then let go: the shade fades as the splash spreads.
    splash.confirm();
    highlight.deactivate();
    _down = null;
    Feedback.forTap(context);
    widget.onTap();
  }

  // Out of the tree (scrolled away, or built anew), the cell's ink goes
  // with it, before the table paints again.
  @override
  void deactivate() {
    for (final ink in [..._ink]) {
      ink.dispose();
    }
    _ink.clear();
    super.deactivate();
  }

  @override
  Widget build(BuildContext context) => GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTapDown: (details) => _down =
            (context.findRenderObject()! as RenderBox)
                .globalToLocal(details.globalPosition),
        onTapCancel: () => _down = null,
        onTap: _tap,
        child: widget.child,
      );
}
