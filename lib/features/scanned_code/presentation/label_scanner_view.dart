import 'package:datarunmobile/features/scanned_code/application/scan_session.dart';
import 'package:datarunmobile/features/scanned_code/presentation/label_scanner_controller.dart';
import 'package:datarunmobile/features/scanned_code/presentation/scan_strip.dart';
import 'package:datarunmobile/features/scanned_code/presentation/scan_words.dart';
import 'package:datarunmobile/features/scanned_code/presentation/symbols_in_frame.dart';
import 'package:datarunmobile/generated/l10n.dart';
import 'package:flutter/material.dart';
import 'package:mobile_scanner/mobile_scanner.dart';
import 'package:scanned_code/scanned_code.dart';

/// Opens typed entry from the camera (design 1.5): with the bale number the
/// camera read, for R4b's «كتابة العدد»; else empty.
typedef OpenTypedEntry = void Function({NormalizedCode? baleNumber});

/// The camera with its frame and the strip under it (scan-flow design 1.8),
/// or the panel that replaces it when the reader or the camera fails (R7).
/// A screen puts it under its app bar and above its bottom bar.
///
/// The frame is the width less 16 dp each side and 150 dp tall, centred at
/// 40 % of the height. The camera reads its whole picture, and what the
/// frame holds is read ([symbolsInFrame]): a barcode whose centre is inside
/// it, with a bale's other barcode outside it. At a large text
/// size, where the strip's action goes under its words, the frame is
/// centred at 30 %, so the taller strip shows whole on a 360 x 640 phone.
/// The strip ends 8 dp above the view's bottom, which a screen's bottom bar
/// meets: on a smaller screen its words scroll, its title and action stay.
///
/// With [onType], the refusals the design gives a way out (R3, R4 and R5:
/// «كتابة الرمز»; R4b: «كتابة العدد», or «كتابة الرمز» for a field that
/// fills no count) and the camera's failures (R7b, R7c) open typed entry.
///
/// In the continuous scan screen's camera band (design 2.3), the frame sits
/// [frameTop] from the band's top, and the screen draws the strip itself
/// ([showStrip] false), under the band's frame and over what follows it.
class LabelScannerView extends StatelessWidget {
  const LabelScannerView({
    super.key,
    required this.controller,
    required this.words,
    this.onType,
    this.frameTop,
    this.showStrip = true,
  });

  final LabelScannerController controller;
  final ScanWords words;
  final OpenTypedEntry? onType;

  /// The frame's distance from the view's top; null to centre it at 40 %
  /// (30 % at a large text size).
  final double? frameTop;

  /// Whether the strip shows under the frame, in the view.
  final bool showStrip;

  /// The action of [message]'s strip, or null for none: the way out
  /// [onType] gives, as [words] name it.
  static StripAction? actionOf(RefusalMessage message, ScanWords words, S s,
      OpenTypedEntry? onType) {
    if (onType == null) return null;
    final refused = message.refused;
    return switch (refused.refusal) {
      Refusal.unreadable || Refusal.baleNumberMissing => (
          label: s.scanTypeCode,
          onPressed: () => onType(),
        ),
      Refusal.countMissing => (
          label: words.typesCount ? s.scanTypeCount : s.scanTypeCode,
          onPressed: () => onType(baleNumber: refused.baleNumber),
        ),
      _ => null,
    };
  }

  static const frameHeight = 150.0;
  static const _margin = 16.0;

  /// How the camera's picture fills the view: mobile_scanner's default,
  /// named here because the frame is judged against it too.
  static const _fit = BoxFit.cover;

