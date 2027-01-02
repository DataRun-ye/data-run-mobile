import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

/// Whether the one widget [part] finds stands whole in view: inside
/// [within] (the window, when not given), and taking a hit at its top
/// edge and at its foot, so that nothing covers or cuts it there: no part
/// painted over it, no edge of a view that scrolls it.
bool isWholeInView(WidgetTester tester, Finder part, {Rect? within}) {
  final rect = tester.getRect(part);
  final view = within ??
      Offset.zero & tester.view.physicalSize / tester.view.devicePixelRatio;
  return rect.top >= view.top - 0.01 &&
      rect.bottom <= view.bottom + 0.01 &&
      part.hitTestable(at: const Alignment(0, -0.98)).evaluate().isNotEmpty &&
      part.hitTestable(at: const Alignment(0, 0.98)).evaluate().isNotEmpty;
}
