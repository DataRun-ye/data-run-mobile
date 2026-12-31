import 'package:datarunmobile/features/scanned_code/presentation/scanned_row_sheet.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../support/frames.dart';
import '../../support/painting.dart';
import '../../support/whole_in_view.dart';
import 'support/row_sheet.dart';

/// A scanned row's sheet's view ([openRowSheet]): its details scroll
/// between the parts that stay, held row by row against Flutter's own
/// scroll view with a pinned header (a RenderViewport with a pinned
/// SliverPersistentHeader). Each row of the checklist is a group below.
/// A row that is Flutter's own behaviour names the source it rests on.
/// Sources are Flutter 3.44.8's, under packages/flutter/lib/src.
///
/// 1. Layout and in-layout correction. The view decides what scrolls and
///    corrects its scroll in its own layout, as RenderViewport corrects
///    in its layout loop (rendering/viewport.dart L1723-L1740). A scroll
///    left past the end as the details shrink is brought back by the
///    view's own clamp, in the frame of the change. RenderViewport leaves
///    it to the scroll physics, which keep a scroll the person made since
///    the last layout (widgets/scroll_physics.dart L596-L612) and spring
///    it back over the frames after (widgets/scroll_activity.dart
///    L186-L187, widgets/scroll_physics.dart L894-L909), the gap under
///    the details shown meanwhile. Held by the group 'layout and
///    in-layout correction'; the count whole in every frame
///    (scanned_row_sheet_changes_test.dart); the decision of what scrolls
///    (row_sheet_room_test.dart).
/// 2. Paint and clip. What scrolls is cut to the view where it overflows,
///    as RenderViewport cuts its slivers (rendering/viewport.dart
///    L969-L985); the parts that stay are painted after it, over it, as a
///    pinned header is. Held by the group 'paint and clip'.
/// 3. Hit test. The parts that stay first, then what scrolls, in view
///    only, as RenderViewport tests its slivers in reverse paint order
///    (rendering/viewport.dart L1027-L1040, L1403-L1408). A drag anywhere
///    on the view, a part that stays too, is the Scrollable's, whose
///    gesture detector wraps the viewport (widgets/scrollable.dart L1028).
///    Held by the group 'hit test'.
/// 4. Semantics. The view tags its children for two panes and the parts
///    that stay as out of the scroll (rendering/viewport.dart L470,
///    rendering/sliver_persistent_header.dart L336); what scrolls is
///    hidden where it is cut; the reading order runs from the headline to
///    the actions; a screen reader's scroll moves the details. Held by the
///    group 'semantics'.
/// 5. Every reveal path. The layout's own; the focus moved by the
///    keyboard's Tab and Shift+Tab (widgets/focus_traversal.dart
///    L205-L220); the caret (widgets/editable_text.dart L4526-L4533);
///    showOnScreen (rendering/viewport.dart L1482-L1519). A part that
///    stays is revealed where it is, as a pinned header is
///    (rendering/viewport.dart L1196-L1198, RevealedOffset.clampOffset
///    L345-L383); any of the count reveals it whole. Held by the group
///    'every reveal path'; the layout's own reveal and a failed save's in
///    scanned_row_sheet_changes_test.dart.
/// 6. Intrinsics, dry layout and baseline. RenderViewport gives none
///    (rendering/viewport.dart L705-L750, L1680-L1683); the view measures
///    as SingleChildScrollView's does, its parts together and no baseline
///    (widgets/single_child_scroll_view.dart L465-L495). Held by the group
///    'intrinsics, dry layout and baseline'.
/// 7. Key paging. ScrollAction pages by 0.8 of the viewport's dimension
///    (widgets/scrollable_helpers.dart L435-L438), which for RenderViewport
///    counts a pinned header in; the view pages by 0.8 of what it shows
///    between the parts that stay, through Scrollable.incrementCalculator.
///    Held by the group 'key paging'.
/// 8. Scrollbar metrics. The viewport's dimension is the whole sheet, the
///    parts that stay with it, as RenderViewport's is its whole height
///    with a pinned header in it (rendering/viewport.dart L1693-L1700).
///    Held by the group 'scrollbar metrics'.
/// 9. Overscroll. Flutter's own: on Android the scroll behaviour wraps the
///    viewport in the stretching indicator (widgets/scrollable.dart
///    L1002-L1005, material/app.dart L879-L898), the parts that stay with
///    it, as a pinned header stretches. The physics clamp on every
///    platform the app is built for (Android, Linux, Windows), so no drag
///    or fling takes the scroll past its ends; it has no iOS or macOS
///    build, whose physics bounce past them. Held by the group
///    'overscroll'.
/// 10. Desktop scroll behaviour. The scroll behaviour's own scrollbar is
///    turned off for the sheet's (material/app.dart L857-L867). Flutter's
///    own, as for any scroll view: a mouse's wheel scrolls, a mouse's drag
///    does not (widgets/scroll_configuration.dart L29-L37, L120). Held by
///    the group 'desktop scroll behaviour'; the wheel by every test here
///    that turns it.
///
/// A bale's sheet in ar on the 568 dp window (a 360 x 640 dp phone less its
/// bars), its sheet's top at 48 dp under the drag handle. At text 1.0 under
/// a 280 dp keyboard both its headline and its actions stay: the sheet is
/// 240 dp high (48 to 288), the header (the headline with «إغلاق») 48, the
/// actions 72, so that the details are shown between 96 and 216 dp; its
/// parts together are 503 dp high (the entry method's detail on a line
/// of its own). Under a 330 dp keyboard the sheet is 190
/// dp high and its headline scrolls. At text 2.0 without a keyboard both
/// stay: the sheet is 520 dp high (48 to 568), its parts 950.
void main() {
  setUpRowSheets();

  group('layout and in-layout correction', () {
    // The details scrolled to their end, then shorter than the view: in the
    // frame of the change they stand at their start, as a sheet opened at
    // that size shows them, with no gap left under them. A net's sheet in
    // ar on the 568 dp window (no count to bring into view), at text 2.0,
    // where its details overflow, then at text 1.0, where they do not.
    testWidgets(
        'in ar, a net\'s sheet at text 2.0 scrolled to its end, then at '
        'text 1.0: the details at their start in the frame of the change',
        (tester) async {
      final scaling = ValueNotifier<TextScaler>(const TextScaler.linear(2));
      addTearDown(scaling.dispose);
      await openRowSheet(tester, net, scaling: scaling);
      final parts = rowSheetParts(net, ar);
      await wheel(tester, const Offset(180, 300), 3000);
      scaling.value = TextScaler.noScaling;
      ({double top, double bottom})? batch;
      await pumpFrame(tester, () {
        final Rect(:top, :bottom) = tester.getRect(parts.batch);
        batch = (top: top, bottom: bottom);
      });
      expect(batch, (top: 327.0, bottom: 351.0),
          reason: 'the batch in the first frame at text 1.0, in dp');
    });
  });

  group('paint and clip', () {
    // The headline and the actions are painted over the details, whole;
    // the details, cut at the view's edges, never over them.
    testWidgets(
        'in ar at text 1.0 under a 280 dp keyboard, the details are painted '
        'cut to the view between the headline and the actions, and the '
        'headline and the actions over them, uncut', (tester) async {
      await openRowSheet(tester, bale, keyboard: 280);
      final parts = rowSheetParts(bale, ar);
      final painted = paintedTexts(tester, find.byType(ScannedRowSheet));
      final lastCut = painted.lastIndexWhere((text) => text.clips.isNotEmpty);
      // How [text] was painted: cut or not, and after every text that was
      // cut, or not.
      String howPainted(Finder text) {
        final index = paintedAt(painted, tester.getRect(text));
        if (index < 0) return 'not painted';
        final clips = painted[index].clips;
        return '${clips.isEmpty ? 'uncut' : 'cut to ${clips.first}'}, '
            '${index > lastCut ? 'after what is cut' : 'among it'}';
      }

      const details =
          'cut to Rect.fromLTRB(0.0, 96.0, 360.0, 216.0), among it';
      const over = 'uncut, after what is cut';
      expect({
        'the label «التشغيلة»': howPainted(find.text('التشغيلة')),
        'the batch': howPainted(parts.batch),
        'the label «الرمز»': howPainted(find.text('الرمز')),
        'the headline': howPainted(parts.headline),
        '«حذف الصف»': howPainted(parts.delete),
        '«حفظ»': howPainted(parts.save),
      }, {
        'the label «التشغيلة»': details,
        'the batch': details,
        'the label «الرمز»': details,
        'the headline': over,
        '«حذف الصف»': over,
        '«حفظ»': over,
      });
    });
  });

  group('hit test', () {
    // A tap on a part that stays, where it has no control (its padding),
    // reaches nothing under it: not the count the details scrolled under
    // the actions. The count is all selected as the sheet opens, so that
    // the digits typed replace it; a tap that reached it would put the
    // caret in it instead.
    testWidgets(
        'in ar at text 1.0 under a 280 dp keyboard, a tap on the actions\' '
        'padding over the count leaves the count as it was', (tester) async {
      await openRowSheet(tester, bale, keyboard: 280);
      final parts = rowSheetParts(bale, ar);
      // The details scrolled back 60 dp, over a point of the view, from
      // where the count stands at rest, at the view's foot: the count under
      // the actions, at 216 to 288.
      await wheel(tester, const Offset(180, 150), -60);
      const padding = Offset(180, 220);
      expect(tester.getRect(parts.count).contains(padding), isTrue,
          reason: 'the count, ${tester.getRect(parts.count)}, under $padding');
      await tester.tapAt(padding);
      await tester.pumpAndSettle();
      expect(tester.widget<TextField>(parts.count).controller!.selection,
          const TextSelection(baseOffset: 0, extentOffset: 2),
          reason: 'the count «50», all selected');
    });

    // A drag on a part that stays scrolls the details, as a drag on a
    // pinned header scrolls what is under it: the headline dragged down 60
    // dp, then «حذف الصف» dragged down 60. Each drag's first 20 dp start it
    // (WidgetController.drag's touch slop), the other 40 move the details.
    // In ar at text 1.0 under a 280 dp keyboard, the count at rest at 139
    // dp, at the details' end.
    testWidgets(
        'in ar at text 1.0 under a 280 dp keyboard, a drag on the headline '
        'or on «حذف الصف» scrolls the details', (tester) async {
      await openRowSheet(tester, bale, keyboard: 280);
      final parts = rowSheetParts(bale, ar);
      final tops = <String, double>{};
      await tester.drag(parts.headline, const Offset(0, 60));
      await tester.pumpAndSettle();
      tops['the headline dragged down'] = tester.getRect(parts.count).top;
      await tester.drag(parts.delete, const Offset(0, 60));
      await tester.pumpAndSettle();
      tops['«حذف الصف» dragged down'] = tester.getRect(parts.count).top;
      expect(tops, {
        'the headline dragged down': 179.0,
        '«حذف الصف» dragged down': 219.0,
      }, reason: 'the count\'s top after each drag, in dp');
    });
  });

  group('semantics', () {
    // A screen reader finds the parts that stay apart from the node that
    // scrolls, as it finds a pinned header's (RenderViewport's
    // excludeFromScrolling): what scrolls is in that node, what stays is
    // not.
    testWidgets(
        'in ar at text 1.0 under a 280 dp keyboard, a screen reader finds '
        'the headline and the actions outside the node that scrolls, the '
        'details inside it', (tester) async {
      final semantics = tester.ensureSemantics();
      await openRowSheet(tester, bale, keyboard: 280);
      final parts = rowSheetParts(bale, ar);
      final scrolling =
          find.semantics.scrollable(axis: Axis.vertical).evaluate().single;
      String where(SemanticsNode part) {
        for (SemanticsNode? node = part; node != null; node = node.parent) {
          if (node == scrolling) return 'inside';
        }
        return 'outside';
      }

      expect({
        'the headline': where(tester.getSemantics(parts.headline)),
        '«إغلاق»': where(tester.getSemantics(parts.close)),
        '«حذف الصف»': where(tester.getSemantics(parts.delete)),
        '«حفظ»': where(tester.getSemantics(parts.save)),
        'the batch': where(tester.getSemantics(parts.batch)),
        // The count field's own node, by its label: the nearest node over
        // its widget is the sheet's, around the one that scrolls.
        'the count':
            where(find.semantics.byLabel('العدد الموجود').evaluate().single),
      }, {
        'the headline': 'outside',
        '«إغلاق»': 'outside',
        '«حذف الصف»': 'outside',
        '«حفظ»': 'outside',
        'the batch': 'inside',
        'the count': 'inside',
      }, reason: 'where each is, against the node that scrolls');
      semantics.dispose();
    });

    // A screen reader reads the sheet in its order wherever the room puts
    // its parts: the drag handle, the headline and «إغلاق», the details,
    // the count with its helper line, «حذف الصف» and «حفظ». A bale's sheet
    // on the 568 dp window in each of its four arrangements: nothing
    // overflows (text 1.0, no keyboard); both the headline and the actions
    // stay (text 1.0, under 280 dp); the headline scrolls (text 1.0, under
    // 330 dp); both scroll (text 2.0, under 330 dp). Each node by the first
    // line of its label, or its tooltip.
    group('a screen reader\'s order through a bale\'s sheet', () {
      for (final (locale, order) in const [
        (
          ar,
          [
            'رفض',
            'بندل \u2066…\u20600034\u2069',
            'إغلاق',
            'التشغيلة',
            'تاريخ الإنتاج',
            'على الملصق',
            'طريقة الإدخال',
            'الرمز',
            'العدد الموجود',
            'على الملصق: \u206650\u2069',
            'حذف الصف',
            'حفظ',
          ],
        ),
        (
          en,
          [
            'Dismiss',
            'Bale \u2066…\u20600034\u2069',
            'Close',
            'Batch',
            'Production date',
            'On the label',
            'Entry method',
            'Code',
            'Count found',
            'On the label: \u206650\u2069',
            'Delete row',
            'Save',
          ],
        ),
      ]) {
        for (final (name, scaler, keyboard) in const [
          ('nothing overflowing', TextScaler.noScaling, 0.0),
          ('the headline and the actions staying', TextScaler.noScaling, 280.0),
          ('the headline scrolling', TextScaler.noScaling, 330.0),
          ('both scrolling', TextScaler.linear(2), 330.0),
        ]) {
          testWidgets(
              'in ${locale.languageCode}, $name: the headline and «إغلاق» '
              'read first, the details and the count next, the actions last',
              (tester) async {
            final semantics = tester.ensureSemantics();
            await openRowSheet(tester, bale,
                locale: locale, scaler: scaler, keyboard: keyboard);
            // To «حفظ», the sheet's last node: the barrier's is the route's.
            final read = [
              for (final node
                  in tester.semantics.simulatedAccessibilityTraversal(
                      endNode: find.semantics.byLabel(order.last)))
                switch (node.getSemanticsData()) {
                  final data when data.label.isNotEmpty =>
                    data.label.split('\n').first,
                  final data => data.tooltip,
                },
            ];
            expect(read, order);
            semantics.dispose();
          });
        }
      }
    });

    // What a screen reader finds of the details as they scroll, in ar at
    // text 1.0 under a 280 dp keyboard, where both the headline (48 to 96
    // dp) and the actions (216 to 288) stay: the batch, the first detail,
    // with its label one node 40 dp high, under the view's top at the
    // details' start (at 112 dp), scrolled away at rest, the count at the
    // view's foot.
    group('a screen reader in ar at text 1.0 under a 280 dp keyboard', () {
      /// Whether a screen reader finds [node] shown, hidden or not at all.
      String found(SemanticsNode node) {
        if (!node.attached) return 'out of the tree';
        return node.getSemanticsData().flagsCollection.isHidden
            ? 'hidden'
            : 'shown';
      }

      testWidgets(
          'finds the parts that stay and the count shown, and the batch, '
          'scrolled away, hidden', (tester) async {
        final semantics = tester.ensureSemantics();
        await openRowSheet(tester, bale, keyboard: 280);
        final parts = rowSheetParts(bale, ar);
        expect({
          'the headline': found(tester.getSemantics(parts.headline)),
          '«إغلاق»': found(tester.getSemantics(parts.close)),
          '«حذف الصف»': found(tester.getSemantics(parts.delete)),
          '«حفظ»': found(tester.getSemantics(parts.save)),
          // The count field's own node, by its label: the nearest node over
          // its widget is the sheet's.
          'the count': found(
              find.semantics.byLabel('العدد الموجود').evaluate().single),
          'the batch': found(tester.getSemantics(parts.batch)),
        }, {
          'the headline': 'shown',
          '«إغلاق»': 'shown',
          '«حذف الصف»': 'shown',
          '«حفظ»': 'shown',
          'the count': 'shown',
          'the batch': 'hidden',
        });
        semantics.dispose();
      });

      testWidgets(
          'finds the batch hidden under the headline, on the screen though '
          'it is', (tester) async {
        final semantics = tester.ensureSemantics();
        await openRowSheet(tester, bale, keyboard: 280);
        // To the details' start, the batch's node at 112 to 152 dp, and on
        // 60 dp: at 52 to 92, under the headline.
        await wheel(tester, const Offset(180, 150), -3000);
        await wheel(tester, const Offset(180, 150), 60);
        expect(found(tester.getSemantics(rowSheetParts(bale, ar).batch)),
            'hidden');
        semantics.dispose();
      });

      testWidgets('scrolls the details back with its own gesture',
          (tester) async {
        final semantics = tester.ensureSemantics();
        await openRowSheet(tester, bale, keyboard: 280);
        final count = rowSheetParts(bale, ar).count;
        final before = tester.getRect(count).top;
        tester.semantics.scrollDown(
            scrollable: find.semantics.scrollable(axis: Axis.vertical));
        await tester.pumpAndSettle();
        expect({'before': before, 'after': tester.getRect(count).top},
            {'before': 139.0, 'after': 331.0});
        semantics.dispose();
      });
    });
  });

  group('every reveal path', () {
    // The focus moved to the count with the keyboard's Tab brings the count
    // whole into view, its helper line with it, as the view's own reveal
    // does: the focus asks for the field's line only. In ar at text 2.0
    // under a 330 dp keyboard, where the headline and the actions scroll
    // with the details (the view 190 dp high, 48 to 238, the count 119):
    // «إغلاق» reached from the count with Shift and Tab, the details at
    // their start, then Tab.
    testWidgets(
        'in ar at text 2.0 under a 330 dp keyboard, the details at their '
        'start, Tab from «إغلاق» brings the count whole into view',
        (tester) async {
      await openRowSheet(tester, bale,
          scaler: const TextScaler.linear(2), keyboard: 330);
      final parts = rowSheetParts(bale, ar);
      await tester.sendKeyDownEvent(LogicalKeyboardKey.shift);
      await tester.sendKeyEvent(LogicalKeyboardKey.tab);
      await tester.sendKeyUpEvent(LogicalKeyboardKey.shift);
      await tester.pumpAndSettle();
      await wheel(tester, const Offset(180, 150), -3000);
      await tester.sendKeyEvent(LogicalKeyboardKey.tab);
      await tester.pumpAndSettle();
      expect(focusedOn(parts.count), isTrue, reason: 'the count focused');
      expect(
          isWholeInView(tester, parts.count,
              within: const Rect.fromLTRB(0, 0, 360, 238)),
          isTrue,
          reason: 'the count, ${tester.getRect(parts.count)}, above 238 dp');
    });

    // Shift and Tab from the count to «إغلاق» where the headline stays
    // leave the details where they are, as a pinned header's reveal leaves
    // its scroll view's: «إغلاق» is in view already. In ar at text 1.0
    // under a 280 dp keyboard, the count at rest at 139 to 216 dp.
    testWidgets(
        'in ar at text 1.0 under a 280 dp keyboard, where the headline '
        'stays, Shift and Tab to «إغلاق» leave the details where they are',
        (tester) async {
      await openRowSheet(tester, bale, keyboard: 280);
      final parts = rowSheetParts(bale, ar);
      await tester.sendKeyDownEvent(LogicalKeyboardKey.shift);
      await tester.sendKeyEvent(LogicalKeyboardKey.tab);
      await tester.sendKeyUpEvent(LogicalKeyboardKey.shift);
      await tester.pumpAndSettle();
      expect(focusedOn(parts.close), isTrue, reason: '«إغلاق» focused');
      expect(tester.getRect(parts.count),
          const Rect.fromLTRB(24, 139, 336, 216),
          reason: 'the count where it stood');
    });

    // Shift and Tab from the count to «إغلاق» where the headline scrolls
    // with the details bring «إغلاق» into view, at the sheet's top, as a
    // header that scrolls is brought. In ar at text 1.0 under a 330 dp
    // keyboard, «إغلاق» at rest scrolled away above the sheet.
    testWidgets(
        'in ar at text 1.0 under a 330 dp keyboard, where the headline '
        'scrolls, Shift and Tab bring «إغلاق» into view', (tester) async {
      await openRowSheet(tester, bale, keyboard: 330);
      final parts = rowSheetParts(bale, ar);
      await tester.sendKeyDownEvent(LogicalKeyboardKey.shift);
      await tester.sendKeyEvent(LogicalKeyboardKey.tab);
      await tester.sendKeyUpEvent(LogicalKeyboardKey.shift);
      await tester.pumpAndSettle();
      expect(focusedOn(parts.close), isTrue, reason: '«إغلاق» focused');
      expect(tester.getRect(parts.close), const Rect.fromLTRB(28, 48, 68, 88),
          reason: '«إغلاق» at the sheet\'s top');
    });

    // A digit typed in the count scrolled away brings the count whole into
    // view, its helper line with it, as the field shows its caret: the
    // caret asks for its own line only, with 20 dp about it. In ar at text
    // 2.0 under a 330 dp keyboard, where the headline and the actions
    // scroll with the details (the view 190 dp high, 48 to 238, the count
    // 119), the details at their start, a 5 typed.
    testWidgets(
        'in ar at text 2.0 under a 330 dp keyboard, the details at their '
        'start, a digit typed brings the count whole into view',
        (tester) async {
      await openRowSheet(tester, bale,
          scaler: const TextScaler.linear(2), keyboard: 330);
      final parts = rowSheetParts(bale, ar);
      await wheel(tester, const Offset(180, 150), -3000);
      await tester.enterText(parts.count, '5');
      await tester.pumpAndSettle();
      expect(tester.getRect(parts.count),
          const Rect.fromLTRB(24, 119, 336, 238),
          reason: 'the count at the view\'s foot, 238 dp');
    });

    // A screen reader's focus moved to a detail scrolled away brings it
    // whole into view, between the parts that stay (showOnScreen). In ar
    // at text 1.0 under a 280 dp keyboard, the batch scrolled away at rest.
    testWidgets(
        'in ar at text 1.0 under a 280 dp keyboard, a screen reader brings '
        'the batch, scrolled away, whole into view under the headline as '
        'its focus moves to it', (tester) async {
      final semantics = tester.ensureSemantics();
      await openRowSheet(tester, bale, keyboard: 280);
      tester.semantics.showOnScreen(find.semantics.byLabel(RegExp(
          'التشغيلة.*${RegExp.escape(isolated('YE522545'))}',
          dotAll: true)));
      await tester.pumpAndSettle();
      expect(
          isWholeInView(tester, rowSheetParts(bale, ar).batch,
              within: const Rect.fromLTRB(0, 0, 360, 288)),
          isTrue);
      semantics.dispose();
    });
  });

  group('intrinsics, dry layout and baseline', () {
    // The view's measures, as a layout that asks them before it lays the
    // sheet out finds them (a dry layout, an intrinsic height): as high as
    // its parts together, within the room it is given; no baseline, as the
    // laid-out sheet has none. Read from the view itself, the nearest
    // viewport over the headline.
    testWidgets(
        'in ar at text 1.0 under a 280 dp keyboard, the view measures 503 '
        'dp high unbounded, its parts together, and 360 x 240 in its room, '
        'as laid out', (tester) async {
      await openRowSheet(tester, bale, keyboard: 280);
      final view = RenderAbstractViewport.of(
          tester.renderObject(rowSheetParts(bale, ar).headline)) as RenderBox;
      final room = view.constraints;
      expect((
        laidOut: view.size,
        inRoom: view.getDryLayout(room),
        unbounded: view.getDryLayout(BoxConstraints.tightFor(width: 360)),
        minHeight: view.getMinIntrinsicHeight(360),
        maxHeight: view.getMaxIntrinsicHeight(360),
        baseline: view.getDryBaseline(room, TextBaseline.alphabetic),
      ), (
        laidOut: const Size(360, 240),
        inRoom: const Size(360, 240),
        unbounded: const Size(360, 503),
        minHeight: 503.0,
        maxHeight: 503.0,
        baseline: null,
      ));
      expect(tester.takeException(), isNull);
    });
  });

  // The keyboard's page keys scroll the details by 0.8 of what the view
  // shows between the parts that stay, as they scroll any scroll view by
  // 0.8 of its own (ScrollAction), so that no page passes over a part of
  // the details unseen: a page down from the top, another, a page up. The
  // focus on «إغلاق», reached from the count with Shift and Tab (in the
  // count, the page keys move its caret). Under a 330 dp keyboard the
  // headline scrolls with the details and the actions stay: the view is
  // 118 dp high (48 to 166), a page 94.4 dp, the details scroll 256; under
  // a 280 dp keyboard both stay: the view is 120 dp high (96 to 216), a
  // page 96 dp, the details scroll 206.
  group('key paging', () {
    for (final (name, keyboard, moves) in const [
      ('under a 330 dp keyboard', 330.0, [-94.4, -94.4, 94.4]),
      ('under a 280 dp keyboard', 280.0, [-96.0, -96.0, 96.0]),
    ]) {
      testWidgets(
          'in ar at text 1.0 $name, a page down, another and a page up move '
          'the details $moves dp', (tester) async {
        await openRowSheet(tester, bale, keyboard: keyboard);
        final parts = rowSheetParts(bale, ar);
        await tester.sendKeyDownEvent(LogicalKeyboardKey.shift);
        await tester.sendKeyEvent(LogicalKeyboardKey.tab);
        await tester.sendKeyUpEvent(LogicalKeyboardKey.shift);
        await tester.pumpAndSettle();
        expect(focusedOn(parts.close), isTrue, reason: '«إغلاق» focused');
        // To the details' start, over a point of the view under either
        // keyboard.
        await wheel(tester, const Offset(180, 120), -3000);
        final found = <double>[];
        for (final key in [
          LogicalKeyboardKey.pageDown,
          LogicalKeyboardKey.pageDown,
          LogicalKeyboardKey.pageUp,
        ]) {
          final before = tester.getRect(parts.batch).top;
          await tester.sendKeyEvent(key);
          await tester.pumpAndSettle();
          found.add(tester.getRect(parts.batch).top - before);
        }
        expect(found, moves, reason: 'how far each key moved the details');
      });
    }
  });

  // The scrollbar's track runs the sheet's height, beside the parts that
  // stay, as a pinned header's does in a scroll view of slivers
  // (RenderViewport reports its whole extent): its thumb stands at the
  // sheet's top at the details' start and at the sheet's foot at their
  // end, as long as the sheet's share of the parts (520 of 950 dp, 240 of
  // 503). Both parts stay in either configuration. The thumb's top and
  // foot, in dp to a tenth.
  group('scrollbar metrics', () {
    for (final (name, scaler, keyboard, expected) in const [
      (
        'text 2.0, without a keyboard',
        TextScaler.linear(2),
        0.0,
        {'at the start': '48.0 to 332.6', 'at the end': '283.4 to 568.0'},
      ),
      (
        'text 1.0, under a 280 dp keyboard',
        TextScaler.noScaling,
        280.0,
        {'at the start': '48.0 to 162.5', 'at the end': '173.5 to 288.0'},
      ),
    ]) {
      testWidgets('in ar at $name, the thumb at the details\' start and end: '
          '$expected', (tester) async {
        final sheet = await openRowSheet(tester, bale,
            scaler: scaler, keyboard: keyboard);
        String thumb() {
          final Rect(:top, :bottom) = scrollbarThumb(tester, sheet);
          return '${top.toStringAsFixed(1)} to ${bottom.toStringAsFixed(1)}';
        }

        // A point of the view in both configurations.
        const inView = Offset(180, 150);
        await wheel(tester, inView, -3000);
        final atStart = thumb();
        await wheel(tester, inView, 3000);
        expect({'at the start': atStart, 'at the end': thumb()}, expected,
            reason: 'where the thumb stands, from its top to its foot');
      });
    }
  });

  group('overscroll', () {
    // A drag down past the details' start stretches the view, the parts
    // that stay with it, as Android's indicator stretches any scroll view,
    // and lets it go once the finger lifts. In ar at text 1.0 under a 280
    // dp keyboard, the details at their start (the batch at 128 dp), a drag
    // of 100 dp down over the view held, in steps of 10. The batch's top,
    // in dp to a tenth.
    testWidgets(
        'in ar at text 1.0 under a 280 dp keyboard, a drag down past the '
        'details\' start stretches the view until the finger lifts',
        (tester) async {
      await openRowSheet(tester, bale, keyboard: 280);
      final batch = rowSheetParts(bale, ar).batch;
      String top() => tester.getRect(batch).top.toStringAsFixed(1);
      await wheel(tester, const Offset(180, 150), -3000);
      final drag = await tester.startGesture(const Offset(180, 150));
      for (var step = 0; step < 10; step++) {
        await drag.moveBy(const Offset(0, 10));
        await tester.pump();
      }
      await tester.pumpAndSettle();
      final held = top();
      await drag.up();
      await tester.pumpAndSettle();
      expect({'held': held, 'lifted': top()},
          {'held': '129.6', 'lifted': '128.0'},
          reason: 'the batch\'s top');
    });
  });

  group('desktop scroll behaviour', () {
    // On a desktop, Material's scroll behaviour wraps each vertical scroll
    // view in a scrollbar of its own (MaterialScrollBehavior.buildScrollbar,
    // material/app.dart L857-L867); the sheet draws its own, whose track
    // runs the sheet's height beside the parts that stay, and asks the
    // behaviour for none. A bale's sheet in ar at text 2.0 without a
    // keyboard, where the details overflow, the details turned back 60 dp
    // by a mouse's wheel, so that a scrollbar that shows on a scroll shows.
    // The thumbs' tops and feet, in dp to a tenth.
    testWidgets(
        'on Linux, in ar at text 2.0, the details turned by a wheel: one '
        'scrollbar thumb, the sheet\'s',
        variant: TargetPlatformVariant.only(TargetPlatform.linux),
        (tester) async {
      final sheet =
          await openRowSheet(tester, bale, scaler: const TextScaler.linear(2));
      await wheel(tester, const Offset(180, 150), -60);
      expect([
        for (final Rect(:top, :bottom) in scrollbarThumbs(tester, sheet))
          '${top.toStringAsFixed(1)} to ${bottom.toStringAsFixed(1)}',
      ], ['233.3 to 525.3']);
    });
  });
}
