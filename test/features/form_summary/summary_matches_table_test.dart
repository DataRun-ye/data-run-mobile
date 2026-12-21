import 'package:datarunmobile/core/data_instance/form_data_aggregator.dart';
import 'package:datarunmobile/database/app_database.dart';
import 'package:datarunmobile/database/shared/form_template_model.dart';
import 'package:datarunmobile/database/shared/submission_status.dart';
import 'package:datarunmobile/database/shared/submissions_filter.dart';
import 'package:datarunmobile/di/injection.dart';
import 'package:datarunmobile/features/data_instance/application/submission_table_service.dart';
import 'package:datarunmobile/features/form_summary/application/form_summary.dart';
import 'package:datarunmobile/features/form_summary/application/summary_labels.dart';
import 'package:datarunmobile/features/form_summary/application/summary_layout.dart';
import 'package:datarunmobile/features/form_summary/application/summary_pass.dart';
import 'package:datarunmobile/features/form_summary/application/summary_reader.dart';
import 'package:drift/native.dart';
import 'package:fast_immutable_collections/fast_immutable_collections.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../support/records_harness.dart';
import '../../support/summary_forms.dart';

/// The summary and the records table agree: for the same records (a row's,
/// or every record the filter keeps), each number column of the summary is
/// the sum of the records table's column.
///
/// Every form, village and value here is invented.
void main() {
  late AppDatabase db;

  setUp(() async {
    await appLocator.reset();
    SharedPreferences.setMockInitialValues({});
    db = AppDatabase(executor: NativeDatabase.memory(), userId: 'test-user');
    await registerRecordsServices(db);
    for (var v = 1; v <= 5; v++) {
      await storeTestAssignment(db,
          assignment: 'a-$v', orgUnit: 'ou-$v', orgUnitName: 'Village $v');
    }
  });

  tearDown(() async {
    await db.close();
    await appLocator.reset();
  });

  /// Checks every row and the totals of [summary] against the records table
  /// opened on the same records.
  Future<void> expectTableSums(
      FormSummary summary, SummaryLayout layout, String formId) async {
    final sums = [
      for (final column in layout.values)
        if (column.kind == SummaryValueKind.sum) column.path,
    ];
    expect(sums, isNotEmpty);
    for (final row in [...summary.rows, summary.totals]) {
      if (row.isEmpty) continue;
      final table = await appLocator<SubmissionTableService>().fetchByFilter(
          SubmissionsFilter(formId: formId, recordIds: ISet(row.recordIds)),
          page: 0,
          pageSize: 1000);
      expect(table.totalCount, row.records, reason: row.group.label);
      for (final path in sums) {
        final values = [
          for (final record in table.items) record.formData[path]?.value,
        ];
        final split = values.whereType<SplitSums>().toList();
        if (split.isNotEmpty) {
          // Each choice apart: the table's cells hold each choice's sum.
          final choices = {for (final cell in split) ...cell.sums.keys};
          final summed = row.values[path] as SplitSums;
          expect(summed.sums.keys.toSet(), choices);
          for (final choice in choices) {
            expect(
                summed.sums[choice],
                FormDataAggregator.exactSum([
                  for (final cell in split)
                    if (cell.sums[choice] case final num value) value,
                ]),
                reason: '${row.group.label} $path $choice');
          }
          continue;
        }
        final column = values.whereType<num>().toList();
        expect(row.values[path],
            column.isEmpty ? null : FormDataAggregator.exactSum(column),
            reason: '${row.group.label} $path');
      }
    }
  }

  Future<(FormSummary, SummaryLayout)> summaryOf(FormTemplateModel form,
      {SummaryFilter filter = const SummaryFilter(),
      String? groupBy,
      String search = ''}) async {
    final layout = SummaryLayout.of(form);
    final facts = summaryPass(await readSummaryInput(db,
        activityId: testActivity, formId: form.id, layout: layout));
    final source = SummarySource(
      layout: layout,
      facts: facts,
      labels: await readSummaryLabels(db,
          activityId: testActivity,
          formId: form.id,
          layout: layout,
          facts: facts),
    );
    final key = groupBy == null ? source.keys.first : source.keyOf(groupBy)!;
    return (
      source.build(groupBy: key, filter: filter, search: search),
      layout
    );
  }

  test(
      'a household-like form, filtered by day and by any combination of '
      'states', () async {
    await storeTestOptionSet(db, 'workDays', {'d1': 'Day 1', 'd2': 'Day 2'});
    final form = await storeHouseholdForm(db);
    for (var r = 0; r < 30; r++) {
      await storeTestRecord(db,
          id: 'r$r',
          formId: householdForm,
          assignment: 'a-${r % 5 + 1}',
          state: InstanceSyncStatus.values[r % 6],
          data: householdRecord(workDay: r.isEven ? 'd1' : 'd2', households: [
            for (var h = 0; h < r % 4 + 1; h++)
              household(population: r + h, nets: h + 1, weight: h / 10),
          ]));
    }

    for (final filter in [
      const SummaryFilter(),
      const SummaryFilter(keyValues: {'main.day01': 'd1'}),
      // Any combination of states: everything but drafts, and two apart.
      SummaryFilter(
          states: (InstanceSyncStatus.values.toSet()
                ..remove(InstanceSyncStatus.draft))
              .lock),
      SummaryFilter(
          states:
              {InstanceSyncStatus.finalized, InstanceSyncStatus.refused}.lock),
    ]) {
      final (summary, layout) = await summaryOf(form, filter: filter);
      await expectTableSums(summary, layout, householdForm);
      final (byDay, _) =
          await summaryOf(form, filter: filter, groupBy: 'main.day01');
      await expectTableSums(byDay, layout, householdForm);
      // A search keeps some rows: the totals are theirs, and the table's.
      final (searched, _) =
          await summaryOf(form, filter: filter, search: 'village 3');
      expect(searched.rows.map((row) => row.group.label), ['Village 3']);
      await expectTableSums(searched, layout, householdForm);
    }
  });

  test('a warehouse-like form', () async {
    final form = await storeWarehouseForm(db);
    for (var r = 0; r < 12; r++) {
      await storeTestRecord(db,
          id: 'w$r',
          formId: warehouseForm,
          assignment: 'a-${r % 3 + 1}',
          data: warehouseRecord(voucherDate: '2026-05-0${r % 4 + 1}', lines: [
            for (var l = 0; l < r % 3 + 1; l++)
              {'category': l.isEven ? 'nets' : 'tags', 'quantity': 10 * r + l},
          ]));
    }

    final (summary, layout) =
        await summaryOf(form, groupBy: 'invoice.vdt01');
    await expectTableSums(summary, layout, warehouseForm);
  });

  test('a warehouse-like form whose quantity is split by item', () async {
    final form = await storeWarehouseForm(db,
        quantityProperties: {'summaryBy': 'category'});
    for (var r = 0; r < 12; r++) {
      await storeTestRecord(db,
          id: 'w$r',
          formId: warehouseForm,
          assignment: 'a-${r % 3 + 1}',
          data: warehouseRecord(voucherDate: '2026-05-0${r % 4 + 1}', lines: [
            for (var l = 0; l < r % 3 + 1; l++)
              {'category': l.isEven ? 'nets' : 'tags', 'quantity': 10 * r + l},
          ]));
    }

    for (final groupBy in [null, 'invoice.vdt01']) {
      final (summary, layout) = await summaryOf(form, groupBy: groupBy);
      expect(summary.totals.values['$warehouseLines.qty01'], isA<SplitSums>());
      await expectTableSums(summary, layout, warehouseForm);
    }
  });

  test('a form without repeats', () async {
    final form = await storeVisitForm(db);
    for (var r = 0; r < 10; r++) {
      await storeTestRecord(db,
          id: 'v$r',
          formId: visitForm,
          assignment: 'a-${r % 2 + 1}',
          data: visitRecord(
              outcome: r % 3 == 0 ? 'met' : 'absent',
              reached: r.isEven,
              people: r == 4 ? null : r));
    }

    final (summary, layout) = await summaryOf(form, groupBy: 'main.out01');
    await expectTableSums(summary, layout, visitForm);
  });
}
