import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../support/frames.dart';
import '../../support/whole_in_view.dart';
import 'support/row_sheet.dart';

/// A scanned row's sheet as its room changes while it is open, or as it
/// opens under a keyboard already up ([openRowSheet]): its headline and
/// actions keep their screen reader's nodes and the input focus as they
/// move into the details or out; every frame stands as the sheet comes to
/// rest, overflowing in none; and the count stands whole in every frame,
/// but where the person scrolled it away and the room only grew. At the
/// extremes of the test strategy (§5): the 568 dp window, text 2.0, the
/// 330 dp keyboard, a 200 dp window.
void main() {
  setUpRowSheets();

  /// The frame, if any, in which the count is not whole in a window
  /// [window] dp high above a keyboard [keyboard] dp high.
  String? cut(WidgetTester tester, String frame,
      {double keyboard = 0, double window = 568}) {
    final count = rowSheetParts(bale, ar).count;
    final shown = Rect.fromLTRB(0, 0, smallWindow.width, window - keyboard);
    return isWholeInView(tester, count, within: shown)
        ? null
        : '$frame, under ${keyboard.toInt()} dp in ${window.toInt()} dp: '
            '${tester.getRect(count)}';
  }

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

  // The count, focused, stands whole in view in every frame as the room
  // changes, its helper line with it, as it does at rest: as the keyboard
  // it raises comes up, in steps of 33 dp a frame to 330 dp, as an Android
  // keyboard's animation brings it, and as it goes down again; as the
  // window shortens to 200 dp, in steps of 46 dp a frame, as a split
  // screen's divider is dragged; and as the text's size changes under the
  // keyboard, from 1.0 to 2.0, back, to 1.3 and to 2.0. Each frame is read
  // off what it painted ([pumpFrame]), and no step of a test brings the
  // count into view itself. A bale's sheet on the 568 dp window: at text
  // 1.0 in ar, and at text 2.0, the extremes together, in ar and en; the
  // keyboard going down at text 2.0, where the headline and the actions
  // come to stay again on its way, in ar and en; the text's size in ar and
  // en.
  group(
      'a bale\'s sheet on a 568 dp window, the count whole in every frame '
      'as the room changes', () {
    for (final (locale, name, scaler) in [
      (ar, 'text 1.0', TextScaler.noScaling),
      (ar, 'text 2.0', const TextScaler.linear(2)),
      (en, 'text 2.0', const TextScaler.linear(2)),
    ]) {
      testWidgets(
          'in ${locale.languageCode} at $name, as a 330 dp keyboard rises',
          (tester) async {
        await openRowSheet(tester, bale, locale: locale, scaler: scaler);
        final frames = <String?>[];
        for (var keyboard = 33.0; keyboard <= 330; keyboard += 33) {
          tester.view.viewInsets = FakeViewPadding(bottom: keyboard * 3);
          await pumpFrame(tester,
              () => frames.add(cut(tester, 'rising', keyboard: keyboard)));
        }
        await eachFrameToRest(
            tester,
            'the keyboard up',
            (frame) =>
                frames.add(cut(tester, 'frame $frame after', keyboard: 330)));
        expect(frames.nonNulls, isEmpty,
            reason: 'the frames where the count was not whole');
        expect(tester.takeException(), isNull);
      });
    }

    for (final locale in const [ar, en]) {
      testWidgets(
          'in ${locale.languageCode} at text 2.0, as a 330 dp keyboard goes '
          'down', (tester) async {
        await openRowSheet(tester, bale,
            locale: locale, scaler: const TextScaler.linear(2), keyboard: 330);
        final frames = <String?>[];
        for (var keyboard = 297.0; keyboard >= 0; keyboard -= 33) {
          tester.view.viewInsets = FakeViewPadding(bottom: keyboard * 3);
          await pumpFrame(tester,
              () => frames.add(cut(tester, 'going down', keyboard: keyboard)));
        }
        await eachFrameToRest(tester, 'the keyboard gone',
            (frame) => frames.add(cut(tester, 'frame $frame after')));
        expect(frames.nonNulls, isEmpty,
            reason: 'the frames where the count was not whole');
        expect(tester.takeException(), isNull);
      });
    }

    for (final (locale, name, scaler) in [
      (ar, 'text 1.0', TextScaler.noScaling),
      (ar, 'text 2.0', const TextScaler.linear(2)),
      (en, 'text 2.0', const TextScaler.linear(2)),
    ]) {
      testWidgets(
          'in ${locale.languageCode} at $name, as the window shortens to '
          '200 dp without a keyboard', (tester) async {
        await openRowSheet(tester, bale, locale: locale, scaler: scaler);
        final frames = <String?>[];
        for (var window = 522.0; window >= 200; window -= 46) {
          tester.view.physicalSize = Size(smallWindow.width, window) * 3;
          await pumpFrame(tester,
              () => frames.add(cut(tester, 'shortening', window: window)));
        }
        await eachFrameToRest(
            tester,
            'the window shortened',
            (frame) =>
                frames.add(cut(tester, 'frame $frame after', window: 200)));
        expect(frames.nonNulls, isEmpty,
            reason: 'the frames where the count was not whole');
        expect(tester.takeException(), isNull);
      });
    }

    for (final locale in const [ar, en]) {
      testWidgets(
          'in ${locale.languageCode}, as the text\'s size changes under a '
          '330 dp keyboard', (tester) async {
        final scaling = ValueNotifier(TextScaler.noScaling);
        addTearDown(scaling.dispose);
        const keyboard = 330.0;
        await openRowSheet(tester, bale,
            locale: locale, scaling: scaling, keyboard: keyboard);
        final frames = <String?>[];
        for (final (from, to) in const [
          (1.0, 2.0),
          (2.0, 1.0),
          (1.0, 1.3),
          (1.3, 2.0),
        ]) {
          final what = 'text $from to $to';
          scaling.value = TextScaler.linear(to);
          await eachFrameToRest(
              tester,
              what,
              (frame) => frames
                  .add(cut(tester, '$what, frame $frame', keyboard: keyboard)));
        }
        expect(frames.nonNulls, isEmpty,
            reason: 'the frames where the count was not whole');
        expect(tester.takeException(), isNull);
      });
    }
  });

  // A person who scrolled the details away from the count, to read them,
  // keeps their place as the room grows, though the headline and the
  // actions come to stay again on the way; the count is brought back
  // whole, in every frame, as the room shrinks, as a text field's caret is
  // as the keyboard rises, and as a part's height changes. A bale's sheet
  // in ar on the 568 dp window, the details turned back to their start: at
  // text 2.0 under a 330 dp keyboard (where the headline and the actions
  // scroll) going down in steps of 33 dp a frame, the batch, the first
  // detail, where it stood at rest; under a 280 dp keyboard that grows to
  // 330 dp in steps of 10 dp a frame (another of its panels); at text 1.0
  // under a 330 dp keyboard, the text's size changed to 2.0.
  group(
      'a bale\'s sheet in ar on a 568 dp window, the details scrolled back '
      'to their start, away from the count', () {
    testWidgets(
        'at text 2.0, they keep their place as a 330 dp keyboard goes down',
        (tester) async {
      await openRowSheet(tester, bale,
          scaler: const TextScaler.linear(2), keyboard: 330);
      final parts = rowSheetParts(bale, ar);
      await wheel(tester, const Offset(180, 150), -3000);
      final batch = <String, double>{
        'scrolled back': tester.getRect(parts.batch).top,
      };
      for (var keyboard = 297.0; keyboard >= 0; keyboard -= 33) {
        tester.view.viewInsets = FakeViewPadding(bottom: keyboard * 3);
        await tester.pump(const Duration(milliseconds: 16));
      }
      await tester.pumpAndSettle();
      batch['the keyboard gone'] = tester.getRect(parts.batch).top;
      expect(batch, {'scrolled back': 165.0, 'the keyboard gone': 165.0});
      expect(tester.takeException(), isNull);
    });

    testWidgets(
        'at text 2.0, the count comes back whole in every frame as a 280 dp '
        'keyboard grows to 330 dp', (tester) async {
      await openRowSheet(tester, bale,
          scaler: const TextScaler.linear(2), keyboard: 280);
      await wheel(tester, const Offset(180, 150), -3000);
      final frames = [cut(tester, 'scrolled back', keyboard: 280)];
      for (var keyboard = 290.0; keyboard <= 330; keyboard += 10) {
        tester.view.viewInsets = FakeViewPadding(bottom: keyboard * 3);
        await pumpFrame(tester,
            () => frames.add(cut(tester, 'growing', keyboard: keyboard)));
      }
      await eachFrameToRest(
          tester,
          'the keyboard grown',
          (frame) =>
              frames.add(cut(tester, 'frame $frame after', keyboard: 330)));
      expect(frames.nonNulls, [
        'scrolled back, under 280 dp in 568 dp: '
            'Rect.fromLTRB(24.0, 771.0, 336.0, 890.0)',
      ]);
      expect(tester.takeException(), isNull);
    });

    testWidgets(
        'under a 330 dp keyboard, the count comes back whole in every frame '
        'as the text\'s size changes from 1.0 to 2.0', (tester) async {
      final scaling = ValueNotifier(TextScaler.noScaling);
      addTearDown(scaling.dispose);
      await openRowSheet(tester, bale, scaling: scaling, keyboard: 330);
      await wheel(tester, const Offset(180, 150), -3000);
      final frames = [cut(tester, 'scrolled back', keyboard: 330)];
      scaling.value = const TextScaler.linear(2);
      await eachFrameToRest(tester, 'text 1.0 to 2.0',
          (frame) => frames.add(cut(tester, 'frame $frame', keyboard: 330)));
      expect(frames.nonNulls, [
        'scrolled back, under 330 dp in 568 dp: '
            'Rect.fromLTRB(24.0, 329.0, 336.0, 406.0)',
      ]);
      expect(tester.takeException(), isNull);
    });
  });

  // «حفظ» tapped with a count its field refuses, the person having
  // scrolled the details back to their start to read them: the count comes
  // whole into view, its message under it in the field's own box, in the
  // first frame that lays the message out (as it fades in); where the count
  // is in view, it stays where it stood. A bale's sheet on the 568 dp
  // window under a 280 dp keyboard, where «حفظ» stays under the details:
  // the count emptied, in ar at text 1.0, and at text 2.0, the worst case
  // where «حفظ» stays, in ar and en, its message as high as the helper
  // line whose place it takes, so no part's height changes with it; at 0,
  // which the count's field refuses (it takes a positive whole number), in
  // ar at text 2.0, its message on more lines than the helper's, so the
  // count grows with it.
  group(
      'a bale\'s sheet on a 568 dp window under a 280 dp keyboard, «حفظ» '
      'tapped with a count its field refuses', () {
    const keyboard = 280.0;

    /// [check] in the first frame that lays out [message], from [save]
    /// tapped; failing where none does in 10 frames.
    Future<T> firstShowing<T>(WidgetTester tester, Finder save, Finder message,
        T Function(String frame) check) async {
      await tester.tap(save);
      for (var frame = 1; frame <= 10; frame++) {
        var shown = false;
        late T checked;
        await pumpFrame(tester, () {
          shown = message.evaluate().isNotEmpty;
          if (shown) checked = check('frame $frame');
        });
        if (shown) return checked;
      }
      fail('no frame laid out $message');
    }

    for (final (locale, name, scaler, typed, message, away) in [
      (
        ar,
        'text 1.0',
        TextScaler.noScaling,
        '',
        find.text('اكتب العدد.'),
        const Rect.fromLTRB(24.0, 329.0, 336.0, 406.0),
      ),
      (
        ar,
        'text 2.0',
        const TextScaler.linear(2),
        '',
        find.text('اكتب العدد.'),
        const Rect.fromLTRB(24.0, 771.0, 336.0, 890.0),
      ),
      (
        en,
        'text 2.0',
        const TextScaler.linear(2),
        '',
        find.text('Type the count.'),
        const Rect.fromLTRB(24.0, 856.0, 336.0, 972.0),
      ),
      (
        ar,
        'text 2.0',
        const TextScaler.linear(2),
        '0',
        find.textContaining('يجب أن تكون القيمة أكبر من أو تساوي'),
        const Rect.fromLTRB(24.0, 771.0, 336.0, 890.0),
      ),
    ]) {
      testWidgets(
          'in ${locale.languageCode} at $name, the count '
          '${typed.isEmpty ? 'emptied' : 'at $typed'} and the details '
          'scrolled back to their start: the count comes whole into view with '
          'its message', (tester) async {
        await openRowSheet(tester, bale,
            locale: locale, scaler: scaler, keyboard: keyboard);
        final parts = rowSheetParts(bale, locale);
        await tester.enterText(parts.count, typed);
        await tester.pumpAndSettle();
        await wheel(tester, const Offset(180, 150), -3000);
        final frames = [cut(tester, 'scrolled back', keyboard: keyboard)];
        frames.add(await firstShowing(
            tester,
            parts.save,
            message,
            (frame) =>
                cut(tester, 'with the message, $frame', keyboard: keyboard)));
        expect(
            frames.nonNulls, ['scrolled back, under 280 dp in 568 dp: $away'],
            reason: 'the frames where the count was not whole');
        expect(tester.takeException(), isNull);
      });
    }

    testWidgets(
        'in ar at text 1.0, the count in view and emptied: it stays where it '
        'stood', (tester) async {
      await openRowSheet(tester, bale, keyboard: keyboard);
      final parts = rowSheetParts(bale, ar);
      await tester.enterText(parts.count, '');
      await tester.pumpAndSettle();
      final places = {'«حفظ» tapped': tester.getRect(parts.count)};
      places['the first frame with the message'] = await firstShowing(
          tester,
          parts.save,
          find.text('اكتب العدد.'),
          (_) => tester.getRect(parts.count));
      expect(places, {
        '«حفظ» tapped': const Rect.fromLTRB(24.0, 139.0, 336.0, 216.0),
        'the first frame with the message':
            const Rect.fromLTRB(24.0, 139.0, 336.0, 216.0),
      });
      expect(tester.takeException(), isNull);
    });
  });

  // A room shorter than the count: the count stands from its top, its top
  // at the view's top and its foot cut, where its label and the digits
  // typed are ([revealWhole]). A bale's sheet in ar at text 2.0, where the
  // count is 119 dp high, on the 568 dp window under a 402 dp keyboard: a
  // room of 118 dp under the drag handle's 48, its foot at 166 dp.
  testWidgets(
      'in ar at text 2.0, in a room 1 dp shorter than the count, the count '
      'stands from its top', (tester) async {
    await openRowSheet(tester, bale,
        scaler: const TextScaler.linear(2), keyboard: 402);
    expect(tester.getRect(rowSheetParts(bale, ar).count),
        const Rect.fromLTRB(24.0, 48.0, 336.0, 167.0));
    expect(tester.takeException(), isNull);
  });
}
