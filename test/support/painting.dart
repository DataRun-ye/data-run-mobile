import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';

/// A text as it was painted: the box its paragraph was painted in, on the
/// screen, and the clips in force as it was, on the screen too, outermost
/// first.
typedef PaintedText = ({Rect box, List<Rect> clips});

/// The texts the one render object [painter] finds paints, in the order it
/// paints them, as the `paints` matcher records its painting.
List<PaintedText> paintedTexts(WidgetTester tester, Finder painter) {
  final texts = <PaintedText>[];
  // The canvas's transform and clips, as each save stacks them.
  final origin = tester.getTopLeft(painter);
  final states = [
    (
      transform: Matrix4.translationValues(origin.dx, origin.dy, 0),
      clips: const <Rect>[],
    ),
  ];
  void apply(Matrix4 by) => states.last.transform.multiply(by);
  for (final (method, arguments) in _paintCalls(painter)) {
    final transform = states.last.transform;
    switch (method) {
      case #save || #saveLayer:
        states.add((transform: transform.clone(), clips: states.last.clips));
      case #restore:
        states.removeLast();
      case #translate:
        apply(Matrix4.translationValues(
            arguments[0]! as double, arguments[1]! as double, 0));
      case #scale:
        apply(Matrix4.diagonal3Values(arguments[0]! as double,
            (arguments[1] ?? arguments[0])! as double, 1));
      case #transform:
        apply(Matrix4.fromFloat64List(arguments[0]! as Float64List));
      case #clipRect:
        final clip =
            MatrixUtils.transformRect(transform, arguments[0]! as Rect);
        states.last = (
          transform: transform,
          clips: [...states.last.clips, clip],
        );
      case #drawParagraph:
        final paragraph = arguments[0]! as ui.Paragraph;
        final at = arguments[1]! as Offset;
        texts.add((
          box: MatrixUtils.transformRect(
              transform, at & Size(paragraph.width, paragraph.height)),
          clips: states.last.clips,
        ));
    }
  }
  return texts;
}

/// Where in [texts] the text laid out at [rect] was painted: the first
/// whose box has [rect]'s top and height and spans its width (a paragraph
/// laid out wider than its text, right to left, is painted from further
/// left); -1 where none was.
int paintedAt(List<PaintedText> texts, Rect rect) => texts.indexWhere((text) =>
    (text.box.top - rect.top).abs() < 0.01 &&
    (text.box.height - rect.height).abs() < 0.01 &&
    text.box.left <= rect.left + 0.01 &&
    text.box.right >= rect.right - 0.01);

/// The thumb of the [Scrollbar] the one render object [scrollbar] finds
/// paints, on the screen: the last rectangle it paints, as a scrollbar's
/// painter paints its track first and its thumb last.
Rect scrollbarThumb(WidgetTester tester, Finder scrollbar) {
  Rect? thumb;
  for (final (method, arguments) in _paintCalls(scrollbar)) {
    thumb = switch (method) {
      #drawRect => arguments[0]! as Rect,
      #drawRRect => (arguments[0]! as RRect).outerRect,
      _ => thumb,
    };
  }
  if (thumb == null) fail('the scrollbar painted no thumb');
  return thumb.shift(tester.getTopLeft(scrollbar));
}

/// The canvas calls the one render object [painter] finds makes as it
/// paints, at its own origin.
List<(Symbol, List<Object?>)> _paintCalls(Finder painter) {
  final calls = <(Symbol, List<Object?>)>[];
  expect(
      painter,
      paints
        ..everything((method, arguments) {
          calls.add((method, arguments));
          return true;
        }));
  return calls;
}
