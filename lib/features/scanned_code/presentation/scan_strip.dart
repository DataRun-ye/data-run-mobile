import 'package:datarunmobile/features/scanned_code/application/scan_session.dart';
import 'package:datarunmobile/features/scanned_code/presentation/label_scanner_controller.dart';
import 'package:datarunmobile/features/scanned_code/presentation/scan_words.dart';
import 'package:flutter/material.dart';

/// A strip's one action, such as typing the code.
typedef StripAction = ({String label, VoidCallback onPressed});

/// What shows under the frame (scan-flow design 1.2, 1.3 and 2.4): a hint
/// in the neutral pill, or a refusal in its strip, its icon and first words
/// carrying the difference as much as its colour. Opaque, never translucent:
/// it sits over the camera's picture.
class ScanStrip extends StatelessWidget {
  const ScanStrip({
    super.key,
    required this.message,
    required this.words,
    this.action,
  });

  final ScanMessage message;
  final ScanWords words;

  /// The refusal's action, if it has one here.
  final StripAction? action;

  @override
  Widget build(BuildContext context) {
    final strip = switch (message) {
      HintMessage(:final hint) => _Pill(text: words.hint(hint)),
      RefusalMessage(:final refused) => _Strip(
          kind: _kindOf(refused),
          words: words.refusal(refused),
          action: action,
        ),
    };
    return Semantics(liveRegion: true, container: true, child: strip);
  }

  static _StripKind _kindOf(LabelRefused refused) {
    if (refused.refusal == Refusal.duplicate) return _StripKind.duplicate;
    return refused.signalled ? _StripKind.refused : _StripKind.neutral;
  }
}

enum _StripKind { refused, duplicate, neutral }

class _Pill extends StatelessWidget {
  const _Pill({required this.text});

  final String text;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Center(
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: scheme.inverseSurface,
          borderRadius: BorderRadius.circular(12),
        ),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 16),
          child: Text(
            text,
            textAlign: TextAlign.center,
            style: Theme.of(context)
                .textTheme
                .bodyMedium
                ?.copyWith(color: scheme.onInverseSurface),
          ),
        ),
      ),
    );
  }
}

class _Strip extends StatelessWidget {
  const _Strip({required this.kind, required this.words, this.action});

  final _StripKind kind;
  final StripWords words;
  final StripAction? action;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;
    final (background, foreground, icon) = switch (kind) {
      _StripKind.refused => (
          scheme.errorContainer,
          scheme.onErrorContainer,
          Icons.close,
        ),
      _StripKind.duplicate => (
          scheme.tertiaryContainer,
          scheme.onTertiaryContainer,
          Icons.repeat,
        ),
      _StripKind.neutral => (
          scheme.inverseSurface,
          scheme.onInverseSurface,
          Icons.info,
        ),
    };
    final action = this.action;
    final button = action == null
        ? null
        : TextButton(
            onPressed: action.onPressed,
            style: TextButton.styleFrom(
              foregroundColor: foreground,
              minimumSize: const Size(48, 48),
            ),
            child: Text(action.label),
          );
    // At a large text size the action goes under the words, which keep
    // the strip's width.
    final actionBelow =
        MediaQuery.textScalerOf(context).scale(_textSize) > _textSize * 1.3;
    return Material(
      color: background,
      elevation: 2,
      borderRadius: BorderRadius.circular(12),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 16),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(icon, color: foreground),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(words.title,
                      style: text.titleSmall?.copyWith(color: foreground)),
                  const SizedBox(height: 2),
                  Text(words.body,
                      style: text.bodyMedium?.copyWith(color: foreground)),
                  if (button != null && actionBelow)
                    Align(alignment: AlignmentDirectional.centerEnd, child: button),
                ],
              ),
            ),
            if (button != null && !actionBelow) button,
          ],
        ),
      ),
    );
  }

  static const _textSize = 14.0;
}
