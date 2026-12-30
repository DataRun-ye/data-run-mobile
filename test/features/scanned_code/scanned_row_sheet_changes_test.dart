import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../support/whole_in_view.dart';
import 'support/row_sheet.dart';

/// A scanned row's sheet as its room changes while it is open, or as it
/// opens under a keyboard already up ([openRowSheet]): its headline and
/// actions keep their screen reader's nodes and the input focus as they
/// move into the details or out, and every frame stands as the sheet comes
/// to rest, overflowing in none. At the extremes of the test strategy (§5):
/// the 568 dp window, text 2.0, the 330 dp keyboard, a 200 dp window.
void main() {
  setUpRowSheets();

  // The headline, «إغلاق», «حذف الصف» and «حفظ» are each the same node to a
  // screen reader, and the same control to the input focus, wherever the
  // room puts them: the person reading with TalkBack, or moving with a
  // keyboard's keys, keeps their place as a part moves into the details
  // or out. The room changed both ways the person can change it: a 330 dp
  // keyboard raised and lowered, and the window shortened to 200 dp and
  // grown again (a split screen). At text 1.0 the headline gives way to
  // either; at text 2.0 the actions too.
  group(
      'a bale\'s sheet on a 568 dp window, its parts keeping themselves '
      'as the room changes', () {
    for (final (name, scaler, at330, at200) in const [
      (
        'text 1.0',
        TextScaler.noScaling,
        (header: true, actions: false),
        (header: true, actions: false),
      ),
      (
        'text 2.0',
        TextScaler.linear(2),
        (header: true, actions: true),
        (header: true, actions: true),
      ),
    ]) {
      testWidgets(
          'in ar at $name, the headline, «إغلاق», «حذف الصف» and «حفظ» keep '
          'their screen reader\'s nodes as a 330 dp keyboard rises and goes, '
          'and as the window shortens to 200 dp and grows back',
          (tester) async {
        final semantics = tester.ensureSemantics();
        await openRowSheet(tester, bale, scaler: scaler);
        final parts = rowSheetParts(bale, ar);
        Map<String, int> nodes() => {
              'the headline': tester.getSemantics(parts.headline).id,
              '«إغلاق»': tester.getSemantics(parts.close).id,
              '«حذف الصف»': tester.getSemantics(parts.delete).id,
              '«حفظ»': tester.getSemantics(parts.save).id,
            };
        final opened = nodes();

        tester.view.viewInsets = const FakeViewPadding(bottom: 330.0 * 3);
        await tester.pumpAndSettle();
        expect(nodes(), opened, reason: 'under a 330 dp keyboard');
        expect(
            await whatScrolls(tester, parts.count,
                header: parts.headline, actions: parts.delete),
            at330,
            reason: 'under a 330 dp keyboard: what scrolls (the room flips)');
        tester.view.viewInsets = FakeViewPadding.zero;
        await tester.pumpAndSettle();
        expect(nodes(), opened, reason: 'the keyboard gone');

        tester.view.physicalSize = shortWindow * 3;
        await tester.pumpAndSettle();
        expect(nodes(), opened, reason: 'the window shortened to 200 dp');
        expect(
            await whatScrolls(tester, parts.count,
                header: parts.headline, actions: parts.delete),
            at200,
            reason: 'in 200 dp: what scrolls (the room flips)');
        tester.view.physicalSize = smallWindow * 3;
        await tester.pumpAndSettle();
        expect(nodes(), opened, reason: 'the window grown back to 568 dp');
        expect(tester.takeException(), isNull);
        semantics.dispose();
      });
    }

    for (final (name, scaler, label, part, keys, scrolls) in [
      (
        'text 1.0',
        TextScaler.noScaling,
        '«إغلاق»',
        (RowSheetParts parts) => parts.close,
        [LogicalKeyboardKey.shift, LogicalKeyboardKey.tab],
        (header: true, actions: false),
      ),
      (
        'text 2.0',
        const TextScaler.linear(2),
        '«حذف الصف»',
        (RowSheetParts parts) => parts.delete,
        [LogicalKeyboardKey.tab],
        (header: true, actions: true),
      ),
    ]) {
      testWidgets(
          'in ar at $name, $label, reached with the keyboard\'s keys from the '
          'count, keeps the focus as the window shortens to 200 dp, where it '
          'scrolls with the details', (tester) async {
        await openRowSheet(tester, bale, scaler: scaler);
        final parts = rowSheetParts(bale, ar);
        final focused = part(parts);
        for (final key in keys) {
          await tester.sendKeyDownEvent(key);
        }
        for (final key in keys.reversed) {
          await tester.sendKeyUpEvent(key);
        }
        await tester.pumpAndSettle();
        expect(focusedOn(focused), isTrue, reason: '$label focused, at 568 dp');

        tester.view.physicalSize = shortWindow * 3;
        await tester.pumpAndSettle();
        expect(focusedOn(focused), isTrue, reason: '$label focused, at 200 dp');
        expect(
            await whatScrolls(tester, parts.count,
                header: parts.headline, actions: parts.delete),
            scrolls,
            reason: 'in 200 dp: what scrolls (the room flips)');
        expect(tester.takeException(), isNull);
      });
    }
  });

  // The text's size changed under a keyboard while a sheet is open, as a
  // person may change it in the phone's settings: in every frame from the
  // one the change comes in, the headline and the actions stand as they
  // come to rest, at their edge of the sheet or with the details, and
  // nothing overflows. On the 568 dp window under a 330 dp keyboard, the
  // text from 1.0 to 2.0, back to 1.0, to 1.3 and to 2.0: a bale's sheet in
  // ar and in en, a net's (which has no count) in ar, where its parts move.
  group(
      'a sheet on a 568 dp window under a 330 dp keyboard, the text\'s size '
      'changed while it is open', () {
    for (final (locale, row) in [(ar, bale), (en, bale), (ar, net)]) {
      testWidgets(
          'in ${locale.languageCode}, ${row.name}: each frame from the '
          'change stands as at rest, and none overflows', (tester) async {
        final scaling = ValueNotifier(TextScaler.noScaling);
        addTearDown(scaling.dispose);
        const keyboard = 330.0;
        final sheet = await openRowSheet(tester, row,
            locale: locale, scaling: scaling, keyboard: keyboard);
        final parts = rowSheetParts(row, locale);
        SheetPlaces places() =>
            placesIn(tester, sheet, keyboard, parts, row.last);

        for (final (from, to) in const [
          (1.0, 2.0),
          (2.0, 1.0),
          (1.0, 1.3),
          (1.3, 2.0),
        ]) {
          final what = 'text $from to $to';
          scaling.value = TextScaler.linear(to);
          final frames = <(int, SheetPlaces)>[];
          await eachFrameToRest(tester, what, (frame) {
            expect(tester.takeException(), isNull,
                reason: '$what, frame $frame: an overflow');
            frames.add((frame, places()));
          });
          final rest = places();
          final scrolls = await whatScrolls(tester, row.last,
              header: parts.headline, actions: parts.delete);
          expect(standingOtherwise(frames, rest, scrolls), isEmpty,
              reason: '$what: the frames that stood otherwise than at rest, '
                  'where ${said(scrolls)}: $rest');
        }
      });
    }
  });

  // A keyboard already up as a sheet opens: from its first frame, the
  // headline and the actions stand as they come to rest, and nothing
  // overflows in any frame; at rest, «حذف الصف» is whole above the
  // keyboard, a scroll away at most. On the 568 dp window under a 330 dp
  // keyboard: at text 1.0, a bale's sheet, whose headline scrolls and whose
  // actions stay; at text 2.0 (the extremes together), a bale's and a
  // net's, in ar and in en.
  group(
      'a sheet opened on a 568 dp window under a 330 dp keyboard already '
      'up', () {
    for (final (locale, name, scaler, row) in [
      (ar, 'text 1.0', TextScaler.noScaling, bale),
      (ar, 'text 2.0', const TextScaler.linear(2), bale),
      (en, 'text 2.0', const TextScaler.linear(2), bale),
      (ar, 'text 2.0', const TextScaler.linear(2), net),
      (en, 'text 2.0', const TextScaler.linear(2), net),
    ]) {
      testWidgets(
          'in ${locale.languageCode} at $name, ${row.name} stands from '
          'its first frame as at rest, and overflows in no frame',
          (tester) async {
        const keyboard = 330.0;
        final sheet = await openRowSheet(tester, row,
            locale: locale, scaler: scaler, keyboard: keyboard, settle: false);
        final parts = rowSheetParts(row, locale);
        SheetPlaces places() =>
            placesIn(tester, sheet, keyboard, parts, row.last);
        final frames = <(int, SheetPlaces)>[];
        await eachFrameToRest(tester, 'the sheet opening', (frame) {
          expect(tester.takeException(), isNull,
              reason: 'the sheet opening, frame $frame: an overflow');
          if (sheet.evaluate().isNotEmpty) frames.add((frame, places()));
        }, done: () => sheet.evaluate().isNotEmpty);
        expect(frames, isNotEmpty, reason: 'the sheet opened');
        final rest = places();
        final scrolls = await whatScrolls(tester, row.last,
            header: parts.headline, actions: parts.delete);
        expect(standingOtherwise(frames, rest, scrolls), isEmpty,
            reason: 'the frames that stood otherwise than at rest, where '
                '${said(scrolls)}: $rest');
        await tester.ensureVisible(parts.delete);
        await tester.pumpAndSettle();
        expect(
            isWholeInView(tester, parts.delete,
                within: Rect.fromLTRB(
                    0, 0, smallWindow.width, smallWindow.height - keyboard)),
            isTrue,
            reason: '«حذف الصف» ${tester.getRect(parts.delete)}, above the '
                'keyboard');
        expect(tester.takeException(), isNull);
      });
    }
  });
}
