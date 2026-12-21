import 'package:datarunmobile/commons/custom_widgets/place_label.dart';
import 'package:datarunmobile/core/util/contrast.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/app_theme.dart';
import '../support/real_fonts.dart';

/// A place shows its name in the text's style, then its code: smaller,
/// muted, in tabular digits, never cut; a short line cuts the name first.
/// At 360 dp and text 2.0, right to left and left to right, in the app's
/// light and dark themes. Every name and code here is invented.
void main() {
  setUpAll(loadRealFonts);

  Future<void> pump(WidgetTester tester, Widget child,
      {TextDirection direction = TextDirection.rtl,
      double scale = 2.0,
      double width = 360,
      Brightness brightness = Brightness.light}) async {
    tester.view.devicePixelRatio = 2;
    tester.view.physicalSize = const Size(360, 640) * 2;
    addTearDown(tester.view.reset);
    tester.platformDispatcher.textScaleFactorTestValue = scale;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    await tester.pumpWidget(MaterialApp(
      theme: withRealFonts(appTheme(brightness: brightness)),
      home: Directionality(
        textDirection: direction,
        child: Scaffold(
          body: Align(
            alignment: AlignmentDirectional.topStart,
            child: SizedBox(width: width, child: child),
          ),
        ),
      ),
    ));
  }

  RenderParagraph paragraph(WidgetTester tester, String text) =>
      tester.renderObject<RenderParagraph>(find.text(text));

  for (final direction in TextDirection.values) {
    group(direction.name, () {
      testWidgets(
          'one line: a long name is cut at its end, the code stays whole '
          'after it, smaller', (tester) async {
        const name = 'العين الكبرى والقرى المجاورة لها من الجهة الشرقية';
        await pump(
            tester,
            const PlaceLabel(
                name: name, code: '0401', layout: PlaceLabelLayout.oneLine),
            direction: direction,
            width: 200);
        expect(tester.takeException(), isNull);
        expect(paragraph(tester, name).didExceedMaxLines, isTrue,
            reason: 'the name is cut');
        expect(paragraph(tester, '0401').didExceedMaxLines, isFalse,
            reason: 'the code is whole');
        final nameBox = tester.getRect(find.text(name));
        final codeBox = tester.getRect(find.text('0401'));
        expect(codeBox.height, lessThan(nameBox.height), reason: 'smaller');
        // The code comes after the name in reading order.
        if (direction == TextDirection.rtl) {
          expect(codeBox.right, lessThanOrEqualTo(nameBox.left));
        } else {
          expect(codeBox.left, greaterThanOrEqualTo(nameBox.right));
        }
        expect(tester.getRect(find.byType(PlaceLabel)).width,
            lessThanOrEqualTo(200));
      });

      testWidgets(
          'two lines: a name that fits its line, and the code under it; a '
          'name too long for both lines cut at its end, the code whole',
          (tester) async {
        String shown() =>
            (tester.widget<Text>(find.byType(Text)).textSpan! as TextSpan)
                .toPlainText();
        RenderParagraph drawn() =>
            tester.renderObject<RenderParagraph>(find.byType(RichText));
        await pump(
            tester,
            const PlaceLabel(
                name: 'الشمال',
                code: '0412',
                layout: PlaceLabelLayout.twoLines),
            direction: direction,
            width: 150);
        expect(tester.takeException(), isNull);
        expect(shown(), 'الشمال \u20660412\u2069', reason: 'nothing cut');
        expect(drawn().getMaxIntrinsicHeight(150), greaterThan(0));
        expect(
            drawn()
                .getBoxesForSelection(TextSelection(
                    baseOffset: shown().length - 5,
                    extentOffset: shown().length))
                .first
                .top,
            greaterThan(drawn()
                .getBoxesForSelection(
                    const TextSelection(baseOffset: 0, extentOffset: 6))
                .first
                .top),
            reason: 'the code on the second line');

        const long = 'العين الكبرى والقرى المجاورة لها من الجهة الشرقية';
        await pump(
            tester,
            const PlaceLabel(
                name: long, code: '0401', layout: PlaceLabelLayout.twoLines),
            direction: direction,
            width: 150);
        expect(tester.takeException(), isNull);
        expect(shown(), endsWith('\u2026 \u20660401\u2069'),
            reason: 'the name cut, the code whole');
        expect(shown(), startsWith('العين الكبرى'));
        expect(drawn().didExceedMaxLines, isFalse);
      });

      testWidgets(
          'wrapped: the name, then the code, tied to its last word; the '
          'code smaller, muted, in tabular digits', (tester) async {
        await pump(tester, const PlaceLabel(name: 'الشمال', code: '0412'),
            direction: direction);
        final text = tester.widget<Text>(find.byType(Text));
        final spans = (text.textSpan! as TextSpan).children!.cast<TextSpan>();
        expect(spans.map((span) => span.text),
            ['الشمال', '\u00A0\u20660412\u2069']);
        final base = (text.textSpan! as TextSpan).style!;
        final code = spans.last.style!;
        expect(code.fontSize, lessThan(base.fontSize!));
        expect(code.color, isNot(base.color), reason: 'muted');
        expect(code.fontFeatures, contains(const FontFeature.tabularFigures()));
      });
    });
  }

  testWidgets('no code: the name alone, with no gap and nothing after it',
      (tester) async {
    for (final layout in PlaceLabelLayout.values) {
      await pump(tester, PlaceLabel(name: 'الشمال', layout: layout));
      expect(find.byType(Text), findsOneWidget, reason: layout.name);
      expect(tester.widget<Text>(find.byType(Text)).data, 'الشمال',
          reason: layout.name);
      expect(
          find.byType(SizedBox).evaluate().where((element) {
            final box = element.widget as SizedBox;
            return box.width == placeCodeGap && box.height == null;
          }),
          isEmpty,
          reason: layout.name);
    }
  });

  for (final direction in TextDirection.values) {
    testWidgets(
        'two lines, no code (${direction.name}): the name takes both lines, '
        'as it does beside a code; one too long for both is cut at the '
        'second\'s end', (tester) async {
      const name = 'العين الكبرى والقرى المجاورة لها';
      await pump(tester,
          const PlaceLabel(name: name, layout: PlaceLabelLayout.twoLines),
          direction: direction, scale: 1.0, width: 140);
      expect(tester.takeException(), isNull);
      final whole = paragraph(tester, name);
      expect(whole.didExceedMaxLines, isFalse, reason: 'nothing cut');
      final oneLine = whole.getMaxIntrinsicHeight(double.infinity);
      expect(whole.size.height, greaterThan(oneLine * 1.5),
          reason: 'on two lines');

      const long = 'العين الكبرى والقرى المجاورة لها من الجهة الشرقية';
      await pump(tester,
          const PlaceLabel(name: long, layout: PlaceLabelLayout.twoLines),
          direction: direction, width: 140);
      expect(tester.takeException(), isNull);
      final cut = paragraph(tester, long);
      expect(cut.didExceedMaxLines, isTrue, reason: 'cut at its end');
      expect(tester.widget<Text>(find.text(long)).maxLines, 2);
    });
  }

  testWidgets(
      'a screen reader says "name, code"; a place with no code, its '
      'name', (tester) async {
    final semantics = tester.ensureSemantics();
    for (final layout in PlaceLabelLayout.values) {
      await pump(
          tester, PlaceLabel(name: 'الشمال', code: '0412', layout: layout));
      expect(find.bySemanticsLabel('الشمال, 0412'), findsOneWidget,
          reason: layout.name);
    }
    await pump(tester, const PlaceLabel(name: 'الشمال'));
    expect(find.bySemanticsLabel('الشمال'), findsOneWidget);
    semantics.dispose();
  });

  for (final brightness in Brightness.values) {
    testWidgets(
        'the code, muted, reads 4.5:1 or more on the surface in the '
        '${brightness.name} theme', (tester) async {
      await pump(
          tester,
          const PlaceLabel(
              name: 'الشمال', code: '0412', layout: PlaceLabelLayout.oneLine),
          brightness: brightness);
      final surface = appTheme(brightness: brightness).colorScheme.surface;
      final code = tester.widget<Text>(find.text('0412')).style!.color!;
      expect(contrastRatio(Color.alphaBlend(code, surface), surface),
          greaterThanOrEqualTo(4.5));
    });
  }

  testWidgets(
      'in a message: the place\'s name, its code after it, then what '
      'follows; read as "name, code"', (tester) async {
    final semantics = tester.ensureSemantics();
    await pump(
        tester,
        PlaceInText(
            message: (place) => 'من: $place.',
            name: 'الشمال',
            code: '0412',
            after: ' — المديرية'));
    expect(find.text('من: الشمال\u00A0\u20660412\u2069 — المديرية.'),
        findsOneWidget);
    expect(
        find.bySemanticsLabel('من: الشمال, 0412 — المديرية.'), findsOneWidget);
    semantics.dispose();
  });
}
