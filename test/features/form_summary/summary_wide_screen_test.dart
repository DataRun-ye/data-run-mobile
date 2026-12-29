import 'dart:math' as math;

import 'package:datarunmobile/commons/custom_widgets/lazy_table.dart';
import 'package:datarunmobile/database/app_database.dart';
import 'package:datarunmobile/database/shared/form_template_model.dart';
import 'package:datarunmobile/database/shared/submission_status.dart';
import 'package:datarunmobile/di/injection.dart';
import 'package:datarunmobile/features/form/application/form_provider.dart';
import 'package:datarunmobile/features/form_summary/presentation/form_summary_screen.dart';
import 'package:datarunmobile/generated/l10n.dart';
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../support/app_theme.dart';
import '../../support/place_finders.dart';
import '../../support/real_fonts.dart';
import '../../support/records_harness.dart';
import '../../support/summary_table.dart';

/// The summary's width rule, the usual data grid's: each data column has a
/// content minimum (its header on up to two lines, its widest value). When
/// the minimums and the pinned group column fit the screen, the data
/// columns share the rest and the table spans it, starting against the
/// pinned column; when they do not, they keep their minimums and scroll
/// sideways under the pinned column, as on a 360 dp phone.
///
/// In real fonts. Every form, village, label and value here is invented.
void main() {
  late AppDatabase db;

  setUpAll(loadRealFonts);

  setUp(() async {
    await appLocator.reset();
    SharedPreferences.setMockInitialValues({});
    db = AppDatabase(executor: NativeDatabase.memory(), userId: 'test-user');
    await registerRecordsServices(db);
  });

  tearDown(() async {
    await db.close();
    await appLocator.reset();
  });

  Future<void> settle(WidgetTester tester, {int rounds = 8}) async {
    for (var i = 0; i < rounds; i++) {
      await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 50)));
      await tester.pump(const Duration(milliseconds: 20));
    }
  }

  /// Labels as a spraying form's: the homes sprayed, the rooms, the
  /// closed and refusing homes, the people protected, and so on.
  const sprayLabels = [
    'المساكن المرشوشة كلياً',
    'المساكن المرشوشة جزئياً',
    'الغرف المرشوشة',
    'المنازل المغلقة',
    'المنازل الرافضة',
    'السكان المحميون',
    'الأطفال دون الخامسة',
    'العبوات المستخدمة',
    'خلايا المبيد المعادة',
  ];

  /// Three villages, one record each, of a form whose summary has
  /// [dataColumns] columns beside the group: 2 (the records and the
  /// states: no marked field), 3 (and one count) or 12 (the records, the
  /// households' rows, nine counts, the states).
  Future<FormTemplateModel> store(int dataColumns) async {
    await storeTestTeam(db, 'team-own', code: '7');
    final few = dataColumns <= 3;
    final parent = few ? 'main' : 'households.rows';
    final labels = switch (dataColumns) {
      2 => const <String>[],
      3 => const ['المساكن المرشوشة'],
      _ => sprayLabels,
    };
    final form =
        await storeTestForm(db, 'form-spray', label: 'الرش بالمبيد', sections: [
      testSection('main'),
      if (!few) ...[
        testSection('households', order: 2),
        testSection('households.rows', repeatable: true, label: 'المساكن'),
      ],
    ], fields: [
      for (final (i, label) in labels.indexed)
        testField('n0$i', 'count$i', 'IntegerZeroOrPositive', parent, label),
    ]);
    for (var v = 1; v <= 3; v++) {
      await storeTestAssignment(db,
          assignment: 'a-$v',
          orgUnit: 'ou-$v',
          orgUnitName: 'قرية $v',
          orgUnitCode: '04$v',
          team: 'team-own');
      final values = {
        for (var i = 0; i < labels.length; i++) 'count$i': v * 3 + i,
      };
      await storeTestRecord(db,
          id: 'r$v',
          formId: 'form-spray',
          assignment: 'a-$v',
          state: InstanceSyncStatus.synced,
          data: few
              ? {'main': values}
              : {
                  'households': {
                    'rows': [values, values],
                  },
                });
    }
    return form;
  }

  Future<void> open(WidgetTester tester, FormTemplateModel form,
      {required Size screen, required Locale locale}) async {
    await pumpRecordsScreen(
      tester,
      FormSummaryScreen(activityId: testActivity, formId: form.id),
      locale: locale,
      screen: screen,
      theme: withRealFonts(appTheme()),
      overrides: [
        formTemplateProvider(formId: form.id).overrideWith((ref) async => form),
      ],
      settle: false,
    );
    await settle(tester);
  }

  /// The table cell that holds [finder], on the screen.
  Rect cellOf(WidgetTester tester, Finder finder) {
    var node = tester.renderObject(finder.first);
    while (node.parent is! RenderTwoDimensionalViewport) {
      node = node.parent!;
    }
    final box = node as RenderBox;
    return MatrixUtils.transformRect(
        box.getTransformTo(null), Offset.zero & box.size);
  }

  /// The table's sideways scroll.
  ScrollPosition sideways(WidgetTester tester) =>
      summaryTable(tester).horizontalController!.position;

  /// Every header whole, on one or two lines, and its full text in a
  /// tooltip; the table scrolled sideways to each header it has not built,
  /// then back.
  Future<void> expectHeadersWhole(WidgetTester tester, LazyTable table) async {
    final position = sideways(tester);
    final scrolled = position.pixels;
    for (final column in table.columns) {
      final label = (column.label as dynamic).label as String;
      expect(column.tooltip, label);
      // In steps of 100 dp, and the end itself.
      for (var pixels = 0.0;
          find.text(label).evaluate().isEmpty &&
              pixels < position.maxScrollExtent + 100;
          pixels += 100) {
        position.jumpTo(pixels.clamp(0.0, position.maxScrollExtent));
        await tester.pump();
      }
      final paragraph =
          tester.renderObject<RenderParagraph>(find.text(label).first);
      expect(paragraph.didExceedMaxLines, isFalse, reason: label);
      final line = paragraph.getMaxIntrinsicHeight(double.infinity);
      expect((paragraph.size.height / line).round(), lessThanOrEqualTo(2),
          reason: label);
      expect(paragraph.size.height,
          lessThanOrEqualTo(table.headingRowHeight + 0.5),
          reason: '$label inside the header');
    }
    position.jumpTo(scrolled);
    await tester.pump();
  }

  /// The data columns' widths, after the pinned group column.
  List<double> dataWidths(WidgetTester tester) => summaryDataWidths(tester);

  /// The data columns' content minimums, read on a screen so narrow that
  /// its edge cuts the first of them: the edge rule widens only columns
  /// before the cut one, so every width there is its minimum.
  List<double> minimumsHere(WidgetTester tester) {
    final table = summaryTable(tester);
    final width = tester.view.physicalSize.width / tester.view.devicePixelRatio;
    expect(width - table.columns.first.width, lessThan(table.columns[1].width),
        reason: 'the edge cuts the first data column');
    return dataWidths(tester);
  }

  /// The scrolling column the screen's edge cuts at the scroll's start, on
  /// a screen [width] dp wide: its index among the data columns and the
  /// dp of it shown.
  (int, double) cutAtEdge(WidgetTester tester, double width) {
    final table = summaryTable(tester);
    final visible = width - table.columns.first.width;
    var start = 0.0;
    for (final (index, column) in table.columns.skip(1).indexed) {
      if (start + column.width > visible + 0.01) {
        return (index, visible - start);
      }
      start += column.width;
    }
    return (-1, 0);
  }

  /// At the scroll's start the screen's edge cuts a data column: at least
  /// 16 dp of it shows clear of the far edge's fade, and at most half of
  /// it or that least, the more, unless no column before it can widen to
  /// move the edge.
  void expectCutAtEdge(WidgetTester tester, double width,
      {required String reason}) {
    expect(sideways(tester).pixels, 0, reason: '$reason: at the start');
    final (index, shown) = cutAtEdge(tester, width);
    expect(index, greaterThanOrEqualTo(0), reason: '$reason: a column cut');
    final cut = summaryTable(tester).columns[index + 1].width;
    // ignore: avoid_print
    print('$reason: column ${index + 1} cut, ${shown.toStringAsFixed(0)} of '
        '${cut.toStringAsFixed(0)} dp shown');
    const least = LazyTable.fadeExtent + 16;
    if (index == 0 || (index == 1 && shown < least)) return;
    expect(shown, greaterThanOrEqualTo(least - 0.5), reason: reason);
    expect(shown, lessThanOrEqualTo(math.max(least, cut / 2) + 0.5),
        reason: reason);
  }

  double groupWidth(WidgetTester tester) => summaryGroupWidth(tester);

  Future<void> resize(WidgetTester tester, double width) async {
    tester.view.physicalSize = Size(width * 3, 640 * 3);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 50));
    // A table scrolled sideways, widened past its columns, eases back to
    // its start.
    await tester.pumpAndSettle();
  }

  for (final (dataColumns, scrolls) in [(2, false), (3, true), (12, true)]) {
    testWidgets(
        '$dataColumns data columns on a 360 x 640 phone, right to left: '
        '${scrolls ? 'scrolling sideways' : 'spanning the '
            'phone'}, every header whole', (tester) async {
      final form = (await tester.runAsync(() => store(dataColumns)))!;
      const phone = Size(360, 640);
      await open(tester, form, screen: phone, locale: const Locale('ar'));
      expect(tester.takeException(), isNull);
      final table = summaryTable(tester);
      final s = S.current;
      final group = cellOf(tester, find.text(s.place));
      expect(group.right, closeTo(phone.width, 0.5));
      expect(
          cellOf(tester, find.text(s.records)).right, closeTo(group.left, 1));
      if (scrolls) {
        expect(sideways(tester).maxScrollExtent, greaterThan(0));
      } else {
        expect(sideways(tester).maxScrollExtent, 0);
        expect(cellOf(tester, find.text(s.status)).left, closeTo(0, 1.5));
      }
      await expectHeadersWhole(tester, table);
      await unmountRecordsScreen(tester);
    });
  }

  testWidgets(
      'across the boundary, right to left: just fitting spans with no '
      'scroll, just overflowing scrolls, its edge cutting a column; a '
      'resize across it never moves the pinned column; a wider dragged '
      'group column counts', (tester) async {
    final form = (await tester.runAsync(() => store(12)))!;
    await open(tester, form,
        screen: const Size(360, 640), locale: const Locale('ar'));
    final pinned = groupWidth(tester);
    await resize(tester, 160);
    final minimums = minimumsHere(tester);
    await resize(tester, 360);
    final t = summaryTable(tester);
    final needed =
        minimums.fold(0.0, (a, b) => a + b) + pinned + 2 * t.horizontalMargin;
    final fitting = needed.ceilToDouble();
    final s = S.current;
    // ignore: avoid_print
    print('boundary: minimums ${minimums.map((w) => w.toStringAsFixed(0))}, '
        'group $pinned, the table fits from $needed dp');

    Future<void> expectAt(double width, {required bool scrolls}) async {
      await resize(tester, width);
      final reason = 'at $width dp';
      expect(tester.takeException(), isNull, reason: reason);
      expect(groupWidth(tester), pinned, reason: '$reason: no jump');
      final group = cellOf(tester, find.text(s.place));
      expect(group.right, closeTo(width, 0.5), reason: reason);
      expect(cellOf(tester, find.text(s.records)).right, closeTo(group.left, 1),
          reason: reason);
      final position = sideways(tester);
      if (scrolls) {
        expect(position.maxScrollExtent, greaterThan(0), reason: reason);
        for (final (i, w) in dataWidths(tester).indexed) {
          expect(w, greaterThanOrEqualTo(minimums[i] - 0.01),
              reason: '$reason: column ${i + 1}');
        }
        if (position.pixels == 0)
          expectCutAtEdge(tester, width, reason: reason);
      } else {
        expect(position.maxScrollExtent, 0, reason: reason);
        final widths = dataWidths(tester);
        for (final (i, w) in widths.indexed) {
          expect(w, greaterThanOrEqualTo(minimums[i] - 0.01),
              reason: '$reason: column ${i + 1}');
        }
        expect(cellOf(tester, find.text(s.status)).left, closeTo(0, 1.5),
            reason: '$reason: spans');
      }
      expect(position.pixels, inInclusiveRange(0, position.maxScrollExtent),
          reason: reason);
      await expectHeadersWhole(tester, summaryTable(tester));
    }

    await expectAt(fitting, scrolls: false);
    await expectAt(fitting - 2, scrolls: true);
    // Scrolled to its end, by a drag on the totals row, then widened past
    // the boundary and back.
    await tester.dragFrom(
        tester.getRect(summaryTableFinder).topCenter +
            Offset(0, t.headingRowHeight + 20),
        const Offset(400, 0));
    await tester.pumpAndSettle();
    expect(sideways(tester).pixels, greaterThan(0));
    await expectAt(fitting + 40, scrolls: false);
    await expectAt(fitting - 2, scrolls: true);
    await expectAt(fitting, scrolls: false);

    // The group column dragged 40 dp wider: the minimums no longer fit.
    await tester.drag(find.byKey(const ValueKey('summary-group-resize')),
        const Offset(-40, 0));
    await tester.pumpAndSettle();
    expect(groupWidth(tester), closeTo(pinned + 40, 1));
    expect(sideways(tester).maxScrollExtent, greaterThan(0));
    expectCutAtEdge(tester, fitting, reason: 'dragged 40 dp wider');
    expect(tester.takeException(), isNull);
    await unmountRecordsScreen(tester);
  });

  /// Resizes the window to [size].
  Future<void> resizeTo(WidgetTester tester, Size size) async {
    tester.view.physicalSize = size * 3;
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 50));
  }

  void textSize(WidgetTester tester, double scale) {
    tester.platformDispatcher.textScaleFactorTestValue = scale;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
  }

  for (final dataColumns in [3, 12]) {
    testWidgets(
        '$dataColumns data columns wider than a 360 dp phone at text 1.0, '
        '1.3 and 2.0, right to left: at the scroll\'s start the screen\'s '
        'edge cuts a column, 16 dp to half of it showing, never a boundary',
        (tester) async {
      final form = (await tester.runAsync(() => store(dataColumns)))!;
      for (final scale in [1.0, 1.3, 2.0]) {
        final reason = '$dataColumns data columns, text $scale';
        textSize(tester, scale);
        await open(tester, form,
            screen: const Size(360, 640), locale: const Locale('ar'));
        expect(tester.takeException(), isNull, reason: reason);
        expect(sideways(tester).maxScrollExtent, greaterThan(0),
            reason: reason);
        expectCutAtEdge(tester, 360, reason: reason);
        // On the screen: the cut column's header lies across the left
        // edge, the end of the view right to left.
        final (index, shown) = cutAtEdge(tester, 360);
        final column = summaryTable(tester).columns[index + 1];
        final header = cellOf(tester, find.text(column.tooltip!));
        expect(header.left, lessThan(0), reason: reason);
        expect(header.right, closeTo(shown, 1), reason: reason);
        await unmountRecordsScreen(tester);
      }
    });
  }

  for (final dataColumns in [3, 12]) {
    for (final screen in const [Size(1920, 1080), Size(1280, 800)]) {
      for (final locale in const [Locale('ar'), Locale('en')]) {
        final rtl = locale.languageCode == 'ar';
        testWidgets(
            '$dataColumns data columns on ${screen.width.toInt()} x '
            '${screen.height.toInt()}, ${rtl ? 'right to left' : 'left to '
                'right'}: the first starts against the pinned group column; '
            'the table spans the screen, or each column stops at its '
            'maximum and the rest lies after the last; every header whole',
            (tester) async {
          final form = (await tester.runAsync(() => store(dataColumns)))!;
          // On a narrow phone the columns keep their content minimums.
          await open(tester, form,
              screen: const Size(160, 640), locale: locale);
          final minimums = minimumsHere(tester);
          await resizeTo(tester, screen);
          expect(tester.takeException(), isNull);
          final table = summaryTable(tester);
          expect(table.columns, hasLength(dataColumns + 1));

          final s = S.current;
          final group = cellOf(tester, find.text(s.place));
          final first = cellOf(tester, find.text(s.records));
          final reason = 'group column $group, first data column $first';
          if (rtl) {
            expect(group.right, closeTo(screen.width, 0.5), reason: reason);
            expect(first.right, closeTo(group.left, 1), reason: reason);
          } else {
            expect(group.left, closeTo(0, 0.5), reason: reason);
            expect(first.left, closeTo(group.right, 1), reason: reason);
          }
          // Nothing to scroll; no column past its maximum; space after the
          // last column only when every column has stopped growing.
          final widths = dataWidths(tester);
          for (final (i, width) in widths.indexed) {
            expect(width, greaterThanOrEqualTo(minimums[i] - 0.01),
                reason: 'column ${i + 1}');
            expect(width,
                lessThanOrEqualTo(summaryColumnMaxWidth(minimums[i]) + 0.01),
                reason: 'column ${i + 1}');
          }
          final last = cellOf(tester, find.text(s.status));
          final after = rtl ? last.left : screen.width - last.right;
          if (after > 1.5) {
            for (final (i, width) in widths.indexed) {
              expect(width, closeTo(summaryColumnMaxWidth(minimums[i]), 0.01),
                  reason: 'space after the last column, so column ${i + 1} '
                      'is at its maximum');
            }
          }
          // ignore: avoid_print
          print('$dataColumns columns, ${screen.width.toInt()} dp, '
              '${locale.languageCode}: ${after.toStringAsFixed(0)} dp after '
              'the last column');
          expect(sideways(tester).maxScrollExtent, 0);
          await expectHeadersWhole(tester, table);
          await unmountRecordsScreen(tester);
        });
      }
    }
  }

  testWidgets(
      'three data columns on 1920 x 1080 at text 1.0, 1.3 and 2.0, right to '
      'left and left to right: each stops at twice its content, at most '
      '200 dp; the rest of the width lies after the last column, and every '
      'value sits near its row\'s label', (tester) async {
    final form = (await tester.runAsync(() => store(3)))!;
    const screen = Size(1920, 1080);
    final s = S.current;
    for (final (locale, scale) in const [
      (Locale('ar'), 1.0),
      (Locale('ar'), 1.3),
      (Locale('ar'), 2.0),
      (Locale('en'), 1.0),
    ]) {
      final rtl = locale.languageCode == 'ar';
      final reason = '${locale.languageCode}, text $scale';
      textSize(tester, scale);
      await open(tester, form, screen: screen, locale: locale);
      expect(tester.takeException(), isNull, reason: reason);
      final widths = dataWidths(tester);
      for (final width in widths) {
        expect(width, lessThanOrEqualTo(summaryColumnWidthCap + 0.01),
            reason: reason);
      }
      // The rest after the last column, none between the pinned column and
      // the data.
      final group = cellOf(tester, find.text(s.place));
      final first = cellOf(tester, find.text(s.records));
      final last = cellOf(tester, find.text(s.status));
      expect(rtl ? first.right : first.left,
          closeTo(rtl ? group.left : group.right, 1),
          reason: reason);
      final after = rtl ? last.left : screen.width - last.right;
      expect(after, greaterThan(screen.width / 2), reason: reason);

      // Village 2's row (1 record, a count of 6): each value within as
      // many column maximums of its label's edge as its column's place.
      final label = cellOf(tester, findShown('042 قرية 2'));
      final edge = rtl ? label.left : label.right;
      Rect inRow(String text) => find
          .text(text)
          .evaluate()
          .map((element) => tester.getRect(find.byElementPredicate(
              (candidate) => identical(candidate, element))))
          .firstWhere((rect) =>
              rect.center.dy > label.top && rect.center.dy < label.bottom);
      final distances = [
        for (final text in ['1', '6'])
          (() {
            final rect = inRow(text);
            return rtl ? edge - rect.left : rect.right - edge;
          })(),
      ];
      // ignore: avoid_print
      print('$reason: columns ${widths.map((w) => w.toStringAsFixed(0))} dp; '
          'values ${distances.map((d) => d.toStringAsFixed(0))} dp from the '
          'label\'s edge; ${after.toStringAsFixed(0)} dp after the last '
          'column');
      for (final (k, distance) in distances.indexed) {
        expect(distance, lessThanOrEqualTo((k + 1) * summaryColumnWidthCap),
            reason: '$reason: value ${k + 1}');
      }
      await unmountRecordsScreen(tester);
    }
  });
}
