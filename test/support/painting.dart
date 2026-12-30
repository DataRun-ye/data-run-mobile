import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

/// A text as it was painted: the box its paragraph was painted in, on the
/// screen, and the clips in force as it was, on the screen too, outermost
/// first.
typedef PaintedText = ({Rect box, List<Rect> clips});

/// The texts the one render object [painter] finds paints, in the order it
/// paints them, as the `paints` matcher records its painting. It follows
/// the canvas's saves, translations, scales, transforms and rectangular
/// clips, and fails on any call it cannot follow (a rotation, a skew, a
/// clip of another shape, a picture), which would place or cut the texts
/// after it otherwise than it reports.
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
      case _ when _draws.contains(method):
        // Draws, and moves or cuts nothing after it.
        break;
      default:
        fail('paintedTexts cannot follow $method');
    }
  }
  return texts;
}

/// The canvas's calls that draw and change neither its transform nor its
/// clip.
const _draws = {
  #drawArc,
  #drawCircle,
  #drawColor,
  #drawDRRect,
  #drawImage,
  #drawImageNine,
  #drawImageRect,
  #drawLine,
  #drawOval,
  #drawPaint,
  #drawPath,
  #drawPoints,
  #drawRRect,
  #drawRSuperellipse,
  #drawRawPoints,
  #drawRect,
  #drawShadow,
  #drawVertices,
};

/// Where in [texts] the text laid out at [rect] was painted: the one whose
/// box has [rect]'s top and height, spans its width, and starts at its
/// left or ends at its right (a paragraph laid out wider than its text is
/// painted from the text's start, further left right to left); -1 where
/// none was. Two such texts fail it: it cannot tell which is the one laid
/// out there.
int paintedAt(List<PaintedText> texts, Rect rect) {
  bool near(double a, double b) => (a - b).abs() < 0.01;
  final found = [
    for (final (index, text) in texts.indexed)
      if (near(text.box.top, rect.top) &&
          near(text.box.height, rect.height) &&
          text.box.left <= rect.left + 0.01 &&
          text.box.right >= rect.right - 0.01 &&
          (near(text.box.left, rect.left) || near(text.box.right, rect.right)))
        index,
  ];
  if (found.length > 1) fail('${found.length} texts painted at $rect');
  return found.firstOrNull ?? -1;
}

/// The thumbs the scrollbars in [within] paint, on the screen, in the
/// order they stand in the tree: each scrollbar's painter painted alone,
/// as it is over its scroll view. A painter paints its track, the track's
/// border and its thumb (scrollbar.dart L620-L639), or nothing where there
/// is nothing to scroll; a scrollbar that paints nothing adds no thumb.
List<Rect> scrollbarThumbs(WidgetTester tester, Finder within) {
  final painters = find.descendant(
      of: within,
      matching: find.byWidgetPredicate((widget) =>
          widget is CustomPaint && widget.foregroundPainter is ScrollbarPainter));
  return [
    for (final element in painters.evaluate())
      if (_thumbOf(element) case final thumb?)
        thumb.shift(
            (element.renderObject! as RenderBox).localToGlobal(Offset.zero)),
  ];
}

/// The thumb the one scrollbar in [within] paints, on the screen; failing
/// where it paints none, or where more than one scrollbar paints one.
Rect scrollbarThumb(WidgetTester tester, Finder within) {
  final thumbs = scrollbarThumbs(tester, within);
  if (thumbs.length != 1) {
    fail('${thumbs.length} scrollbar thumbs painted, not one: $thumbs');
  }
  return thumbs.single;
}

/// The thumb [element]'s scrollbar painter paints, at the painter's
/// origin; null where it paints nothing.
Rect? _thumbOf(Element element) {
  final canvas = TestRecordingCanvas();
  (element.widget as CustomPaint)
      .foregroundPainter!
      .paint(canvas, (element.renderObject! as RenderBox).size);
  final calls = [
    for (final RecordedInvocation(:invocation) in canvas.invocations)
      (invocation.memberName, invocation.positionalArguments.first),
  ];
  return switch (calls) {
    [] => null,
    [
      (#drawRect || #drawRRect, _),
      (#drawLine, _),
      (#drawRect, final Rect thumb),
    ] =>
      thumb,
    [
      (#drawRect || #drawRRect, _),
      (#drawLine, _),
      (#drawRRect, final RRect thumb),
    ] =>
      thumb.outerRect,
    _ => fail('a scrollbar painted ${calls.map((call) => call.$1)}, no '
        'track, border and thumb'),
  };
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
