import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mobile_scanner/mobile_scanner.dart';

/// A camera without a camera: it counts starts and stops, keeps the scan
/// windows and start options it was given, and sends the frames a test
/// gives it.
class FakeScannerPlatform extends MobileScannerPlatform {
  FakeScannerPlatform({this.startError, this.torch = TorchState.off});

  /// What a start fails with, as a phone without the camera's permission.
  MobileScannerException? startError;
  TorchState torch;

  /// How long a stop takes, as a phone's camera takes a moment to let go.
  Duration stopTakes = Duration.zero;

  int starts = 0;
  int stops = 0;
  int torchToggles = 0;
  final scanWindows = <Rect?>[];
  final startOptions = <StartOptions>[];

  final _barcodes = StreamController<BarcodeCapture?>.broadcast();
  final _torch = StreamController<TorchState>.broadcast();
  final _zoom = StreamController<double>.broadcast();

  /// Sends one frame: the symbols the camera read in it, a Data Matrix's
  /// value for each that starts with a GS (a GS1 DataMatrix's FNC1), and a
  /// Code 128's for the rest.
  void frame(List<String> rawValues) => _barcodes.add(BarcodeCapture(
        barcodes: [
          for (final raw in rawValues)
            Barcode(
              rawValue: raw,
              format: raw.startsWith('\x1D')
                  ? BarcodeFormat.dataMatrix
                  : BarcodeFormat.code128,
            ),
        ],
      ));

  /// Sends a frame of [barcodes] as given.
  void barcodes(List<Barcode> barcodes) =>
      _barcodes.add(BarcodeCapture(barcodes: barcodes));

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
    this.startOptions.add(startOptions);
    await Future<void>.delayed(const Duration(milliseconds: 20));
    if (startError case final error?) throw error;
    return MobileScannerViewAttributes(
      cameraDirection: CameraFacing.back,
      currentTorchMode: torch,
      size: const Size(1080, 1920),
      numberOfCameras: 1,
    );
  }

  /// A stopped camera's light goes out, as a phone's does.
  @override
  Future<void> stop() async {
    stops++;
    if (stopTakes > Duration.zero) await Future<void>.delayed(stopTakes);
    if (torch == TorchState.on) torch = TorchState.off;
  }

  @override
  Future<void> pause() async {}

  @override
  Future<void> toggleTorch() async {
    torchToggles++;
    torch = torch == TorchState.on ? TorchState.off : TorchState.on;
    _torch.add(torch);
  }

  @override
  Future<void> updateScanWindow(Rect? window) async => scanWindows.add(window);

  @override
  Future<void> resetZoomScale() async {}

  @override
  Future<void> setZoomScale(double zoomScale) async {}

  @override
  Future<void> dispose() async {}
}

/// Installs a [FakeScannerPlatform] for each test of the file.
FakeScannerPlatform Function() useFakeScanner() {
  late FakeScannerPlatform platform;
  late MobileScannerPlatform original;
  setUp(() {
    original = MobileScannerPlatform.instance;
    platform = FakeScannerPlatform();
    MobileScannerPlatform.instance = platform;
  });
  tearDown(() => MobileScannerPlatform.instance = original);
  return () => platform;
}

/// Lets the camera start: the controller waits up to 500 ms for its widget
/// to attach, and the fake camera takes a moment.
Future<void> settleCamera(WidgetTester tester) async {
  for (var i = 0; i < 5; i++) {
    await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 50)));
    await tester.pump(const Duration(milliseconds: 100));
  }
}
