import 'package:datarunmobile/core/main_constants.dart';
import 'package:datarunmobile/commons/custom_widgets/choice_sheet.dart';
import 'package:datarunmobile/main.dart' show App;
import 'package:datarunmobile/generated/l10n.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/real_fonts.dart';

/// A choice sheet is as tall as its heading and its lines, at the person's
/// text size: a short sheet shows its last line whole, with nothing to
/// scroll (N5); a long one is 70 % of the screen, its heading included.
///
/// In real fonts and the app's theme, right to left. Every label here is
/// invented.
void main() {
  setUpAll(loadRealFonts);

  const phone = Size(360, 640);

  Future<void> openSheet(WidgetTester tester, List<SheetChoice<int>> choices,
      {bool searchable = false, void Function(int? chosen)? onChosen}) async {
    tester.view.devicePixelRatio = 3;
    tester.view.physicalSize = phone * 3;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(MaterialApp(
      locale: const Locale('ar'),
      theme: withRealFonts(const App().buildTheme(
        colorSeed: ColorSeed.values[5],
        platform: TargetPlatform.android,
        brightness: Brightness.light,
      )),
      localizationsDelegates: const [
        S.delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
      ],
      supportedLocales: S.delegate.supportedLocales,
      home: Builder(
        builder: (context) => Scaffold(
          body: Center(
            child: TextButton(
              onPressed: () async {
                final chosen = await showChoiceSheet(context, choices,
                    title: 'اختر خيارًا', searchable: searchable);
                onChosen?.call(chosen);
              },
              child: const Text('open'),
            ),
          ),
        ),
      ),
    ));
    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();
  }

  /// Every line of the open sheet lies whole inside its list, and the list
  /// has nothing to scroll.
  void expectWhole(WidgetTester tester, int lines, String reason) {
    final list = find.descendant(
        of: find.byWidgetPredicate((w) => w is ChoiceSheet),
        matching: find.byType(ListView));
    final viewport = tester.getRect(list);
    final tiles = find.descendant(of: list, matching: find.byType(ListTile));
    expect(tiles, findsNWidgets(lines), reason: reason);
    for (var i = 0; i < lines; i++) {
      final tile = tester.getRect(tiles.at(i));
      expect(tile.bottom, lessThanOrEqualTo(viewport.bottom + 0.5),
          reason: '$reason, line ${i + 1} of $lines');
    }
    final position = tester
        .state<ScrollableState>(
            find.descendant(of: list, matching: find.byType(Scrollable)))
        .position;
    expect(position.maxScrollExtent, lessThan(0.5), reason: reason);
    expect(tester.takeException(), isNull, reason: reason);
  }

  for (final scale in [1.0, 1.3, 2.0]) {
    testWidgets(
        'at text $scale, sheets of 4 and 6 lines, and of 3 lines '
        'with a second line each, show every line whole', (tester) async {
      tester.platformDispatcher.textScaleFactorTestValue = scale;
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      for (final (count, subtitled) in [(4, false), (6, false), (3, true)]) {
        await openSheet(tester, [
          for (var i = 0; i < count; i++)
            SheetChoice(
              label: 'خيار رقم ${i + 1}',
              value: i,
              selected: i == 0,
              subtitle: subtitled ? 'فريق ${i + 7}' : null,
            ),
        ]);
        // Whole, or (six lines under the heading at text 2.0) the sheet at
        // its most and scrolling: never a short list that hides a line.
        final list = find.descendant(
            of: find.byWidgetPredicate((w) => w is ChoiceSheet),
            matching: find.byType(ListView));
        final heading = tester
            .getSize(find.byKey(const ValueKey('choice-sheet-heading')))
            .height;
        if (tester.getSize(list).height + heading < phone.height * 0.7 - 1) {
          expectWhole(tester, count,
              'text $scale, $count lines${subtitled ? ' with a second' : ''}');
        } else {
          expect(scale, 2.0, reason: 'only a large text size fills it');
        }
        await tester.tapAt(const Offset(180, 20));
        await tester.pumpAndSettle();
      }
    });

    testWidgets(
        'at text $scale, lines whose texts wrap (a long place name, a second '
        'line naming its parent) show whole', (tester) async {
      tester.platformDispatcher.textScaleFactorTestValue = scale;
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      for (final count in [1, 3]) {
        await openSheet(
            tester,
            [
              for (var i = 0; i < count; i++)
                SheetChoice(
                  label:
                      '04${i + 10} مكان اسمه طويل جدًا على هذا الهاتف ${i + 1}',
                  value: i,
                  selected: i == 0,
                  subtitle: 'المديرية الشمالية الغربية الثانية · فريق ${i + 7}',
                ),
            ],
            searchable: count == 1);
        // Whole, or the list at its most and scrolling: never a short list
        // that hides part of a line.
        final list = find.descendant(
            of: find.byWidgetPredicate((w) => w is ChoiceSheet),
            matching: find.byType(ListView));
        final atMost = (phone.height * 0.7) -
            tester
                .getSize(find.byKey(const ValueKey('choice-sheet-heading')))
                .height -
            (count == 1
                ? tester
                        .getSize(
                            find.byKey(const ValueKey('choice-sheet-search')))
                        .height +
                    16
                : 0);
        if (tester.getSize(list).height < atMost - 1) {
          expectWhole(tester, count, 'text $scale, $count wrapping lines');
        }
        expect(tester.takeException(), isNull);
        await tester.tapAt(const Offset(180, 20));
        await tester.pumpAndSettle();
      }
    });

    testWidgets(
        'at text $scale, lines with an icon at their start, their texts '
        'wrapping beside it, show whole; the icon before the label, at its '
        'right in Arabic', (tester) async {
      tester.platformDispatcher.textScaleFactorTestValue = scale;
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      await openSheet(tester, [
        for (var i = 0; i < 2; i++)
          SheetChoice(
            label: 'خيار اسمه طويل يلتف بجانب أيقونته ${i + 1}',
            value: i,
            icon: Icons.description_outlined,
            subtitle: 'وصفه يلتف هو أيضًا بجانبها ${i + 1}',
          ),
      ]);
      // Whole, or the list at its most and scrolling: never a short list
      // that hides part of a line.
      final list = find.descendant(
          of: find.byWidgetPredicate((w) => w is ChoiceSheet),
          matching: find.byType(ListView));
      final heading = tester
          .getSize(find.byKey(const ValueKey('choice-sheet-heading')))
          .height;
      if (tester.getSize(list).height + heading < phone.height * 0.7 - 1) {
        expectWhole(tester, 2, 'text $scale, two lines with an icon');
      } else {
        expect(scale, 2.0, reason: 'only a large text size fills it');
      }
      final icons = find.byIcon(Icons.description_outlined);
      expect(icons, findsNWidgets(2));
      for (var i = 0; i < 2; i++) {
        final label = find.textContaining('أيقونته ${i + 1}');
        expect(tester.getRect(icons.at(i)).left,
            greaterThanOrEqualTo(tester.getRect(label).right),
            reason: 'line ${i + 1}: the icon at the start, the right');
      }
    });

    testWidgets(
        'at text $scale, a sheet of 30 lines is 70 % of the screen '
        'and scrolls', (tester) async {
      tester.platformDispatcher.textScaleFactorTestValue = scale;
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      await openSheet(tester, [
        for (var i = 0; i < 30; i++)
          SheetChoice(label: 'خيار ${i + 1}', value: i),
      ]);
      final list = find.descendant(
          of: find.byWidgetPredicate((w) => w is ChoiceSheet),
          matching: find.byType(ListView));
      final heading = tester
          .getSize(find.byKey(const ValueKey('choice-sheet-heading')))
          .height;
      expect(tester.getSize(list).height + heading,
          closeTo(phone.height * 0.7, 1));
      expect(
          tester
              .state<ScrollableState>(
                  find.descendant(of: list, matching: find.byType(Scrollable)))
              .position
              .maxScrollExtent,
          greaterThan(0));
      expect(tester.takeException(), isNull);
    });

    testWidgets(
        'at text $scale, a searchable sheet of 4 lines shows every '
        'line whole under its search field', (tester) async {
      tester.platformDispatcher.textScaleFactorTestValue = scale;
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      await openSheet(
          tester,
          [
            for (var i = 0; i < 4; i++)
              SheetChoice(label: '04${i + 10} قرية ${i + 1}', value: i),
          ],
          searchable: true);
      expectWhole(tester, 4, 'text $scale, searchable');
      final field =
          tester.getRect(find.byKey(const ValueKey('choice-sheet-search')));
      expect(field.height, greaterThan(0));
    });
  }

  testWidgets(
      'a line not on offer shows greyed, with its tag, and takes no tap; '
      'the sheet stays open until a line on offer is tapped', (tester) async {
    final chosen = <int?>[];
    await openSheet(
        tester,
        const [
          SheetChoice(
              label: 'المكان', value: 0, enabled: false, tag: 'المستوى 1'),
          SheetChoice(label: 'اليوم', value: 1),
        ],
        onChosen: chosen.add);
    final tiles = find.descendant(
        of: find.byWidgetPredicate((w) => w is ChoiceSheet),
        matching: find.byType(ListTile));
    expect(tester.widget<ListTile>(tiles.at(0)).enabled, isFalse);
    expect(tester.widget<ListTile>(tiles.at(1)).enabled, isTrue);
    expect(find.text('المستوى 1'), findsOneWidget);

    await tester.tap(find.text('المكان'));
    await tester.pumpAndSettle();
    expect(chosen, isEmpty);
    expect(find.byWidgetPredicate((w) => w is ChoiceSheet), findsOneWidget);

    await tester.tap(find.text('اليوم'));
    await tester.pumpAndSettle();
    expect(chosen, [1]);
  });
}
