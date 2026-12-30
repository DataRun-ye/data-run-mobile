import 'package:datarunmobile/commons/custom_widgets/lazy_table.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

/// A form summary's table ([LazyTable]) and what the screen gives it.
final summaryTableFinder = find.byType(LazyTable);

LazyTable summaryTable(WidgetTester tester) =>
    tester.widget<LazyTable>(summaryTableFinder);

/// The content the table is given for [row] in [column]: row 0 is the
/// totals, pinned under the header, then the page's rows. Any row of the
/// page, in view or not.
Widget summaryCell(WidgetTester tester, int row, int column) =>
    summaryTable(tester)
        .cellBuilder(tester.element(summaryTableFinder), row, column);

/// The text of the totals row's records cell.
String summaryTotalsRecords(WidgetTester tester) {
  final cell = summaryCell(tester, 0, 1) as Center;
  return (cell.child! as Text).data!;
}

/// The group column's width without the margin the table keeps at its
/// start edge: the width the summary fits to its labels, or the person
/// drags.
double summaryGroupWidth(WidgetTester tester) {
  final table = summaryTable(tester);
  return table.columns.first.width - table.horizontalMargin;
}

/// The data columns' widths, the last without the margin the table keeps
/// at its end edge.
List<double> summaryDataWidths(WidgetTester tester) {
  final table = summaryTable(tester);
  final last = table.columns.length - 1;
  return [
    for (final (index, column) in table.columns.indexed.skip(1))
      column.width - (index == last ? table.horizontalMargin : 0),
  ];
}

/// Every row the table is given, the totals first, each as its cells'
/// content.
List<List<Widget>> summaryRows(WidgetTester tester) {
  final table = summaryTable(tester);
  return [
    for (var row = 0; row < table.rowCount; row++)
      [
        for (var column = 0; column < table.columns.length; column++)
          summaryCell(tester, row, column),
      ],
  ];
}

/// [header] without the isolates (U+2068, U+2069) the summary wraps each
/// field label and choice in where it joins them: the words it shows.
String summaryPlain(String header) =>
    header.replaceAll(RegExp('[\u2068\u2069]'), '');

/// The column headed [label], its words as [summaryPlain] gives them;
/// -1 if none is.
int summaryColumnOf(WidgetTester tester, String label) => summaryTable(tester)
    .columns
    .indexWhere((column) => summaryPlain(column.tooltip ?? '') == label);

/// Scrolls the table sideways until the column headed [label] starts at
/// the pinned column's edge, its header whole beside it.
Future<void> scrollSummaryToColumn(WidgetTester tester, String label) async {
  final table = summaryTable(tester);
  final index = summaryColumnOf(tester, label);
  expect(index, greaterThanOrEqualTo(table.pinnedColumnCount), reason: label);
  final before = table.columns
      .sublist(table.pinnedColumnCount, index)
      .fold(0.0, (sum, column) => sum + column.width);
  final position = table.horizontalController!.position;
  position.jumpTo(before.clamp(0.0, position.maxScrollExtent));
  await tester.pumpAndSettle();
}
