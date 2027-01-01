import 'dart:async';

import 'package:datarunmobile/core/form/element_template/scan_settings.dart';
import 'package:datarunmobile/core/logging/new_app_logging.dart';
import 'package:datarunmobile/features/scanned_code/application/scan_session.dart';
import 'package:datarunmobile/features/scanned_code/presentation/label_scanner_controller.dart';
import 'package:datarunmobile/features/scanned_code/presentation/label_scanner_view.dart';
import 'package:datarunmobile/features/scanned_code/presentation/scan_platform.dart';
import 'package:datarunmobile/features/scanned_code/presentation/scan_signals.dart';
import 'package:datarunmobile/features/scanned_code/presentation/scan_words.dart';
import 'package:datarunmobile/generated/l10n.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mobile_scanner/mobile_scanner.dart';
import 'package:scanned_code/scanned_code.dart';

import 'support/fake_scanner_platform.dart';
import 'support/itn_labels.dart';

/// The camera and what it reads, as a scan screen uses it (scan-flow
/// design 1.2-1.4 and 1.8): the camera's settings, accepts that leave the
/// camera reading, the strip and its timing, the signals, and the panels
/// that replace the camera.
void main() {
  setUpAll(() => S.load(const Locale('ar')));
  final platform = useFakeScanner();

  late DateTime now;
  late _Signals signals;
  late List<String> accepted;

  /// Whether the screen takes each code accepted: a record that cannot add
  /// its row does not.
  late bool taking;

  setUp(() {
    now = DateTime(2026, 12, 29, 9);
    signals = _Signals();
    accepted = [];
    taking = true;
  });

  const baleWords = ScanSettings(
    levelLabels: {
      'LOGISTIC_UNIT': {'ar': 'بندل'},
      'TRADE_ITEM': {'ar': 'ناموسية'},
    },
    fills: ScanFills(count: 'nets'),
  );

  /// The controllers disposed already: [close] disposes one, and the
  /// tear-down any other, so a test that fails before its [close] leaves no
  /// lifecycle observer registered for the next.
  final disposed = Set<LabelScannerController>.identity();
  void disposeOnce(LabelScannerController controller) {
    if (disposed.add(controller)) controller.dispose();
  }

  /// The screen's side of an accept: the code handed over, and whether it
  /// was taken.
  bool take(NormalizedCode code) {
    accepted.add(code.value);
    return taking;
  }

  Future<LabelScannerController> pumpScanner(
    WidgetTester tester, {
    ScanSettings settings = baleWords,
    ScannedCodeReader? reader,
    DuplicateRow? duplicateRow,
    OpenTypedEntry? onType,
    bool settle = true,
    Duration? restAfter,
    Duration? acceptedShownFor,
  }) async {
    final controller = LabelScannerController(
      settings: settings,
      onAccepted: take,
      reader: reader,
      duplicateRow: duplicateRow,
      signals: signals,
      now: () => now,
      restAfter: restAfter,
      acceptedShownFor: acceptedShownFor,
    );
    addTearDown(() => disposeOnce(controller));
    await tester.pumpWidget(MaterialApp(
      localizationsDelegates: const [
        S.delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      supportedLocales: S.delegate.supportedLocales,
      locale: const Locale('ar'),
      home: Scaffold(
        appBar: AppBar(actions: [ScanTorchButton(controller: controller)]),
        body: LabelScannerView(
          controller: controller,
          words: ScanWords(settings, 'ar'),
          onType: onType,
        ),
      ),
    ));
    if (settle) await settleCamera(tester);
    return controller;
  }

  /// Sends a frame, then lets the screen show what it made: the frame
  /// arrives on the pump's last microtasks, and the next pump draws.
  Future<void> frame(WidgetTester tester, List<String> symbols) async {
    platform().frame(symbols);
    await tester.pump();
    await tester.pump();
  }

  /// Keeps [symbols] in view for [duration]: the camera sends a frame of
  /// them every 250 ms while they stay.
  Future<void> hold(
      WidgetTester tester, List<String> symbols, Duration duration) async {
    const every = Duration(milliseconds: 250);
    for (var held = Duration.zero; held < duration; held += every) {
      now = now.add(every);
      platform().frame(symbols);
      await tester.pump(every);
    }
    await tester.pump();
  }

  Future<void> wait(WidgetTester tester, Duration duration) async {
    now = now.add(duration);
    await tester.pump(duration);
  }

  Future<void> close(
      WidgetTester tester, LabelScannerController controller) async {
    await tester.pumpWidget(const SizedBox());
    disposeOnce(controller);
  }

  testWidgets(
      'the camera starts once, set for labels: GS1-128 and DataMatrix only, '
      'at 1920 x 1080, reading its whole picture: it is given no scan '
      'window, and the frame is drawn', (tester) async {
    final errors = <Object>[];
    late LabelScannerController controller;
    await runZonedGuarded(() async {
      controller = await pumpScanner(tester);
    }, (error, _) => errors.add(error));

    expect(platform().starts, 1);
    expect(errors, isEmpty);
    final options = platform().startOptions.single;
    expect(options.formats, [BarcodeFormat.code128, BarcodeFormat.dataMatrix]);
    expect(options.cameraResolution, const Size(1920, 1080));
    // A scan window would drop every code not wholly inside it
    // (mobile_scanner 7.2.0 on Android), a bale's two long strips with it.
    expect(tester.widget<MobileScanner>(find.byType(MobileScanner)).scanWindow,
        isNull);
    expect(platform().scanWindows.whereType<Rect>(), isEmpty);
    final view = tester.getSize(find.byType(LabelScannerView));
    final frame = LabelScannerView.frameIn(view);
    expect(
        find.byType(LabelScannerView),
        paints
          ..rrect(
              rrect: RRect.fromRectAndRadius(frame, const Radius.circular(6))));
    expect(find.text('وجّه الكاميرا إلى الملصق'), findsOneWidget);
    await close(tester, controller);
  });

  group('what the frame holds (scan-flow design 2.2)', () {
    // A 360 x 640 dp view under the app bar, of the 1080 x 1920 picture:
    // 3 px a dp, no crop. Its frame, 328 x 150 dp centred at 40 %, is
    // (16, 181)-(344, 331) dp: x 48..1032, y 543..993 px of the picture.
    Future<LabelScannerController> pumpPhone(WidgetTester tester) async {
      tester.view.devicePixelRatio = 3;
      tester.view.physicalSize = const Size(360, 56 + 640) * 3;
      addTearDown(tester.view.reset);
      final controller = await pumpScanner(tester);
      expect(
          tester.getSize(find.byType(LabelScannerView)), const Size(360, 640));
      return controller;
    }

    ({String raw, List<Offset> corners}) at(String raw, Rect box) =>
        (raw: raw, corners: cornersOf(box));

    /// A bale held close: its content strip across the picture, its centre
    /// in the frame; its number strip under the frame, outside it.
    final closeBale = [
      at(baleContentStrip, const Rect.fromLTRB(0, 740, 1080, 820)),
      at(baleNumberStrip, const Rect.fromLTRB(290, 1060, 790, 1140)),
    ];

    String net(String serial) => netSymbol.replaceFirst('032561AD7', serial);

    Future<void> placed(WidgetTester tester,
        List<({String raw, List<Offset> corners})> seen) async {
      platform().placed(seen);
      await tester.pump();
      await tester.pump();
    }

    Future<void> holdPlaced(
        WidgetTester tester,
        List<({String raw, List<Offset> corners})> seen,
        Duration duration) async {
      const every = Duration(milliseconds: 250);
      for (var held = Duration.zero; held < duration; held += every) {
        now = now.add(every);
        platform().placed(seen);
        await tester.pump(every);
      }
      await tester.pump();
    }

    testWidgets(
        'a bale held close, its bars out of the frame on both sides and its '
        'number strip under it: one label, accepted', (tester) async {
      final controller = await pumpPhone(tester);
      await placed(tester, closeBale);
      expect(accepted, [baleCode]);
      expect(signals.played, ['accepted']);
      await close(tester, controller);
    });

    testWidgets(
        'a net whose centre is in the frame, its corners past the frame\'s '
        'foot: accepted', (tester) async {
      final controller = await pumpPhone(tester);
      await placed(tester, [
        at(
            netSymbol,
            Rect.fromCenter(
                center: const Offset(540, 985), width: 60, height: 60)),
      ]);
      expect(accepted, [netCode]);
      await close(tester, controller);
    });

    testWidgets(
        'a pile of nets: the one in the frame is accepted, those around it '
        'in view are not', (tester) async {
      final controller = await pumpPhone(tester);
      await placed(tester, [
        for (final (serial, y) in [
          ('032561AA1', 300.0),
          ('032561AD7', 768.0),
          ('032561AA2', 1300.0),
        ])
          at(net(serial),
              Rect.fromCenter(center: Offset(540, y), width: 120, height: 120)),
      ]);
      expect(accepted, [netCode]);
      await close(tester, controller);
    });

    testWidgets(
        'two bale labels side by side in the frame: more than one label '
        '(H2), and nothing is accepted', (tester) async {
      final controller = await pumpPhone(tester);
      await placed(tester, [
        at(baleContentStrip, const Rect.fromLTRB(60, 600, 520, 640)),
        at(baleNumberStrip, const Rect.fromLTRB(150, 880, 430, 920)),
        at(baleContentStrip, const Rect.fromLTRB(560, 600, 1020, 640)),
        at(otherBaleNumberStrip, const Rect.fromLTRB(650, 880, 930, 920)),
      ]);
      expect(accepted, isEmpty);
      expect(find.text('يظهر أكثر من ملصق. قرّب الكاميرا من ملصق واحد.'),
          findsOneWidget);
      await close(tester, controller);
    });

    testWidgets(
        'a bale whose number strip is out of view: H1, then after 3 s R4, as '
        'before', (tester) async {
      final controller = await pumpPhone(tester);
      await placed(tester, [closeBale.first]);
      expect(find.text('اجعل الباركودين معًا داخل الإطار'), findsOneWidget);
      await holdPlaced(tester, [closeBale.first], const Duration(seconds: 3));
      expect(controller.message,
          isA<RefusalMessage>().having((message) => message.refused.refusal,
              'refusal', Refusal.baleNumberMissing));
      expect(find.text('اجعل الباركودين معًا داخل الإطار، أو اكتب الرمز.'),
          findsOneWidget);
      expect(accepted, isEmpty);
      await close(tester, controller);
    });

    testWidgets(
        'a barcode that leaves the frame but stays in view: its hint goes, '
        'as when it leaves the view; codes outside the frame alone read as '
        'nothing, so H3 comes after 8 s', (tester) async {
      final controller = await pumpPhone(tester);
      final content = [closeBale.first];
      await holdPlaced(tester, content, const Duration(seconds: 1));
      expect(find.text('اجعل الباركودين معًا داخل الإطار'), findsOneWidget);
      final above = [
        at(baleContentStrip, const Rect.fromLTRB(0, 300, 1080, 380)),
      ];
      await holdPlaced(tester, above, const Duration(milliseconds: 1500));
      expect(find.text('وجّه الكاميرا إلى الملصق'), findsOneWidget);
      await holdPlaced(tester, above, const Duration(seconds: 8));
      expect(find.text('لا يُقرأ الملصق؟ جرّب الإضاءة، أو اكتب الرمز.'),
          findsOneWidget);
      await close(tester, controller);
    });

    testWidgets(
        'the frame is where the view draws it now: grown shorter, the view '
        'lowers the frame in the picture, and a net only in the old frame '
        'is not read, one in the new frame is', (tester) async {
      final controller = await pumpPhone(tester);
      // 360 x 480 dp: the picture 640 dp tall, cropped 80 dp above; the
      // frame (16, 117)-(344, 267) dp is y 591..1041 px.
      tester.view.physicalSize = const Size(360, 56 + 480) * 3;
      await tester.pump();
      await tester.pump();
      expect(
          tester.getSize(find.byType(LabelScannerView)), const Size(360, 480));
      await placed(tester, [
        at(
            net('032561AA1'),
            Rect.fromCenter(
                center: const Offset(540, 560), width: 20, height: 20)),
      ]);
      expect(accepted, isEmpty);
      await placed(tester, [
        at(
            netSymbol,
            Rect.fromCenter(
                center: const Offset(540, 1020), width: 20, height: 20)),
      ]);
      expect(accepted, [netCode]);
      await close(tester, controller);
    });
  });

  testWidgets(
      'a bale\'s two strips in one frame: accepted with its signal and the '
      'flash, and the camera reads on to the next label', (tester) async {
    final controller = await pumpScanner(tester);

    await frame(tester, [baleNumberStrip, baleContentStrip]);

    expect(accepted, [baleCode]);
    expect(signals.played, ['accepted']);
    expect(controller.flashing, isTrue);

    await wait(tester, const Duration(milliseconds: 300));
    expect(controller.flashing, isFalse);

    await frame(tester, [netSymbol]);
    expect(accepted, [baleCode, netCode]);
    expect(platform().stops, 0);
    expect(controller.message, const HintMessage(ScanHint.aim),
        reason: 'no accepted strip without acceptedShownFor');
    await close(tester, controller);
  });

  testWidgets(
      'a code its screen cannot take: handed over, then the refusal\'s '
      'signal, and neither the flash nor the accepted strip', (tester) async {
    final controller =
        await pumpScanner(tester, acceptedShownFor: const Duration(seconds: 5));
    taking = false;

    await frame(tester, [baleNumberStrip, baleContentStrip]);

    expect(accepted, [baleCode]);
    expect(signals.played, ['refused']);
    expect(controller.flashing, isFalse);
    expect(controller.message, const HintMessage(ScanHint.aim));
    await close(tester, controller);
  });

  group('the accepted strip (scan-flow design S3)', () {
    const shown = Duration(seconds: 5);

    testWidgets(
        'an accept shows its strip for 5 s while the label stays in view, '
        'then the resting hint', (tester) async {
      final controller = await pumpScanner(tester, acceptedShownFor: shown);

      await frame(tester, [netSymbol]);
      final message = controller.message as AcceptedMessage;
      expect(message.code.value, netCode);
      expect(message.method, EntryMethod.scanned);

      await hold(tester, [netSymbol], const Duration(seconds: 4));
      expect(controller.message, same(message),
          reason: 'the label just accepted, still in view, is no event');
      await wait(tester, const Duration(seconds: 1));
      expect(controller.message, const HintMessage(ScanHint.aim));
      await close(tester, controller);
    });

    testWidgets('the next event replaces it before its 5 s are up',
        (tester) async {
      final controller = await pumpScanner(tester,
          acceptedShownFor: shown,
          settings: const ScanSettings(gtins: ['06973325391877']));

      await frame(tester, [netSymbol]);
      expect(controller.message, isA<AcceptedMessage>());
      await wait(tester, const Duration(seconds: 4));
      await frame(tester, [baleNumberStrip]);
      expect(controller.message, const HintMessage(ScanHint.bothBarcodes));

      await frame(tester, [baleNumberStrip, baleContentStrip]);
      expect((controller.message as AcceptedMessage).code.value, baleCode);
      await frame(tester, [']C100069733253918768275']);
      expect(controller.message, isA<RefusalMessage>());
      await close(tester, controller);
    });

    testWidgets(
        'a code typed shows the same strip, marked typed; cleared, the '
        'resting hint at once', (tester) async {
      final controller = await pumpScanner(tester, acceptedShownFor: shown);
      final typed =
          (ScannedCodeReader().readTyped('(00)069733253918768274') as CodeRead)
              .code;

      controller.showAccepted(typed, EntryMethod.typed);
      await tester.pump();
      final message = controller.message as AcceptedMessage;
      expect(message.code, typed);
      expect(message.method, EntryMethod.typed);
      expect(signals.played, isEmpty,
          reason: 'the screen that added the row plays its signal');

      controller.clearMessage();
      expect(controller.message, const HintMessage(ScanHint.aim));
      await wait(tester, const Duration(seconds: 6));
      expect(controller.message, const HintMessage(ScanHint.aim));
      await close(tester, controller);
    });
  });

  testWidgets(
      'a refusal shows its strip with the refused signal for 3 s, then the '
      'resting hint; the camera keeps reading under it', (tester) async {
    final controller = await pumpScanner(
      tester,
      settings: const ScanSettings(gtins: ['00000000000017']),
    );

    await frame(tester, [netSymbol]);

    expect(find.text('صنف آخر'), findsOneWidget);
    expect(find.text('ليس من أصناف هذه الاستمارة. ضعه جانبًا.'),
        findsOneWidget);
    expect(signals.played, ['refused']);

    await wait(tester, const Duration(seconds: 3));
    expect(find.text('صنف آخر'), findsNothing);
    expect(find.text('وجّه الكاميرا إلى الملصق'), findsOneWidget);
    expect(accepted, isEmpty);
    await close(tester, controller);
  });

  testWidgets(
      'a new event replaces a refusal\'s strip before its 3 s are up',
      (tester) async {
    final controller = await pumpScanner(
      tester,
      settings: const ScanSettings(accepts: ['LOGISTIC_UNIT'], levelLabels: {
        'LOGISTIC_UNIT': {'ar': 'بندل'},
      }),
    );

    await frame(tester, [netSymbol]);
    expect(find.text('ليس ملصق بندل'), findsOneWidget);
    expect(find.text('المقبول في هذه الاستمارة: بندل.'), findsOneWidget);

    await wait(tester, const Duration(seconds: 1));
    await frame(tester, [baleContentStrip]);
    expect(find.text('ليس ملصق بندل'), findsNothing);
    expect(find.text('اجعل الباركودين معًا داخل الإطار'), findsOneWidget);
    await close(tester, controller);
  });

  testWidgets(
      'one strip of a bale: H1 at once; after 3 s R4b, with no signal, '
      'staying while nothing new is read', (tester) async {
    final controller = await pumpScanner(tester);

    await frame(tester, [baleNumberStrip]);
    expect(find.text('اجعل الباركودين معًا داخل الإطار'), findsOneWidget);

    await hold(tester, [baleNumberStrip], const Duration(seconds: 3));
    expect(find.text('لم يُقرأ عدد بندل'), findsOneWidget);
    expect(controller.message, isA<RefusalMessage>());

    await wait(tester, const Duration(seconds: 10));
    expect(find.text('لم يُقرأ عدد بندل'), findsOneWidget);
    expect(signals.played, isEmpty);
    await close(tester, controller);
  });

  testWidgets(
      'R4b\'s «كتابة العدد» opens typed entry with the bale number read; '
      'R4\'s «كتابة الرمز» with none', (tester) async {
    final typed = <String?>[];
    final controller = await pumpScanner(tester,
        onType: ({baleNumber}) => typed.add(baleNumber?.value ?? 'empty'));

    await frame(tester, [baleNumberStrip]);
    await hold(tester, [baleNumberStrip], const Duration(seconds: 3));
    await tester.tap(find.widgetWithText(TextButton, 'كتابة العدد'));
    await tester.pump();
    expect(typed, ['(00)069733253918768274']);

    await wait(tester, const Duration(seconds: 4));
    await frame(tester, [baleContentStrip]);
    await hold(tester, [baleContentStrip], const Duration(seconds: 3));
    await tester.tap(find.widgetWithText(TextButton, 'كتابة الرمز'));
    await tester.pump();
    expect(typed, ['(00)069733253918768274', 'empty']);
    await close(tester, controller);
  });

  testWidgets(
      'R4b for a field that fills no count: no count to type, so its way out '
      'is «كتابة الرمز», with the bale number read', (tester) async {
    final typed = <String?>[];
    final controller = await pumpScanner(tester,
        settings: const ScanSettings(levelLabels: {
          'LOGISTIC_UNIT': {'ar': 'بندل'},
        }),
        onType: ({baleNumber}) => typed.add(baleNumber?.value));

    await frame(tester, [baleNumberStrip]);
    await hold(tester, [baleNumberStrip], const Duration(seconds: 3));
    expect(find.text('لم يُقرأ عدد بندل'), findsOneWidget);
    expect(find.text('اجعل الباركودين معًا داخل الإطار، أو اكتب الرمز.'),
        findsOneWidget);
    expect(find.widgetWithText(TextButton, 'كتابة العدد'), findsNothing);
    await tester.tap(find.widgetWithText(TextButton, 'كتابة الرمز'));
    await tester.pump();
    expect(typed, ['(00)069733253918768274']);
    await close(tester, controller);
  });

  testWidgets(
      'a hint leaves with its cause: the resting hint once nothing is read',
      (tester) async {
    final controller = await pumpScanner(tester);

    await frame(tester, [baleNumberStrip, otherBaleNumberStrip]);
    expect(find.text('يظهر أكثر من ملصق. قرّب الكاميرا من ملصق واحد.'),
        findsOneWidget);

    await wait(tester, const Duration(seconds: 1));
    expect(find.text('وجّه الكاميرا إلى الملصق'), findsOneWidget);
    await close(tester, controller);
  });

  testWidgets(
      'a label already in the record: the duplicate strip with its row and '
      'two pulses', (tester) async {
    final controller = await pumpScanner(
      tester,
      duplicateRow: (code) => code.value == netCode ? 3 : null,
    );

    await frame(tester, [netSymbol]);

    expect(find.text('مكرر'), findsOneWidget);
    expect(find.text('هذا الملصق مُضاف من قبل في الصف 3.'), findsOneWidget);
    expect(signals.played, ['duplicate']);
    expect(accepted, isEmpty);
    await close(tester, controller);
  });

  testWidgets('nothing read for 8 s: H3, until a frame is read',
      (tester) async {
    final controller = await pumpScanner(tester);

    await wait(tester, const Duration(seconds: 8));
    expect(find.text('لا يُقرأ الملصق؟ جرّب الإضاءة، أو اكتب الرمز.'), findsOneWidget);

    await frame(tester, [baleContentStrip]);
    expect(find.text('لا يُقرأ الملصق؟ جرّب الإضاءة، أو اكتب الرمز.'), findsNothing);
    await close(tester, controller);
  });

  testWidgets('a barcode without GS1 data alone for 2 s: R2', (tester) async {
    final controller = await pumpScanner(tester);

    await frame(tester, ['ABC-123']);
    expect(find.text('ليس ملصق بندل أو ناموسية'), findsNothing);
    await hold(tester, ['ABC-123'], const Duration(seconds: 2));
    expect(find.text('ليس ملصق بندل أو ناموسية'), findsOneWidget);
    expect(find.text('وجّه الكاميرا إلى ملصق بندل أو ناموسية.'),
        findsOneWidget);
    await close(tester, controller);
  });

  testWidgets(
      'symbols of other kinds, or without a value, are not read',
      (tester) async {
    final controller = await pumpScanner(tester);

    platform().barcodes(const [
      Barcode(rawValue: '0123456789012', format: BarcodeFormat.ean13),
      Barcode(format: BarcodeFormat.code128),
    ]);
    await tester.pump();
    await tester.pump();
    await wait(tester, const Duration(seconds: 3));
    platform().barcodes(const [
      Barcode(rawValue: '0123456789012', format: BarcodeFormat.ean13),
    ]);
    await tester.pump();

    expect(controller.message, const HintMessage(ScanHint.aim));
    expect(signals.played, isEmpty);
    await close(tester, controller);
  });

  testWidgets('paused, it reads nothing and stops the camera; resumed, both '
      'start again', (tester) async {
    final controller = await pumpScanner(tester);

    await controller.pause(ScanPause.typedEntry);
    await tester.pump();
    await frame(tester, [netSymbol]);
    expect(accepted, isEmpty);
    expect(platform().stops, 1);

    unawaited(controller.resume(ScanPause.typedEntry));
    await settleCamera(tester);
    await frame(tester, [netSymbol]);
    expect(accepted, [netCode]);
    expect(platform().starts, 2);
    await close(tester, controller);
  });

  group('the rest (scan-flow design S8)', () {
    const rest = Duration(seconds: 30);

    testWidgets(
        '30 s without a read: the camera rests, stopped, and reads nothing '
        'until resumed from the rest; then H3 waits its 8 s again',
        (tester) async {
      final controller = await pumpScanner(tester, restAfter: rest);

      await wait(tester, const Duration(seconds: 29));
      expect(controller.paused, isFalse);
      await wait(tester, const Duration(seconds: 1));
      expect(controller.pauses, {ScanPause.rest});
      expect(platform().stops, 1);
      expect(controller.message, const HintMessage(ScanHint.aim));
      await frame(tester, [netSymbol]);
      expect(accepted, isEmpty);

      unawaited(controller.resume(ScanPause.rest));
      await settleCamera(tester);
      expect(controller.paused, isFalse);
      expect(platform().starts, 2);
      await wait(tester, const Duration(seconds: 7));
      expect(controller.message, const HintMessage(ScanHint.aim));
      await frame(tester, [netSymbol]);
      expect(accepted, [netCode]);
      await close(tester, controller);
    });

    testWidgets('each read starts the wait again', (tester) async {
      final controller = await pumpScanner(tester, restAfter: rest);

      await wait(tester, const Duration(seconds: 20));
      await frame(tester, [baleNumberStrip]);
      await wait(tester, const Duration(seconds: 20));
      expect(controller.paused, isFalse);
      await wait(tester, const Duration(seconds: 10));
      expect(controller.pauses, {ScanPause.rest});
      await close(tester, controller);
    });

    testWidgets(
        'without a rest set, as on the single-field screen, the camera '
        'never rests', (tester) async {
      final controller = await pumpScanner(tester);

      await wait(tester, const Duration(minutes: 2));
      expect(controller.paused, isFalse);
      expect(platform().stops, 0);
      await close(tester, controller);
    });

    testWidgets(
        'paused for typed entry, it does not rest; back from it, the wait '
        'starts again', (tester) async {
      final controller = await pumpScanner(tester, restAfter: rest);
      await controller.pause(ScanPause.typedEntry);
      await wait(tester, const Duration(minutes: 1));
      expect(controller.pauses, {ScanPause.typedEntry});

      unawaited(controller.resume(ScanPause.typedEntry));
      await settleCamera(tester);
      await wait(tester, const Duration(seconds: 29));
      expect(controller.paused, isFalse);
      await wait(tester, const Duration(seconds: 1));
      expect(controller.pauses, {ScanPause.rest});
      await close(tester, controller);
    });
  });

  /// The errors logged meanwhile, such as a camera call that threw.
  List<String> loggedErrors() {
    final errors = <String>[];
    final original = logger.logWriter;
    logger.logWriter = (message,
        {isError = false, required level, data, stackTrace, source}) {
      if (level == LogLevel.error) errors.add(message);
    };
    addTearDown(() => logger.logWriter = original);
    return errors;
  }

  testWidgets(
      'paused while the camera is still starting: once it runs it is stopped; '
      'resumed, it starts again and reads', (tester) async {
    final errors = loggedErrors();
    final controller = await pumpScanner(tester, settle: false);
    // «كتابة الرمز» tapped before the camera has started.
    expect(controller.camera.value.isRunning, isFalse);
    await controller.pause(ScanPause.typedEntry);
    await settleCamera(tester);

    expect(controller.paused, isTrue);
    expect(controller.camera.value.isRunning, isFalse,
        reason: 'stopped once its start ended');
    expect(platform().stops, 1);
    await frame(tester, [netSymbol]);
    expect(accepted, isEmpty);

    unawaited(controller.resume(ScanPause.typedEntry));
    await settleCamera(tester);
    expect(controller.camera.value.isRunning, isTrue);
    expect(platform().starts, 2);
    await frame(tester, [netSymbol]);
    expect(accepted, [netCode], reason: 'reading after the resume');
    expect(errors, isEmpty);
    await close(tester, controller);
  });

  testWidgets(
      'resumed while its start is still on: no second start, which would '
      'throw controllerInitializing', (tester) async {
    final errors = loggedErrors();
    final controller = await pumpScanner(tester, settle: false);
    await controller.pause(ScanPause.typedEntry);
    await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 5)));
    await tester.pump();
    expect(controller.camera.value.isStarting, isTrue);
    await controller.resume(ScanPause.typedEntry);
    await settleCamera(tester);

    expect(controller.paused, isFalse);
    expect(controller.camera.value.isRunning, isTrue);
    expect(platform().starts, 1);
    expect(platform().stops, 0);
    expect(errors, isEmpty);
    await close(tester, controller);
  });

  /// The app goes to the background (inactive, hidden, paused) or comes
  /// back (hidden, inactive, resumed), as Android reports it.
  Future<void> lifecycle(WidgetTester tester, {required bool back}) async {
    final states = back
        ? const [
            AppLifecycleState.hidden,
            AppLifecycleState.inactive,
            AppLifecycleState.resumed,
          ]
        : const [
            AppLifecycleState.inactive,
            AppLifecycleState.hidden,
            AppLifecycleState.paused,
          ];
    for (final state in states) {
      tester.binding.handleAppLifecycleStateChanged(state);
    }
    await tester.pump();
  }

  group('the app\'s lifecycle', () {
    tearDown(() {
      // The next test starts with the app in front.
      final binding = TestWidgetsFlutterBinding.instance;
      for (final state in const [
        AppLifecycleState.hidden,
        AppLifecycleState.inactive,
        AppLifecycleState.resumed,
      ]) {
        binding.handleAppLifecycleStateChanged(state);
      }
    });

    testWidgets(
        'in the background the camera stops; back, it starts and reads again',
        (tester) async {
      final controller = await pumpScanner(tester);

      await lifecycle(tester, back: false);
      expect(controller.pauses, {ScanPause.background});
      expect(platform().stops, 1);
      expect(controller.camera.value.isRunning, isFalse);

      await lifecycle(tester, back: true);
      await settleCamera(tester);
      expect(controller.paused, isFalse);
      expect(platform().starts, 2);
      await frame(tester, [netSymbol]);
      expect(accepted, [netCode]);
      await close(tester, controller);
    });

    testWidgets(
        'back from the background under typed entry, the camera stays paused '
        'until typed entry closes', (tester) async {
      final controller = await pumpScanner(tester);
      await controller.pause(ScanPause.typedEntry);
      await lifecycle(tester, back: false);
      expect(controller.pauses, {ScanPause.typedEntry, ScanPause.background});

      await lifecycle(tester, back: true);
      await settleCamera(tester);
      expect(controller.pauses, {ScanPause.typedEntry});
      expect(platform().starts, 1, reason: 'never started under the dialog');
      expect(controller.camera.value.isRunning, isFalse);

      unawaited(controller.resume(ScanPause.typedEntry));
      await settleCamera(tester);
      expect(platform().starts, 2);
      expect(controller.camera.value.isRunning, isTrue);
      await close(tester, controller);
    });

    testWidgets(
        'with a rest set: back from the background, the camera rests until '
        'resumed from the rest', (tester) async {
      final controller =
          await pumpScanner(tester, restAfter: const Duration(seconds: 30));
      await lifecycle(tester, back: false);
      expect(controller.pauses, {ScanPause.background});

      await lifecycle(tester, back: true);
      await settleCamera(tester);
      expect(controller.pauses, {ScanPause.rest});
      expect(platform().starts, 1, reason: 'not started on the way back');
      expect(controller.camera.value.isRunning, isFalse);

      unawaited(controller.resume(ScanPause.rest));
      await settleCamera(tester);
      expect(platform().starts, 2);
      await frame(tester, [netSymbol]);
      expect(accepted, [netCode]);
      await close(tester, controller);
    });

    testWidgets(
        'with a rest set: a dialog over the app (inactive, then resumed) '
        'is no return from the background, and it reads on',
        (tester) async {
      final controller =
          await pumpScanner(tester, restAfter: const Duration(seconds: 30));
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      await tester.pump();

      expect(controller.paused, isFalse);
      await frame(tester, [netSymbol]);
      expect(accepted, [netCode]);
      await close(tester, controller);
    });

    testWidgets('back from the background, H3 waits its 8 s again',
        (tester) async {
      final controller = await pumpScanner(tester);
      await wait(tester, const Duration(seconds: 5));
      await lifecycle(tester, back: false);
      await wait(tester, const Duration(minutes: 2));

      await lifecycle(tester, back: true);
      await settleCamera(tester);
      await wait(tester, const Duration(seconds: 7));
      expect(controller.message, const HintMessage(ScanHint.aim));
      await wait(tester, const Duration(seconds: 1));
      expect(controller.message, const HintMessage(ScanHint.notReading));
      await close(tester, controller);
    });

    testWidgets('a camera not allowed: back from the background, it is not '
        'started, and its panel stays', (tester) async {
      platform().startError = const MobileScannerException(
          errorCode: MobileScannerErrorCode.permissionDenied);
      final controller = await pumpScanner(tester);

      await lifecycle(tester, back: false);
      await lifecycle(tester, back: true);
      await settleCamera(tester);
      expect(platform().starts, 1);
      expect(controller.failure, ScannerFailure.cameraNotAllowed);
      await close(tester, controller);
    });

    testWidgets('a disposed controller follows the lifecycle no more',
        (tester) async {
      final controller = await pumpScanner(tester);
      await close(tester, controller);

      await lifecycle(tester, back: false);
      await lifecycle(tester, back: true);
      expect(tester.takeException(), isNull);
    });
  });

  testWidgets('the light is the app bar\'s action, crossed out while off',
      (tester) async {
    final controller = await pumpScanner(tester);

    final light = find.byTooltip('الإضاءة');
    expect(light, findsOneWidget);
    expect(find.byIcon(Icons.flash_off), findsOneWidget);

    await tester.tap(light);
    await settleCamera(tester);
    expect(platform().torchToggles, 1);
    expect(find.byIcon(Icons.flash_on), findsOneWidget);
    await close(tester, controller);
  });

  testWidgets(
      'the light on when the camera pauses is on again once it reads again; '
      'off, it stays off', (tester) async {
    final controller = await pumpScanner(tester);
    await tester.tap(find.byTooltip('الإضاءة'));
    await settleCamera(tester);
    expect(controller.camera.value.torchState, TorchState.on);

    await controller.pause(ScanPause.typedEntry);
    await tester.pump();
    expect(controller.camera.value.torchState, TorchState.off);
    unawaited(controller.resume(ScanPause.typedEntry));
    await settleCamera(tester);
    expect(controller.camera.value.torchState, TorchState.on);
    expect(find.byIcon(Icons.flash_on), findsOneWidget);

    await tester.tap(find.byTooltip('الإضاءة'));
    await settleCamera(tester);
    await controller.pause(ScanPause.typedEntry);
    unawaited(controller.resume(ScanPause.typedEntry));
    await settleCamera(tester);
    expect(controller.camera.value.torchState, TorchState.off);
    expect(platform().torchToggles, 3);
    await close(tester, controller);
  });

  testWidgets(
      'the camera not allowed: its panel replaces the camera, with no light',
      (tester) async {
    platform().startError = const MobileScannerException(
        errorCode: MobileScannerErrorCode.permissionDenied);
    final controller = await pumpScanner(tester);

    expect(controller.failure, ScannerFailure.cameraNotAllowed);
    expect(find.text('لم يُسمح بالكاميرا'), findsOneWidget);
    expect(find.text('اسمح للتطبيق باستخدام الكاميرا من إعدادات الهاتف، أو اكتب الرمز.'),
        findsOneWidget);
    expect(find.byTooltip('الإضاءة'), findsNothing);
    expect(find.text('وجّه الكاميرا إلى الملصق'), findsNothing);
    await close(tester, controller);
  });

  testWidgets(
      'the camera not allowed: trying again, once it is allowed in the '
      'settings, starts it', (tester) async {
    platform().startError = const MobileScannerException(
        errorCode: MobileScannerErrorCode.permissionDenied);
    final controller = await pumpScanner(tester, onType: ({baleNumber}) {});
    expect(find.widgetWithText(FilledButton, 'كتابة الرمز'), findsOneWidget,
        reason: 'typing the code stays the first way out');

    platform().startError = null;
    await tester.tap(find.widgetWithText(OutlinedButton, 'إعادة المحاولة'));
    await settleCamera(tester);

    expect(platform().starts, 2);
    expect(controller.failure, isNull);
    expect(find.text('وجّه الكاميرا إلى الملصق'), findsOneWidget);
    await close(tester, controller);
  });

  group('the camera not allowed, and no longer asked for (R7b)', () {
    /// The app's channel, as Android's MainActivity answers it: the
    /// camera's permission is [permission].
    List<MethodCall> phone(WidgetTester tester, String Function() permission) {
      final calls = <MethodCall>[];
      tester.binding.defaultBinaryMessenger
          .setMockMethodCallHandler(ScanPlatform.channel, (call) async {
        calls.add(call);
        return call.method == 'cameraPermission' ? permission() : null;
      });
      addTearDown(() => tester.binding.defaultBinaryMessenger
          .setMockMethodCallHandler(ScanPlatform.channel, null));
      return calls;
    }

    testWidgets(
        'its panel offers «فتح إعدادات الهاتف» in place of «إعادة المحاولة», '
        'which opens the app\'s settings page; back with the camera '
        'allowed there, it starts, without a rest', (tester) async {
      var permission = 'blocked';
      final calls = phone(tester, () => permission);
      platform().startError = const MobileScannerException(
          errorCode: MobileScannerErrorCode.permissionDenied);
      final controller = await pumpScanner(tester,
          onType: ({baleNumber}) {}, restAfter: const Duration(seconds: 30));

      expect(find.widgetWithText(FilledButton, 'كتابة الرمز'), findsOneWidget);
      expect(find.text('إعادة المحاولة'), findsNothing,
          reason: 'trying again asks nothing of a phone that no longer asks');
      await tester.tap(find.widgetWithText(OutlinedButton, 'فتح إعدادات الهاتف'));
      await tester.pump();
      expect(calls.map((call) => call.method).last, 'openAppSettings');

      await lifecycle(tester, back: false);
      permission = 'allowed';
      platform().startError = null;
      await lifecycle(tester, back: true);
      await settleCamera(tester);

      expect(platform().starts, 2);
      expect(controller.failure, isNull);
      expect(controller.paused, isFalse,
          reason: 'the person allowed it just now: no rest to resume');
      expect(find.text('وجّه الكاميرا إلى الملصق'), findsOneWidget);
      await close(tester, controller);
    });

    testWidgets(
        'back from the settings with the camera still not allowed: it is '
        'not started, its panel stays', (tester) async {
      phone(tester, () => 'blocked');
      platform().startError = const MobileScannerException(
          errorCode: MobileScannerErrorCode.permissionDenied);
      final controller = await pumpScanner(tester);

      await lifecycle(tester, back: false);
      await lifecycle(tester, back: true);
      await settleCamera(tester);

      expect(platform().starts, 1);
      expect(find.text('فتح إعدادات الهاتف'), findsOneWidget);
      await close(tester, controller);
    });

    testWidgets(
        'a camera the phone may still ask for keeps «إعادة المحاولة», which '
        'asks again', (tester) async {
      final calls = phone(tester, () => 'askable');
      platform().startError = const MobileScannerException(
          errorCode: MobileScannerErrorCode.permissionDenied);
      final controller = await pumpScanner(tester);

      expect(calls.map((call) => call.method), ['cameraPermission']);
      expect(find.text('فتح إعدادات الهاتف'), findsNothing);
      expect(find.text('إعادة المحاولة'), findsOneWidget);
      await close(tester, controller);
    });

    testWidgets(
        'off Android the app asks nothing of the phone: «إعادة المحاولة»',
        (tester) async {
      final calls = phone(tester, () => 'blocked');
      platform().startError = const MobileScannerException(
          errorCode: MobileScannerErrorCode.permissionDenied);
      final controller = await pumpScanner(tester);

      expect(calls, isEmpty);
      expect(find.text('فتح إعدادات الهاتف'), findsNothing);
      expect(find.text('إعادة المحاولة'), findsOneWidget);
      await close(tester, controller);
    }, variant: TargetPlatformVariant.only(TargetPlatform.iOS));
  });

  testWidgets('closed, the screen lets go of its tones', (tester) async {
    final controller = await pumpScanner(tester);
    await frame(tester, [netSymbol]);
    expect(signals.played, ['accepted']);

    await close(tester, controller);
    expect(signals.played, ['accepted', 'released']);
  });

  testWidgets(
      'the camera failing otherwise: its panel, and trying again starts it',
      (tester) async {
    platform().startError = const MobileScannerException(
        errorCode: MobileScannerErrorCode.genericError);
    final controller = await pumpScanner(tester);

    expect(find.text('الكاميرا غير متاحة'), findsOneWidget);
    platform().startError = null;
    await tester.tap(find.text('إعادة المحاولة'));
    await settleCamera(tester);

    expect(platform().starts, 2);
    expect(controller.failure, isNull);
    expect(find.text('وجّه الكاميرا إلى الملصق'), findsOneWidget);
    await close(tester, controller);
  });

  testWidgets(
      'the reader not loading: its panel, and the camera never starts',
      (tester) async {
    final controller = await pumpScanner(
      tester,
      reader: ScannedCodeReader.failingToLoad(StateError('no library')),
    );

    expect(controller.failure, ScannerFailure.readerUnavailable);
    expect(find.text('تعذّر تشغيل القارئ'), findsOneWidget);
    expect(find.text('لا يعمل المسح ولا كتابة الرمز على هذا الهاتف. أبلغ مسؤول النظام.'),
        findsOneWidget);
    expect(platform().starts, 0);
    await close(tester, controller);
  });
}

class _Signals extends ScanSignals {
  final played = <String>[];

  @override
  Future<void> accepted() async => played.add('accepted');

  @override
  Future<void> refused() async => played.add('refused');

  @override
  Future<void> duplicate() async => played.add('duplicate');

  @override
  Future<void> release() async => played.add('released');
}
