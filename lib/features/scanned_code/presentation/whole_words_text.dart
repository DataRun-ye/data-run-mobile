import 'dart:math' as math;

import 'package:flutter/material.dart';

/// Text whose words each stand whole on a line (scan-flow design 2.4: a
/// number, or a code's tail, never breaks inside itself). A word is what
/// lies between two spaces; a no-break space or a word joiner holds what
/// it joins in one: «من 607», «…8274», «· 50». A word wider than its line
/// is drawn smaller, at the largest size that fits it whole, where a
/// [Text] would break inside it: down to half the size the text scale
/// gives it, never under 11 dp, and at that least size where only it fits.
/// A word wider than its line even there is drawn at its size, and breaks
/// where its line ends, as a [Text] breaks it. A break the text itself
/// allows inside a word, as after a hyphen, is not held here: a word
/// joiner holds it.
///
/// Words that fit are drawn as a [Text] draws them; a line holding a word
/// drawn smaller keeps the height it had, where its style sets one.
///
/// A [softJoin] between two spans of words holds the words beside it on
/// one line where together they fit a line, and lets a line break there
/// where they do not: «…8274 · 50» stays whole, unless it is wider than
/// its line.
class WholeWordsText extends StatelessWidget {
  WholeWordsText(String text, {super.key, this.style})
      : span = TextSpan(text: text);

  const WholeWordsText.rich(this.span, {super.key, this.style});

  /// The words, in spans of text alone.
  final TextSpan span;

  /// As a [Text]'s style: over the [DefaultTextStyle], under [span]'s.
  final TextStyle? style;

  /// A space that joins the words beside it where together they fit a
  /// line, as a no-break space, and parts them where they do not, as a
  /// space. Flutter has no such space: the words joined are measured
  /// against the line, and drawn with the one or the other. A span of its
  /// own, set among [span]'s children, never a character of the words: no
  /// text can carry one. Outside a WholeWordsText it reads as a space.
  static const TextSpan softJoin = _SoftJoin();

  /// The room a word drawn smaller leaves to its line's end: its width
  /// measured alone, and in its line, may differ by a rounding.
  static const _slack = 1.0;

  /// The least part of the size the text scale gives a word that it is
  /// drawn at: half, so that at text 2.0 a word drawn smaller is as large
  /// as at text 1.0 at least, and the text size the person chose is not
  /// undone.
  static const _least = 0.5;

  /// The least size a word is drawn at, in logical pixels, whatever the
  /// text scale: the smallest of Material 3's type scale (labelSmall, 11
  /// sp), under which a phone's text no longer reads.
  static const _smallest = 11.0;

