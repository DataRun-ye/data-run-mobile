import 'package:datarunmobile/features/scanned_code/application/scan_session.dart';
import 'package:datarunmobile/features/scanned_code/presentation/label_scanner_controller.dart';
import 'package:datarunmobile/features/scanned_code/presentation/scan_words.dart';
import 'package:datarunmobile/features/scanned_code/presentation/whole_words_text.dart';
import 'package:flutter/material.dart';

/// A strip's one action, such as typing the code.
typedef StripAction = ({String label, VoidCallback onPressed});

/// What shows under the frame (scan-flow design 1.2, 1.3, 2.2 and 2.4): a
/// hint in the neutral pill, a refusal in its strip, or a label just added
/// in the accepted strip, its icon and first words carrying the difference
/// as much as its colour. Opaque, never translucent: it sits over the
/// camera's picture. It takes its words' height; given less, its words
/// scroll, a refusal's title with its body, shown from the title, and its
/// action stays in view. A word of its title wider than its line, such as
/// a long code's tail, is drawn smaller, never broken (design 2.4).
class ScanStrip extends StatelessWidget {
  const ScanStrip({
    super.key,
    required this.message,
    required this.words,
    this.action,
    this.accepted,
    this.refusal,
    this.least = false,
  });

  final ScanMessage message;
  final ScanWords words;

  /// The strip's action, if it has one here: a refusal's way out, an
  /// accept's undo.
  final StripAction? action;

  /// The accepted strip's words: the row added, as its screen names it
  /// («أُضيف: بندل …8274 · 50»), a [WholeWordsText.softJoin] among them
  /// where they may part only if they do not fit a line together.
  final TextSpan Function(AcceptedMessage message)? accepted;

  /// A screen's own words for a refusal, where they differ from the
  /// field's: the continuous screen's one-line duplicate.
  final StripWords Function(LabelRefused refused)? refusal;

  /// Whether this is the strip's least height alone: its padding and its
  /// action, its words given no room. Given less, its action would not
  /// fit. What a screen lays out, unseen, to learn it.
  final bool least;

  /// Whether the text is so large that an action goes under the words of
  /// a strip with a body, which keeps the strip's width. A strip of a title
  /// alone keeps its action beside it: under it, it would add a line.
  static bool actionBelow(BuildContext context) =>
      MediaQuery.textScalerOf(context).scale(_Strip._textSize) >
      _Strip._textSize * 1.3;

  /// The accepted strip of [title], with [action] beside it: what a
  /// screen lays out, unseen, to learn the height an accept takes.
  static Widget acceptedOf(TextSpan title, {StripAction? action}) => _Strip(
        kind: _StripKind.accepted,
        title: title,
        action: action,
      );

  @override
  Widget build(BuildContext context) {
    final strip = switch (message) {
      HintMessage(:final hint) => _Pill(text: words.hint(hint), least: least),
      RefusalMessage(:final refused) => _Strip.words(
          refusal?.call(refused) ?? words.refusal(refused),
          kind: _kindOf(refused),
          action: action,
          least: least,
        ),
      final AcceptedMessage message => _Strip(
          kind: _StripKind.accepted,
          title: accepted?.call(message) ?? const TextSpan(),
          action: action,
          least: least,
        ),
    };
    return Semantics(liveRegion: true, container: true, child: strip);
  }

  static _StripKind _kindOf(LabelRefused refused) {
    if (refused.refusal == Refusal.duplicate) return _StripKind.duplicate;
    return refused.signalled ? _StripKind.refused : _StripKind.neutral;
  }
}

enum _StripKind { accepted, refused, duplicate, neutral }

/// A hint's pill: its words' height; given less, its words scroll, as a
/// strip's do.
class _Pill extends StatefulWidget {
  const _Pill({required this.text, this.least = false});

  final String text;
  final bool least;

  @override
  State<_Pill> createState() => _PillState();
}

class _PillState extends State<_Pill> {
  final _scroll = ScrollController();

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Center(
      heightFactor: 1,
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: scheme.inverseSurface,
          borderRadius: BorderRadius.circular(12),
        ),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 16),
          child: widget.least
              ? const SizedBox.shrink()
              : Scrollbar(
                  controller: _scroll,
                  thumbVisibility: true,
                  child: SingleChildScrollView(
                    controller: _scroll,
                    child: Text(
                      widget.text,
                      textAlign: TextAlign.center,
                      style: Theme.of(context)
                          .textTheme
                          .bodyMedium
                          ?.copyWith(color: scheme.onInverseSurface),
                    ),
                  ),
                ),
        ),
      ),
    );
  }
}

class _Strip extends StatefulWidget {
  const _Strip({
    required this.kind,
    required this.title,
    this.action,
    this.least = false,
  }) : body = '';

  _Strip.words(StripWords words,
      {required this.kind, this.action, this.least = false})
      : title = TextSpan(text: words.title),
        body = words.body;

  final _StripKind kind;
  final TextSpan title;
  final String body;
  final StripAction? action;
  final bool least;

  static const _textSize = 14.0;

  @override
  State<_Strip> createState() => _StripState();
}

class _StripState extends State<_Strip> {
  final _scroll = ScrollController();

  @override
  void didUpdateWidget(_Strip old) {
    super.didUpdateWidget(old);
    // A strip's new words read from their start.
    if ((old.title != widget.title || old.body != widget.body) &&
        _scroll.hasClients) {
      _scroll.jumpTo(0);
    }
  }

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final body = widget.body;
    final scheme = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;
    final (background, foreground, icon) = switch (widget.kind) {
      _StripKind.accepted => (
          scheme.primaryContainer,
          scheme.onPrimaryContainer,
          Icons.check,
        ),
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
    final action = widget.action;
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
    final actionBelow = ScanStrip.actionBelow(context) && body.isNotEmpty;
    // An action beside the words spans the strip's padding, as a snackbar's
    // does: one line of words with its action stays 48 dp tall.
    final beside = button != null && !actionBelow;
    const words12 = EdgeInsets.symmetric(vertical: 12);
    // Words given less height than they take scroll, a title with its
    // body, so that nothing overflows where even the title and the action
    // under it would not fit: a title alone (an accept's, at a large text,
    // of a long count), or a refusal's, shown from its title. The action
    // stays in view.
    Widget scrolling(Widget words) => widget.least
        ? const SizedBox.shrink()
        : Flexible(
            child: Scrollbar(
              controller: _scroll,
              thumbVisibility: true,
              child: SingleChildScrollView(controller: _scroll, child: words),
            ),
          );
    final title = WholeWordsText.rich(widget.title,
        style: text.titleSmall?.copyWith(color: foreground));
    return Material(
      color: background,
      elevation: 2,
      borderRadius: BorderRadius.circular(12),
      child: Padding(
        padding: EdgeInsetsDirectional.only(start: 16, end: beside ? 8 : 16),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(padding: words12, child: Icon(icon, color: foreground)),
            const SizedBox(width: 12),
            Expanded(
              child: Padding(
                padding: words12,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    scrolling(body.isEmpty
                        ? title
                        : Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              title,
                              const SizedBox(height: 2),
                              Text(body,
                                  style: text.bodyMedium
                                      ?.copyWith(color: foreground)),
                            ],
                          )),
                    if (button != null && actionBelow)
                      Align(alignment: AlignmentDirectional.centerEnd, child: button),
                  ],
                ),
              ),
            ),
            if (beside) button,
          ],
        ),
      ),
    );
  }
}
