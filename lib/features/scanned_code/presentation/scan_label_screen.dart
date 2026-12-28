import 'package:datarunmobile/core/form/element_template/scan_settings.dart';
import 'package:datarunmobile/features/scanned_code/application/scan_session.dart';
import 'package:datarunmobile/features/scanned_code/presentation/label_scanner_controller.dart';
import 'package:datarunmobile/features/scanned_code/presentation/label_scanner_view.dart';
import 'package:datarunmobile/features/scanned_code/presentation/scan_signals.dart';
import 'package:datarunmobile/features/scanned_code/presentation/scan_words.dart';
import 'package:datarunmobile/generated/l10n.dart';
import 'package:flutter/material.dart';
import 'package:mobile_scanner/mobile_scanner.dart';
import 'package:scanned_code/scanned_code.dart';

/// The single-field flow's camera (scan-flow design part 1): it scans one
/// label for one field and closes once a label is accepted, giving its
/// code. It serves a scanned-code field outside a repeat, and a re-scan
/// from the row editor.
class ScanLabelScreen extends StatefulWidget {
  const ScanLabelScreen({
    super.key,
    required this.settings,
    this.duplicateRow,
    this.reader,
    this.camera,
    this.signals = const ScanSignals(),
  });

  final ScanSettings settings;
  final DuplicateRow? duplicateRow;

  /// For tests: a reader and a camera other than the phone's.
  final ScannedCodeReader? reader;
  final MobileScannerController? camera;
  final ScanSignals signals;

  /// Opens the camera for a field with [settings]: the accepted code, or
  /// null when the screen is closed without one.
  static Future<NormalizedCode?> open(
    BuildContext context, {
    required ScanSettings settings,
    DuplicateRow? duplicateRow,
  }) =>
      Navigator.of(context).push<NormalizedCode>(
        MaterialPageRoute(
          builder: (_) => ScanLabelScreen(
            settings: settings,
            duplicateRow: duplicateRow,
          ),
        ),
      );

  @override
  State<ScanLabelScreen> createState() => _ScanLabelScreenState();
}

class _ScanLabelScreenState extends State<ScanLabelScreen> {
  late final LabelScannerController _controller = LabelScannerController(
    settings: widget.settings,
    onAccepted: _accepted,
    reader: widget.reader,
    duplicateRow: widget.duplicateRow,
    camera: widget.camera,
    signals: widget.signals,
  );

  bool _closing = false;

  /// Shows the accept flash, then closes with [code]. The camera runs on
  /// until the screen closes, so the flash is over the picture; the same
  /// label read again in that time is ignored as just accepted.
  void _accepted(NormalizedCode code) {
    if (_closing) return;
    _closing = true;
    Future<void>.delayed(_controller.flashFor, () {
      if (mounted) Navigator.of(context).pop(code);
    });
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final words = ScanWords(
      widget.settings,
      Localizations.localeOf(context).languageCode,
      S.of(context),
    );
    return Scaffold(
      appBar: AppBar(
        title: Text(S.of(context).scanLabelTitle),
        actions: [ScanTorchButton(controller: _controller)],
      ),
      body: LabelScannerView(controller: _controller, words: words),
    );
  }
}
