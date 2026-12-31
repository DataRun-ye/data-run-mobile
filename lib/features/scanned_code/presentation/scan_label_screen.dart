import 'package:datarunmobile/core/form/element_template/field_template.entity.dart';
import 'package:datarunmobile/core/form/element_template/scan_settings.dart';
import 'package:datarunmobile/features/scanned_code/application/entered_code.dart';
import 'package:datarunmobile/features/scanned_code/application/scan_session.dart';
import 'package:datarunmobile/features/scanned_code/presentation/label_scanner_controller.dart';
import 'package:datarunmobile/features/scanned_code/presentation/label_scanner_view.dart';
import 'package:datarunmobile/features/scanned_code/presentation/scan_signals.dart';
import 'package:datarunmobile/features/scanned_code/presentation/scan_words.dart';
import 'package:datarunmobile/features/scanned_code/presentation/typed_entry_dialog.dart';
import 'package:datarunmobile/generated/l10n.dart';
import 'package:flutter/material.dart';
import 'package:mobile_scanner/mobile_scanner.dart';
import 'package:scanned_code/scanned_code.dart';

/// The single-field flow's camera (scan-flow design part 1): it scans one
/// label for one field and closes once a label is accepted, scanned or
/// typed, giving its code. It serves a scanned-code field outside a repeat,
/// and a re-scan from the row editor. Its bottom bar opens typed entry
/// (design 1.8), as do the refusals and failures that offer it.
class ScanLabelScreen extends StatefulWidget {
  const ScanLabelScreen({
    super.key,
    required this.settings,
    required this.duplicateRow,
    required this.countField,
    this.reader,
    this.camera,
    this.signals = const ScanSignals(),
    this.now,
  });

  final ScanSettings settings;

  /// The record's check of a code another row holds (R6), which the camera
  /// and typed entry refuse; null outside a repeat.
  final DuplicateRow? duplicateRow;

  /// The field a bale's count typed here goes to, as for
  /// [TypedEntryDialog.countField].
  final FieldTemplate? countField;

  /// For tests: a reader, a camera and a clock other than the phone's.
  final ScannedCodeReader? reader;
  final MobileScannerController? camera;
  final ScanSignals signals;
  final DateTime Function()? now;

  /// Opens the camera for a field with [settings]: the accepted code, or
  /// null when the screen is closed without one.
  static Future<EnteredCode?> open(
    BuildContext context, {
    required ScanSettings settings,
    required DuplicateRow? duplicateRow,
    required FieldTemplate? countField,
  }) =>
      Navigator.of(context).push<EnteredCode>(
        MaterialPageRoute(
          builder: (_) => ScanLabelScreen(
            settings: settings,
            duplicateRow: duplicateRow,
            countField: countField,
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
    now: widget.now,
  );

  bool _closing = false;

  /// Shows the accept flash, then closes with [code]. The camera runs on
  /// until the screen closes, so the flash is over the picture; the same
  /// label read again in that time is ignored as just accepted. Closed
  /// meanwhile (back), it closes nothing more: the screen leaving is still
  /// mounted while it animates out, and a pop then would close the screen
  /// below it. It says the code was taken, the screen closing with it; a
  /// second code accepted while it closes, the camera still running, is
  /// dropped though signalled.
  bool _accepted(NormalizedCode code) {
    if (_closing) return true;
    _closing = true;
    Future<void>.delayed(_controller.flashFor, () {
      if (mounted && (ModalRoute.of(context)?.isCurrent ?? false)) {
        Navigator.of(context).pop(EnteredCode(code, EntryMethod.scanned));
      }
    });
    return true;
  }

  /// Typed entry over the camera, which pauses meanwhile; a code given
  /// closes the screen with it, else the camera reads again.
  Future<void> _type({NormalizedCode? baleNumber}) async {
    if (_closing) return;
    await _controller.pause(ScanPause.typedEntry);
    if (!mounted) return;
    final entered = await Navigator.of(context).push<EnteredCode>(
      MaterialPageRoute(
        fullscreenDialog: true,
        builder: (_) => TypedEntryDialog(
          settings: widget.settings,
          action: TypedEntryAction.useCode,
          scannedBaleNumber: baleNumber,
          duplicateRow: widget.duplicateRow,
          countField: widget.countField,
          reader: widget.reader,
          signals: widget.signals,
        ),
      ),
    );
    if (!mounted) return;
    if (entered != null) {
      _closing = true;
      Navigator.of(context).pop(entered);
    } else {
      await _controller.resume(ScanPause.typedEntry);
    }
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
      body: LabelScannerView(
        controller: _controller,
        words: words,
        onType: _type,
      ),
      bottomNavigationBar: ScanBottomBar(onType: _type),
    );
  }
}

/// The camera screen's bottom bar (design 1.8): solid, at least 72 dp tall,
/// with «كتابة الرمز» at its start, an outlined button with the keyboard
/// icon.
class ScanBottomBar extends StatelessWidget {
  const ScanBottomBar({super.key, required this.onType});

  final VoidCallback onType;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Material(
      color: theme.colorScheme.surfaceContainer,
      child: SafeArea(
        top: false,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 72),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            child: Row(
              children: [
                Flexible(
                  child: OutlinedButton.icon(
                    onPressed: onType,
                    icon: const Icon(Icons.keyboard),
                    label: Text(S.of(context).scanTypeCode),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
