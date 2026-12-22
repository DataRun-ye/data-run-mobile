import 'package:datarunmobile/commons/custom_widgets/lazy_table.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

/// [LazyTable]: the cells it builds, what stays pinned, where it starts in
/// each direction, and its taps.
void main() {
  const rows = 40;
  const columns = 12;
  const width = 100.0;
  const rowHeight = 50.0;
  const headingHeight = 60.0;

  Finder cell(int row, int column) => find.byKey(ValueKey('cell-$row-$column'));
  Finder header(int column) => find.byKey(ValueKey('head-$column'));

  Future<void> pumpTable(
    WidgetTester tester, {
    TextDirection direction = TextDirection.ltr,
    void Function(int row)? onTap,
    void Function(int column, bool ascending)? onSort,
    int? sortColumnIndex,
    bool sortAscending = true,
    String Function(int row)? rowLabel,
  }) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(400, 600);
    addTearDown(tester.view.reset);
    await tester.pumpWidget(MaterialApp(
      home: Directionality(
        textDirection: direction,
        child: Scaffold(
          body: LazyTable(
            columns: [
              for (var column = 0; column < columns; column++)
                LazyTableColumn(
                  width: width,
                  label: _Box(ValueKey('head-$column')),
                  onSort: onSort == null
                      ? null
                      : (ascending) => onSort(column, ascending),
                ),
            ],
            rowCount: rows,
            headingRowHeight: headingHeight,
            rowHeight: rowHeight,
            pinnedRowCount: 1,
            pinnedColumnCount: 1,
            horizontalMargin: 0,
            columnSpacing: 0,
            sortColumnIndex: sortColumnIndex,
            sortAscending: sortAscending,
            cellBuilder: (_, row, column) =>
                _Box(ValueKey('cell-$row-$column'), text: 'cell $row $column'),
            onRowTap: onTap == null ? null : (row) => () => onTap(row),
            rowSemanticsLabel: rowLabel,
          ),
        ),
      ),
    ));
  }

  testWidgets(
      'builds the cells in view and none beyond them, not the whole table',
      (tester) async {
    await pumpTable(tester);
    // 600 high: the header, the pinned row and rows 1 to 10 in view.
    expect(cell(0, 0), findsOneWidget);
    expect(cell(10, 3), findsOneWidget);
    expect(cell(11, 0), findsNothing);
    expect(cell(rows - 1, 0), findsNothing);
    // 400 wide: columns 0 to 3.
    expect(cell(5, 3), findsOneWidget);
    expect(cell(5, 4), findsNothing);
    expect(header(4), findsNothing);
    final built = find.byWidgetPredicate((widget) =>
        widget.key is ValueKey<String> &&
        (widget.key! as ValueKey<String>).value.startsWith('cell-'));
    expect(built.evaluate().length, 11 * 4);
  });

  /// The table's scroll along [axis].
  ScrollPosition scroll(WidgetTester tester, Axis axis) => tester
      .stateList<ScrollableState>(find.byWidgetPredicate((widget) =>
          widget is Scrollable &&
          axisDirectionToAxis(widget.axisDirection) == axis))
      .single
      .position;

  testWidgets(
      'the header and the pinned row stay at the top, the pinned column at '
      'the start, while the rest scrolls under them', (tester) async {
    await pumpTable(tester);
    expect(tester.getRect(header(3)).top, 0);
    expect(tester.getRect(cell(0, 3)).top, headingHeight);
    expect(tester.getRect(cell(1, 0)).top, headingHeight + rowHeight);
    expect(tester.getRect(cell(4, 0)).left, 0);

    // Sideways: the pinned column stays; the others move under it.
    final rowAt = tester.getRect(cell(4, 0));
    final cornerAt = tester.getRect(header(0));
    final otherAt = tester.getRect(cell(4, 3));
    scroll(tester, Axis.horizontal).jumpTo(150);
    await tester.pump();
    expect(tester.getRect(cell(4, 0)), rowAt);
    expect(tester.getRect(header(0)), cornerAt);
    expect(tester.getRect(cell(4, 3)).left, otherAt.left - 150);

    // Down: the header and the pinned row stay; the rows move under them.
    final headerAt = tester.getRect(header(3));
    final pinnedRowAt = tester.getRect(cell(0, 3));
    final pinnedCellAt = tester.getRect(cell(0, 0));
    final laterAt = tester.getRect(cell(8, 0));
    scroll(tester, Axis.vertical).jumpTo(200);
    await tester.pump();
    expect(tester.getRect(header(3)), headerAt);
    expect(tester.getRect(cell(0, 3)), pinnedRowAt);
    expect(tester.getRect(cell(0, 0)), pinnedCellAt);
    expect(tester.getRect(header(0)), cornerAt);
    expect(tester.getRect(cell(8, 0)).top, laterAt.top - 200);

    // Far down: the first rows are no longer built, the last ones are.
    scroll(tester, Axis.vertical).jumpTo(1500);
    await tester.pump();
    expect(cell(1, 0), findsNothing);
    expect(cell(rows - 1, 0), findsOneWidget);
    expect(tester.getRect(header(3)), headerAt);
  });

  testWidgets(
      'right to left, the table starts at the right edge and scrolls toward '
      'the left', (tester) async {
    await pumpTable(tester, direction: TextDirection.rtl);
    expect(tester.getRect(header(0)).right, 400);
    expect(tester.getRect(header(1)).right, 400 - width);
    expect(tester.getRect(cell(4, 0)).right, 400);

    // Scrolled toward its end, the left: the pinned column stays.
    final otherAt = tester.getRect(cell(4, 2));
    scroll(tester, Axis.horizontal).jumpTo(150);
    await tester.pump();
    expect(tester.getRect(cell(4, 0)).right, 400, reason: 'pinned');
    expect(tester.getRect(cell(4, 2)).left, otherAt.left + 150);
  });

  testWidgets('left to right, it starts at the left edge', (tester) async {
    await pumpTable(tester);
    expect(tester.getRect(header(0)).left, 0);
    expect(tester.getRect(header(1)).left, width);
  });

  testWidgets(
      'a tap on any cell of a row is the row\'s tap, the pinned ones '
      'included', (tester) async {
    final taps = <int>[];
    await pumpTable(tester, onTap: taps.add);
    await tester.tap(cell(3, 2));
    await tester.tap(cell(5, 0));
    await tester.tap(cell(0, 2));
    expect(taps, [3, 5, 0]);
  });

  testWidgets(
      'as DataTable2 draws its rows: a divider over each row under the '
      'header, none under the header itself', (tester) async {
    await pumpTable(tester);
    BoxDecoration decorationOf(Finder finder) => tester
        .widget<DecoratedBox>(find
            .ancestor(of: finder, matching: find.byType(DecoratedBox))
            .first)
        .decoration as BoxDecoration;
    final heading = decorationOf(header(2)).border as Border?;
    expect(heading?.bottom ?? BorderSide.none, BorderSide.none);
    for (final at in [cell(0, 2), cell(3, 0), cell(3, 2)]) {
      final border = decorationOf(at).border! as Border;
      expect(border.top.width, greaterThan(0), reason: '$at');
      expect(border.bottom, BorderSide.none, reason: '$at');
    }
  });

  testWidgets(
      'each cell is its own node for a screen reader; given a row label, a '
      'row is one node, on its first cell, with the row\'s tap, and its '
      'other cells add none', (tester) async {
    final semantics = tester.ensureSemantics();
    final taps = <int>[];
    await pumpTable(tester, onTap: taps.add);
    expect(find.bySemanticsLabel('cell 3 2'), findsOneWidget);
    expect(find.bySemanticsLabel('cell 3 0'), findsOneWidget);

    await pumpTable(tester, onTap: taps.add, rowLabel: (row) => 'row $row');
    await tester.pump();
    expect(find.bySemanticsLabel('cell 3 2'), findsNothing);
    expect(find.bySemanticsLabel('cell 3 0'), findsNothing);
    final row = find.bySemanticsLabel('row 3');
    expect(row, findsOneWidget);
    expect(tester.getSemantics(row),
        isSemantics(label: 'row 3', hasTapAction: true));
    expect(tester.getRect(row), tester.getRect(cell(3, 0)));
    tester.semantics.tap(find.semantics.byLabel('row 3'));
    await tester.pump();
    expect(taps, [3]);
    semantics.dispose();
  });

  testWidgets(
      'a header tap sorts by its column: ascending first, then the other '
      'way on the column already sorted by', (tester) async {
    final sorts = <(int, bool)>[];
    await pumpTable(tester,
        onSort: (column, ascending) => sorts.add((column, ascending)),
        sortColumnIndex: 2);
    await tester.tap(header(1));
    await tester.tap(header(2));
    expect(sorts, [(1, true), (2, false)]);
  });
}

/// A cell's content: all of its room, a target for taps, and [text] for a
/// screen reader.
class _Box extends StatelessWidget {
  const _Box(Key key, {this.text}) : super(key: key);

  final String? text;

  @override
  Widget build(BuildContext context) => ColoredBox(
        color: const Color(0x00000000),
        child: SizedBox.expand(
          child: text == null
              ? null
              : Semantics(label: text, child: const SizedBox.shrink()),
        ),
      );
}
