import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:datarunmobile/app/di/injection.dart';
import 'package:datarunmobile/commons/errors_management/d_exception_reporter.dart';
import 'package:datarunmobile/core/form/ui/factories/hint_provider.dart';
import 'package:datarunmobile/core/form/ui/factories/hint_provider_impl.dart';
import 'package:datarunmobile/data/form_template_repository.dart';
import 'package:datarunmobile/database/app_database.dart';
import 'package:datarunmobile/features/form_submission/application/configure_form_completion_dialog.dart';
import 'package:datarunmobile/features/form_submission/application/element/form_element.dart';
import 'package:datarunmobile/features/form_submission/application/element/form_instance.dart';
import 'package:datarunmobile/features/form_submission/presentation/section/edit_row_screen.dart';
import 'package:datarunmobile/features/form_submission/presentation/widgets/form_completion_dialog.dart';
import 'package:datarunmobile/features/scanned_code/application/scanned_rows.dart';
import 'package:datarunmobile/features/scanned_code/presentation/continuous_scan_screen.dart';
import 'package:datarunmobile/features/scanned_code/presentation/label_scanner_controller.dart';
import 'package:datarunmobile/features/scanned_code/presentation/label_scanner_view.dart';
import 'package:datarunmobile/features/scanned_code/presentation/scan_platform.dart';
import 'package:datarunmobile/features/scanned_code/presentation/scan_signals.dart';
import 'package:datarunmobile/features/scanned_code/presentation/scan_strip.dart';
import 'package:datarunmobile/features/scanned_code/presentation/scan_totals.dart';
import 'package:datarunmobile/features/scanned_code/presentation/scanned_row_sheet.dart';
import 'package:datarunmobile/features/scanned_code/presentation/typed_entry_dialog.dart';
import 'package:datarunmobile/generated/l10n.dart';
import 'package:drift/native.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/intl.dart';
import 'package:mobile_scanner/mobile_scanner.dart';
import 'package:scanned_code/scanned_code.dart';

import '../../support/app_theme.dart';
import '../../support/pump_until.dart';
import '../../support/real_fonts.dart';
import 'support/android_text_scale.dart';
import 'support/fake_scanner_platform.dart';
import 'support/itn_labels.dart';
import 'support/receipt_form.dart';
import 'support/whole_numbers.dart';

