import 'package:datarunmobile/commons/custom_widgets/highlighted_by_value_label.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

/// The assignment list highlights what the person typed in its search, as
/// typed: a bracket or a dot is a character, not a pattern.
///
/// Every village name here is invented.
void main() {
  Future<List<String>> highlighted(
      WidgetTester tester, String text, String query) async {
    await tester.pumpWidget(ProviderScope(
      child: MaterialApp(
        home: Scaffold(body: HighlightedByValueLabel(text, query)),
      ),
    ));
    final rich = tester.widgetList<RichText>(find.byType(RichText)).firstWhere(
        (r) => r.text.toPlainText() == text,
        orElse: () => throw TestFailure('no label'));
    final spans = <String>[];
    rich.text.visitChildren((span) {
      if (span is TextSpan && span.style?.backgroundColor != null) {
        spans.add(span.text!);
      }
      return true;
    });
    return spans;
  }

  testWidgets('a bracket typed in the search is a character', (tester) async {
    expect(await highlighted(tester, 'V-0412 (North)', '('), ['(']);
    expect(tester.takeException(), isNull);
    expect(await highlighted(tester, 'V-0412 (North)', '(north'), ['(North']);
    expect(tester.takeException(), isNull);
  });

  testWidgets('a dot or a star matches only itself', (tester) async {
    expect(await highlighted(tester, 'V-0412 North', '.'), isEmpty);
    expect(await highlighted(tester, 'V.0412 North', '.'), ['.']);
    expect(await highlighted(tester, 'V-0412 North*', '*'), ['*']);
    expect(tester.takeException(), isNull);
  });
}
