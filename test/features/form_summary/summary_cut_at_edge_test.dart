import 'package:datarunmobile/features/form_summary/presentation/form_summary_screen.dart';
import 'package:flutter_test/flutter_test.dart';

/// The edge rule: when the scrolling columns overflow the room beside the
/// pinned column, the screen's edge, at the scroll's start, cuts a column
/// so that at least 16 dp and at most half of it shows, never at a
/// boundary. The columns before the cut one widen together, sharing the
/// difference; with no column before it to widen, the widths stay.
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

  test('columns that fit keep their widths', () {
    expect(summaryCutAtEdge([84, 84, 84], 252), [84, 84, 84]);
    expect(summaryCutAtEdge([84, 84, 84], 300), [84, 84, 84]);
    expect(summaryCutAtEdge([84, 84, 84.4], 252), [84, 84, 84.4],
        reason: 'within half a dp: fits');
  });

  test(
      'an edge on a boundary moves into the column before, which then shows '
      'half; the columns before that one share the widening', () {
    // The ledger at text 1.0: the label column 108 dp of 360, and the
    // records, IN and OUT whole at 84 dp: nothing showed the line goes on.
    final widths = summaryCutAtEdge([84, 84, 84, 84], 252);
    expect(widths, [105, 105, 84, 84]);
    expect(cutOf(widths, 252), (2, 42));
  });

  test('less than 16 dp shown moves the edge into the column before', () {
    final widths = summaryCutAtEdge([80, 80, 100], 170);
    expect(widths, [130, 80, 100]);
    expect(cutOf(widths, 170), (1, 40));
  });

  test(
      'more than half shown: the columns before widen together until it '
      'shows half', () {
    final widths = summaryCutAtEdge([80, 60, 100, 90], 190);
    expect(cutOf([80, 60, 100, 90], 190), (2, 50));
    expect(widths, [80, 60, 100, 90], reason: 'half already');

    final wider = summaryCutAtEdge([80, 60, 100, 90], 210);
    expect(wider, [90, 70, 100, 90]);
    expect(cutOf(wider, 210), (2, 50));
  });

  test('16 dp to half shown keeps the widths', () {
    expect(summaryCutAtEdge([80, 100], 96), [80, 100]);
    expect(summaryCutAtEdge([80, 100], 130), [80, 100]);
  });

  test('with no column before the one to widen, the widths stay', () {
    // The first column cut, more than half of it shown.
    expect(summaryCutAtEdge([100, 100], 60), [100, 100]);
    // The second column under 16 dp: the first, the one before, has none
    // before it to widen.
    expect(summaryCutAtEdge([80, 100], 90), [80, 100]);
    expect(summaryCutAtEdge([80, 100], 80), [80, 100]);
  });
}