  /// The frame in a view of [size], higher with [largeText]
  /// ([ScanStrip.actionBelow]); [top] from the view's top when given.
  static Rect frameIn(Size size, {bool largeText = false, double? top}) =>
      top != null
          ? Rect.fromLTWH(
              _margin, top, size.width - 2 * _margin, frameHeight)
          : Rect.fromCenter(
              center:
                  Offset(size.width / 2, size.height * (largeText ? 0.3 : 0.4)),
              width: size.width - 2 * _margin,
              height: frameHeight,
            );

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: controller,
      builder: (context, _) {
        if (controller.failure == ScannerFailure.readerUnavailable) {
          return const ScanFailurePanel(
              failure: ScannerFailure.readerUnavailable);
        }
        return LayoutBuilder(builder: (context, constraints) {
          final size = constraints.biggest;
          final frame = frameIn(size,
              largeText: ScanStrip.actionBelow(context), top: frameTop);
          controller.frameInView = (view: size, frame: frame, fit: _fit);
          final stripTop = frame.bottom + 8;
          final message = controller.message;
          return Stack(
            children: [
              Positioned.fill(
                child: MobileScanner(
                  controller: controller.camera,
                  fit: _fit,
                  errorBuilder: (context, error) => ScanFailurePanel(
                    failure: error.errorCode ==
                            MobileScannerErrorCode.permissionDenied
                        ? ScannerFailure.cameraNotAllowed
                        : ScannerFailure.cameraUnavailable,
                    onRetry: controller.retry,
                    onOpenSettings: controller.cameraBlocked
                        ? controller.openSettings
                        : null,
                    onType: onType == null ? null : () => onType!(),
                  ),
                ),
              ),
              if (controller.failure == null) ...[
                Positioned.fill(
                  child: IgnorePointer(
                    child: CustomPaint(
                      painter: _FramePainter(
                        frame: frame,
                        flashing: controller.flashing,
                      ),
                    ),
                  ),
                ),
                if (showStrip)
                  Positioned(
                    top: stripTop,
                    left: _margin,
                    right: _margin,
                    bottom: stripTop < size.height - 8 ? 8 : null,
                    child: Align(
                      alignment: Alignment.topCenter,
                      child: ScanStrip(
                        message: message,
                        words: words,
                        action: message is RefusalMessage
                            ? actionOf(message, words, S.of(context), onType)
                            : null,
                      ),
                    ),
                  ),
              ],
            ],
          );
        });
      },
    );
  }
}

/// The scrim around the frame, the frame's border and its corner marks:
/// white, or the accept colour while it flashes. Fixed colours: they are
/// drawn over the camera's picture in either theme.
class _FramePainter extends CustomPainter {
  _FramePainter({required this.frame, required this.flashing});

  final Rect frame;
  final bool flashing;

  static const _scrim = Color(0x99000000);
  static const _border = Colors.white;
  static const _accepted = Color(0xFFA0CAFD);

  @override
  void paint(Canvas canvas, Size size) {
    final window = RRect.fromRectAndRadius(frame, const Radius.circular(6));
    canvas.drawPath(
      Path()
        ..fillType = PathFillType.evenOdd
        ..addRect(Offset.zero & size)
        ..addRRect(window),
      Paint()..color = _scrim,
    );
    final colour = flashing ? _accepted : _border;
    canvas.drawRRect(
      window,
      Paint()
        ..color = colour
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3,
    );
    final corner = Paint()
      ..color = colour
      ..style = PaintingStyle.stroke
      ..strokeWidth = 6
      ..strokeCap = StrokeCap.round;
    const mark = 24.0;
    final r = frame.inflate(3);
    for (final (point, dx, dy) in [
      (r.topLeft, 1.0, 1.0),
      (r.topRight, -1.0, 1.0),
      (r.bottomLeft, 1.0, -1.0),
      (r.bottomRight, -1.0, -1.0),
    ]) {
      canvas.drawPath(
        Path()
          ..moveTo(point.dx + dx * mark, point.dy)
          ..lineTo(point.dx, point.dy)
          ..lineTo(point.dx, point.dy + dy * mark),
        corner,
      );
    }
  }

  @override
  bool shouldRepaint(_FramePainter old) =>
      old.frame != frame || old.flashing != flashing;
}

/// The panel that replaces the camera when the reader or the camera fails
/// (R7): what happened, what to do, and the way out. When the camera fails,
/// typing the code is the primary way out, and trying again the other: for
/// a camera not allowed (R7b), once the person has allowed it in the
/// settings. When the reader fails, typing cannot run either, so it offers
/// none. Given less height than it needs, as in the continuous screen's
/// band at large text, it scrolls, its scrollbar showing that more is below.
class ScanFailurePanel extends StatefulWidget {
  const ScanFailurePanel({
    super.key,
    required this.failure,
    this.onRetry,
    this.onOpenSettings,
    this.onType,
  });

