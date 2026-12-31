import 'package:datarunmobile/features/scanned_code/presentation/row_sheet_room.dart';
import 'package:flutter_test/flutter_test.dart';

/// What of a row's sheet scrolls with its details ([rowSheetScrolling]),
/// at each boundary of its two thresholds: the actions scroll where the
/// count and they are taller than the room, the headline with «إغلاق» (the
/// header) where the three are. Heights in dp, invented: a bale's count
/// 100 high, its actions 60, its header 80; a net's sheet has no count.
/// A quarter of a dp, exact in binary, stands for "just past".
void main() {
  const bale = (count: 100.0, actions: 60.0, header: 80.0);
  const net = (count: 0.0, actions: 60.0, header: 80.0);
  const none = (actions: false, header: false);
  const header = (actions: false, header: true);
  const both = (actions: true, header: true);
  const said = {
    none: 'nothing scrolls',
    header: 'the header scrolls',
    both: 'the header and the actions scroll',
  };
  for (final (what, room, parts, scrolling) in const [
    ('a bale\'s three with room to spare', 400.0, bale, none),
    ('a bale\'s three exactly as tall as the room', 240.0, bale, none),
    ('a bale\'s three a quarter dp taller than the room', 239.75, bale, header),
    ('a bale\'s count and actions with room to spare', 200.0, bale, header),
    ('a bale\'s count and actions exactly as tall', 160.0, bale, header),
    ('a bale\'s count and actions a quarter dp taller', 159.75, bale, both),
    ('a bale\'s count alone taller than the room', 99.75, bale, both),
    ('no room', 0.0, bale, both),
    ('a net\'s actions and header exactly as tall', 140.0, net, none),
    ('a net\'s actions and header a quarter dp taller', 139.75, net, header),
    ('a net\'s actions exactly as tall', 60.0, net, header),
    ('a net\'s actions a quarter dp taller', 59.75, net, both),
    // Heights as a layout gives them at a text size, fractions of a dp:
    // 112.5 + 64.25 + 72.125 = 248.875.
    (
      'fractions: the three exactly as tall',
      248.875,
      (count: 112.5, actions: 64.25, header: 72.125),
      none,
    ),
    (
      'fractions: the three an eighth of a dp taller',
      248.75,
      (count: 112.5, actions: 64.25, header: 72.125),
      header,
    ),
  ]) {
    test('$what: ${said[scrolling]}', () {
      expect(
        rowSheetScrolling(
          room,
          count: parts.count,
          actions: parts.actions,
          header: parts.header,
        ),
        scrolling,
      );
    });
  }
}
