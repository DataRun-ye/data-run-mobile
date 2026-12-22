import 'dart:math' as math;

import 'package:datarunmobile/commons/custom_widgets/table_pager.dart';
import 'package:datarunmobile/generated/l10n.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart' show RenderParagraph;
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/app_theme.dart';
import '../support/real_fonts.dart';

/// The app's table pager ([TablePagerView]) under a table at 360 dp, in
/// the fonts a phone draws: first, previous, the rows shown, next, last and
/// the rows a page, whole and on screen at text 1.0 and 2.0, beside a
/// docked "+" or not. The tables page themselves, each with its own tests
/// of a new number of rows a page; here a list pages as they do. Every row
/// is invented.
void main() {
  setUpAll(loadRealFonts);

  Future<void> pumpPager(
    WidgetTester tester, {
    required int rows,
    double textScale = 1.0,
    double startInset = 0,
    Locale locale = const Locale('ar'),
  }) async {
    tester.view.devicePixelRatio = 2;
    tester.view.physicalSize = const Size(360, 640) * 2;
    addTearDown(tester.view.reset);
    tester.platformDispatcher.textScaleFactorTestValue = textScale;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    var first = 0;
    var perPage = 10;
    await tester.pumpWidget(MaterialApp(
      locale: locale,
      theme: withRealFonts(appTheme()),
      localizationsDelegates: const [
        S.delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
      ],
      supportedLocales: S.delegate.supportedLocales,
      home: Scaffold(
        body: StatefulBuilder(
          builder: (context, setState) => Column(children: [
            Expanded(
              child: ListView(children: [
                for (var row = first;
                    row < math.min(first + perPage, rows);
                    row++)
                  Text('row ${row + 1}'),
              ]),
            ),
            TablePagerView(
              key: const ValueKey('pager'),
              first: first,
              perPage: perPage,
              total: rows,
              choices: const [10, 20, 30, 60],
              startInset: startInset,
              onFirst: () => setState(() => first = 0),
              onPrevious: () =>
                  setState(() => first = math.max(0, first - perPage)),
              onNext: () => setState(() => first += perPage),
              onLast: () =>
                  setState(() => first = (rows - 1) ~/ perPage * perPage),
              onRowsPerPage: (size) => setState(() {
                perPage = size;
                first = first ~/ size * size;
              }),
            ),
          ]),
        ),
      ),
    ));
    await tester.pumpAndSettle();
  }

  MaterialLocalizations words(WidgetTester tester) =>
      MaterialLocalizations.of(tester.element(find.byType(TablePagerView)));

  Finder inPager(Finder finder) => find.descendant(
      of: find.byKey(const ValueKey('pager')), matching: finder);

  /// The pager's buttons, by their tooltips: first, previous, next, last.
  List<Finder> pages(WidgetTester tester) {
    final l = words(tester);
    return [
      for (final tip in [
        l.firstPageTooltip,
        l.previousPageTooltip,
        l.nextPageTooltip,
        l.lastPageTooltip,
      ])
        inPager(find.byTooltip(tip)),
    ];
  }

  bool cut(WidgetTester tester, Finder text) {
    final paragraph = tester.renderObject<RenderParagraph>(text);
    return paragraph.didExceedMaxLines ||
        paragraph.size.width + 0.5 <
            paragraph.getMinIntrinsicWidth(double.infinity);
  }

  for (final scale in [1.0, 2.0]) {
    for (final inset in [0.0, 72.0]) {
      for (final rows in [6, 300]) {
        testWidgets(
            'at 360 dp, text $scale, ${inset == 0 ? 'nothing' : 'a docked "+"'} '
            'at its start and $rows rows: first, previous, the rows shown, '
            'next, last and the rows a page show whole, on screen, none '
            'over another', (tester) async {
          await pumpPager(tester,
              rows: rows, textScale: scale, startInset: inset);
          expect(tester.takeException(), isNull);

          final l = words(tester);
          final shown = inPager(find.text(
              l.pageRowsInfoTitle(1, rows < 10 ? rows : 10, rows, false)));
          expect(shown, findsOneWidget);
          expect(cut(tester, shown), isFalse, reason: 'the rows shown');
          final perPage = inPager(find.byTooltip(l.rowsPerPageTitle));
          final controls = [...pages(tester), perPage];
          final screen = Offset.zero & const Size(360, 640);
          final rects = <Rect>[tester.getRect(shown)];
          for (final control in controls) {
            expect(control, findsOneWidget);
            final rect = tester.getRect(control);
            expect(screen.contains(rect.topLeft), isTrue, reason: '$rect');
            expect(screen.contains(rect.bottomRight - const Offset(0.01, 0.01)),
                isTrue,
                reason: '$rect');
            expect(rect.left, greaterThanOrEqualTo(-0.01));
            rects.add(rect);
          }
          // Clear of the docked "+" at the start (the right in Arabic).
          for (final rect in rects) {
            expect(rect.right, lessThanOrEqualTo(360 - inset + 0.01),
                reason: '$rect');
          }
          for (var i = 0; i < rects.length; i++) {
            for (var j = i + 1; j < rects.length; j++) {
              expect(
                  rects[i].intersect(rects[j]).isEmpty ||
                      rects[i].intersect(rects[j]).width <= 0 ||
                      rects[i].intersect(rects[j]).height <= 0,
                  isTrue,
                  reason: '${rects[i]} over ${rects[j]}');
            }
          }
        });
      }
    }
  }

  for (final (locale, words) in [
    (const Locale('ar'), ['10 صفوف', '20 صفًا', '30 صفًا', '60 صفًا']),
    (const Locale('en'), ['10 rows', '20 rows', '30 rows', '60 rows']),
  ]) {
    testWidgets(
        'in ${locale.languageCode} the rows a page say what they count, '
        '«${words.first} ▾», and so do its choices', (tester) async {
      await pumpPager(tester, rows: 300, locale: locale);
      final l =
          MaterialLocalizations.of(tester.element(find.byType(TablePagerView)));
      final menu = inPager(find.byTooltip(l.rowsPerPageTitle));
      expect(find.descendant(of: menu, matching: find.text(words.first)),
          findsOneWidget);
      await tester.tap(menu);
      await tester.pumpAndSettle();
      for (final choice in words) {
        expect(
            find.descendant(
                of: find.byType(PopupMenuItem<int>),
                matching: find.text(choice)),
            findsOneWidget,
            reason: choice);
      }
    });
  }

  testWidgets(
      'first and last go to the first and the last page; each is off where '
      'it would not move', (tester) async {
    await pumpPager(tester, rows: 300, textScale: 2.0);
    final l = words(tester);
    final [first, previous, next, last] = pages(tester);
    IconButton button(Finder finder) => tester.widget<IconButton>(
        find.ancestor(of: finder, matching: find.byType(IconButton)).first);

    expect(button(first).onPressed, isNull);
    expect(button(previous).onPressed, isNull);
    await tester.tap(last);
    await tester.pumpAndSettle();
    expect(inPager(find.text(l.pageRowsInfoTitle(291, 300, 300, false))),
        findsOneWidget);
    expect(find.text('row 300'), findsOneWidget);
    expect(button(next).onPressed, isNull);
    expect(button(last).onPressed, isNull);

    await tester.tap(first);
    await tester.pumpAndSettle();
    expect(inPager(find.text(l.pageRowsInfoTitle(1, 10, 300, false))),
        findsOneWidget);
    expect(find.text('row 1'), findsOneWidget);
  });

  for (final (locale, rightToLeft) in [
    (const Locale('ar'), true),
    (const Locale('en'), false),
  ]) {
    testWidgets(
        'in ${locale.languageCode} the buttons run with the text: first, '
        'previous, next, last from the ${rightToLeft ? 'right' : 'left'}',
        (tester) async {
      await pumpPager(tester, rows: 300, locale: locale);
      final xs = [for (final page in pages(tester)) tester.getCenter(page).dx];
      final order = [...xs]..sort();
      expect(xs, rightToLeft ? order.reversed.toList() : order);
    });
  }
}
