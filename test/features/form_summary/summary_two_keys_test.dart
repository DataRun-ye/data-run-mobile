import 'package:datarunmobile/core/data_instance/form_data_aggregator.dart';
import 'package:datarunmobile/database/app_database.dart';
import 'package:datarunmobile/database/shared/form_template_model.dart';
import 'package:datarunmobile/database/shared/submission_status.dart';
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
import '../../support/summary_forms.dart';

/// The summary grouped by two keys (summary grouping design 3.2, test plan
/// items 8 and 13): level-1 groups, each a header line carrying its
/// subtotals over the group's records, and its level-2 lines in their
/// key's order.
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
    for (final (assignment, orgUnit, name, code) in [
      ('a-north', 'ou-north', 'North', '0412'),
      ('a-south', 'ou-south', 'South', '0413'),
      ('a-east', 'ou-east', 'East', '0415'),
    ]) {
      await storeTestAssignment(db,
          assignment: assignment,
          orgUnit: orgUnit,
          orgUnitName: name,
          orgUnitCode: code);
      await grantTestForm(db, householdForm, [assignment]);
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

  /// Each group as its header's label, then its lines' labels.
  List<String> shape(FormSummary summary) => [
        for (final group in summary.groups)
          [
            group.line.group.label,
            for (final line in group.lines) line.group.label,
          ].join(' > '),
      ];

  group('a household-like form by place, then by work day', () {
    late SummarySource source;
    late SummaryKey day;

    setUp(() async {
      await storeTestOptionSet(db, 'workDays',
          {'day-1': 'Day one', 'day-2': 'Day two', 'day-3': 'Day three'});
      final form = await storeHouseholdForm(db);
      for (final (id, assignment, workDay, state, population, ages) in [
        (
          'r1',
          'a-north',
          'day-2',
          InstanceSyncStatus.synced,
          [6, 7],
          ['1990-03-15', '2001-01-02']
        ),
        (
          'r2',
          'a-north',
          'day-1',
          InstanceSyncStatus.draft,
          [4],
          ['1970-06-01']
        ),
        (
          'r3',
          'a-north',
          'day-2',
          InstanceSyncStatus.synced,
          [3],
          ['1985-01-01']
        ),
        (
          'r4',
          'a-south',
          'day-3',
          InstanceSyncStatus.refused,
          [5, 5],
          ['2000-01-01', '1999-01-01']
        ),
      ]) {
        await storeTestRecord(db,
            id: id,
            formId: householdForm,
            assignment: assignment,
            state: state,
            createdDate: DateTime.utc(2026, 5, 1),
            data: householdRecord(workDay: workDay, households: [
              for (final (i, people) in population.indexed)
                household(
                    population: people,
                    nets: 2,
                    headAge: '${ages[i]}T00:00:00.000Z',
                    hasNet: i == 0),
            ]));
      }
      source = await sourceOf(form);
      day = source.keyOf('main.day01')!;
    });

    test(
        'level-1 groups in place order, each with its lines in day order; '
        'only lines that hold records; the form\'s empty place last, with no '
        'lines', () {
      final summary = source.build(groupBy: SummaryKey.orgUnit, thenBy: day);

      expect(shape(summary), [
        '0412 North > Day one > Day two',
        '0413 South > Day three',
        '0415 East',
      ]);
      expect(summary.groups.last.line.isEmpty, isTrue);
      expect(summary.rows.map((row) => row.group.label),
          ['0412 North', '0413 South', '0415 East'],
          reason: 'the level-1 lines');
      expect(summary.groupCount, 2);
      final north = summary.groups.first;
      expect(north.lines.map((line) => line.recordIds), [
        ['r2'],
        unorderedEquals(['r1', 'r3'])
      ]);
    });

    test(
        'each header line is every measure computed from its group\'s '
        'records: a sum is its lines\' sum, a range and a yes share the '
        'combination over its records', () {
      final summary = source.build(groupBy: SummaryKey.orgUnit, thenBy: day);
      final facts = {for (final f in source.facts) f.id: f};

      for (final group in [...summary.groups, null]) {
        final header = group?.line ?? summary.totals;
        if (header.isEmpty) continue;
        expect(header.records,
            group == null ? 4 : group.lines.fold(0, (n, l) => n + l.records));
        for (final column in source.layout.values) {
          expect(
              header.values[column.path],
              combineValues(column.kind, [
                for (final id in header.recordIds)
                  facts[id]!.values[column.path],
              ]),
              reason: '${header.group.label} ${column.label}');
        }
      }
      final north = summary.groups.first;
      expect(north.line.values['households.rows.pop01'], 20);
      expect(
          north.lines.map((l) => l.values['households.rows.pop01']), [4, 16]);
      expect(north.line.values['households.rows.age01'],
          const ValueRange<num>(min: 25, max: 55));
      expect(north.line.values['households.rows.yes01'],
          const TrueOfRows(trueRows: 3, rows: 4));
      expect(north.line.rows['households.rows'], 4);
      expect(north.line.notSent, 1);
      expect(summary.totals.values['households.rows.pop01'], 30);
    });

    test('a level 2 that is level 1\'s key is none', () {
      final summary =
          source.build(groupBy: SummaryKey.orgUnit, thenBy: SummaryKey.orgUnit);

      expect(summary.groups.every((g) => g.lines.isEmpty), isTrue);
    });

    test('one key: groups without lines, as before', () {
      final summary = source.build(groupBy: day);

      expect(shape(summary), [
        'Day one',
        'Day two',
        'Day three',
      ]);
    });

    test(
        'a search keeps the lines whose label or whose header\'s label '
        'matches; header and totals are then the kept lines\'', () {
      FormSummary search(String text) =>
          source.build(groupBy: SummaryKey.orgUnit, thenBy: day, search: text);

      final byLine = search('day two');
      expect(shape(byLine), [
        '0412 North > Day two',
      ]);
      expect(
          byLine.groups.single.line.recordIds, unorderedEquals(['r1', 'r3']));
      expect(byLine.groups.single.line.values['households.rows.pop01'], 16);
      expect(byLine.totals.recordIds, unorderedEquals(['r1', 'r3']));

      final byHeader = search('north');
      expect(shape(byHeader), [
        '0412 North > Day one > Day two',
      ]);
      expect(byHeader.totals.records, 3);

      final empty = search('east');
      expect(shape(empty), ['0415 East']);
      expect(empty.totals.records, 0);

      expect(search('zzz').groups, isEmpty);
    });

    test(
        'a sort orders the level-1 groups by their header line; the lines '
        'keep their key\'s order; the empty place stays last', () {
      final summary = source.build(groupBy: SummaryKey.orgUnit, thenBy: day);

      for (final ascending in [true, false]) {
        final sorted = sortSummaryGroups(
            summary.groups, SummaryColumn.value('households.rows.pop01'),
            ascending: ascending);
        expect(sorted.map((g) => g.line.group.label), [
          ...ascending
              ? ['0413 South', '0412 North']
              : ['0412 North', '0413 South'],
          '0415 East',
        ]);
        expect(
            sorted
                .singleWhere((g) => g.line.group.label == '0412 North')
                .lines
                .map((l) => l.group.label),
            ['Day one', 'Day two']);
      }
      expect(
          sortSummaryGroups(summary.groups, SummaryColumn.records,
                  ascending: false)
              .map((g) => g.line.group.label),
          ['0412 North', '0413 South', '0415 East']);
    });
  });

  test('a page holds whole level-1 groups; a page past the last is the last',
      () {
    final groups = [
      for (var g = 0; g < 7; g++)
        SummaryGroup(
          SummaryRow(group: GroupValue(id: '$g', label: '$g'), records: 2),
          [
            for (var l = 0; l < g; l++)
              SummaryRow(
                  group: GroupValue(id: '$g.$l', label: '$l'), records: 1),
          ],
        ),
    ];

    final second = summaryPage(groups, page: 1, perPage: 3);
    expect(second.pages, 3);
    expect(second.page, 1);
    expect(second.groups.map((g) => g.line.group.id), ['3', '4', '5']);
    expect(second.groups.last.lines, hasLength(5),
        reason: 'a group\'s lines are on its page');
    final past = summaryPage(groups, page: 9, perPage: 3);
    expect(past.page, 2);
    expect(past.groups.map((g) => g.line.group.id), ['6']);
    final none = summaryPage(const [], page: 0, perPage: 25);
    expect((none.pages, none.page), (1, 0));
    expect(none.groups, isEmpty);
  });

  group('a quantity split by its movement kind, the kind as a key', () {
    late SummarySource source;

    setUp(() async {
      await storeMovementOptions(db);
      final form = await storeMovementForm(db,
          quantityProperties: {'summaryBy': 'transaction'});
      for (final (id, assignment, workDay, kind, quantity) in [
        ('m1', 'a-north', 'd1', 'IN', 500),
        ('m2', 'a-north', 'd1', 'OUT', 120),
        ('m3', 'a-south', 'd1', 'OUT', 30),
        ('m4', 'a-north', 'd2', 'OUT', 80),
      ]) {
        await storeMovement(db, id,
            assignment: assignment,
            day: workDay,
            kind: kind,
            quantity: quantity);
      }
      source = await sourceOf(form);
    });

    test(
        'at level 2: each kind\'s line a sum; the header lines that span '
        'kinds and the totals held back across the kind', () {
      final summary = source.build(
          groupBy: source.keyOf(movementDay)!,
          thenBy: source.keyOf(movementKind));

      expect(
          source.splitChoices(movementQuantity, keys: [
            source.keyOf(movementDay)!,
            source.keyOf(movementKind)!,
          ]),
          isEmpty);
      final dayOne = summary.groups.first;
      expect(dayOne.line.values[movementQuantity], HeldBack({movementKind}));
      expect(
          dayOne.lines.map((l) => (l.group.label, l.values[movementQuantity])),
          [('In', 500), ('Out', 150)]);
      final dayTwo = summary.groups.last;
      expect(dayTwo.line.values[movementQuantity], 80,
          reason: 'one kind there: a sum');
      expect(summary.totals.values[movementQuantity], HeldBack({movementKind}));
      expect(summary.heldBack, {
        movementKind: {movementQuantity},
      });
    });

    test('at level 1: each kind\'s header a sum, its places summed', () {
      final summary = source.build(
          groupBy: source.keyOf(movementKind)!, thenBy: SummaryKey.orgUnit);

      final out =
          summary.groups.singleWhere((g) => g.line.group.label == 'Out');
      expect(out.line.values[movementQuantity], 230);
      expect(out.lines.map((l) => l.values[movementQuantity]), [200, 30]);
      expect(summary.totals.values[movementQuantity], HeldBack({movementKind}));
    });

    test('with neither key its choice: split columns at every line', () {
      final summary = source.build(
          groupBy: SummaryKey.orgUnit, thenBy: source.keyOf(movementDay));

      expect(
          summary.groups.first.line.values[movementQuantity],
          const SplitSums(
              sums: {'IN': 500, 'OUT': 200}, optionSet: 'movements'));
      expect(summary.groups.first.lines.last.values[movementQuantity],
          const SplitSums(sums: {'OUT': 80}, optionSet: 'movements'));
    });
  });
}
