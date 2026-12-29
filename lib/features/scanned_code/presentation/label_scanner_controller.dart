import 'dart:async';

import 'package:datarunmobile/core/form/element_template/scan_settings.dart';
import 'package:datarunmobile/core/logging/new_app_logging.dart';
import 'package:datarunmobile/features/scanned_code/application/scan_session.dart';
import 'package:datarunmobile/features/scanned_code/presentation/scan_signals.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter/widgets.dart';
import 'package:mobile_scanner/mobile_scanner.dart';
import 'package:scanned_code/scanned_code.dart';

/// What the strip under the frame shows.
sealed class ScanMessage {
  const ScanMessage();
}

/// A hint, H0-H3, in the neutral pill.
final class HintMessage extends ScanMessage {
  const HintMessage(this.hint);

  final ScanHint hint;

  @override
  bool operator ==(Object other) => other is HintMessage && other.hint == hint;

  @override
  int get hashCode => hint.hashCode;

  @override
  String toString() => 'HintMessage($hint)';
}

/// A refusal, R1-R6, in its strip.
final class RefusalMessage extends ScanMessage {
  const RefusalMessage(this.refused);

  final LabelRefused refused;

  @override
  String toString() => 'RefusalMessage($refused)';
}

/// Why a panel replaces the camera (scan-flow design 1.2, R7).
enum ScannerFailure {
  /// R7a: the GS1 engine did not load.
  readerUnavailable,

  /// R7b: the camera is not allowed.
  cameraNotAllowed,

  /// R7c: any other camera failure.
  cameraUnavailable,
}

/// The camera and what it reads, for any screen that scans labels: the
/// camera's settings, the [ScanSession] that turns its frames into labels,
/// the strip's message and how long it stays, the accept flash, and the
/// signals. It does not close anything on an accept: it gives each
/// accepted code to [onAccepted] and goes on reading. A screen that closes
/// on an accept [pause]s it there; one that keeps scanning does nothing.
///
/// The camera is started and stopped by the `MobileScanner` widget that
/// shows it (`autoStart`). This controller starts it itself only on
/// [resume] and [retry]: a second start while the first is still starting
/// throws `controllerInitializing` (app 6.1.2's top error).
class LabelScannerController extends ChangeNotifier {
  LabelScannerController({
    required this.settings,
    required this.onAccepted,
    ScannedCodeReader? reader,
    DuplicateRow? duplicateRow,
    this.signals = const ScanSignals(),
    MobileScannerController? camera,
    DateTime Function()? now,
    this.refusalShownFor = const Duration(seconds: 3),
    this.notReadingAfter = const Duration(seconds: 8),
    this.flashFor = const Duration(milliseconds: 300),
    Duration tick = const Duration(milliseconds: 250),
  })  : camera = camera ?? newCamera(),
        _now = now ?? DateTime.now {
    final read = reader ?? ScannedCodeReader();
    _session = ScanSession(
      reader: read,
      settings: settings,
      duplicateRow: duplicateRow,
    );
    if (read.loadEngine() case final unavailable?) {
      logError('scanned code: the reader is unavailable: ${unavailable.cause}');
      _readerUnavailable = true;
    }
    _lastRead = _now();
    this.camera.addListener(_onCamera);
    _captures = this.camera.barcodes.listen(_onCapture);
    _ticker = Timer.periodic(tick, (_) => _onTick());
  }

  /// A camera set for labels: GS1-128 and GS1 DataMatrix only, at 1920 x
  /// 1080 so a bale label's long content barcode reads at arm's length.
  static MobileScannerController newCamera() => MobileScannerController(
        formats: const [BarcodeFormat.code128, BarcodeFormat.dataMatrix],
        cameraResolution: const Size(1920, 1080),
      );

  final ScanSettings settings;

  /// Called with each label that passed every check.
  final ValueChanged<NormalizedCode> onAccepted;

  final ScanSignals signals;
  final MobileScannerController camera;

  /// How long a refusal's strip stays, unless a new event replaces it. An
  /// incomplete bale label's strip (R4, R4b) stays until the next event, so
  /// its action can be reached.
  final Duration refusalShownFor;

  /// How long nothing read, with the camera running, shows H3.
  final Duration notReadingAfter;

  /// How long the frame shows the accept colour.
  final Duration flashFor;

  final DateTime Function() _now;
  late final ScanSession _session;
  late final StreamSubscription<BarcodeCapture> _captures;
  late final Timer _ticker;

  bool _readerUnavailable = false;
  bool _paused = false;
  bool _disposed = false;
  DateTime _lastRead = DateTime.fromMillisecondsSinceEpoch(0);
  ScanMessage _message = const HintMessage(ScanHint.aim);
  DateTime? _messageUntil;
  DateTime? _flashUntil;

  /// The open record's duplicate check (R6); null for none.
  set duplicateRow(DuplicateRow? check) => _session.duplicateRow = check;

  /// What the strip shows: H0 when nothing else.
  ScanMessage get message => _message;

  /// Whether the frame shows the accept colour.
  bool get flashing => _flashUntil != null;

  /// Whether frames are ignored, as while typed entry is open.
  bool get paused => _paused;

  /// Why a panel replaces the camera, or null when it shows.
  ScannerFailure? get failure {
    if (_readerUnavailable) return ScannerFailure.readerUnavailable;
    final error = camera.value.error;
    if (error == null) return null;
    return error.errorCode == MobileScannerErrorCode.permissionDenied
        ? ScannerFailure.cameraNotAllowed
        : ScannerFailure.cameraUnavailable;
  }