/// The continuous scan screen (scan-flow design 2.2, C1), state by state
/// (S0-S11) and task by task (T1-T7), on the accepted receipt proposal's
/// form, the camera a fake one. Every code here is invented.
void main() {
  setUpAll(() async {
    Intl.defaultLocale = 'ar';
    await S.load(const Locale('ar'));
    await loadRealFonts();
  });
  tearDownAll(() => Intl.defaultLocale = null);
  final platform = useFakeScanner();

  late AppDatabase db;
  late DateTime now;
  late _Signals signals;

  setUp(() async {
    await appLocator.reset();
    db = AppDatabase(executor: NativeDatabase.memory(), userId: 'scan-screen');
    appLocator
      ..registerSingleton<AppDatabase>(db)
      ..registerSingleton<HintProvider>(const HintProviderImpl());
    now = DateTime(2026, 12, 29, 9);
    signals = _Signals();
  });

  tearDown(() async {
    if (appLocator.isRegistered<FormInstance>()) {
      appLocator<FormInstance>().dispose();
    }
    await db.close();
    await appLocator.reset();
  });

  String ltr(Object text) => '\u2066$text\u2069';

  /// Bale [i]'s two strips, its count [count].
  List<String> bale(int i, {int count = 50}) => [
        ']C100${sscc(i)}',
        ']C102${itnGtin}11251200' '10YE522545$gs' '37$count',
      ];

  /// An invented net serial, one per [i].
  String serialOf(int i) => '032561AD${i.toString().padLeft(2, '0')}';

  /// The SSCC of the 17 digits [body], its check digit added.
  String ssccOf(String body) {
    var sum = 0;
    for (var i = 0; i < body.length; i++) {
      final digit = int.parse(body[body.length - 1 - i]);
      sum += i.isEven ? digit * 3 : digit;
    }
    return '$body${(10 - sum % 10) % 10}';
  }

  /// A net's DataMatrix, of serial [serial].
  List<String> net(String serial) =>
      ['${gs}01${itnGtin}11251200' '10YE522545$gs' '21$serial'];

  Future<void> settle(WidgetTester tester) async {
    for (var i = 0; i < 4; i++) {
      await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 20)));
      await tester.pump();
    }
  }

  /// A frame of [symbols], then the frame clear: the label taken away.
  Future<void> show(WidgetTester tester, List<String> symbols) async {
    now = now.add(const Duration(milliseconds: 250));
    platform().frame(symbols);
    await tester.pump();
    await tester.pump();
    now = now.add(const Duration(milliseconds: 250));
    platform().frame(const []);
    await tester.pump(const Duration(milliseconds: 250));
  }

  Future<void> wait(WidgetTester tester, Duration duration) async {
    now = now.add(duration);
    await tester.pump(duration);
  }

  late ScannedRows rows;

  // The screen's window (scan-flow design 2.4): what a phone leaves the app
  // under its status and navigation bars. A test whose claim depends on
  // height says which: [small], a 360 x 640 phone's 568 dp, the short
  // case; [tall], a taller phone's; else the default, 360 x 640 whole.
  const small = Size(360, 568);
  const tall = Size(360, 780);

  /// The frame in the band (design 1.8): 328 x 150 dp, 12 dp from its
  /// top, whatever the band's height. What it holds is read.
  const frame = Rect.fromLTWH(
      16, ContinuousScanScreen.frameTop, 328, LabelScannerView.frameHeight);

  /// The band draws the frame at [at].
  PaintPattern drawsFrame(Rect at) => paints
    ..rrect(rrect: RRect.fromRectAndRadius(at, const Radius.circular(6)));

  /// The window where the room under the band keeps an accept's room, so
  /// that an accept moves nothing (design 2.4), at [scale]: the small one
  /// at text 1.0, the tall one at a larger text.
  Size keepingAccept(double scale) => scale <= 1 ? small : tall;

  /// The window where the counter keeps its place over the list at
  /// [scale]: the small one up to text 1.3, the tall one at 2.0.
  Size keepingCounter(double scale) => scale <= 1.3 ? small : tall;

  /// The record, then the scan screen opened over it from a button, as the
  /// record's «مسح الباركود» opens it; the camera started.
  Future<void> openScreen(
    WidgetTester tester, {
    List<Map<String, Object?>> stored = const [],
    int? expected,
    Map<String, String> rowFields = const {},
    FormTemplateRepository? form,
    Size screen = const Size(360, 640),
    double textScale = 1,
    TextScaler? scaler,
    ValueListenable<TextScaler>? scaling,
    bool settleTheCamera = true,
    ScannedCodeReader? reader,
    bool realFonts = false,
    Locale locale = const Locale('ar'),
    ScanSignals? playing,
    String? recordSnackBar,
  }) async {
    tester.view.devicePixelRatio = 3;
    tester.view.physicalSize = screen * 3;
    addTearDown(tester.view.reset);
    final receipt = (await tester.runAsync(() => openReceipt(db,
        form: form ?? receiptForm(rowFields: rowFields),
        rows: stored,
        expected: expected)))!;
    rows = ScannedRows.of(receipt.instance, receipt.transactions)!;
    addTearDown(rows.dispose);
    await tester.pumpWidget(MaterialApp(
      locale: locale,
      theme: realFonts ? withRealFonts(appTheme()) : appTheme(),
      localizationsDelegates: const [
        S.delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      supportedLocales: S.delegate.supportedLocales,
      builder: (context, child) {
        Widget scaled(TextScaler textScaler) => MediaQuery(
              data: MediaQuery.of(context).copyWith(textScaler: textScaler),
              child: child!,
            );
        // A text size the test changes, as the phone's settings do.
        if (scaling != null) {
          return ValueListenableBuilder(
              valueListenable: scaling,
              builder: (context, textScaler, _) => scaled(textScaler));
        }
        return scaled(scaler ?? TextScaler.linear(textScale));
      },
      home: Builder(
        builder: (context) => Scaffold(
          body: Center(
            child: TextButton(
              onPressed: () {
                // The record's own news, showing as the screen opens.
                if (recordSnackBar != null) {
                  ScaffoldMessenger.of(context).showSnackBar(SnackBar(
                    content: Text(recordSnackBar),
                    duration: const Duration(minutes: 1),
                  ));
                }
                Navigator.of(context).push(MaterialPageRoute(
                  builder: (_) => ContinuousScanScreen(
                    rows: rows,
                    signals: playing ?? signals,
                    now: () => now,
                    reader: reader,
                  ),
                ));
              },
              child: const Text('the record'),
            ),
          ),
        ),
      ),
    ));
    await tester.tap(find.text('the record'));
    await tester.pump();
    // The route's first frame is built offstage, for its heroes.
    await tester.pump(const Duration(milliseconds: 1));
    if (!settleTheCamera) return;
    await tester.pump(const Duration(milliseconds: 400));
    await settleCamera(tester);
  }

  Finder strip() => find.byType(ScanStrip);

  /// A row's headline, as the list shows it: the level's word and the
  /// tail.
  String baleHead(int i) => 'بندل ${ltr('…\u2060${sscc(i).substring(14)}')}';
  String netHead(String serial) =>
      'ناموسية ${ltr('…\u2060${serial.substring(serial.length - 5)}')}';
  Finder rowTile(String text) =>
      find.ancestor(of: find.text(text), matching: find.byType(InkWell));

  testWidgets(
      'while the screen is open it asks the phone to stay upright, and '
      'gives every orientation back when it closes', (tester) async {
    final asked = <Object?>[];
    tester.binding.defaultBinaryMessenger
        .setMockMethodCallHandler(SystemChannels.platform, (call) async {
      if (call.method == 'SystemChrome.setPreferredOrientations') {
        asked.add(call.arguments);
      }
      return null;
    });
    addTearDown(() => tester.binding.defaultBinaryMessenger
        .setMockMethodCallHandler(SystemChannels.platform, null));

    await openScreen(tester);
    expect(asked, [
      ['DeviceOrientation.portraitUp'],
    ]);

    tester.state<NavigatorState>(find.byType(Navigator)).pop();
    await tester.pumpAndSettle();
    expect(find.byType(ContinuousScanScreen), findsNothing);
    expect(asked, [
      ['DeviceOrientation.portraitUp'],
      <Object?>[],
    ]);
  });

  testWidgets(
      'S0, S1: the band says the camera is starting while the counter and '
      'the empty list are live; then the frame, the hint, one camera start',
      (tester) async {
    await openScreen(tester, settleTheCamera: false, screen: small);

    expect(find.text('جارٍ تشغيل الكاميرا…'), findsOneWidget);
    expect(find.text('لم يُضف شيء بعد.'), findsOneWidget);
    expect(find.text('الإجمالي'), findsOneWidget);
    expect(find.text('بندل'), findsOneWidget);
    expect(find.text('ناموسية'), findsOneWidget);
    expect(find.text('قراءات الباركود'), findsOneWidget,
        reason: 'the title is the repeat\'s');

    await settleCamera(tester);
    expect(find.text('جارٍ تشغيل الكاميرا…'), findsNothing);
    expect(find.text('وجّه الكاميرا إلى الملصق'), findsOneWidget);
    expect(platform().starts, 1);
    expect(find.byTooltip('الإضاءة'), findsOneWidget);
    final band = tester.getRect(find.byType(LabelScannerView));
    expect(band.height, ContinuousScanScreen.bandHeight);
    expect(find.byType(LabelScannerView), drawsFrame(frame),
        reason: 'the frame near the top');
  });

  testWidgets(
      'the band shows the middle of the camera\'s picture: a net the band '
      'crops away is not read; a bale held close, its number strip under the '
      'frame, adds its row', (tester) async {
    await openScreen(tester);
    // The band, 360 x 224 dp, shows the 1080 x 1920 picture at 3 px a dp,
    // 640 dp tall, cropped 208 dp above and below: the frame is
    // x 48..1032, y 660..1110 px of it.
    expect(tester.getSize(find.byType(LabelScannerView)),
        const Size(360, ContinuousScanScreen.bandHeight));
    ({String raw, List<Offset> corners}) at(String raw, Rect box) =>
        (raw: raw, corners: cornersOf(box));

    platform().placed([
      at(
          net(serialOf(1)).single,
          Rect.fromCenter(
              center: const Offset(540, 300), width: 120, height: 120)),
    ]);
    await tester.pump();
    await tester.pump();
    expect(rows.rows, isEmpty);

    final [number, content] = bale(1);
    platform().placed([
      at(content, const Rect.fromLTRB(0, 820, 1080, 900)),
      at(number, const Rect.fromLTRB(290, 1180, 790, 1260)),
    ]);
    await tester.pump();
    await tester.pump();
    await settle(tester);
    expect(rows.rows, hasLength(1));
    final stored = (await tester.runAsync(() => storedRows(db)))!;
    expect(stored.single['barcode'], baleWith(sscc(1)));
  });

  testWidgets(
      'T1, S3: 12 bales and 7 loose nets with no tap at all: each label adds '
      'its row at once, newest first, saved; the counter moves with them; '
      'the camera started once', (tester) async {
    await openScreen(tester, expected: 607);
    for (var i = 1; i <= 12; i++) {
      await show(tester, bale(i));
    }
    for (var i = 1; i <= 7; i++) {
      await show(tester, net(serialOf(i)));
    }
    await settle(tester);

    expect(rows.rows, hasLength(19));
    expect(platform().starts, 1);
    expect(signals.played.where((s) => s == 'accepted'), hasLength(19));
    final stored = (await tester.runAsync(() => storedRows(db)))!;
    expect(stored, hasLength(19));
    expect(stored.first,
        {'barcode': baleWith(sscc(1)), 'count': 50, 'entry_method': 'SCANNED'});
    expect(stored.last, {
      'barcode': netWith(serialOf(7)),
      'count': 1,
      'entry_method': 'SCANNED'
    });

    // The counter: 12 bales, 7 nets, 607 of 607.
    final counter =
        find.ancestor(of: find.text('الإجمالي'), matching: find.byType(Column));
    final said = [
      for (final text in find
          .descendant(of: counter.first, matching: find.byType(RichText))
          .evaluate())
        (text.widget as RichText).text.toPlainText(),
    ].join(' ').replaceAll('\u00A0', ' ');
    expect(said, contains('607 من ${ltr(607)}'));
    expect(find.text('12'), findsWidgets);
    // Newest first: the last net at the top of the list.
    final top = tester.getRect(rowTile(netHead(serialOf(7))));
    final next = tester.getRect(rowTile(netHead(serialOf(6))));
    expect(top.top, lessThan(next.top));
    expect(find.text('أُضيف: ${netHead(serialOf(7))}\u00A0·\u00A0${ltr(1)}'),
        findsOneWidget);
    expect(find.widgetWithText(TextButton, 'تراجع'), findsOneWidget);
  });

  testWidgets(
      'T7, S3: «تراجع» right after an accept removes the row in one tap, '
      'saved; the label still in view is not added again', (tester) async {
    await openScreen(tester);
    await show(tester, bale(1));
    platform().frame(bale(2));
    await tester.pump();
    await tester.pump();
    expect(rows.rows, hasLength(2));

    await tester.tap(find.widgetWithText(TextButton, 'تراجع'));
    await tester.pump();
    expect(rows.rows, hasLength(1));
    expect(find.text('وجّه الكاميرا إلى الملصق'), findsOneWidget);
    for (var i = 0; i < 4; i++) {
      now = now.add(const Duration(milliseconds: 250));
      platform().frame(bale(2));
      await tester.pump(const Duration(milliseconds: 250));
    }
    expect(rows.rows, hasLength(1), reason: 'the label just undone is held');
    await settle(tester);
    expect((await tester.runAsync(() => storedRows(db))), hasLength(1));
  });

  testWidgets(
      'S3: the accepted strip stays 5 s, or until the next event; its undo '
      'is the newest row\'s', (tester) async {
    await openScreen(tester);
    await show(tester, bale(1));
    expect(find.textContaining('أُضيف'), findsOneWidget);
    await wait(tester, const Duration(seconds: 4));
    expect(find.textContaining('أُضيف'), findsOneWidget);
    await wait(tester, const Duration(seconds: 1));
    expect(find.textContaining('أُضيف'), findsNothing);

    await show(tester, bale(2));
    await show(tester, net(serialOf(21)));
    expect(find.text('أُضيف: ${netHead(serialOf(21))}\u00A0·\u00A0${ltr(1)}'),
        findsOneWidget);
    await tester.tap(find.widgetWithText(TextButton, 'تراجع'));
    await tester.pump();
    expect([for (final row in rows.rows) rows.valueOf(row)],
        [baleWith(sscc(1)), baleWith(sscc(2))]);
  });

  testWidgets(
      'T3, S4: bale 4 scanned a second time adds nothing: the strip names '
      'its row, the list goes to it and tints it, and scanning goes on',
      (tester) async {
    await openScreen(tester, realFonts: true, screen: small, stored: [
      for (var i = 1; i <= 12; i++) receiptRow('b$i', baleWith(sscc(i)), 50),
    ]);

    await show(tester, bale(4));
    expect(rows.rows, hasLength(12));
    expect(find.text('مكرر: مُضاف من قبل في الصف 4'), findsOneWidget);
    expect(tester.getSize(strip()).height, 48,
        reason: 'one line, in the band under the frame');
    expect(signals.played, ['duplicate']);
    await tester.pump();
    await tester.pump();
    final tile = rowTile(baleHead(4));
    expect(tile, findsOneWidget);
    final list = tester.getRect(find.byType(CustomScrollView));
    final shown = tester.getRect(tile);
    expect(list.contains(shown.center), isTrue, reason: 'row 4 in view');

    await show(tester, bale(13));
    expect(rows.rows, hasLength(13), reason: 'scanning goes on');
  });

  testWidgets(
      'S4 at text 2.0 on a 360 x 640 phone, its rows taller and the counter '
      'scrolling with them: the list still goes to the row that holds the '
      'label', (tester) async {
    await openScreen(tester,
        textScale: 2,
        realFonts: true,
        screen: small,
        stored: [
          for (var i = 1; i <= 20; i++)
            receiptRow('b$i', baleWith(sscc(i)), 50),
        ]);

    await show(tester, bale(4));
    await tester.pump();
    await tester.pump();
    await tester.pump();
    final tile = rowTile(baleHead(4));
    expect(tile, findsOneWidget);
    final list = tester.getRect(find.byType(CustomScrollView));
    final shown = tester.getRect(tile);
    expect(list.contains(shown.center), isTrue,
        reason: 'row 4 in view: $shown in $list');
  });

  testWidgets(
      'T5, S5: a carton of another product is refused in the error strip; '
      'the next label is added', (tester) async {
    await openScreen(tester);
    await show(tester, [
      ']C100${sscc(1)}',
      ']C1020000000000000011251200' '10YE522545$gs' '3750'
    ]);
    await show(tester, ['${gs}0100000000000000' '21X1']);
    expect(rows.rows, isEmpty);
    expect(find.text('صنف آخر'), findsOneWidget);
    expect(signals.played.last, 'refused');

    await show(tester, net(serialOf(31)));
    expect(rows.rows, hasLength(1));
  });

  testWidgets(
      'S2: half a bale label hints to fit both barcodes; after 3 s its '
      'strip offers «كتابة العدد», which opens typed entry with the number',
      (tester) async {
    await openScreen(tester);
    platform().frame([bale(1).first]);
    await tester.pump();
    await tester.pump();
    expect(find.text('اجعل الباركودين معًا داخل الإطار'), findsOneWidget);
    for (var i = 0; i < 13; i++) {
      now = now.add(const Duration(milliseconds: 250));
      platform().frame([bale(1).first]);
      await tester.pump(const Duration(milliseconds: 250));
    }
    expect(find.widgetWithText(TextButton, 'كتابة العدد'), findsOneWidget);

    await tester.tap(find.widgetWithText(TextButton, 'كتابة العدد'));
    await tester.pumpAndSettle();
    expect(find.widgetWithText(FilledButton, 'إضافة'), findsOneWidget);
    expect(find.text(sscc(1)), findsOneWidget,
        reason: 'the bale number the camera read');
  });

  testWidgets(
      'T4, S6: a stained label typed: the camera pauses under typed entry; '
      '«إضافة» adds the row marked typed, and the camera reads again',
      (tester) async {
    await openScreen(tester);
    await tester.tap(find.widgetWithText(OutlinedButton, 'كتابة الرمز'));
    await tester.pumpAndSettle();
    expect(platform().stops, 1);

    await tester.enterText(
        find.widgetWithText(TextField, 'رقم بندل'), '069733253918768274');
    await tester.enterText(find.widgetWithText(TextField, 'العدد'), '50');
    await tester.tap(find.widgetWithText(FilledButton, 'إضافة'));
    await tester.pumpAndSettle();
    await settleCamera(tester);

    expect(rows.rows, hasLength(1));
    expect(rows.methodOf(rows.rows.single)?.stableName, 'TYPED');
    expect(
        find.text('أُضيف: بندل ${ltr('…\u20608274')}\u00A0·\u00A0${ltr(50)} '
            '· مكتوب'),
        findsOneWidget);
    expect(find.textContaining('مكتوب'), findsWidgets);
    expect(platform().starts, 2, reason: 'reading again');
    await settle(tester);
    expect((await tester.runAsync(() => storedRows(db)))!.single, {
      'barcode': '(00)069733253918768274',
      'count': 50,
      'entry_method': 'TYPED'
    });
  });

  testWidgets(
      'a stained label typed with a count of 0, which the count field '
      'refuses: its message under the count, typed entry stays open and no '
      'row is added; 50 then adds it', (tester) async {
    await openScreen(tester);
    await tester.tap(find.widgetWithText(OutlinedButton, 'كتابة الرمز'));
    await tester.pumpAndSettle();

    await tester.enterText(
        find.widgetWithText(TextField, 'رقم بندل'), '069733253918768274');
    await tester.enterText(find.widgetWithText(TextField, 'العدد'), '0');
    await tester.tap(find.widgetWithText(FilledButton, 'إضافة'));
    await tester.pumpAndSettle();

    expect(find.text('يجب أن تكون القيمة أكبر من أو تساوي 1.'),
        findsOneWidget);
    expect(find.byType(TypedEntryDialog), findsOneWidget,
        reason: 'refused, it stays open');
    expect(rows.rows, isEmpty);

    await tester.enterText(find.widgetWithText(TextField, 'العدد'), '50');
    await tester.tap(find.widgetWithText(FilledButton, 'إضافة'));
    await tester.pumpAndSettle();
    await settleCamera(tester);

    expect(find.byType(TypedEntryDialog), findsNothing);
    expect(rows.rows, hasLength(1));
    expect(rows.countOf(rows.rows.single), 50);
    expect(rows.rows.single.hasErrors, isFalse);
  });

  /// Types [text] key by key as the phone's keyboard does, into the field
  /// that has the focus: a key replaces what is selected, or goes in at the
  /// cursor. It taps nothing: a field without the focus gets nothing.
  Future<void> typeKeys(WidgetTester tester, String text) async {
    for (final key in text.split('')) {
      final focused = find.byWidgetPredicate(
          (widget) => widget is EditableText && widget.focusNode.hasFocus);
      expect(focused, findsOneWidget, reason: 'a field has the focus');
      expect(tester.testTextInput.hasAnyClients, isTrue,
          reason: 'its keyboard is open');
      final value = tester.state<EditableTextState>(focused).textEditingValue;
      final at = value.selection;
      tester.testTextInput.updateEditingValue(TextEditingValue(
        text: at.textBefore(value.text) + key + at.textAfter(value.text),
        selection: TextSelection.collapsed(offset: at.start + key.length),
      ));
      await tester.pump();
    }
  }

  testWidgets(
      'T2, S7: an opened bale\'s count in two taps and its digits: the row, '
      'the digits typed over the count, then «حفظ»; saved, and the row '
      'shows the label\'s count apart', (tester) async {
    await openScreen(tester);
    await show(tester, bale(9));
    await wait(tester, const Duration(seconds: 5));
    final headline = baleHead(9);
    var taps = 0;
    Future<void> tap(Finder target) async {
      taps++;
      await tester.tap(target);
      await tester.pumpAndSettle();
    }

    await tap(rowTile(headline));
    expect(platform().stops, 1, reason: 'the camera pauses under the sheet');
    expect(find.text('العدد الموجود'), findsOneWidget);
    expect(find.text('حذف الصف'), findsOneWidget);
    expect(find.text('التشغيلة'), findsOneWidget);
    expect(find.text('تاريخ الإنتاج'), findsOneWidget);
    await typeKeys(tester, '46');
    await tap(find.widgetWithText(FilledButton, 'حفظ'));
    await settle(tester);

    expect(taps, 2);
    expect(rows.countOf(rows.rows.single), 46);
    expect((await tester.runAsync(() => storedRows(db)))!.single['count'], 46);
    expect(find.textContaining('على الملصق: ${ltr(50)}'), findsOneWidget);
    await settleCamera(tester);
    expect(platform().starts, 2, reason: 'reading again');
  });

  // An opened bale holds fewer nets than its label says, never more: the
  // sheet refuses a count over the label's (37), 50 here, and says so under
  // the count; the label's own count it takes. Bale 9 stored opened, 46.
  testWidgets(
      'T2, S7: a count over the label\'s 50 is refused at «حفظ»: the sheet '
      'stays with the message under the count, the record keeps 46; 50 is '
      'saved', (tester) async {
    await openScreen(tester,
        stored: [receiptRow('b9', baleWith(sscc(9)), 46)]);
    await tester.tap(rowTile(baleHead(9)));
    await tester.pumpAndSettle();
    final count = find.byKey(ScannedRowSheet.countKey);

    await tester.enterText(count, '51');
    await tester.tap(find.widgetWithText(FilledButton, 'حفظ'));
    await tester.pumpAndSettle();
    await settle(tester);

    expect(find.text('العدد أكثر مما على الملصق: 50. اكتب 50 أو أقل.'),
        findsOneWidget);
    expect(find.byType(ScannedRowSheet), findsOneWidget);
    expect(rows.countOf(rows.rows.single), 46);
    expect((await tester.runAsync(() => storedRows(db)))!.single['count'], 46);

    await tester.enterText(count, '50');
    await tester.tap(find.widgetWithText(FilledButton, 'حفظ'));
    await tester.pumpAndSettle();
    await settle(tester);

    expect(find.byType(ScannedRowSheet), findsNothing);
    expect(rows.countOf(rows.rows.single), 50);
    expect((await tester.runAsync(() => storedRows(db)))!.single['count'], 50);
  });

  testWidgets(
      'the keyboard the row sheet\'s count raises leaves the screen under the '
      'sheet as it was: the band, the counter and the list keep their places',
      (tester) async {
    await openScreen(tester, screen: const Size(360, 568), stored: [
      for (var i = 1; i <= 3; i++) receiptRow('b$i', baleWith(sscc(i)), 50),
    ]);
    List<Rect> places() => [
          for (final part in [LabelScannerView, ScanCounter, CustomScrollView])
            tester.getRect(find.descendant(
                of: find.byType(ContinuousScanScreen),
                matching: find.byType(part))),
        ];

    await tester.tap(rowTile(baleHead(3)));
    await tester.pumpAndSettle();
    final before = places();
    await tester.showKeyboard(find.byType(TextField));
    tester.view.viewInsets = const FakeViewPadding(bottom: 280.0 * 3);
    await tester.pumpAndSettle();
    expect(places(), before, reason: 'band, counter, list');
    expect(tester.takeException(), isNull);
  });

  testWidgets(
      'T2, S7: a count that would delete what a rule then hides in the row '
      'asks first; «متابعة التعديل» keeps the count it had, nothing saved',
      (tester) async {
    await openScreen(tester,
        form: receiptForm(partsShownWhen: '#{count} == 50'),
        stored: [
          {
            ...receiptRow('b1', baleWith(sscc(1)), 50),
            'parts': [
              {'_id': 'p1', 'part': 'a strap'},
            ],
          },
        ]);
    await tester.tap(rowTile(baleHead(1)));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), '46');
    await tester.tap(find.widgetWithText(FilledButton, 'حفظ'));
    await tester.pumpAndSettle();
    await settle(tester);

    final question = find.byKey(const ValueKey('hidden-content-save'));
    expect(question, findsOneWidget);
    expect(
        find.descendant(of: question, matching: find.textContaining('القطع')),
        findsWidgets);
    await tester.tap(find.byKey(const ValueKey('hidden-content-keep-editing')));
    await tester.pumpAndSettle();
    await settle(tester);

    expect(question, findsNothing);
    expect(rows.countOf(rows.rows.single), 50);
    final stored = (await tester.runAsync(() => storedRows(db)))!.single;
    expect(stored['count'], 50);
    expect(stored['parts'], hasLength(1));
  });

  testWidgets(
      'S7, T7: «حذف الصف» removes the row, with a snackbar whose «تراجع» '
      'puts it back at its place', (tester) async {
    await openScreen(tester, stored: [
      receiptRow('b1', baleWith(sscc(1)), 50),
      receiptRow('b2', baleWith(sscc(2)), 50),
      receiptRow('b3', baleWith(sscc(3)), 50),
    ]);
    final headline = baleHead(2);
    await tester.tap(rowTile(headline));
    await tester.pumpAndSettle();
    await tester.tap(find.text('حذف الصف'));
    await tester.pumpAndSettle();
    await settle(tester);

    expect(rows.rows, hasLength(2));
    expect(find.text('حُذف $headline'), findsOneWidget);
    expect((await tester.runAsync(() => storedRows(db))), hasLength(2));
    await tester.tap(find.widgetWithText(SnackBarAction, 'تراجع'));
    await tester.pumpAndSettle();
    await settle(tester);
    expect(rows.numberOf(rows.rows[1]), 2);
    expect(rows.valueOf(rows.rows[1]), baleWith(sscc(2)));
    expect((await tester.runAsync(() => storedRows(db))), hasLength(3));
  });

  /// The row editor's text field of the row's pallet.
  Finder palletBox() => find.ancestor(
      of: find.textContaining('الحقل pallet'), matching: find.byType(TextField));

  /// The row numbered [row] in the screen's list.
  Finder rowNumber(int row) => find.descendant(
      of: find.byType(CustomScrollView), matching: find.text('$row'));

  /// The review's path to one bale in two rows (R6): bale 1's row (pallet
  /// p1) deleted on its sheet, bale 1 typed into bale 2's row in the row
  /// editor (pallet p2) and saved, then «تراجع». Row 1 is bale 1's, put
  /// back; row 2 holds bale 1 typed; both saved.
  Future<void> holdBaleOneTwice(WidgetTester tester) async {
    await openScreen(tester, rowFields: {
      'pallet': 'Text'
    }, stored: [
      {...receiptRow('b1', baleWith(sscc(1)), 50), 'pallet': 'p1'},
      receiptRow('b2', baleWith(sscc(2)), 50),
    ]);
    await tester.tap(rowTile(baleHead(1)));
    await tester.pumpAndSettle();
    await tester.tap(find.text('حذف الصف'));
    await tester.pumpAndSettle();
    await tester.runAsync(() => rows.saved);
    expect(rows.rows, hasLength(1));

    // Bale 2's row needs its pallet: it opens in the row editor, where
    // bale 1 is typed, which no row holds now.
    await tester.tap(find.textContaining('ناقص: الحقل pallet'));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(TextButton, 'كتابة الرمز'));
    await tester.pumpAndSettle();
    final boxes = find.descendant(
        of: find.byType(TypedEntryDialog), matching: find.byType(TextField));
    await tester.enterText(boxes.at(0), sscc(1));
    await tester.enterText(boxes.at(1), '50');
    await tester.tap(find.widgetWithText(FilledButton, 'استخدام الرمز'));
    await tester.pumpAndSettle();
    expect(find.byType(TypedEntryDialog), findsNothing);
    await tester.enterText(palletBox(), 'p2');
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip(S.current.saveAndClose));
    await pumpUntil(
        tester,
        () => find.byType(EditRowScreen).evaluate().isEmpty,
        'the row editor saved and closed');
    await tester.pumpAndSettle();

    await tester.tap(find.widgetWithText(SnackBarAction, 'تراجع'));
    await tester.pumpAndSettle();
    await tester.runAsync(() => rows.saved);
  }

  /// R6's message in a row's editor, [other] the row that holds its bale.
  String duplicateIn(int other) =>
      'هذا الملصق مُضاف أيضًا في الصف $other. امسح الملصق الصحيح، أو احذف '
      'الصف.';

  testWidgets(
      'R6, the undo of a delete: bale 1\'s row deleted, bale 1 typed into '
      'row 2 in the row editor, then «تراجع»: both rows say they have '
      'errors, each names the other in the row editor, and the record is '
      'not offered as final', (tester) async {
    await holdBaleOneTwice(tester);

    expect([for (final row in rows.rows) rows.codeOf(row)!.identity],
        ['(00)${sscc(1)}', '(00)${sscc(1)}']);
    expect(find.textContaining('يحوي أخطاء'), findsNWidgets(2));
    final gate = const ConfigureFormCompletionDialog()(rows.form.formSection);
    expect(gate.mainButton.action, FormBottomDialogActionType.CheckFields);

    for (final (row, other) in [(1, 2), (2, 1)]) {
      final number = find.descendant(
          of: find.byType(CustomScrollView), matching: find.text('$row'));
      expect(number, findsOneWidget);
      await tester.tap(number);
      await tester.pumpAndSettle();
      expect(find.byType(EditRowScreen), findsOneWidget);
      expect(find.text(duplicateIn(other)), findsOneWidget);
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(find.byType(EditRowScreen), findsNothing);
    }
  });

  /// The pallet of each row of the record as stored.
  Future<List<Object?>> storedPallets(WidgetTester tester) async => [
        for (final row in await tester.runAsync(() => storedRows(db)) ?? [])
          row['pallet'],
      ];

  /// The row editor's question before its «حذف الصف» takes an edit not
  /// saved, which «تراجع» would not put back.
  Finder deleteUnsavedQuestion() => find.descendant(
      of: find.byType(AlertDialog),
      matching: find.text('هل تريد حذف الصف دون حفظ التغييرات؟'));

  /// Row 2 of [holdBaleOneTwice] open in the row editor, its pallet edited
  /// to p9 and not saved, then «حذف الصف»: the question, over the editor.
  Future<void> deleteRowTwoEdited(WidgetTester tester) async {
    await holdBaleOneTwice(tester);
    await tester.tap(rowNumber(2));
    await tester.pumpAndSettle();
    expect(find.text(duplicateIn(1)), findsOneWidget);
    await tester.enterText(palletBox(), 'p9');
    await tester.pumpAndSettle();
    await tester.tap(find.text('حذف الصف'));
    await tester.pumpAndSettle();
    expect(
        find.descendant(
            of: find.byType(AlertDialog),
            matching: find.text('تغييرات غير محفوظة')),
        findsOneWidget);
    expect(deleteUnsavedQuestion(), findsOneWidget);
    expect(find.byType(EditRowScreen), findsOneWidget,
        reason: 'it asks over the editor');
  }

  testWidgets(
      'R6\'s remedy, an edit not saved: the row editor\'s «حذف الصف» asks '
      'first; «متابعة التعديل» leaves the editor as it was, the edit in it, '
      'and nothing deleted', (tester) async {
    await deleteRowTwoEdited(tester);
    expect(find.widgetWithText(TextButton, 'إلغاء'), findsNothing,
        reason: 'a question about an edit not saved stays with «متابعة '
            'التعديل», as back\'s does');
    await tester.tap(find.widgetWithText(TextButton, 'متابعة التعديل'));
    await tester.pumpAndSettle();

    expect(find.byType(AlertDialog), findsNothing);
    expect(find.byType(EditRowScreen), findsOneWidget);
    expect(find.descendant(of: palletBox(), matching: find.text('p9')),
        findsOneWidget);
    expect(find.text(duplicateIn(1)), findsOneWidget);
    expect(rows.rows, hasLength(2));
    expect(rows.rows[1].element('pallet').value, 'p9');
    expect(await storedPallets(tester), ['p1', 'p2']);
  });

  testWidgets(
      'R6\'s remedy where it is named, an edit not saved: «حذف الصف», then '
      '«حذف» in its question, takes row 2 away, its edit with it, and both '
      'rows clear; «تراجع» puts it back as the record held it, R6 with it',
      (tester) async {
    await deleteRowTwoEdited(tester);
    await tester.tap(find.widgetWithText(ElevatedButton, 'حذف'));
    await tester.pumpAndSettle();
    await tester.runAsync(() => rows.saved);

    expect(find.byType(AlertDialog), findsNothing);
    expect(find.byType(EditRowScreen), findsNothing);
    expect([for (final row in rows.rows) rows.valueOf(row)],
        [baleWith(sscc(1))]);
    expect(find.textContaining('يحوي أخطاء'), findsNothing);
    expect(
        const ConfigureFormCompletionDialog()(rows.form.formSection)
            .mainButton
            .action,
        FormBottomDialogActionType.MarkAsFinal);
    expect(await tester.runAsync(() => storedRows(db)), [
      {
        'barcode': baleWith(sscc(1)),
        'count': 50,
        'entry_method': 'SCANNED',
        'pallet': 'p1',
      },
    ]);
    expect(find.textContaining('حُذف '), findsOneWidget);

    await tester.tap(find.widgetWithText(SnackBarAction, 'تراجع'));
    await tester.pumpAndSettle();
    await tester.runAsync(() => rows.saved);

    expect([for (final row in rows.rows) rows.codeOf(row)!.identity],
        ['(00)${sscc(1)}', '(00)${sscc(1)}']);
    expect(await storedPallets(tester), ['p1', 'p2'],
        reason: 'put back as the record held it: the edit went with the yes '
            'its question asked for');
    expect(find.textContaining('يحوي أخطاء'), findsNWidgets(2));
  });

  testWidgets(
      'R6\'s remedy, nothing changed: the row editor\'s «حذف الصف» asks '
      'nothing, as the sheet\'s does (S7); the row goes at once, and '
      '«تراجع» puts back all that went', (tester) async {
    await holdBaleOneTwice(tester);
    await tester.tap(rowNumber(2));
    await tester.pumpAndSettle();
    expect(find.text(duplicateIn(1)), findsOneWidget);
    await tester.tap(find.text('حذف الصف'));
    await tester.pumpAndSettle();
    await tester.runAsync(() => rows.saved);

    expect(find.byType(AlertDialog), findsNothing);
    expect(find.byType(EditRowScreen), findsNothing);
    expect([for (final row in rows.rows) rows.valueOf(row)],
        [baleWith(sscc(1))]);
    expect(await storedPallets(tester), ['p1']);
    expect(find.textContaining('حُذف '), findsOneWidget);

    await tester.tap(find.widgetWithText(SnackBarAction, 'تراجع'));
    await tester.pumpAndSettle();
    await tester.runAsync(() => rows.saved);

    expect(rows.rows, hasLength(2));
    expect(await storedPallets(tester), ['p1', 'p2']);
  });

  testWidgets(
      'back from the row editor with an edit not saved asks too: «متابعة '
      'التعديل» keeps the edit open; «خروج دون حفظ» closes it, the row as '
      'the record holds it, nothing deleted', (tester) async {
    await holdBaleOneTwice(tester);
    await tester.tap(rowNumber(2));
    await tester.pumpAndSettle();
    await tester.enterText(palletBox(), 'p9');
    await tester.pumpAndSettle();
    final question = find.descendant(
        of: find.byType(AlertDialog),
        matching: find.text(S.current.unsavedChangesWarning));

    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(question, findsOneWidget);
    expect(find.byType(EditRowScreen), findsOneWidget);
    await tester.tap(find.widgetWithText(TextButton, S.current.keepEditing));
    await tester.pumpAndSettle();
    expect(find.byType(EditRowScreen), findsOneWidget);
    expect(find.descendant(of: palletBox(), matching: find.text('p9')),
        findsOneWidget);

    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(TextButton, S.current.discard));
    await tester.pumpAndSettle();
    await tester.runAsync(() => rows.saved);

    expect(find.byType(EditRowScreen), findsNothing);
    expect(rows.rows, hasLength(2));
    expect(rows.rows[1].element('pallet').value, 'p2');
    expect(await storedPallets(tester), ['p1', 'p2']);
  });

  /// The question a way out asks before it drops input not applied, the
  /// row editor's (#55): «تغييرات غير محفوظة», «هل تريد الخروج دون حفظ؟»,
  /// «متابعة التعديل» · «خروج دون حفظ».
  Finder leaveQuestion() => find.descendant(
      of: find.byType(AlertDialog),
      matching: find.text('هل تريد الخروج دون حفظ؟'));
  Finder keepEditing() => find.widgetWithText(TextButton, 'متابعة التعديل');
  Finder leaveUnsaved() => find.widgetWithText(TextButton, 'خروج دون حفظ');

  /// The count in the row sheet's box.
  String countTyped(WidgetTester tester) => tester
      .widget<TextField>(find.byKey(ScannedRowSheet.countKey))
      .controller!
      .text;

  /// The record's count of its one row, in memory and as stored.
  Future<(int?, Object?)> countHeld(WidgetTester tester) async {
    await tester.runAsync(() => rows.saved);
    return (
      rows.countOf(rows.rows.single),
      (await tester.runAsync(() => storedRows(db)))!.single['count'],
    );
  }

  // Every way out of a bale's sheet (S7). On the 360 x 640 window at text
  // 1.0 without a keyboard its details do not overflow, so that a drag on
  // them drags the sheet, as a drag on its handle does. The screen reader's
  // tap is TalkBack's double tap on the handle's node, «رفض».
  final sheetWays = <String, Future<void> Function(WidgetTester)>{
    '«إغلاق»': (tester) => tester.tap(find.byTooltip('إغلاق')),
    'back': (tester) => tester.binding.handlePopRoute(),
    'a tap on the scrim': (tester) async {
      // Once a double tap's time has passed since it opened (S7).
      await tester.pump(kDoubleTapTimeout);
      await tester.tapAt(const Offset(180, 20));
    },
    'Escape': (tester) => tester.sendKeyEvent(LogicalKeyboardKey.escape),
    'a drag down on its handle': (tester) => tester.flingFrom(
        tester.getRect(find.byType(BottomSheet)).topCenter +
            const Offset(0, 24),
        const Offset(0, 300),
        1000),
    'a drag down on its details': (tester) =>
        tester.fling(find.text('التشغيلة'), const Offset(0, 300), 1000),
    'a screen reader\'s tap on its handle': (tester) async =>
        tester.semantics.tap(find.semantics.byLabel('رفض')),
  };

  for (final MapEntry(key: way, value: leave) in sheetWays.entries) {
    testWidgets(
        'S7, $way: with nothing changed the sheet closes at once; with 46 '
        'typed over the record\'s 50 it asks first, «متابعة التعديل» keeps '
        '46 in the box, and «خروج دون حفظ» closes it, the record\'s 50 kept',
        (tester) async {
      // A screen reader's nodes, for the way that takes one.
      final semantics = tester.ensureSemantics();
      await openScreen(tester, stored: [
        receiptRow('b1', baleWith(sscc(1)), 50),
      ]);
      final sheet = find.byType(ScannedRowSheet);
      Future<void> open() async {
        await tester.tap(rowTile(baleHead(1)));
        await tester.pumpAndSettle();
        expect(sheet, findsOneWidget);
      }

      await open();
      await leave(tester);
      await tester.pumpAndSettle();
      expect(find.byType(AlertDialog), findsNothing,
          reason: 'nothing changed: no question');
      expect(sheet, findsNothing, reason: 'nothing changed: closed at once');
      await settleCamera(tester);

      await open();
      final up = tester.getRect(find.byType(BottomSheet));
      await tester.enterText(find.byKey(ScannedRowSheet.countKey), '46');
      await tester.pump();
      await leave(tester);
      await tester.pumpAndSettle();
      expect(leaveQuestion(), findsOneWidget);
      expect(
          find.descendant(
              of: find.byType(AlertDialog),
              matching: find.text('تغييرات غير محفوظة')),
          findsOneWidget);
      expect(sheet, findsOneWidget, reason: 'it asks over the sheet');
      expect(tester.getRect(find.byType(BottomSheet)), up,
          reason: 'the sheet whole in view under the question');

      await tester.tap(keepEditing());
      await tester.pumpAndSettle();
      expect(find.byType(AlertDialog), findsNothing);
      expect(sheet, findsOneWidget);
      expect(tester.getRect(find.byType(BottomSheet)), up);
      expect(countTyped(tester), '46');
      expect(await countHeld(tester), (50, 50), reason: 'nothing saved');

      await leave(tester);
      await tester.pumpAndSettle();
      expect(leaveQuestion(), findsOneWidget);
      await tester.tap(leaveUnsaved());
      await tester.pumpAndSettle();
      expect(find.byType(AlertDialog), findsNothing);
      expect(sheet, findsNothing);
      expect(await countHeld(tester), (50, 50));
      await settleCamera(tester);
      expect(tester.takeException(), isNull);
      semantics.dispose();
    });
  }

  testWidgets(
      'S7: the count cleared from the box is a change too: back asks; '
      '«خروج دون حفظ» leaves the record\'s 50', (tester) async {
    await openScreen(tester, stored: [
      receiptRow('b1', baleWith(sscc(1)), 50),
    ]);
    await tester.tap(rowTile(baleHead(1)));
    await tester.pumpAndSettle();
    await tester.enterText(find.byKey(ScannedRowSheet.countKey), '');
    await tester.pump();
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(leaveQuestion(), findsOneWidget);
    await tester.tap(leaveUnsaved());
    await tester.pumpAndSettle();
    expect(find.byType(ScannedRowSheet), findsNothing);
    expect(await countHeld(tester), (50, 50));
  });

  testWidgets(
      'S7, T7: «حذف الصف» with nothing changed takes the row at once; with '
      '46 typed over the record\'s 50 it asks first: «متابعة التعديل» keeps '
      'the row and 46 in the box; «حذف» takes the row, and «تراجع» puts it '
      'back with 50', (tester) async {
    await openScreen(tester, stored: [
      receiptRow('b1', baleWith(sscc(1)), 50),
    ]);
    final sheet = find.byType(ScannedRowSheet);
    final undo = find.widgetWithText(SnackBarAction, 'تراجع');
    final question = find.descendant(
        of: find.byType(AlertDialog),
        matching: find.text('هل تريد حذف الصف دون حفظ التغييرات؟'));

    await tester.tap(rowTile(baleHead(1)));
    await tester.pumpAndSettle();
    await tester.tap(find.text('حذف الصف'));
    await tester.pumpAndSettle();
    await tester.runAsync(() => rows.saved);
    expect(find.byType(AlertDialog), findsNothing);
    expect(sheet, findsNothing);
    expect(rows.rows, isEmpty);
    await tester.tap(undo);
    await tester.pumpAndSettle();
    await settleCamera(tester);
    expect(await countHeld(tester), (50, 50));

    await tester.tap(rowTile(baleHead(1)));
    await tester.pumpAndSettle();
    await tester.enterText(find.byKey(ScannedRowSheet.countKey), '46');
    await tester.pump();
    await tester.tap(find.text('حذف الصف'));
    await tester.pumpAndSettle();
    expect(question, findsOneWidget);
    expect(
        find.descendant(
            of: find.byType(AlertDialog),
            matching: find.text('تغييرات غير محفوظة')),
        findsOneWidget);
    expect(sheet, findsOneWidget, reason: 'it asks over the sheet');

    await tester.tap(keepEditing());
    await tester.pumpAndSettle();
    expect(find.byType(AlertDialog), findsNothing);
    expect(sheet, findsOneWidget);
    expect(countTyped(tester), '46');
    expect(await countHeld(tester), (50, 50));

    await tester.tap(find.text('حذف الصف'));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(ElevatedButton, 'حذف'));
    await tester.pumpAndSettle();
    await tester.runAsync(() => rows.saved);
    expect(sheet, findsNothing);
    expect(rows.rows, isEmpty);
    expect(await tester.runAsync(() => storedRows(db)), isEmpty);
    await tester.tap(undo);
    await tester.pumpAndSettle();
    expect(await countHeld(tester), (50, 50),
        reason: 'put back as the record held it: 46 went with the yes');
  });

  testWidgets(
      'at text 2.0 on 360 dp, the question over the row sheet is whole: its '
      'title, its body and both answers in the window', (tester) async {
    await openScreen(tester, textScale: 2, realFonts: true, stored: [
      receiptRow('b1', baleWith(sscc(1)), 50),
    ]);
    await tester.tap(rowTile(baleHead(1)));
    await tester.pumpAndSettle();
    await tester.enterText(find.byKey(ScannedRowSheet.countKey), '46');
    await tester.pump();
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    expect(leaveQuestion(), findsOneWidget);
    final window = Offset.zero & const Size(360, 640);
    for (final part in [
      find.text('تغييرات غير محفوظة'),
      leaveQuestion(),
      keepEditing(),
      leaveUnsaved(),
    ]) {
      final rect = tester.getRect(part);
      expect(window.contains(rect.topLeft) && window.contains(rect.bottomRight),
          isTrue,
          reason: '$part at $rect');
    }
    await tester.tap(keepEditing());
    await tester.pumpAndSettle();
    expect(countTyped(tester), '46');
  });

  // Typed entry's ways out (S6): ✕ and back. Its full-screen dialog has no
  // scrim and no drag.
  final typedWays = <String, Future<void> Function(WidgetTester)>{
    '✕': (tester) => tester.tap(find.byTooltip('إغلاق دون إضافة')),
    'back': (tester) => tester.binding.handlePopRoute(),
  };

  /// Typed entry's box labelled [label].
  Finder typedBox(String label) => find.descendant(
      of: find.byType(TypedEntryDialog),
      matching: find.widgetWithText(TextField, label));
  String boxText(WidgetTester tester, String label) =>
      tester.widget<TextField>(typedBox(label)).controller!.text;

  for (final MapEntry(key: way, value: leave) in typedWays.entries) {
    testWidgets(
        'S6, $way: with nothing typed typed entry closes at once; with a '
        'bale and its count typed it asks first, «متابعة التعديل» keeps '
        'both, and «خروج دون حفظ» closes it, no row added', (tester) async {
      await openScreen(tester);
      final dialog = find.byType(TypedEntryDialog);
      Future<void> open() async {
        await tester.tap(find.widgetWithText(OutlinedButton, 'كتابة الرمز'));
        await tester.pumpAndSettle();
        expect(dialog, findsOneWidget);
      }

      await open();
      await leave(tester);
      await tester.pumpAndSettle();
      expect(find.byType(AlertDialog), findsNothing,
          reason: 'nothing typed: no question');
      expect(dialog, findsNothing, reason: 'nothing typed: closed at once');
      await settleCamera(tester);

      await open();
      await tester.enterText(typedBox('رقم بندل'), '069733253918768274');
      await tester.enterText(typedBox('العدد'), '46');
      await tester.pump();
      await leave(tester);
      await tester.pumpAndSettle();
      expect(leaveQuestion(), findsOneWidget);
      expect(dialog, findsOneWidget, reason: 'it asks over typed entry');

      await tester.tap(keepEditing());
      await tester.pumpAndSettle();
      expect(find.byType(AlertDialog), findsNothing);
      expect(dialog, findsOneWidget);
      expect(boxText(tester, 'رقم بندل'), '069733253918768274');
      expect(boxText(tester, 'العدد'), '46');
      expect(rows.rows, isEmpty);

      await leave(tester);
      await tester.pumpAndSettle();
      await tester.tap(leaveUnsaved());
      await tester.pumpAndSettle();
      expect(find.byType(AlertDialog), findsNothing);
      expect(dialog, findsNothing);
      await settleCamera(tester);
      expect(rows.rows, isEmpty);
      expect(await tester.runAsync(() => storedRows(db)), isEmpty);
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets(
      'R4b\'s «كتابة العدد»: typed entry opens with the bale number the '
      'camera read, and ✕ closes it at once; with the count typed, ✕ asks '
      'first', (tester) async {
    await openScreen(tester);
    final dialog = find.byType(TypedEntryDialog);
    Future<void> halfLabel() async {
      for (var i = 0; i < 13; i++) {
        now = now.add(const Duration(milliseconds: 250));
        platform().frame([bale(1).first]);
        await tester.pump(const Duration(milliseconds: 250));
      }
      await tester.tap(find.widgetWithText(TextButton, 'كتابة العدد'));
      await tester.pumpAndSettle();
      expect(boxText(tester, 'رقم بندل'), sscc(1));
    }

    await halfLabel();
    await tester.tap(find.byTooltip('إغلاق دون إضافة'));
    await tester.pumpAndSettle();
    expect(find.byType(AlertDialog), findsNothing);
    expect(dialog, findsNothing);
    await settleCamera(tester);

    await halfLabel();
    await tester.enterText(typedBox('العدد'), '46');
    await tester.pump();
    await tester.tap(find.byTooltip('إغلاق دون إضافة'));
    await tester.pumpAndSettle();
    expect(leaveQuestion(), findsOneWidget);
    await tester.tap(leaveUnsaved());
    await tester.pumpAndSettle();
    expect(dialog, findsNothing);
    expect(rows.rows, isEmpty);
  });

  testWidgets(
      'S7: a row deleted\'s «تراجع» stays until it is taken or dismissed, '
      'however long: a minute on, the camera resting, it is there; the next '
      'label accepted takes it away; a second delete\'s goes with a swipe',
      (tester) async {
    await openScreen(tester, stored: [
      for (var i = 1; i <= 3; i++) receiptRow('b$i', baleWith(sscc(i)), 50),
    ]);
    Future<void> delete(int bale) async {
      await tester.tap(rowTile(baleHead(bale)));
      await tester.pumpAndSettle();
      await tester.tap(find.text('حذف الصف'));
      await tester.pumpAndSettle();
    }

    final undo = find.widgetWithText(SnackBarAction, 'تراجع');
    await delete(3);
    await settleCamera(tester); // it paused under the row's sheet
    await wait(tester, const Duration(minutes: 1));
    await tester.pumpAndSettle();
    expect(find.text('متابعة المسح'), findsOneWidget, reason: 'resting (S8)');
    expect(undo, findsOneWidget);

    await tester.tap(find.text('متابعة المسح'));
    await settleCamera(tester);
    expect(undo, findsOneWidget);
    await show(tester, bale(4));
    await tester.pumpAndSettle();
    expect(rows.rows, hasLength(3));
    expect(undo, findsNothing);
    expect(find.text('حُذف ${baleHead(3)}'), findsNothing);

    await delete(2);
    expect(undo, findsOneWidget);
    await tester.fling(find.byType(SnackBar), const Offset(0, 300), 1000);
    await tester.pumpAndSettle();
    expect(undo, findsNothing);
    await settle(tester);
    expect([for (final row in rows.rows) rows.valueOf(row)],
        [baleWith(sscc(1)), baleWith(sscc(4))]);
  });

  for (final leave in ['«إنهاء»', 'back']) {
    testWidgets(
        'S7: a row deleted, then $leave: its snackbar goes with the screen, '
        'and leaves no «تراجع» on the record that would do nothing; the '
        'record\'s own snackbar stays the record\'s', (tester) async {
      const news = 'the record\'s news';
      await openScreen(tester, recordSnackBar: news, stored: [
        for (var i = 1; i <= 3; i++) receiptRow('b$i', baleWith(sscc(i)), 50),
      ]);
      await tester.tap(rowTile(baleHead(3)));
      await tester.pumpAndSettle();
      await tester.tap(find.text('حذف الصف'));
      await tester.pumpAndSettle();
      expect(find.widgetWithText(SnackBarAction, 'تراجع'), findsOneWidget);
      expect(find.text('حُذف ${baleHead(3)}'), findsOneWidget);

      if (leave == 'back') {
        await tester.binding.handlePopRoute();
      } else {
        await tester.tap(find.widgetWithText(FilledButton, 'إنهاء'));
      }
      await tester.pump();
      await settle(tester);
      await tester.pumpAndSettle();
      expect(find.byType(ContinuousScanScreen), findsNothing);
      expect(find.text('the record'), findsOneWidget);
      expect(find.text('حُذف ${baleHead(3)}'), findsNothing);
      expect(find.widgetWithText(SnackBarAction, 'تراجع'), findsNothing);
      expect(find.text(news), findsOneWidget);
    });
  }

  testWidgets(
      'S8: 30 s without a read, the camera rests: the band dims and offers '
      '«متابعة المسح»; a tap in the band reads again', (tester) async {
    await openScreen(tester);
    await wait(tester, const Duration(seconds: 30));
    await tester.pump(const Duration(milliseconds: 250));
    expect(find.text('المسح متوقف لتوفير البطارية.'), findsOneWidget);
    expect(find.text('متابعة المسح'), findsOneWidget);
    expect(platform().stops, 1);
    expect(strip(), findsNothing);

    await tester.tapAt(tester.getRect(find.byType(LabelScannerView)).topLeft +
        const Offset(30, 30));
    await settleCamera(tester);
    expect(find.text('المسح متوقف لتوفير البطارية.'), findsNothing);
    expect(platform().starts, 2);
  });

  /// Opens the screen in [locale], its words in that language.
  Future<void> openIn(WidgetTester tester, Locale locale,
      {required double textScale,
      TextScaler? scaler,
      ValueListenable<TextScaler>? scaling,
      int? expected,
      Size screen = const Size(360, 640),
      List<Map<String, Object?>> stored = const []}) async {
    if (locale.languageCode != 'ar') {
      Intl.defaultLocale = locale.languageCode;
      addTearDown(() async {
        Intl.defaultLocale = 'ar';
        await S.load(const Locale('ar'));
      });
    }
    await openScreen(tester,
        textScale: textScale,
        scaler: scaler,
        scaling: scaling,
        realFonts: true,
        locale: locale,
        expected: expected,
        screen: screen,
        stored: stored);
  }

  /// The paragraphs [of] holds.
  List<RenderParagraph> paragraphsOf(WidgetTester tester, Finder of) => [
        for (final text in find
            .descendant(of: of, matching: find.byType(RichText))
            .evaluate())
          text.renderObject! as RenderParagraph,
      ];

  for (final locale in const [Locale('ar'), Locale('en')]) {
    for (final scale in [1.0, 1.3, 2.0]) {
      testWidgets(
          'in ${locale.languageCode} at text $scale on a 360 dp phone, the '
          'accepted strip parts no number and no tail, for a bale of 1, 50, '
          '1000 or 12345 and a net: a line breaks before «·» at most, never '
          'after it', (tester) async {
        await openIn(tester, locale, textScale: scale, expected: 607, stored: [
          for (var i = 1; i <= 3; i++) receiptRow('b$i', baleWith(sscc(i)), 50),
        ]);

        final accepts = {
          for (final (index, count) in const [1, 50, 1000, 12345].indexed)
            'a bale of $count': bale(4 + index, count: count),
          'a net': net(serialOf(7)),
        };
        for (final MapEntry(key: what, value: symbols) in accepts.entries) {
          await show(tester, symbols);
          expect(
              find.descendant(of: strip(), matching: find.byIcon(Icons.check)),
              findsOneWidget,
              reason: '$what accepted');
          for (final paragraph in paragraphsOf(tester, strip())) {
            expect(partedIn(paragraph), isEmpty,
                reason: '$what: «${paragraph.text.toPlainText()}»');
          }
        }
        expect(tester.takeException(), isNull);
      });

      testWidgets(
          'in ${locale.languageCode} at text $scale on a 360 dp phone, the '
          'accepted strip keeps a code\'s tail and its count on one line '
          'wherever together they fit it, for a bale of 1, 50 or 1000 and a '
          'net', (tester) async {
        await openIn(tester, locale, textScale: scale, expected: 607, stored: [
          for (var i = 1; i <= 3; i++) receiptRow('b$i', baleWith(sscc(i)), 50),
        ]);
        final title = Theme.of(tester.element(strip())).textTheme.titleSmall!;
        // The tail, its «·» and its count, as the strip's words hold them.
        final unit = RegExp(
            '\u2066…\u2060[^\u2069]+\u2069[ \u00A0]·\u00A0\u2066\\d+\u2069');

        final accepts = {
          for (final (index, count) in const [1, 50, 1000].indexed)
            'a bale of $count': bale(4 + index, count: count),
          'a net': net(serialOf(7)),
        };
        for (final MapEntry(key: what, value: symbols) in accepts.entries) {
          await show(tester, symbols);
          final paragraph = paragraphsOf(tester, strip()).singleWhere(
              (paragraph) => unit.hasMatch(paragraph.text.toPlainText()));
          final words = paragraph.text.toPlainText();
          final match = unit.firstMatch(words)!;
          // The unit as one word, at the strip's text, against its line;
          // 1 dp for a rounding, as WholeWordsText leaves.
          final alone = TextPainter(
            text: TextSpan(
                text: match[0]!.replaceAll(' ', '\u00A0'), style: title),
            textDirection: Directionality.of(tester.element(strip())),
            textScaler: TextScaler.linear(scale),
          )..layout();
          final width = alone.width;
          alone.dispose();
          final line = paragraph.constraints.maxWidth;
          final fits = width <= line - 1;
          final lines = {
            for (final box in paragraph.getBoxesForSelection(
                TextSelection(baseOffset: match.start, extentOffset: match.end),
                boxHeightStyle: ui.BoxHeightStyle.max))
              box.top.round(),
          };
          // Wider than its line, it breaks before «·», never drawn
          // smaller as one word.
          expect(lines, hasLength(fits ? 1 : 2),
              reason: '$what: «${match[0]}», $width wide, in the line of '
                  '$line: «$words»');
        }
        expect(tester.takeException(), isNull);
      });

      for (final expected in const [607, 20000]) {
        testWidgets(
            'in ${locale.languageCode} at text $scale on a 360 dp phone of '
            '${keepingAccept(scale).height.toInt()} dp, the counter of '
            '$expected keeps its height as the total grows to 9, 10, 100, '
            '1000 and 10000: the accept that brings it there moves nothing',
            (tester) async {
          await openIn(tester, locale,
              textScale: scale,
              expected: expected,
              screen: keepingAccept(scale),
              stored: [receiptRow('b1', baleWith(sscc(1)), 8)]);
          final counter = find.byType(ScanCounter);
          (Rect, double) places() => (
                tester.getRect(counter),
                tester.getRect(find.byType(CustomScrollView)).top
              );
          final heights = <int, double>{};
          var nets = 0;
          for (final total in const [9, 10, 100, 1000, 10000]) {
            // The bale opened and counted, so that the next net brings the
            // total to $total.
            var saved = false;
            rows
                .setCount(rows.rows.first, total - 1 - nets)
                .then((done) => saved = done);
            await settle(tester);
            expect(saved, isTrue, reason: 'the bale counted for $total');
            await tester.pump(ContinuousScanScreen.roomMoves);
            final before = places();
            heights[total - 1] = before.$1.height;

            now = now.add(const Duration(milliseconds: 250));
            platform().frame(net(serialOf(++nets)));
            await tester.pump();
            await tester.pump();
            expect(rows.totals.counted, total);
            for (var frame = 0; frame < 20; frame++) {
              expect(places(), before,
                  reason: 'the accept that brings $total, frame $frame');
              await tester.pump(const Duration(milliseconds: 16));
            }
            now = now.add(const Duration(milliseconds: 250));
            platform().frame(const []);
            await tester.pump(const Duration(milliseconds: 250));
            heights[total] = places().$1.height;
          }
          expect(heights.values.toSet(), hasLength(1),
              reason: 'the counter\'s height by its total: $heights');
          expect(tester.takeException(), isNull);
        });
      }

      for (final (total, expected) in const [(1301, 607), (12345, 20000)]) {
        testWidgets(
            'in ${locale.languageCode} at text $scale on a 360 dp phone, '
            '${keepingCounter(scale).height.round()} dp high, the counter of '
            '$total of $expected parts no number: each on one line, in its '
            'tile; one drawn smaller keeps its line\'s height',
            (tester) async {
          await openIn(tester, locale,
              textScale: scale,
              expected: expected,
              screen: keepingCounter(scale),
              stored: [
                for (var i = 1; i <= 3; i++)
                  receiptRow('b$i', baleWith(sscc(i)), 50),
                receiptRow('n1', netWith(serialOf(1)), 1),
              ]);
          final counter = find.byType(ScanCounter);

          // A bale that brings the total from 151 to $total.
          await show(tester, bale(4, count: total - 151));
          await tester.pump(ContinuousScanScreen.roomMoves);
          final tiles = tester.getRect(counter);
          // The tiles' numbers each head a line of one height, the counter
          // as high as with numbers that fit.
          final lines = {
            for (final paragraph in paragraphsOf(tester, counter))
              if (RegExp(r'^\d+').firstMatch(paragraph.text.toPlainText())
                  case final number?)
                paragraph
                    .getBoxesForSelection(
                        TextSelection(baseOffset: 0, extentOffset: number.end),
                        boxHeightStyle: ui.BoxHeightStyle.max)
                    .first
                    .toRect()
                    .height
                    .toStringAsFixed(1),
          };
          expect(lines, hasLength(1), reason: 'the numbers\' lines: $lines');
          final words = [
            for (final paragraph in paragraphsOf(tester, counter))
              paragraph.text.toPlainText(),
          ];
          expect(words, contains(contains('$total')), reason: '$words');
          for (final paragraph in paragraphsOf(tester, counter)) {
            final words = paragraph.text.toPlainText();
            expect(partedIn(paragraph), isEmpty, reason: '«$words»');
            final box = paragraph.localToGlobal(Offset.zero) & paragraph.size;
            expect(tiles.contains(box.topLeft), isTrue,
                reason: '«$words» at $box, in the counter $tiles');
            expect(tiles.contains(box.bottomRight - const Offset(1, 1)), isTrue,
                reason: '«$words» at $box, in the counter $tiles');
          }
          expect(tester.takeException(), isNull);
        });
      }

      // The longest tails design 1.7 allows: two bales' numbers alike to
      // their last 16 digits (their check digits leave no closer pair),
      // and two nets' serials alike to their last 19 characters, the
      // most (21) holds.
      final longest = {
        'a bale\'s 17 digits': [
          for (final (id, body) in const [
            ('b1', '00697332539000004'),
            ('b2', '17697332539000004'),
          ])
            receiptRow(id, baleWith(ssccOf(body)), 50),
        ],
        'a net\'s 20 characters': [
          for (final (id, serial) in const [
            ('n1', 'AMWMW0325610AD071234'),
            ('n2', 'BMWMW0325610AD071234'),
          ])
            receiptRow(id, netWith(serial), 1),
        ],
      };
      for (final MapEntry(key: what, value: pair) in longest.entries) {
        testWidgets(
            'in ${locale.languageCode} at text $scale on a 360 dp phone, a '
            'row\'s headline never breaks inside its code\'s tail, for $what: '
            'a tail wider than its line is drawn smaller; the level\'s word '
            'as it is', (tester) async {
          await openIn(tester, locale, textScale: scale, stored: pair);

          final list = tester.state<ScrollableState>(find.descendant(
              of: find.byType(CustomScrollView),
              matching: find.byType(Scrollable)));
          // Newest first: the second row, then the first, scrolled to.
          for (final row in pair.reversed) {
            final code = row['barcode']! as String;
            // A bale's number but its first digit; a net's whole serial.
            final tail = code.startsWith('(00)')
                ? '…\u2060${code.substring(5, 22)}'
                : code.substring(code.indexOf('(21)') + 4);
            final shown = ltr(tail);
            RenderParagraph? shownIn() =>
                paragraphsOf(tester, find.byType(CustomScrollView))
                    .where((paragraph) =>
                        paragraph.text.toPlainText().contains(shown))
                    .singleOrNull;
            if (shownIn() == null) {
              list.position.jumpTo(list.position.maxScrollExtent);
              await tester.pump();
            }
            final headline =
                shownIn() ?? (throw TestFailure('no row reads $tail'));
            final words = headline.text.toPlainText();
            final at = words.indexOf(shown);
            final boxes = headline.getBoxesForSelection(
                TextSelection(baseOffset: at, extentOffset: at + shown.length),
                boxHeightStyle: ui.BoxHeightStyle.max);
            final line = headline.constraints.maxWidth;
            expect({for (final box in boxes) box.top.round()}, hasLength(1),
                reason: '«$words»: $boxes in $line');
            expect(
                boxes.every((box) => box.left > -0.5 && box.right < line + 0.5),
                isTrue,
                reason: '«$words»: $boxes in $line');
            // Each text's size, as its spans inherit it.
            final sizes = <(String, double?)>[];
            void walk(InlineSpan span, double? size) {
              final own = span.style?.fontSize ?? size;
              if (span case TextSpan(:final text, :final children)) {
                if (text != null) sizes.add((text, own));
                for (final child in children ?? const <InlineSpan>[]) {
                  walk(child, own);
                }
              }
            }

            walk(headline.text, null);
            final level = words.substring(0, words.indexOf(' '));
            final drawn = {
              for (final (text, size) in sizes)
                if (text.contains(level)) size,
            };
            expect(drawn, {16}, reason: '«$level» in $sizes');
          }
          expect(tester.takeException(), isNull);
        });
      }
    }
  }

  for (final scale in [1.0, 1.3, 2.0]) {
    testWidgets(
        'at text $scale on a 360 dp phone, a row of a value that is no code '
        '(a raw scan an app up to 6.1.x stored) shows it at the headline\'s '
        'size, wrapping where its line ends: it has no words to keep whole, '
        'so it is never drawn smaller', (tester) async {
      // A Code 128 strip with its symbology's prefix, a net's DataMatrix
      // with its separators, and 20 digits of no code.
      const values = [baleNumberStrip, netSymbol, '00069733253900000418'];
      await openScreen(tester, textScale: scale, realFonts: true, stored: [
        for (final (index, value) in values.indexed)
          receiptRow('r$index', value, 50),
      ]);
      final size = Theme.of(tester.element(find.byType(CustomScrollView)))
          .textTheme
          .titleMedium!
          .fontSize;
      final list = tester.state<ScrollableState>(find.descendant(
          of: find.byType(CustomScrollView),
          matching: find.byType(Scrollable)));

      for (final value in values) {
        // As CodeTexts shows a value as stored: its separators as marks.
        final shown = value.replaceAll(gs, '\u241D');
        RenderParagraph? shownIn() => paragraphsOf(
                tester, find.byType(CustomScrollView))
            .where((paragraph) => paragraph.text.toPlainText().contains(shown))
            .singleOrNull;
        // Newest first: scrolled to it, at a large text.
        for (var at = 0.0;
            shownIn() == null && at < list.position.maxScrollExtent;
            at += 40) {
          list.position.jumpTo(at + 40);
          await tester.pump();
        }
        final headline =
            shownIn() ?? (throw TestFailure('no row reads $shown'));
        final sizes = <(String, double?)>[];
        void walk(InlineSpan span, double? inherited) {
          final own = span.style?.fontSize ?? inherited;
          if (span case TextSpan(:final text, :final children)) {
            if (text != null) sizes.add((text, own));
            for (final child in children ?? const <InlineSpan>[]) {
              walk(child, own);
            }
          }
        }

        walk(headline.text, null);
        expect(sizes.map((size) => size.$2).toSet(), {size},
            reason: '«$shown» in $sizes');
        expect(headline.size.width,
            lessThanOrEqualTo(headline.constraints.maxWidth + 0.5),
            reason: '«$shown» within its line');
        expect(headline.didExceedMaxLines, isFalse, reason: '«$shown» whole');
        list.position.jumpTo(0);
        await tester.pump();
      }
      expect(tester.takeException(), isNull);
    });
  }

  for (final scale in [1.0, 1.3, 2.0]) {
    final large = scale > 1.3;
    testWidgets(
        'at text $scale on a 360 dp phone of '
        '${keepingCounter(scale).height.toInt()} dp, each strip leaves '
        '${large ? 'the counter\'s numbers' : 'the whole counter'} in view: '
        'an accept, a duplicate, a refusal, a label half read', (tester) async {
      await openScreen(tester,
          textScale: scale,
          realFonts: true,
          screen: keepingCounter(scale),
          stored: [
            for (var i = 1; i <= 3; i++)
              receiptRow('b$i', baleWith(sscc(i)), 50),
          ]);
      final band = tester.getRect(find.byType(LabelScannerView));
      final counter = find.byType(ScanCounter);
      final bar = tester.getRect(find.widgetWithText(FilledButton, 'إنهاء'));

      // Once the counter has made the strip's room: while it moves, the
      // strip shows as the room opens (the test after this one).
      Future<void> check(String what) async {
        await tester.pump();
        await tester.pump(ContinuousScanScreen.roomMoves);
        expect(strip(), findsOneWidget, reason: what);
        final shown = tester.getRect(strip());
        final whole = tester.getRect(counter);
        // The counter's numbers: its texts holding a digit.
        final numbers = [
          for (final text in find
              .descendant(of: counter, matching: find.byType(RichText))
              .evaluate())
            if (RegExp(r'\d')
                .hasMatch((text.widget as RichText).text.toPlainText()))
              tester.getRect(find.byWidget(text.widget)).top,
        ];
        final limit = large ? numbers.reduce(math.min) : whole.top;
        expect(shown.bottom, lessThanOrEqualTo(limit),
            reason: '$what: the strip $shown, the counter $whole');
        expect(shown.top, greaterThanOrEqualTo(band.top),
            reason: '$what: in the band');
        expect(whole.bottom, lessThanOrEqualTo(bar.top),
            reason: '$what: the counter $whole in view');
        expect(tester.takeException(), isNull, reason: what);
      }

      await show(tester, net(serialOf(7)));
      await check('accepted');
      await show(tester, bale(2));
      await check('duplicate');
      await show(tester, ['${gs}0100000000000000' '21X1']);
      await check('another product');
      for (var i = 0; i < 13; i++) {
        now = now.add(const Duration(milliseconds: 250));
        platform().frame([bale(5).first]);
        await tester.pump(const Duration(milliseconds: 250));
      }
      expect(find.widgetWithText(TextButton, 'كتابة العدد'), findsOneWidget);
      await check('a bale\'s count not read');
    });
  }

  group('the counter and the list under the strip (design 2.4)', () {
    /// Where the counter and the list stand.
    (double, double) places(WidgetTester tester) => (
          tester.getRect(find.byType(ScanCounter)).top,
          tester.getRect(find.byType(CustomScrollView)).top,
        );

    /// A frame of [symbols], read, then the frame clear.
    Future<void> read(WidgetTester tester, List<String> symbols) async {
      now = now.add(const Duration(milliseconds: 250));
      platform().frame(symbols);
      await tester.pump();
      await tester.pump();
      now = now.add(const Duration(milliseconds: 250));
      platform().frame(const []);
    }

    /// Whether the strip, as it shows, takes a tap at [point].
    bool stripAt(WidgetTester tester, Offset point) {
      final strip = tester.renderObject(find.byType(ScanStrip));
      return tester
          .hitTestOnBinding(point)
          .path
          .any((entry) => identical(entry.target, strip));
    }

    for (final scale in [1.0, 1.3, 2.0]) {
      testWidgets(
          'at text $scale on a 360 dp phone of '
          '${keepingAccept(scale).height.toInt()} dp, an accept moves neither '
          'the counter nor the list, from its first frame to its last',
          (tester) async {
        await openScreen(tester,
            textScale: scale,
            realFonts: true,
            screen: keepingAccept(scale),
            stored: [
              for (var i = 1; i <= 3; i++)
                receiptRow('b$i', baleWith(sscc(i)), 50),
            ]);
        final before = places(tester);

        Future<void> frames(String what) async {
          for (var frame = 0; frame < 20; frame++) {
            expect(places(tester), before, reason: '$what, frame $frame');
            await tester.pump(const Duration(milliseconds: 16));
          }
        }

        await read(tester, bale(4));
        expect(find.textContaining('أُضيف'), findsOneWidget);
        await frames('a bale accepted');
        await read(tester, net(serialOf(7)));
        expect(find.textContaining('أُضيف'), findsOneWidget);
        await frames('a net accepted');
        await wait(tester, const Duration(seconds: 5));
        expect(find.textContaining('أُضيف'), findsNothing);
        await frames('the accept gone');
        expect(tester.takeException(), isNull);
      });
    }

    for (final locale in const [Locale('ar'), Locale('en')]) {
      for (final scale in [1.0, 1.3, 2.0]) {
        testWidgets(
            'in ${locale.languageCode} at text $scale on a 360 x 640 phone '
            '(568 dp), the accept of a bale of 1, 50 or 1000, or of 1000 '
            'typed, overflows nothing: its words whole in the strip, scrolled '
            'where it has less room than they take; its undo in view',
            (tester) async {
          if (locale.languageCode != 'ar') {
            Intl.defaultLocale = locale.languageCode;
            addTearDown(() async {
              Intl.defaultLocale = 'ar';
              await S.load(const Locale('ar'));
            });
          }
          // The receipt expects its nets: the counter says of how many.
          await openScreen(tester,
              textScale: scale,
              realFonts: true,
              locale: locale,
              expected: 607,
              screen: small,
              stored: [
                for (var i = 1; i <= 3; i++)
                  receiptRow('b$i', baleWith(sscc(i)), 50),
              ]);
          final screen = tester.getRect(find.byType(ContinuousScanScreen));
          final undo = S.current.undo;

          // The accept [what] of [count], as the strip shows it; its title
          // scrolled where it has less room than it takes ([scrolled]).
          Future<void> check(String what, int count,
              {bool scrolled = false}) async {
            expect(tester.takeException(), isNull, reason: what);
            final shown = tester.getRect(strip());
            final words = [
              for (final text in find
                  .descendant(of: strip(), matching: find.byType(RichText))
                  .evaluate())
                tester
                    .renderObject<RenderParagraph>(find.byWidget(text.widget)),
            ];
            expect(
                words.map((paragraph) => paragraph.text.toPlainText()),
                contains(contains('$count')),
                reason: '$what: the strip says it');
            for (final paragraph in words) {
              final text = paragraph.text.toPlainText();
              Rect at() =>
                  paragraph.localToGlobal(Offset.zero) & paragraph.size;
              expect(paragraph.didExceedMaxLines, isFalse,
                  reason: '$what: «$text» cut');
              // Its start, then its end, scrolled to it if it scrolls.
              final scrolls = tester.stateList<ScrollableState>(find.ancestor(
                  of: find.byElementPredicate(
                      (element) => element.renderObject == paragraph),
                  matching: find.byType(Scrollable)));
              final position = scrolls.isEmpty ? null : scrolls.first.position;
              if (scrolled && text.contains('$count')) {
                expect(position?.maxScrollExtent, greaterThan(0),
                    reason: '$what: «$text», ${paragraph.size}, scrolls');
              }
              expect(at().top, greaterThanOrEqualTo(shown.top),
                  reason: '$what: «$text» at ${at()}, over the strip $shown');
              expect(at().left >= shown.left && at().right <= shown.right,
                  isTrue,
                  reason: '$what: «$text» at ${at()}, beside the strip $shown');
              position?.jumpTo(position.maxScrollExtent);
              await tester.pump();
              expect(at().bottom, lessThanOrEqualTo(shown.bottom),
                  reason: '$what: «$text» at ${at()}, under the strip $shown');
              position?.jumpTo(0);
              await tester.pump();
            }
            final button = tester.getRect(find.descendant(
                of: strip(), matching: find.widgetWithText(TextButton, undo)));
            expect(
                screen.contains(button.topLeft) &&
                    screen.contains(button.bottomRight - const Offset(1, 1)),
                isTrue,
                reason: '$what: its undo at $button');
          }

          for (final (index, count) in const [1, 50, 1000].indexed) {
            await read(tester, bale(4 + index, count: count));
            await tester.pump();
            await tester.pump(ContinuousScanScreen.roomMoves);
            await check('a bale of $count', count);
          }

          // Typed, a bale of 1000 adds «· Typed» to its words: in en at
          // text 2.0 four lines, more than the strip's room, so that its
          // title alone scrolls.
          final s = S.current;
          await tester
              .tap(find.widgetWithText(OutlinedButton, s.scanTypeCode));
          await tester.pumpAndSettle();
          final level = locale.languageCode == 'ar' ? 'بندل' : 'Bale';
          await tester.enterText(
              find.widgetWithText(TextField, s.scanBaleNumber(level)),
              sscc(7));
          await tester.enterText(
              find.widgetWithText(TextField, s.scanCount), '1000');
          await tester.tap(find.widgetWithText(FilledButton, s.scanAdd));
          await tester.pumpAndSettle();
          await settleCamera(tester);
          await check('a typed bale of 1000', 1000,
              scrolled: locale.languageCode == 'en' && scale == 2.0);
        });
      }
    }

    testWidgets(
        'a strip taller than the band\'s foot moves the counter and the list '
        'down in about 200 ms, and back the same way; the strip shows as '
        'they make room, over none of the counter', (tester) async {
      await openScreen(tester, realFonts: true, screen: small, stored: [
        for (var i = 1; i <= 3; i++) receiptRow('b$i', baleWith(sscc(i)), 50),
      ]);
      final (counterAt, listAt) = places(tester);

      Future<List<double>> move(String what) async {
        final tops = <double>[];
        for (var frame = 0; frame < 20; frame++) {
          final (counter, list) = places(tester);
          tops.add(counter);
          expect(list - counter, listAt - counterAt,
              reason: '$what, frame $frame: the list goes with the counter');
          final edge = Offset(180, counter + 1);
          expect(stripAt(tester, edge), isFalse,
              reason: '$what, frame $frame: the strip over the counter');
          await tester.pump(const Duration(milliseconds: 16));
        }
        return tops;
      }

      // Another product: a title, two lines of body and its action.
      await read(tester, ['${gs}0100000000000000' '21X1']);
      final down = await move('another product');
      final pushed = places(tester).$1;
      expect(pushed, greaterThan(counterAt + 10));
      expect(down.first, counterAt, reason: 'no jump: $down');
      expect(down, orderedEquals([...down]..sort()), reason: 'down: $down');
      final midway = down.indexWhere((top) => top > (counterAt + pushed) / 2);
      expect(midway, inInclusiveRange(2, 8),
          reason: 'half the way at 32-128 ms: $down');
      expect(down.indexOf(pushed), inInclusiveRange(10, 16),
          reason: 'there at 160-256 ms: $down');

      // An accept of one line: back.
      await read(tester, bale(4));
      final up = await move('accepted');
      expect(up.first, pushed, reason: 'no jump: $up');
      expect(up, orderedEquals([...up]..sort((a, b) => b.compareTo(a))),
          reason: 'up: $up');
      expect(up.last, counterAt);
      expect(up.indexOf(counterAt), inInclusiveRange(10, 16),
          reason: 'there at 160-256 ms: $up');
      expect(tester.takeException(), isNull);
    });

    // Bale [i]'s stored code and its two strips, of a batch «0»: a row of
    // one headline line and one supporting line at any text size, as the
    // row the list keeps room for. An ITN label's batch, «YE522545», takes
    // two supporting lines in English at text 2.0.
    String oneLineBale(int i) =>
        '(00)${sscc(i)}(02)$itnGtin(10)0(11)251200(37)50';
    List<String> oneLineStrips(int i) =>
        [']C100${sscc(i)}', ']C102${itnGtin}11251200' '100$gs' '3750'];

    // The list keeps room for a row, so that the rows stay in reach on a
    // small phone at a large text (WCAG 1.4.4, 1.4.10): the accept's room
    // gives way first, then the band, down to the frame and the hint under
    // it; past that, the counter scrolls with the rows, first in the list.
    for (final locale in const [Locale('ar'), Locale('en')]) {
      for (final (name, scaler, inList) in const [
        ('text 1.0', TextScaler.noScaling, false),
        ('text 1.3', TextScaler.linear(1.3), false),
        ('text 2.0', TextScaler.linear(2), true),
        ('Android 14\'s 200 %', Android14At200(), true),
      ]) {
        testWidgets(
            'in ${locale.languageCode} at $name on a 360 x 640 phone (568 '
            'dp), a row stands whole in the list: under the counter '
            '${inList ? 'where' : 'as here, where'} the room holds both, '
            '${inList ? 'and as here, ' : ''}past the counter, first in the '
            'list, where it does not; the row an accept adds is in view; the '
            'band keeps its height, the frame its place', (tester) async {
          await openIn(tester, locale,
              textScale: 1,
              scaler: scaler,
              expected: 607,
              screen: small,
              stored: [
                for (var i = 1; i <= 3; i++)
                  receiptRow('b$i', oneLineBale(i), 50),
              ]);
          expect(tester.takeException(), isNull);
          expect(tester.getSize(find.byType(LabelScannerView)).height,
              ContinuousScanScreen.bandHeight);
          expect(find.byType(LabelScannerView), drawsFrame(frame));
          final list = find.byType(CustomScrollView);
          final counter =
              find.descendant(of: list, matching: find.byType(ScanCounter));
          expect(counter, inList ? findsOneWidget : findsNothing);
          final position = tester
              .state<ScrollableState>(
                  find.descendant(of: list, matching: find.byType(Scrollable)))
              .position;
          final level = locale.languageCode == 'ar' ? 'بندل' : 'Bale';
          String head(int i) =>
              '$level ${ltr('…\u2060${sscc(i).substring(14)}')}';
          (Rect, Rect) shown(int i) =>
              (tester.getRect(rowTile(head(i))), tester.getRect(list));

          // The newest row, past the counter where it comes first.
          if (inList) {
            position.jumpTo(tester.getSize(counter).height);
            await tester.pump();
          }
          final (newest, view) = shown(3);
          expect(view.top <= newest.top && newest.bottom <= view.bottom, isTrue,
              reason: 'the newest row $newest in the list $view');
          position.jumpTo(0);
          await tester.pump();

          // Where the accept's room gave way, the accept moves the list by
          // what it gave; its row, the newest, the first in view.
          await show(tester, oneLineStrips(4));
          await tester.pump(ContinuousScanScreen.roomMoves);
          final (added, under) = shown(4);
          if (inList) {
            expect(under.top <= added.top && added.bottom <= under.bottom,
                isTrue,
                reason: 'the row added $added in the list $under');
          } else {
            expect(added.top, under.top,
                reason: 'the row added $added, first in the list $under');
          }
          expect(tester.takeException(), isNull);
        });
      }
    }

    // The list's row holds under each strip as it does while the hint
    // shows: a strip's words scroll where the room under the band is less
    // than they take, as they do where it ends.
    for (final window in [small, const Size(360, 640)]) {
      for (final locale in const [Locale('ar'), Locale('en')]) {
        for (final (name, scaler) in const [
          ('text 1.0', TextScaler.noScaling),
          ('text 1.3', TextScaler.linear(1.3)),
          ('text 2.0', TextScaler.linear(2)),
          ('Android 14\'s 200 %', Android14At200()),
        ]) {
          testWidgets(
              'in ${locale.languageCode} at $name on a ${window.height.toInt()} '
              'dp window, the list keeps room for a row under each strip: an '
              'accept, a duplicate, a refusal, a count not read; the row an '
              'accept or a duplicate brings into view whole in it',
              (tester) async {
            await openIn(tester, locale,
                textScale: 1,
                scaler: scaler,
                expected: 607,
                screen: window,
                stored: [
                  for (var i = 1; i <= 3; i++)
                    receiptRow('b$i', oneLineBale(i), 50),
                ]);
            final level = locale.languageCode == 'ar' ? 'بندل' : 'Bale';
            String head(int i) =>
                '$level ${ltr('…\u2060${sscc(i).substring(14)}')}';
            // A row, as the list shows one: the newest, past the counter
            // where it comes first.
            final row = tester
                .getSize(find.ancestor(
                    of: find.text(head(3), skipOffstage: false),
                    matching: find.byType(InkWell, skipOffstage: false)))
                .height;
            final list = find.byType(CustomScrollView);

            Future<void> check(String what, {int? shows}) async {
              await tester.pump();
              await tester.pump(ContinuousScanScreen.roomMoves);
              await tester.pump();
              expect(strip(), findsOneWidget, reason: what);
              final under = tester.getRect(list);
              expect(under.height, greaterThanOrEqualTo(row - 0.01),
                  reason: '$what: the list $under, a row $row');
              if (shows != null) {
                final shown = tester.getRect(rowTile(head(shows)));
                expect(
                    shown.top >= under.top - 0.01 &&
                        shown.bottom <= under.bottom + 0.01,
                    isTrue,
                    reason: '$what: the row $shown in the list $under');
              }
              expect(tester.takeException(), isNull, reason: what);
            }

            await show(tester, oneLineStrips(4));
            await check('accepted', shows: 4);
            await show(tester, oneLineStrips(3));
            await check('a duplicate', shows: 3);
            await show(tester, ['${gs}0100000000000000' '21X1']);
            await check('another product');
            for (var i = 0; i < 13; i++) {
              now = now.add(const Duration(milliseconds: 250));
              platform().frame([bale(5).first]);
              await tester.pump(const Duration(milliseconds: 250));
            }
            expect(find.widgetWithText(TextButton, S.current.scanTypeCount),
                findsOneWidget);
            await check('a bale\'s count not read');
          });
        }
      }
    }

    /// [duration] on, the strip gone, then the room under the band at rest:
    /// frame by frame, until the room, the list's rect and where the list
    /// stands are unchanged two frames running. Not at rest within a
    /// second's frames, the test fails.
    Future<void> hintAtRest(WidgetTester tester, Duration duration) async {
      await wait(tester, duration);
      final list = find.byType(CustomScrollView);
      final counter = find.byType(ScanCounter);
      // The room: from the band's foot to the counter where it stands over
      // the list, else to the list.
      (double, Rect, double) shown() {
        final band = tester.getRect(find.byType(LabelScannerView)).bottom;
        final view = tester.getRect(list);
        final over = counter.evaluate().isNotEmpty &&
            find.descendant(of: list, matching: counter).evaluate().isEmpty;
        final position = tester
            .state<ScrollableState>(
                find.descendant(of: list, matching: find.byType(Scrollable)))
            .position;
        return (
          (over ? tester.getRect(counter).top : view.top) - band,
          view,
          position.pixels,
        );
      }

      var last = shown();
      for (var frame = 1, still = 0; still < 2; frame++) {
        if (frame > 60) {
          fail('the room under the band and the list not at rest after 60 '
              'frames: $last');
        }
        await tester.pump(const Duration(milliseconds: 16));
        final next = shown();
        still = next == last ? still + 1 : 0;
        last = next;
      }
    }

    /// What shows of the strip, or of the hint: its rect, cut where the
    /// room under the band clips it while the room opens.
    Rect shownOf(WidgetTester tester) {
      final whole = tester.getRect(strip());
      final clip = tester.renderObject<RenderClipRect>(
          find.ancestor(of: strip(), matching: find.byType(ClipRect)).first);
      final bottom = clip.localToGlobal(Offset.zero).dy +
          clip.clipper!.getClip(clip.size).bottom;
      return Rect.fromLTRB(
          whole.left, whole.top, whole.right, math.min(whole.bottom, bottom));
    }

    /// The row headed [head], whole in the list, top and bottom, and no
    /// strip nor hint over any of it: [what] at that moment.
    void expectWholeInView(WidgetTester tester, String head, String what) {
      final list = tester.getRect(find.byType(CustomScrollView));
      final row = tester.getRect(rowTile(head));
      final shown = shownOf(tester);
      expect(row.top, greaterThanOrEqualTo(list.top - 0.01),
          reason: '$what: the row $row, its top in the list $list');
      expect(row.bottom, lessThanOrEqualTo(list.bottom + 0.01),
          reason: '$what: the row $row, its bottom in the list $list');
      expect(shown.bottom <= row.top + 0.01 || shown.top >= row.bottom - 0.01,
          isTrue,
          reason: '$what: the strip $shown over the row $row');
    }

    // What the person sees of the list, and the waits that poll for it:
    // the tests below check the rows' rects on the screen and TalkBack's
    // nodes, and wait for a condition, frame by frame, never for a count
    // of frames.

    /// The rect on the screen of [element]'s render box.
    Rect rectOf(Element element) {
      final box = element.renderObject! as RenderBox;
      return box.localToGlobal(Offset.zero) & box.size;
    }

    /// The list's rect, then the rects of what it shows: the counter where
    /// it is in the list, and the rows.
    List<Rect> seen(WidgetTester tester) {
      final list = find.byType(CustomScrollView);
      return [
        tester.getRect(list),
        for (final part in [ScanCounter, InkWell])
          for (final shown in find
              .descendant(of: list, matching: find.byType(part))
              .evaluate())
            rectOf(shown),
      ];
    }

    /// Frames of 16 ms, the screen's clock with them, until the list rests:
    /// nothing of it moved since the frame before, and no frame to come.
    /// [each] is checked every frame. Not at rest within 300 frames, the
    /// test fails, saying [what].
    Future<void> untilStill(WidgetTester tester, String what,
        {void Function(int frame)? each}) async {
      var last = seen(tester);
      for (var frame = 1;; frame++) {
        await wait(tester, const Duration(milliseconds: 16));
        each?.call(frame);
        final next = seen(tester);
        final moved = next.length != last.length ||
            [for (var i = 0; i < next.length; i++) next[i] != last[i]]
                .contains(true);
        if (!moved && !tester.binding.hasScheduledFrame) return;
        if (frame >= 300) fail('$what: the list not at rest in 300 frames');
        last = next;
      }
    }

    /// Steps of 100 ms, the screen's clock with them, until the strip has
    /// given way to the hint; then until the list rests. No hint within
    /// 10 s, the test fails, saying [what].
    Future<void> untilHint(WidgetTester tester, String what) async {
      final hint = find.descendant(
          of: strip(), matching: find.text(S.current.scanHintAim));
      for (var step = 1; hint.evaluate().isEmpty; step++) {
        if (step > 100) fail('$what: no hint within 10 s');
        await wait(tester, const Duration(milliseconds: 100));
      }
      await untilStill(tester, '$what, the hint back');
    }

    /// The person flings the list to its [end], or to its top, as often as
    /// it still moves, and lets it come to rest.
    Future<void> flingTo(WidgetTester tester, {required bool end}) async {
      final list = find.byType(CustomScrollView);
      for (var fling = 1; fling <= 5; fling++) {
        final before = seen(tester);
        await tester.fling(list, Offset(0, end ? -1500 : 1500), 3000);
        await untilStill(tester, 'flung');
        final after = seen(tester);
        if (after.length == before.length &&
            ![for (var i = 0; i < after.length; i++) after[i] != before[i]]
                .contains(true)) {
          return;
        }
      }
      fail('the list still moving after 5 flings');
    }

    /// TalkBack's node of the list: the one with the count of its items.
    SemanticsNode listNode() {
      final nodes = find.semantics
          .byPredicate(
              (node) => node.getSemanticsData().scrollChildCount != null)
          .evaluate();
      expect(nodes, hasLength(1),
          reason: 'TalkBack\'s node of the list, with the count of its items');
      return nodes.single;
    }

    /// The nodes the list holds for TalkBack: those it shows, and those
    /// laid out past its edges, hidden.
    List<SemanticsNode> nodesOf(SemanticsNode node) {
      final nodes = <SemanticsNode>[];
      node.visitChildren((child) {
        nodes.add(child);
        return true;
      });
      return nodes;
    }

    // The allowance of the strip over the counter's words holds where the
    // counter's words lie under it, the counter over the list: where the
    // counter is in the list, a strip or the hint covers nothing of it.
    for (final window in [small, const Size(360, 640)]) {
      for (final locale in const [Locale('ar'), Locale('en')]) {
        for (final (name, scaler) in const [
          ('text 1.0', TextScaler.noScaling),
          ('text 1.3', TextScaler.linear(1.3)),
          ('text 2.0', TextScaler.linear(2)),
          ('Android 14\'s 200 %', Android14At200()),
        ]) {
          testWidgets(
              'in ${locale.languageCode} at $name on a ${window.height.toInt()} '
              'dp window, the row an accept or a duplicate brings into view '
              'is whole in the list, under no strip, nor under the hint once '
              'the strip has gone; where the counter is in the list, nothing '
              'over the list', (tester) async {
            await openIn(tester, locale,
                textScale: 1,
                scaler: scaler,
                expected: 607,
                screen: window,
                stored: [
                  for (var i = 1; i <= 20; i++)
                    receiptRow('b$i', oneLineBale(i), 50),
                ]);
            final level = locale.languageCode == 'ar' ? 'بندل' : 'Bale';
            String head(int i) =>
                '$level ${ltr('…\u2060${sscc(i).substring(14)}')}';
            Finder inList() => find.descendant(
                of: find.byType(CustomScrollView),
                matching: find.byType(ScanCounter));
            final listed = inList().evaluate().isNotEmpty;

            // Where the counter is in the list, the strip or the hint ends
            // over the list's top at the lowest.
            void expectOverNothing(String what) {
              if (!listed) return;
              final list = tester.getRect(find.byType(CustomScrollView));
              final shown = shownOf(tester);
              expect(shown.bottom, lessThanOrEqualTo(list.top + 0.01),
                  reason: '$what: the strip $shown over the list $list');
            }

            Future<void> check(int row, String what) async {
              await tester.pump();
              await tester.pump(ContinuousScanScreen.roomMoves);
              await tester.pump();
              expectWholeInView(tester, head(row), what);
              expectOverNothing(what);
              await hintAtRest(tester, const Duration(seconds: 6));
              expectWholeInView(tester, head(row), '$what, then the hint');
              expectOverNothing('$what, then the hint');
            }

            await show(tester, oneLineStrips(21));
            await check(21, 'the row an accept adds');
            for (final row in const [10, 2]) {
              await show(tester, oneLineStrips(row));
              await check(row, 'row $row, a duplicate\'s');
            }
            expect(tester.takeException(), isNull);
          });
        }
      }
    }

    // The hint shows while the camera reads, the person's whole idle time:
    // it covers nothing of the counter, neither its words nor its numbers,
    // nor of the list where the counter is in it. The reach over the
    // counter's words is a strip's, for an event's news.
    for (final window in [small, const Size(360, 640), tall]) {
      for (final locale in const [Locale('ar'), Locale('en')]) {
        for (final (name, scaler) in const [
          ('text 1.0', TextScaler.noScaling),
          ('text 1.3', TextScaler.linear(1.3)),
          ('text 2.0', TextScaler.linear(2)),
          ('Android 14\'s 200 %', Android14At200()),
        ]) {
          testWidgets(
              'in ${locale.languageCode} at $name on a ${window.height.toInt()} '
              'dp window, the hint covers nothing of the counter, its words '
              'read whole while the camera reads, before an accept and after '
              'it', (tester) async {
            await openIn(tester, locale,
                textScale: 1,
                scaler: scaler,
                expected: 607,
                screen: window,
                stored: [
                  for (var i = 1; i <= 3; i++)
                    receiptRow('b$i', oneLineBale(i), 50),
                ]);
            final words = locale.languageCode == 'ar'
                ? const ['بندل', 'ناموسية', 'الإجمالي']
                : const ['Bale', 'Net', 'Total'];
            final counter = find.byType(ScanCounter);

            void expectUncovered(String what) {
              expect(tester.widget<ScanStrip>(strip()).message,
                  isA<HintMessage>(),
                  reason: '$what: the hint shows');
              final hint = shownOf(tester);
              final list = tester.getRect(find.byType(CustomScrollView));
              // The counter in the list scrolls with the rows, out of it.
              final listed = counter.evaluate().isEmpty ||
                  find
                      .descendant(
                          of: find.byType(CustomScrollView), matching: counter)
                      .evaluate()
                      .isNotEmpty;
              final over = listed ? list.top : tester.getRect(counter).top;
              expect(hint.bottom, lessThanOrEqualTo(over + 0.01),
                  reason: '$what: the hint $hint, the counter or the list '
                      'from $over');
              if (listed) return;
              for (final word in words) {
                final shown = find.descendant(
                    of: counter, matching: find.text(word));
                if (shown.evaluate().isEmpty) continue;
                final rect = tester.getRect(shown);
                expect(hint.bottom, lessThanOrEqualTo(rect.top + 0.01),
                    reason: '$what: the hint $hint over «$word» $rect');
              }
            }

            await tester.pump();
            expectUncovered('opened');
            await show(tester, oneLineStrips(4));
            await tester.pump(ContinuousScanScreen.roomMoves);
            await tester.pump();
            await hintAtRest(tester, const Duration(seconds: 6));
            expectUncovered('after an accept');
            expect(tester.takeException(), isNull);
          });
        }
      }
    }

    // The oldest row, at the list's end, a duplicate brings into view as
    // the room under the band moves the list's top down: the list reaches
    // where the row stands whole only as the room moves. The list builds
    // the row, then brings it into view the next frame; from then on it
    // is whole in every frame, under no strip, and once the strip has gone,
    // under no hint. Two rows: a list they fill, until the room moves.
    for (final window in [small, const Size(360, 640)]) {
      for (final locale in const [Locale('ar'), Locale('en')]) {
        for (final (name, scaler) in const [
          ('text 1.0', TextScaler.noScaling),
          ('text 1.3', TextScaler.linear(1.3)),
          ('text 2.0', TextScaler.linear(2)),
          ('Android 14\'s 200 %', Android14At200()),
        ]) {
          for (final stored in const [2, 20]) {
            testWidgets(
                'in ${locale.languageCode} at $name on a '
                '${window.height.toInt()} dp window, of $stored rows, the '
                'oldest a duplicate brings into view stays whole in the list '
                'in every frame as the room moves, under no strip, then '
                'under no hint', (tester) async {
              await openIn(tester, locale,
                  textScale: 1,
                  scaler: scaler,
                  expected: 607,
                  screen: window,
                  stored: [
                    for (var i = 1; i <= stored; i++)
                      receiptRow('b$i', oneLineBale(i), 50),
                  ]);
              final level = locale.languageCode == 'ar' ? 'بندل' : 'Bale';
              final oldest = rowTile(
                  '$level ${ltr('…\u2060${sscc(1).substring(14)}')}');

              // Frame by frame, for twice the room's motion: [what].
              Future<void> frames(String what) async {
                var built = 0;
                for (var at = 16; at <= 400; at += 16) {
                  await tester.pump(const Duration(milliseconds: 16));
                  if (oldest.evaluate().isEmpty) continue;
                  if (++built < 2) continue;
                  final row = tester.getRect(oldest);
                  final list = tester.getRect(find.byType(CustomScrollView));
                  final shown = shownOf(tester);
                  final where = '$what at $at ms: the row $row';
                  expect(row.top, greaterThanOrEqualTo(list.top - 0.01),
                      reason: '$where, its top in the list $list');
                  expect(row.bottom, lessThanOrEqualTo(list.bottom + 0.01),
                      reason: '$where, its bottom in the list $list');
                  expect(
                      shown.bottom <= row.top + 0.01 ||
                          shown.top >= row.bottom - 0.01,
                      isTrue,
                      reason: '$where under the strip $shown');
                }
                expect(built, greaterThanOrEqualTo(2), reason: what);
              }

              now = now.add(const Duration(milliseconds: 250));
              platform().frame(oneLineStrips(1));
              await tester.pump();
              now = now.add(const Duration(milliseconds: 250));
              platform().frame(const []);
              await frames('a duplicate\'s');
              now = now.add(const Duration(seconds: 6));
              await tester.pump(const Duration(seconds: 6) -
                  const Duration(milliseconds: 400));
              await frames('then the hint');
              expect(tester.takeException(), isNull);
            });
          }
        }
      }
    }

    // The row an accept or a duplicate brings into view, from where the
    // list has not built it, comes in one jump once the list has laid it
    // out. A person's scroll of the list takes it, whatever the input: a
    // finger, a trackpad's pan, a mouse's wheel. Down on the list as the
    // event comes, in the frame after it, or once the row is in view (the
    // wheel turned then): held, the list stays where the finger or the pan
    // holds it, as where the wheel leaves it; dragged, panned or turned on,
    // it follows them; let go, it goes to the row no further. Flung, it
    // flings on as the event comes, and stops where the fling ends. The
    // finger is put on a row the list shows, whatever row it has not
    // built: the one nearest the list's middle, as a finger lands on a row
    // and not on the hairline between two, where the list's drag would take
    // it at once. A trackpad and a wheel, the owner's Linux build's, on
    // Android and Linux.
    for (final window in [small, const Size(360, 640)]) {
      for (final locale in const [Locale('ar'), Locale('en')]) {
        for (final (name, scaler) in const [
          ('text 1.0', TextScaler.noScaling),
          ('text 2.0', TextScaler.linear(2)),
          ('Android 14\'s 200 %', Android14At200()),
        ]) {
          for (final (input, kind) in const [
            ('a finger', PointerDeviceKind.touch),
            ('a trackpad', PointerDeviceKind.trackpad),
            ('a mouse wheel', PointerDeviceKind.mouse),
          ]) {
            final touch = kind == PointerDeviceKind.touch;
            final turned = kind == PointerDeviceKind.mouse;
            if (!touch && locale.languageCode != 'ar') continue;
            testWidgets(
                'in ${locale.languageCode} at $name on a '
                '${window.height.toInt()} dp window, of 20 rows, a person who '
                'scrolls the list with $input as an accept or a duplicate '
                'brings a row into view takes it: the list stays where '
                '$input leaves it, follows its scroll${turned ? '' : ' and '
                    'its fling'}, and goes to the row no further',
                (tester) async {
              await openIn(tester, locale,
                  textScale: 1,
                  scaler: scaler,
                  expected: 607,
                  screen: window,
                  stored: [
                    for (var i = 1; i <= 20; i++)
                      receiptRow('b$i', oneLineBale(i), 50),
                  ]);
              final list = find.byType(CustomScrollView);
              ScrollPosition position() => tester
                  .state<ScrollableState>(find.descendant(
                      of: list, matching: find.byType(Scrollable)))
                  .position;
              final level = locale.languageCode == 'ar' ? 'بندل' : 'Bale';
              Finder row(int i) =>
                  rowTile('$level ${ltr('…\u2060${sscc(i).substring(14)}')}');
              var newest = 20;

              // The middle of the row shown nearest the list's middle; the
              // list's middle where no row shows (the counter in the list,
              // alone in view).
              Offset onARow() {
                final view = tester.getRect(list);
                Rect? nearest;
                for (final tile in find
                    .descendant(of: list, matching: find.byType(InkWell))
                    .evaluate()) {
                  final box = tile.renderObject! as RenderBox;
                  final shown = (box.localToGlobal(Offset.zero) & box.size)
                      .intersect(view);
                  if (shown.height <= 0) continue;
                  double off(Rect rect) =>
                      (rect.center.dy - view.center.dy).abs();
                  if (nearest == null || off(shown) < off(nearest)) {
                    nearest = shown;
                  }
                }
                return nearest?.center ?? view.center;
              }

              // The list at rest: where the jump to its end went past the end
              // the rows then built make, it springs back within it first.
              Future<void> atRest() async {
                for (var frame = 0;
                    position().isScrollingNotifier.value;
                    frame++) {
                  expect(frame, lessThan(60), reason: 'the list at rest');
                  await tester.pump(const Duration(milliseconds: 16));
                }
              }

              // The mouse over the list, its wheel turned there.
              final mouse = TestPointer(30, PointerDeviceKind.mouse);
              if (turned) {
                await tester.sendEventToBinding(
                    mouse.addPointer(location: tester.getRect(list).center));
              }
              Future<void> turn(Offset spot, double by) async {
                await tester.sendEventToBinding(mouse.hover(spot));
                await tester.sendEventToBinding(mouse.scroll(Offset(0, by)));
              }

              // An accept of a new bale, from the list's end, or a duplicate
              // of the oldest, from its top: a row not built. The finger or
              // the pan down on the list at [when]: as the event comes, in
              // the frame after it, or once the row is in view, a frame
              // after it is built; [dragged] five steps away from the list's
              // nearer end, then held, or held alone; then let go. The wheel
              // turned at [when], a step away from the list's nearer end,
              // [dragged] on for five frames, or once alone; as the event
              // comes, after the screen has it and before its frame, as a
              // wheel holds nothing.
              const whens = ['as it comes', 'the frame after', 'once in view'];
              Future<void> touched(
                  {required bool accept,
                  required String when,
                  required bool dragged}) async {
                final before = when == whens.first;
                final what = '${accept ? 'an accept' : 'a duplicate'}, '
                    '$input ${turned ? 'turned' : 'down'} $when, '
                    '${dragged ? (turned ? 'turned on' : 'dragged') : (turned ? 'once' : 'held')}';
                position().jumpTo(accept ? position().maxScrollExtent : 0);
                await tester.pump();
                await atRest();
                TestGesture? finger;
                late final double by;
                late double at;
                Future<void> down() async {
                  by = position().pixels > position().maxScrollExtent / 2
                      ? 20
                      : -20;
                  if (turned) {
                    await turn(onARow(), -2 * by);
                  } else {
                    finger = await tester.startGesture(onARow(), kind: kind);
                    // Past the touch slop: the drag starts.
                    if (dragged) await finger!.moveBy(Offset(0, 2 * by));
                  }
                  at = position().pixels;
                }

                if (before && !turned) await down();
                now = now.add(const Duration(milliseconds: 250));
                platform().frame(oneLineStrips(accept ? ++newest : 1));
                if (before && turned) {
                  await tester.idle();
                  await down();
                }
                await tester.pump();
                now = now.add(const Duration(milliseconds: 250));
                platform().frame(const []);
                if (before) {
                  expect(position().pixels, moreOrLessEquals(at),
                      reason: '$what, the event\'s frame: the list '
                          '${position().pixels}, $input holding it at $at');
                } else {
                  if (when == whens.last) {
                    final shown = row(accept ? newest : 1);
                    for (var frame = 0; shown.evaluate().isEmpty; frame++) {
                      expect(frame, lessThan(4),
                          reason: '$what: the row built');
                      await tester.pump(const Duration(milliseconds: 16));
                    }
                    await tester.pump(const Duration(milliseconds: 16));
                  }
                  await down();
                }
                for (var frame = 1; frame <= 25; frame++) {
                  if (dragged && frame <= 5) {
                    if (turned) {
                      await turn(onARow(), -by);
                      at = position().pixels;
                    } else {
                      await finger!.moveBy(Offset(0, by));
                      at -= by;
                    }
                  }
                  await tester.pump(const Duration(milliseconds: 16));
                  final (low, high) =
                      (position().minScrollExtent, position().maxScrollExtent);
                  final reason = '$what, frame $frame: the list '
                      '${position().pixels}, $input holding it at $at, '
                      'within $low-$high';
                  // A wheel holds nothing: where the rows built correct the
                  // extent estimated, the list springs back within it, as
                  // a finger's let go, and no further.
                  final within = at.clamp(low, high);
                  if (turned && within != at) {
                    expect(
                        position().pixels,
                        inInclusiveRange(
                            math.min(at, within), math.max(at, within)),
                        reason: reason);
                    at = position().pixels;
                  } else {
                    expect(position().pixels, moreOrLessEquals(at),
                        reason: reason);
                  }
                }
                // Let go: where the drag left the list past its end, as the
                // rows built correct the extent estimated, the list springs
                // back within it; else it stays. A trackpad's pan cannot be
                // cancelled: it ends.
                if (touch) await finger!.cancel();
                if (!touch && !turned) await finger!.up();
                for (var frame = 1;
                    frame <= 25 || position().isScrollingNotifier.value;
                    frame++) {
                  expect(frame, lessThan(200),
                      reason: '$what: let go, settled');
                  await tester.pump(const Duration(milliseconds: 16));
                }
                final (low, high) =
                    (position().minScrollExtent, position().maxScrollExtent);
                expect(position().pixels, moreOrLessEquals(at.clamp(low, high)),
                    reason: '$what, let go: the list ${position().pixels}, '
                        'from $at, within $low-$high');
                // The hint, the room back and at rest.
                await wait(tester, const Duration(seconds: 6));
                for (var frame = 1; frame <= 25; frame++) {
                  await tester.pump(const Duration(milliseconds: 16));
                }
              }

              // Flung away from the list's nearer end, let go, and as it
              // flings, an accept or a duplicate: the list flings on, by no
              // more each frame than the frame before, and stays where the
              // fling ends.
              Future<void> flung({required bool accept}) async {
                final what = '${accept ? 'an accept' : 'a duplicate'} as '
                    '$input flings the list';
                position().jumpTo(accept ? position().maxScrollExtent : 0);
                await tester.pump();
                await atRest();
                final by = accept ? 30.0 : -30.0;
                final finger = await tester.startGesture(onARow(), kind: kind);
                for (var step = 1; step <= 5; step++) {
                  await finger.moveBy(Offset(0, by),
                      timeStamp: Duration(milliseconds: 8 * step));
                }
                await finger.up(timeStamp: const Duration(milliseconds: 48));
                await tester.pump(const Duration(milliseconds: 16));
                var at = position().pixels;
                await tester.pump(const Duration(milliseconds: 16));
                var step = position().pixels - at;
                expect(step.abs(), greaterThan(1),
                    reason: '$what: the list flings');
                at = position().pixels;
                now = now.add(const Duration(milliseconds: 250));
                platform().frame(oneLineStrips(accept ? ++newest : 1));
                await tester.pump();
                now = now.add(const Duration(milliseconds: 250));
                platform().frame(const []);
                for (var frame = 0;
                    frame <= 25 || position().isScrollingNotifier.value;
                    frame++) {
                  expect(frame, lessThan(400), reason: '$what: the fling ends');
                  if (frame > 0) {
                    await tester.pump(const Duration(milliseconds: 16));
                  }
                  final moved = position().pixels - at;
                  expect(moved == 0 || moved.sign == step.sign, isTrue,
                      reason: '$what, frame $frame: the list moved by $moved, '
                          'flinging by $step');
                  expect(moved.abs(), lessThanOrEqualTo(step.abs() + 0.01),
                      reason: '$what, frame $frame: the list moved by $moved, '
                          'flinging by $step');
                  at = position().pixels;
                  if (moved != 0) step = moved;
                }
                await wait(tester, const Duration(seconds: 6));
                for (var frame = 1; frame <= 25; frame++) {
                  await tester.pump(const Duration(milliseconds: 16));
                }
              }

              for (final accept in const [true, false]) {
                for (final when in whens) {
                  for (final dragged in const [true, false]) {
                    await touched(accept: accept, when: when, dragged: dragged);
                  }
                }
              }
              if (turned) {
                await tester.sendEventToBinding(mouse.removePointer());
              } else {
                for (final accept in const [true, false]) {
                  await flung(accept: accept);
                }
              }
              expect(rows.rows, hasLength(newest));
              expect(tester.takeException(), isNull);
            },
                variant: touch
                    ? const DefaultTestVariant()
                    : TargetPlatformVariant(
                        const {TargetPlatform.android, TargetPlatform.linux}));
          }
        }
      }
    }

    // A person's scroll takes the list from a keyboard and a screen reader
    // as from a finger, a trackpad or a wheel: Page Down, a row focused,
    // moving the list as an accept or a duplicate comes; a focus move to the
    // row past the last one whole in view (Tab, the down arrow), a screen
    // reader's scroll forward, or its move to that row (TalkBack's), as the
    // event comes, after the screen has it and before its frame. The list
    // goes where the person's scroll takes it and stays there, as the room
    // moves and once the hint is back: it goes to the row no further. The
    // keys on Android and Linux, the owner's Linux build's.
    for (final window in [small, const Size(360, 640)]) {
      for (final locale in const [Locale('ar'), Locale('en')]) {
        for (final (name, scaler) in const [
          ('text 1.0', TextScaler.noScaling),
          ('text 2.0', TextScaler.linear(2)),
          ('Android 14\'s 200 %', Android14At200()),
        ]) {
          for (final (input, key) in const [
            ('Page Down', LogicalKeyboardKey.pageDown),
            ('Tab', LogicalKeyboardKey.tab),
            ('the down arrow', LogicalKeyboardKey.arrowDown),
            ('a screen reader\'s scroll', null),
            ('a screen reader\'s move to a row', null),
          ]) {
            final moving = key == LogicalKeyboardKey.pageDown;
            testWidgets(
                'in ${locale.languageCode} at $name on a '
                '${window.height.toInt()} dp window, of 20 rows, a person who '
                'scrolls the list with $input as an accept or a duplicate '
                'comes takes it: the list goes where $input takes it, '
                '${moving ? 'on as it moves, ' : ''}stays there, and goes to '
                'the row no further', (tester) async {
              final semantics = key == null ? tester.ensureSemantics() : null;
              await openIn(tester, locale,
                  textScale: 1,
                  scaler: scaler,
                  expected: 607,
                  screen: window,
                  stored: [
                    for (var i = 1; i <= 20; i++)
                      receiptRow('b$i', oneLineBale(i), 50),
                  ]);
              final list = find.byType(CustomScrollView);
              ScrollPosition position() => tester
                  .state<ScrollableState>(find.descendant(
                      of: list, matching: find.byType(Scrollable)))
                  .position;
              Rect rectOf(Element tile) {
                final box = tile.renderObject! as RenderBox;
                return box.localToGlobal(Offset.zero) & box.size;
              }

              // The rows the list has built, top to bottom.
              List<Element> tiles() => [
                    ...find
                        .descendant(of: list, matching: find.byType(InkWell))
                        .evaluate()
                  ]..sort((a, b) => rectOf(a).top.compareTo(rectOf(b).top));
              Finder tile(Element element) =>
                  find.byElementPredicate((e) => identical(e, element));
              var newest = 20;

              // The list from its middle, a row's top at the list's top: the
              // last row whole in view, and the row after it, under the
              // list's foot.
              Future<(Element, Element)> fromTheMiddle() async {
                position()
                    .jumpTo((position().maxScrollExtent / 2).roundToDouble());
                await tester.pump();
                final view = tester.getRect(list);
                final first = tiles()
                    .firstWhere((tile) => rectOf(tile).bottom > view.top + 1);
                position()
                    .jumpTo(position().pixels + rectOf(first).top - view.top);
                await tester.pump();
                final rows = tiles();
                final last = rows.lastWhere(
                    (tile) => rectOf(tile).bottom <= view.bottom + 0.01);
                return (last, rows[rows.indexOf(last) + 1]);
              }

              Future<void> scrolled({required bool accept}) async {
                final what = '${accept ? 'an accept' : 'a duplicate'}, '
                    '$input';
                final (last, next) = await fromTheMiddle();
                final from = position().pixels;
                if (key != null) {
                  final focus = Focus.of(tester.element(find
                      .descendant(of: tile(last), matching: find.byType(Text))
                      .first));
                  focus.requestFocus();
                  await tester.pump();
                  expect(focus.hasPrimaryFocus, isTrue,
                      reason: '$what: a row focused');
                }
                late final double to;
                if (moving) {
                  // Page Down's motion, the default page: 80 % of the list.
                  to = (from + 0.8 * position().viewportDimension).clamp(
                      position().minScrollExtent, position().maxScrollExtent);
                  await tester.sendKeyEvent(key!);
                  await tester.pump(const Duration(milliseconds: 16));
                  await tester.pump(const Duration(milliseconds: 16));
                  expect(position().pixels, inExclusiveRange(from, to),
                      reason: '$what: the key moving the list from $from to '
                          '$to');
                }
                var at = position().pixels;
                now = now.add(const Duration(milliseconds: 250));
                platform().frame(oneLineStrips(accept ? ++newest : 1));
                if (!moving) {
                  await tester.idle();
                  switch (input) {
                    case 'a screen reader\'s scroll':
                      final scroll = find.semantics
                          .byPredicate((node) {
                            final data = node.getSemanticsData();
                            return (data.hasAction(SemanticsAction.scrollUp) ||
                                    data.hasAction(
                                        SemanticsAction.scrollDown)) &&
                                node.rect.size == tester.getSize(list);
                          })
                          .evaluate()
                          .single;
                      scroll.owner!
                          .performAction(scroll.id, SemanticsAction.scrollUp);
                    case 'a screen reader\'s move to a row':
                      final row = tester.getSemantics(tile(next));
                      row.owner!
                          .performAction(row.id, SemanticsAction.showOnScreen);
                    default:
                      await tester.sendKeyEvent(key!);
                  }
                  at = to = position().pixels;
                  expect(at, isNot(moreOrLessEquals(from)),
                      reason: '$what: the list moved from $from');
                }
                await tester.pump();
                now = now.add(const Duration(milliseconds: 250));
                platform().frame(const []);
                for (var frame = 0; frame <= 25; frame++) {
                  if (frame > 0) {
                    await tester.pump(const Duration(milliseconds: 16));
                  }
                  // Where the key moves the list, on from where it stood the
                  // frame before, no further than the key takes it.
                  expect(
                      position().pixels, inInclusiveRange(at - 0.01, to + 0.01),
                      reason: '$what, frame $frame: the list '
                          '${position().pixels}, from $at, $input taking it '
                          'to $to');
                  at = position().pixels;
                }
                expect(position().pixels, moreOrLessEquals(to),
                    reason: '$what: $input taking the list to $to');
                // The hint, the room back and at rest.
                await wait(tester, const Duration(seconds: 6));
                for (var frame = 1; frame <= 25; frame++) {
                  await tester.pump(const Duration(milliseconds: 16));
                }
                expect(position().pixels, moreOrLessEquals(to),
                    reason: '$what, the hint back: the list from $to');
              }

              for (final accept in const [true, false]) {
                await scrolled(accept: accept);
              }
              expect(rows.rows, hasLength(newest));
              expect(tester.takeException(), isNull);
              semantics?.dispose();
            },
                variant: key == null
                    ? const DefaultTestVariant()
                    : TargetPlatformVariant(
                        const {TargetPlatform.android, TargetPlatform.linux}));
          }
        }
      }
    }

    // With no person on the list, its own layout starts no scroll of it:
    // a duplicate of the oldest row, from the list's top (at text 2.0
    // here), brings it into view in one jump to its place, and the list
    // springs back from nowhere, neither as the room under the band moves
    // for the strip nor as it moves back for the hint (a spring would be a
    // scroll no person starts, which takes the list from no one). The row
    // whole once the room has stopped, and once the hint is back.
    for (final window in [small, const Size(360, 640)]) {
      for (final locale in const [Locale('ar'), Locale('en')]) {
        testWidgets(
            'in ${locale.languageCode} at text 2.0 on a '
            '${window.height.toInt()} dp window, of 20 rows, the list a '
            'duplicate brings to the oldest row, with no person on it, '
            'springs back neither as the room moves nor as it moves back; '
            'the row whole', (tester) async {
          await openIn(tester, locale,
              textScale: 1,
              scaler: const TextScaler.linear(2),
              expected: 607,
              screen: window,
              stored: [
                for (var i = 1; i <= 20; i++)
                  receiptRow('b$i', oneLineBale(i), 50),
              ]);
          final position = tester
              .state<ScrollableState>(find.descendant(
                  of: find.byType(CustomScrollView),
                  matching: find.byType(Scrollable)))
              .position;
          final level = locale.languageCode == 'ar' ? 'بندل' : 'Bale';
          final oldest = '$level ${ltr('…\u2060${sscc(1).substring(14)}')}';
          position.jumpTo(0);
          await tester.pump();
          // A scroll that is no jump, with no person on the list: the
          // list's springing back.
          var sprang = false;
          void springs() => sprang |= position.isScrollingNotifier.value;
          position.isScrollingNotifier.addListener(springs);
          now = now.add(const Duration(milliseconds: 250));
          platform().frame(oneLineStrips(1));
          await tester.pump();
          now = now.add(const Duration(milliseconds: 250));
          platform().frame(const []);
          for (var frame = 1; frame <= 25; frame++) {
            await tester.pump(const Duration(milliseconds: 16));
          }
          expect(sprang, isFalse,
              reason: 'the list sprang back as the room moved, at '
                  '${position.pixels} of ${position.maxScrollExtent}');
          expectWholeInView(tester, oldest, 'the room stopped');
          await hintAtRest(tester, const Duration(seconds: 6));
          position.isScrollingNotifier.removeListener(springs);
          expect(sprang, isFalse,
              reason: 'the list sprang back as the room moved back for the '
                  'hint, at ${position.pixels} of '
                  '${position.maxScrollExtent}');
          expectWholeInView(tester, oldest, 'then the hint');
          expect(tester.takeException(), isNull);
        });
      }
    }

    // TalkBack says where it is in the list, «… to 8 of 20», from the
    // list's node: the items it counts, the first one shown, and the nodes
    // shown after it (Android's AccessibilityBridge). It counts the rows,
    // and the counter where it is first in the list, and nothing else: the
    // margin and the room the list keeps under its last row are no item.
    // At the list's end, the last node shown is the last of the count: the
    // person's fling there, and a duplicate's jump to the oldest row, the
    // room under the band moving, then back. On the default window at text
    // 1.0, the counter over the list, and on the small one at text 2.0,
    // the counter in it: either side of the count's one threshold.
    for (final (window, name, scaler, items) in const [
      (Size(360, 640), 'text 1.0', TextScaler.noScaling, 20),
      (small, 'text 2.0', TextScaler.linear(2), 21),
    ]) {
      testWidgets(
          'at $name on a ${window.height.toInt()} dp window, of 20 rows, '
          'TalkBack counts $items items, the rows and the counter where it '
          'is in the list, and nothing more: at the list\'s top, at its end, '
          'and as a duplicate brings the oldest row into view', (tester) async {
        final semantics = tester.ensureSemantics();
        await openIn(tester, const Locale('ar'),
            textScale: 1,
            scaler: scaler,
            expected: 607,
            screen: window,
            stored: [
              for (var i = 1; i <= 20; i++)
                receiptRow('b$i', oneLineBale(i), 50),
            ]);

        void expectCounted(String what) {
          final node = listNode();
          final data = node.getSemanticsData();
          expect(data.scrollChildCount, items,
              reason: '$what: the items TalkBack counts');
          final nodes = nodesOf(node);
          final shown = nodes.where((node) => !node.flagsCollection.isHidden);
          final first = data.scrollIndex! + 1;
          expect(first - 1 + shown.length, lessThanOrEqualTo(items),
              reason: '$what: TalkBack\'s «from $first to '
                  '${first - 1 + shown.length} of $items»');
          for (final node in nodes) {
            expect(node.indexInParent, inInclusiveRange(0, items - 1),
                reason: '$what: the node «${node.label}» at ${node.rect}, '
                    'one of the $items items');
          }
        }

        expectCounted('opened');
        await flingTo(tester, end: true);
        expectCounted('flung to the list\'s end');
        await flingTo(tester, end: false);
        await read(tester, oneLineStrips(1));
        await untilStill(tester, 'a duplicate of the oldest');
        expectCounted('a duplicate\'s jump to the oldest row');
        await untilHint(tester, 'a duplicate of the oldest');
        expectCounted('then the hint');
        expect(tester.takeException(), isNull);
        semantics.dispose();
      });
    }

    // The row an accept or a duplicate brings into view comes no further
    // than it must to stand whole in the list, as the list stands once the
    // room under the band has stopped: from under the list, its foot at
    // the list's foot (within the tile's half-dp border), the row after it
    // unseen; from over the list, its top at the list's top. From the
    // list's top, a duplicate of the first row not whole in view (laid
    // out), of row 10 and of the oldest (neither laid out); from row 10 in
    // view, an accept. Each whole again once the hint is back.
    testWidgets(
        'of 20 rows, the row an accept or a duplicate brings into view comes '
        'no further than it must: from under the list, its foot at the '
        'list\'s foot; from over it, its top at the list\'s top',
        (tester) async {
      await openIn(tester, const Locale('ar'),
          textScale: 1,
          expected: 607,
          stored: [
            for (var i = 1; i <= 20; i++) receiptRow('b$i', oneLineBale(i), 50),
          ]);
      final list = find.byType(CustomScrollView);
      Finder laidOut(int i) => find.text(baleHead(i), skipOffstage: false);

      Future<void> brought(int i, String what, {required bool under}) async {
        await read(tester, oneLineStrips(i));
        await untilStill(tester, what);
        final row = tester.getRect(rowTile(baleHead(i)));
        final view = tester.getRect(list);
        if (under) {
          expect(view.bottom - row.bottom, inInclusiveRange(0, 1),
              reason: '$what: the row $row, its foot at the list $view\'s');
        } else {
          expect(row.top - view.top, moreOrLessEquals(0),
              reason: '$what: the row $row, its top at the list $view\'s');
        }
        expectWholeInView(tester, baleHead(i), what);
        await untilHint(tester, what);
        expectWholeInView(tester, baleHead(i), '$what, then the hint');
      }

      await flingTo(tester, end: false);
      final view = tester.getRect(list);
      final next = [
        for (var i = 20; i >= 1; i--)
          if (laidOut(i).evaluate().isNotEmpty &&
              tester.getRect(laidOut(i)).bottom > view.bottom)
            i,
      ].first;
      await brought(next, 'row $next, under the list, laid out', under: true);
      for (final i in const [10, 1]) {
        await flingTo(tester, end: false);
        expect(laidOut(i), findsNothing, reason: 'row $i not laid out');
        await brought(i, 'row $i, under the list', under: true);
      }
      await flingTo(tester, end: false);
      await tester.scrollUntilVisible(find.text(baleHead(10)), 100,
          scrollable:
              find.descendant(of: list, matching: find.byType(Scrollable)));
      await untilStill(tester, 'row 10 scrolled to');
      expect(laidOut(20), findsNothing, reason: 'the newest not laid out');
      await brought(21, 'an accept, over the list', under: false);
      expect(tester.takeException(), isNull);
    });

    // A list at its end (the oldest row whole in view) stays where it
    // stands as a later strip's room moves, which brings no row into view:
    // the room moves the list's top, and in every frame the list shows the
    // rows it showed, from the first, each at its place from that top (the
    // last ones may go under its foot); once the room has stopped, its
    // offset is the one it had. At its end as a duplicate of the oldest row
    // brought it there; as the person, the strip still up, scrolled away
    // and flung it back; and with the newest row removed as the room moved.
    // The strip that moves the room: a refusal's, taller than the room
    // kept.
    testWidgets(
        'of 20 rows, a list at its end stays put as a later strip\'s room '
        'moves: at its end by a duplicate, by the person\'s fling back to '
        'it, the rows changed or not', (tester) async {
      await openIn(tester, const Locale('ar'),
          textScale: 1,
          expected: 607,
          stored: [
            for (var i = 1; i <= 20; i++) receiptRow('b$i', oneLineBale(i), 50),
          ]);
      final list = find.byType(CustomScrollView);
      ScrollPosition position() => tester
          .state<ScrollableState>(
              find.descendant(of: list, matching: find.byType(Scrollable)))
          .position;

      // The rows the list shows, in part or whole, top to bottom: each
      // row's number and its place from the list's top.
      List<(int, double)> shown() {
        final view = tester.getRect(list);
        return [
          for (var i = 20; i >= 1; i--)
            if (rowTile(baleHead(i)).evaluate().isNotEmpty)
              (i, tester.getRect(rowTile(baleHead(i))).top - view.top),
        ];
      }

      String named(List<(int, double)> rows) => [
            for (final (row, place) in rows)
              'row $row at ${place.toStringAsFixed(1)}',
          ].join(', ');

      var serial = 0;
      Future<void> staysPut(String what) async {
        final view = tester.getRect(list);
        expectWholeInView(tester, baleHead(1), '$what: the list at its end');
        final held = shown();
        final offset = position().pixels;
        await read(tester, ['${gs}0100000000000000' '21X${++serial}']);
        var moved = false;
        await untilStill(tester, '$what, a refusal', each: (frame) {
          moved |= tester.getRect(list) != view;
          final now = shown();
          final reason = '$what, a refusal\'s room moving, frame $frame: '
              'the list shows ${named(now)}; it showed ${named(held)}';
          expect(now, isNotEmpty, reason: reason);
          expect(now.length, lessThanOrEqualTo(held.length), reason: reason);
          for (var i = 0; i < now.length; i++) {
            expect(now[i].$1, held[i].$1, reason: reason);
            expect(now[i].$2, moreOrLessEquals(held[i].$2), reason: reason);
          }
        });
        expect(moved, isTrue, reason: '$what: the refusal\'s room moved');
        expect(position().pixels, moreOrLessEquals(offset),
            reason: '$what: the list\'s offset once the refusal\'s room has '
                'stopped');
        await untilHint(tester, '$what, a refusal');
      }

      await read(tester, oneLineStrips(1));
      await untilHint(tester, 'a duplicate of the oldest');
      await staysPut('at its end by a duplicate of the oldest');

      await flingTo(tester, end: false);
      await read(tester, oneLineStrips(1));
      await untilStill(tester, 'a duplicate of the oldest');
      await tester.drag(list, const Offset(0, 60));
      await flingTo(tester, end: true);
      await untilHint(tester, 'the person\'s fling back to its end');
      await staysPut('the person\'s fling back to its end');

      await flingTo(tester, end: false);
      await read(tester, oneLineStrips(1));
      await tester.pump();
      rows.remove(rows.rows.last);
      await untilHint(tester, 'a row removed as the room moved');
      await staysPut('a row removed as the room moved');
      expect(tester.takeException(), isNull);
    });

    // Once a row is brought into view, the list lays out what it shows and
    // its own cache past its edges, as at rest, no further: TalkBack holds
    // as many nodes of the list as it does where the person scrolls the
    // list to, a row more at most, for the row at an edge. Of 60 rows:
    // from the top, the oldest a duplicate brings into view; from the end,
    // the row an accept adds.
    testWidgets(
        'of 60 rows, once a row is brought into view TalkBack holds the '
        'nodes of what the list shows and its own cache, as many as where '
        'the person scrolls it', (tester) async {
      final semantics = tester.ensureSemantics();
      await openIn(tester, const Locale('ar'),
          textScale: 1,
          expected: 607,
          stored: [
            for (var i = 1; i <= 60; i++) receiptRow('b$i', oneLineBale(i), 50),
          ]);
      int nodes() => nodesOf(listNode()).length;

      await flingTo(tester, end: true);
      final atEnd = nodes();
      await flingTo(tester, end: false);
      final atTop = nodes();
      await read(tester, oneLineStrips(1));
      await untilStill(tester, 'a duplicate of the oldest');
      expect(nodes(), lessThanOrEqualTo(atEnd + 1),
          reason: 'the oldest brought into view, from the top: the nodes of '
              'the list, $atEnd where the person flings it to its end');
      await untilHint(tester, 'a duplicate of the oldest');
      expect(nodes(), lessThanOrEqualTo(atEnd + 1), reason: 'then the hint');

      await flingTo(tester, end: true);
      await read(tester, oneLineStrips(61));
      await untilStill(tester, 'an accept');
      expect(nodes(), lessThanOrEqualTo(atTop + 1),
          reason: 'the row an accept adds brought into view, from the end: '
              'the nodes of the list, $atTop where the person flings it to '
              'its top');
      expect(tester.takeException(), isNull);
      semantics.dispose();
    });

    // The window shortened from 780 dp to 568 as an accept comes, at text
    // 2.0, the list at its top: the counter goes into the list, the room
    // under the band too short for it and a row. The row the accept adds
    // is brought into view once the counter is where it goes: whole, the
    // counter scrolled away over it.
    testWidgets(
        'at text 2.0, the window shortened from 780 dp to 568 as an accept '
        'comes: the counter goes into the list, and the row the accept adds '
        'is whole in it', (tester) async {
      await openIn(tester, const Locale('ar'),
          textScale: 1,
          scaler: const TextScaler.linear(2),
          expected: 607,
          screen: tall,
          stored: [
            for (var i = 1; i <= 20; i++) receiptRow('b$i', oneLineBale(i), 50),
          ]);
      final list = find.byType(CustomScrollView);
      Finder inList() => find.descendant(
          of: list, matching: find.byType(ScanCounter), skipOffstage: false);
      expect(inList(), findsNothing, reason: 'at 780 dp, over the list');
      now = now.add(const Duration(milliseconds: 250));
      platform().frame(oneLineStrips(21));
      await tester.idle();
      tester.view.physicalSize = small * 3;
      await tester.pump();
      now = now.add(const Duration(milliseconds: 250));
      platform().frame(const []);
      await untilStill(tester, 'an accept, the window shortened');
      expect(inList(), findsOneWidget, reason: 'at 568 dp, in the list');
      expectWholeInView(tester, baleHead(21), 'the room stopped');
      await untilHint(tester, 'an accept, the window shortened');
      expectWholeInView(tester, baleHead(21), 'then the hint');
      expect(tester.takeException(), isNull);
    });

    // A tap on a row as an accept comes, before the screen brings the
    // accept's row into view: the person has the list. In every frame as
    // the row's sheet opens, and once it has closed, the row tapped is in
    // view and the accept's row is not brought over it; the sheet is the
    // row tapped's. (The rows the list shows move down by the row added
    // over them: the list keeps its offset.)
    testWidgets(
        'of 20 rows, a tap on a row as an accept comes keeps the list where '
        'it stood, and opens the row tapped', (tester) async {
      await openIn(tester, const Locale('ar'),
          textScale: 1,
          expected: 607,
          stored: [
            for (var i = 1; i <= 20; i++) receiptRow('b$i', oneLineBale(i), 50),
          ]);
      final list = find.byType(CustomScrollView);
      await tester.scrollUntilVisible(find.text(baleHead(10)), 100,
          scrollable:
              find.descendant(of: list, matching: find.byType(Scrollable)));
      await untilStill(tester, 'row 10 scrolled to');
      final middle = tester.getRect(list).center;
      final tapped = [
        for (var i = 1; i <= 20; i++)
          if (rowTile(baleHead(i)).evaluate().isNotEmpty &&
              tester.getRect(rowTile(baleHead(i))).contains(middle))
            i,
      ].single;
      final row = rowTile(baleHead(tapped));
      final added = rowTile(baleHead(21));
      void expectKept(String what) {
        expect(row, findsOneWidget, reason: '$what: row $tapped in view');
        expect(added, findsNothing, reason: '$what: the accept\'s row not');
      }

      now = now.add(const Duration(milliseconds: 250));
      platform().frame(oneLineStrips(21));
      await tester.idle();
      await tester.tapAt(middle);
      await tester.pump();
      now = now.add(const Duration(milliseconds: 250));
      platform().frame(const []);
      final sheet = find.byType(ScannedRowSheet);
      for (var frame = 1; sheet.evaluate().isEmpty; frame++) {
        if (frame > 60) fail('no sheet within 60 frames of the tap');
        expectKept('frame $frame of the tap');
        await wait(tester, const Duration(milliseconds: 16));
      }
      await untilStill(tester, 'the sheet opening',
          each: (frame) => expectKept('the sheet opening, frame $frame'));
      expect(find.descendant(of: sheet, matching: find.text(baleHead(tapped))),
          findsOneWidget,
          reason: 'the sheet of row $tapped');
      await tester.tap(find.byTooltip(S.current.close));
      await untilStill(tester, 'the sheet closing');
      expect(sheet, findsNothing);
      expectKept('the sheet closed');
      expect(tester.takeException(), isNull);
    });

    // Reaching a row it has not laid out, the list lays out the rows as far
    // as that row, and past its other edge no further than that: not every
    // row of the record. Of 200 rows: from the list's top, a duplicate of
    // the 13th row down; from about four screens down, the row an accept
    // adds at the top. In every frame, TalkBack's nodes of the list are no
    // more than those at rest and twice the rows from the list's edge to
    // the row, a row more at each edge; the row whole once the room has
    // stopped.
    testWidgets(
        'of 200 rows, the list lays out the rows as far as a row it brings '
        'into view, not every row: a duplicate\'s from the top, an accept\'s '
        'from four screens down', (tester) async {
      final semantics = tester.ensureSemantics();
      await openIn(tester, const Locale('ar'),
          textScale: 1,
          expected: 607,
          stored: [
            for (var i = 1; i <= 200; i++)
              receiptRow('b$i', oneLineBale(i), 50),
          ]);
      final list = find.byType(CustomScrollView);
      int nodes() => nodesOf(listNode()).length;
      // The numbers of the rows the list shows.
      List<int> shown() => [
            for (var i = rows.rows.length; i >= 1; i--)
              if (rowTile(baleHead(i)).evaluate().isNotEmpty) i,
          ];

      Future<void> reached(int i, String what, {required int between}) async {
        final atRest = nodes();
        final most = atRest + 2 * between + 2;
        var peak = atRest;
        await read(tester, oneLineStrips(i));
        await untilStill(tester, what,
            each: (_) => peak = math.max(peak, nodes()));
        expect(peak, lessThanOrEqualTo(most),
            reason: '$what: TalkBack\'s nodes of the list at the most, of '
                '${rows.rows.length} rows; $atRest at rest, $between rows '
                'from the list\'s edge to the row');
        expectWholeInView(tester, baleHead(i), what);
        await untilHint(tester, what);
        expectWholeInView(tester, baleHead(i), '$what, then the hint');
      }

      // From the top: the 13th row down, past the last one shown.
      await reached(188, 'a duplicate of the 13th row, from the top',
          between: shown().last - 188);
      await flingTo(tester, end: false);
      for (var screen = 1; screen <= 4; screen++) {
        await tester.drag(list, Offset(0, -tester.getRect(list).height));
        await untilStill(tester, 'dragged a screen down');
      }
      // From there: the row the accept adds, over the first one shown.
      await reached(201, 'an accept, from four screens down',
          between: 201 - shown().first);
      expect(tester.takeException(), isNull);
      semantics.dispose();
    });

    // Where the rows between the list and a row it has not laid out are
    // taller than those it has, its first reach falls short of the row: it
    // lays out further, frame by frame, until it reaches the row, which it
    // then brings into view whole. Of 200 rows in en at text 2.0, the 20
    // newest of one supporting line, the older ones of two (an ITN label's
    // batch, «YE522545»): from the top, a duplicate of the 50th row down.
    testWidgets(
        'in en at text 2.0, of 200 rows, a row past rows taller than those '
        'laid out is reached, and brought into view whole', (tester) async {
      await openIn(tester, const Locale('en'),
          textScale: 1,
          scaler: const TextScaler.linear(2),
          expected: 607,
          stored: [
            for (var i = 1; i <= 180; i++)
              receiptRow('b$i', baleWith(sscc(i)), 50),
            for (var i = 181; i <= 200; i++)
              receiptRow('b$i', oneLineBale(i), 50),
          ]);
      final head = 'Bale ${ltr('…\u2060${sscc(151).substring(14)}')}';
      await read(tester, bale(151));
      await untilStill(tester, 'a duplicate of the 50th row');
      expectWholeInView(tester, head, 'the room stopped');
      await untilHint(tester, 'a duplicate of the 50th row');
      expectWholeInView(tester, head, 'then the hint');
      expect(tester.takeException(), isNull);
    });

    // The window in which the screen, bringing an accept's row into view,
    // could undo a person's scroll: from the list's middle, the hint
    // showing, an accept; at frame k after it (0: as it comes, after the
    // screen has it and before its frame; then each 16 ms frame on, to
    // 20), the person's drag, held, or Page Down, a row focused. The list
    // ends where the person takes it, and stays there once the room and
    // the hint are back; else the person's scroll was undone.
    for (final window in [small, const Size(360, 640)]) {
      for (final locale in const [Locale('ar'), Locale('en')]) {
        for (final (name, scaler) in const [
          ('text 1.0', TextScaler.noScaling),
          ('text 2.0', TextScaler.linear(2)),
          ('Android 14\'s 200 %', Android14At200()),
        ]) {
          for (final input in const ['a drag', 'Page Down']) {
            testWidgets(
                'in ${locale.languageCode} at $name on a '
                '${window.height.toInt()} dp window, of 20 rows, $input '
                'started at any frame from 0 to 20 after an accept goes '
                'where the person takes the list, never undone',
                (tester) async {
              await openIn(tester, locale,
                  textScale: 1,
                  scaler: scaler,
                  expected: 607,
                  screen: window,
                  stored: [
                    for (var i = 1; i <= 20; i++)
                      receiptRow('b$i', oneLineBale(i), 50),
                  ]);
              final list = find.byType(CustomScrollView);
              ScrollPosition position() => tester
                  .state<ScrollableState>(find.descendant(
                      of: list, matching: find.byType(Scrollable)))
                  .position;
              Rect rectOf(Element tile) {
                final box = tile.renderObject! as RenderBox;
                return box.localToGlobal(Offset.zero) & box.size;
              }

              // The rows whole in view, top to bottom.
              List<Element> whole() {
                final view = tester.getRect(list);
                return [
                  for (final tile in find
                      .descendant(of: list, matching: find.byType(InkWell))
                      .evaluate())
                    if (rectOf(tile).top >= view.top - 0.01 &&
                        rectOf(tile).bottom <= view.bottom + 0.01)
                      tile,
                ]..sort((a, b) => rectOf(a).top.compareTo(rectOf(b).top));
              }

              var newest = 20;
              final undone = <String>[];
              for (var k = 0; k <= 20; k++) {
                // The list from its middle, a row's top at the list's top.
                position()
                    .jumpTo((position().maxScrollExtent / 2).roundToDouble());
                await tester.pump();
                final view = tester.getRect(list);
                final first = find
                    .descendant(of: list, matching: find.byType(InkWell))
                    .evaluate()
                    .map(rectOf)
                    .where((rect) => rect.bottom > view.top + 1)
                    .reduce((a, b) => a.top < b.top ? a : b);
                position().jumpTo(position().pixels + first.top - view.top);
                await tester.pump();
                if (input == 'Page Down') {
                  final focus = Focus.of(tester.element(find
                      .descendant(
                          of: find.byElementPredicate(
                              (e) => identical(e, whole().first)),
                          matching: find.byType(Text))
                      .first));
                  focus.requestFocus();
                  await tester.pump();
                  expect(focus.hasPrimaryFocus, isTrue,
                      reason: 'k=$k: a row focused');
                }
                TestGesture? finger;
                late double to;
                late double from;
                // The person's input, on the list as it stands.
                Future<void> scroll() async {
                  from = position().pixels;
                  if (input == 'a drag') {
                    final by =
                        from > position().maxScrollExtent / 2 ? 20.0 : -20.0;
                    final view = tester.getRect(list);
                    final rows = whole();
                    finger = await tester.startGesture(rows.isEmpty
                        ? view.center
                        : rectOf(rows[rows.length ~/ 2]).center);
                    // Past the touch slop, then on.
                    await finger!.moveBy(Offset(0, 2 * by));
                    await finger!.moveBy(Offset(0, by));
                    to = position().pixels;
                    expect(to, isNot(moreOrLessEquals(from)),
                        reason: 'k=$k: the drag moves the list');
                  } else {
                    to = (from + 0.8 * position().viewportDimension).clamp(
                        position().minScrollExtent,
                        position().maxScrollExtent);
                    await tester.sendKeyEvent(LogicalKeyboardKey.pageDown);
                  }
                }

                now = now.add(const Duration(milliseconds: 250));
                platform().frame(oneLineStrips(++newest));
                if (k == 0) {
                  await tester.idle();
                  await scroll();
                }
                for (var frame = 0; frame < math.max(k, 1); frame++) {
                  await tester.pump(const Duration(milliseconds: 16));
                  if (frame == 0) {
                    now = now.add(const Duration(milliseconds: 250));
                    platform().frame(const []);
                  }
                }
                if (k > 0) await scroll();
                // The person's scroll: held 25 frames, or Page Down's motion.
                var at = position().pixels;
                String? lost;
                for (var frame = 1; frame <= 25 && lost == null; frame++) {
                  await tester.pump(const Duration(milliseconds: 16));
                  final pixels = position().pixels;
                  final low = math.min(at, to) - 0.01;
                  final high = math.max(at, to) + 0.01;
                  if (pixels < low || pixels > high) {
                    lost = '$frame frames on: the list $pixels, from $at, '
                        'the person taking it to $to';
                  }
                  at = pixels;
                }
                if (lost == null && (position().pixels - to).abs() > 0.01) {
                  lost = 'ended at ${position().pixels}, the person taking it '
                      'to $to';
                }
                await finger?.cancel();
                await wait(tester, const Duration(seconds: 6));
                for (var frame = 1; frame <= 25; frame++) {
                  await tester.pump(const Duration(milliseconds: 16));
                }
                if (lost == null && (position().pixels - to).abs() > 0.01) {
                  lost = 'the hint back: the list ${position().pixels}, the '
                      'person taking it to $to';
                }
                if (lost != null) undone.add('k=$k: $lost');
              }
              expect(undone, isEmpty, reason: undone.join('\n'));
              expect(tester.takeException(), isNull);
            });
          }
        }
      }
    }

    // With no person on the list, an accept from the list's middle and a
    // duplicate of the oldest row from its top: the row each brings into
    // view is whole in the list once it rests.
    for (final window in [small, const Size(360, 640), tall]) {
      for (final locale in const [Locale('ar'), Locale('en')]) {
        for (final (name, scaler) in const [
          ('text 1.0', TextScaler.noScaling),
          ('text 1.3', TextScaler.linear(1.3)),
          ('text 2.0', TextScaler.linear(2)),
          ('Android 14\'s 200 %', Android14At200()),
        ]) {
          testWidgets(
              'in ${locale.languageCode} at $name on a '
              '${window.height.toInt()} dp window, of 20 rows, the row an '
              'accept or a duplicate brings into view is whole once the list '
              'rests', (tester) async {
            await openIn(tester, locale,
                textScale: 1,
                scaler: scaler,
                expected: 607,
                screen: window,
                stored: [
                  for (var i = 1; i <= 20; i++)
                    receiptRow('b$i', oneLineBale(i), 50),
                ]);
            final list = find.byType(CustomScrollView);
            ScrollPosition position() => tester
                .state<ScrollableState>(find.descendant(
                    of: list, matching: find.byType(Scrollable)))
                .position;
            final level = locale.languageCode == 'ar' ? 'بندل' : 'Bale';
            String head(int i) =>
                '$level ${ltr('…\u2060${sscc(i).substring(14)}')}';
            for (final accept in const [true, false]) {
              final what = accept ? 'the accept' : 'the duplicate';
              position().jumpTo(accept
                  ? (position().maxScrollExtent / 2).roundToDouble()
                  : 0);
              await tester.pump();
              await read(tester, oneLineStrips(accept ? 21 : 1));
              await untilStill(tester, what);
              expectWholeInView(tester, head(accept ? 21 : 1), '$what at rest');
              await hintAtRest(tester, const Duration(seconds: 6));
            }
            expect(tester.takeException(), isNull);
          });
        }
      }
    }

    // A record of 600 rows: a duplicate of the oldest, from the list's top,
    // brings it into view, whole once the room has stopped.
    for (final (name, scaler, window) in const [
      ('text 1.0', TextScaler.noScaling, Size(360, 640)),
      ('text 2.0', TextScaler.linear(2), Size(360, 568)),
    ]) {
      testWidgets(
          'of 600 rows at $name on a ${window.height.toInt()} dp window, the '
          'oldest a duplicate brings into view from the list\'s top is whole '
          'in it once the room has stopped', (tester) async {
        await openIn(tester, const Locale('ar'),
            textScale: 1,
            scaler: scaler,
            expected: 607,
            screen: window,
            stored: [
              for (var i = 1; i <= 600; i++)
                receiptRow('b$i', oneLineBale(i), 50),
            ]);
        final list = find.byType(CustomScrollView);
        tester
            .state<ScrollableState>(
                find.descendant(of: list, matching: find.byType(Scrollable)))
            .position
            .jumpTo(0);
        await tester.pump();
        await read(tester, oneLineStrips(1));
        await untilStill(tester, 'a duplicate of the oldest of 600');
        expectWholeInView(
            tester,
            'بندل ${ltr('…\u2060${sscc(1).substring(14)}')}',
            'the oldest of 600, the room stopped');
        expect(tester.takeException(), isNull);
      });
    }

    // A performance budget: each row of the list is built for what it
    // shows, and only then. A row's builds are counted with Flutter's
    // rebuild hook, as DevTools counts them, from the event until the list
    // rests (the window each test names); a row's tile is told by its key,
    // which holds the row. The budget does not depend on the count of
    // rows: 60, enough that the list has not laid out the far ones. ar on
    // the 568 dp window at text 1.0: the claim does not depend on layout.

    /// Each row's builds, by its number, while [window] runs; the rebuild
    /// hook as it was before, after.
    Future<Map<int, int>> rowBuilds(
        WidgetTester tester, Future<void> Function() window) async {
      final builds = <int, int>{};
      final before = debugOnRebuildDirtyWidget;
      debugOnRebuildDirtyWidget = (element, builtOnce) {
        before?.call(element, builtOnce);
        if (element.widget.key case GlobalObjectKey(:final value)) {
          if (value is RepeatItemInstance) {
            if (rows.numberOf(value) case final number?) {
              builds[number] = (builds[number] ?? 0) + 1;
            }
          }
        }
      };
      try {
        await window();
      } finally {
        debugOnRebuildDirtyWidget = before;
      }
      return builds;
    }

    /// The rows built more than once in [builds], with their counts.
    Map<int, int> twice(Map<int, int> builds) => {
          for (final MapEntry(key: number, value: count) in builds.entries)
            if (count > 1) number: count,
        };

    Future<void> openSixty(WidgetTester tester) =>
        openIn(tester, const Locale('ar'),
            textScale: 1,
            expected: 607,
            screen: small,
            stored: [
              for (var i = 1; i <= 60; i++)
                receiptRow('b$i', oneLineBale(i), 50),
            ]);

    // Reaching a row it has not laid out, the list builds each row it lays
    // out on the way once, and builds none again as it lets them go, the
    // row in view (a second build of every row laid out took a third of a
    // far jump's time, measured). Each way: from the list's top, a
    // duplicate of the oldest row; from its end, an accept, whose row is
    // the newest. Neither row is laid out before.
    for (final accept in const [false, true]) {
      testWidgets(
          'of 60 rows, ${accept ? 'an accept from the list\'s end' : 'a '
              'duplicate of the oldest from the list\'s top'} brings its row '
          'into view building each row once, from the label read until the '
          'list rests', (tester) async {
        await openSixty(tester);
        if (accept) await flingTo(tester, end: true);
        final brought = accept ? 61 : 1;
        expect(find.text(baleHead(accept ? 60 : 1), skipOffstage: false),
            findsNothing,
            reason: 'the row ${accept ? 'before the accept\'s' : 'brought'} '
                'not laid out');
        final builds = await rowBuilds(tester, () async {
          await read(tester, oneLineStrips(brought));
          await untilStill(tester, accept ? 'an accept' : 'a duplicate');
        });
        expect(builds[brought], isNotNull,
            reason: 'row $brought\'s build, as it is brought into view, '
                'counted');
        expect(twice(builds), isEmpty,
            reason: 'the rows built more than once (row: builds), of the '
                '${builds.length} built');
        expect(tester.takeException(), isNull);
      });
    }

    // At rest, the scanner's own news, which shows in the band and the bar
    // over the list, never in a row: the light turned on. From the tap on
    // «الإضاءة» until the light shows on and the list rests, no row is
    // built.
    testWidgets(
        'of 60 rows at rest, the light turned on rebuilds no row of the list',
        (tester) async {
      await openSixty(tester);
      final light = find.byTooltip(S.current.scanLight);
      final builds = await rowBuilds(tester, () async {
        await tester.tap(light);
        for (var frame = 1;
            find.byIcon(Icons.flash_on).evaluate().isEmpty;
            frame++) {
          if (frame > 30) fail('the light not shown on within 30 frames');
          await wait(tester, const Duration(milliseconds: 16));
        }
        await untilStill(tester, 'the light turned on');
      });
      expect(builds, isEmpty, reason: 'the rows built (row: builds)');
      // The count's own check: a rebuild of the whole tree, as a hot reload
      // makes, builds each row the list holds once, and the hook sees it.
      final all = await rowBuilds(tester, () async {
        tester.binding.buildOwner!.reassemble(tester.binding.rootElement!);
        await tester.pump();
      });
      expect(all, {60: 1, 59: 1, 58: 1, 57: 1, 56: 1, 55: 1},
          reason: 'the rows a whole rebuild builds (row: builds)');
      expect(tester.takeException(), isNull);
    });

    // A row's tint, for a second (design 2.4), shows in that row alone. An
    // accept at rest, the list at its top: its row, the newest, comes into
    // view tinted. From the list at rest until the tint has gone and the
    // list rests again, the accept's own news ending meanwhile (the frame's
    // flash), the tinted row is built once, for its tint's end, and no
    // other row is built.
    testWidgets(
        'of 60 rows at rest, an accept\'s tint, as it ends, rebuilds its row '
        'alone', (tester) async {
      await openSixty(tester);
      await read(tester, oneLineStrips(61));
      await untilStill(tester, 'an accept');
      expect(rowTile(baleHead(61)), findsOneWidget,
          reason: 'the accept\'s row in view');
      final builds = await rowBuilds(tester, () async {
        await wait(tester, ContinuousScanScreen.tintFor);
        await untilStill(tester, 'the tint gone');
      });
      expect(builds, {61: 1}, reason: 'the rows built (row: builds)');
      expect(tester.takeException(), isNull);
    });

    testWidgets(
        'at text 2.0, the counter goes into the list where the window is '
        'shortened to 568 dp, and back over it where it grows again to 780',
        (tester) async {
      await openScreen(tester,
          textScale: 2,
          realFonts: true,
          screen: tall,
          stored: [
            for (var i = 1; i <= 3; i++)
              receiptRow('b$i', baleWith(sscc(i)), 50),
          ]);
      Finder inList() => find.descendant(
          of: find.byType(CustomScrollView),
          matching: find.byType(ScanCounter));
      expect(inList(), findsNothing);

      for (final (window, scrolls) in [(small, true), (tall, false)]) {
        tester.view.physicalSize = window * 3;
        await tester.pump();
        await tester.pump();
        expect(inList(), scrolls ? findsOneWidget : findsNothing,
            reason: '${window.height} dp');
        expect(find.byType(ScanCounter), findsOneWidget);
      }
      expect(tester.takeException(), isNull);
    });

    testWidgets(
        'at text 1.0, a window shortened to 480 dp (a phone\'s split screen) '
        'lowers the band to the frame and the hint under it, its least: the '
        'frame keeps its size and its place; the counter, short of a row '
        'under it, '
        'scrolls first in the list', (tester) async {
      await openScreen(tester, realFonts: true, screen: small, stored: [
        for (var i = 1; i <= 3; i++) receiptRow('b$i', baleWith(sscc(i)), 50),
      ]);
      tester.view.physicalSize = const Size(360, 480) * 3;
      await tester.pump();
      await tester.pump();

      final band = tester.getRect(find.byType(LabelScannerView));
      final hint = tester.getRect(strip());
      expect(band.height, lessThan(ContinuousScanScreen.bandHeight));
      expect(hint.bottom, moreOrLessEquals(band.bottom),
          reason: 'the hint $hint at the foot of the band $band');
      expect(find.byType(LabelScannerView), drawsFrame(frame));
      final listed = find.byType(CustomScrollView);
      final counter =
          find.descendant(of: listed, matching: find.byType(ScanCounter));
      expect(counter, findsOneWidget);
      tester
          .state<ScrollableState>(
              find.descendant(of: listed, matching: find.byType(Scrollable)))
          .position
          .jumpTo(tester.getSize(counter).height);
      await tester.pump();
      final list = tester.getRect(listed);
      final newest = tester.getRect(rowTile(baleHead(3)));
      expect(list.top <= newest.top && newest.bottom <= list.bottom, isTrue,
          reason: 'the newest row $newest in the list $list');
      expect(tester.takeException(), isNull);
    });

    testWidgets(
        'a tap while the list moves opens the row the finger touched, never '
        'the one that moves under it before the finger lifts',
        (tester) async {
      await openScreen(tester, realFonts: true, stored: [
        for (var i = 1; i <= 5; i++) receiptRow('b$i', baleWith(sscc(i)), 50),
      ]);
      await read(tester, ['${gs}0100000000000000' '21X1']);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 32));

      // Row 3, at its top edge: the list moving down brings row 4 under
      // the finger before it lifts.
      final touched = tester.getRect(rowTile(baleHead(3)));
      final finger = Offset(touched.center.dx, touched.top + 3);
      final gesture = await tester.startGesture(finger);
      await tester.pump(const Duration(milliseconds: 64));
      expect(tester.getRect(rowTile(baleHead(4))).contains(finger), isTrue,
          reason: 'row 4 now under the finger');
      await gesture.up();
      await tester.pumpAndSettle();

      expect(tester.widget<ScannedRowSheet>(find.byType(ScannedRowSheet)).row,
          same(rows.rows[2]));
    });
  });

  testWidgets(
      'the bottom bar gives «كتابة الرمز» the room it needs: in English at '
      'text 1.0, «Type the code» reads on one line', (tester) async {
    await openScreen(tester, realFonts: true, locale: const Locale('en'));
    addTearDown(() => S.load(const Locale('ar')));

    final label = tester.getSize(find.text('Type the code'));
    expect(label.height, lessThan(30), reason: 'one line of 20 dp: $label');
    expect(find.text('Finish'), findsOneWidget);
  });

  testWidgets(
      'the counter at text 1.3: «من 607» stays whole when the total wraps',
      (tester) async {
    await openScreen(tester,
        textScale: 1.3,
        realFonts: true,
        expected: 607,
        stored: [
          for (var i = 1; i <= 13; i++)
            receiptRow('b$i', baleWith(sscc(i)), 50),
        ]);

    final total = tester.renderObject<RenderParagraph>(
        find.textContaining('من\u00A0${ltr(607)}', findRichText: true));
    final words = total.text.toPlainText();
    final of = total.getBoxesForSelection(TextSelection(
        baseOffset: words.indexOf('من'), extentOffset: words.length));
    // Its two fonts set their glyphs a little apart; a line is 26 dp.
    final tops = [for (final box in of) box.top];
    expect(tops.reduce(math.max) - tops.reduce(math.min), lessThan(10),
        reason: '«من 607» on one line: $words, $tops');
  });

  testWidgets('S8: back from the background, the camera rests', (tester) async {
    await openScreen(tester);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.hidden);
    await tester.pump();
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await tester.pump();
    expect(find.text('المسح متوقف لتوفير البطارية.'), findsOneWidget);
    await tester.tap(find.text('متابعة المسح'));
    await settleCamera(tester);
    expect(find.text('المسح متوقف لتوفير البطارية.'), findsNothing);
  });

  testWidgets(
      'a row the record cannot take, scanned or typed: the failure is '
      'reported, the repeat is as it was, and no strip says «أُضيف» nor '
      'offers «تراجع»', (tester) async {
    final reporter = _Reporter();
    final before = DExceptionReporter.instance;
    DExceptionReporter.instance = reporter;
    addTearDown(() => DExceptionReporter.instance = before);
    await openScreen(tester);
    // The repeat's events closed under the screen: adding a row throws.
    rows.repeat.collectionChanges;
    rows.repeat.closeCollectionEvents();

    // The repeat as it was: no row, and no control of one in its array.
    void unchanged(String reason) {
      expect(rows.repeat.elements, isEmpty, reason: reason);
      expect(rows.repeat.elementControl.controls, isEmpty, reason: reason);
    }

    await show(tester, bale(1));
    expect(reporter.reported, [isA<StateError>()]);
    unchanged('scanned');
    expect(find.textContaining('أُضيف'), findsNothing);
    expect(find.widgetWithText(TextButton, 'تراجع'), findsNothing);

    await tester.tap(find.widgetWithText(OutlinedButton, 'كتابة الرمز'));
    await tester.pumpAndSettle();
    await tester.enterText(
        find.widgetWithText(TextField, 'رقم بندل'), '069733253918768274');
    await tester.enterText(find.widgetWithText(TextField, 'العدد'), '50');
    await tester.tap(find.widgetWithText(FilledButton, 'إضافة'));
    await tester.pumpAndSettle();
    await settleCamera(tester);
    expect(reporter.reported, [isA<StateError>(), isA<StateError>()]);
    unchanged('typed');
    expect(find.textContaining('أُضيف'), findsNothing);
    expect(find.widgetWithText(TextButton, 'تراجع'), findsNothing);
  });

  group('a signal tells what happened: the phone\'s tones and vibrations', () {
    final messenger =
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;

    /// Each tone and vibration the phone was asked for, with the rows the
    /// record held then.
    late List<String> played;
    setUp(() {
      played = [];
      messenger.setMockMethodCallHandler(ScanPlatform.channel, (call) async {
        if (call.method == 'playTone') {
          played.add('tone ${call.arguments}, ${rows.rows.length} rows');
        }
        return true;
      });
      messenger.setMockMethodCallHandler(SystemChannels.platform, (call) async {
        if (call.method == 'HapticFeedback.vibrate') {
          played.add('vibrate ${call.arguments}, ${rows.rows.length} rows');
        }
        return null;
      });
    });
    tearDown(() {
      messenger.setMockMethodCallHandler(ScanPlatform.channel, null);
      messenger.setMockMethodCallHandler(SystemChannels.platform, null);
    });

    /// Typed entry over the camera: bale [i]'s number and its count, added.
    Future<void> typeBale(WidgetTester tester, int i) async {
      await tester.tap(find.widgetWithText(OutlinedButton, 'كتابة الرمز'));
      await tester.pumpAndSettle();
      await tester.enterText(
          find.widgetWithText(TextField, 'رقم بندل'), sscc(i));
      await tester.enterText(find.widgetWithText(TextField, 'العدد'), '50');
      await tester.tap(find.widgetWithText(FilledButton, 'إضافة'));
      await tester.pumpAndSettle();
      await settleCamera(tester);
    }

    testWidgets(
        'an accept, scanned or typed, plays its tone and pulse once the row '
        'is added', (tester) async {
      await openScreen(tester, playing: const ScanSignals());

      await show(tester, bale(1));
      expect(played, [
        'tone accepted, 1 rows',
        'vibrate HapticFeedbackType.mediumImpact, 1 rows',
      ]);

      played.clear();
      await typeBale(tester, 2);
      expect(played, [
        'tone accepted, 2 rows',
        'vibrate HapticFeedbackType.mediumImpact, 2 rows',
      ]);
    });

    testWidgets(
        'a row the record cannot take, scanned or typed, plays the '
        'refusal\'s tone and pulse, never the accept\'s', (tester) async {
      final before = DExceptionReporter.instance;
      DExceptionReporter.instance = _Reporter();
      addTearDown(() => DExceptionReporter.instance = before);
      await openScreen(tester, playing: const ScanSignals());
      // The repeat's events closed under the screen: adding a row throws.
      rows.repeat.collectionChanges;
      rows.repeat.closeCollectionEvents();

      await show(tester, bale(1));
      expect(played, ['tone refused, 0 rows', 'vibrate null, 0 rows']);

      played.clear();
      await typeBale(tester, 2);
      expect(played, ['tone refused, 0 rows', 'vibrate null, 0 rows']);
    });
  });

  testWidgets(
      'a double tap opens one thing over the camera: «كتابة الرمز» one '
      'typed entry, a row one sheet', (tester) async {
    await openScreen(tester, stored: [
      receiptRow('b1', baleWith(sscc(1)), 50),
    ]);
    final navigator = tester.state<NavigatorState>(find.byType(Navigator));
    // The camera takes 300 ms to stop, as a phone's may: the second tap of
    // a double tap, 100 ms after the first, comes before anything opens.
    platform().stopTakes = const Duration(milliseconds: 300);

    final type = find.widgetWithText(OutlinedButton, 'كتابة الرمز');
    await tester.tap(type);
    await tester.pump(const Duration(milliseconds: 100));
    await tester.tap(type);
    await tester.pumpAndSettle();
    expect(find.byType(TypedEntryDialog), findsOneWidget);
    navigator.pop();
    await tester.pumpAndSettle();
    await settleCamera(tester);
    expect(find.byType(TypedEntryDialog), findsNothing);

    await tester.tap(rowTile(baleHead(1)));
    await tester.pump(const Duration(milliseconds: 100));
    await tester.tap(rowTile(baleHead(1)));
    await tester.pumpAndSettle();
    expect(find.byType(ScannedRowSheet), findsOneWidget);
    navigator.pop();
    await tester.pumpAndSettle();
    await settleCamera(tester);
    expect(find.byType(ScannedRowSheet), findsNothing);
    expect(find.byType(ContinuousScanScreen), findsOneWidget);
  });

  for (final opening in ['«كتابة الرمز»', 'a row']) {
    testWidgets(
        '$opening, then «إنهاء» before the camera has stopped: back on the '
        'record, with nothing opened over it', (tester) async {
      await openScreen(tester, stored: [
        receiptRow('b1', baleWith(sscc(1)), 50),
      ]);
      // The camera takes 300 ms to stop, as a phone's may: «إنهاء» comes
      // before what the first tap opens.
      platform().stopTakes = const Duration(milliseconds: 300);

      await tester.tap(opening == 'a row'
          ? rowTile(baleHead(1))
          : find.widgetWithText(OutlinedButton, 'كتابة الرمز'));
      await tester.pump(const Duration(milliseconds: 100));
      await tester.tap(find.widgetWithText(FilledButton, 'إنهاء'));
      await tester.pumpAndSettle();
      await settle(tester);
      await tester.pumpAndSettle();

      expect(find.byType(ContinuousScanScreen), findsNothing);
      expect(find.text('the record'), findsOneWidget);
      expect(find.byType(TypedEntryDialog), findsNothing);
      expect(find.byType(ScannedRowSheet), findsNothing);
    });
  }

  testWidgets(
      'a double tap on a row, the camera quick to stop: the second tap, on '
      'the barrier of the sheet the first opened, leaves it open; a tap '
      'there later closes it, and back and a drag down as ever',
      (tester) async {
    await openScreen(tester, stored: [
      receiptRow('b1', baleWith(sscc(1)), 50),
    ]);
    final row = tester.getCenter(rowTile(baleHead(1)));
    final sheet = find.byType(ScannedRowSheet);
    Future<void> closed() async {
      await tester.pumpAndSettle();
      expect(sheet, findsNothing);
      await settleCamera(tester);
    }

    // The camera stops at once: the second tap, 100 ms after the first,
    // comes once the sheet is coming up.
    await tester.tapAt(row);
    await tester.pump(const Duration(milliseconds: 100));
    expect(tester.getRect(find.byType(BottomSheet)).top, greaterThan(row.dy),
        reason: 'the second tap lands on the barrier');
    await tester.tapAt(row);
    await tester.pumpAndSettle();
    expect(sheet, findsOneWidget);

    // A double tap's time later, a tap on the barrier closes the sheet.
    await tester.pump(kDoubleTapTimeout);
    await tester.tapAt(const Offset(180, 20));
    await closed();

    // Within that time, back closes it, and so does a drag down.
    await tester.tapAt(row);
    await tester.pump(const Duration(milliseconds: 100));
    expect(sheet, findsOneWidget);
    await tester.binding.handlePopRoute();
    await closed();
    expect(find.byType(ContinuousScanScreen), findsOneWidget);

    await tester.tapAt(row);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 260));
    await tester.flingFrom(
        tester.getRect(find.byType(BottomSheet)).topCenter +
            const Offset(0, 12),
        const Offset(0, 300),
        1000);
    await closed();
  });

  testWidgets(
      'closed, the screen leaves the rows no handler of its own: a save '
      'failing after it is logged, not reported through a screen gone',
      (tester) async {
    await openScreen(tester);
    expect(rows.onSaveError, isNotNull);

    await tester.tap(find.widgetWithText(FilledButton, 'إنهاء'));
    await tester.pumpAndSettle();
    await settle(tester);
    expect(find.byType(ContinuousScanScreen), findsNothing);
    expect(rows.onSaveError, isNull);
  });

  testWidgets(
      'S8, S6: a code typed while the camera rests ends the rest: the camera '
      'reads again, and the strip shows the row added, with its undo',
      (tester) async {
    await openScreen(tester);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.hidden);
    await tester.pump();
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await tester.pump();
    expect(find.text('المسح متوقف لتوفير البطارية.'), findsOneWidget);
    final starts = platform().starts;

    await tester.tap(find.widgetWithText(OutlinedButton, 'كتابة الرمز'));
    await tester.pumpAndSettle();
    await tester.enterText(
        find.widgetWithText(TextField, 'رقم بندل'), '069733253918768274');
    await tester.enterText(find.widgetWithText(TextField, 'العدد'), '50');
    await tester.tap(find.widgetWithText(FilledButton, 'إضافة'));
    await tester.pumpAndSettle();
    await settleCamera(tester);

    expect(rows.rows, hasLength(1));
    expect(find.text('المسح متوقف لتوفير البطارية.'), findsNothing);
    expect(platform().starts, starts + 1, reason: 'reading again');
    expect(find.textContaining('أُضيف'), findsOneWidget);
    expect(find.widgetWithText(TextButton, 'تراجع'), findsOneWidget);
  });

  testWidgets(
      'S3, S4: a row\'s tint, added or duplicate, fades out over 600 ms '
      'after its second, in place', (tester) async {
    await openScreen(tester, stored: [
      receiptRow('b1', baleWith(sscc(1)), 50),
    ]);
    final colors =
        Theme.of(tester.element(find.byType(CustomScrollView))).colorScheme;
    Color background(int bale) {
      final tile = find.ancestor(
          of: find.text(baleHead(bale)),
          matching: find.byType(AnimatedContainer));
      final box =
          find.descendant(of: tile, matching: find.byType(DecoratedBox));
      return (tester.widget<DecoratedBox>(box.first).decoration
              as BoxDecoration)
          .color!;
    }

    // Bale 2 added; bale 1, stored, scanned again.
    for (final (label, i, tint) in [
      ('added', 2, colors.primaryContainer.withValues(alpha: 0.28)),
      ('duplicate', 1, colors.tertiaryContainer.withValues(alpha: 0.35)),
    ]) {
      await show(tester, bale(i));
      final tinted = Color.alphaBlend(tint, colors.surface);
      expect(background(i), tinted, reason: label);
      await wait(tester, ContinuousScanScreen.tintFor);
      await wait(tester, const Duration(milliseconds: 300));
      final halfway = background(i);
      expect(halfway, isNot(colors.surface), reason: '$label: fading');
      expect(halfway, isNot(tinted), reason: '$label: fading');
      await wait(tester, const Duration(milliseconds: 400));
      expect(background(i), colors.surface, reason: '$label: faded');
    }
  });

  testWidgets(
      'S10: a camera not allowed shows its panel in the band; the list, the '
      'counter and typed entry still work', (tester) async {
    platform().startError = const MobileScannerException(
        errorCode: MobileScannerErrorCode.permissionDenied);
    await openScreen(tester, stored: [
      receiptRow('b1', baleWith(sscc(1)), 50),
    ]);
    expect(find.text('لم يُسمح بالكاميرا'), findsOneWidget);
    expect(find.text('الإجمالي'), findsOneWidget);
    expect(rowTile(baleHead(1)), findsOneWidget);
    expect(find.widgetWithText(OutlinedButton, 'كتابة الرمز'), findsOneWidget);
  });

  testWidgets(
      'S10 at text 2.0 on a 360 x 640 phone (568 dp): a panel taller than '
      'the band shows its scrollbar, and scrolls to its actions',
      (tester) async {
    platform().startError = const MobileScannerException(
        errorCode: MobileScannerErrorCode.permissionDenied);
    await openScreen(tester,
        textScale: 2,
        realFonts: true,
        screen: small,
        stored: [receiptRow('b1', baleWith(sscc(1)), 50)]);
    final panel = find.byType(ScanFailurePanel);
    final scrollbar =
        find.descendant(of: panel, matching: find.byType(Scrollbar));
    expect(scrollbar, findsOneWidget);
    expect(tester.widget<Scrollbar>(scrollbar).thumbVisibility, isTrue);

    await tester.drag(
        find.descendant(of: panel, matching: find.byType(Scrollable)),
        const Offset(0, -600));
    await tester.pump();
    final band = tester.getRect(panel);
    final retry = tester.getRect(
        find.descendant(of: panel, matching: find.text('إعادة المحاولة')));
    expect(band.top <= retry.top && retry.bottom <= band.bottom, isTrue,
        reason: '$retry in $band');
  });

  testWidgets(
      'S10: the reader not loading shows its panel in the band; nothing can '
      'read a typed code either, so «كتابة الرمز» goes; the rows stay',
      (tester) async {
    await openScreen(tester,
        reader: ScannedCodeReader.failingToLoad(StateError('no library')),
        stored: [receiptRow('b1', baleWith(sscc(1)), 50)]);
    expect(find.text('تعذّر تشغيل القارئ'), findsOneWidget);
    expect(find.widgetWithText(OutlinedButton, 'كتابة الرمز'), findsNothing);
    expect(find.widgetWithText(FilledButton, 'إنهاء'), findsOneWidget);
    expect(rowTile(ltr(baleWith(sscc(1)))), findsOneWidget,
        reason: 'a code the phone cannot read shows as stored');
    expect(platform().starts, 0);
  });

  testWidgets(
      'S11, T6: the counter reads the total of the expected; «إنهاء» returns '
      'to the record once the saves are done, as back does', (tester) async {
    await openScreen(tester, expected: 607, stored: [
      for (var i = 1; i <= 11; i++) receiptRow('b$i', baleWith(sscc(i)), 50),
      receiptRow('b12', baleWith(sscc(12)), 46),
      for (var i = 1; i <= 7; i++) receiptRow('n$i', netWith(serialOf(i)), 1),
    ]);
    expect(find.textContaining('603'), findsWidgets);
    expect(find.textContaining('من\u00A0${ltr(607)}'), findsOneWidget);

    await show(tester, net(serialOf(8)));
    await tester.tap(find.widgetWithText(FilledButton, 'إنهاء'));
    await tester.pump();
    await settle(tester);
    await tester.pumpAndSettle();
    expect(find.text('the record'), findsOneWidget);
    expect((await tester.runAsync(() => storedRows(db))), hasLength(20));

    await tester.tap(find.text('the record'));
    await tester.pumpAndSettle();
    await settleCamera(tester);
    await tester.tap(find.byType(BackButton));
    await tester.pump();
    await settle(tester);
    await tester.pumpAndSettle();
    expect(find.text('the record'), findsOneWidget);
  });

  testWidgets(
      '«ناقص»: a row needing a field the scan cannot fill says so in the '
      'error colour, and opens in the row editor', (tester) async {
    await openScreen(tester, rowFields: {'pallet': 'Text'});
    await show(tester, bale(1));
    await wait(tester, const Duration(seconds: 5));

    final missing = find.textContaining('ناقص: الحقل pallet');
    expect(missing, findsOneWidget);
    await tester.tap(missing);
    await tester.pumpAndSettle();
    expect(find.byType(EditRowScreen), findsOneWidget);
  });

  testWidgets(
      'on a 360 x 640 phone (568 dp), the count stays in view, and the band '
      'and the bottom bar, while the list scrolls', (tester) async {
    await openScreen(tester, expected: 607, screen: small, stored: [
      for (var i = 1; i <= 19; i++) receiptRow('b$i', baleWith(sscc(i)), 50),
    ]);
    final counter = tester.getRect(find.text('الإجمالي'));
    final band = tester.getRect(find.byType(LabelScannerView));
    final finish = tester.getRect(find.widgetWithText(FilledButton, 'إنهاء'));
    await tester.drag(find.byType(CustomScrollView), const Offset(0, -600));
    await tester.pumpAndSettle();
    expect(tester.getRect(find.text('الإجمالي')), counter);
    expect(tester.getRect(find.byType(LabelScannerView)), band);
    expect(tester.getRect(find.widgetWithText(FilledButton, 'إنهاء')), finish);
    expect(finish.height, greaterThanOrEqualTo(48));
  });
}

class _Reporter implements DExceptionReporter {
  final reported = <Object>[];

  @override
  void report(Object error,
          {StackTrace? stackTrace, bool showToUser = false}) =>
      reported.add(error);
}

class _Signals extends ScanSignals {
  final played = <String>[];

  @override
  Future<void> accepted() async => played.add('accepted');

  @override
  Future<void> refused() async => played.add('refused');

  @override
  Future<void> duplicate() async => played.add('duplicate');
}