  final ScannerFailure failure;

  /// Starts the camera again (R7b, R7c).
  final VoidCallback? onRetry;

  /// Opens the app's settings page, a camera no longer asked for (R7b): in
  /// place of [onRetry], which would ask nothing.
  final VoidCallback? onOpenSettings;

  /// Opens typed entry (R7b, R7c).
  final VoidCallback? onType;

  @override
  State<ScanFailurePanel> createState() => _ScanFailurePanelState();
}

class _ScanFailurePanelState extends State<ScanFailurePanel> {
  final _scroll = ScrollController();

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final s = S.of(context);
    final failure = widget.failure;
    final (icon, title, body) = switch (failure) {
      ScannerFailure.readerUnavailable => (
          Icons.error_outline,
          s.scanReaderFailedTitle,
          s.scanReaderFailedBody,
        ),
      ScannerFailure.cameraNotAllowed => (
          Icons.no_photography_outlined,
          s.scanCameraNotAllowedTitle,
          s.scanCameraNotAllowedBody,
        ),
      ScannerFailure.cameraUnavailable => (
          Icons.no_photography_outlined,
          s.scanCameraUnavailableTitle,
          s.scanCameraUnavailableBody,
        ),
    };
    final theme = Theme.of(context);
    final onRetry = widget.onRetry;
    final onType =
        failure == ScannerFailure.readerUnavailable ? null : widget.onType;
    final onOpenSettings = failure == ScannerFailure.cameraNotAllowed
        ? widget.onOpenSettings
        : null;
    final (againLabel, onAgain) = onOpenSettings != null
        ? (s.openSettings, onOpenSettings)
        : (
            s.retry,
            failure == ScannerFailure.readerUnavailable ? null : onRetry
          );
    return ColoredBox(
      color: theme.colorScheme.surface,
      child: Scrollbar(
        controller: _scroll,
        thumbVisibility: true,
        child: Center(
          child: SingleChildScrollView(
            controller: _scroll,
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(icon, size: 48, color: theme.colorScheme.onSurfaceVariant),
                const SizedBox(height: 16),
                Text(title,
                    textAlign: TextAlign.center,
                    style: theme.textTheme.titleMedium),
                const SizedBox(height: 8),
                Text(body,
                    textAlign: TextAlign.center,
                    style: theme.textTheme.bodyMedium
                        ?.copyWith(color: theme.colorScheme.onSurfaceVariant)),
                if (onType != null || onAgain != null)
                  const SizedBox(height: 24),
                Wrap(
                  alignment: WrapAlignment.center,
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    if (onType != null)
                      FilledButton.icon(
                        onPressed: onType,
                        icon: const Icon(Icons.keyboard),
                        label: Text(s.scanTypeCode),
                      ),
                    if (onAgain != null)
                      onType == null
                          ? FilledButton(
                              onPressed: onAgain, child: Text(againLabel))
                          : OutlinedButton(
                              onPressed: onAgain, child: Text(againLabel)),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// The light, the app bar's action (design 1.8): the flash icon, crossed
/// out while off. It hides while the camera has no light or has failed.
class ScanTorchButton extends StatelessWidget {
  const ScanTorchButton({super.key, required this.controller});

  final LabelScannerController controller;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: controller,
      builder: (context, _) {
        final torch = controller.camera.value.torchState;
        if (controller.failure != null ||
            !controller.camera.value.isRunning ||
            torch == TorchState.unavailable) {
          return const SizedBox.shrink();
        }
        final on = torch == TorchState.on;
        return IconButton(
          onPressed: controller.toggleTorch,
          tooltip: S.of(context).scanLight,
          isSelected: on,
          icon: const Icon(Icons.flash_off),
          selectedIcon: const Icon(Icons.flash_on),
        );
      },
    );
  }
}
