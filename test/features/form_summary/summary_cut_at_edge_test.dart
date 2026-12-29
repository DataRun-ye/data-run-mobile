import 'package:datarunmobile/commons/custom_widgets/lazy_table.dart';
import 'package:datarunmobile/features/form_summary/presentation/form_summary_screen.dart';
import 'package:flutter_test/flutter_test.dart';

/// The edge rule: when the scrolling columns overflow the room beside the
/// pinned column, the screen's edge, at the scroll's start, cuts a column
/// so that at least 16 dp of it shows clear of the far edge's fade (32 dp
/// of [LazyTable]), 48 dp in all, and at most half of it, or 48 where half
/// is less; never at a boundary. The columns before the cut one widen
/// together, sharing the difference; with no column before it to widen,
/// the widths stay.
void main() {
  /// What of the column at the edge shows: its index and its dp.
  (int, double) cutOf(List<double> widths, double visible) {
    var start = 0.0;
    for (final (index, width) in widths.indexed) {
      if (start + width > visible + 0.01) return (index, visible - start);
      start += width;
    }
    return (-1, 0);
  }

  test('the least shown clears the fade by 16 dp', () {
    expect(LazyTable.fadeExtent, 32);
  });

  test('columns that fit keep their widths', () {
    expect(summaryCutAtEdge([84, 84, 84], 252), [84, 84, 84]);
    expect(summaryCutAtEdge([84, 84, 84], 300), [84, 84, 84]);
    expect(summaryCutAtEdge([84, 84, 84.4], 252), [84, 84, 84.4],
        reason: 'within half a dp: fits');
  });

  test(
      'an edge on a boundary moves into the column before, which then shows '
      '48 dp, more than its half; the columns before that one share the '
      'widening', () {
    // The ledger at text 1.0: the label column 108 dp of 360, and the
    // records, IN and OUT whole at 84 dp: nothing showed the line goes on.
    final widths = summaryCutAtEdge([84, 84, 84, 84], 252);
    expect(widths, [102, 102, 84, 84]);
    expect(cutOf(widths, 252), (2, 48));
  });

  test(
      'shown within the fade alone, or less than 16 dp clear of it, the '
      'edge moves into the column before', () {
    // The ledger at text 1.0 on 360 dp: 30 dp of the OUT column, all of it
    // under the fade.
    final faded = summaryCutAtEdge([84, 84, 84, 84], 198);
    expect(faded, [150, 84, 84, 84]);
    expect(cutOf(faded, 198), (1, 48));

    final under = summaryCutAtEdge([84, 84, 84, 84], 208);
    expect(cutOf([84, 84, 84, 84], 208), (2, 40));
    expect(under, [160, 84, 84, 84]);
    expect(cutOf(under, 208), (1, 48));

    final sliver = summaryCutAtEdge([80, 80, 100], 170);
    expect(sliver, [122, 80, 100]);
    expect(cutOf(sliver, 170), (1, 48));
  });

  test(
      'more than half shown, half being over 48 dp: the columns before '
      'widen together until it shows half', () {
    final widths = summaryCutAtEdge([80, 60, 100, 90], 190);
    expect(cutOf([80, 60, 100, 90], 190), (2, 50));
    expect(widths, [80, 60, 100, 90], reason: 'half already');

    final wider = summaryCutAtEdge([80, 60, 100, 90], 210);
    expect(wider, [90, 70, 100, 90]);
    expect(cutOf(wider, 210), (2, 50));
  });

  test(
      'more than 48 dp shown of a column whose half is less: the columns '
      'before widen until it shows 48', () {
    final widths = summaryCutAtEdge([84, 84, 84, 84], 228);
    expect(cutOf([84, 84, 84, 84], 228), (2, 60));
    expect(widths, [90, 90, 84, 84]);
    expect(cutOf(widths, 228), (2, 48));
  });

  test('48 dp to half shown keeps the widths', () {
    expect(summaryCutAtEdge([80, 120], 128), [80, 120]);
    expect(summaryCutAtEdge([80, 120], 140), [80, 120]);
    expect(summaryCutAtEdge([80, 84], 128), [80, 84], reason: '48 of 84');
  });

  test('with no column before the one to widen, the widths stay', () {
    // The first column cut, more than half of it shown.
    expect(summaryCutAtEdge([100, 100], 60), [100, 100]);
    // The second column under 48 dp: the first, the one before, has none
    // before it to widen.
    expect(summaryCutAtEdge([80, 100], 110), [80, 100]);
    expect(summaryCutAtEdge([80, 100], 80), [80, 100]);
  });
}
