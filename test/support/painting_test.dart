import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'painting.dart';

/// The painting helpers fail where they cannot tell what was painted,
/// rather than report it wrong: a rotated text, two texts painted at one
/// place, a scrollbar with nothing to scroll over a painted rectangle.
void main() {
  /// [child] in a 200 x 200 box, left to right.
  Widget box(Widget child) => Directionality(
        textDirection: TextDirection.ltr,
        child: Center(child: SizedBox.square(dimension: 200, child: child)),
      );

  /// [painted]'s failure, if any.
  String? failure(void Function() painted) {
    try {
      painted();
    } on TestFailure catch (failed) {
      return failed.message;
    }
    return null;
  }

  testWidgets('paintedTexts fails on a rotation it cannot follow',
      (tester) async {
    const painter = Key('painter');
    final text = TextPainter(
        text: const TextSpan(text: 'turned'), textDirection: TextDirection.ltr)
      ..layout();
    addTearDown(text.dispose);
    await tester.pumpWidget(
        box(CustomPaint(key: painter, painter: _Turned(text))));
    expect(failure(() => paintedTexts(tester, find.byKey(painter))),
        'paintedTexts cannot follow Symbol("rotate")');
  });

  testWidgets('paintedAt fails where two painted texts match one place',
      (tester) async {
    const rect = Rect.fromLTRB(10, 20, 60, 34);
    const painted = <PaintedText>[
      (box: Rect.fromLTRB(10, 20, 160, 34), clips: []),
      (box: Rect.fromLTRB(10, 20, 60, 34), clips: []),
    ];
    expect(failure(() => paintedAt(painted, rect)),
        '2 texts painted at Rect.fromLTRB(10.0, 20.0, 60.0, 34.0)');
  });

  testWidgets('scrollbarThumb fails where nothing scrolls', (tester) async {
    final controller = ScrollController();
    addTearDown(controller.dispose);
    const within = Key('within');
    await tester.pumpWidget(MaterialApp(
      home: box(Scrollbar(
        key: within,
        controller: controller,
        thumbVisibility: true,
        // Shorter than its view, so nothing to scroll; painted, a
        // rectangle a thumb could be taken for.
        child: SingleChildScrollView(
            controller: controller,
            child: const ColoredBox(
                color: Color(0xFF00FF00), child: SizedBox(height: 100))),
      )),
    ));
    await tester.pumpAndSettle();
    expect(failure(() => scrollbarThumb(tester, find.byKey(within))),
        '0 scrollbar thumbs painted, not one: []');
  });
}

/// [text] painted turned an eighth of a turn, the canvas rotated.
class _Turned extends CustomPainter {
  _Turned(this.text);

  final TextPainter text;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.rotate(math.pi / 4);
    text.paint(canvas, Offset.zero);
  }

  @override
  bool shouldRepaint(_Turned oldDelegate) => false;
}
