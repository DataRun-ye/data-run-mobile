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

/// `summaryBy` on a number outside every repeat (summary grouping design
/// 3.3, test plan item 3): it names a choice outside every repeat, in the
/// number's section or one enclosing it, and the number is never added
/// across its options. Where the choice is not a key, one column per
/// option the form's records hold; where it is, one column, held back
/// above that key's level.
///
/// Every form, place and value here is invented.
void main() {
  late AppDatabase db;

  setUp(() async {
    await appLocator.reset();
    SharedPreferences.setMockInitialValues({});
    db = AppDatabase(executor: NativeDatabase.memory(), userId: 'test-user');
    await registerRecordsServices(db);
    await S.load(const Locale('en'));
    await storeMovementOptions(db);
    await storeTestAssignment(db,
        assignment: 'a-main', orgUnit: 'ou-main', orgUnitName: 'Main store');
  });

  tearDown(() async {
    await db.close();
    await appLocator.reset();
  });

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

  SummaryValueField column(SummaryLayout layout, String path) =>
      layout.values.singleWhere((v) => v.path == path);

  SummaryRow line(FormSummary summary, String label) =>
      summary.rows.singleWhere((row) => row.group.label == label);

  SplitSums split(Map<String, num> sums) =>
      SplitSums(sums: sums, optionSet: 'movements');

  group('the choice it names, read from the latest version', () {
    test('in the number\'s own section', () async {
      final layout = SummaryLayout.of(await storeMovementForm(db,
          quantityProperties: {'summaryBy': 'transaction'}));

      final quantity = column(layout, movementQuantity);
      expect(quantity.failsSafe, isFalse);
      expect(quantity.splitBy, 'transaction');
      expect(quantity.splitOptionSet, 'movements');
      expect(quantity.splitField?.path, movementKind);
      expect(quantity.splitField?.label, 'Kind');
      expect(layout.fieldPaths, contains(movementKind));
    });

    test('in an enclosing section', () async {
      final layout = SummaryLayout.of(await storeMovementForm(db,
          countProperties: {'summaryBy': 'transaction'}));

      expect(column(layout, movementCount).splitField?.path, movementKind);
    });

    test('a name in two enclosing sections means the nearest', () async {
      await storeTestOptionSet(db, 'count-kinds', {'opening': 'Opening'});
      final layout =
          SummaryLayout.of(await storeMovementForm(db, countProperties: {
        'summaryBy': 'transaction'
      }, fields: {
        'ckd01': testField(
            'ckd01', 'transaction', 'SelectOne', 'main.counts', 'Count kind',
            optionSet: 'count-kinds', showInSummary: false),
      }));

      final count = column(layout, movementCount);
      expect(count.splitField?.path, 'main.counts.ckd01');
      expect(count.splitOptionSet, 'count-kinds');
      expect(column(layout, movementQuantity).splitField, isNull,
          reason: 'it declares nothing');
    });

    for (final (name, declared, fields) in [
      (
        'a choice inside a repeat',
        'item',
        const <String, Map<String, dynamic>>{}
      ),
      (
        'a field the form lacks',
        'shift',
        const <String, Map<String, dynamic>>{}
      ),
      (
        'a date-time, not a choice',
        'movedAt',
        const <String, Map<String, dynamic>>{}
      ),
      (
        'a choice of a section that does not enclose it',
        'kind',
        {
          'okd01': testField('okd01', 'kind', 'SelectOne', 'other', 'Kind',
              optionSet: 'movements', showInSummary: false),
        }
      ),
      (
        'a name that is not text',
        ['transaction'],
        const <String, Map<String, dynamic>>{}
      ),
    ]) {
      test('naming $name fails safe: held back, never ignored', () async {
        final layout = SummaryLayout.of(await storeMovementForm(db,
            quantityProperties: {'summaryBy': declared},
            fields: fields,
            sections: [testSection('other', order: 4)]));

        final quantity = column(layout, movementQuantity);
        expect(quantity.failsSafe, isTrue);
        expect(quantity.splitBy, isNull);
        expect(quantity.splitField, isNull);
        expect(layout.failSafe.map((v) => v.path), [movementQuantity]);
      });
    }
  });

  group('a quantity split by its movement kind', () {
    late FormTemplateModel form;

    setUp(() async {
      form = await storeMovementForm(db,
          quantityProperties: {'summaryBy': 'transaction'});
      for (final (id, day, kind, quantity) in [
        ('m1', 'd1', 'IN', 500),
        ('m2', 'd1', 'OUT', 120),
        ('m3', 'd2', 'OUT', 80),
        ('m4', 'd2', 'IN', 200),
        ('m5', 'd2', null, 9),
      ]) {
        await storeMovement(db, id,
            assignment: 'a-main', day: day, kind: kind, quantity: quantity);
      }
      await storeMovement(db, 'm6', assignment: 'a-main', day: 'd3');
    });

    test('each record adds its quantity to its own option, in the pass',
        () async {
      final source = await sourceOf(form);
      final facts = {for (final f in source.facts) f.id: f};

      expect(facts['m1']!.values[movementQuantity], split({'IN': 500}));
      expect(facts['m5']!.values[movementQuantity], split({'': 9}),
          reason: 'no kind: the no-option column');
      expect(facts['m6']!.values.containsKey(movementQuantity), isFalse);
      expect(facts.values.where((f) => f.lacksColumns), isEmpty);
    });

    test(
        'grouped by day, one column per option of every record; a filter '
        'never changes them', () async {
      final source = await sourceOf(form);
      final day = source.keyOf(movementDay)!;
      List<String> columns({List<SummaryKey> keys = const []}) => [
            for (final choice
                in source.splitChoices(movementQuantity, keys: keys))
              choice.id,
          ];

      expect(columns(), ['IN', 'OUT', '']);
      expect(columns(keys: [day]), ['IN', 'OUT', '']);
      final summary = source.build(groupBy: day);
      expect(line(summary, 'Day 1').values[movementQuantity],
          split({'IN': 500, 'OUT': 120}));
      expect(line(summary, 'Day 2').values[movementQuantity],
          split({'OUT': 80, 'IN': 200, '': 9}));
      expect(summary.totals.values[movementQuantity],
          split({'IN': 700, 'OUT': 200, '': 9}));
      expect(summary.heldBack, isEmpty);

      final outOnly = source.build(
          groupBy: day,
          filter: const SummaryFilter(keyValues: {movementKind: 'OUT'}));
      expect(outOnly.totals.values[movementQuantity], split({'OUT': 200}));
      expect(columns(keys: [day]), ['IN', 'OUT', ''],
          reason: 'the columns come from every record');
    });

    test(
        'a source reads a number\'s choices from its records once: asked '
        'again, whatever the keys, it gives the same choices back', () async {
      final source = await sourceOf(form);
      final first = source.splitChoices(movementQuantity);
      expect([for (final choice in first) choice.id], ['IN', 'OUT', '']);
      expect(source.splitChoices(movementQuantity), same(first));
      expect(
          source.splitChoices(movementQuantity,
              keys: [source.keyOf(movementDay)!]),
          same(first));
      expect(
          source.splitChoices(movementQuantity,
              keys: [source.keyOf(movementKind)!]),
          isEmpty,
          reason: 'grouped by its own choice: one column');
    });

    test(
        'grouped by its own kind: one column; each kind\'s line a sum, the '
        'totals held back across the kind', () async {
      final source = await sourceOf(form);
      final kind = source.keyOf(movementKind)!;

      expect(source.splitChoices(movementQuantity, keys: [kind]), isEmpty);
      final summary = source.build(groupBy: kind);
      expect(line(summary, 'In').values[movementQuantity], 700);
      expect(line(summary, 'Out').values[movementQuantity], 200);
      expect(
          summary.rows
              .singleWhere((row) => row.group.isNone)
              .values[movementQuantity],
          9);
      expect(summary.totals.values[movementQuantity], HeldBack({movementKind}));
      expect(summary.heldBack, {
        movementKind: {movementQuantity},
      });
    });
  });

  test(
      'with summaryNotAddedAcross too: by day each option sums, the totals '
      'hold back the counts across days; by kind, each kind\'s days are held '
      'back', () async {
    final form = await storeMovementForm(db, countProperties: {
      'summaryBy': 'transaction',
      'summaryNotAddedAcross': ['workday'],
    });
    for (final (id, day, kind, count) in [
      ('c1', 'd1', 'opening', 100),
      ('c2', 'd1', 'closing', 90),
      ('c3', 'd2', 'opening', 90),
      ('c4', 'd2', 'closing', 70),
    ]) {
      await storeMovement(db, id,
          assignment: 'a-main', day: day, kind: kind, count: count);
    }
    final source = await sourceOf(form);

    final byDay = source.build(groupBy: source.keyOf(movementDay)!);
    expect(line(byDay, 'Day 2').values[movementCount],
        split({'opening': 90, 'closing': 70}));
    expect(
        byDay.totals.values[movementCount],
        SplitSumsHeldBack(
            sums: const {},
            optionSet: 'movements',
            heldBack: {
              'opening': HeldBack({movementDay}),
              'closing': HeldBack({movementDay}),
            }));

    final byKind = source.build(groupBy: source.keyOf(movementKind)!);
    expect(
        line(byKind, 'Opening').values[movementCount], HeldBack({movementDay}));
    expect(byKind.totals.values[movementCount],
        HeldBack({movementKind, movementDay}));
    expect(byKind.heldBack, {
      movementKind: {movementCount},
      movementDay: {movementCount},
    });
  });

  group('older versions', () {
    test(
        'a record whose version holds the choice follows the latest '
        'declaration, with or without the property', () async {
      final latest = await storeMovementForm(db,
          version: 2, quantityProperties: {'summaryBy': 'transaction'});
      await storeMovementForm(db, version: 1);
      await storeMovement(db, 'old',
          assignment: 'a-main', version: 1, kind: 'IN', quantity: 40);
      final source = await sourceOf(latest);

      expect(source.facts.single.values[movementQuantity], split({'IN': 40}));
      expect(source.facts.single.lacksColumns, isFalse);
    });

    for (final (name, older) in [
      ('lacks the choice', const <String, Map<String, dynamic>>{}),
      (
        'holds it as another type',
        {
          'trx01': testField('trx01', 'transaction', 'Text', 'main', 'Kind'),
        }
      ),
    ]) {
      test(
          'a record whose version $name is not counted for that number, and '
          'counts as on an older version', () async {
        final latest = await storeMovementForm(db,
            version: 2, quantityProperties: {'summaryBy': 'transaction'});
        await storeMovementForm(db,
            version: 1,
            fields: older,
            without: older.isEmpty ? {'trx01'} : const {});
        await storeMovement(db, 'old',
            assignment: 'a-main', version: 1, kind: 'IN', quantity: 40);
        await storeMovement(db, 'new',
            assignment: 'a-main', version: 2, kind: 'IN', quantity: 5);
        final source = await sourceOf(latest);

        final old = source.facts.singleWhere((f) => f.id == 'old');
        expect(old.values.containsKey(movementQuantity), isFalse);
        expect(old.lacksColumns, isTrue);
        final totals = source.build(groupBy: SummaryKey.orgUnit).totals;
        expect(totals.records, 2);
        expect(totals.lacksColumns, 1);
        expect(totals.values[movementQuantity], split({'IN': 5}));
        expect(source.splitChoices(movementQuantity).map((c) => c.id), ['IN']);
      });
    }
  });
}
