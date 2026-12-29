import 'package:datarunmobile/database/app_database.dart';
import 'package:datarunmobile/database/shared/submission_status.dart';
import 'package:datarunmobile/di/injection.dart';
import 'package:datarunmobile/features/data_instance/presentation/cell_widgets/table_header_label.dart';
import 'package:datarunmobile/features/form/application/form_provider.dart';
import 'package:datarunmobile/features/form_summary/presentation/form_summary_screen.dart';
import 'package:datarunmobile/generated/l10n.dart';
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../support/records_harness.dart';
import '../../support/summary_controls.dart';
import '../../support/summary_forms.dart';
import '../../support/summary_table.dart';

/// Blank or zero, in the group rows and the totals row alike: a count (the
/// records, a repeat's rows, the records by state) shows 0 when there are
/// none; a value shows 0 when the records hold values that add up to
/// nothing, and "—" when no record of the row holds one to add up; never an
/// empty cell.
///
/// Every village and value here is invented.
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

  /// The text a cell shows; null for a state cell that shows its states.
  String? textOf(Widget cell) {
    var widget = cell;
    while (true) {
      switch (widget) {
        case Tooltip(:final child?):
          widget = child;
        case Center(:final child?):
          widget = child;
        case Text(:final data?):
          return data;
        default:
          return null;
      }
    }
  }

  testWidgets(
      'zeros show 0, a column no record holds shows "—", and no cell is '
      'empty: in the group rows and the totals', (tester) async {
    final form = (await tester.runAsync(() async {
      await storeTestTeam(db, 'team-own', code: '7');
      final form = await storeHouseholdForm(db);
      for (final (assignment, orgUnit, name, code) in [
        ('a-north', 'ou-north', 'الشمال', '0412'),
        ('a-south', 'ou-south', 'الجنوب', '0413'),
        ('a-east', 'ou-east', 'الشرق', '0415'),
      ]) {
        await storeTestAssignment(db,
            assignment: assignment,
            orgUnit: orgUnit,
            orgUnitName: name,
            orgUnitCode: code,
            team: 'team-own');
      }
      await grantTestForm(db, householdForm, ['a-north', 'a-south', 'a-east']);
      // North: one household of nobody, no nets; no weight, age or yes/no.
      await storeTestRecord(db,
          id: 'r-north',
          formId: householdForm,
          assignment: 'a-north',
          state: InstanceSyncStatus.synced,
          data:
              householdRecord(households: [household(population: 0, nets: 0)]));
      // South: a record with no household yet. East: none.
      await storeTestRecord(db,
          id: 'r-south',
          formId: householdForm,
          assignment: 'a-south',
          data: householdRecord(households: []));
      return form;
    }))!;
    await pumpRecordsScreen(
      tester,
      FormSummaryScreen(activityId: testActivity, formId: form.id),
      locale: const Locale('ar'),
      screen: const Size(1920, 1080),
      overrides: [
        formTemplateProvider(formId: form.id).overrideWith((ref) async => form),
      ],
      settle: false,
    );
    await settle(tester);

    final table = summaryTable(tester);
    final headers = [
      for (final column in table.columns)
        (column.label as TableHeaderLabel).label,
    ];
    final s = S.current;
    String rowName(List<Widget> row) => (row.first as Tooltip).message!;
    final cells = {
      for (final row in summaryRows(tester))
        rowName(row): {
          for (final (i, cell) in row.indexed.skip(1)) headers[i]: textOf(cell),
        },
    };
    final totals = cells[s.summaryTotal(2)]!;
    final north = cells['الشمال 0412']!;
    final south = cells['الجنوب 0413']!;
    final east = cells['الشرق 0415']!;

    // Values that add up to nothing: 0.
    expect(north['Population'], '0');
    expect(north['Nets'], '0');
    expect(totals['Population'], '0');
    expect(totals['Nets'], '0');
    // No record of the row holds a value: "—".
    for (final column in ['Population', 'Nets', 'Has a net']) {
      expect(south[column], '—', reason: 'South, $column');
    }
    for (final row in [north, south, totals]) {
      expect(row['Weight'], '—');
      expect(row['Head age'], '—');
    }
    // A count of rows: South's record holds none.
    expect(south['Households'], '0');
    expect(totals['Households'], '1');
    expect(north['Has a net'], '0 / 1');
    // The own team's village without a record: its counts 0, its states
    // too; "—" for every value, nothing to add up.
    for (final MapEntry(key: column, value: text) in east.entries) {
      final count = [s.records, 'Households', s.status].contains(column);
      expect(text, count ? '0' : '—', reason: 'East, $column');
    }
    // No cell is empty.
    for (final MapEntry(key: name, value: row) in cells.entries) {
      for (final MapEntry(key: column, value: text) in row.entries) {
        if (text != null) {
          expect(text, isNotEmpty, reason: '$name, $column');
        }
      }
    }
    // «—» muted, in the label style a step smaller; a 0 is a value and
    // keeps the cell's style.
    final theme = Theme.of(tester.element(summaryTableFinder));
    Text? textWidgetOf(Widget cell) => switch (cell) {
          Tooltip(:final child?) ||
          Center(:final child?) =>
            textWidgetOf(child),
          final Text text => text,
          _ => null,
        };
    var dashes = 0;
    for (final row in summaryRows(tester)) {
      for (final cell in row.skip(1)) {
        final text = textWidgetOf(cell);
        if (text?.data == '—') {
          dashes++;
          expect(text!.style?.color, theme.colorScheme.onSurfaceVariant);
          expect(text.style?.fontSize, theme.textTheme.labelMedium!.fontSize);
        } else if (text?.data == '0') {
          expect(text!.style?.color, isNull, reason: '0 is a value');
        }
      }
    }
    expect(dashes, greaterThan(0));
    expect(tester.takeException(), isNull);
    await unmountRecordsScreen(tester);
  });

  testWidgets(
      'every record filtered out: the group rows and the totals row alike '
      'count 0 records, 0 rows and 0 by state, and "—" for every value; '
      'sorted by records, the place with a record comes before the empty one '
      'ascending too', (tester) async {
    final form = (await tester.runAsync(() async {
      await storeTestTeam(db, 'team-own', code: '7');
      final form = await storeHouseholdForm(db);
      for (final (assignment, orgUnit, name, code) in [
        ('a-north', 'ou-north', 'الشمال', '0412'),
        ('a-south', 'ou-south', 'الجنوب', '0413'),
      ]) {
        await storeTestAssignment(db,
            assignment: assignment,
            orgUnit: orgUnit,
            orgUnitName: name,
            orgUnitCode: code,
            team: 'team-own');
      }
      await grantTestForm(db, householdForm, ['a-north', 'a-south']);
      await storeTestRecord(db,
          id: 'r-north',
          formId: householdForm,
          assignment: 'a-north',
          state: InstanceSyncStatus.synced,
          data: householdRecord(households: [household(), household()]));
      return form;
    }))!;
    await pumpRecordsScreen(
      tester,
      FormSummaryScreen(activityId: testActivity, formId: form.id),
      locale: const Locale('ar'),
      screen: const Size(1920, 1080),
      overrides: [
        formTemplateProvider(formId: form.id).overrideWith((ref) async => form),
      ],
      settle: false,
    );
    await settle(tester);
    final s = S.current;

    Map<String, Map<String, String?>> cells() {
      final table = summaryTable(tester);
      final headers = [
        for (final column in table.columns)
          (column.label as TableHeaderLabel).label,
      ];
      return {
        for (final row in summaryRows(tester))
          (row.first as Tooltip).message!: {
            for (final (i, cell) in row.indexed.skip(1))
              headers[i]: textOf(cell),
          },
      };
    }

    // Sorted by records, ascending: North's 1 still before South's empty
    // row; places with records come first either way.
    await tester.tap(find.text(s.records));
    await settle(tester, rounds: 2);
    expect(cells().keys.skip(1), ['الشمال 0412', 'الجنوب 0413']);

    // Only refused records kept: there are none.
    await openSummaryControls(tester);
    for (final state in InstanceSyncStatus.displayOrder) {
      if (state != InstanceSyncStatus.refused) {
        await toggleSummaryState(tester, state);
      }
    }
    await closeSummaryControls(tester);
    final rows = cells();
    // The totals name the groups that hold records: none.
    expect(rows.keys, [s.summaryTotal(0), 'الشمال 0412', 'الجنوب 0413']);
    for (final MapEntry(key: name, value: row) in rows.entries) {
      for (final MapEntry(key: column, value: text) in row.entries) {
        final count = [s.records, 'Households', s.status].contains(column);
        expect(text, count ? '0' : '—', reason: '$name, $column');
      }
    }
    expect(tester.takeException(), isNull);
    await unmountRecordsScreen(tester);
  });
}
