import 'package:flutter/material.dart';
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
  });

  /// The column's whole width on the screen, its padding included.
  final double width;

  /// The header's content, in the table's heading style.
  final Widget label;

  /// The header's text on a long-press, when it has one.
  final String? tooltip;

  /// A tap on the header, given the order the rows are then sorted in: a
  /// tap on the column the rows are sorted by turns its order over, a tap
  /// on another sorts by it, ascending, as Material's data table does.
  /// Null: the header takes no tap and keeps no room for the sort arrow.
  final ValueChanged<bool>? onSort;
}

/// A table that builds only the cells in view ([TableView]): a page of
/// many rows and columns holds, in its widgets and in the tree read by a
/// screen reader, what the screen shows, and a scroll changes only those
/// cells.
///
/// The header row and the first [pinnedRowCount] rows under it stay at the
/// top; the first [pinnedColumnCount] columns stay at the start edge, the
/// right in Arabic and the left in English, where the table starts and
/// from where it scrolls sideways.
///
/// It is drawn as the app's data tables are ([DataTableTheme]): the
/// header in the heading colour and style, a divider over each row under
/// it, the pinned columns in [pinnedColumnsColor], the header over them in
/// [cornerColor]; each column padded by [horizontalMargin] at the table's
/// two outer edges and by half the [columnSpacing] between columns.
class LazyTable extends StatefulWidget {
  const LazyTable({
    super.key,
    required this.columns,
    required this.rowCount,
    required this.cellBuilder,
    required this.headingRowHeight,
    required this.rowHeight,
    this.onRowTap,
    this.rowDecoration,
    this.rowSemanticsLabel,
    this.pinnedRowCount = 0,
    this.pinnedColumnCount = 0,
    this.sortColumnIndex,
    this.sortAscending = true,
    this.horizontalMargin = 24,
    this.columnSpacing = 56,
    this.pinnedColumnsColor,
    this.cornerColor,
    this.dataTextStyle,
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

  /// What a tap anywhere on [row] does; null where it takes none.
  final VoidCallback? Function(int row)? onRowTap;

  /// [row]'s own decoration, in place of its divider and its colour; null
  /// keeps those.
  final Decoration? Function(int row)? rowDecoration;

  /// What a screen reader says for [row], when given: the row is then one
  /// node, on its first cell, which also takes the row's tap, and its other
  /// cells add none. Null: each cell is a node of its own.
  ///
  /// With an accessibility service on, a scroll updates every node in view
  /// in each frame, and Android's bridge does it on the UI thread: one node
  /// a row, not one a cell, keeps that within a frame on a slow phone. The
  /// first column should be pinned, so that the row's node stays in view
  /// while the table scrolls sideways.
  final String Function(int row)? rowSemanticsLabel;

  /// The rows under the header that stay at the top with it.
  final int pinnedRowCount;

  /// The columns that stay at the start edge.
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

  /// Room after the last row, so that it can scroll clear of what floats
  /// over the table's end.
  final double bottomPadding;

  final ScrollController? verticalController;
  final ScrollController? horizontalController;

  @override
  State<LazyTable> createState() => _LazyTableState();
}

class _LazyTableState extends State<LazyTable> {
  // The scroll bars follow the table's scrolling through these.
  ScrollController? _ownVertical;
  ScrollController? _ownHorizontal;

  ScrollController get _vertical =>
      widget.verticalController ?? (_ownVertical ??= ScrollController());
  ScrollController get _horizontal =>
      widget.horizontalController ?? (_ownHorizontal ??= ScrollController());

  @override
  void dispose() {
    _ownVertical?.dispose();
    _ownHorizontal?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final tableTheme = DataTableTheme.of(context);
    final columns = widget.columns;
    final last = columns.length - 1;
    final divider = Divider.createBorderSide(context,
        width: tableTheme.dividerThickness ?? 1.0);
    final headingColor = tableTheme.headingRowColor?.resolve(const {});
    final headingStyle =
        tableTheme.headingTextStyle ?? theme.textTheme.titleSmall!;
    final dataStyle = widget.dataTextStyle ??
        tableTheme.dataTextStyle ??
        theme.textTheme.bodyMedium!;
    // The header is the table's row 0; the given rows follow it.
    final pinnedRows = 1 + widget.pinnedRowCount;
    final lastRow = widget.rowCount;

    EdgeInsetsDirectional paddingOf(int column) => EdgeInsetsDirectional.only(
          start:
              column == 0 ? widget.horizontalMargin : widget.columnSpacing / 2,
          end: column == last
              ? widget.horizontalMargin
              : widget.columnSpacing / 2,
        );

    // A tap's ink on the table's one surface, under the cells' colours, as
    // on a DataTable2.
    Widget tappable(Widget child, VoidCallback onTap,
            {WidgetStateProperty<Color?>? overlayColor}) =>
        InkWell(onTap: onTap, overlayColor: overlayColor, child: child);

    Widget header(int column) {
      final spec = columns[column];
      final onSort = spec.onSort;
      final sorted = widget.sortColumnIndex == column;
      Widget label = Container(
        padding: paddingOf(column),
        alignment: AlignmentDirectional.centerStart,
        child: DefaultTextStyle(
          style: headingStyle,
          softWrap: false,
          child: Row(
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
      if (spec.tooltip case final tooltip?) {
        label = Tooltip(message: tooltip, child: label);
      }
      if (onSort != null) {
        label = tappable(
          label,
          () => onSort(!sorted || !widget.sortAscending),
          overlayColor: tableTheme.headingRowColor,
        );
      }
      return DecoratedBox(
        decoration: BoxDecoration(
          color: column < widget.pinnedColumnCount
              ? widget.cornerColor ?? headingColor
              : headingColor,
        ),
        child: label,
      );
    }

    Widget cell(BuildContext context, int row, int column) {
      final pinnedColumn = column < widget.pinnedColumnCount;
      final decoration = widget.rowDecoration?.call(row) ??
          BoxDecoration(
            color: pinnedColumn
                ? row < widget.pinnedRowCount
                    ? widget.cornerColor
                    : widget.pinnedColumnsColor
                : null,
            border: Border(top: divider),
          );
      Widget content = Container(
        padding: paddingOf(column),
        alignment: AlignmentDirectional.centerStart,
        child: DefaultTextStyle(
          style: dataStyle,
          child: widget.cellBuilder(context, row, column),
        ),
      );
      final rowLabel = widget.rowSemanticsLabel;
      if (rowLabel != null) content = ExcludeSemantics(child: content);
      if (widget.onRowTap?.call(row) case final onTap?) {
        content = tappable(content, onTap);
      }
      if (rowLabel != null) {
        // The row's one node, on its first cell, with the row's tap.
        content = column == 0
            ? Semantics(container: true, label: rowLabel(row), child: content)
            : ExcludeSemantics(child: content);
      }
      return DecoratedBox(decoration: decoration, child: content);
    }

    // Every column's edges on a grid of 1/64 dp, which the table's sums of
    // widths keep exact: a table as wide as its room does not scroll by a
    // rounding error.
    double onGrid(double extent) => (extent * 64).roundToDouble() / 64;
    final widths = <double>[];
    var start = 0.0;
    var end = 0.0;
    for (final column in columns) {
      end += column.width;
      widths.add(onGrid(end) - onGrid(start));
      start = end;
    }
    final rtl = Directionality.of(context) == TextDirection.rtl;
    final table = TableView.builder(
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
      ),
      pinnedRowCount: pinnedRows,
      pinnedColumnCount: widget.pinnedColumnCount,
      rowCount: 1 + widget.rowCount,
      columnCount: columns.length,
      columnBuilder: (column) =>
          TableSpan(extent: FixedTableSpanExtent(widths[column])),
      rowBuilder: (row) => TableSpan(
        extent: FixedTableSpanExtent(
            onGrid(row == 0 ? widget.headingRowHeight : widget.rowHeight)),
        // The room after the last row scrolls with the rows; a pinned last
        // row has nothing to scroll clear.
        padding: row == lastRow && row >= pinnedRows && widget.bottomPadding > 0
            ? TableSpanPadding(trailing: widget.bottomPadding)
            : null,
      ),
      cellBuilder: (context, vicinity) => TableViewCell(
        child: vicinity.row == 0
            ? header(vicinity.column)
            : cell(context, vicinity.row - 1, vicinity.column),
      ),
    );
    // No wider than its columns, from the start edge: any room they do not
    // take stays after the last. The bars show while the table scrolls,
    // each for its own axis: both axes report from the one viewport.
    return Align(
      alignment: AlignmentDirectional.topStart,
      child: ConstrainedBox(
        constraints: BoxConstraints(
            maxWidth: widths.fold(0.0, (sum, width) => sum + width)),
        child: Container(
          decoration: tableTheme.decoration,
          child: Scrollbar(
            controller: _vertical,
            notificationPredicate: (notification) =>
                notification.depth == 0 &&
                notification.metrics.axis == Axis.vertical,
            child: Scrollbar(
              controller: _horizontal,
              notificationPredicate: (notification) =>
                  notification.depth == 0 &&
                  notification.metrics.axis == Axis.horizontal,
              child: Material(type: MaterialType.transparency, child: table),
            ),
          ),
        ),
      ),
    );
  }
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
