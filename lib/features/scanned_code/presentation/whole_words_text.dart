import 'package:flutter/material.dart';

/// Text whose words each stand whole on a line (scan-flow design 2.4: a
/// number, or a code's tail, never breaks inside itself). A word is what
/// lies between two spaces; a no-break space or a word joiner holds what
/// it joins in one: «من 607», «…8274», «· 50». A word wider than its line
/// is drawn smaller, to fit it whole, where a [Text] would break inside
/// it. A break the text itself allows inside a word, as after a hyphen,
/// is not held here: a word joiner holds it.
///
/// Words that fit are drawn as a [Text] draws them; a line holding a word
/// drawn smaller keeps the height it had, where its style sets one.
class WholeWordsText extends StatelessWidget {
  WholeWordsText(String text, {super.key, this.style})
      : span = TextSpan(text: text);

  const WholeWordsText.rich(this.span, {super.key, this.style});

  /// The words, in spans of text alone.
  final TextSpan span;

  /// As a [Text]'s style: over the [DefaultTextStyle], under [span]'s.
  final TextStyle? style;

  /// The room a word drawn smaller leaves to its line's end: its width
  /// measured alone, and in its line, may differ by a rounding.
  static const _slack = 1.0;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
        builder: (context, constraints) =>
            Text.rich(_fitted(context, constraints.maxWidth), style: style),
      );

  /// [span], each word wider than [width] drawn smaller to fit it.
  TextSpan _fitted(BuildContext context, double width) {
    if (!width.isFinite) return span;
    var root = DefaultTextStyle.of(context).style.merge(style);
    if (MediaQuery.boldTextOf(context)) {
      root = root.merge(const TextStyle(fontWeight: FontWeight.bold));
    }
    final scaler = MediaQuery.textScalerOf(context);
    final direction = Directionality.of(context);
    final locale = Localizations.maybeLocaleOf(context);

    // The span's texts in order, cut at their spaces, each with its whole
    // style and its word; a space belongs to none.
    final pieces = <({String text, TextStyle style, int? word})>[];
    var words = 0;
    var inWord = false;
    void cut(InlineSpan inline, TextStyle parent) {
      final text = inline as TextSpan;
      final merged = parent.merge(text.style);
      for (final match in RegExp(' +|[^ ]+').allMatches(text.text ?? '')) {
        final space = match[0]!.startsWith(' ');
        if (!space && !inWord) words++;
        inWord = !space;
        pieces
            .add((text: match[0]!, style: merged, word: space ? null : words));
      }
      for (final child in text.children ?? const <InlineSpan>[]) {
        cut(child, merged);
      }
    }

    cut(span, root);

    // Its line as high as before: a word drawn smaller moves nothing
    // under it.
    TextStyle smaller(TextStyle style, double scale) => style.copyWith(
          fontSize: (style.fontSize ?? 14) * scale,
          height: style.height == null ? null : style.height! / scale,
        );
    double widthOf(int word, double scale) {
      final painter = TextPainter(
        text: TextSpan(children: [
          for (final piece in pieces)
            if (piece.word == word)
              TextSpan(text: piece.text, style: smaller(piece.style, scale)),
        ]),
        textDirection: direction,
        textScaler: scaler,
        locale: locale,
      )..layout();
      final width = painter.maxIntrinsicWidth;
      painter.dispose();
      return width;
    }

    final scales = <int, double>{};
    for (var word = 1; word <= words; word++) {
      final natural = widthOf(word, 1);
      if (natural <= width) continue;
      final room = width - _slack;
      var scale = room / natural;
      while (scale > 0.1 && widthOf(word, scale) > room) {
        scale *= 0.97;
      }
      scales[word] = scale;
    }
    if (scales.isEmpty) return span;
    return TextSpan(children: [
      for (final piece in pieces)
        TextSpan(
          text: piece.text,
          style: switch (scales[piece.word]) {
            final scale? => smaller(piece.style, scale),
            null => piece.style,
          },
        ),
    ]);
  }
}
