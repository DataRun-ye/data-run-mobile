import 'package:datarunmobile/features/scanned_code/presentation/scanned_row_sheet.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../support/painting.dart';
import '../../support/whole_in_view.dart';
import 'support/row_sheet.dart';

/// A scanned row's sheet's details as they scroll between the parts that
/// stay ([openRowSheet]): what is painted over what, what a tap and a
/// screen reader reach where a part stays over the details, the order a
/// screen reader reads the sheet in, what it finds hidden and brings into
/// view, the scrollbar's thumb, the keyboard's page keys, and the view's
/// measures.
///
/// A bale's sheet in ar on the 568 dp window (a 360 x 640 dp phone less its
/// bars), its sheet's top at 48 dp under the drag handle. At text 1.0 under
/// a 280 dp keyboard both its headline and its actions stay: the sheet is
/// 240 dp high (48 to 288), the header (the headline with «إغلاق») 48, the
/// actions 72, so that the details are shown between 96 and 216 dp; its
/// parts together are 446 dp high. Under a 330 dp keyboard the sheet is 190
/// dp high and its headline scrolls. At text 2.0 without a keyboard both
/// stay: the sheet is 520 dp high (48 to 568), its parts 950.
void main() {
  setUpRowSheets();

  // The headline and the actions are painted over the details, whole; the
  // details, cut at the view's edges, never over them.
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

    const details = 'cut to Rect.fromLTRB(0.0, 96.0, 360.0, 216.0), among it';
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

  // A screen reader finds the parts that stay apart from the node that
  // scrolls, as it finds a pinned header's (RenderViewport's
  // excludeFromScrolling): what scrolls is in that node, what stays is not.
  testWidgets(
      'in ar at text 1.0 under a 280 dp keyboard, a screen reader finds the '
      'headline and the actions outside the node that scrolls, the details '
      'inside it', (tester) async {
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
  // its parts: the drag handle, the headline and «إغلاق», the details, the
  // count with its helper line, «حذف الصف» and «حفظ». A bale's sheet on the
  // 568 dp window in each of its four arrangements: nothing overflows (text
  // 1.0, no keyboard); both the headline and the actions stay (text 1.0,
  // under 280 dp); the headline scrolls (text 1.0, under 330 dp); both
  // scroll (text 2.0, under 330 dp). Each node by the first line of its
  // label, or its tooltip.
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
          'الإدخال',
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
          'Entry',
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
            for (final node in tester.semantics.simulatedAccessibilityTraversal(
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
  // text 1.0 under a 280 dp keyboard, where both the headline (48 to 96 dp)
  // and the actions (216 to 288) stay: the batch, the first detail, with
  // its label one node 40 dp high, under the view's top at the details'
  // start (at 112 dp), scrolled away at rest, the count at the view's foot.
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
        'brings the batch, scrolled away, whole into view under the headline '
        'as its focus moves to it', (tester) async {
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

    testWidgets(
        'finds the batch hidden under the headline, on the screen though it '
        'is', (tester) async {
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
          {'before': 139.0, 'after': 329.0});
      semantics.dispose();
    });
  });

  // A tap on a part that stays, where it has no control (its padding),
  // reaches nothing under it: not the count the details scrolled under the
  // actions. The count is all selected as the sheet opens, so that the
  // digits typed replace it; a tap that reached it would put the caret in
  // it instead.
  testWidgets(
      'in ar at text 1.0 under a 280 dp keyboard, a tap on the actions\' '
      'padding over the count leaves the count as it was', (tester) async {
    await openRowSheet(tester, bale, keyboard: 280);
    final parts = rowSheetParts(bale, ar);
    // The details scrolled back 60 dp, over a point of the view, from where
    // the count stands at rest, at the view's foot: the count under the
    // actions, at 216 to 288.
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

  // The scrollbar's track runs the sheet's height, beside the parts that
  // stay, as a pinned header's does in a scroll view of slivers
  // (RenderViewport reports its whole extent): its thumb stands at the
  // sheet's top at the details' start and at the sheet's foot at their
  // end, as long as the sheet's share of the parts (520 of 950 dp, 240 of
  // 446). Both parts stay in either configuration. The thumb's top and
  // foot, in dp to a tenth.
  group('the scrollbar\'s thumb at the details\' start and end', () {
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
        {'at the start': '48.0 to 177.1', 'at the end': '158.9 to 288.0'},
      ),
    ]) {
      testWidgets('in ar at $name: $expected', (tester) async {
        final sheet =
            await openRowSheet(tester, bale, scaler: scaler, keyboard: keyboard);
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
  group('the keyboard\'s page keys in ar at text 1.0', () {
    for (final (name, keyboard, moves) in const [
      ('under a 330 dp keyboard', 330.0, [-94.4, -94.4, 94.4]),
      ('under a 280 dp keyboard', 280.0, [-96.0, -96.0, 96.0]),
    ]) {
      testWidgets(
          '$name, a page down, another and a page up move the '
          'details $moves dp', (tester) async {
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

  // The view's measures, as a layout that asks them before it lays the
  // sheet out finds them (a dry layout, an intrinsic height): as high as
  // its parts together, within the room it is given; no baseline, as the
  // laid-out sheet has none. Read from the view itself, the nearest
  // viewport over the headline.
  testWidgets(
      'in ar at text 1.0 under a 280 dp keyboard, the view measures 446 dp '
      'high unbounded, its parts together, and 360 x 240 in its room, as '
      'laid out', (tester) async {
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
      unbounded: const Size(360, 446),
      minHeight: 446.0,
      maxHeight: 446.0,
      baseline: null,
    ));
    expect(tester.takeException(), isNull);
  });

  // On a desktop, Material's scroll behaviour wraps each vertical scroll
  // view in a scrollbar of its own (MaterialScrollBehavior.buildScrollbar,
  // material/app.dart L857-L867); the sheet draws its own, whose track runs
  // the sheet's height beside the parts that stay, and asks the behaviour
  // for none. A bale's sheet in ar at text 2.0 without a keyboard, where
  // the details overflow, the details turned back 60 dp by a mouse's
  // wheel, so that a scrollbar that shows on a scroll shows. The thumbs'
  // tops and feet, in dp to a tenth.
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
}
