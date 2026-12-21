import 'package:datarunmobile/database/shared/submission_status.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

/// Drives a form summary's controls as a person does: the «العرض والتصفية»
/// sheet from the bar, its choices, which apply as they are tapped, and its
/// «تم»; the search from the bar's icon.
///
/// Frames of fixed length, never a settle: a record being sent spins its
/// icon for ever.

/// Lets a sheet or a field open or close.
Future<void> summaryFrames(WidgetTester tester) async {
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 400));
  await tester.pump(const Duration(milliseconds: 100));
}

final summaryControlsButton = find.byKey(const ValueKey('summary-filters'));
final summaryControlsSheet = find.byKey(const ValueKey('summary-controls'));
final summaryActiveLine = find.byKey(const ValueKey('summary-active-line'));

/// Opens the «العرض والتصفية» sheet.
Future<void> openSummaryControls(WidgetTester tester) async {
  await tester.tap(summaryControlsButton);
  await summaryFrames(tester);
  expect(summaryControlsSheet, findsOneWidget);
}

/// Taps [finder] inside the open sheet, scrolled into view first.
Future<void> tapInSummaryControls(WidgetTester tester, Finder finder) async {
  final inSheet = find.descendant(of: summaryControlsSheet, matching: finder);
  await tester.ensureVisible(inSheet.first);
  await tester.pump();
  await tester.tap(inSheet.first);
  await summaryFrames(tester);
}

/// Closes the sheet by its «تم»: its choices already apply.
Future<void> closeSummaryControls(WidgetTester tester) async {
  await tester.tap(find.byKey(const ValueKey('summary-done')));
  await summaryFrames(tester);
  await summaryFrames(tester);
  expect(summaryControlsSheet, findsNothing);
}

/// Groups the summary by the key named [label], through the sheet.
Future<void> groupSummaryBy(WidgetTester tester, String label) async {
  await openSummaryControls(tester);
  await tapInSummaryControls(
      tester, find.widgetWithText(RadioListTile<String>, label));
  await closeSummaryControls(tester);
}

/// Ticks [state] off, or on, in the open sheet.
Future<void> toggleSummaryState(
        WidgetTester tester, InstanceSyncStatus state) =>
    tapInSummaryControls(
        tester, find.byKey(ValueKey('summary-state-choice-${state.name}')));

/// Taps the bar's action [key]: its icon, or its line in the bar's
/// overflow menu when a long form name put it there.
Future<void> tapSummaryBarAction(WidgetTester tester, String key) async {
  final action = find.byKey(ValueKey(key));
  if (action.evaluate().isEmpty) {
    await tester.tap(find.byKey(const ValueKey('summary-more')));
    await summaryFrames(tester);
  }
  await tester.tap(action);
  await summaryFrames(tester);
}

/// Expects the bar to offer the "this phone only" note: its ⓘ, or its
/// line in the bar's menu (opened and closed again).
Future<void> expectSummaryThisPhoneOffered(WidgetTester tester) async {
  final note = find.byKey(const ValueKey('summary-this-phone'));
  if (note.evaluate().isEmpty) {
    await tester.tap(find.byKey(const ValueKey('summary-more')));
    await summaryFrames(tester);
    expect(note, findsOneWidget);
    await tester.tapAt(Offset.zero);
    await summaryFrames(tester);
  } else {
    expect(note, findsOneWidget);
  }
}

/// Opens the bar's search and types [text] in it.
Future<void> searchSummary(WidgetTester tester, String text) async {
  final field = find.byKey(const ValueKey('summary-search'));
  if (field.evaluate().isEmpty) {
    await tapSummaryBarAction(tester, 'summary-search-open');
  }
  await tester.enterText(field, text);
  await summaryFrames(tester);
}

/// The text of the active-filters line's chip [key].
String summaryChipText(WidgetTester tester, String key) => tester
    .widget<Text>(find.descendant(
        of: find.byKey(ValueKey(key)), matching: find.byType(Text)).first)
    .data!;

/// The number on the «العرض والتصفية» button's badge; 0 when it shows none.
int summaryBadgeCount(WidgetTester tester) {
  final badge = tester.widget<Badge>(find.descendant(
      of: summaryControlsButton, matching: find.byType(Badge)));
  if (!badge.isLabelVisible) return 0;
  return int.parse((badge.label! as Text).data!);
}
