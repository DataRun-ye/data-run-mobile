import 'package:datarunmobile/core/data_instance/form_data_aggregator.dart';
import 'package:datarunmobile/database/app_database.dart';
import 'package:datarunmobile/database/shared/form_template_model.dart';
import 'package:datarunmobile/database/shared/value_type.dart';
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

/// `summaryNotAddedAcross` on a number: the fields it is never added
/// across (summary grouping design 3.3, test plan items 4-6). A cell, a
/// subtotal or a total whose records hold more than one value of such a
/// field is held back; elsewhere it is a sum.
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
    for (final (assignment, orgUnit, name) in [
      ('a-main', 'ou-main', 'Main store'),
      ('a-branch', 'ou-branch', 'Branch store'),
    ]) {
      await storeTestAssignment(db,
          assignment: assignment, orgUnit: orgUnit, orgUnitName: name);
    }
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

  group('the declaration, read from the latest version', () {
    test(
        'names a field found from the number\'s own section outward: a '
        'count in a section of its own reaches the work day of the record',
        () async {
      final layout =
          SummaryLayout.of(await storeMovementForm(db, countProperties: {
        'summaryNotAddedAcross': ['workday'],
      }));

      final count = column(layout, movementCount);
      expect(count.failsSafe, isFalse);
      expect(count.notAddedAcross.map((f) => (f.path, f.type, f.label)),
          [(movementDay, ValueType.SelectOne, 'Work day')]);
      expect(layout.fieldPaths, contains(movementDay));
      expect(column(layout, movementQuantity).notAddedAcross, isEmpty,
          reason: 'only the number that declares it');
    });

    test(
        'a name in two enclosing sections means the nearest; a date-time '
        'and a field the summary does not show can be named', () async {
      final layout =
          SummaryLayout.of(await storeMovementForm(db, countProperties: {
        'summaryNotAddedAcross': ['workday', 'movedAt'],
      }, fields: {
        'cwd01': testField(
            'cwd01', 'workday', 'Date', 'main.counts', 'Count day',
            showInSummary: false),
      }));

      expect(
          column(layout, movementCount)
              .notAddedAcross
              .map((f) => (f.path, f.type)),
          [
            ('main.counts.cwd01', ValueType.Date),
            (movementAt, ValueType.DateTime),
          ]);
      expect(layout.fieldPaths, containsAll(['main.counts.cwd01', movementAt]),
          reason: 'the pass reads them');
    });

    test('a repeat\'s number may name a field of its record', () async {
      final layout =
          SummaryLayout.of(await storeMovementForm(db, lineProperties: {
        'summaryNotAddedAcross': ['workday'],
      }));

      expect(
          column(layout, movementLineQuantity)
              .notAddedAcross
              .map((f) => f.path),
          [movementDay]);
    });

    for (final (name, declared) in [
      ('a field the form lacks', ['shift']),
      ('a field of its row, inside the repeat', ['item']),
      ('a number', ['quantity']),
      ('a name that is not in a list', 'workday'),
      ('a list that holds a non-name', ['workday', 7]),
    ]) {
      test('naming $name fails safe: held back, never ignored', () async {
        final layout = SummaryLayout.of(await storeMovementForm(db,
            lineProperties: {'summaryNotAddedAcross': declared}));

        final number = column(layout, movementLineQuantity);
        expect(number.failsSafe, isTrue);
        expect(number.notAddedAcross, isEmpty);
        expect(layout.failSafe.map((v) => v.path), [movementLineQuantity]);
      });
    }

    test('an empty list declares nothing', () async {
      final layout = SummaryLayout.of(await storeMovementForm(db,
          countProperties: {'summaryNotAddedAcross': <String>[]}));

      expect(column(layout, movementCount).failsSafe, isFalse);
      expect(column(layout, movementCount).notAddedAcross, isEmpty);
      expect(layout.failSafe, isEmpty);
    });
  });

  group('a count not added across the work day', () {
    late FormTemplateModel form;

    setUp(() async {
      form = await storeMovementForm(db, countProperties: {
        'summaryNotAddedAcross': ['workday'],
      });
      // Two stores, two days each; a movement without a count adds
      // nothing and mixes nothing.
      for (final (id, assignment, day, count) in [
        ('m1', 'a-main', 'd1', 100),
        ('m2', 'a-branch', 'd1', 40),
        ('m3', 'a-main', 'd2', 90),
        ('m4', 'a-branch', 'd2', 35),
      ]) {
        await storeMovement(db, id,
            assignment: assignment, day: day, kind: 'closing', count: count);
      }
      await storeMovement(db, 'm5',
          assignment: 'a-main', day: 'd3', kind: 'IN', quantity: 500);
    });

    test(
        'each day adds both stores; a store over two days and the totals '
        'are held back, naming the work day', () async {
      final source = await sourceOf(form);
      final day = source.keyOf(movementDay)!;

      final byDay = source.build(groupBy: day);
      expect(line(byDay, 'Day 1').values[movementCount], 140);
      expect(line(byDay, 'Day 2').values[movementCount], 125);
      expect(line(byDay, 'Day 3').values[movementCount], isNull,
          reason: 'no count there: nothing to add up, nothing mixed');
      expect(byDay.totals.values[movementCount], HeldBack({movementDay}));
      expect(byDay.totals.values[movementQuantity], 500,
          reason: 'a number that declares nothing adds up as before');
      expect(byDay.heldBack, {
        movementDay: {movementCount},
      });

      final byPlace = source.build(groupBy: SummaryKey.orgUnit);
      for (final row in [...byPlace.rows, byPlace.totals]) {
        expect(row.values[movementCount], HeldBack({movementDay}),
            reason: row.group.label);
      }

      // Within one day: summed, at every line.
      final dayOne = source.build(
          groupBy: SummaryKey.orgUnit,
          filter: const SummaryFilter(keyValues: {movementDay: 'd1'}));
      expect(line(dayOne, 'Main store').values[movementCount], 100);
      expect(dayOne.totals.values[movementCount], 140);
      expect(dayOne.heldBack, isEmpty);
    });

    test('a held-back value sorts last, either way', () {
      const p = movementCount;
      final rows = [
        SummaryRow(
            group: const GroupValue(id: 'a', label: 'A'),
            records: 2,
            values: {
              p: HeldBack({movementDay})
            }),
        const SummaryRow(
            group: GroupValue(id: 'b', label: 'B'), records: 1, values: {p: 5}),
        const SummaryRow(
            group: GroupValue(id: 'c', label: 'C'), records: 1, values: {p: 9}),
      ];

      List<String> sorted(bool ascending) => [
            for (final row in sortSummaryRows(rows, SummaryColumn.value(p),
                ascending: ascending))
              row.group.id,
          ];
      expect(sorted(true), ['b', 'c', 'a']);
      expect(sorted(false), ['c', 'b', 'a']);
    });

    test('an empty value with a filled one is held back', () async {
      await storeMovement(db, 'm6',
          assignment: 'a-main', kind: 'closing', count: 10);
      final source = await sourceOf(form);

      final byDay = source.build(groupBy: source.keyOf(movementDay)!);
      expect(
          byDay.rows
              .singleWhere((row) => row.group.isNone)
              .values[movementCount],
          10,
          reason: 'records without a day, alone: summed');
      // The main store's day-1 count and its count without a day.
      final mixed = SummarySource(
          layout: source.layout,
          facts: [
            for (final facts in source.facts)
              if (facts.id == 'm1' || facts.id == 'm6') facts,
          ],
          labels: source.labels);
      expect(
          mixed.build(groupBy: SummaryKey.orgUnit).totals.values[movementCount],
          HeldBack({movementDay}));
    });
  });

  test(
      'date-times compare by their day: two on one day add up, two days '
      'are held back', () async {
    final form = await storeMovementForm(db, countProperties: {
      'summaryNotAddedAcross': ['movedAt'],
    });
    for (final (id, assignment, at, count) in [
      ('t1', 'a-main', '2026-12-21T08:00:00.000', 100),
      ('t2', 'a-branch', '2026-12-21T17:30:00.000', 40),
      ('t3', 'a-main', '2026-12-22T09:00:00.000', 90),
    ]) {
      await storeMovement(db, id,
          assignment: assignment, movedAt: at, count: count);
    }
    final source = await sourceOf(form);

    final byPlace = source.build(groupBy: SummaryKey.orgUnit);
    expect(line(byPlace, 'Branch store').values[movementCount], 40);
    expect(line(byPlace, 'Main store').values[movementCount],
        HeldBack({movementAt}));

    // The two records of 21 December, alone.
    final facts = source.facts.where((f) => f.id != 't3').toList();
    final sameDay = SummarySource(
        layout: source.layout, facts: facts, labels: source.labels);
    expect(
        sameDay.build(groupBy: SummaryKey.orgUnit).totals.values[movementCount],
        140);
  });

  test(
      'a split number is held back option by option: each option\'s '
      'records are compared apart', () async {
    final form = await storeMovementForm(db, lineProperties: {
      'summaryBy': 'item',
      'summaryNotAddedAcross': ['workday'],
    });
    await storeMovement(db, 'l1', assignment: 'a-main', day: 'd1', lines: [
      {'item': 'nets', 'lineQuantity': 10},
      {'item': 'tags', 'lineQuantity': 3},
    ]);
    await storeMovement(db, 'l2', assignment: 'a-main', day: 'd2', lines: [
      {'item': 'nets', 'lineQuantity': 5},
    ]);
    final source = await sourceOf(form);

    expect(source.splitChoices(movementLineQuantity).map((c) => c.id),
        ['nets', 'tags']);
    final summary = source.build(groupBy: SummaryKey.orgUnit);
    // Nets come from both days; tags from day 1 alone.
    final held = summary.totals.values[movementLineQuantity];
    expect(held, isA<SplitSumsHeldBack>());
    held as SplitSumsHeldBack;
    expect(held.sums, {'tags': 3});
    expect(held.heldBack, {
      'nets': HeldBack({movementDay}),
    });
    expect(summary.heldBack, {
      movementDay: {movementLineQuantity},
    });
    expect(
        sortSummaryRows(summary.rows,
                SummaryColumn.value(movementLineQuantity, choice: 'nets'),
                ascending: false)
            .single
            .group
            .label,
        'Main store');

    final byDay = source.build(groupBy: source.keyOf(movementDay)!);
    expect(line(byDay, 'Day 1').values[movementLineQuantity],
        const SplitSums(sums: {'nets': 10, 'tags': 3}, optionSet: 'items'),
        reason: 'nothing mixed: the same value as a split alone');
  });

  group('older versions', () {
    test(
        'a record whose version holds the fields follows the latest '
        'declaration, with or without the property', () async {
      final latest = await storeMovementForm(db, version: 2, countProperties: {
        'summaryNotAddedAcross': ['workday'],
      });
      await storeMovementForm(db, version: 1);
      await storeMovement(db, 'old',
          assignment: 'a-main', version: 1, day: 'd1', count: 100);
      await storeMovement(db, 'new',
          assignment: 'a-main', version: 2, day: 'd2', count: 90);
      final source = await sourceOf(latest);

      expect(source.facts.map((f) => f.lacksColumns), [false, false]);
      expect(
          source
              .build(groupBy: SummaryKey.orgUnit)
              .totals
              .values[movementCount],
          HeldBack({movementDay}));
      expect(
          source
              .build(groupBy: source.keyOf(movementDay)!)
              .rows
              .map((row) => row.values[movementCount]),
          [100, 90]);
    });

    for (final (name, older) in [
      ('lacks the named field', const <String, Map<String, dynamic>>{}),
      (
        'holds it as another type',
        {
          'wday1': testField('wday1', 'workday', 'Text', 'main', 'Work day'),
        }
      ),
    ]) {
      test(
          'a record whose version $name is not counted for that number: it '
          'adds to no cell, counts as a record and as on an older version',
          () async {
        final latest =
            await storeMovementForm(db, version: 2, countProperties: {
          'summaryNotAddedAcross': ['workday'],
        });
        await storeMovementForm(db,
            version: 1,
            fields: older,
            without: older.isEmpty ? {'wday1'} : const {});
        await storeMovement(db, 'old',
            assignment: 'a-main',
            version: 1,
            day: 'd1',
            quantity: 7,
            count: 100);
        await storeMovement(db, 'new',
            assignment: 'a-main', version: 2, day: 'd1', count: 90);
        final source = await sourceOf(latest);

        final old = source.facts.singleWhere((f) => f.id == 'old');
        expect(old.lacksColumns, isTrue);
        expect(old.values.containsKey(movementCount), isFalse);
        expect(old.values[movementQuantity], 7,
            reason: 'its other numbers count');
        final summary = source.build(groupBy: SummaryKey.orgUnit);
        expect(summary.totals.records, 2);
        expect(summary.totals.recordIds, unorderedEquals(['old', 'new']));
        expect(summary.totals.lacksColumns, 1);
        expect(summary.totals.values[movementCount], 90);
      });
    }
  });

  test(
      'a declaration that fails safe holds the number back in every line '
      'that holds a value, the totals too; no split, and no field named',
      () async {
    final form = await storeMovementForm(db, lineProperties: {
      'summaryBy': 'item',
      'summaryNotAddedAcross': ['shift'],
    });
    await storeMovement(db, 'f1', assignment: 'a-main', day: 'd1', lines: [
      {'item': 'nets', 'lineQuantity': 10},
    ]);
    await storeMovement(db, 'f2', assignment: 'a-branch', day: 'd1');
    final source = await sourceOf(form);

    expect(
        source.layout.values
            .singleWhere((v) => v.path == movementLineQuantity)
            .splitBy,
        isNull);
    expect(source.splitChoices(movementLineQuantity), isEmpty);
    final summary = source.build(groupBy: SummaryKey.orgUnit);
    expect(line(summary, 'Main store').values[movementLineQuantity],
        HeldBack.failSafe);
    expect(summary.totals.values[movementLineQuantity], HeldBack.failSafe);
    expect(line(summary, 'Branch store').values[movementLineQuantity], isNull,
        reason: 'no value to add up there');
    expect(summary.heldBack, isEmpty,
        reason: 'the incomplete setting has its own notice');
  });

  test('the pass runs on another isolate with the same declared values',
      () async {
    final form = await storeMovementForm(db, countProperties: {
      'summaryNotAddedAcross': ['workday', 'movedAt'],
    });
    await storeMovement(db, 'i1',
        assignment: 'a-main',
        day: 'd1',
        movedAt: '2026-12-21T08:00:00.000',
        count: 3);
    final input = await readSummaryInput(db,
        activityId: testActivity,
        formId: form.id,
        layout: SummaryLayout.of(form));

    final there = await runSummaryPass(input);
    expect(there.single.values[movementCount],
        summaryPass(input).single.values[movementCount]);
    expect(there.single.values[movementCount], isA<NotAddedAcrossSum>());
  });
}
