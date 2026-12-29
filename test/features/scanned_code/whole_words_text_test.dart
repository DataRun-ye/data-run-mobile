import 'dart:math' as math;

import 'package:datarunmobile/features/scanned_code/presentation/whole_words_text.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../support/app_theme.dart';
import '../../support/real_fonts.dart';
import 'support/android_text_scale.dart';

/// WholeWordsText (scan-flow design 2.4) alone, in the app's theme and real
/// fonts: a word wider than its line is drawn smaller, whole, down to its
/// least size; wider than its line even there, it is drawn at its size and
/// breaks where its line ends, as a Text breaks it.
void main() {
  setUpAll(loadRealFonts);

  /// [text], or the spans [rich], in a WholeWordsText [width] wide, at
  /// [textScale], or as [scaler] scales it, in the theme's titleMedium (16
  /// sp), or [style].
  Future<RenderParagraph> pumpText(
    WidgetTester tester,
    String text, {
    TextSpan? rich,
    required double width,
    double textScale = 1,
    TextScaler? scaler,
    TextStyle? Function(TextTheme theme)? style,
  }) async {
    await tester.pumpWidget(MaterialApp(
      theme: withRealFonts(appTheme()),
      builder: (context, child) => MediaQuery(
        data: MediaQuery.of(context)
            .copyWith(textScaler: scaler ?? TextScaler.linear(textScale)),
        child: child!,
      ),
      home: Scaffold(
        body: Align(
          alignment: Alignment.topLeft,
          child: SizedBox(
            width: width,
            child: Builder(
              builder: (context) {
                final given = (style ??
                    (theme) => theme.titleMedium)(Theme.of(context).textTheme);
                return rich == null
                    ? WholeWordsText(text, style: given)
                    : WholeWordsText.rich(rich, style: given);
              },
            ),
          ),
        ),
      ),
    ));
    return tester.renderObject<RenderParagraph>(find.descendant(
        of: find.byType(WholeWordsText), matching: find.byType(RichText)));
  }

  /// Each text of [paragraph] with its size, as its spans inherit it.
  List<(String, double)> sizesIn(RenderParagraph paragraph) {
    final sizes = <(String, double)>[];
    void walk(InlineSpan span, double size) {
      final own = span.style?.fontSize ?? size;
      if (span case TextSpan(:final text, :final children)) {
        if (text != null) sizes.add((text, own));
        for (final child in children ?? const <InlineSpan>[]) {
          walk(child, own);
        }
      }
    }

    walk(paragraph.text, 14);
    return sizes;
  }

  /// The lines [paragraph]'s words take.
  int linesOf(RenderParagraph paragraph) => paragraph
      .getBoxesForSelection(TextSelection(
          baseOffset: 0, extentOffset: paragraph.text.toPlainText().length))
      .map((box) => box.top.round())
      .toSet()
      .length;

  // A row's headline is 216 dp wide on a 360 dp phone. A digit of Roboto
  // at 16 sp is 9 dp wide: 30 digits take 270 dp at text 1.0, 540 at 2.0.
  final thirty = '1234567890' * 3;
  final forty = '1234567890' * 4;

  testWidgets(
      'at text 1.0, a word of 30 digits in 216 dp is drawn smaller, about '
      '0.8 of its size, whole on one line', (tester) async {
    final paragraph = await pumpText(tester, thirty, width: 216);

    final sizes = sizesIn(paragraph);
    expect(sizes.single.$2, inInclusiveRange(12, 14), reason: '$sizes');
    expect(linesOf(paragraph), 1);
    expect(tester.takeException(), isNull);
  });

  testWidgets(
      'at text 1.0, a word of 40 digits in 216 dp would be drawn under 11 dp, '
      'the smallest of the type scale: drawn at its size, it breaks where '
      'its line ends', (tester) async {
    final paragraph = await pumpText(tester, forty, width: 216);

    final sizes = sizesIn(paragraph);
    expect(sizes.map((size) => size.$2).toSet(), {16}, reason: '$sizes');
    expect(linesOf(paragraph), 2);
    expect(tester.takeException(), isNull);
  });

  testWidgets(
      'at text 2.0, a word of 30 digits in 216 dp would be drawn under half '
      'its size, the text size the person chose undone: drawn at its size, '
      'it breaks where its line ends', (tester) async {
    final paragraph = await pumpText(tester, thirty, width: 216, textScale: 2);

    final sizes = sizesIn(paragraph);
    expect(sizes.map((size) => size.$2).toSet(), {16}, reason: '$sizes');
    expect(linesOf(paragraph), 3);
    expect(tester.takeException(), isNull);
  });

  testWidgets(
      'at text 2.0, a net\'s whole serial (20 characters, the longest tail '
      'design 1.7 shows) in 216 dp is drawn smaller, at more than half its '
      'size, whole on one line', (tester) async {
    final paragraph = await pumpText(
        tester, 'ناموسية \u2066AMWMW0325610AD071234\u2069',
        width: 216, textScale: 2);

    final serial =
        sizesIn(paragraph).where((size) => size.$1.contains('AMWMW')).single.$2;
    expect(serial, inExclusiveRange(8, 16));
    final words = paragraph.text.toPlainText();
    final at = words.indexOf('AMWMW');
    expect(
        paragraph
            .getBoxesForSelection(
                TextSelection(baseOffset: at, extentOffset: at + 20))
            .map((box) => box.top.round())
            .toSet(),
        hasLength(1));
    expect(tester.takeException(), isNull);
  });

  // A word drawn smaller is drawn at the largest size it fits its line at,
  // down to its least: half the size the text scale gives it, and 11 dp.
  // Its width is not its size times a constant: titleMedium spaces its
  // letters 0.15 dp apart at any size, and a scaler may scale a small size
  // by more than a large one, as Android 14's does.
  const serial = 'AMWMW0325610AD071234';
  final scalers = <String, TextScaler>{
    'text 1.0': TextScaler.noScaling,
    'text 1.3': const TextScaler.linear(1.3),
    'text 2.0': const TextScaler.linear(2),
    'Android 14 at 200 %': const Android14At200(),
  };
  for (final MapEntry(key: name, value: scaler) in scalers.entries) {
    for (final spaced in const [true, false]) {
      testWidgets(
          'at $name, a net\'s serial in titleMedium, '
          '${spaced ? 'its letters spaced' : 'its letters not spaced'}: in a '
          'line it fits only just above its least size, it is drawn there, '
          'whole on one line; in a line it fits at a size between, it is '
          'drawn at the largest size that fits, to within 1 %', (tester) async {
        TextStyle? given(TextTheme theme) => spaced
            ? theme.titleMedium
            : theme.titleMedium?.copyWith(letterSpacing: 0);
        await pumpText(tester, serial,
            width: 1000, scaler: scaler, style: given);
        final context = tester.element(find.byType(WholeWordsText));
        final style = DefaultTextStyle.of(context)
            .style
            .merge(given(Theme.of(context).textTheme));
        expect(style.letterSpacing, spaced ? 0.15 : 0);
        double widthAt(double size) {
          final painter = TextPainter(
            text: TextSpan(text: serial, style: style.copyWith(fontSize: size)),
            textDirection: TextDirection.ltr,
            textScaler: scaler,
          )..layout();
          final width = painter.maxIntrinsicWidth;
          painter.dispose();
          return width;
        }

        // The least size in sp, as the scaler gives sizes.
        final least = math.max(0.5 * scaler.scale(16), 11.0);
        var low = 0.0, high = 16.0;
        for (var i = 0; i < 60; i++) {
          final mid = (low + high) / 2;
          if (scaler.scale(mid) >= least) {
            high = mid;
          } else {
            low = mid;
          }
        }
        final leastSize = high;

        // The line: the word's width at a size, the 1 dp the widget leaves
        // to its end, and a quarter of a dp.
        for (final (at, what) in [
          (leastSize, 'just above its least size'),
          // Off the halves a search by halving tries first.
          (leastSize + 0.37 * (16 - leastSize), 'between'),
        ]) {
          final line = widthAt(at) + 1 + 0.25;
          final paragraph = await pumpText(tester, serial,
              width: line, scaler: scaler, style: given);

          final size = sizesIn(paragraph).single.$2;
          expect(linesOf(paragraph), 1, reason: '$what: drawn at $size');
          expect(size, inInclusiveRange(leastSize - 1e-6, 16 - 1e-6),
              reason: '$what: the least is $leastSize sp');
          expect(widthAt(size), lessThanOrEqualTo(line - 1), reason: what);
          expect(widthAt(size * 1.01), greaterThan(line - 1),
              reason: '$what: drawn at $size sp, and 1 % larger fits');
        }
        expect(tester.takeException(), isNull);
      });
    }
  }

  for (final (width, held) in const [(300.0, true), (60.0, false)]) {
    testWidgets(
        'in $width dp, a soft join between «…8274» and «· 50» holds them on '
        'one line ${held ? 'where together they fit it' : 'unless together '
            'they are wider than it, parted there'}', (tester) async {
      final paragraph = await pumpText(tester, '',
          rich: const TextSpan(children: [
            TextSpan(text: 'بندل \u2066…\u20608274\u2069'),
            WholeWordsText.softJoin,
            TextSpan(text: '·\u00A0\u206650\u2069'),
          ]),
          width: width,
          style: (theme) => theme.titleSmall);

      expect(paragraph.text.toPlainText(),
          'بندل \u2066…\u20608274\u2069${held ? '\u00A0' : ' '}·\u00A0\u206650\u2069');
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets(
      'a private-use character in the words is theirs, drawn as it is, '
      'never taken for a soft join: one is a span the words are given',
      (tester) async {
    // U+E000, the character PlaceInText marks a place with in its message.
    final paragraph = await pumpText(
        tester, 'بندل \u2066…\u20608274\u2069\uE000·\u00A0\u206650\u2069',
        width: 300);

    expect(paragraph.text.toPlainText(), contains('\uE000'));
    expect(tester.takeException(), isNull);
  });

  for (final width in [0.0, 0.5, 1.0]) {
    testWidgets(
        'in $width dp, no word is drawn smaller: nothing fits, and no size '
        'is under its least, nor below zero', (tester) async {
      final paragraph = await pumpText(tester, '',
          rich: const TextSpan(children: [
            TextSpan(text: '12345 \u2066…\u20608274\u2069'),
            WholeWordsText.softJoin,
            TextSpan(text: '·\u00A0\u206650\u2069'),
          ]),
          width: width,
          style: (theme) => theme.titleSmall);

      expect(tester.takeException(), isNull);
      final sizes = sizesIn(paragraph);
      expect(sizes.map((size) => size.$2).toSet(), {14}, reason: '$sizes');
    });
  }
}
