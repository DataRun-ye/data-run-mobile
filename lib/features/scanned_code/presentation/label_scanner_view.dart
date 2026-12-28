import 'package:datarunmobile/features/scanned_code/presentation/label_scanner_controller.dart';
import 'package:datarunmobile/features/scanned_code/presentation/scan_strip.dart';
import 'package:datarunmobile/features/scanned_code/presentation/scan_words.dart';
import 'package:datarunmobile/generated/l10n.dart';
import 'package:flutter/material.dart';
import 'package:mobile_scanner/mobile_scanner.dart';

/// A refusal's action on this screen, or null for none.
typedef StripActionOf = StripAction? Function(RefusalMessage message);

/// The camera with its frame and the strip under it (scan-flow design 1.8),
/// or the panel that replaces it when the reader or the camera fails (R7).
/// A screen puts it under its app bar and above its bottom bar.
///
/// The frame is the width less 16 dp each side and 150 dp tall, centred at
/// 40 % of the height, and the camera reads only inside it.
class LabelScannerView extends StatelessWidget {
  const LabelScannerView({
    super.key,
    required this.controller,
    required this.words,
    this.actionOf,
  });

  final LabelScannerController controller;
  final ScanWords words;

  /// A refusal's action here, such as typing the code.
  final StripActionOf? actionOf;

  static const frameHeight = 150.0;
  static const _margin = 16.0;

  /// The frame in a view of [size].
  static Rect frameIn(Size size) => Rect.fromCenter(
        center: Offset(size.width / 2, size.height * 0.4),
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
          final frame = frameIn(constraints.biggest);
          final message = controller.message;
          return Stack(
            children: [
              Positioned.fill(
                child: MobileScanner(
                  controller: controller.camera,
                  scanWindow: frame,
                  errorBuilder: (context, error) => ScanFailurePanel(
                    failure: error.errorCode ==
                            MobileScannerErrorCode.permissionDenied
                        ? ScannerFailure.cameraNotAllowed
                        : ScannerFailure.cameraUnavailable,
                    onRetry: controller.retry,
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
                Positioned(
                  top: frame.bottom + 8,
                  left: _margin,
                  right: _margin,
                  child: ScanStrip(
                    message: message,
                    words: words,
                    action: message is RefusalMessage
                        ? actionOf?.call(message)
                        : null,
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
/// (R7): what happened, what to do, and the way out.
class ScanFailurePanel extends StatelessWidget {
  const ScanFailurePanel({super.key, required this.failure, this.onRetry});

  final ScannerFailure failure;

  /// Starts the camera again (R7c).
  final VoidCallback? onRetry;

  @override
  Widget build(BuildContext context) {
    final s = S.of(context);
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
    final onRetry = this.onRetry;
    return ColoredBox(
      color: theme.colorScheme.surface,
      child: Center(
        child: SingleChildScrollView(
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
                  style: theme.textTheme.bodyMedium?.copyWith(
                      color: theme.colorScheme.onSurfaceVariant)),
              if (failure == ScannerFailure.cameraUnavailable &&
                  onRetry != null) ...[
                const SizedBox(height: 24),
                FilledButton(onPressed: onRetry, child: Text(s.retry)),
              ],
            ],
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
