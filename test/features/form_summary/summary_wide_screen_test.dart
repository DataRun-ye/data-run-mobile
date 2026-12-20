import 'package:data_table_2/data_table_2.dart';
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
import '../../support/real_fonts.dart';
import '../../support/records_harness.dart';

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
    final form = await storeTestForm(db, 'form-spray',
        label: 'الرش بالمبيد',
        sections: [
          testSection('main'),
          if (!few) ...[
            testSection('households', order: 2),
            testSection('households.rows', repeatable: true, label: 'المساكن'),
          ],
        ],
        fields: [
          for (final (i, label) in labels.indexed)
            testField('n0$i', 'count$i', 'IntegerZeroOrPositive', parent,
                label),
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
    while (node.parent is! RenderTable) {
      node = node.parent!;
    }
    final box = node as RenderBox;
    return MatrixUtils.transformRect(
        box.getTransformTo(null), Offset.zero & box.size);
  }

  /// The table's sideways scroll.
  ScrollPosition sideways(WidgetTester tester) => tester
      .widget<DataTable2>(find.byType(DataTable2))
      .horizontalScrollController!
      .position;

  /// Every header whole, on one or two lines, and its full text in a
  /// tooltip.
  void expectHeadersWhole(WidgetTester tester, DataTable2 table) {
    for (final column in table.columns) {
      final label = (column.label as dynamic).label as String;
      expect(column.tooltip, label);
      final paragraph =
          tester.renderObject<RenderParagraph>(find.text(label).first);
      expect(paragraph.didExceedMaxLines, isFalse, reason: label);
      final line = paragraph.getMaxIntrinsicHeight(double.infinity);
      expect((paragraph.size.height / line).round(), lessThanOrEqualTo(2),
          reason: label);
      expect(paragraph.size.height,
          lessThanOrEqualTo(table.headingRowHeight! + 0.5),
          reason: '$label inside the header');
    }
  }

  /// The data columns' widths, after the pinned group column.
  List<double> dataWidths(WidgetTester tester) => [
        for (final column in tester
            .widget<DataTable2>(find.byType(DataTable2))
            .columns
            .skip(1))
          (column as DataColumn2).fixedWidth!,
      ];

  double groupWidth(WidgetTester tester) => (tester
          .widget<DataTable2>(find.byType(DataTable2))
          .columns
          .first as DataColumn2)
      .fixedWidth!;

  Future<void> resize(WidgetTester tester, double width) async {
    tester.view.physicalSize = Size(width * 3, 640 * 3);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 50));
  }

  for (final (dataColumns, scrolls) in [(2, false), (3, true), (12, true)]) {
    testWidgets(
        '$dataColumns data columns on a 360 x 640 phone, right to left: '
        '${scrolls ? 'at their minimums, scrolling sideways' : 'spanning the '
            'phone'}, every header whole', (tester) async {
      final form = (await tester.runAsync(() => store(dataColumns)))!;
      const phone = Size(360, 640);
      await open(tester, form, screen: phone, locale: const Locale('ar'));
      expect(tester.takeException(), isNull);
      final table = tester.widget<DataTable2>(find.byType(DataTable2));
      final s = S.current;
      final group = cellOf(tester, find.text(s.village));
      expect(group.right, closeTo(phone.width, 0.5));
      expect(cellOf(tester, find.text(s.records)).right,
          closeTo(group.left, 1));
      if (scrolls) {
        expect(sideways(tester).maxScrollExtent, greaterThan(0));
      } else {
        expect(sideways(tester).maxScrollExtent, 0);
        expect(cellOf(tester, find.text(s.status)).left, closeTo(0, 1.5));
      }
      expectHeadersWhole(tester, table);
      await unmountRecordsScreen(tester);
    });
  }

  testWidgets(
      'across the boundary, right to left: just fitting spans with no '
      'scroll, just overflowing keeps the minimums and scrolls; a resize '
      'across it never moves the pinned column; a wider dragged group '
      'column counts', (tester) async {
    final form = (await tester.runAsync(() => store(12)))!;
    await open(tester, form,
        screen: const Size(360, 640), locale: const Locale('ar'));
    // On the phone the columns are at their minimums.
    final minimums = dataWidths(tester);
    final pinned = groupWidth(tester);
    final t = tester.widget<DataTable2>(find.byType(DataTable2));
    final needed = minimums.fold(0.0, (a, b) => a + b) +
        pinned +
        2 * t.horizontalMargin! +
        1;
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
      final group = cellOf(tester, find.text(s.village));
      expect(group.right, closeTo(width, 0.5), reason: reason);
      expect(cellOf(tester, find.text(s.records)).right,
          closeTo(group.left, 1), reason: reason);
      final position = sideways(tester);
      if (scrolls) {
        expect(position.maxScrollExtent, greaterThan(0), reason: reason);
        expect(dataWidths(tester), minimums, reason: '$reason: minimums');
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
      expectHeadersWhole(
          tester, tester.widget<DataTable2>(find.byType(DataTable2)));
    }

    await expectAt(fitting, scrolls: false);
    await expectAt(fitting - 2, scrolls: true);
    // Scrolled to its end, by a drag on the totals row, then widened past
    // the boundary and back.
    await tester.dragFrom(
        tester.getRect(find.byType(DataTable2)).topCenter +
            Offset(0, t.headingRowHeight! + 20),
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
    expect(dataWidths(tester), minimums);
    expect(tester.takeException(), isNull);
    await unmountRecordsScreen(tester);
  });

  for (final dataColumns in [3, 12]) {
    for (final screen in const [Size(1920, 1080), Size(1280, 800)]) {
      for (final locale in const [Locale('ar'), Locale('en')]) {
        final rtl = locale.languageCode == 'ar';
        testWidgets(
            '$dataColumns data columns on ${screen.width.toInt()} x '
            '${screen.height.toInt()}, ${rtl ? 'right to left' : 'left to '
                'right'}: the first starts against the pinned group column, '
            'the table spans the screen, every header whole',
            (tester) async {
          final form = (await tester.runAsync(() => store(dataColumns)))!;
          await open(tester, form, screen: screen, locale: locale);
          expect(tester.takeException(), isNull);
          final table = tester.widget<DataTable2>(find.byType(DataTable2));
          expect(table.columns, hasLength(dataColumns + 1));

          final s = S.current;
          final group = cellOf(tester, find.text(s.village));
          final first = cellOf(tester, find.text(s.records));
          final reason = 'group column $group, first data column $first';
          if (rtl) {
            expect(group.right, closeTo(screen.width, 0.5), reason: reason);
            expect(first.right, closeTo(group.left, 1), reason: reason);
          } else {
            expect(group.left, closeTo(0, 0.5), reason: reason);
            expect(first.left, closeTo(group.right, 1), reason: reason);
          }
          // The table spans the screen: no gap after the last column, and
          // nothing to scroll.
          final last = cellOf(tester, find.text(s.status));
          if (rtl) {
            expect(last.left, closeTo(0, 1.5), reason: 'last column $last');
          } else {
            expect(last.right, closeTo(screen.width, 1.5),
                reason: 'last column $last');
          }
          expect(sideways(tester).maxScrollExtent, 0);
          expectHeadersWhole(tester, table);
          await unmountRecordsScreen(tester);
        });
      }
    }
  }
}
