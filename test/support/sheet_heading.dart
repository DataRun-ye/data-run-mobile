import 'package:datarunmobile/commons/custom_widgets/choice_sheet.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

/// Expects the open choice sheet (the top one) to be headed [title], over
/// [subtitle] when given: a sheet says what it is for.
void expectSheetHeading(WidgetTester tester, String title, {String? subtitle}) {
  final sheet = find.byWidgetPredicate((widget) => widget is ChoiceSheet).last;
  final heading = find.descendant(
      of: sheet, matching: find.byKey(const ValueKey('choice-sheet-heading')));
  expect(heading, findsOneWidget, reason: 'the sheet has a heading');
  final texts = [
    for (final text in tester.widgetList<Text>(
        find.descendant(of: heading, matching: find.byType(Text))))
      text.data,
  ];
  expect(texts, [title, if (subtitle != null) subtitle]);
}
