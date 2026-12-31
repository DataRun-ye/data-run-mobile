import 'dart:async';

import 'package:datarunmobile/core/form/element_template/scan_settings.dart';
import 'package:datarunmobile/features/scanned_code/application/entered_code.dart';
import 'package:datarunmobile/features/scanned_code/presentation/label_scanner_view.dart';
import 'package:datarunmobile/features/scanned_code/presentation/scan_label_screen.dart';
import 'package:datarunmobile/features/scanned_code/presentation/scan_signals.dart';
import 'package:datarunmobile/generated/l10n.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mobile_scanner/mobile_scanner.dart';

import 'support/count_field.dart';
import 'support/fake_scanner_platform.dart';
import 'support/itn_labels.dart';

/// The single-field flow's camera (scan-flow design part 1): it opens the
/// camera once, and closes with the label it accepts, scanned or typed.
void main() {
  setUpAll(() => S.load(const Locale('ar')));
  final platform = useFakeScanner();

  /// Opens the screen from a button; the result is its future.
  Future<Future<EnteredCode?> Function()> openScreen(
      WidgetTester tester) async {
    late Future<EnteredCode?> result;
    await tester.pumpWidget(MaterialApp(
      locale: const Locale('ar'),
      localizationsDelegates: const [
        S.delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      supportedLocales: S.delegate.supportedLocales,
      home: Builder(
        builder: (context) => TextButton(
          onPressed: () => result = Navigator.of(context).push(
            MaterialPageRoute(
              builder: (_) => ScanLabelScreen(
                settings: const ScanSettings(fills: ScanFills(count: 'nets')),
                duplicateRow: null,
                countField: countField(),
                signals: const _Silent(),
              ),
            ),
          ),
          child: const Text('open'),
        ),
      ),
    ));
    await tester.tap(find.text('open'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    await settleCamera(tester);
    return () => result;
  }

  /// App 6.1.2's top error (`controllerInitializing`): the old screen
  /// called `start()` itself while `MobileScanner` also started its
  /// auto-start controller.
  testWidgets('opening the camera starts it once, with no error',
      (tester) async {
    final errors = <Object>[];
    await runZonedGuarded(() async {
      await openScreen(tester);
    }, (error, _) => errors.add(error));

    expect(platform().starts, 1);
    expect(errors, isEmpty);
    expect(find.text('مسح الملصق'), findsOneWidget);
    expect(find.byTooltip('الإضاءة'), findsOneWidget);
    expect(find.byIcon(Icons.cameraswitch), findsNothing);
    expect(find.byIcon(Icons.flip_camera_android), findsNothing);
  });

  testWidgets('a label accepted: the flash, then the screen closes with it',
      (tester) async {
    final result = await openScreen(tester);

    final view = find.byType(LabelScannerView);
    final window = RRect.fromRectAndRadius(
        LabelScannerView.frameIn(tester.getSize(view)),
        const Radius.circular(6));
    expect(view, paints..rrect(rrect: window, color: Colors.white),
        reason: 'the frame white before');

    platform().frame([netSymbol]);
    await tester.pump();
    await tester.pump();
    expect(find.text('مسح الملصق'), findsOneWidget,
        reason: 'the flash shows first');
    expect(view, paints..rrect(rrect: window, color: const Color(0xFFA0CAFD)),
        reason: 'the frame in the accept colour');
    expect(platform().stops, 0, reason: 'over the picture: the camera runs');

    await tester.pump(const Duration(milliseconds: 150));
    expect(find.text('مسح الملصق'), findsOneWidget,
        reason: 'the flash lasts 300 ms');

    await tester.pump(const Duration(milliseconds: 150));
    await tester.pumpAndSettle();
    expect(find.text('مسح الملصق'), findsNothing);
    final entered = (await result())!;
    expect(entered.code.value, netCode);
    expect(entered.method, EntryMethod.scanned);
  });

  testWidgets(
      '«كتابة الرمز» in the bottom bar: the camera pauses under typed entry, '
      'and a code typed closes the screen with it', (tester) async {
    final result = await openScreen(tester);
    expect(find.widgetWithText(OutlinedButton, 'كتابة الرمز'), findsOneWidget);
    expect(tester.getSize(find.byType(ScanBottomBar)).height,
        greaterThanOrEqualTo(72));

    await tester.tap(find.widgetWithText(OutlinedButton, 'كتابة الرمز'));
    await tester.pumpAndSettle();
    expect(platform().stops, 1, reason: 'the camera pauses');
    expect(find.widgetWithText(FilledButton, 'استخدام الرمز'), findsOneWidget);

    await tester.enterText(
        find.widgetWithText(TextField, 'رقم وحدة شحن'), '069733253918768274');
    await tester.enterText(find.widgetWithText(TextField, 'العدد'), '50');
    await tester.tap(find.widgetWithText(FilledButton, 'استخدام الرمز'));
    await tester.pumpAndSettle();

    expect(find.text('مسح الملصق'), findsNothing);
    final entered = (await result())!;
    expect(entered.code.value, '(00)069733253918768274');
    expect(entered.method, EntryMethod.typed);
    expect(entered.count, 50);
  });

  testWidgets(
      'typed entry closed: the camera reads again, and a label then closes '
      'the screen with it', (tester) async {
    final result = await openScreen(tester);
    await tester.tap(find.widgetWithText(OutlinedButton, 'كتابة الرمز'));
    await tester.pumpAndSettle();
    platform().frame([netSymbol]);
    await tester.pump();
    expect(find.widgetWithText(FilledButton, 'استخدام الرمز'), findsOneWidget,
        reason: 'paused under typed entry: a frame then is not read');

    await tester.tap(find.byTooltip('إغلاق'));
    await tester.pumpAndSettle();
    await settleCamera(tester);
    expect(find.text('مسح الملصق'), findsOneWidget);
    expect(platform().starts, 2);

    platform().frame([netSymbol]);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    await tester.pumpAndSettle();
    expect(find.text('مسح الملصق'), findsNothing);
    final entered = (await result())!;
    expect(entered.code.value, netCode);
    expect(entered.method, EntryMethod.scanned);
  });

  testWidgets('a camera refused shows its words, never the plugin details',
      (tester) async {
    const internalDetails = 'CameraAccessException: device-internal details';
    platform().startError = const MobileScannerException(
      errorCode: MobileScannerErrorCode.permissionDenied,
      errorDetails: MobileScannerErrorDetails(message: internalDetails),
    );
    final errors = <Object>[];
    await runZonedGuarded(() async {
      await openScreen(tester);
      await tester.pump();
    }, (error, _) => errors.add(error));

    expect(find.text('لم يُسمح بالكاميرا'), findsOneWidget);
    expect(
        find.text(
            'اسمح للتطبيق باستخدام الكاميرا من إعدادات الهاتف، أو اكتب الرمز.'),
        findsOneWidget);
    expect(find.textContaining(internalDetails), findsNothing);
    expect(find.textContaining('permissionDenied'), findsNothing);
    expect(errors, isEmpty);
    expect(find.widgetWithText(FilledButton, 'كتابة الرمز'), findsOneWidget,
        reason: 'typing the code is the way out (R7b)');
  });

  testWidgets(
      'back during the accept flash closes the camera only: the screen it '
      'came from stays', (tester) async {
    final result = await openScreen(tester);

    platform().frame([netSymbol]);
    await tester.pump();
    await tester.pump();
    await tester.binding.handlePopRoute();
    await tester.pump(const Duration(milliseconds: 100));
    await tester.pump(const Duration(milliseconds: 300));
    await tester.pumpAndSettle();

    expect(find.text('مسح الملصق'), findsNothing);
    expect(find.text('open'), findsOneWidget,
        reason: 'the screen below the camera is still there');
    expect(await result(), isNull);
  });

  testWidgets('closed without a label, it gives none', (tester) async {
    final result = await openScreen(tester);

    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();

    expect(await result(), isNull);
  });
}

class _Silent extends ScanSignals {
  const _Silent();

  @override
  Future<void> accepted() async {}

  @override
  Future<void> refused() async {}

  @override
  Future<void> duplicate() async {}
}