  /// Stops reading, and the camera, until [resume]. A camera still
  /// starting cannot be stopped yet (its stop does nothing until it runs):
  /// it is stopped once it runs ([_onCamera]).
  Future<void> pause() async {
    if (_paused) return;
    _paused = true;
    _session.reset();
    _setMessage(const HintMessage(ScanHint.aim));
    await _guarded(camera.stop);
  }

  /// Reads again after [pause].
  Future<void> resume() async {
    if (!_paused || _disposed) return;
    _paused = false;
    _lastRead = _now();
    await _start();
  }

  /// Starts the camera again after it failed (R7c).
  Future<void> retry() => _start();

  /// Starts the camera, unless its start is still on: a second start then
  /// throws `controllerInitializing`, and the first one's camera reads.
  Future<void> _start() async {
    if (camera.value.isStarting) return;
    await _guarded(camera.start);
  }

  /// Turns the light on or off.
  Future<void> toggleTorch() => _guarded(camera.toggleTorch);

  void _onCapture(BarcodeCapture capture) {
    if (_paused || _disposed || _readerUnavailable) return;
    final symbols = symbolsOf(capture);
    final now = _now();
    if (symbols.isNotEmpty) {
      _lastRead = now;
      if (_message case HintMessage(hint: ScanHint.notReading)) {
        _setMessage(const HintMessage(ScanHint.aim));
      }
    }
    final event = _session.onFrame(symbols, now);
    if (event != null) _onEvent(event, now);
  }

  void _onTick() {
    if (_paused || _disposed) return;
    final now = _now();
    var changed = false;
    if (_flashUntil case final until? when !now.isBefore(until)) {
      _flashUntil = null;
      changed = true;
    }
    if (_messageUntil case final until? when !now.isBefore(until)) {
      _messageUntil = null;
      _message = const HintMessage(ScanHint.aim);
      changed = true;
    }
    if (_session.onTick(now) case final FrameCleared _) {
      if (_message is HintMessage) {
        _message = const HintMessage(ScanHint.aim);
        changed = true;
      }
    }
    if (_message == const HintMessage(ScanHint.aim) &&
        failure == null &&
        camera.value.isRunning &&
        now.difference(_lastRead) >= notReadingAfter) {
      _message = const HintMessage(ScanHint.notReading);
      changed = true;
    }
    if (changed) notifyListeners();
  }

  void _onEvent(ScanEvent event, DateTime now) {
    switch (event) {
      case LabelAccepted(:final code):
        _flashUntil = now.add(flashFor);
        _setMessage(const HintMessage(ScanHint.aim));
        unawaited(signals.accepted());
        onAccepted(code);
      case LabelRefused():
        if (event.refusal == Refusal.duplicate) {
          unawaited(signals.duplicate());
        } else if (event.signalled) {
          unawaited(signals.refused());
        }
        _setMessage(
          RefusalMessage(event),
          until: event.signalled ? now.add(refusalShownFor) : null,
        );
      case LabelHint(:final hint):
        _setMessage(HintMessage(hint));
      case FrameCleared():
        if (_message is HintMessage) {
          _setMessage(const HintMessage(ScanHint.aim));
        }
      case ReaderUnavailable(:final cause):
        logError('scanned code: the reader is unavailable: $cause');
        _readerUnavailable = true;
        notifyListeners();
        unawaited(_guarded(camera.stop));
    }
  }

  void _setMessage(ScanMessage message, {DateTime? until}) {
    _message = message;
    _messageUntil = until;
    if (!_disposed) notifyListeners();
  }

  /// What this controller shows of the camera's state.
  (ScannerFailure?, bool, TorchState)? _cameraShown;

  /// Stops a camera that came to run while paused, and passes on a change
  /// of the camera's state that shows: a failure, its running, its light.
  /// The camera changes its state as `MobileScanner`
  /// builds (its start marks it starting), when no widget may be marked to
  /// build; that change shows nothing.
  void _onCamera() {
    if (_disposed) return;
    // A start that ended while paused: the camera is stopped now.
    if (_paused && camera.value.isRunning) unawaited(_guarded(camera.stop));
    final shown =
        (failure, camera.value.isRunning, camera.value.torchState);
    if (shown == _cameraShown) return;
    _cameraShown = shown;
    if (SchedulerBinding.instance.schedulerPhase ==
        SchedulerPhase.persistentCallbacks) {
      SchedulerBinding.instance.addPostFrameCallback((_) {
        if (!_disposed) notifyListeners();
      });
    } else {
      notifyListeners();
    }
  }

  /// Runs a camera call whose failure the camera's state already shows.
  Future<void> _guarded(Future<void> Function() call) async {
    try {
      await call();
    } on MobileScannerException catch (error) {
      logError('scanned code: camera: ${error.errorCode}');
    }
  }

  /// The symbols of [capture] the reader takes: Code 128 and Data Matrix
  /// with a value.
  static List<ScannedSymbol> symbolsOf(BarcodeCapture capture) => [
        for (final barcode in capture.barcodes)
          if (barcode.rawValue case final raw? when raw.isNotEmpty)
            if (_symbologies[barcode.format] case final symbology?)
              ScannedSymbol(symbology, raw),
      ];

  static const _symbologies = {
    BarcodeFormat.code128: Symbology.code128,
    BarcodeFormat.dataMatrix: Symbology.dataMatrix,
  };

  @override
  void dispose() {
    _disposed = true;
    _ticker.cancel();
    unawaited(_captures.cancel());
    camera.removeListener(_onCamera);
    unawaited(camera.dispose());
    super.dispose();
  }
}
