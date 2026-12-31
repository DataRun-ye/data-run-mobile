import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';

/// What no line may part, in a paragraph's words (scan-flow design 2.4): a
/// code's tail from its «…», a «·» with the count it leads, and each
/// number.
final _pieces = RegExp('…\u2060[^\\s\u2069]+|·[\u00A0\u2066]*\\d+|\\d+');

/// The pieces of [paragraph]'s words its lines part or leave outside its
/// width, each as «piece: its boxes»; empty when each stands whole on one
/// line. Boxes as high as their line, so that two on one line share their
/// top whatever font drew them.
List<String> partedIn(RenderParagraph paragraph) {
  final words = paragraph.text.toPlainText();
  final width = paragraph.size.width;
  return [
    for (final piece in _pieces.allMatches(words))
      if (paragraph.getBoxesForSelection(
              TextSelection(baseOffset: piece.start, extentOffset: piece.end),
              boxHeightStyle: ui.BoxHeightStyle.max)
          case final boxes
          when {for (final box in boxes) box.top.round()}.length > 1 ||
              boxes.any((box) => box.left < -0.5 || box.right > width + 0.5))
        '«${piece[0]}»: ${[
          for (final box in boxes)
            '${box.left.toStringAsFixed(1)}..${box.right.toStringAsFixed(1)} '
                'at ${box.top.toStringAsFixed(1)}',
        ].join(', ')} in $width',
  ];
}
