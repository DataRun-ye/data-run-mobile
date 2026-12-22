import 'package:datarunmobile/commons/custom_widgets/screen_title.dart';
import 'package:datarunmobile/core/util/contrast.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/app_theme.dart';
import '../support/real_fonts.dart';

/// A title with what it is about under it: each one line, cut at its end,
/// both whole on long-press; in an app bar, both lines inside the bar at
/// every text size. At 360 dp, right to left and left to right, in real
/// fonts. Every name here is invented.
void main() {
  setUpAll(loadRealFonts);

  const long = 'استمارة استلام وصرف المواد في المخزن الفرعي للمديرية الشرقية';
  const about =
      'العين الكبرى والقرى المجاورة لها 0401 · اليوم · مسودة · نهائية';

  Future<void> pump(WidgetTester tester, Widget title,
      {required double scale,
      TextDirection direction = TextDirection.rtl,
      bool inBar = true,
      double? barHeight}) async {
    tester.view.devicePixelRatio = 2;
    tester.view.physicalSize = const Size(360, 640) * 2;
    addTearDown(tester.view.reset);
    tester.platformDispatcher.textScaleFactorTestValue = scale;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    await tester.pumpWidget(MaterialApp(
      theme: withRealFonts(appTheme()),
      home: Directionality(
        textDirection: direction,
        child: Scaffold(
          appBar: inBar
              ? AppBar(
                  toolbarHeight: barHeight,
                  leading: const BackButton(),
                  title: title,
                  actions: [
                    IconButton(
                        onPressed: () {}, icon: const Icon(Icons.search)),
                    IconButton(
                        onPressed: () {}, icon: const Icon(Icons.more_vert)),
                  ],
                )
              : null,
          body: inBar ? null : title,
        ),
      ),
    ));
    await tester.pumpAndSettle();
  }

  RenderParagraph line(WidgetTester tester, String key) =>
      tester.renderObject<RenderParagraph>(find.descendant(
          of: find.byKey(ValueKey(key)), matching: find.byType(RichText)));

  for (final direction in TextDirection.values) {
    for (final scale in [1.0, 1.3, 2.0]) {
      testWidgets(
          '${direction.name}, text $scale: in a bar, a long title and its '
          'context each on one line, cut at its end, both inside the bar and '
          'whole on long-press', (tester) async {
        await pump(tester, const ScreenTitle(title: long, subtitle: about),
            scale: scale, direction: direction);
        expect(tester.takeException(), isNull);
        final bar = tester.getRect(find.byType(AppBar));
        for (final key in ['screen-title', 'screen-subtitle']) {
          final box = tester.getRect(find.byKey(ValueKey(key)));
          expect(box.top, greaterThanOrEqualTo(bar.top - 0.5), reason: key);
          expect(box.bottom, lessThanOrEqualTo(bar.bottom + 0.5), reason: key);
          expect(line(tester, key).didExceedMaxLines, isTrue,
              reason: '$key cut at its end');
        }
        expect(
            tester.getRect(find.byKey(const ValueKey('screen-subtitle'))).top,
            greaterThanOrEqualTo(tester
                    .getRect(find.byKey(const ValueKey('screen-title')))
                    .bottom -
                0.5),
            reason: 'the context under the title');
        await tester.longPress(find.byType(ScreenTitle));
        await tester.pumpAndSettle();
        expect(find.text('$long\n$about'), findsOneWidget,
            reason: 'both whole on long-press');
      });
    }
  }

  testWidgets(
      'text 2.0, in a bar of 72 dp: both lines take the bar\'s own clamp, '
      '1.34, the context no smaller than the bar lets it, inside the bar',
      (tester) async {
    await pump(tester, const ScreenTitle(title: long, subtitle: about),
        scale: 2.0, barHeight: 72);
    expect(tester.takeException(), isNull);
    for (final key in ['screen-title', 'screen-subtitle']) {
      expect(line(tester, key).textScaler.scale(1), closeTo(1.34, 0.005),
          reason: key);
    }
    final bar = tester.getRect(find.byType(AppBar));
    for (final key in ['screen-title', 'screen-subtitle']) {
      final box = tester.getRect(find.byKey(ValueKey(key)));
      expect(box.top, greaterThanOrEqualTo(bar.top - 0.5), reason: key);
      expect(box.bottom, lessThanOrEqualTo(bar.bottom + 0.5), reason: key);
    }
  });

  for (final scale in [1.0, 1.3, 2.0]) {
    testWidgets(
        'text $scale: a bar as tall as ScreenTitle.barHeight holds both '
        'lines at the bar\'s own clamp; at text 1.0 it is the theme\'s bar',
        (tester) async {
      await pump(
          tester,
          const ScreenTitle(title: long, subtitle: about, subtitlePlace: (
            name: 'العين الكبرى والقرى المجاورة لها',
            code: '0401'
          )),
          scale: scale,
          barHeight: null);
      final height =
          ScreenTitle.barHeight(tester.element(find.byType(Scaffold)));
      if (scale == 1.0) {
        expect(height, kToolbarHeight);
      } else {
        expect(height, greaterThan(kToolbarHeight));
      }
      await pump(
          tester,
          const ScreenTitle(title: long, subtitle: about, subtitlePlace: (
            name: 'العين الكبرى والقرى المجاورة لها',
            code: '0401'
          )),
          scale: scale,
          barHeight: height);
      expect(tester.takeException(), isNull);
      final bar = tester.getRect(find.byType(AppBar));
      for (final key in ['screen-title', 'screen-subtitle']) {
        expect(line(tester, key).textScaler.scale(1),
            closeTo(scale > 1.34 ? 1.34 : scale, 0.005),
            reason: key);
        final box = tester.getRect(find.byKey(ValueKey(key)));
        expect(box.top, greaterThanOrEqualTo(bar.top - 0.5), reason: key);
        expect(box.bottom, lessThanOrEqualTo(bar.bottom + 0.5), reason: key);
      }
      // The place by its name, then its code, smaller and muted, readable
      // on the bar.
      final drawn = line(tester, 'screen-subtitle').text;
      final spans = <TextSpan>[];
      drawn.visitChildren((span) {
        if (span is TextSpan && span.text != null) spans.add(span);
        return true;
      });
      expect(spans.first.text, 'العين الكبرى والقرى المجاورة لها');
      final code = spans.firstWhere((span) => span.text!.contains('0401'));
      expect(code.style!.fontSize, lessThan(drawn.style!.fontSize!));
      final background = tester
          .widget<Material>(find
              .descendant(
                  of: find.byType(AppBar), matching: find.byType(Material))
              .first)
          .color!;
      expect(contrastRatio(code.style!.color!, background),
          greaterThanOrEqualTo(4.5));
    });
  }

  testWidgets('a title alone: one line, whole on long-press', (tester) async {
    await pump(tester, const ScreenTitle(title: long), scale: 2.0);
    expect(find.byKey(const ValueKey('screen-subtitle')), findsNothing);
    expect(line(tester, 'screen-title').didExceedMaxLines, isTrue);
    await tester.longPress(find.byType(ScreenTitle));
    await tester.pumpAndSettle();
    expect(find.text(long), findsNWidgets(2));
  });

  testWidgets(
      'over a table: the title in the text\'s own style, the context smaller '
      'and muted', (tester) async {
    await pump(
        tester,
        Builder(
          builder: (context) => DefaultTextStyle(
            style: Theme.of(context).textTheme.titleLarge!,
            child: const ScreenTitle(title: 'الشمال', subtitle: 'اليوم'),
          ),
        ),
        scale: 1.0,
        inBar: false);
    final theme = Theme.of(tester.element(find.byType(ScreenTitle)));
    final title = tester.renderObject<RenderParagraph>(find.descendant(
        of: find.byKey(const ValueKey('screen-title')),
        matching: find.byType(RichText)));
    final about = tester.renderObject<RenderParagraph>(find.descendant(
        of: find.byKey(const ValueKey('screen-subtitle')),
        matching: find.byType(RichText)));
    expect(title.text.style!.fontSize, theme.textTheme.titleLarge!.fontSize);
    expect(about.text.style!.fontSize, lessThan(title.text.style!.fontSize!));
    expect(about.text.style!.color, theme.colorScheme.onSurfaceVariant);
  });
}
