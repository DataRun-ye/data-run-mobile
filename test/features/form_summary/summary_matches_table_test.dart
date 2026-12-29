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

import '../../support/live_split_forms.dart';
import '../../support/movement_forms.dart';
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
  /// opened on the same records, less each number's [notCounted] records
  /// (by the number's path): those on a version without a field its
  /// declaration names. A split cell's records are its option's; a cell
  /// the summary holds back sums nothing and is not compared.
  Future<void> expectTableSums(
      FormSummary summary, SummaryLayout layout, String formId,
      {Map<String, Set<String>> notCounted = const {}}) async {
    final sums = [
      for (final column in layout.values)
        if (column.kind == SummaryValueKind.sum) column,
    ];
    expect(sums, isNotEmpty);
    final anyNotCounted = {for (final ids in notCounted.values) ...ids};
    for (final row in [...summary.rows, summary.totals]) {
      if (row.isEmpty) continue;
      final table = await appLocator<SubmissionTableService>().fetchByFilter(
          SubmissionsFilter(formId: formId, recordIds: ISet(row.recordIds)),
          page: 0,
          pageSize: 1000);
      expect(table.totalCount, row.records, reason: row.group.label);
      expect(
          row.lacksColumns, row.recordIds.where(anyNotCounted.contains).length,
          reason: '${row.group.label}: the records not counted');
      for (final column in sums) {
        final path = column.path;
        final summed = row.values[path];
        if (summed is HeldBack) continue;
        final records = [
          for (final record in table.items)
            if (!(notCounted[path]?.contains(record.id) ?? false)) record,
        ];
        final values = [
          for (final record in records) record.formData[path]?.value,
        ];
        final split = values.whereType<SplitSums>().toList();
        if (split.isNotEmpty) {
          // Each choice apart: the table's cells hold each choice's sum. A
          // record on a version without the split shows its plain sum,
          // which the summary puts in the no-choice column, as 6.1.x does.
          final cells = [
            ...split,
            for (final value in values.whereType<num>())
              SplitSums(sums: {'': value}),
          ];
          final choices = {for (final cell in cells) ...cell.sums.keys};
          summed as SplitSums;
          expect(summed.sums.keys.toSet(), choices);
          for (final choice in choices) {
            expect(
                summed.sums[choice],
                FormDataAggregator.exactSum([
                  for (final cell in cells)
                    if (cell.sums[choice] case final num value) value,
                ]),
                reason: '${row.group.label} $path $choice');
          }
          continue;
        }
        if (column.splitField case final choice? when summed is SplitSums) {
          // Split by the record's choice: each option's cell sums its
          // records' column; an option held back is not compared.
          final byChoice = <String, List<num>>{};
          for (final record in records) {
            if (record.formData[path]?.value case final num value) {
              final option = record.formData[choice.path]?.value;
              (byChoice[option is String ? option : ''] ??= []).add(value);
            }
          }
          final held = summed is SplitSumsHeldBack
              ? summed.heldBack.keys.toSet()
              : const <String>{};
          expect({...summed.sums.keys, ...held}, byChoice.keys.toSet(),
              reason: '${row.group.label} $path');
          for (final MapEntry(key: option, value: cells) in byChoice.entries) {
            if (held.contains(option)) continue;
            expect(summed.sums[option], FormDataAggregator.exactSum(cells),
                reason: '${row.group.label} $path $option');
          }
          continue;
        }
        final plain = values.whereType<num>().toList();
        expect(
            summed, plain.isEmpty ? null : FormDataAggregator.exactSum(plain),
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
    return (source.build(groupBy: key, filter: filter, search: search), layout);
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

    final (summary, layout) = await summaryOf(form, groupBy: 'invoice.vdt01');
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

  group('a movement-like form whose numbers are split by the record\'s kind',
      () {
    Future<void> storeMovements({int version = 2, int from = 0}) async {
      for (var r = from; r < from + 24; r++) {
        final kind = ['opening', 'IN', 'OUT', 'closing', null][r % 5];
        await storeMovement(db, 'm$r',
            assignment: 'a-${r % 2 + 1}',
            version: version,
            state: InstanceSyncStatus.values[r % 6],
            day: 'd${r % 3 + 1}',
            kind: kind,
            quantity: kind == 'IN' || kind == 'OUT' || kind == null ? r : null,
            count: kind == 'opening' || kind == 'closing' ? 100 + r : null);
      }
    }

    Future<FormTemplateModel> storeLatest() =>
        storeMovementForm(db, version: 2, quantityProperties: {
          'summaryBy': 'transaction'
        }, countProperties: {
          'summaryBy': 'transaction',
          'summaryNotAddedAcross': ['workday'],
        });

    test('by place, by day and by kind, the count not added across work days',
        () async {
      await storeMovementOptions(db);
      final form = await storeLatest();
      await storeMovements();

      for (final filter in [
        const SummaryFilter(),
        const SummaryFilter(keyValues: {movementDay: 'd2'}),
        SummaryFilter(
            states: {InstanceSyncStatus.synced, InstanceSyncStatus.draft}.lock),
      ]) {
        for (final groupBy in [null, movementDay, movementKind]) {
          final (summary, layout) =
              await summaryOf(form, filter: filter, groupBy: groupBy);
          expect(layout.failSafe, isEmpty);
          await expectTableSums(summary, layout, movementForm);
        }
      }
    });

    test(
        'with records on an older version without the kind: not counted for '
        'either number, and counted in the older-versions notice', () async {
      await storeMovementOptions(db);
      await storeMovementForm(db, version: 1, without: {'trx01'});
      final form = await storeLatest();
      await storeMovements();
      await storeMovements(version: 1, from: 24);
      final older = {for (var r = 24; r < 48; r++) 'm$r'};

      for (final groupBy in [null, movementDay]) {
        final (summary, layout) = await summaryOf(form, groupBy: groupBy);
        expect(summary.totals.lacksColumns, older.length);
        await expectTableSums(summary, layout, movementForm,
            notCounted: {movementQuantity: older, movementCount: older});
      }
    });
  });

  test(
      'the live forms\' shapes, a repeat\'s number split by its row\'s '
      'choice, with a record on an older version without the split', () async {
    await storeLivePlaces(db);
    for (final (form, formId) in [
      (await storeLiveItemsForm(db), liveItemsForm),
      (await storeLiveHealthForm(db), liveHealthForm),
    ]) {
      for (final groupBy in [null, 'team', 'entryDay']) {
        final (summary, layout) = await summaryOf(form, groupBy: groupBy);
        expect(summary.totals.lacksColumns, 0);
        await expectTableSums(summary, layout, formId);
      }
    }
  });
}
