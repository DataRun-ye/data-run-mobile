import 'dart:async';

import 'package:datarunmobile/core/form/element_template/scan_settings.dart';
import 'package:datarunmobile/core/logging/new_app_logging.dart';
import 'package:datarunmobile/features/scanned_code/application/scan_session.dart';
import 'package:datarunmobile/features/scanned_code/presentation/scan_platform.dart';
import 'package:datarunmobile/features/scanned_code/presentation/scan_signals.dart';
import 'package:datarunmobile/features/scanned_code/presentation/symbols_in_frame.dart';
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

/// A label just added, scanned or typed, in the accepted strip with its
/// undo (scan-flow design S3), on a screen that keeps scanning.
final class AcceptedMessage extends ScanMessage {
  const AcceptedMessage(this.code, this.method);

  final NormalizedCode code;
  final EntryMethod method;

  @override
  String toString() => 'AcceptedMessage($code, ${method.stableName})';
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

/// Why the camera is paused ([LabelScannerController.pause]). Each holds it
/// on its own, and it reads again only once none does: back from the
/// background, the camera stays paused under an open typed entry.
enum ScanPause {
  /// Typed entry is open over the camera.
  typedEntry,

  /// A row of the record is open over the camera, in its sheet or its
  /// editor (scan-flow design S7).
  rowOpen,

  /// The camera rests (scan-flow design S8): nothing was read for a while
  /// ([LabelScannerController.restAfter]), or the app came back from the
  /// background. The screen offers «متابعة المسح», which resumes it.
  rest,

