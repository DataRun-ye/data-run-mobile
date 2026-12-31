import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../support/whole_in_view.dart';
import 'support/row_sheet.dart';

/// A scanned row's sheet at rest in the room it is given ([openRowSheet]):
/// what scrolls with its details, each part whole where it stands or a
/// scroll away, and what a screen reader finds of it.
///
/// The decision of what scrolls is table-tested in row_sheet_room_test.dart;
/// here, the sheet at the configurations either side of its thresholds
/// (test strategy §5), and at the extremes: the 568 dp window (a 360 x 640
/// dp phone less its bars), text 2.0, the 330 dp keyboard, a 200 dp window.
/// How the details scroll between the parts that stay is in
/// scanned_row_sheet_view_test.dart; how the sheet changes while open,
/// frame by frame, in scanned_row_sheet_changes_test.dart.
void main() {
  setUpRowSheets();

  // What the person finds scrolling with a bale's details under each
  // keyboard, on either side of the room's two thresholds: on the 568 dp
  // window, no keyboard, keyboards of 280 dp, then 330, then none again.
  // At text 1.0 nothing overflows without a keyboard, and the headline
  // gives way under the 330 dp keyboard alone; at text 2.0 the details
  // overflow without one, the headline gives way under the 280 dp keyboard
  // too, and the actions under the 330 dp one.
  group('a bale\'s sheet on a 568 dp window, what scrolls with its details',
      () {
    const none = (header: false, actions: false);
    const header = (header: true, actions: false);
    const both = (header: true, actions: true);
    for (final (locale, name, scaler, expected) in const [
      (
        ar,
        'text 1.0',
        TextScaler.noScaling,
        {
          'without a keyboard': null,
          'under 280 dp': none,
          'under 330 dp': header,
          'the keyboard gone': null,
        },
      ),
      (
        en,
        'text 1.0',
        TextScaler.noScaling,
        {
          'without a keyboard': null,
          'under 280 dp': none,
          'under 330 dp': header,
          'the keyboard gone': null,
        },
      ),
      (
        ar,
        'text 2.0',
        TextScaler.linear(2),
        {
          'without a keyboard': none,
          'under 280 dp': header,
          'under 330 dp': both,
          'the keyboard gone': none,
        },
      ),
      (
        en,
        'text 2.0',
        TextScaler.linear(2),
        {
          'without a keyboard': none,
          'under 280 dp': header,
          'under 330 dp': both,
          'the keyboard gone': none,
        },
      ),
    ]) {
      testWidgets(
          'in ${locale.languageCode} at $name: ${[
            for (final MapEntry(:key, :value) in expected.entries)
              '$key ${said(value)}',
          ].join('; ')}', (tester) async {
        await openRowSheet(tester, bale, locale: locale, scaler: scaler);
        final parts = rowSheetParts(bale, locale);
        final found = <String, Scrolling?>{};
        for (final (room, keyboard) in const [
          ('without a keyboard', 0.0),
          ('under 280 dp', 280.0),
          ('under 330 dp', 330.0),
          ('the keyboard gone', 0.0),
        ]) {
          tester.view.viewInsets = FakeViewPadding(bottom: keyboard * 3);
          await tester.pumpAndSettle();
          found[room] = await whatScrolls(tester, parts.count,
              header: parts.headline, actions: parts.delete);
        }
        expect(found, expected, reason: 'what scrolls with the details');
        expect(tester.takeException(), isNull);
      });
    }
  });

  // The count, focused as the sheet opens, keeps the focus as the room
  // changes under it: the person types the count without looking for it.
  // (It stands whole in every frame: scanned_row_sheet_changes_test.dart.)
  // A bale's sheet in ar at text 2.0 on the 568 dp window, where the
  // headline gives way under the 280 dp keyboard and the actions too under
  // the 330 dp one.
  testWidgets(
      'in ar at text 2.0 on a 568 dp window, the count keeps the focus under '
      'keyboards of 280 and 330 dp and with the keyboard gone', (tester) async {
    await openRowSheet(tester, bale, scaler: const TextScaler.linear(2));
    final count = rowSheetParts(bale, ar).count;
    final found = <String>[];
    for (final keyboard in [280.0, 330.0, 0.0]) {
      tester.view.viewInsets = FakeViewPadding(bottom: keyboard * 3);
      await tester.pumpAndSettle();
      found.add('under ${keyboard.toInt()} dp: '
          '${focusedOn(count) ? 'focused' : 'not focused'}');
    }
    expect(found, [
      'under 280 dp: focused',
      'under 330 dp: focused',
      'under 0 dp: focused',
    ]);
    expect(tester.takeException(), isNull);
  });

  // Each of the headline, «إغلاق», «حذف الصف» and «حفظ» is whole in view
  // where it stands, or a scroll away, under each keyboard, in each
  // arrangement: at text 1.0 in ar, nothing scrolls under 280 dp and the
  // headline under 330; at text 2.0, the headline under 280 dp and both
  // under 330, in ar and en.
  group('a bale\'s sheet on a 568 dp window, each part within reach', () {
    for (final (locale, name, scaler) in const [
      (ar, 'text 1.0', TextScaler.noScaling),
      (ar, 'text 2.0', TextScaler.linear(2)),
      (en, 'text 2.0', TextScaler.linear(2)),
    ]) {
      testWidgets(
          'in ${locale.languageCode} at $name, under keyboards of 280 and 330 '
          'dp: the headline, «إغلاق», «حذف الصف» and «حفظ» each whole in view '
          'where it stands or a scroll away', (tester) async {
        await openRowSheet(tester, bale, locale: locale, scaler: scaler);
        final parts = rowSheetParts(bale, locale);
        final named = {
          'the headline': parts.headline,
          '«إغلاق»': parts.close,
          '«حذف الصف»': parts.delete,
          '«حفظ»': parts.save,
        };
        final cut = <String>[];
        for (final keyboard in [280.0, 330.0]) {
          tester.view.viewInsets = FakeViewPadding(bottom: keyboard * 3);
          await tester.pumpAndSettle();
          final shown = Rect.fromLTRB(
              0, 0, smallWindow.width, smallWindow.height - keyboard);
          for (final MapEntry(key: name, value: part) in named.entries) {
            await tester.ensureVisible(part);
            await tester.pumpAndSettle();
            if (!isWholeInView(tester, part, within: shown)) {
              cut.add('under ${keyboard.toInt()} dp: $name, '
                  '${tester.getRect(part)}');
            }
          }
        }
        expect(cut, isEmpty, reason: 'the parts not whole once scrolled to');
        expect(tester.takeException(), isNull);
      });
    }
  });

  // Where the actions scroll with the details, they follow the count, a
  // scroll away: the count keeps its room first. A bale's sheet on the 568
  // dp window at text 2.0 under the 330 dp keyboard, in ar and en.
  for (final locale in const [ar, en]) {
    testWidgets(
        'in ${locale.languageCode} at text 2.0 on a 568 dp window under a 330 '
        'dp keyboard, a bale\'s actions, scrolling, follow its count',
        (tester) async {
      await openRowSheet(tester, bale,
          locale: locale, scaler: const TextScaler.linear(2), keyboard: 330);
      final parts = rowSheetParts(bale, locale);
      expect(
          await whatScrolls(tester, parts.count,
              header: parts.headline, actions: parts.delete),
          (header: true, actions: true),
          reason: 'what scrolls with the details');
      expect(tester.getRect(parts.delete).top,
          greaterThanOrEqualTo(tester.getRect(parts.count).bottom),
          reason: '«حذف الصف» ${tester.getRect(parts.delete)}, after the count '
              '${tester.getRect(parts.count)}');
    });
  }

  // A net's sheet has no count; its headline gives way where it and the
  // actions do not fit the room, its actions where they alone do not. In
  // ar at text 2.0, where a net's headline takes two lines: the headline
  // and «إغلاق» 125 dp high, the actions 92, the room the window less the
  // drag handle's 48 dp. Windows of 266 and 264 dp (rooms of 218 and 216,
  // either side of 217) and of 141 and 139 dp (rooms of 93 and 91, either
  // side of 92); none of them raises a keyboard, as a net has no field.
  group('a net\'s sheet in ar at text 2.0, either side of its thresholds', () {
    for (final (height, expected) in const [
      (266.0, (header: false, actions: false)),
      (264.0, (header: true, actions: false)),
      (141.0, (header: true, actions: false)),
      (139.0, (header: true, actions: true)),
    ]) {
      testWidgets('in a window ${height.toInt()} dp high: ${said(expected)}',
          (tester) async {
        await openRowSheet(tester, net,
            scaler: const TextScaler.linear(2),
            window: Size(smallWindow.width, height));
        final parts = rowSheetParts(net, ar);
        expect(
            await whatScrolls(tester, net.last,
                header: parts.headline, actions: parts.delete),
            expected,
            reason: 'what scrolls with the details');
        expect(tester.takeException(), isNull);
      });
    }
  });

  // A screen reader reads each detail's label with its value, one node,
  // though the details scroll and cut it; each detail a node of its own,
  // apart from the others, and the count field one of its own. A bale's
  // sheet in ar at text 2.0 on the 568 dp window, where the details scroll.
  testWidgets(
      'in ar at text 2.0 on a 568 dp window, a screen reader reads each of '
      'the sheet\'s details as one node, its label with its value, apart '
      'from the others and from the count field', (tester) async {
    final semantics = tester.ensureSemantics();
    await openRowSheet(tester, bale, scaler: const TextScaler.linear(2));
    final read = <int, String>{};
    for (final (label, value) in [
      ('التشغيلة', isolated('YE522545')),
      ('تاريخ الإنتاج', isolated('12/2025')),
      ('على الملصق', isolated(50)),
      ('طريقة الإدخال', 'ممسوح'),
      (
        'الرمز',
        '\u200B(00)006973325390000034\u200B(02)06973325391877'
            '\u200B(10)YE522545\u200B(11)251200\u200B(37)50',
      ),
    ]) {
      final node = tester.getSemantics(find.text(label));
      expect(tester.getSemantics(find.text(value)).id, node.id,
          reason: 'the detail «$label» and its value, one node');
      expect(node.getSemanticsData().label,
          allOf(contains(label), contains(value)),
          reason: 'the detail «$label» read with its value');
      expect(read, isNot(contains(node.id)),
          reason: 'the detail «$label» read apart from «${read[node.id]}»');
      read[node.id] = label;
    }
    // The count field's own node, by its label: the nearest node over its
    // widget is the sheet's.
    final field = find.semantics.byLabel('العدد الموجود').evaluate().single;
    expect(read, isNot(contains(field.id)),
        reason: 'the count field read with the detail «${read[field.id]}»');
    semantics.dispose();
  });

  // The text's size changed while a sheet is open, the keyboard up: back
  // at the size it was, each of the count, the actions, the headline and
  // «إغلاق» is whole in view, or not, as it was before. (The count stands
  // whole in every frame of the change: scanned_row_sheet_changes_test.dart.)
  // A bale's sheet in ar on a 568 dp window, under a 330 dp keyboard.
  testWidgets(
      'in ar on a 568 dp window, under a keyboard of 330 dp, the text\'s size '
      'changed from 1.0 to 2.0 and back while the sheet is open: back at 1.0 '
      'the sheet as it was', (tester) async {
    final scaling = ValueNotifier(TextScaler.noScaling);
    addTearDown(scaling.dispose);
    const keyboard = 330.0;
    await openRowSheet(tester, bale, scaling: scaling, keyboard: keyboard);
    final parts = rowSheetParts(bale, ar);
    final named = {
      'the count': parts.count,
      '«حفظ»': parts.save,
      '«حذف الصف»': parts.delete,
      'the headline': parts.headline,
      '«إغلاق»': parts.close,
    };
    const shown = Rect.fromLTRB(0, 0, 360, 568 - keyboard);
    Map<String, bool> inView() => {
          for (final MapEntry(:key, :value) in named.entries)
            key: isWholeInView(tester, value, within: shown),
        };

    const opened = {
      'the count': true,
      '«حفظ»': true,
      '«حذف الصف»': true,
      'the headline': false,
      '«إغلاق»': false,
    };
    expect(inView(), opened, reason: 'text 1.0: each part in view');
    scaling.value = const TextScaler.linear(2);
    await tester.pumpAndSettle();
    scaling.value = TextScaler.noScaling;
    await tester.pumpAndSettle();
    expect(inView(), opened, reason: 'back at text 1.0: each part in view');
    expect(tester.takeException(), isNull);
  });

  // A save that fails brings back the keyboard the person hid, as a tap on
  // the count does: on Android the back key hides it and the count keeps
  // the focus, so the person can type the count at once. A bale's sheet in
  // ar at text 1.0 on the 568 dp window, the count emptied, the keyboard
  // hidden (its room gone with it), then «حفظ».
  testWidgets(
      'in ar, the keyboard hidden and the count emptied, a failed save '
      'brings the keyboard back', (tester) async {
    await openRowSheet(tester, bale, keyboard: 280);
    final parts = rowSheetParts(bale, ar);
    await tester.enterText(parts.count, '');
    await tester.pumpAndSettle();
    tester.testTextInput.hide();
    tester.view.viewInsets = FakeViewPadding.zero;
    await tester.pumpAndSettle();
    await tester.tap(parts.save);
    await tester.pumpAndSettle();
    expect(tester.testTextInput.isVisible, isTrue);
  });

  // The count's message is shown whole at a large text, on as many lines as
  // it takes, up to three, as the scan field's and the typed entry's are:
  // the refusal of 0 (the field takes a positive whole number), the
  // longest message the count shows, which names the bound, 1, not the
  // validator's data. A bale's sheet on the 568 dp window at text 2.0
  // under a 280 dp keyboard, where «حفظ» stays, in ar and en.
  for (final (locale, message) in const [
    (ar, 'يجب أن تكون القيمة أكبر من أو تساوي 1.'),
    (en, 'The value must be greater than or equal to 1.'),
  ]) {
    testWidgets(
        'in ${locale.languageCode} at text 2.0, the count refused at 0: its '
        'message is shown whole', (tester) async {
      await openRowSheet(tester, bale,
          locale: locale, scaler: const TextScaler.linear(2), keyboard: 280);
      final parts = rowSheetParts(bale, locale);
      await tester.enterText(parts.count, '0');
      await tester.tap(parts.save);
      await tester.pumpAndSettle();
      expect(
          tester
              .renderObject<RenderParagraph>(find.text(message))
              .didExceedMaxLines,
          isFalse,
          reason: 'the message cut');
    });
  }

  // A count typed on an Arabic keypad: its digits become 0-9, as in every
  // number box of the form, and «حفظ» takes it. A bale's sheet in ar under
  // a 280 dp keyboard.
  testWidgets('in ar, a count typed in Arabic digits reads 35, and is saved',
      (tester) async {
    final sheet = await openRowSheet(tester, bale, keyboard: 280);
    final parts = rowSheetParts(bale, ar);
    await tester.enterText(parts.count, '٣٥');
    await tester.pump();
    expect(tester.widget<TextField>(parts.count).controller!.text, '35');
    await tester.tap(parts.save);
    await tester.pumpAndSettle();
    expect(sheet, findsNothing, reason: 'the save took the count');
  });

  // A window shorter than a phone's, without a keyboard (a split screen, a
  // desktop window): the sheet gives up its room in the order it does under
  // a keyboard, so that nothing overflows down to 200 dp, at text 2.0. The
  // actions and «إغلاق» are whole where they stand or a scroll away, and
  // take a tap (the count stands whole in every frame of the shortening:
  // scanned_row_sheet_changes_test.dart). A bale's sheet and a
  // net's, in ar and in en, opened on the 568 dp window, then the window
  // shortened.
  group('a sheet at text 2.0 in a window shortened to 200 dp', () {
    for (final locale in const [ar, en]) {
      for (final (row, reached) in [
        (bale, ['«حفظ»', '«حذف الصف»', '«إغلاق»']),
        (net, ['«حذف الصف»', '«إغلاق»']),
      ]) {
        testWidgets(
            'in ${locale.languageCode}, ${row.name}: nothing overflows; '
            '${reached.join(', ')} each whole in view where it stands or a '
            'scroll away', (tester) async {
          await openRowSheet(tester, row,
              locale: locale, scaler: const TextScaler.linear(2));
          tester.view.physicalSize = shortWindow * 3;
          await tester.pumpAndSettle();
          expect(tester.takeException(), isNull,
              reason: 'the window shortened');
          final parts = rowSheetParts(row, locale);
          final named = {
            '«حفظ»': parts.save,
            '«حذف الصف»': parts.delete,
            '«إغلاق»': parts.close,
          };
          final cut = <String>[];
          for (final name in reached) {
            final part = named[name]!;
            await tester.ensureVisible(part);
            await tester.pumpAndSettle();
            if (!isWholeInView(tester, part)) {
              cut.add('$name, ${tester.getRect(part)}');
            }
          }
          expect(cut, isEmpty, reason: 'the parts not whole once scrolled to');
          expect(tester.takeException(), isNull);
        });
      }
    }
  });

  // The actions stand above the phone's navigation bar, which the sheet's
  // surface runs under: the sheet pads its foot by the bar's height where
  // no keyboard covers the bar, and by the keyboard's alone where one does
  // (the keyboard's height measured from the window's foot, over the bar).
  // On a 360 x 640 dp phone under a 24 dp status bar and a 48 dp 3-button
  // navigation bar, from 592 dp, in ar at text 1.0: a bale's sheet and a
  // net's without a keyboard, and a bale's under a 280 dp keyboard, either
  // side of the bar's height.
  group('a sheet on a 640 dp phone over a 3-button navigation bar', () {
    for (final (row, keyboard, expected) in [
      (
        bale,
        0.0,
        const {
          '«حذف الصف»': (top: 541.0, bottom: 563.0),
          '«حفظ»': (top: 542.0, bottom: 562.0),
        },
      ),
      (
        net,
        0.0,
        const {'«حذف الصف»': (top: 541.0, bottom: 563.0)},
      ),
      (
        bale,
        280.0,
        const {
          '«حذف الصف»': (top: 309.0, bottom: 331.0),
          '«حفظ»': (top: 310.0, bottom: 330.0),
        },
      ),
    ]) {
      testWidgets(
          '${row.name}${keyboard == 0 ? ' without a keyboard' : ' under a '
              '${keyboard.toInt()} dp keyboard'}: '
          '${expected.keys.join(' and ')} above the '
          '${keyboard == 0 ? 'bar' : 'keyboard'}', (tester) async {
        await openRowSheet(tester, row,
            window: phoneWindow, bars: threeButtonBars, keyboard: keyboard);
        final parts = rowSheetParts(row, ar);
        ({double top, double bottom}) heightOf(Finder part) {
          final Rect(:top, :bottom) = tester.getRect(part);
          return (top: top, bottom: bottom);
        }

        expect(
            {
              '«حذف الصف»': heightOf(parts.delete),
              if (row == bale) '«حفظ»': heightOf(parts.save),
            },
            expected,
            reason: 'where each action stands, in dp from the window\'s top; '
                '${keyboard == 0 ? 'the bar from 592' : 'the keyboard from '
                    '${(phoneWindow.height - keyboard).toInt()}'}');
      });
    }
  });
}
