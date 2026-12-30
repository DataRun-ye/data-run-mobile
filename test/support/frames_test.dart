import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import 'frames.dart';

/// [pumpFrame] checks each frame on what it painted. A list 2,100 high in
/// a window 600 high, the box at its top 100 high.
void main() {
  const top = Key('top');

  Future<ScrollController> showList(WidgetTester tester) async {
    final controller = ScrollController();
    addTearDown(controller.dispose);
    await tester.pumpWidget(Directionality(
      textDirection: TextDirection.ltr,
      child: SingleChildScrollView(
        controller: controller,
        child: const Column(children: [
          SizedBox(key: top, height: 100),
          SizedBox(height: 2000),
        ]),
      ),
    ));
    await tester.pumpAndSettle();
    return controller;
  }

  testWidgets(
      'a scroll a callback after the frame before makes is checked in the '
      'frame that paints it', (tester) async {
    final controller = await showList(tester);
    // Asked for in the first frame's callbacks after it, so run after the
    // second frame, which paints the list as it was.
    tester.binding.addPostFrameCallback((_) =>
        tester.binding.addPostFrameCallback((_) => controller.jumpTo(500)));
    final tops = <double>[];
    for (var frame = 0; frame < 3; frame++) {
      await pumpFrame(
          tester, () => tops.add(tester.getTopLeft(find.byKey(top)).dy));
    }
    expect(tops, [0.0, 0.0, -500.0]);
  });

  testWidgets('a frame is drawn and checked where none was scheduled',
      (tester) async {
    await showList(tester);
    expect(tester.binding.hasScheduledFrame, isFalse);
    var checks = 0;
    await pumpFrame(tester, () => checks++);
    expect(checks, 1);
  });

  testWidgets('a check that fails fails the frame', (tester) async {
    await showList(tester);
    Object? failed;
    try {
      await pumpFrame(tester, () => fail('cut'));
    } on TestFailure catch (failure) {
      failed = failure.message;
    }
    expect(failed, 'cut');
  });
}
