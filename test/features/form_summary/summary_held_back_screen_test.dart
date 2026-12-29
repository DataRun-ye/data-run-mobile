import 'package:datarunmobile/database/app_database.dart';
import 'package:datarunmobile/database/shared/form_template_model.dart';
import 'package:datarunmobile/di/injection.dart';
import 'package:datarunmobile/features/form/application/form_provider.dart';
import 'package:datarunmobile/features/form_summary/presentation/form_summary_screen.dart';
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../support/movement_forms.dart';
import '../../support/records_harness.dart';
import '../../support/summary_table.dart';

/// What the summary shows of a sum it holds back (summary grouping design
/// 3.5, 4.2 G3, test plan items 10 and 17): «لا يُجمع» in that cell only,
/// muted; the reason on a long-press and to a screen reader; and one notice
/// line above the table whenever any cell is held back, whatever the keys.
///
/// Two warehouses over two days; the stock count is declared not added
/// across the work day. Every form, place and value here is invented.
void main() {
  late AppDatabase db;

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

  Future<FormTemplateModel> storeLedger({bool declared = true}) async {
    await storeMovementOptions(db);
    for (final store in [1, 2]) {
      await storeTestAssignment(db,
          assignment: 'a-$store',
          orgUnit: 'ou-$store',
          orgUnitName: 'Store $store',
          orgUnitCode: '0$store');
    }
    final form = await storeMovementForm(db,
        quantityProperties: {'summaryBy': 'transaction'},
        countProperties: declared
            ? {
                'summaryNotAddedAcross': ['workday']
              }
            : null);
    for (final (id, store, day, count) in [
      ('c1', 1, 'd1', 100),
      ('c2', 2, 'd1', 50),
      ('c3', 1, 'd2', 80),
      ('c4', 2, 'd2', 40),
    ]) {
      await storeMovement(db, id,
          assignment: 'a-$store', day: day, kind: 'opening', count: count);
    }
    await storeMovement(db, 'q1',
        assignment: 'a-1', day: 'd1', kind: 'IN', quantity: 500);
    await storeMovement(db, 'q2',
        assignment: 'a-2', day: 'd2', kind: 'OUT', quantity: 120);
    return form;
  }

  Future<void> open(WidgetTester tester, FormTemplateModel form,
      {String? groupBy}) async {
    if (groupBy != null) {
      SharedPreferences.setMockInitialValues(
          {'form_summary.${form.id}.groupBy': groupBy});
      await appLocator.unregister<SharedPreferences>();
      appLocator.registerSingleton<SharedPreferences>(
          await SharedPreferences.getInstance());
    }
    await pumpRecordsScreen(
      tester,
      FormSummaryScreen(activityId: testActivity, formId: form.id),
      locale: const Locale('ar'),
      overrides: [
        formTemplateProvider(formId: form.id).overrideWith((ref) async => form),
      ],
      settle: false,
    );
    await settle(tester);
  }

  int columnOf(WidgetTester tester, String label) =>
      summaryTable(tester).columns.indexWhere((c) => c.tooltip == label);

  /// The text a cell's content shows, through its tooltip and centring.
  Text textOf(Widget cell) => switch (cell) {
        Tooltip(:final child?) => textOf(child),
        Center(:final child?) => textOf(child),
        final Text text => text,
        _ => throw StateError('no text in $cell'),
      };

  const notAddedUp = 'لا يُجمع';
  // Each field's label isolated, so it reads in its own direction.
  const reason = 'لا يُجمع عبر «\u2068Work day\u2069»: \u2068Count\u2069';

  testWidgets(
      'grouped by place, each store\'s count and the total mix the days: '
      '«لا يُجمع», muted, its reason on a long-press and to a screen reader; '
      'the quantity\'s cells keep their sums; one notice says why',
      (tester) async {
    final form = (await tester.runAsync(storeLedger))!;
    await open(tester, form);
    expect(tester.takeException(), isNull);

    final count = columnOf(tester, 'Count');
    final into = columnOf(tester, 'Quantity: In');
    final table = summaryTable(tester);
    expect(table.rowCount, 3, reason: 'the totals and the two stores');
    final cs = Theme.of(tester.element(summaryTableFinder)).colorScheme;
    final labelMedium =
        Theme.of(tester.element(summaryTableFinder)).textTheme.labelMedium!;
    for (var row = 0; row < 3; row++) {
      final cell = summaryCell(tester, row, count);
      final text = textOf(cell);
      expect(text.data, notAddedUp, reason: 'line $row');
      expect(text.style?.color, cs.onSurfaceVariant, reason: 'muted');
      expect(text.style?.fontSize, labelMedium.fontSize);
      expect((cell as Tooltip).message, reason, reason: 'long-press');
      expect(table.rowSemanticsLabel!(row),
          contains('Count: $notAddedUp, $reason'));
    }
    expect(textOf(summaryCell(tester, 0, into)).data, '500');

    final notice = find.byKey(const ValueKey('summary-held-back'));
    expect(notice, findsOneWidget);
    expect(find.descendant(of: notice, matching: find.text(reason)),
        findsOneWidget);
    await unmountRecordsScreen(tester);
  });

  testWidgets(
      'grouped by day, each day adds its count across the stores; the total '
      'spans days and holds it back; the notice still shows', (tester) async {
    final form = (await tester.runAsync(storeLedger))!;
    await open(tester, form, groupBy: movementDay);

    final count = columnOf(tester, 'Count');
    expect(textOf(summaryCell(tester, 0, count)).data, notAddedUp);
    expect(textOf(summaryCell(tester, 1, count)).data, '150');
    expect(textOf(summaryCell(tester, 2, count)).data, '120');
    expect(find.byKey(const ValueKey('summary-held-back')), findsOneWidget);
    await unmountRecordsScreen(tester);
  });

  testWidgets('with nothing held back, no notice', (tester) async {
    final form = (await tester.runAsync(() => storeLedger(declared: false)))!;
    await open(tester, form);

    expect(
        textOf(summaryCell(tester, 0, columnOf(tester, 'Count'))).data, '270');
    expect(find.byKey(const ValueKey('summary-held-back')), findsNothing);
    await unmountRecordsScreen(tester);
  });

  testWidgets(
      'a declaration the summary cannot apply: the number is «لا يُجمع» in '
      'every cell, and the incomplete-setting notice names it, no property '
      'name shown', (tester) async {
    final form = (await tester.runAsync(() async {
      await storeLedger();
      return storeMovementForm(db, version: 2, quantityProperties: {
        'summaryNotAddedAcross': ['shift']
      }, countProperties: {
        'summaryNotAddedAcross': ['workday']
      });
    }))!;
    await open(tester, form);

    const incomplete = 'إعداد الاستمارة ناقص، فلا يُجمع: \u2068Quantity\u2069';
    final quantity = columnOf(tester, 'Quantity');
    expect(quantity, greaterThan(0), reason: 'one column: no split');
    for (var row = 0; row < 3; row++) {
      final cell = summaryCell(tester, row, quantity);
      expect(textOf(cell).data, notAddedUp, reason: 'line $row');
      expect((cell as Tooltip).message, incomplete);
    }
    final notice = find.byKey(const ValueKey('summary-setting-incomplete'));
    expect(notice, findsOneWidget);
    expect(find.descendant(of: notice, matching: find.text(incomplete)),
        findsOneWidget);
    expect(find.textContaining('summaryNotAddedAcross'), findsNothing);
    expect(find.textContaining('shift'), findsNothing);
    expect(find.byKey(const ValueKey('summary-held-back')), findsOneWidget,
        reason: 'the count is still held back across the day');
    await unmountRecordsScreen(tester);
  });
}
