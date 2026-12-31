import 'package:datarunmobile/core/form/element_template/scan_settings.dart';
import 'package:datarunmobile/features/scanned_code/application/scan_session.dart';
import 'package:datarunmobile/features/scanned_code/presentation/label_scanner_controller.dart';
import 'package:datarunmobile/features/scanned_code/presentation/label_scanner_view.dart';
import 'package:datarunmobile/features/scanned_code/presentation/scan_label_screen.dart';
import 'package:datarunmobile/features/scanned_code/presentation/scan_strip.dart';
import 'package:datarunmobile/features/scanned_code/presentation/scan_words.dart';
import 'package:datarunmobile/generated/l10n.dart';
import 'package:flutter/material.dart';
import 'package:scanned_code/scanned_code.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../support/app_theme.dart';
import '../../support/real_fonts.dart';
import 'support/fake_scanner_platform.dart';
import 'support/itn_labels.dart';
import 'support/whole_numbers.dart';

/// The strip under the frame (scan-flow design 1.2, 1.3 and 1.8), on a
/// 360 dp phone in Arabic, right to left, in real fonts and the app's
/// theme, at text sizes up to 2.0.
void main() {
  setUpAll(() async {
    await loadRealFonts();
    await S.load(const Locale('ar'));
  });
  final platform = useFakeScanner();

  const phone = Size(360, 640);
  const settings = ScanSettings(levelLabels: {
    'LOGISTIC_UNIT': {'ar': 'بندل'},
    'TRADE_ITEM': {'ar': 'ناموسية'},
  });
  final words = ScanWords(settings, 'ar');

  final messages = <String, ScanMessage>{
    for (final hint in ScanHint.values) 'hint $hint': HintMessage(hint),
    for (final refusal in Refusal.values)
      'refusal $refusal': RefusalMessage(LabelRefused(refusal, row: 12)),
  };

  Widget app(Widget home, double textScale) => MaterialApp(
        locale: const Locale('ar'),
        theme: withRealFonts(appTheme()),
        localizationsDelegates: const [
          S.delegate,
          GlobalMaterialLocalizations.delegate,
          GlobalCupertinoLocalizations.delegate,
          GlobalWidgetsLocalizations.delegate,
        ],
        supportedLocales: S.delegate.supportedLocales,
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(context)
              .copyWith(textScaler: TextScaler.linear(textScale)),
          child: child!,
        ),
        home: home,
      );

  Future<void> pumpStrip(WidgetTester tester, ScanMessage message,
      {double textScale = 1,
      StripAction? action,
      TextSpan Function(AcceptedMessage)? accepted}) async {
    tester.view.devicePixelRatio = 3;
    tester.view.physicalSize = phone * 3;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(app(
      Scaffold(
        body: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: Align(
            alignment: Alignment.topCenter,
            child: ScanStrip(
                message: message,
                words: words,
                action: action,
                accepted: accepted),
          ),
        ),
      ),
      textScale,
    ));
  }

  for (final textScale in [1.0, 1.3, 2.0]) {
    for (final MapEntry(key: name, value: message) in messages.entries) {
      testWidgets('$name fits 360 dp whole at text $textScale',
          (tester) async {
        await pumpStrip(tester, message, textScale: textScale);

        expect(tester.takeException(), isNull);
        final strip = tester.getRect(find.byType(ScanStrip));
        expect(strip.width, lessThanOrEqualTo(328));
        for (final paragraph in tester
            .renderObjectList<RenderParagraph>(find.descendant(
                of: find.byType(ScanStrip), matching: find.byType(RichText)))) {
          expect(paragraph.didExceedMaxLines, isFalse);
          final box = paragraph.localToGlobal(Offset.zero) & paragraph.size;
          expect(
            strip.contains(box.topLeft) &&
                strip.contains(box.bottomRight - const Offset(1, 1)),
            isTrue,
            reason: 'every line inside the strip',
          );
        }
      });
    }
  }
  for (final textScale in [1.0, 1.3, 2.0]) {
    testWidgets(
        'an accepted strip names the row added, with its undo, and fits '
        '360 dp at text $textScale', (tester) async {
      var undone = 0;
      final code = (ScannedCodeReader().readStored(baleCode) as CodeRead).code;
      await pumpStrip(
        tester,
        AcceptedMessage(code, EntryMethod.scanned),
        textScale: textScale,
        action: (label: 'تراجع', onPressed: () => undone++),
        accepted: (message) => const TextSpan(text: 'أُضيف: بندل …8274 · 50'),
      );

      expect(tester.takeException(), isNull);
      expect(find.byIcon(Icons.check), findsOneWidget);
      expect(find.text('أُضيف: بندل …8274 · 50'), findsOneWidget);
      final strip = tester.getRect(find.byType(ScanStrip));
      final button = tester.getRect(find.byType(TextButton));
      expect(strip.contains(button.center), isTrue);
      expect(button.height, greaterThanOrEqualTo(48));
      await tester.tap(find.text('تراجع'));
      expect(undone, 1);
    });
  }


  testWidgets(
      'at text 2.0, a code\'s tail wider than the strip\'s line is drawn '
      'smaller, whole on its line; the other words as they were (design 2.4)',
      (tester) async {
    final code = (ScannedCodeReader().readStored(baleCode) as CodeRead).code;
    // A tail as long as two bales' numbers alike to their third digit
    // make it (design 1.7).
    const tail = '\u2066…\u2060733253918768274\u2069';
    const title = 'أُضيف: بندل $tail ·\u00A0\u206650\u2069';
    await pumpStrip(
      tester,
      AcceptedMessage(code, EntryMethod.scanned),
      textScale: 2,
      action: (label: 'تراجع', onPressed: () {}),
      accepted: (message) => const TextSpan(text: title),
    );

    expect(tester.takeException(), isNull);
    final paragraph = tester.renderObject<RenderParagraph>(find.text(title));
    expect(partedIn(paragraph), isEmpty);
    final sizes = <String, double?>{};
    paragraph.text.visitChildren((span) {
      if (span case TextSpan(:final text?, :final style)) {
        sizes[text] = style?.fontSize;
      }
      return true;
    });
    expect(sizes[tail], lessThan(14), reason: '$sizes');
    expect(sizes['بندل'], 14, reason: '$sizes');
    expect(sizes['·\u00A0\u206650\u2069'], 14, reason: '$sizes');
  });

  testWidgets(
      'an action beside one line of words adds no height: the strip is 48 '
      'dp, inside the 54 dp the continuous screen leaves under the frame',
      (tester) async {
    final code = (ScannedCodeReader().readStored(baleCode) as CodeRead).code;
    await pumpStrip(
      tester,
      AcceptedMessage(code, EntryMethod.scanned),
      action: (label: 'تراجع', onPressed: () {}),
      accepted: (message) => const TextSpan(text: 'أُضيف: بندل …8274 · 50'),
    );

    final strip = tester.getRect(find.byType(ScanStrip));
    final title = tester.getRect(find.text('أُضيف: بندل …8274 · 50'));
    final button = tester.getRect(find.byType(TextButton));
    expect(strip.height, 48);
    expect(button.height, 48);
    expect(title.center.dy, closeTo(button.center.dy, 3),
        reason: 'the action reads on the line of the words');
  });

  testWidgets(
      'a strip without a body keeps its action beside its words at text '
      '2.0: under them it would add a line, beside them it costs none',
      (tester) async {
    final code = (ScannedCodeReader().readStored(baleCode) as CodeRead).code;
    await pumpStrip(
      tester,
      AcceptedMessage(code, EntryMethod.scanned),
      textScale: 2,
      action: (label: 'تراجع', onPressed: () {}),
      accepted: (message) => const TextSpan(text: 'أُضيف: بندل …8274 · 50'),
    );

    final title = tester.getRect(find.text('أُضيف: بندل …8274 · 50'));
    final button = tester.getRect(find.byType(TextButton));
    expect(button.top, lessThan(title.bottom), reason: 'beside: $button');
    expect(button.right, lessThanOrEqualTo(title.left));
    expect(button.height, greaterThanOrEqualTo(48));
  });

  testWidgets('right to left, the icon leads at the right', (tester) async {
    await pumpStrip(tester,
        const RefusalMessage(LabelRefused(Refusal.otherProduct)));

    final strip = tester.getRect(find.byType(ScanStrip));
    final icon = tester.getRect(find.byIcon(Icons.close));
    final title = tester.getRect(find.text('صنف آخر'));
    expect(icon.right, closeTo(strip.right - 16, 0.5));
    expect(title.right, lessThan(icon.left));
  });

  testWidgets(
      'each strip kind shows its own icon: refused, duplicate, incomplete',
      (tester) async {
    await pumpStrip(
        tester, const RefusalMessage(LabelRefused(Refusal.unreadable)));
    expect(find.byIcon(Icons.close), findsOneWidget);
    await pumpStrip(tester,
        const RefusalMessage(LabelRefused(Refusal.duplicate, row: 3)));
    expect(find.byIcon(Icons.repeat), findsOneWidget);
    await pumpStrip(tester,
        const RefusalMessage(LabelRefused(Refusal.baleNumberMissing)));
    expect(find.byIcon(Icons.info), findsOneWidget);
  });

  testWidgets(
      'an action sits beside the words at text 1.0, and under them at 2.0; '
      'either way a 48 dp target', (tester) async {
    var pressed = 0;
    final action = (label: 'كتابة الرمز', onPressed: () => pressed++);
    const message = RefusalMessage(LabelRefused(Refusal.unreadable));

    await pumpStrip(tester, message, action: action);
    final body = tester.getRect(find.text('جرّب مرة أخرى، أو اكتب الرمز.'));
    var button = tester.getRect(find.byType(TextButton));
    expect(button.right, lessThanOrEqualTo(body.left));
    expect(button.height, greaterThanOrEqualTo(48));

    await pumpStrip(tester, message, action: action, textScale: 2);
    expect(tester.takeException(), isNull);
    final bodyAt2 = tester.getRect(find.text('جرّب مرة أخرى، أو اكتب الرمز.'));
    button = tester.getRect(find.byType(TextButton));
    expect(button.top, greaterThanOrEqualTo(bodyAt2.bottom));
    expect(button.height, greaterThanOrEqualTo(48));
    expect(tester.getRect(find.byType(ScanStrip)).contains(button.center),
        isTrue);

    await tester.tap(find.byType(TextButton));
    expect(pressed, 1);
  });

  /// The single-field camera screen as the phone shows it, its app bar and
  /// bottom bar included, at [textScale].
  late DateTime now;

  Future<void> pumpScreen(WidgetTester tester, double textScale,
      {Brightness brightness = Brightness.light}) async {
    now = DateTime(2026, 12, 29, 9);
    tester.view.devicePixelRatio = 3;
    tester.view.physicalSize = phone * 3;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(MaterialApp(
      locale: const Locale('ar'),
      theme: withRealFonts(appTheme(brightness: brightness)),
      localizationsDelegates: const [
        S.delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
      ],
      supportedLocales: S.delegate.supportedLocales,
      builder: (context, child) => MediaQuery(
        data: MediaQuery.of(context)
            .copyWith(textScaler: TextScaler.linear(textScale)),
        child: child!,
      ),
      home: ScanLabelScreen(
          settings: settings,
          duplicateRow: null,
          countField: null,
          now: () => now),
    ));
    await settleCamera(tester);
  }

  /// Holds [symbols] in view for [held], a frame every 250 ms.
  Future<void> hold(
      WidgetTester tester, List<String> symbols, Duration held) async {
    const every = Duration(milliseconds: 250);
    for (var t = Duration.zero; t <= held; t += every) {
      now = now.add(every);
      platform().frame(symbols);
      await tester.pump(every);
    }
    await tester.pump();
  }

  /// The strips with an action, each at its longest: R4 (the bale number
  /// not read) and R3 (a check digit failed).
  final withAction = <String, (List<String>, Duration)>{
    'R4, «كتابة الرمز»': ([baleContentStrip], const Duration(seconds: 3)),
    'R3, «كتابة الرمز»': ([']C100069733253918768275'], Duration.zero),
  };

  for (final textScale in [1.0, 1.3, 2.0]) {
    for (final MapEntry(key: name, value: (symbols, held))
        in withAction.entries) {
      testWidgets(
          'on the camera screen, its bottom bar below, at text $textScale: '
          '$name shows whole above the bar, its action reachable',
          (tester) async {
        await pumpScreen(tester, textScale);
        await hold(tester, symbols, held);

        expect(tester.takeException(), isNull);
        final view = tester.getRect(find.byType(LabelScannerView));
        final bar = tester.getRect(find.byType(ScanBottomBar));
        expect(view.bottom, lessThanOrEqualTo(bar.top));
        final strip = tester.getRect(find.byType(ScanStrip));
        expect(strip.left, 16);
        expect(strip.right, 344);
        expect(strip.bottom, lessThanOrEqualTo(view.bottom),
            reason: 'the strip ends above the bottom bar');
        for (final paragraph in tester
            .renderObjectList<RenderParagraph>(find.descendant(
                of: find.byType(ScanStrip), matching: find.byType(RichText)))) {
          final box = paragraph.localToGlobal(Offset.zero) & paragraph.size;
          expect(box.bottom, lessThanOrEqualTo(view.bottom),
              reason: '"${paragraph.text.toPlainText()}" above the bar');
          expect(paragraph.didExceedMaxLines, isFalse);
        }
        final action = find.descendant(
            of: find.byType(ScanStrip), matching: find.byType(TextButton));
        final button = tester.getRect(action);
        expect(button.height, greaterThanOrEqualTo(48));
        expect(button.bottom, lessThanOrEqualTo(view.bottom));
        await tester.tap(action);
        await tester.pumpAndSettle();
        expect(find.text('استخدام الرمز'), findsOneWidget,
            reason: 'the action opens typed entry');
      });
    }
  }

  testWidgets(
      'at text 1.0 the frame is 328 x 150 dp at 40 % of the view, and the '
      'strip 8 dp under it; at 2.0 the same frame at 30 %', (tester) async {
    await pumpScreen(tester, 1);
    await hold(tester, [baleContentStrip], const Duration(seconds: 3));

    final view = tester.getRect(find.byType(LabelScannerView));
    final frame = LabelScannerView.frameIn(view.size).shift(view.topLeft);
    expect(frame.size, const Size(328, 150));
    expect(frame.center.dy, closeTo(view.top + view.height * 0.4, 0.5));
    final strip = tester.getRect(find.byType(ScanStrip));
    expect(strip.top, closeTo(frame.bottom + 8, 0.5));

    await pumpScreen(tester, 2);
    await hold(tester, [baleContentStrip], const Duration(seconds: 3));
    final viewAt2 = tester.getRect(find.byType(LabelScannerView));
    final frameAt2 = LabelScannerView.frameIn(viewAt2.size, largeText: true)
        .shift(viewAt2.topLeft);
    expect(frameAt2.width, closeTo(328, 0.01));
    expect(frameAt2.height, closeTo(150, 0.01));
    expect(frameAt2.center.dy,
        closeTo(viewAt2.top + viewAt2.height * 0.3, 0.5));
    expect(tester.getRect(find.byType(ScanStrip)).top,
        closeTo(frameAt2.bottom + 8, 0.5));
  });

  testWidgets(
      'on a screen too short for the strip, its body scrolls; its title and '
      'action stay in view, above the bottom bar', (tester) async {
    tester.view.devicePixelRatio = 3;
    tester.view.physicalSize = const Size(360, 520) * 3;
    addTearDown(tester.view.reset);
    now = DateTime(2026, 12, 29, 9);
    await tester.pumpWidget(MaterialApp(
      locale: const Locale('ar'),
      theme: withRealFonts(appTheme()),
      localizationsDelegates: const [
        S.delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
      ],
      supportedLocales: S.delegate.supportedLocales,
      builder: (context, child) => MediaQuery(
        data: MediaQuery.of(context)
            .copyWith(textScaler: const TextScaler.linear(2)),
        child: child!,
      ),
      home: ScanLabelScreen(
          settings: settings,
          duplicateRow: null,
          countField: null,
          now: () => now),
    ));
    await settleCamera(tester);
    await hold(tester, [baleContentStrip], const Duration(seconds: 3));

    expect(tester.takeException(), isNull);
    final view = tester.getRect(find.byType(LabelScannerView));
    final strip = tester.getRect(find.byType(ScanStrip));
    expect(strip.bottom, lessThanOrEqualTo(view.bottom));
    expect(tester.getRect(find.text('لم يُقرأ رقم بندل')).bottom,
        lessThanOrEqualTo(strip.bottom));
    final action = find.widgetWithText(TextButton, 'كتابة الرمز');
    expect(tester.getRect(action).bottom, lessThanOrEqualTo(strip.bottom));
    final body = tester.state<ScrollableState>(find.descendant(
        of: find.byType(ScanStrip), matching: find.byType(Scrollable)));
    expect(body.position.maxScrollExtent, greaterThan(0),
        reason: 'the body is cut, and scrolls');
    expect(find.byType(Scrollbar), findsOneWidget);
  });

  testWidgets(
      'at text 2.0, a strip with a body and its action under them, given '
      'less height than its title and its action take, scrolls its title '
      'with its body, its action whole in view: nothing overflows',
      (tester) async {
    tester.view.devicePixelRatio = 3;
    tester.view.physicalSize = phone * 3;
    addTearDown(tester.view.reset);
    final s = S.current;
    const refused = LabelRefused(Refusal.countMissing);
    final title = words.refusal(refused).title;
    Future<void> pumpIn(double height) async {
      await tester.pumpWidget(app(
        Scaffold(
          body: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Align(
              alignment: Alignment.topCenter,
              child: SizedBox(
                height: height,
                child: ScanStrip(
                  message: const RefusalMessage(refused),
                  words: words,
                  action: (label: s.scanTypeCount, onPressed: () {}),
                ),
              ),
            ),
          ),
        ),
        2,
      ));
    }

    // Its title and its action alone, its body given none: what it takes
    // at the least where its title cannot scroll.
    await pumpIn(400);
    final natural = tester.getSize(find.byType(ScanStrip)).height;
    final button = find.widgetWithText(TextButton, s.scanTypeCount);
    final least = 24 +
        tester.getSize(find.text(title)).height +
        2 +
        tester.getSize(button).height;
    expect(natural, greaterThan(least));

    final room = least - 20;
    await pumpIn(room);
    expect(tester.takeException(), isNull, reason: 'given $room of $least');
    final strip = tester.getRect(find.byType(ScanStrip));
    final action = tester.getRect(button);
    expect(action.top >= strip.top && action.bottom <= strip.bottom, isTrue,
        reason: 'the action $action whole in the strip $strip');
    expect(action.height, greaterThanOrEqualTo(48));
    final scroll =
        find.ancestor(of: find.text(title), matching: find.byType(Scrollable));
    expect(scroll, findsOneWidget, reason: 'the title scrolls');
    final position = tester.state<ScrollableState>(scroll).position;
    expect(position.maxScrollExtent, greaterThan(0));
    final view = tester.getRect(scroll);
    expect(view.bottom, lessThanOrEqualTo(action.top));
    position.jumpTo(position.maxScrollExtent);
    await tester.pump();
    final body = tester.getRect(find.text(words.refusal(refused).body));
    expect(body.bottom, moreOrLessEquals(view.bottom),
        reason: 'the body\'s end, scrolled to, above the action');
  });

  testWidgets(
      'a hint given less height than its words take scrolls them, its '
      'scrollbar shown, as a strip\'s words do: the pill keeps to its room, '
      'its words neither cut nor drawn past it', (tester) async {
    tester.view.devicePixelRatio = 3;
    tester.view.physicalSize = phone * 3;
    addTearDown(tester.view.reset);
    // «وجّه الكاميرا إلى الملصق» at text 2.0 takes a 60 dp pill: given 40.
    await tester.pumpWidget(app(
      Scaffold(
        body: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: Align(
            alignment: Alignment.topCenter,
            child: SizedBox(
              height: 40,
              child: ScanStrip(
                  message: const HintMessage(ScanHint.aim), words: words),
            ),
          ),
        ),
      ),
      2,
    ));

    expect(tester.takeException(), isNull);
    final pill = tester.getRect(find.descendant(
        of: find.byType(ScanStrip), matching: find.byType(DecoratedBox)).first);
    expect(pill.height, lessThanOrEqualTo(40), reason: 'the pill $pill');
    final hint = find.text(S.current.scanHintAim);
    final scroll = find.ancestor(of: hint, matching: find.byType(Scrollable));
    expect(scroll, findsOneWidget, reason: 'the words scroll');
    final position = tester.state<ScrollableState>(scroll).position;
    expect(position.maxScrollExtent, greaterThan(0));
    expect(
        find.ancestor(of: hint, matching: find.byType(Scrollbar)), findsOneWidget);
    final view = tester.getRect(scroll);
    expect(view.top, greaterThanOrEqualTo(pill.top));
    expect(view.bottom, lessThanOrEqualTo(pill.bottom));
    position.jumpTo(position.maxScrollExtent);
    await tester.pump();
    expect(tester.getRect(hint).bottom, moreOrLessEquals(view.bottom),
        reason: 'the words\' end, scrolled to, in the pill $pill');
  });

  testWidgets(
      'a hint given the height its words take takes no more, and scrolls '
      'nothing', (tester) async {
    await pumpStrip(tester, const HintMessage(ScanHint.aim), textScale: 2);

    final hint = find.text(S.current.scanHintAim);
    final pill = tester.getRect(find.descendant(
        of: find.byType(ScanStrip), matching: find.byType(DecoratedBox)).first);
    expect(pill.height, moreOrLessEquals(tester.getSize(hint).height + 16));
    final scroll = find.ancestor(of: hint, matching: find.byType(Scrollable));
    for (final state in tester.stateList<ScrollableState>(scroll)) {
      expect(state.position.maxScrollExtent, 0);
    }
  });

  /// The texts under [of], each with its contrast against the colour drawn
  /// under it: the nearest Material or box that paints one, opaque.
  Map<String, double> contrastsUnder(WidgetTester tester, Finder of) {
    final contrasts = <String, double>{};
    for (final element in find
        .descendant(of: of, matching: find.byType(RichText))
        .evaluate()) {
      final paragraph = element.renderObject! as RenderParagraph;
      final colour = paragraph.text.style?.color;
      if (colour == null) continue;
      Color? under;
      element.visitAncestorElements((ancestor) {
        final widget = ancestor.widget;
        final painted = switch (widget) {
          Material(:final type, :final color)
              when type != MaterialType.transparency =>
            color,
          DecoratedBox(decoration: BoxDecoration(:final color)) => color,
          _ => null,
        };
        if (painted != null && painted.a == 1) {
          under = painted;
          return false;
        }
        return true;
      });
      if (under == null) continue;
      final text = Color.alphaBlend(colour, under!);
      final a = text.computeLuminance();
      final b = under!.computeLuminance();
      final (light, dark) = a > b ? (a, b) : (b, a);
      contrasts[paragraph.text.toPlainText()] = (light + 0.05) / (dark + 0.05);
    }
    return contrasts;
  }

  void expectReadable(Map<String, double> contrasts, String where) {
    expect(contrasts, isNotEmpty, reason: where);
    for (final MapEntry(key: text, value: contrast) in contrasts.entries) {
      expect(contrast, greaterThanOrEqualTo(4.5),
          reason: '$where: "$text" reads ${contrast.toStringAsFixed(1)}:1');
    }
  }

  for (final brightness in Brightness.values) {
    testWidgets(
        'in the ${brightness.name} theme, every text of the camera screen '
        'and of typed entry reads at 4.5:1 or more', (tester) async {
      await pumpScreen(tester, 1, brightness: brightness);
      expectReadable(contrastsUnder(tester, find.byType(AppBar)), 'app bar');
      expectReadable(contrastsUnder(tester, find.byType(ScanStrip)), 'hint');
      expectReadable(
          contrastsUnder(tester, find.byType(ScanBottomBar)), 'bottom bar');

      await hold(tester, [baleContentStrip], const Duration(seconds: 3));
      expectReadable(contrastsUnder(tester, find.byType(ScanStrip)), 'R4');

      await tester.tap(find.widgetWithText(OutlinedButton, 'كتابة الرمز'));
      await tester.pumpAndSettle();
      expectReadable(
          contrastsUnder(tester, find.byType(Scaffold).last), 'typed entry');
      expect(tester.takeException(), isNull);
    });
  }

  test('the strip names the one level a field accepts (R2a)', () {
    final bales = ScanWords(
      const ScanSettings(accepts: ['LOGISTIC_UNIT'], levelLabels: {
        'LOGISTIC_UNIT': {'ar': 'بندل'},
      }),
      'ar',
    );
    final refusal = bales.refusal(const LabelRefused(Refusal.notALabel));
    expect(refusal.title, 'ليس ملصق بندل');
    expect(refusal.body, 'المقبول في هذه الاستمارة: بندل.');
  });

  test('a level the form gives no word for reads as the app\'s word', () {
    final plain = ScanWords(ScanSettings.none, 'ar');
    expect(plain.bale, 'وحدة شحن');
    expect(plain.net, 'قطعة');
    expect(plain.refusal(const LabelRefused(Refusal.countMissing)).title,
        'لم يُقرأ عدد وحدة شحن');
    expect(ScanWords(settings, 'en').bale, 'وحدة شحن',
        reason: 'the form gives no English word; S is loaded in Arabic');
  });
}
