import 'package:datarunmobile/database/app_database.dart';
import 'package:datarunmobile/database/shared/form_template_model.dart';
import 'package:datarunmobile/di/injection.dart';
import 'package:datarunmobile/features/data_instance/presentation/table_screen.dart';
import 'package:datarunmobile/features/form/application/form_provider.dart';
import 'package:datarunmobile/features/form_summary/presentation/form_summary_screen.dart';
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../support/movement_forms.dart';
import '../../support/records_harness.dart';
import '../../support/summary_table.dart';

/// A tap opens the records behind what was tapped (summary grouping
/// design 4.3, test plan item 12): a split cell its option's records, any
/// other cell and a line's label its line's, a totals cell its column's;
/// a held-back cell its records; a «—» cell nothing; the title names the
/// path and the option.
///
/// Every form, place and value here is invented.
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

  /// Store 1 moves 500 and 30 in, 120 out, and counts its stock on two
  /// days, the count not added across the day; store 2 moves 40 out.
  Future<FormTemplateModel> store() async {
    await storeMovementOptions(db);
    for (final store in [1, 2]) {
      await storeTestAssignment(db,
          assignment: 'a-$store',
          orgUnit: 'ou-$store',
          orgUnitName: 'Store $store',
          orgUnitCode: '0$store');
    }
    final form = await storeMovementForm(db, quantityProperties: {
      'summaryBy': 'transaction'
    }, countProperties: {
      'summaryNotAddedAcross': ['workday']
    });
    for (final (id, store, day, kind, quantity, count) in [
      ('m1', 1, 'd1', 'IN', 500, null),
      ('m2', 1, 'd1', 'OUT', 120, null),
      ('m3', 1, 'd2', 'IN', 30, null),
      ('c1', 1, 'd1', 'opening', null, 100),
      ('c2', 1, 'd2', 'opening', null, 80),
      ('n1', 2, 'd2', 'OUT', 40, null),
    ]) {
      await storeMovement(db, id,
          assignment: 'a-$store',
          day: day,
          kind: kind,
          quantity: quantity,
          count: count);
    }
    return form;
  }

  Future<void> open(WidgetTester tester, FormTemplateModel form,
      {Map<String, Object> kept = const {}}) async {
    SharedPreferences.setMockInitialValues({
      for (final MapEntry(:key, :value) in kept.entries)
        'form_summary.${form.id}.$key': value,
    });
    await appLocator.unregister<SharedPreferences>();
    appLocator.registerSingleton<SharedPreferences>(
        await SharedPreferences.getInstance());
    await pumpRecordsScreen(
      tester,
      FormSummaryScreen(activityId: testActivity, formId: form.id),
      overrides: [
        formTemplateProvider(formId: form.id).overrideWith((ref) async => form),
      ],
      settle: false,
    );
    await settle(tester);
  }

  int columnOf(WidgetTester tester, String label) =>
      summaryColumnOf(tester, label);

  /// Taps the cell of [row] in the column headed [label] (0: the label
  /// column); the records table it opens, or null when it opens nothing.
  Future<TableScreen?> tapCell(
      WidgetTester tester, int row, String? label) async {
    final column = label == null ? 0 : columnOf(tester, label);
    expect(column, greaterThanOrEqualTo(0), reason: label);
    final onTap = summaryTable(tester).onCellTap!(row, column);
    if (onTap == null) return null;
    onTap();
    await settle(tester);
    await tester.pump(const Duration(milliseconds: 400));
    final screen = tester.widget<TableScreen>(find.byType(TableScreen));
    Navigator.of(tester.element(find.byType(TableScreen))).pop();
    await settle(tester);
    await tester.pump(const Duration(milliseconds: 400));
    return screen;
  }

  testWidgets(
      'by place: a split cell opens its option\'s records, titled with it; '
      'the label and any other cell the line\'s; a held-back cell its '
      'records; a «—» cell nothing; a totals cell its column\'s',
      (tester) async {
    final form = (await tester.runAsync(store))!;
    await open(tester, form);
    // Lines: 0 the totals, 1 store 1, 2 store 2.

    final into = (await tapCell(tester, 1, 'Quantity: In'))!;
    expect(into.recordIds!.toList(), ['m1', 'm3']);
    expect(into.title, '\u2068In\u2069');
    expect(into.titlePlace, isNull,
        reason: 'the table names the place from its records');

    final label = (await tapCell(tester, 1, null))!;
    expect(label.recordIds!.length, 5);
    expect(label.titlePlace, 'ou-1');
    expect((await tapCell(tester, 1, 'Records'))!.recordIds!.length, 5);

    final held = (await tapCell(tester, 1, 'Count'))!;
    expect(held.recordIds!.length, 5, reason: 'held back: its records');

    expect(await tapCell(tester, 2, 'Quantity: In'), isNull,
        reason: 'store 2 moved nothing in: «—»');
    expect(await tapCell(tester, 2, 'Count'), isNull, reason: '«—»');

    final out = (await tapCell(tester, 0, 'Quantity: Out'))!;
    expect(out.recordIds!.toList(), ['m2', 'n1']);
    expect(out.title, 'Total (2) · \u2068Out\u2069');
    final all = (await tapCell(tester, 0, null))!;
    expect(all.recordIds!.length, 6);
    await unmountRecordsScreen(tester);
  });

  testWidgets(
      'a split cell looks for its records when tapped, never as it is '
      'built: the whole table drawn finds none', (tester) async {
    final form = (await tester.runAsync(store))!;
    final searches = splitRecordSearchesForTesting;
    await open(tester, form);
    final table = summaryTable(tester);
    expect(columnOf(tester, 'Quantity: In'), greaterThan(0));
    expect(
        tester.getSize(summaryTableFinder).width,
        greaterThanOrEqualTo(
            table.columns.fold<double>(0, (sum, c) => sum + c.width)),
        reason: 'every column, its split cells, drawn');
    expect(splitRecordSearchesForTesting, searches);

    final into = (await tapCell(tester, 1, 'Quantity: In'))!;
    expect(into.recordIds!.toList(), ['m1', 'm3']);
    expect(splitRecordSearchesForTesting, searches + 1, reason: 'the tap');
    await unmountRecordsScreen(tester);
  });

  testWidgets(
      'two keys: a level-2 line\'s split cell opens its option\'s records '
      'there, titled with the path and the option, each label isolated',
      (tester) async {
    final form = (await tester.runAsync(store))!;
    await open(tester, form,
        kept: {'groupBy': movementDay, 'thenBy': 'orgUnit'});
    // Lines: 0 the totals, 1 day 1, 2 day 1 · store 1, 3 day 2, ...

    final into = (await tapCell(tester, 2, 'Quantity: In'))!;
    expect(into.recordIds!.toList(), ['m1']);
    expect(into.title, '\u2068Day 1\u2069 · \u2068In\u2069');
    final header = (await tapCell(tester, 1, 'Quantity: Out'))!;
    expect(header.recordIds!.toList(), ['m2']);
    expect(header.title, '\u2068Day 1\u2069 · \u2068Out\u2069');
    await unmountRecordsScreen(tester);
  });
}
