import 'dart:math' as math;

import 'package:datarunmobile/commons/custom_widgets/lazy_table.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:two_dimensional_scrollables/two_dimensional_scrollables.dart';

import '../support/app_theme.dart';

/// [LazyTable]: the cells it builds, what stays pinned, where it starts in
/// each direction, its taps, its rows' checkboxes and what a screen reader
/// reads of it; and the widths of a table that fills its room.
void main() {
  const rows = 40;
  const columns = 12;
  const width = 100.0;
  const rowHeight = 50.0;
  const headingHeight = 60.0;

  Finder cell(int row, int column) => find.byKey(ValueKey('cell-$row-$column'));
  Finder header(int column) => find.byKey(ValueKey('head-$column'));

  /// The screen as drawn, one pixel a dp.
  final screenKey = GlobalKey();

  Future<void> pumpTable(
    WidgetTester tester, {
    TextDirection direction = TextDirection.ltr,
    void Function(int row)? onTap,
    VoidCallback? Function(int row, int column)? onCellTap,
    void Function(int column, bool ascending)? onSort,
    int? sortColumnIndex,
    bool sortAscending = true,
    String Function(int row)? rowLabel,
    Map<CustomSemanticsAction, VoidCallback> Function(int row)? rowActions,
    LazyTableSelection? selection,
    WidgetStateProperty<Color?>? Function(int row)? rowColor,
    int pinnedColumnCount = 1,
    int rowCount = rows,
    int columnCount = columns,
    List<double>? widths,
    double margin = 0,
    double spacing = 0,
    bool numeric = false,
    String? text,
    bool showBottomBorder = false,
    double bottomPadding = 0,
    Decoration? decoration,
    ThemeData? theme,
    double devicePixelRatio = 1,
    Widget Function(Widget table) around = _itself,
  }) async {
    tester.view.devicePixelRatio = devicePixelRatio;
    tester.view.physicalSize = const Size(400, 600) * devicePixelRatio;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(MaterialApp(
      theme: theme,
      builder: (context, child) =>
          RepaintBoundary(key: screenKey, child: child),
      home: Directionality(
        textDirection: direction,
        child: Scaffold(
          body: around(LazyTable(
            columns: [
              for (var column = 0;
                  column < (widths?.length ?? columnCount);
                  column++)
                LazyTableColumn(
                  width: widths?[column] ?? width,
                  numeric: numeric,
                  label: numeric
                      ? SizedBox(
                          key: ValueKey('head-$column'), width: 20, height: 20)
                      : _Box(ValueKey('head-$column')),
                  onSort: onSort == null
                      ? null
                      : (ascending) => onSort(column, ascending),
                ),
            ],
            rowCount: rowCount,
            headingRowHeight: headingHeight,
            rowHeight: rowHeight,
            pinnedRowCount: rowCount == 0 ? 0 : 1,
            pinnedColumnCount: pinnedColumnCount,
            horizontalMargin: margin,
            columnSpacing: spacing,
            sortColumnIndex: sortColumnIndex,
            sortAscending: sortAscending,
            cellBuilder: (_, row, column) => text != null
                ? Text(text, key: ValueKey('cell-$row-$column'))
                : numeric
                    ? SizedBox(
                        key: ValueKey('cell-$row-$column'),
                        width: 20,
                        height: 20)
                    : _Box(ValueKey('cell-$row-$column'),
                        text: 'cell $row $column'),
            onRowTap: onTap == null ? null : (row) => () => onTap(row),
            onCellTap: onCellTap,
            rowSemanticsLabel: rowLabel,
            rowSemanticsActions: rowActions,
            selection: selection,
            rowColor: rowColor,
            showBottomBorder: showBottomBorder,
            bottomPadding: bottomPadding,
            decoration: decoration,
          )),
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
      'a row\'s tap gives the tap\'s feedback and draws ink on the table\'s '
      'surface, as an InkWell does; a button in a cell keeps its own tap',
      (tester) async {
    final calls = <String>[];
    tester.binding.defaultBinaryMessenger
        .setMockMethodCallHandler(SystemChannels.platform, (call) async {
      calls.add(call.method);
      return null;
    });
    addTearDown(() => tester.binding.defaultBinaryMessenger
        .setMockMethodCallHandler(SystemChannels.platform, null));
    final taps = <int>[];
    final pressed = <int>[];
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(400, 600);
    addTearDown(tester.view.reset);
    await tester.pumpWidget(MaterialApp(
      // A splash that paints circles: a cell paints none.
      theme: ThemeData(splashFactory: InkRipple.splashFactory),
      home: Scaffold(
        body: LazyTable(
          columns: [
            for (var column = 0; column < 3; column++)
              LazyTableColumn(
                  width: width, label: _Box(ValueKey('head-$column'))),
          ],
          rowCount: 5,
          headingRowHeight: headingHeight,
          rowHeight: rowHeight,
          horizontalMargin: 0,
          columnSpacing: 0,
          cellBuilder: (_, row, column) => column == 1
              ? IconButton(
                  key: ValueKey('button-$row'),
                  icon: const Icon(Icons.edit),
                  onPressed: () => pressed.add(row))
              : _Box(ValueKey('cell-$row-$column')),
          onRowTap: (row) => () => taps.add(row),
        ),
      ),
    ));
    final ink = tester.renderObject(find
        .descendant(of: find.byType(LazyTable), matching: find.byType(Material))
        .first);
    expect(ink, isNot(paints..circle()));
    await tester.tap(cell(2, 0));
    await tester.pump(const Duration(milliseconds: 50));
    expect(taps, [2]);
    expect(calls, contains('SystemSound.play'));
    // The splash, spreading on the table's surface.
    expect(ink, paints..circle());
    await tester.pumpAndSettle();
    expect(ink, isNot(paints..circle()));

    await tester.tap(find.byKey(const ValueKey('button-3')));
    await tester.pumpAndSettle();
    expect(pressed, [3]);
    expect(taps, [2], reason: 'the button\'s tap, not the row\'s');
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
      'a cell\'s own tap: each cell takes the one given for it, a null none, '
      'in place of the row\'s; the row\'s one node takes its first cell\'s',
      (tester) async {
    final semantics = tester.ensureSemantics();
    final rowTaps = <int>[];
    final cellTaps = <(int, int)>[];
    await pumpTable(tester,
        onTap: rowTaps.add,
        rowLabel: (row) => 'row $row',
        onCellTap: (row, column) =>
            column == 2 ? null : () => cellTaps.add((row, column)));
    await tester.tap(cell(3, 1));
    await tester.tap(cell(3, 0));
    await tester.tap(cell(3, 2));
    await tester.pumpAndSettle();
    expect(cellTaps, [(3, 1), (3, 0)]);
    expect(rowTaps, isEmpty, reason: 'every cell has its own');

    tester.semantics.tap(find.semantics.byLabel('row 4'));
    await tester.pump();
    expect(cellTaps.last, (4, 0));
    semantics.dispose();
  });

  testWidgets(
      'the sideways thumb shows at rest whenever the columns are wider than '
      'the table\'s room, in the scheme\'s outline; none when they fit',
      (tester) async {
    await pumpTable(tester);
    final outline =
        Theme.of(tester.element(find.byType(LazyTable))).colorScheme.outline;
    // The thumb: a rectangle, rounded or not, in the outline (to the 8
    // bits a screen shows: the bar draws it at its fade's opacity).
    bool thumb(Symbol method, List<dynamic> arguments) =>
        (method == #drawRect || method == #drawRRect) &&
        arguments
            .whereType<Paint>()
            .any((paint) => paint.color.toARGB32() == outline.toARGB32());
    final bar = find.byWidgetPredicate(
        (widget) => widget is Scrollbar && widget.controller != null);
    final sideways = tester
        .widgetList<Scrollbar>(bar)
        .singleWhere((scrollbar) => scrollbar.thumbVisibility ?? false);
    expect(sideways.thumbVisibility, isTrue);
    // It fades in once the table reports its extent.
    await tester.pumpAndSettle();
    expect(find.byType(LazyTable), paints..something(thumb),
        reason: '12 columns of 100 in 400: it overflows, at rest');

    await pumpTable(tester, columnCount: 3);
    await tester.pumpAndSettle();
    expect(find.byType(LazyTable), isNot(paints..something(thumb)),
        reason: '3 columns of 100 fit in 400');
  });

  /// The screen as drawn: the colour at a point of it.
  Future<Color Function(double x, double y)> drawn(WidgetTester tester) async {
    final boundary =
        tester.renderObject<RenderRepaintBoundary>(find.byKey(screenKey));
    final width = boundary.size.width.round();
    final bytes = (await tester.runAsync(() async {
      final image = await boundary.toImage();
      final data = await image.toByteData();
      image.dispose();
      return data!;
    }))!;
    return (x, y) {
      final at = (y.floor() * width + x.floor()) * 4;
      return Color.fromARGB(bytes.getUint8(at + 3), bytes.getUint8(at),
          bytes.getUint8(at + 1), bytes.getUint8(at + 2));
    };
  }

  // The cells drawn in one colour, on the screen's background.
  const red = Color(0xFFFF0000);
  WidgetStateProperty<Color?> redRow(int row) =>
      const WidgetStatePropertyAll(red);
  // Row 3's band, clear of the dividers and of the thumb.
  const band = headingHeight + 3 * rowHeight + rowHeight / 2;
  Matcher drawnAs(Color color, {int tolerance = 6}) => predicate<Color>(
      (drawn) => [
            (drawn.r, color.r),
            (drawn.g, color.g),
            (drawn.b, color.b),
          ].every((pair) => ((pair.$1 - pair.$2) * 255).abs() <= tolerance),
      'drawn as $color');

  for (final direction in TextDirection.values) {
    final ltr = direction == TextDirection.ltr;
    testWidgets(
        '${direction.name}: the far edge, the ${ltr ? 'right' : 'left'}, '
        'fades out over 32 dp while columns lie beyond it; none once '
        'scrolled to the end, none on a table that fits', (tester) async {
      await pumpTable(tester, direction: direction, rowColor: redRow);
      await tester.pumpAndSettle();
      final background = Theme.of(tester.element(find.byType(LazyTable)))
          .scaffoldBackgroundColor;
      // [inward] dp from the far edge of a table of [width].
      double far(double inward, {double width = 400}) =>
          ltr ? width - 1 - inward : 400 - width + inward;

      var at = await drawn(tester);
      expect(at(far(0), band), drawnAs(background, tolerance: 12),
          reason: 'at rest, 8 columns lie beyond the edge');
      expect(at(far(16), band), isNot(drawnAs(red)), reason: 'half faded');
      expect(at(far(33), band), drawnAs(red), reason: 'past the fade');

      scroll(tester, Axis.horizontal).jumpTo(150);
      await tester.pump();
      at = await drawn(tester);
      expect(at(far(0), band), drawnAs(background, tolerance: 12),
          reason: 'columns still lie beyond');

      final end = scroll(tester, Axis.horizontal);
      end.jumpTo(end.maxScrollExtent);
      await tester.pump();
      at = await drawn(tester);
      expect(at(far(0), band), drawnAs(red), reason: 'scrolled to the end');

      await pumpTable(tester,
          direction: direction, rowColor: redRow, columnCount: 3);
      await tester.pumpAndSettle();
      at = await drawn(tester);
      expect(at(far(0, width: 300), band), drawnAs(red),
          reason: '3 columns of 100 fit in 400');
    });
  }

  for (final direction in TextDirection.values) {
    final ltr = direction == TextDirection.ltr;
    testWidgets(
        '${direction.name}: once scrolled from its start, the pinned column '
        'casts a shadow over the columns under it, at its '
        '${ltr ? 'right' : 'left'} edge; none at rest', (tester) async {
      await pumpTable(tester, direction: direction, rowColor: redRow);
      await tester.pumpAndSettle();
      // [outward] dp from the pinned column's edge, over the scrolled ones.
      double past(double outward) => ltr ? 100 + outward : 299 - outward;
      bool shaded(Color color) =>
          color.r < 0.95 && color.g < 0.02 && color.b < 0.02;

      var at = await drawn(tester);
      expect(at(past(0), band), drawnAs(red), reason: 'at rest');

      scroll(tester, Axis.horizontal).jumpTo(150);
      await tester.pump();
      at = await drawn(tester);
      expect(at(past(2), band), predicate(shaded, 'shaded'),
          reason: 'columns lie under the pinned one');
      expect(at(past(2), headingHeight + rowHeight / 2),
          predicate(shaded, 'shaded'),
          reason: 'over the pinned row too');
      expect(at(past(8), band), drawnAs(red), reason: 'past the shadow');

      scroll(tester, Axis.horizontal).jumpTo(0);
      await tester.pump();
      at = await drawn(tester);
      expect(at(past(0), band), drawnAs(red), reason: 'back at the start');
    });
  }

  for (final direction in TextDirection.values) {
    final ltr = direction == TextDirection.ltr;
    testWidgets(
        '${direction.name}: with no column pinned, the start edge, the '
        '${ltr ? 'left' : 'right'}, casts the pinned columns\' shadow while '
        'columns lie before it, without their line; none at the scroll\'s '
        'start', (tester) async {
      await pumpTable(tester,
          direction: direction, rowColor: redRow, pinnedColumnCount: 0);
      await tester.pumpAndSettle();
      final scheme =
          Theme.of(tester.element(find.byType(LazyTable))).colorScheme;
      // [inward] dp from the start edge.
      double start(double inward) => ltr ? inward : 399 - inward;
      bool shaded(Color color) =>
          color.r < 0.95 && color.g < 0.02 && color.b < 0.02;

      var at = await drawn(tester);
      expect(at(start(0), band), drawnAs(red), reason: 'at the start');

      scroll(tester, Axis.horizontal).jumpTo(200);
      await tester.pumpAndSettle();
      at = await drawn(tester);
      expect(at(start(0), band), predicate(shaded, 'shaded'),
          reason: '2 columns lie before the edge');
      expect(at(start(0), band), isNot(drawnAs(scheme.outlineVariant)),
          reason: 'no pinned column, no line');
      expect(at(start(2), headingHeight + rowHeight / 2),
          predicate(shaded, 'shaded'),
          reason: 'over the pinned row too');
      expect(at(start(8), band), drawnAs(red), reason: 'past the shadow');

      scroll(tester, Axis.horizontal).jumpTo(0);
      await tester.pumpAndSettle();
      at = await drawn(tester);
      expect(at(start(0), band), drawnAs(red), reason: 'back at the start');
    });
  }

  // At rest, a column's edge is at the start edge, and its text 6 dp in
  // from it, as the records' and the repeats' tables pad it (a spacing of
  // 12): in Arabic a number's as well as a word's.
  for (final (direction, numeric) in [
    (TextDirection.ltr, false),
    (TextDirection.rtl, false),
    (TextDirection.rtl, true),
  ]) {
    testWidgets(
        '${direction.name}: with no column pinned, scrolled to rest, the '
        '${numeric ? 'number' : 'text'} of the column at the start edge is '
        'drawn as dark as a column\'s in the middle', (tester) async {
      await pumpTable(tester,
          direction: direction,
          pinnedColumnCount: 0,
          margin: 16,
          spacing: 12,
          numeric: numeric,
          text: '8888');
      scroll(tester, Axis.horizontal).jumpTo(200);
      await tester.pumpAndSettle();
      expect(scroll(tester, Axis.horizontal).pixels, 200);
      final at = await drawn(tester);
      final ltr = direction == TextDirection.ltr;
      // The darkest of the 10 dp of [column]'s text in row 3 nearest the
      // start edge, in grey levels (0 black).
      int darkest(int column) {
        final text = tester.getRect(cell(3, column));
        final from = ltr ? text.left : text.right - 10;
        var least = 255.0;
        for (var y = text.top; y < text.bottom; y++) {
          for (var x = from; x < from + 10; x++) {
            least = math.min(least, at(x, y).r * 255);
          }
        }
        return least.round();
      }

      final edge = ltr ? 0.0 : 400.0;
      expect(
          ltr
              ? tester.getRect(cell(3, 2)).left
              : tester.getRect(cell(3, 2)).right,
          closeTo(edge + (ltr ? 6 : -6), 0.5),
          reason: 'column 2 at the start edge, its text 6 dp in');
      expect(darkest(2), closeTo(darkest(3), 4),
          reason: 'the start edge\'s column beside the next one');
    });
  }

  for (final direction in TextDirection.values) {
    final ltr = direction == TextDirection.ltr;
    testWidgets(
        '${direction.name}: what the table paints over its rows ends where '
        'its last row ends, as the rows scroll', (tester) async {
      // [outward] dp from the pinned column's edge, over the scrolled ones.
      double past(double outward) => ltr ? 100 + outward : 299 - outward;
      bool shaded(Color color) => color.r < 0.95 && color.b < 0.95;
      // Five rows: the last ends at 310, the table at 600.
      await pumpTable(tester,
          direction: direction, rowColor: redRow, rowCount: 5);
      scroll(tester, Axis.horizontal).jumpTo(200);
      await tester.pumpAndSettle();
      var at = await drawn(tester);
      expect(at(past(2), band), predicate(shaded, 'shaded'), reason: 'row 3');
      expect(at(past(2), 400), isNot(predicate(shaded, 'shaded')),
          reason: 'under the last row');

      // 40 rows and 300 dp after them, scrolled down to the end: the last
      // row ends at 300.
      await pumpTable(tester,
          direction: direction, rowColor: redRow, bottomPadding: 300);
      final rows = scroll(tester, Axis.vertical);
      rows.jumpTo(rows.maxScrollExtent);
      await tester.pumpAndSettle();
      at = await drawn(tester);
      expect(at(past(2), 275), predicate(shaded, 'shaded'),
          reason: 'the last row');
      expect(at(past(2), 400), isNot(predicate(shaded, 'shaded')),
          reason: 'under the last row');
    });
  }

  testWidgets(
      'a scroll down repaints what the table paints over its rows only when '
      'that changes: where the last row ends on it, while it paints anything',
      (tester) async {
    // Whether what the table paints over its rows (its edges' painter) is
    // to paint again.
    bool repainting() => tester
        .renderObject<RenderCustomPaint>(find.byWidgetPredicate((widget) =>
            widget is CustomPaint &&
            widget.foregroundPainter.runtimeType.toString() == '_EdgesPainter'))
        .debugNeedsPaint;

    // The far edge fades; the rows end below the table.
    await pumpTable(tester);
    await tester.pumpAndSettle();
    final rows = scroll(tester, Axis.vertical);
    rows.jumpTo(200);
    expect(repainting(), isFalse, reason: 'the rows still end below it');
    await tester.pumpAndSettle();

    // Nothing painted: three columns fit.
    await pumpTable(tester, columnCount: 3, bottomPadding: 300);
    await tester.pumpAndSettle();
    rows.jumpTo(rows.maxScrollExtent);
    expect(repainting(), isFalse, reason: 'nothing painted');
    await tester.pumpAndSettle();

    // The far edge fades; the last row ends on the table, and moves.
    await pumpTable(tester, bottomPadding: 300);
    await tester.pumpAndSettle();
    rows.jumpTo(rows.maxScrollExtent - 100);
    expect(repainting(), isTrue, reason: 'the last row ends on it');
  });

  /// The contrast of two colours, as WCAG reckons it.
  double contrast(Color a, Color b) {
    final (x, y) = (a.computeLuminance(), b.computeLuminance());
    return (math.max(x, y) + 0.05) / (math.min(x, y) + 0.05);
  }

  for (final brightness in Brightness.values) {
    testWidgets(
        '${brightness.name}: scrolled, the pinned column\'s edge stands out '
        'from the columns under it, 1.5:1 or more, in the dark theme as in '
        'the light: a line in the outline variant, the shadow beside it',
        (tester) async {
      // The app's own theme: its surfaces are not the baseline's.
      final theme = appTheme(brightness: brightness);
      await pumpTable(tester, theme: theme);
      await tester.pumpAndSettle();
      scroll(tester, Axis.horizontal).jumpTo(150);
      await tester.pump();
      final at = await drawn(tester);
      final edge = at(100, band);
      final cell = at(120, band);
      expect(contrast(edge, cell), greaterThanOrEqualTo(1.5),
          reason: '$edge beside $cell');
      expect(edge, drawnAs(theme.colorScheme.outlineVariant));
    });
  }

  // Where the sideways scroll comes to rest: a pinned column of 100, then
  // eleven of 120, in 400: 300 dp of room beside the pinned column, and a
  // column's edge every 120 dp of the scroll.
  final restWidths = [100.0, for (var i = 0; i < 11; i++) 120.0];

  for (final direction in TextDirection.values) {
    final ltr = direction == TextDirection.ltr;
    // A finger's move of [toEnd] dp toward the scroll's end: to the left in
    // English, to the right in Arabic.
    Offset fingerBy(double toEnd) => Offset(ltr ? -toEnd : toEnd, 0);
    // The pinned column's edge, and where column [column] starts and ends.
    final pinnedEdge = ltr ? 100.0 : 300.0;
    double startOf(WidgetTester tester, int column) => ltr
        ? tester.getRect(cell(3, column)).left
        : tester.getRect(cell(3, column)).right;
    double endOf(WidgetTester tester, int column) => ltr
        ? tester.getRect(cell(3, column)).right
        : tester.getRect(cell(3, column)).left;

    /// A drag of [toEnd] dp along the scroll (negative: toward its start),
    /// slowly, held still before it lets go: no fling. [held] is called
    /// before it lets go.
    Future<void> dragSlowly(WidgetTester tester, double toEnd,
        {Future<void> Function()? held}) async {
      final position = scroll(tester, Axis.horizontal);
      final from = position.pixels;
      final gesture = await tester.startGesture(const Offset(200, band));
      // Past the touch slop, where the scroll starts.
      await gesture.moveBy(fingerBy(20 * toEnd.sign));
      await tester.pump(const Duration(milliseconds: 100));
      for (var i = 0; i < 10; i++) {
        await gesture.moveBy(fingerBy(toEnd / 10));
        await tester.pump(const Duration(milliseconds: 100));
      }
      await tester.pump(const Duration(milliseconds: 300));
      expect(position.pixels, closeTo(from + toEnd, 0.5), reason: 'held');
      await held?.call();
      await gesture.up();
    }

    testWidgets(
        '${direction.name}: a drag let go between two columns\' edges comes '
        'to rest on the nearer, that column\'s edge at the pinned column\'s, '
        'either way; so does a jump', (tester) async {
      await pumpTable(tester, direction: direction, widths: restWidths);
      final position = scroll(tester, Axis.horizontal);
      for (final (drag, from, rest) in [
        (50.0, 0.0, 0.0),
        (70.0, 0.0, 120.0),
        (-50.0, 120.0, 120.0),
        (-70.0, 120.0, 0.0),
      ]) {
        expect(position.pixels, from);
        await dragSlowly(tester, drag);
        await tester.pumpAndSettle();
        expect(position.pixels, rest, reason: 'dragged $drag from $from');
      }

      position.jumpTo(170);
      await tester.pumpAndSettle();
      expect(position.pixels, 120, reason: 'jumped to 170');
      expect(startOf(tester, 2), pinnedEdge,
          reason: 'column 2 starts at the pinned column\'s edge');
      position.jumpTo(190);
      await tester.pumpAndSettle();
      expect(position.pixels, 240, reason: 'jumped to 190');
    });

    // A phone's screen draws 3 pixels a dp, or more: the scroll's
    // tolerance shrinks with them.
    for (final ratio in [1.0, 3.0]) {
      testWidgets(
          '${direction.name}, ${ratio.toStringAsFixed(0)} pixels a dp: a '
          'fling comes to rest exactly on a column\'s edge in its direction, '
          'either way; one too weak to pass half a column goes on to the next '
          'edge, not back',
          variant: TargetPlatformVariant.mobile(), (tester) async {
        await pumpTable(tester,
            direction: direction, widths: restWidths, devicePixelRatio: ratio);
        final position = scroll(tester, Axis.horizontal);
        for (final toEnd in [150.0, -150.0]) {
          await tester.flingFrom(
              const Offset(200, band), fingerBy(toEnd), 1500);
          await tester.pump();
          final letGo = position.pixels;
          await tester.pumpAndSettle();
          final rest = position.pixels;
          expect(rest, (rest / 120).roundToDouble() * 120,
              reason: 'flung $toEnd: on an edge');
          expect(toEnd > 0 ? rest > letGo : rest < letGo, isTrue,
              reason: 'flung $toEnd, let go at $letGo: at $rest');
        }

        // Columns of 290: half of one is 145. A fling of 200 dp a second
        // (the least is 50), let go 50 dp on (iOS holds the first 3.5 dp
        // of a drag back).
        await pumpTable(tester,
            direction: direction,
            widths: [100.0, for (var i = 0; i < 8; i++) 290.0],
            devicePixelRatio: ratio);
        position.jumpTo(290);
        await tester.pumpAndSettle();
        await tester.flingFrom(const Offset(200, band), fingerBy(50), 200,
            initialOffset: fingerBy(20));
        await tester.pump();
        expect(position.pixels, closeTo(290 + 50, 4), reason: 'let go');
        await tester.pumpAndSettle();
        expect(position.pixels, 580);
      });
    }

    testWidgets(
        '${direction.name}: the scroll\'s end is a column\'s edge too, with '
        'blank room after the last column; the far edge fades only while '
        'columns lie beyond it', (tester) async {
      await pumpTable(tester,
          direction: direction, widths: restWidths, rowColor: redRow);
      await tester.pumpAndSettle();
      final position = scroll(tester, Axis.horizontal);
      // 1320 of columns in 300: flush at 1020, between two edges; the end
      // is the next edge.
      expect(position.maxScrollExtent, 1080);
      position.jumpTo(1080);
      await tester.pumpAndSettle();
      expect(position.pixels, 1080);
      expect(startOf(tester, 10), pinnedEdge);
      expect(endOf(tester, 11), ltr ? 340 : 60, reason: 'the last, whole');

      // Held where the last column ends 10 dp in from the far edge: no
      // column lies beyond it, only the blank room.
      await dragSlowly(tester, -50, held: () async {
        final at = await drawn(tester);
        expect(at(ltr ? 384 : 15, band), drawnAs(red),
            reason: 'the last column, unfaded');
      });
      await tester.pumpAndSettle();
    });

    testWidgets(
        '${direction.name}: columns that all fit do not scroll and take no '
        'blank room', (tester) async {
      await pumpTable(tester,
          direction: direction, widths: const [100, 90, 90, 90]);
      final position = scroll(tester, Axis.horizontal);
      expect(position.maxScrollExtent, 0);
      expect(tester.getRect(find.byType(TableView)).width, 370);
      await tester.flingFrom(const Offset(200, band), fingerBy(150), 1500);
      await tester.pumpAndSettle();
      expect(position.pixels, 0);
      expect(startOf(tester, 1), pinnedEdge);
    });

    testWidgets(
        '${direction.name}: a mouse wheel\'s sideways step comes to rest on '
        'the next column edge its way, a step shorter than half a column '
        'too', (tester) async {
      await pumpTable(tester, direction: direction, widths: restWidths);
      final position = scroll(tester, Axis.horizontal);
      final mouse = TestPointer(1, PointerDeviceKind.mouse);
      await tester.sendEventToBinding(mouse.hover(const Offset(200, band)));
      // One step of a wheel as Linux sends it, 53 dp; the axis runs to the
      // left in Arabic.
      Future<void> wheel(double toEnd) async {
        await tester
            .sendEventToBinding(mouse.scroll(Offset(ltr ? toEnd : -toEnd, 0)));
        await tester.pumpAndSettle();
      }

      await wheel(53);
      expect(position.pixels, 120);
      await wheel(53);
      expect(position.pixels, 240);
      await wheel(-53);
      expect(position.pixels, 120);
      // A finger after it: the nearer edge again.
      await dragSlowly(tester, 50);
      await tester.pumpAndSettle();
      expect(position.pixels, 120);
    });
  }

  testWidgets(
      'a column wider than the room beside the pinned one comes to rest '
      'anywhere along it, so that every part of it can be read',
      (tester) async {
    // 300 dp of room; column 2, of 500, from 120 to 620 of the scroll.
    await pumpTable(tester, widths: const [100, 120, 500, 120, 120, 120]);
    final position = scroll(tester, Axis.horizontal);
    for (final (jump, rest) in [
      (220.0, 220.0),
      (330.0, 320.0),
      (500.0, 620.0),
      (70.0, 120.0),
    ]) {
      position.jumpTo(jump);
      await tester.pumpAndSettle();
      expect(position.pixels, rest, reason: 'jumped to $jump');
    }
  });

  testWidgets(
      'new widths with the same total come to rest on the nearest of the new '
      'edges, as new widths with another total do', (tester) async {
    await pumpTable(tester, widths: restWidths);
    final position = scroll(tester, Axis.horizontal);
    position.jumpTo(120);
    await tester.pumpAndSettle();
    expect(position.pixels, 120);
    // The edges after the pinned column at 0, 60, 240, 360: 120 is none.
    await pumpTable(tester,
        widths: [100, 60, 180, for (var i = 0; i < 9; i++) 120.0]);
    await tester.pumpAndSettle();
    expect(position.maxScrollExtent, 1080, reason: 'the same extent');
    expect(position.pixels, 60);
  });

  testWidgets(
      'on a card, the far edge fades into the card\'s colour as it is '
      'painted, its elevation\'s tint included', (tester) async {
    await pumpTable(
      tester,
      rowColor: redRow,
      theme: ThemeData(
          cardTheme:
              const CardThemeData(surfaceTintColor: Colors.blue, elevation: 6)),
      // The table from 8 to 392, the card around it.
      around: (table) => Card(
          margin: EdgeInsets.zero,
          child: Padding(padding: const EdgeInsets.all(8), child: table)),
    );
    await tester.pumpAndSettle();
    final at = await drawn(tester);
    final card = at(396, band);
    final untinted = Theme.of(tester.element(find.byType(Card)))
        .colorScheme
        .surfaceContainerLow;
    expect(card, isNot(drawnAs(untinted)), reason: 'the tint shows');
    expect(at(391, band), drawnAs(card), reason: 'the edge, as the card');
    expect(at(358, band), drawnAs(red), reason: 'past the fade');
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

  /// The checkbox of the table's [row] (-1: the header's), by where it is:
  /// in the row's own band.
  Finder checkboxOf(WidgetTester tester, int row) {
    final top = row < 0 ? 0.0 : headingHeight + row * rowHeight;
    final bottom = top + (row < 0 ? headingHeight : rowHeight);
    return find.byElementPredicate((element) {
      if (element.widget is! Checkbox) return false;
      final box = element.renderObject! as RenderBox;
      final center = box.localToGlobal(box.size.center(Offset.zero));
      return center.dy > top && center.dy < bottom;
    });
  }

  testWidgets(
      'a selection adds a checkbox column before the columns, as wide as '
      'Material\'s; a tap on a box or anywhere on the row ticks it; a ticked '
      'row takes the shade, its pinned cells their own colour', (tester) async {
    final ticked = <int>{2};
    final changes = <(int, bool)>[];
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(400, 600);
    addTearDown(tester.view.reset);
    final theme = ThemeData();
    await tester.pumpWidget(MaterialApp(
      theme: theme,
      home: Scaffold(
        body: StatefulBuilder(builder: (context, setState) {
          return LazyTable(
            columns: [
              for (var column = 0; column < columns; column++)
                LazyTableColumn(
                    width: width, label: _Box(ValueKey('head-$column'))),
            ],
            rowCount: 5,
            headingRowHeight: headingHeight,
            rowHeight: rowHeight,
            horizontalMargin: 16,
            columnSpacing: 0,
            pinnedColumnCount: 1,
            pinnedColumnsColor: const Color(0xFF00FF00),
            cellBuilder: (_, row, column) =>
                _Box(ValueKey('cell-$row-$column')),
            selection: LazyTableSelection(
              isSelected: ticked.contains,
              onChanged: (row, selected) {
                changes.add((row, selected));
                setState(() => selected ? ticked.add(row) : ticked.remove(row));
              },
            ),
          );
        }),
      ),
    ));
    // Its margin, the box and half its margin; the first column after it
    // starts at half the margin.
    expect(tester.getRect(header(0)).left, 16 + 18 + 8 + 8);
    expect(checkboxOf(tester, 0), findsOneWidget);
    expect(tester.widget<Checkbox>(checkboxOf(tester, 2)).value, isTrue);
    expect(tester.widget<Checkbox>(checkboxOf(tester, 1)).value, isFalse);

    await tester.tap(checkboxOf(tester, 1));
    await tester.pump();
    await tester.tap(cell(3, 2));
    await tester.pump();
    await tester.tap(cell(2, 0));
    await tester.pump();
    expect(changes, [(1, true), (3, true), (2, false)]);

    Color? colorOf(Finder finder) => (tester
            .widget<DecoratedBox>(find
                .ancestor(of: finder, matching: find.byType(DecoratedBox))
                .first)
            .decoration as BoxDecoration)
        .color;
    final shade = theme.colorScheme.primary.withValues(alpha: 0.08);
    expect(colorOf(cell(1, 2)), shade);
    expect(colorOf(cell(1, 0)), const Color(0xFF00FF00), reason: 'pinned');
    expect(colorOf(cell(2, 2)), isNull);
  });

  testWidgets(
      'the header\'s checkbox ticks every row, unticks them all when all '
      'are, and ticks the rest when some are; given one call for all, it '
      'makes that', (tester) async {
    final ticked = <int>{};
    final all = <bool>[];
    Future<void> pump({bool oneCall = false}) => pumpTable(tester,
        rowCount: 5,
        selection: LazyTableSelection(
          isSelected: ticked.contains,
          onChanged: (row, selected) =>
              selected ? ticked.add(row) : ticked.remove(row),
          onChangedAll: oneCall ? all.add : null,
        ));
    await pump();
    expect(tester.widget<Checkbox>(checkboxOf(tester, -1)).value, isFalse);
    await tester.tap(checkboxOf(tester, -1));
    expect(ticked, {0, 1, 2, 3, 4});
    await pump();
    expect(tester.widget<Checkbox>(checkboxOf(tester, -1)).value, isTrue);
    await tester.tap(checkboxOf(tester, -1));
    expect(ticked, isEmpty);
    ticked.add(3);
    await pump();
    expect(tester.widget<Checkbox>(checkboxOf(tester, -1)).value, isNull);
    await tester.tap(checkboxOf(tester, -1));
    expect(ticked, {0, 1, 2, 3, 4});

    ticked.clear();
    await pump(oneCall: true);
    await tester.tap(checkboxOf(tester, -1));
    expect(all, [true]);
    expect(ticked, isEmpty);
  });

  testWidgets('a table without rows has no checkbox column', (tester) async {
    await pumpTable(tester,
        rowCount: 0,
        selection: LazyTableSelection(
            isSelected: (_) => false, onChanged: (_, __) {}));
    expect(find.byType(Checkbox), findsNothing);
    expect(tester.getRect(header(0)).left, 0);
  });

  testWidgets(
      'a number\'s header and cells sit at the right edge, in either '
      'direction', (tester) async {
    for (final direction in TextDirection.values) {
      await pumpTable(tester, direction: direction, numeric: true);
      for (final finder in [header(2), cell(3, 2)]) {
        final box = tester.getRect(
            find.ancestor(of: finder, matching: find.byType(Container)).first);
        expect(tester.getRect(finder).right, box.right, reason: '$direction');
      }
    }
  });

  testWidgets(
      'as PaginatedDataTable2 draws them: a divider under the header and '
      'under each row; its own frame in place of the theme\'s', (tester) async {
    const frame = BoxDecoration(color: Color(0xFF0000FF));
    await pumpTable(tester, showBottomBorder: true, decoration: frame);
    BoxDecoration decorationOf(Finder finder) => tester
        .widget<DecoratedBox>(find
            .ancestor(of: finder, matching: find.byType(DecoratedBox))
            .first)
        .decoration as BoxDecoration;
    for (final at in [header(2), cell(0, 2), cell(3, 0), cell(3, 2)]) {
      final border = decorationOf(at).border! as Border;
      expect(border.bottom.width, greaterThan(0), reason: '$at');
      expect(border.top, BorderSide.none, reason: '$at');
    }
    expect(
        find.byWidgetPredicate(
            (widget) => widget is Container && widget.decoration == frame),
        findsOneWidget);
  });

  testWidgets(
      'a row\'s node says whether it is ticked and offers the row\'s '
      'actions; its tap ticks it', (tester) async {
    final semantics = tester.ensureSemantics();
    final ticked = <int>{1};
    final edited = <int>[];
    const edit = CustomSemanticsAction(label: 'Edit');
    await pumpTable(tester,
        rowLabel: (row) => 'row $row',
        rowActions: (row) => {edit: () => edited.add(row)},
        selection: LazyTableSelection(
          isSelected: ticked.contains,
          onChanged: (row, selected) =>
              selected ? ticked.add(row) : ticked.remove(row),
        ));
    expect(
        tester.getSemantics(find.bySemanticsLabel('row 1')),
        isSemantics(
            label: 'row 1',
            hasCheckedState: true,
            isChecked: true,
            hasTapAction: true,
            customActions: [edit]));
    expect(
        tester.getSemantics(find.bySemanticsLabel('row 2')),
        isSemantics(
            label: 'row 2',
            hasCheckedState: true,
            isChecked: false,
            hasTapAction: true,
            customActions: [edit]));
    tester.semantics.tap(find.semantics.byLabel('row 2'));
    expect(ticked, {1, 2});
    tester.semantics.customAction(find.semantics.byLabel('row 3'), edit);
    expect(edited, [3]);
    semantics.dispose();
  });

  testWidgets(
      'while no column is pinned, a row\'s node moves to its first cell in '
      'view as the table scrolls sideways', (tester) async {
    final semantics = tester.ensureSemantics();
    await pumpTable(tester,
        pinnedColumnCount: 0, rowLabel: (row) => 'row $row');
    expect(tester.getRect(find.bySemanticsLabel('row 3')),
        tester.getRect(cell(3, 0)));
    scroll(tester, Axis.horizontal).jumpTo(250);
    await tester.pump();
    expect(cell(3, 0), findsNothing);
    expect(find.bySemanticsLabel('row 3'), findsOneWidget);
    expect(tester.getRect(find.bySemanticsLabel('row 3')),
        tester.getRect(cell(3, 2)));
    semantics.dispose();
  });

  test(
      'widths that fill the room as DataTable2 fills it: the fixed ones, the '
      'rest in proportion, the margins on the outer columns', () {
    // 400 wide, a margin of 16 and a checkbox column (16 + 18 + 8): 214
    // left, shared 1 : 0.67.
    final widths = lazyTableWidthsFilling(
      room: 400,
      horizontalMargin: 16,
      selectable: true,
      shares: const [
        (fixed: 50, weight: 1),
        (fixed: 70, weight: 1),
        (fixed: null, weight: 1),
        (fixed: null, weight: 0.67),
      ],
    );
    expect(widths[0], 50 + 8);
    expect(widths[1], 70);
    expect(widths[2], closeTo(214 / 1.67, 1e-9));
    expect(widths[3], closeTo(214 * 0.67 / 1.67 + 16, 1e-9));
    expect(widths.fold<double>(42, (sum, width) => sum + width),
        closeTo(400, 1e-9));

    // Narrower than its least width: that width, scrolled sideways; no
    // column narrower than 50, the fixed ones included.
    final least = lazyTableWidthsFilling(
      room: 200,
      minWidth: 300,
      horizontalMargin: 10,
      shares: const [(fixed: 35, weight: 1), (fixed: null, weight: 1)],
    );
    expect(least, [50 + 10, 300 - 20 - 35 + 10]);
  });
}

Widget _itself(Widget table) => table;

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