  /// The app is in the background: hidden or paused.
  background,
}

/// The camera and what it reads, for any screen that scans labels: the
/// camera's settings, the [ScanSession] that turns its frames into labels,
/// the strip's message and how long it stays, the accept flash, and the
/// signals. It does not close anything on an accept: it gives each
/// accepted code to [onAccepted], signals what the screen did with it, and
/// goes on reading. A screen that closes on an accept [pause]s it there;
/// one that keeps scanning does nothing.
///
/// The camera is started and stopped by the `MobileScanner` widget that
/// shows it (`autoStart`). This controller starts it itself only on
/// [resume] and [retry]: a second start while the first is still starting
/// throws `controllerInitializing` (app 6.1.2's top error).
///
/// It follows the app's lifecycle, as mobile_scanner asks of a controller
/// its caller owns (`MobileScanner` follows it only for one it owns): in
/// the background, hidden or paused, it pauses for [ScanPause.background],
/// and back, resumed, it resumes from it; a camera not allowed is never
/// started so. With [restAfter] set, the camera rests instead on the way
/// back ([ScanPause.rest]), and after that long without a read.
class LabelScannerController extends ChangeNotifier
    with WidgetsBindingObserver {
  LabelScannerController({
    required this.settings,
    required this.onAccepted,
    ScannedCodeReader? reader,
    DuplicateRow? duplicateRow,
    this.signals = const ScanSignals(),
    this.platform = const ScanPlatform(),
    MobileScannerController? camera,
    DateTime Function()? now,
    this.refusalShownFor = const Duration(seconds: 3),
    this.notReadingAfter = const Duration(seconds: 8),
    this.flashFor = const Duration(milliseconds: 300),
    this.restAfter,
    this.acceptedShownFor,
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
    WidgetsBinding.instance.addObserver(this);
  }

  /// A camera set for labels: GS1-128 and GS1 DataMatrix only, at 1920 x
  /// 1080 so a bale label's long content barcode reads at arm's length.
  static MobileScannerController newCamera() => MobileScannerController(
        formats: const [BarcodeFormat.code128, BarcodeFormat.dataMatrix],
        cameraResolution: const Size(1920, 1080),
      );

  final ScanSettings settings;

  /// Called with each label that passed every check; it says whether the
  /// screen took it (a record that cannot add its row does not). The
  /// accept's flash, strip and signal follow only once it has: a signal
  /// tells what happened, and a code not taken gets the refusal's.
  final bool Function(NormalizedCode code) onAccepted;

  final ScanSignals signals;

  /// The camera's permission, and the app's settings page (R7b).
  final ScanPlatform platform;
  final MobileScannerController camera;

  /// How long a refusal's strip stays, unless a new event replaces it. An
  /// incomplete bale label's strip (R4, R4b) stays until the next event, so
  /// its action can be reached.
  final Duration refusalShownFor;

  /// How long nothing read, with the camera running, shows H3.
  final Duration notReadingAfter;

  /// How long the frame shows the accept colour.
  final Duration flashFor;

  /// How long without a read, the camera running, before it rests
  /// ([ScanPause.rest]): the continuous screen's 30 s (scan-flow design S8,
  /// a starting value to tune on the phones in use, Q6). Null for a screen
  /// that never rests, as the single-field one, which closes on an accept.
  final Duration? restAfter;

  /// How long an accept's strip stays ([AcceptedMessage]), unless a new
  /// event replaces it: the continuous screen's 5 s, its undo's time
  /// (scan-flow design S3). Null for a screen that closes on an accept: the
  /// strip shows the resting hint then.
  final Duration? acceptedShownFor;

  final DateTime Function() _now;
  late final ScanSession _session;
  late final StreamSubscription<BarcodeCapture> _captures;
  late final Timer _ticker;

  bool _readerUnavailable = false;
  bool _cameraBlocked = false;
  final _pauses = <ScanPause>{};

  /// Whether the light was on when the camera paused: a stopped camera's
  /// light goes out, and it is turned on again once the camera runs.
  bool _torchToRestore = false;
  bool _disposed = false;
  DateTime _lastRead = DateTime.fromMillisecondsSinceEpoch(0);
  ScanMessage _message = const HintMessage(ScanHint.aim);
  DateTime? _messageUntil;
  DateTime? _flashUntil;

  /// The open record's duplicate check (R6); null for none.
  set duplicateRow(DuplicateRow? check) => _session.duplicateRow = check;

  /// Where the frame is in the view that shows the camera: the view sets
  /// it as it lays out. The camera reads its whole picture, and only what
  /// the frame holds is read ([symbolsInFrame]); null until then.
  FrameInView? frameInView;

  /// What the strip shows: H0 when nothing else.
  ScanMessage get message => _message;

  /// Whether the frame shows the accept colour.
  bool get flashing => _flashUntil != null;

  /// Whether frames are ignored and the camera stopped: some [ScanPause]
  /// holds it.
  bool get paused => _pauses.isNotEmpty;

  /// What holds the camera paused now.
  Set<ScanPause> get pauses => Set.unmodifiable(_pauses);

  /// Why a panel replaces the camera, or null when it shows.
  ScannerFailure? get failure {
    if (_readerUnavailable) return ScannerFailure.readerUnavailable;
    final error = camera.value.error;
    if (error == null) return null;
    return error.errorCode == MobileScannerErrorCode.permissionDenied
        ? ScannerFailure.cameraNotAllowed
        : ScannerFailure.cameraUnavailable;
  }

  /// Whether the camera, not allowed, is no longer asked for (R7b): only
  /// the app's settings page allows it now ([openSettings]); trying again
  /// would ask nothing.
  bool get cameraBlocked =>
      _cameraBlocked && failure == ScannerFailure.cameraNotAllowed;

  /// Opens the app's settings page, where the camera is allowed (R7b).
  /// Back from it, the camera allowed there starts ([resume]).
  Future<void> openSettings() => platform.openAppSettings();

  /// Stops reading, and the camera, for [reason], until it is resumed
  /// ([resume]). A camera still starting cannot be stopped yet (its stop
  /// does nothing until it runs): it is stopped once it runs ([_onCamera]).
  Future<void> pause(ScanPause reason) async {
    final wasPaused = paused;
    _pauses.add(reason);
    if (wasPaused || _disposed) return;
    _session.reset();
    _setMessage(const HintMessage(ScanHint.aim));
    _torchToRestore = camera.value.torchState == TorchState.on;
    await _guarded(camera.stop);
  }

  /// Ends [reason]'s pause; once nothing else holds it, the camera reads
  /// again, H3's wait counted from now. A reader that did not load is not
  /// started, nor a camera not allowed, unless the phone says it is
  /// allowed now (in its settings, R7b): a panel stays.
  Future<void> resume(ScanPause reason) async {
    if (!_pauses.remove(reason) || paused || _disposed) return;
    _lastRead = _now();
    if (_readerUnavailable) return;
    if (failure == ScannerFailure.cameraNotAllowed) {
      return _askPermission(startIfAllowed: true);
    }
    await _start();
  }

  /// Asks the phone, the camera not allowed, whether it is blocked
  /// ([cameraBlocked]); with [startIfAllowed], starts it once allowed.
  Future<void> _askPermission({bool startIfAllowed = false}) async {
    final permission = await platform.cameraPermission();
    if (_disposed || failure != ScannerFailure.cameraNotAllowed) return;
    final blocked = permission == CameraPermission.blocked;
    if (blocked != _cameraBlocked) {
      _cameraBlocked = blocked;
      notifyListeners();
    }
    if (startIfAllowed && permission == CameraPermission.allowed && !paused) {
      await _start();
    }
  }

  /// Starts the camera again after it failed or was not allowed (R7b,
  /// R7c).
  Future<void> retry() => _start();

  /// Starts the camera, unless its start is still on: a second start then
  /// throws `controllerInitializing`, and the first one's camera reads.
  Future<void> _start() async {
    if (camera.value.isStarting) return;
    await _guarded(camera.start);
  }

  /// Turns the light on or off.
  Future<void> toggleTorch() => _guarded(camera.toggleTorch);

  /// Shows the accepted strip for [code], added another way than by this
  /// camera (typed entry: the screen that added its row plays the accept
  /// signal), for [acceptedShownFor] or until the next event.
  void showAccepted(NormalizedCode code, EntryMethod method) {
    final shown = acceptedShownFor;
    if (shown == null || _disposed) return;
    _setMessage(AcceptedMessage(code, method), until: _now().add(shown));
  }

  /// Back to the resting hint: the accept undone.
  void clearMessage() => _setMessage(const HintMessage(ScanHint.aim));

  /// Pauses in the background and resumes back from it ([ScanPause]).
  /// `inactive` passes: a permission dialog or the notification shade
  /// leaves the camera's picture in view.
  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    switch (state) {
      case AppLifecycleState.hidden || AppLifecycleState.paused:
        unawaited(pause(ScanPause.background));
      case AppLifecycleState.resumed:
        // Back from the background, a screen that rests rests (S8): the
        // person may have put the phone away. Not a camera not allowed:
        // back from its settings page, it starts as soon as allowed.
        if (restAfter != null &&
            !_disposed &&
            failure != ScannerFailure.cameraNotAllowed &&
            _pauses.contains(ScanPause.background) &&
            _pauses.add(ScanPause.rest)) {
          notifyListeners();
        }
        unawaited(resume(ScanPause.background));
      case AppLifecycleState.inactive || AppLifecycleState.detached:
        break;
    }
  }

  void _onCapture(BarcodeCapture capture) {
    if (paused || _disposed || _readerUnavailable) return;
    final symbols = symbolsInFrame(
      _seenIn(capture),
      picture: pictureAsShown(capture.size, camera.value.deviceOrientation),
      frame: frameInView,
    );
    // Codes in view, none of them the frame's: as if the camera read none.
    if (capture.barcodes.isNotEmpty && symbols.isEmpty) return;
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
    if (paused || _disposed) return;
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
    if (restAfter case final rest?
        when failure == null &&
            camera.value.isRunning &&
            now.difference(_lastRead) >= rest) {
      unawaited(pause(ScanPause.rest));
      return;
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
        // The screen takes the code first, at once (a row's save comes
        // after, unwaited): then the signal tells what it did.
        if (!onAccepted(code)) {
          _setMessage(const HintMessage(ScanHint.aim));
          unawaited(signals.refused());
          return;
        }
        _flashUntil = now.add(flashFor);
        if (acceptedShownFor case final shown?) {
          _setMessage(AcceptedMessage(code, EntryMethod.scanned),
              until: now.add(shown));
        } else {
          _setMessage(const HintMessage(ScanHint.aim));
        }
        unawaited(signals.accepted());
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

  /// Stops a camera that came to run while paused, turns on again the light
  /// a pause put out, and passes on a change of the camera's state that
  /// shows: a failure, its running, its light.
  /// The camera changes its state as `MobileScanner`
  /// builds (its start marks it starting), when no widget may be marked to
  /// build; that change shows nothing.
  void _onCamera() {
    if (_disposed) return;
    // A start that ended while paused: the camera is stopped now.
    if (paused && camera.value.isRunning) unawaited(_guarded(camera.stop));
    // Running again: the light the person had on before the pause.
    if (!paused &&
        _torchToRestore &&
        camera.value.isRunning &&
        camera.value.torchState == TorchState.off) {
      _torchToRestore = false;
      unawaited(_guarded(camera.toggleTorch));
    }
    final shown =
        (failure, camera.value.isRunning, camera.value.torchState);
    if (shown == _cameraShown) return;
    if (shown.$1 == ScannerFailure.cameraNotAllowed &&
        _cameraShown?.$1 != ScannerFailure.cameraNotAllowed) {
      unawaited(_askPermission());
    }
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

  /// The symbols of [capture] the reader takes, Code 128 and Data Matrix
  /// with a value, each with its half of a bale's label and its corners.
  List<SeenSymbol> _seenIn(BarcodeCapture capture) => [
        for (final barcode in capture.barcodes)
          if (_symbolOf(barcode) case final symbol?)
            (
              symbol: symbol,
              half: _session.halfOf(symbol),
              corners: barcode.corners,
            ),
      ];

  static ScannedSymbol? _symbolOf(Barcode barcode) =>
      switch ((barcode.rawValue, _symbologies[barcode.format])) {
        (final raw?, final symbology?) when raw.isNotEmpty =>
          ScannedSymbol(symbology, raw),
        _ => null,
      };

  static const _symbologies = {
    BarcodeFormat.code128: Symbology.code128,
    BarcodeFormat.dataMatrix: Symbology.dataMatrix,
  };

  @override
  void dispose() {
    _disposed = true;
    WidgetsBinding.instance.removeObserver(this);
    _ticker.cancel();
    unawaited(_captures.cancel());
    camera.removeListener(_onCamera);
    unawaited(camera.dispose());
    unawaited(signals.release());
    super.dispose();
  }
}
