import 'package:collection/collection.dart';
import 'package:datarunmobile/core/data_instance/form_data_aggregator.dart';
import 'package:datarunmobile/database/app_database.dart';
import 'package:datarunmobile/database/shared/form_template_model.dart';
import 'package:datarunmobile/di/injection.dart';
import 'package:datarunmobile/features/form_summary/application/form_summary.dart';
import 'package:datarunmobile/features/form_summary/application/summary_labels.dart';
import 'package:datarunmobile/features/form_summary/application/summary_layout.dart';
import 'package:datarunmobile/features/form_summary/application/summary_pass.dart';
import 'package:datarunmobile/features/form_summary/application/summary_reader.dart';
import 'package:datarunmobile/generated/l10n.dart';
import 'package:drift/native.dart';
import 'package:flutter/widgets.dart' show Locale;
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../support/movement_forms.dart';
import '../../support/records_harness.dart';

/// The movement ledger (summary grouping design 1.2 and 3.3, test plan
/// items 1 and 7): two warehouses over six days, each day an opening
/// count, an IN, an OUT and a closing count, each its own record. The
/// quantity is split by its kind; the count too, and it is not added
/// across work days.
///
/// Every warehouse, day and value here is invented.
void main() {
  late AppDatabase db;

  const warehouses = ['a-wh1', 'a-wh2'];
  const days = [1, 2, 3, 4, 5, 6];
  const movements = 'movements';

  // Each warehouse's day, from its number (1 or 2) and the day's.
  int opening(int w, int d) => 100 * w + 10 * d;
  int moveIn(int w, int d) => 5 * d + w;
  int moveOut(int w, int d) => 3 * d + w;
  int closing(int w, int d) => opening(w, d) + moveIn(w, d) - moveOut(w, d);

  SplitSums split(Map<String, num> sums) =>
      SplitSums(sums: sums, optionSet: movements);

  int sumOver(int Function(int w) each) =>
      [for (var w = 1; w <= warehouses.length; w++) each(w)].sum;

  setUp(() async {
    await appLocator.reset();
    SharedPreferences.setMockInitialValues({});
    db = AppDatabase(executor: NativeDatabase.memory(), userId: 'test-user');
    await registerRecordsServices(db);
    await S.load(const Locale('en'));
    await storeMovementOptions(db);
    for (final (assignment, orgUnit, name) in [
      ('a-wh1', 'ou-wh1', 'Warehouse A'),
      ('a-wh2', 'ou-wh2', 'Warehouse B'),
    ]) {
      await storeTestAssignment(db,
          assignment: assignment, orgUnit: orgUnit, orgUnitName: name);
    }
  });

  tearDown(() async {
    await db.close();
    await appLocator.reset();
  });

  Future<FormTemplateModel> storeLedgerForm() =>
      storeMovementForm(db, quantityProperties: {
        'summaryBy': 'transaction'
      }, countProperties: {
        'summaryBy': 'transaction',
        'summaryNotAddedAcross': ['workday'],
      });

  /// Every warehouse's every day, but [skip]'s records, by their ids.
  Future<void> storeLedger({Set<String> skip = const {}}) async {
    for (var w = 1; w <= warehouses.length; w++) {
      for (final d in days) {
        for (final (kind, quantity, count) in [
          ('opening', null, opening(w, d)),
          ('IN', moveIn(w, d), null),
          ('OUT', moveOut(w, d), null),
          ('closing', null, closing(w, d)),
        ]) {
          final id = 'w$w-d$d-$kind';
          if (skip.contains(id)) continue;
          await storeMovement(db, id,
              assignment: warehouses[w - 1],
              day: 'd$d',
              kind: kind,
              quantity: quantity,
              count: count);
        }
      }
    }
  }

  Future<SummarySource> sourceOf(FormTemplateModel form) async {
    final layout = SummaryLayout.of(form);
    final facts = summaryPass(await readSummaryInput(db,
        activityId: testActivity, formId: form.id, layout: layout));
    final labels = await readSummaryLabels(db,
        activityId: testActivity,
        formId: form.id,
        layout: layout,
        facts: facts);
    return SummarySource(layout: layout, facts: facts, labels: labels);
  }

  SummaryRow line(FormSummary summary, String label) =>
      summary.rows.singleWhere((row) => row.group.label == label);

  test(
      'by day: the quantity splits into IN and OUT, the count into opening '
      'and closing, each day\'s counts adding both warehouses', () async {
    await storeLedger();
    final source = await sourceOf(await storeLedgerForm());

    expect(source.layout.failSafe, isEmpty);
    expect([for (final c in source.splitChoices(movementQuantity)) c.id],
        ['IN', 'OUT']);
    expect([for (final c in source.splitChoices(movementCount)) c.id],
        ['opening', 'closing']);

    final summary = source.build(groupBy: source.keyOf(movementDay)!);

    expect([for (final row in summary.rows) row.group.label],
        [for (final d in days) 'Day $d']);
    for (final d in days) {
      final row = line(summary, 'Day $d');
      expect(row.records, 8);
      expect(row.assignments, warehouses.toSet());
      expect(
          row.values[movementQuantity],
          split({
            'IN': sumOver((w) => moveIn(w, d)),
            'OUT': sumOver((w) => moveOut(w, d)),
          }),
          reason: 'day $d');
      expect(
          row.values[movementCount],
          split({
            'opening': sumOver((w) => opening(w, d)),
            'closing': sumOver((w) => closing(w, d)),
          }),
          reason: 'day $d');
    }
  });

  test(
      'the totals line adds IN and OUT and holds back both counts; the '
      'notice names the count and the work day', () async {
    await storeLedger();
    final source = await sourceOf(await storeLedgerForm());
    final summary = source.build(groupBy: source.keyOf(movementDay)!);

    expect(
        summary.totals.values[movementQuantity],
        split({
          'IN': [for (final d in days) sumOver((w) => moveIn(w, d))].sum,
          'OUT': [for (final d in days) sumOver((w) => moveOut(w, d))].sum,
        }));
    expect(
        summary.totals.values[movementCount],
        SplitSumsHeldBack(
            sums: const {},
            optionSet: movements,
            heldBack: const {
              'opening': HeldBack({movementDay}),
              'closing': HeldBack({movementDay}),
            }));

    expect(summary.heldBack, {
      movementDay: {movementCount}
    });
    final count =
        source.layout.values.singleWhere((v) => v.path == movementCount);
    expect(count.label, 'Count');
    expect(
        [for (final field in count.notAddedAcross) field.label], ['Work day']);
  });

  test(
      'by place, today\'s default: each warehouse\'s counts are held back '
      'across its six days, its movements added', () async {
    await storeLedger();
    final source = await sourceOf(await storeLedgerForm());
    final summary = source.build(groupBy: SummaryKey.orgUnit);

    for (final (w, name) in [(1, 'Warehouse A'), (2, 'Warehouse B')]) {
      final row = line(summary, name);
      expect(
          row.values[movementQuantity],
          split({
            'IN': [for (final d in days) moveIn(w, d)].sum,
            'OUT': [for (final d in days) moveOut(w, d)].sum,
          }));
      expect(
          row.values[movementCount],
          SplitSumsHeldBack(
              sums: const {},
              optionSet: movements,
              heldBack: const {
                'opening': HeldBack({movementDay}),
                'closing': HeldBack({movementDay}),
              }));
    }
  });

  test(
      'by day, then by place: each day\'s header line carries the day\'s '
      'counts, its lines each warehouse\'s', () async {
    await storeLedger();
    final source = await sourceOf(await storeLedgerForm());
    final summary = source.build(
        groupBy: source.keyOf(movementDay)!, thenBy: SummaryKey.orgUnit);

    expect(summary.groupCount, days.length);
    for (final (index, group) in summary.groups.indexed) {
      final d = days[index];
      expect(
          group.line.values[movementCount],
          split({
            'opening': sumOver((w) => opening(w, d)),
            'closing': sumOver((w) => closing(w, d)),
          }));
      expect([for (final l in group.lines) l.group.label],
          ['Warehouse A', 'Warehouse B']);
      for (final (w, l) in [(1, group.lines[0]), (2, group.lines[1])]) {
        expect(l.values[movementCount],
            split({'opening': opening(w, d), 'closing': closing(w, d)}));
      }
    }
  });

  group('the known limit, from both sides', () {
    test(
        'a closing count missing for one warehouse on one day: that day\'s '
        'cell is the other warehouse\'s count alone, with no signal', () async {
      await storeLedger(skip: {'w1-d5-closing'});
      final source = await sourceOf(await storeLedgerForm());
      final summary = source.build(groupBy: source.keyOf(movementDay)!);

      final day5 = line(summary, 'Day 5');
      expect(
          day5.values[movementCount],
          split({
            'opening': sumOver((w) => opening(w, 5)),
            'closing': closing(2, 5),
          }));
      expect(day5.recordIds, hasLength(7));
      expect(day5.recordIds, isNot(contains('w1-d5-closing')));
      expect(day5.assignments, warehouses.toSet(),
          reason: 'its records, each with its place');
      expect(summary.heldBack, {
        movementDay: {movementCount}
      });
    });

    test(
        'an opening count typed twice for one warehouse and day: that day\'s '
        'cell holds it twice, with no signal', () async {
      await storeLedger();
      await storeMovement(db, 'w1-d3-opening-again',
          assignment: 'a-wh1',
          day: 'd3',
          kind: 'opening',
          count: opening(1, 3));
      final source = await sourceOf(await storeLedgerForm());
      final summary = source.build(groupBy: source.keyOf(movementDay)!);

      final day3 = line(summary, 'Day 3');
      expect(
          day3.values[movementCount],
          split({
            'opening': 2 * opening(1, 3) + opening(2, 3),
            'closing': sumOver((w) => closing(w, 3)),
          }));
      expect(day3.recordIds,
          containsAll(['w1-d3-opening', 'w1-d3-opening-again']));
      expect(day3.assignments, warehouses.toSet());
    });
  });
}
