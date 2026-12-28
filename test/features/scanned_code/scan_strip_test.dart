import 'package:datarunmobile/core/form/element_template/scan_settings.dart';
import 'package:datarunmobile/features/scanned_code/application/scan_session.dart';
import 'package:datarunmobile/features/scanned_code/presentation/label_scanner_controller.dart';
import 'package:datarunmobile/features/scanned_code/presentation/label_scanner_view.dart';
import 'package:datarunmobile/features/scanned_code/presentation/scan_strip.dart';
import 'package:datarunmobile/features/scanned_code/presentation/scan_words.dart';
import 'package:datarunmobile/generated/l10n.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../support/app_theme.dart';
import '../../support/real_fonts.dart';
import 'support/fake_scanner_platform.dart';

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
      {double textScale = 1, StripAction? action}) async {
    tester.view.devicePixelRatio = 3;
    tester.view.physicalSize = phone * 3;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(app(
      Scaffold(
        body: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: Align(
            alignment: Alignment.topCenter,
            child: ScanStrip(message: message, words: words, action: action),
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

  testWidgets(
      'on the camera screen at text 2.0: the frame keeps 328 x 150 dp, the '
      'strip sits 8 dp under it and stays on the screen', (tester) async {
    tester.view.devicePixelRatio = 3;
    tester.view.physicalSize = phone * 3;
    addTearDown(tester.view.reset);
    var now = DateTime(2026, 12, 29, 9);
    final controller = LabelScannerController(
      settings: settings,
      onAccepted: (_) {},
      now: () => now,
    );
    await tester.pumpWidget(app(
      Scaffold(
        appBar: AppBar(title: const Text('مسح الملصق')),
        body: LabelScannerView(controller: controller, words: words),
      ),
      2,
    ));
    await settleCamera(tester);
    // The longest refusal: R2, naming both levels.
    platform().frame(['ABC-123']);
    await tester.pump();
    for (var i = 0; i < 9; i++) {
      now = now.add(const Duration(milliseconds: 250));
      platform().frame(['ABC-123']);
      await tester.pump(const Duration(milliseconds: 250));
    }
    await tester.pump();

    expect(find.text('ليس ملصق بندل أو ناموسية'), findsOneWidget);
    expect(tester.takeException(), isNull);
    final view = tester.getRect(find.byType(LabelScannerView));
    final frame = LabelScannerView.frameIn(view.size).shift(view.topLeft);
    expect(frame.size, const Size(328, 150));
    final strip = tester.getRect(find.byType(ScanStrip));
    expect(strip.top, closeTo(frame.bottom + 8, 0.5));
    expect(strip.left, 16);
    expect(strip.right, 344);
    expect(strip.bottom, lessThanOrEqualTo(view.bottom));

    await tester.pumpWidget(const SizedBox());
    controller.dispose();
  });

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
