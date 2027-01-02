import 'package:datarunmobile/features/scanned_code/presentation/reveal_whole.dart';
import 'package:flutter_test/flutter_test.dart';

/// The scroll that brings a part into view whole ([revealWhole]), at each
/// side of where the part stands: in view, below, above, at either edge,
/// and taller than the view. Scrolls in dp, invented: a view 200 high, a
/// part 80 high whose top is at 300 in what scrolls, so that the scroll 300
/// puts its top at the view's top and 180 its foot at the view's foot; a
/// part 260 high at 300 to 560 (foot 360, past its top); one 200 high, as
/// high as the view (foot 300, at its top).
void main() {
  for (final (name, pixels, top, foot, expected) in const [
    ('in view, its top at the view\'s top', 300.0, 300.0, 180.0, 300.0),
    ('in view, its foot at the view\'s foot', 180.0, 300.0, 180.0, 180.0),
    ('in view, between', 240.0, 300.0, 180.0, 240.0),
    ('below, cut at the view\'s foot', 179.75, 300.0, 180.0, 180.0),
    ('below, out of view', 0.0, 300.0, 180.0, 180.0),
    ('above, cut at the view\'s top', 300.25, 300.0, 180.0, 300.0),
    ('above, out of view', 900.0, 300.0, 180.0, 300.0),
    ('taller than the view, below it', 0.0, 300.0, 360.0, 300.0),
    ('taller than the view, its top in view', 280.0, 300.0, 360.0, 300.0),
    ('taller than the view, scrolled past its top', 320.0, 300.0, 360.0, 300.0),
    ('as high as the view, below it', 0.0, 300.0, 300.0, 300.0),
  ]) {
    test('a part $name: the scroll from $pixels is $expected', () {
      expect(revealWhole(pixels, top: top, foot: foot), expected);
    });
  }
}
