import 'package:datarunmobile/commons/custom_widgets/lazy_table.dart';
import 'package:datarunmobile/features/data_instance/presentation/cell_widgets/submission_table_cell.dart';
import 'package:datarunmobile/features/data_instance/presentation/table_widget.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

/// The records table ([LazyTable]) and what the screen gives it; a
/// summary under it is another LazyTable.
final recordsTableFinder = find.descendant(
    of: find.byType(PaginatedItemsTable), matching: find.byType(LazyTable));

LazyTable recordsTable(WidgetTester tester) =>
    tester.widget<LazyTable>(recordsTableFinder);

/// The index of the column headed [label] (its header's long-press text).
int recordsColumn(WidgetTester tester, String label) {
  final index = recordsTable(tester)
      .columns
      .indexWhere((column) => column.tooltip == label);
  expect(index, isNot(-1), reason: label);
  return index;
}

/// The content the table is given for [row] in [column]: any row of the
/// page, in view or not.
Widget recordsCell(WidgetTester tester, int row, int column) =>
    recordsTable(tester)
        .cellBuilder(tester.element(recordsTableFinder), row, column);

/// The value of the field headed [label] in every row of the page, in view
/// or not.
List<Object?> recordsColumnValues(WidgetTester tester, String label) {
  final column = recordsColumn(tester, label);
  return [
    for (var row = 0; row < recordsTable(tester).rowCount; row++)
      switch (recordsCell(tester, row, column)) {
        Center(child: SubmissionTableCell(:final fieldValue)) =>
          fieldValue?.value,
        final other => fail('not a field\'s cell: $other'),
      },
  ];
}

/// What a screen reader says of each row of the page, in view or not.
List<String> recordsRowLabels(WidgetTester tester) {
  final table = recordsTable(tester);
  return [
    for (var row = 0; row < table.rowCount; row++)
      table.rowSemanticsLabel!(row),
  ];
}

/// The table's sideways scroll.
ScrollPosition recordsSideways(WidgetTester tester) => tester
    .state<ScrollableState>(find.descendant(
        of: recordsTableFinder,
        matching: find.byWidgetPredicate((widget) =>
            widget is Scrollable &&
            axisDirectionToAxis(widget.axisDirection) == Axis.horizontal)))
    .position;

/// Scrolls the table sideways until the column headed [label] starts where
/// the scrolled columns start, or as far as the table goes.
Future<void> scrollRecordsToColumn(WidgetTester tester, String label) async {
  final table = recordsTable(tester);
  final index = recordsColumn(tester, label);
  final pinned = table.pinnedColumnCount;
  expect(index, greaterThanOrEqualTo(pinned), reason: label);
  final checkboxes = table.selection != null && pinned == 0
      ? LazyTable.selectionWidth(table.horizontalMargin)
      : 0.0;
  final before = table.columns
      .sublist(pinned, index)
      .fold(checkboxes, (sum, column) => sum + column.width);
  final position = recordsSideways(tester);
  position.jumpTo(before.clamp(0.0, position.maxScrollExtent));
  await tester.pumpAndSettle();
}
