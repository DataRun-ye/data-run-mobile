/// Frames checked one by one, on what each painted.
library;

import 'package:flutter_test/flutter_test.dart';

/// The check of the frame being pumped ([pumpFrame]), if any.
void Function()? _check;

/// Whether the frame hook is in place: a frame's persistent callbacks
/// cannot be taken away, so it is added once and runs [_check].
bool _hooked = false;

/// One frame of 16 ms, [painted] checked on what it painted: as the frame
/// is drawn, after its layout and paint and before every callback asked
/// for after it, those of the frames before among them (a scroll such a
/// callback makes moves what the tree reports at once, but what the
/// screen shows in the next frame only). A frame is drawn only where one
/// was scheduled, as on a phone: where none was, nothing is checked and
/// the test fails, saying no frame was drawn.
Future<void> pumpFrame(WidgetTester tester, void Function() painted) async {
  if (!_hooked) {
    _hooked = true;
    tester.binding.addPersistentFrameCallback((_) => _check?.call());
  }
  var checked = false;
  (Object, StackTrace)? failed;
  _check = () {
    checked = true;
    try {
      painted();
    } catch (error, stack) {
      failed = (error, stack);
    }
  };
  try {
    await tester.pump(const Duration(milliseconds: 16));
  } finally {
    _check = null;
  }
  if (failed case (final error, final stack)) {
    Error.throwWithStackTrace(error, stack);
  }
  if (!checked) fail('no frame was drawn');
}

/// Frames of 16 ms until none is scheduled and [done] holds, [each]
/// checked on what every one painted ([pumpFrame]); not so within 120
/// frames, the test fails, saying [what].
Future<void> eachFrameToRest(
    WidgetTester tester, String what, void Function(int frame) each,
    {bool Function()? done}) async {
  for (var frame = 1;; frame++) {
    await pumpFrame(tester, () => each(frame));
    if (!tester.binding.hasScheduledFrame && (done?.call() ?? true)) return;
    if (frame >= 120) fail('$what: not at rest in 120 frames');
  }
}
