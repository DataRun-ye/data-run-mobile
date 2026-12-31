import 'package:datarunmobile/core/form/element_template/field_template.entity.dart';
import 'package:datarunmobile/core/form/element_template/scan_settings.dart';
import 'package:datarunmobile/features/scanned_code/application/entered_code.dart';
import 'package:datarunmobile/features/scanned_code/presentation/scan_signals.dart';
import 'package:datarunmobile/features/scanned_code/presentation/typed_entry_dialog.dart';
import 'package:datarunmobile/generated/l10n.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:scanned_code/scanned_code.dart';

import '../../support/app_theme.dart';
import '../../support/real_fonts.dart';
import 'support/count_field.dart';
import 'support/itn_labels.dart';

/// Typed entry (scan-flow design 1.5) on a 360 dp phone in Arabic, right to
/// left, in real fonts and the app's theme: one box per element the label
/// prints, checked as the user types and again as a scan is checked when
/// the primary action is pressed. Every number here is invented.
void main() {
  setUpAll(() async {
    await loadRealFonts();
    await S.load(const Locale('ar'));
  });

  const phone = Size(360, 740);
  const both = ScanSettings(
    levelLabels: {
      'LOGISTIC_UNIT': {'ar': 'بندل'},
      'TRADE_ITEM': {'ar': 'ناموسية'},
    },
    gtins: [itnGtin],
    fills: ScanFills(count: 'nets'),
  );
  const baleNumber = '069733253918768274';
  final reader = ScannedCodeReader();

  late _Signals signals;
  late Future<EnteredCode?> result;

  Future<void> open(
    WidgetTester tester, {
    ScanSettings settings = both,
    TypedEntryAction action = TypedEntryAction.useCode,
    double textScale = 1,
    CodeLevel? startLevel,
    NormalizedCode? scannedBaleNumber,
    int? Function(NormalizedCode)? duplicateRow,
    FieldTemplate? count,
  }) async {
    signals = _Signals();
    tester.view.devicePixelRatio = 3;
    tester.view.physicalSize = phone * 3;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(MaterialApp(
      locale: const Locale('ar'),
      theme: withRealFonts(appTheme()),
      localizationsDelegates: const [
        S.delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      supportedLocales: S.delegate.supportedLocales,
      builder: (context, child) => MediaQuery(
        data: MediaQuery.of(context)
            .copyWith(textScaler: TextScaler.linear(textScale)),
        child: child!,
      ),
      home: Builder(
        builder: (context) => TextButton(
          onPressed: () => result = Navigator.of(context).push(
            MaterialPageRoute(
              fullscreenDialog: true,
              builder: (_) => TypedEntryDialog(
                settings: settings,
                action: action,
                startLevel: startLevel,
                scannedBaleNumber: scannedBaleNumber,
                duplicateRow: duplicateRow,
                // The field the settings' fills.count names, as the form
                // resolves it.
                countField: settings.fills.count == null
                    ? null
                    : count ?? countField(),
                signals: signals,
              ),
            ),
          ),
          child: const Text('open'),
        ),
      ),
    ));
    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();
  }

  Finder box(String label) => find.widgetWithText(TextField, label);

  Future<void> type(WidgetTester tester, String label, String text) async {
    await tester.enterText(box(label), text);
    await tester.pump();
  }

  Future<void> press(WidgetTester tester, String action) async {
    await tester.tap(find.widgetWithText(FilledButton, action));
    await tester.pumpAndSettle();
  }

  bool focused(WidgetTester tester, String label) =>
      tester.widget<TextField>(box(label)).focusNode!.hasFocus;

  testWidgets(
      'a bale typed: (00) alone, the count typed beside it, TYPED, and the '
      'accept signal', (tester) async {
    await open(tester);
    expect(find.text('كتابة الرمز'), findsOneWidget);
    expect(focused(tester, 'رقم بندل'), isTrue);

    await type(tester, 'رقم بندل', baleNumber);
    await type(tester, 'العدد', '46');
    await press(tester, 'استخدام الرمز');

    final entered = (await result)!;
    expect(entered.code.value, '(00)$baleNumber');
    expect(entered.count, 46);
    expect(entered.method, EntryMethod.typed);
    expect(signals.accepts, 1);
    expect(find.text('كتابة الرمز'), findsNothing);
    expect(signals.releases, 1, reason: 'closed, it lets go of its tones');
  });

  testWidgets(
      'the bale number counts its digits, and says at the last one whether '
      'it is right (R3t)', (tester) async {
    await open(tester);

    await type(tester, 'رقم بندل', '069733253918');
    expect(find.text('\u206612\u2069 من \u206618\u2069'), findsOneWidget);
    expect(find.text('الرقم سليم'), findsNothing);

    await type(tester, 'رقم بندل', '069733253918768275');
    expect(
        find.text('في الرقم خطأ. قارنه بالمطبوع رقمًا رقمًا.'), findsOneWidget);

    await type(tester, 'رقم بندل', baleNumber);
    expect(find.text('الرقم سليم'), findsOneWidget);
    expect(find.byIcon(Icons.check_circle), findsOneWidget);
  });

  testWidgets(
      'the primary action stays enabled: pressed with a box missing, it moves '
      'to the first problem and says it', (tester) async {
    await open(tester);

    await press(tester, 'استخدام الرمز');
    expect(find.text('هذا مطلوب.'), findsOneWidget);
    expect(focused(tester, 'رقم بندل'), isTrue);

    await type(tester, 'رقم بندل', '069733253918');
    await press(tester, 'استخدام الرمز');
    expect(find.text('ناقص: كُتب 12 من 18 رقمًا.'), findsOneWidget);

    await type(tester, 'رقم بندل', '069733253918768275');
    await press(tester, 'استخدام الرمز');
    expect(
        find.text('في الرقم خطأ. قارنه بالمطبوع رقمًا رقمًا.'), findsOneWidget);

    await type(tester, 'رقم بندل', baleNumber);
    await press(tester, 'استخدام الرمز');
    expect(find.text('اكتب العدد.'), findsOneWidget);
    expect(focused(tester, 'العدد'), isTrue);
    expect(signals.accepts, 0);
  });

  testWidgets(
      'a net typed: its elements in any box order make the sorted code; the '
      'date says the month it means', (tester) async {
    await open(tester);
    await tester.tap(find.text('ناموسية'));
    await tester.pumpAndSettle();
    expect(box('رقم بندل'), findsNothing);
    expect(focused(tester, 'رقم الصنف'), isTrue);

    await type(tester, 'رقم الصنف', itnGtin);
    expect(find.text('الرقم سليم'), findsOneWidget);
    await type(tester, 'الرقم التسلسلي', '032561AD7');
    await type(tester, 'التشغيلة', 'YE522545');
    await type(tester, 'تاريخ الإنتاج', '251200');
    expect(find.text('أي \u206612/2025\u2069'), findsOneWidget);
    await press(tester, 'استخدام الرمز');

    final entered = (await result)!;
    expect(entered.code.value, netCode);
    expect(entered.count, isNull, reason: 'a net counts 1 by its level');
    expect(entered.method, EntryMethod.typed);
  });

  testWidgets(
      'digits typed on an Arabic keyboard (Arabic-Indic, Persian) are kept as '
      '0-9 in every box', (tester) async {
    await open(tester);
    await type(tester, 'رقم بندل', '٠٦٩٧٣٣٢٥٣٩١٨٧٦٨٢٧٤');
    expect(
        tester.widget<TextField>(box('رقم بندل')).controller!.text, baleNumber);
    expect(find.text('الرقم سليم'), findsOneWidget);
    await type(tester, 'العدد', '۴٦');
    expect(tester.widget<TextField>(box('العدد')).controller!.text, '46');

    await tester.tap(find.text('ناموسية'));
    await tester.pumpAndSettle();
    await type(tester, 'رقم الصنف', '٠٦٩٧٣٣٢٥٣٩١٨٧٧');
    await type(tester, 'الرقم التسلسلي', '٠٣٢٥٦١AD7');
    await type(tester, 'التشغيلة', 'YE٥٢٢٥٤٥');
    await type(tester, 'تاريخ الإنتاج', '٢٥١٢٠٠');
    await press(tester, 'استخدام الرمز');

    expect((await result)!.code.value, netCode);
  });

  testWidgets('a date that cannot be, and one cut short', (tester) async {
    await open(tester, startLevel: CodeLevel.tradeItem);
    await type(tester, 'تاريخ الإنتاج', '251300');
    expect(find.text('تاريخ غير ممكن. قارنه بالمطبوع.'), findsOneWidget);

    await type(tester, 'رقم الصنف', itnGtin);
    await type(tester, 'الرقم التسلسلي', 'A1');
    await type(tester, 'تاريخ الإنتاج', '2512');
    await press(tester, 'استخدام الرمز');
    expect(find.text('التاريخ 6 أرقام كما هو مطبوع.'), findsOneWidget);
    expect(focused(tester, 'تاريخ الإنتاج'), isTrue);
  });

  testWidgets('another product is refused under its box (R1)', (tester) async {
    await open(tester, startLevel: CodeLevel.tradeItem);
    await type(tester, 'رقم الصنف', '06291041500213');

    expect(find.text('صنف آخر: ليس من أصناف هذه الاستمارة. ضعه جانبًا.'),
        findsOneWidget);
    await type(tester, 'الرقم التسلسلي', 'A1');
    await press(tester, 'استخدام الرمز');
    expect(find.text('كتابة الرمز'), findsOneWidget, reason: 'still open');
    expect(focused(tester, 'رقم الصنف'), isTrue);
  });

  testWidgets('a code already in the record is refused under its box (R6)',
      (tester) async {
    await open(tester,
        duplicateRow: (code) => code.identity == '(00)$baleNumber' ? 3 : null);
    await type(tester, 'رقم بندل', baleNumber);

    expect(
        find.text('مكرر: هذا الملصق مُضاف من قبل في الصف 3.'), findsOneWidget);
  });

  testWidgets(
      'a field that fills no count: a typed bale is its number alone, with '
      'no count box', (tester) async {
    await open(tester,
        settings: const ScanSettings(levelLabels: {
          'LOGISTIC_UNIT': {'ar': 'بندل'},
        }));
    expect(box('العدد'), findsNothing);

    await type(tester, 'رقم بندل', baleNumber);
    await press(tester, 'استخدام الرمز');

    final entered = (await result)!;
    expect(entered.code.value, '(00)$baleNumber');
    expect(entered.count, isNull);
  });

  testWidgets(
      'R4b\'s way out for a field that fills no count: the bale number as '
      'read, kept SCANNED, and nothing more to type', (tester) async {
    final scanned = (reader.readScan(
                const ScannedSymbol(Symbology.code128, baleNumberStrip))
            as CodeRead)
        .code;
    await open(tester,
        settings: const ScanSettings(), scannedBaleNumber: scanned);
    expect(box('العدد'), findsNothing);
    await press(tester, 'استخدام الرمز');

    final entered = (await result)!;
    expect(entered.method, EntryMethod.scanned);
    expect(entered.count, isNull);
  });

  testWidgets('the level choice shows only when the field accepts both',
      (tester) async {
    await open(tester, settings: const ScanSettings(accepts: ['TRADE_ITEM']));
    expect(find.byType(SegmentedButton<CodeLevel>), findsNothing);
    expect(box('رقم الصنف'), findsOneWidget);
  });

  testWidgets(
      'R4b\'s «كتابة العدد»: the bale number as the camera read it, the count '
      'next, and the code stays SCANNED', (tester) async {
    final scanned = (reader.readScan(
                const ScannedSymbol(Symbology.code128, baleNumberStrip))
            as CodeRead)
        .code;
    await open(tester, scannedBaleNumber: scanned);
    expect(
        tester.widget<TextField>(box('رقم بندل')).controller!.text, baleNumber);
    expect(focused(tester, 'العدد'), isTrue);

    await type(tester, 'العدد', '50');
    await press(tester, 'استخدام الرمز');

    final entered = (await result)!;
    expect(entered.method, EntryMethod.scanned);
    expect(entered.count, 50);
  });

  testWidgets(
      '«إضافة»: it closes with the code and plays no accept: the screen '
      'that adds the row plays it, once the row is added', (tester) async {
    await open(tester, action: TypedEntryAction.add);
    await type(tester, 'رقم بندل', baleNumber);
    await type(tester, 'العدد', '46');
    await press(tester, 'إضافة');

    expect((await result)!.code.value, '(00)$baleNumber');
    expect(signals.accepts, 0);
    expect(signals.releases, 1, reason: 'closed, it lets go of its tones');
  });

  testWidgets('closed with ✕, it gives nothing', (tester) async {
    await open(tester, action: TypedEntryAction.add);
    await tester.tap(find.byTooltip('إغلاق دون إضافة'));
    await tester.pumpAndSettle();
    expect(await result, isNull);
  });

  for (final action in TypedEntryAction.values) {
    for (final textScale in [1.0, 1.3, 2.0]) {
      testWidgets(
          '$action fits 360 dp at text $textScale, right to left, its boxes '
          'left to right', (tester) async {
        await open(tester, action: action, textScale: textScale);
        final primary =
            action == TypedEntryAction.add ? 'إضافة' : 'استخدام الرمز';
        expect(tester.takeException(), isNull);
        final button =
            tester.getRect(find.widgetWithText(FilledButton, primary));
        expect(button.left, greaterThanOrEqualTo(0));
        expect(button.right, lessThanOrEqualTo(phone.width));
        final title = tester.getRect(find.text('كتابة الرمز'));
        expect(title.left, greaterThanOrEqualTo(button.right),
            reason: 'right to left: the title before the action');
        // Whole, never cut with «…»: the title, and the action in the bar.
        final bar = tester.getRect(find.byType(AppBar));
        for (final words in ['كتابة الرمز', primary]) {
          final paragraph = tester.renderObject<RenderParagraph>(find
              .descendant(of: find.byType(AppBar), matching: find.text(words))
              .first);
          expect(paragraph.didExceedMaxLines, isFalse, reason: words);
          final painted = paragraph.getMaxIntrinsicWidth(double.infinity);
          expect(paragraph.size.width, greaterThanOrEqualTo(painted - 0.5),
              reason: '$words: drawn whole');
        }
        expect(button.top, greaterThanOrEqualTo(bar.top));
        expect(button.bottom, lessThanOrEqualTo(bar.bottom),
            reason: 'the action inside the bar');

        await press(tester, primary);
        expect(tester.takeException(), isNull);
        expect(find.text('هذا مطلوب.'), findsOneWidget);
        for (final label in ['رقم بندل', 'العدد']) {
          final field = tester.widget<TextField>(box(label));
          expect(field.textDirection, TextDirection.ltr, reason: label);
          expect(tester.getRect(box(label)).right,
              lessThanOrEqualTo(phone.width - 16 + 0.01));
        }
        await tester.tap(find.text('ناموسية'));
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
        for (final label in ['رقم الصنف', 'الرقم التسلسلي', 'التشغيلة']) {
          expect(box(label), findsOneWidget, reason: label);
        }
      });
    }
  }
}

class _Signals extends ScanSignals {
  int accepts = 0;
  int releases = 0;

  @override
  Future<void> release() async => releases++;

  @override
  Future<void> accepted() async => accepts++;

  @override
  Future<void> refused() async {}

  @override
  Future<void> duplicate() async {}
}
