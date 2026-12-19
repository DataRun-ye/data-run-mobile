import 'dart:async';

import 'package:datarunmobile/features/form_submission/presentation/field/code_scanner/barcode_scanner_widget.dart';
import 'package:datarunmobile/generated/l10n.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mobile_scanner/mobile_scanner.dart';

/// App 6.1.2's top error (`controllerInitializing`): the scanner screen called
/// `start()` itself while `MobileScanner` also started its auto-start
/// controller, so the second start found the first still starting.
void main() {
  late _FakeScannerPlatform platform;
  late MobileScannerPlatform original;

  setUp(() {
    original = MobileScannerPlatform.instance;
    platform = _FakeScannerPlatform();
    MobileScannerPlatform.instance = platform;
  });

  tearDown(() {
    MobileScannerPlatform.instance = original;
  });

  testWidgets('opening the scanner starts the camera once', (tester) async {
    final errors = await _collectAsyncErrors(() async {
      await tester.pumpWidget(_app(const BarcodeScannerWidget()));
      await _settle(tester);
    });

    expect(platform.starts, 1);
    expect(errors, isEmpty);
  });

  testWidgets('scanning again after a rejected code starts the camera once',
      (tester) async {
    final errors = await _collectAsyncErrors(() async {
      await tester.pumpWidget(
        _app(const BarcodeScannerWidget(initialRawCode: _validCode)),
      );
      await _settle(tester);
      expect(platform.starts, 0, reason: 'the stored code is shown first');

      await tester.tap(find.text(S.current.rescan));
      await _settle(tester);
    });

    expect(platform.starts, 1);
    expect(errors, isEmpty);
  });
}

/// A GS1 code the validator accepts: GTIN 07640217000003, serial 123.
const _validCode = '010764021700000321123';

Widget _app(Widget child) => MaterialApp(
      localizationsDelegates: const [
        S.delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      supportedLocales: S.delegate.supportedLocales,
      locale: const Locale('en'),
      home: child,
    );

Future<void> _settle(WidgetTester tester) async {
  // The controller waits up to 500 ms for the widget to attach, and the fake
  // camera takes a moment to start: give both real time to finish.
  for (var i = 0; i < 5; i++) {
    await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 50)));
    await tester.pump(const Duration(milliseconds: 100));
  }
}

/// Runs [body] and returns the errors nobody awaited, as the app's
/// `unawaited(start())` produced them.
Future<List<Object>> _collectAsyncErrors(Future<void> Function() body) async {
  final errors = <Object>[];
  await runZonedGuarded(body, (error, _) => errors.add(error));
  return errors;
}

class _FakeScannerPlatform extends MobileScannerPlatform {
  int starts = 0;
  final _barcodes = StreamController<BarcodeCapture?>.broadcast();
  final _torch = StreamController<TorchState>.broadcast();
  final _zoom = StreamController<double>.broadcast();

  @override
  Stream<BarcodeCapture?> get barcodesStream => _barcodes.stream;

  @override
  Stream<TorchState> get torchStateStream => _torch.stream;

  @override
  Stream<double> get zoomScaleStateStream => _zoom.stream;

  @override
  Widget buildCameraView() => const SizedBox.expand();

  @override
  Future<MobileScannerViewAttributes> start(StartOptions startOptions) async {
    starts++;
    await Future<void>.delayed(const Duration(milliseconds: 20));
    return const MobileScannerViewAttributes(
      cameraDirection: CameraFacing.back,
      currentTorchMode: TorchState.off,
      size: Size(640, 480),
      numberOfCameras: 1,
    );
  }

  @override
  Future<void> stop() async {}

  @override
  Future<void> pause() async {}

  @override
  Future<void> updateScanWindow(Rect? window) async {}

  @override
  Future<void> resetZoomScale() async {}

  @override
  Future<void> setZoomScale(double zoomScale) async {}

  @override
  Future<void> dispose() async {}
}