  /// How many times the scales between a word's least, where it fits, and
  /// its size, where it does not, are halved: its size is drawn within
  /// 1/256 of that range of the largest that fits. A word wider than its
  /// line is laid out 10 times at most, its size, its least and each
  /// halving; a word that fits, once. The words a [softJoin] holds are laid
  /// out once more, held as one word, to learn whether they fit a line
  /// together.
  static const _halvings = 8;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
        builder: (context, constraints) =>
            Text.rich(_fitted(context, constraints.maxWidth), style: style),
      );

  /// [span], each [softJoin] a no-break space or a space, and each word
  /// wider than [width] drawn smaller to fit it.
  TextSpan _fitted(BuildContext context, double width) {
    final joins = !span.visitChildren((inline) => inline is! _SoftJoin);
    if (!width.isFinite && !joins) return span;
    var root = DefaultTextStyle.of(context).style.merge(style);
    if (MediaQuery.boldTextOf(context)) {
      root = root.merge(const TextStyle(fontWeight: FontWeight.bold));
    }
    final scaler = MediaQuery.textScalerOf(context);
    final direction = Directionality.of(context);
    final locale = Localizations.maybeLocaleOf(context);

    // The span's texts in order, cut at their spaces, each with its whole
    // style and its word; a space belongs to none. The soft joins, by
    // their place among them: a no-break space of the word it is in, as
    // its [_Piece.join], where [holds] holds it, else a space.
    List<_Piece> cut(bool Function(int join) holds) {
      final pieces = <_Piece>[];
      var words = 0;
      var next = 0;
      var inWord = false;
      void visit(InlineSpan inline, TextStyle parent) {
        final text = inline as TextSpan;
        final merged = parent.merge(text.style);
        final join = text is _SoftJoin ? next++ : null;
        final own = switch (join) {
          null => text.text ?? '',
          final place => holds(place) ? _noBreak : ' ',
        };
        for (final match in RegExp(' +|[^ ]+').allMatches(own)) {
          final space = match[0]!.startsWith(' ');
          if (!space && !inWord) words++;
          inWord = !space;
          pieces.add((
            text: match[0]!,
            style: merged,
            word: space ? null : words,
            join: space ? null : join,
          ));
        }
        for (final child in text.children ?? const <InlineSpan>[]) {
          visit(child, merged);
        }
      }

      visit(span, root);
      return pieces;
    }

    // Its line as high as before: a word drawn smaller moves nothing
    // under it. A line is as high as its size, as the text scaler gives
    // it, times its style's height; a scaler may scale a smaller size by
    // more (Android 14's does), so the two sizes are its own.
    TextStyle smaller(TextStyle style, double scale) {
      final size = style.fontSize ?? 14;
      final height = style.height;
      return style.copyWith(
        fontSize: size * scale,
        height: height == null
            ? null
            : height * scaler.scale(size) / scaler.scale(size * scale),
      );
    }

    double widthOf(List<_Piece> pieces, int word, double scale) {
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

    final room = width - _slack;
    var pieces = cut((_) => true);
    if (joins) {
      // Each soft join, in order: whether the words it joins, one word
      // here, fit a line.
      final fit = <int, bool>{};
      final holds = <bool>[
        for (final piece in pieces)
          if ((piece.word, piece.join) case (final word?, final _?))
            fit[word] ??= widthOf(pieces, word, 1) <= room,
      ];
      pieces = cut((join) => holds[join]);
    }

    // Whether [word] drawn at [scale] of its size still reads: each of its
    // texts at [_least] of the size the scaler gives it, or more, and at
    // [_smallest] or more.
    bool legible(int word, double scale) => pieces.every((piece) {
          if (piece.word != word) return true;
          final size = piece.style.fontSize ?? 14;
          return scaler.scale(size * scale) >=
              math.max(_least * scaler.scale(size), _smallest);
        });

    // The least scale [word] reads at, to a billionth, the scaler's curve
    // whatever it is; null where it reads at its size alone.
    double? leastOf(int word) {
      if (!legible(word, 1)) return null;
      var unread = 0.0, read = 1.0;
      for (var halving = 0; halving < 30; halving++) {
        final scale = (unread + read) / 2;
        if (legible(word, scale)) {
          read = scale;
        } else {
          unread = scale;
        }
      }
      return read;
    }

    final scales = <int, double>{};
    final words = pieces.fold<int>(0, (most, piece) => piece.word ?? most);
    for (var word = 1; word <= words; word++) {
      final natural = widthOf(pieces, word, 1);
      if (natural <= width) continue;
      // The largest size that fits it, down to the least that reads; a
      // word wider than its line even there keeps its size. Its width is
      // measured, never taken for its size times a constant: its letters'
      // spacing keeps its dp at any size, and a scaler may scale a small
      // size by more. The least first, then the halvings between the
      // largest scale found to fit and the least found not to.
      final least = leastOf(word);
      if (least == null || widthOf(pieces, word, least) > room) continue;
      var fits = least, wide = 1.0;
      for (var halving = 0; halving < _halvings; halving++) {
        final scale = (fits + wide) / 2;
        if (widthOf(pieces, word, scale) <= room) {
          fits = scale;
        } else {
          wide = scale;
        }
      }
      scales[word] = fits;
    }
    if (scales.isEmpty && !joins) return span;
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

  static const _noBreak = '\u00A0';
}

/// A text of a [WholeWordsText]'s span, its whole style, its word, and
/// the soft join it is, held.
typedef _Piece = ({String text, TextStyle style, int? word, int? join});

/// [WholeWordsText.softJoin]: a space, to a span that does not know it.
class _SoftJoin extends TextSpan {
  const _SoftJoin() : super(text: ' ');
}
