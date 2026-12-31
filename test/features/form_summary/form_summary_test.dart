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
import 'package:drift/drift.dart' show Value;
import 'package:drift/native.dart';
import 'package:fast_immutable_collections/fast_immutable_collections.dart';
import 'package:flutter/widgets.dart' show Locale;
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../support/records_harness.dart';
import '../../support/summary_forms.dart';

/// A form's summary: one row per group of records, the groups and filters
/// taken from the form's own metadata, and a totals row. Three form shapes.
///
/// Every form, village, team and value here is invented.
void main() {
  late AppDatabase db;

  setUp(() async {
    await appLocator.reset();
    SharedPreferences.setMockInitialValues({});
    db = AppDatabase(executor: NativeDatabase.memory(), userId: 'test-user');
    await registerRecordsServices(db);
    await S.load(const Locale('en'));
    // The user's own team holds North, South and East; another team (one he
    // manages) holds West.
    await storeTestTeam(db, 'team-own', code: '7');
    for (final (assignment, orgUnit, name, code, team) in [
      ('a-north', 'ou-north', 'North', '0412', 'team-own'),
      ('a-south', 'ou-south', 'South', '0413', 'team-own'),
      ('a-east', 'ou-east', 'East', '0415', 'team-own'),
      ('a-west', 'ou-west', 'West', '0420', 'team-other'),
    ]) {
      await storeTestAssignment(db,
          assignment: assignment,
          orgUnit: orgUnit,
          orgUnitName: name,
          orgUnitCode: code,
          team: team);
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

  SummaryRow rowOf(FormSummary summary, String label) =>
      summary.rows.singleWhere((row) => row.group.label == label);

  /// Grants [form] on [assignment]: to add, unless only [view].
  Future<void> grant(String assignment, String form, {bool view = false}) =>
      db.into(db.assignmentForms).insert(AssignmentFormsCompanion.insert(
            assignment: assignment,
            form: form,
            canAddSubmissions: Value(!view),
          ));

  test(
      'a form\'s places are where a new record of it can be made: one each, '
      'enabled assignments only, read without the records', () async {
    await storeHouseholdForm(db);
    // A second assignment to North, and a disabled one to a fifth village.
    await storeTestAssignment(db,
        assignment: 'a-north-2',
        orgUnit: 'ou-north',
        orgUnitName: 'North',
        orgUnitCode: '0412',
        team: 'team-own');
    await storeTestAssignment(db,
        assignment: 'a-closed',
        orgUnit: 'ou-closed',
        orgUnitName: 'Closed',
        team: 'team-own',
        disabled: true);
    // An assignment whose village is not on the phone keeps its id.
    await db.into(db.assignments).insert(AssignmentsCompanion.insert(
          id: 'a-unknown',
          activity: testActivity,
          team: 'team-own',
          orgUnit: 'ou-unknown',
          disabled: const Value(false),
        ));
    for (final assignment in [
      'a-north',
      'a-north-2',
      'a-south',
      'a-east',
      'a-closed',
      'a-unknown',
    ]) {
      await grant(assignment, householdForm);
    }

    final places = await readFormPlaces(db,
        activityId: testActivity, formId: householdForm);

    expect(places.keys,
        unorderedEquals(['ou-north', 'ou-south', 'ou-east', 'ou-unknown']),
        reason: 'not West, whose grant does not hold the form, nor the '
            'disabled one');
    expect(places['ou-north']!.orgUnitLabel, '0412 North');
    expect(places['ou-north']!.orgUnitCode, '0412');
    expect(places['ou-unknown']!.orgUnitLabel, 'ou-unknown');
  });

  test(
      'form A on the villages, form B on the store only: each form\'s summary '
      'shows its own places, B\'s none of the villages', () async {
    final villagesForm = await storeHouseholdForm(db);
    final storeForm = await storeWarehouseForm(db);
    await storeTestAssignment(db,
        assignment: 'a-store',
        orgUnit: 'ou-store',
        orgUnitName: 'Store',
        orgUnitCode: '0900',
        team: 'team-own');
    for (final assignment in ['a-north', 'a-south', 'a-east']) {
      await grant(assignment, householdForm);
    }
    await grant('a-store', warehouseForm);

    List<String> emptyRows(FormSummary summary) => [
          for (final row in summary.rows)
            if (row.isEmpty) row.group.label,
        ];
    final a = (await sourceOf(villagesForm)).build(groupBy: SummaryKey.orgUnit);
    expect(emptyRows(a),
        unorderedEquals(['0412 North', '0413 South', '0415 East']));
    final b = (await sourceOf(storeForm)).build(groupBy: SummaryKey.orgUnit);
    expect(emptyRows(b), ['0900 Store']);
  });

  test(
      'a supervisor: a managed team\'s place where the add rule offers the '
      'form is a row of the form\'s work; one granted only to view is not',
      () async {
    final form = await storeHouseholdForm(db);
    await db.into(db.managedTeams).insert(ManagedTeamsCompanion.insert(
          id: 'managed-row-1',
          uid: const Value('team-managed'),
          code: const Value('12'),
          activity: testActivity,
          managedBy: 'team-own',
        ));
    for (final (assignment, place, name, code) in [
      ('a-managed', 'ou-managed', 'Managed', '0500'),
      ('a-managed-view', 'ou-managed-view', 'Viewed', '0501'),
    ]) {
      await storeTestAssignment(db,
          assignment: assignment,
          orgUnit: place,
          orgUnitName: name,
          orgUnitCode: code,
          team: 'team-managed');
    }
    await grant('a-north', householdForm);
    await grant('a-managed', householdForm);
    await grant('a-managed-view', householdForm, view: true);

    final summary = (await sourceOf(form)).build(groupBy: SummaryKey.orgUnit);
    expect([for (final row in summary.rows) row.group.label],
        unorderedEquals(['0412 North', '0500 Managed']));
  });

  group('a household-like form', () {
    late FormTemplateModel form;

    setUp(() async {
      await storeTestOptionSet(db, 'workDays', {
        'day-1': 'Day one',
        'day-2': 'Day two',
        'day-3': 'Day three',
      });
      form = await storeHouseholdForm(db);
      // The own team may add the form in its three villages; West's team
      // was granted none.
      for (final assignment in ['a-north', 'a-south', 'a-east']) {
        await grant(assignment, householdForm);
      }
      Future<void> record(String id, String assignment, String day,
              InstanceSyncStatus state, List<int> population,
              {int dayOfMonth = 1}) =>
          storeTestRecord(db,
              id: id,
              formId: householdForm,
              assignment: assignment,
              state: state,
              createdDate: DateTime.utc(2026, 5, dayOfMonth, 9),
              data: householdRecord(workDay: day, status: 'DONE', households: [
                for (final people in population)
                  household(population: people, nets: 2, weight: 0.1),
              ]));
      await record('r1', 'a-north', 'day-1', InstanceSyncStatus.synced, [6, 7]);
      await record('r2', 'a-north', 'day-2', InstanceSyncStatus.draft, [4],
          dayOfMonth: 2);
      await record(
          'r3', 'a-south', 'day-1', InstanceSyncStatus.refused, [5, 5, 5]);
      await record('r4', 'a-south', 'day-1', InstanceSyncStatus.finalized, [2]);
    });

    test(
        'offers the village, the entry day and the marked record fields as '
        'groups; the team only when the records span teams', () async {
      final source = await sourceOf(form);

      expect(source.keys.map((key) => key.id),
          ['orgUnit', 'entryDay', 'main.day01', 'main.sts01']);
      expect(source.keys[2].label, 'Work day');
      expect(source.keys[3].label, 'Status');

      await storeTestRecord(db,
          id: 'r5',
          formId: householdForm,
          assignment: 'a-west',
          data: householdRecord(households: [household()]));
      expect((await sourceOf(form)).keys.map((key) => key.id),
          ['orgUnit', 'team', 'entryDay', 'main.day01', 'main.sts01']);
    });

    test(
        'by village: each row adds up its records; drafts count; the '
        'form\'s village without records shows empty', () async {
      final source = await sourceOf(form);
      final summary = source.build(groupBy: source.keys.first);

      expect(summary.rows.map((row) => row.group.label),
          ['0412 North', '0413 South', '0415 East']);
      final north = rowOf(summary, '0412 North');
      expect(north.records, 2);
      expect(north.recordIds, unorderedEquals(['r1', 'r2']));
      expect(north.notSent, 1, reason: 'the draft');
      expect(north.refused, 0);
      expect(north.rows['households.rows'], 3);
      expect(north.values['households.rows.pop01'], 17);
      expect(north.values['households.rows.kg01'], 0.3);
      // No household answered: each still counts as a row, none as yes.
      expect(north.values['households.rows.yes01'],
          const TrueOfRows(trueRows: 0, rows: 3));

      final south = rowOf(summary, '0413 South');
      expect(south.records, 2);
      expect(south.notSent, 1, reason: 'the final one, not yet sent');
      expect(south.refused, 1);
      expect(south.values['households.rows.pop01'], 17);
      expect(south.values['households.rows.kg01'], 0.4);

      final east = rowOf(summary, '0415 East');
      expect(east.records, 0);
      expect(east.isEmpty, isTrue);
      // West belongs to another team: never shown as an empty village.
      expect(summary.rows.where((row) => row.group.label.contains('West')),
          isEmpty);

      expect(summary.totals.records, 4);
      expect(summary.totals.notSent, 2);
      expect(summary.totals.refused, 1);
      expect(summary.totals.rows['households.rows'], 7);
      expect(summary.totals.values['households.rows.pop01'], 34);
      expect(summary.totals.values['households.rows.net01'], 14);
      expect(summary.totals.values['households.rows.kg01'], 0.7);
      expect(summary.groupCount, 2, reason: 'groups that hold records');
    });

    test(
        'a filter on a village shows that village only, empty or not; a '
        'filter on a team shows no empty village', () async {
      final source = await sourceOf(form);
      List<String> labels(Map<String, String> keyValues) => source
          .build(
              groupBy: source.keys.first,
              filter: SummaryFilter(keyValues: keyValues))
          .rows
          .map((row) => row.group.label)
          .toList();

      expect(labels({'orgUnit': 'ou-north'}), ['0412 North']);
      // East holds no record: its own empty row, alone.
      expect(labels({'orgUnit': 'ou-east'}), ['0415 East']);
      expect(labels({'team': 'team-own'}), ['0412 North', '0413 South']);
    });

    test(
        'a search keeps the rows whose label or code holds it, and the '
        'totals add up those rows only', () async {
      final source = await sourceOf(form);
      FormSummary search(String text, {SummaryKey? by}) =>
          source.build(groupBy: by ?? source.keys.first, search: text);

      final north = search('nor');
      expect(north.rows.map((row) => row.group.label), ['0412 North']);
      expect(north.totals.records, 2);
      expect(north.totals.recordIds, unorderedEquals(['r1', 'r2']));
      expect(north.totals.values['households.rows.pop01'], 17);
      expect(north.groupCount, 1);

      // By code; every word, in any order, spelling folded.
      expect(search('0413').rows.map((row) => row.group.label), ['0413 South']);
      expect(search('south 0413').rows.map((row) => row.group.label),
          ['0413 South']);
      // A form's empty village is kept or left out the same way.
      final east = search('east');
      expect(east.rows.map((row) => row.group.label), ['0415 East']);
      expect(east.totals.records, 0);
      // Grouped by the work day: its options' labels and codes.
      final byDay = source.keyOf('main.day01')!;
      expect(search('day one', by: byDay).rows.map((r) => r.group.label),
          ['Day one']);
      expect(search('day-2', by: byDay).rows.map((r) => r.group.label),
          ['Day two']);
      // Nothing matches: no rows, totals of nothing.
      expect(search('zzz').rows, isEmpty);
      expect(search('zzz').totals.records, 0);
      // No search: every row and record.
      expect(search('  ').totals.records, 4);
    });

    test(
        'a day\'s filter with grouping by village gives the paper daily '
        'sheet', () async {
      final source = await sourceOf(form);
      final day = source.keys.singleWhere((key) => key.id == 'main.day01');

      expect(source.valuesOf(day).map((value) => (value.label, value.records)),
          [('Day one', 3), ('Day two', 1)],
          reason: 'in the option set\'s order, with their record counts');

      final summary = source.build(
        groupBy: source.keys.first,
        filter: SummaryFilter(keyValues: {day.id: 'day-1'}),
      );

      expect(rowOf(summary, '0412 North').recordIds, ['r1']);
      expect(rowOf(summary, '0413 South').recordIds,
          unorderedEquals(['r3', 'r4']));
      expect(rowOf(summary, '0415 East').isEmpty, isTrue);
      expect(summary.totals.records, 3);
      expect(summary.totals.values['households.rows.pop01'], 30);
    });

    test('grouped by the work day, rows follow the option set', () async {
      final source = await sourceOf(form);
      final day = source.keys.singleWhere((key) => key.id == 'main.day01');

      final summary = source.build(groupBy: day);

      expect(summary.rows.map((row) => row.group.label), ['Day one', 'Day two'],
          reason: 'no empty rows for a key other than the village');
      expect(rowOf(summary, 'Day one').recordIds,
          unorderedEquals(['r1', 'r3', 'r4']));
      expect(rowOf(summary, 'Day one').assignments,
          unorderedEquals(['a-north', 'a-south']));
    });

    test('filters by any combination of states; none chosen keeps all',
        () async {
      final source = await sourceOf(form);
      Iterable<String> ids(Set<InstanceSyncStatus> states) => source
          .build(
              groupBy: source.keys.first,
              filter: SummaryFilter(states: states.lock))
          .rows
          .expand((row) => row.recordIds);

      expect(ids({}), unorderedEquals(['r1', 'r2', 'r3', 'r4']));
      // Everything but drafts.
      expect(
          ids(InstanceSyncStatus.values.toSet()
            ..remove(InstanceSyncStatus.draft)),
          unorderedEquals(['r1', 'r3', 'r4']));
      expect(ids({InstanceSyncStatus.draft, InstanceSyncStatus.refused}),
          unorderedEquals(['r2', 'r3']));
      expect(ids({InstanceSyncStatus.synced}), ['r1']);
      expect(ids({InstanceSyncStatus.uploading}), isEmpty);
    });

    test('the totals of a combination of states count only those records',
        () async {
      final source = await sourceOf(form);
      final summary = source.build(
        groupBy: source.keys.first,
        filter: SummaryFilter(
            states:
                {InstanceSyncStatus.synced, InstanceSyncStatus.refused}.lock),
      );

      expect(summary.totals.records, 2);
      expect(summary.totals.states, {
        InstanceSyncStatus.synced: 1,
        InstanceSyncStatus.refused: 1,
      });
      expect(summary.totals.rows[householdRows], 5);
    });

    test(
        'places with records come before the form\'s empty places, for '
        'every column and either way', () {
      const north = GroupValue(id: 'ou-north', label: '0412 North');
      const south = GroupValue(id: 'ou-south', label: '0413 South');
      const east = GroupValue(id: 'ou-east', label: '0415 East');
      const west = GroupValue(id: 'ou-west', label: '0418 West');
      final rows = [
        const SummaryRow(group: north),
        const SummaryRow(group: south, records: 2, notSent: 2, rows: {'p': 3}),
        const SummaryRow(group: east),
        const SummaryRow(group: west, records: 1, refused: 1),
      ];
      for (final column in [
        SummaryColumn.group,
        SummaryColumn.records,
        SummaryColumn.notSent,
        SummaryColumn.refused,
        SummaryColumn.rows('p'),
      ]) {
        for (final ascending in [true, false]) {
          final sorted = [
            for (final row
                in sortSummaryRows(rows, column, ascending: ascending))
              row.group.id,
          ];
          expect(sorted.take(2), unorderedEquals(['ou-south', 'ou-west']),
              reason: '$column ascending $ascending: $sorted');
          expect(sorted.skip(2), unorderedEquals(['ou-north', 'ou-east']),
              reason: '$column ascending $ascending: $sorted');
        }
      }
      expect(
          sortSummaryRows(rows, SummaryColumn.group, ascending: true)
              .map((row) => row.group.id),
          ['ou-south', 'ou-west', 'ou-north', 'ou-east'],
          reason: 'each part by its label');
    });

    test('sorts by any column, and back', () async {
      final source = await sourceOf(form);
      final summary = source.build(groupBy: source.keys.first);
      final population = SummaryColumn.value(source.layout.values.first.path);

      expect(
          sortSummaryRows(summary.rows, population, ascending: false)
              .map((row) => row.group.label),
          ['0412 North', '0413 South', '0415 East']);
      expect(
          sortSummaryRows(summary.rows, SummaryColumn.refused, ascending: false)
              .first
              .group
              .label,
          '0413 South');
      expect(
          sortSummaryRows(summary.rows, SummaryColumn.group, ascending: false)
              .map((row) => row.group.label),
          ['0413 South', '0412 North', '0415 East'],
          reason: 'East, the form\'s place without a record, after them');
    });
  });

  test(
      'a warehouse-like form: by voucher date, lines counted, quantities '
      'added up', () async {
    await storeTestOptionSet(db, 'items', {'nets': 'Nets', 'tags': 'Tags'});
    final form = await storeWarehouseForm(db);
    await storeTestRecord(db,
        id: 'w1',
        formId: warehouseForm,
        assignment: 'a-north',
        data: warehouseRecord(voucherDate: '2026-05-03', lines: [
          {'category': 'nets', 'quantity': 100, 'expiry': '2029-01-01'},
          {'category': 'tags', 'quantity': 20, 'expiry': '2027-06-30'},
        ]));
    await storeTestRecord(db,
        id: 'w2',
        formId: warehouseForm,
        assignment: 'a-north',
        data: warehouseRecord(voucherDate: '2026-05-04', lines: [
          {'category': 'nets', 'quantity': 50},
        ]));

    final source = await sourceOf(form);
    expect(source.keys.map((key) => key.id),
        ['orgUnit', 'entryDay', 'invoice.vdt01']);
    final summary = source.build(groupBy: source.keys.last);

    expect(summary.rows.map((row) => row.group.label),
        ['2026-05-03', '2026-05-04']);
    final first = rowOf(summary, '2026-05-03');
    expect(first.rows['invoice.lines'], 2);
    expect(first.values['invoice.lines.qty01'], 120);
    expect(
        first.values['invoice.lines.exp01'],
        ValueRange<DateTime>(
            min: DateTime.parse('2027-06-30'),
            max: DateTime.parse('2029-01-01')));
    expect(summary.totals.values['invoice.lines.qty01'], 170);
  });

  test(
      'a warehouse-like form whose quantity is split by item: one column '
      'per item, never added across items', () async {
    await storeTestOptionSet(db, 'items', {'nets': 'Nets', 'tags': 'Tags'});
    final form = await storeWarehouseForm(db,
        quantityProperties: {'summaryBy': 'category'});
    await storeTestRecord(db,
        id: 'w1',
        formId: warehouseForm,
        assignment: 'a-north',
        data: warehouseRecord(voucherDate: '2026-05-03', lines: [
          {'category': 'tags', 'quantity': 20},
          {'category': 'nets', 'quantity': 100},
        ]));
    await storeTestRecord(db,
        id: 'w2',
        formId: warehouseForm,
        assignment: 'a-north',
        data: warehouseRecord(voucherDate: '2026-05-04', lines: [
          {'category': 'nets', 'quantity': 50},
        ]));

    final source = await sourceOf(form);
    const quantity = '$warehouseLines.qty01';
    expect(source.layout.values.singleWhere((v) => v.path == quantity).splitBy,
        'category');
    expect(source.splitChoices(quantity).map((c) => (c.id, c.label)),
        [('nets', 'Nets'), ('tags', 'Tags')],
        reason: 'in the option set\'s order');

    final summary = source.build(
        groupBy: source.keys.singleWhere((k) => k.id == 'invoice.vdt01'));
    expect(rowOf(summary, '2026-05-03').values[quantity],
        const SplitSums(sums: {'nets': 100, 'tags': 20}, optionSet: 'items'));
    expect(rowOf(summary, '2026-05-04').values[quantity],
        const SplitSums(sums: {'nets': 50}, optionSet: 'items'));
    expect(summary.totals.values[quantity],
        const SplitSums(sums: {'nets': 150, 'tags': 20}, optionSet: 'items'));

    expect(
        sortSummaryRows(
                summary.rows, SummaryColumn.value(quantity, choice: 'tags'),
                ascending: false)
            .map((row) => row.group.label),
        ['2026-05-03', '2026-05-04']);
  });

  group('a voucher number marked in the summary', () {
    const voucherNumber = 'invoice.vno01';

    Future<SummarySource> withRecords(
        Map<String, dynamic>? voucherNumberProperties) async {
      final form = await storeWarehouseForm(db,
          withVoucherNumber: true,
          voucherNumberProperties: voucherNumberProperties);
      for (final (id, number, day) in [
        ('w1', 120045, '2026-05-03'),
        ('w2', 120046, '2026-05-03'),
      ]) {
        await storeTestRecord(db,
            id: id,
            formId: warehouseForm,
            assignment: 'a-north',
            data: warehouseRecord(
                voucherDate: day,
                voucherNumber: number,
                lines: [
                  {'category': 'nets', 'quantity': 10},
                ]));
      }
      return sourceOf(form);
    }

    test('with aggregation none, is never added up in a row or the totals',
        () async {
      final source = await withRecords({'aggregation': 'none'});

      expect(source.layout.values.map((value) => value.path),
          isNot(contains(voucherNumber)));
      final summary = source.build(groupBy: SummaryKey.orgUnit);
      expect(
          rowOf(summary, '0412 North').values, isNot(contains(voucherNumber)));
      expect(summary.totals.values, isNot(contains(voucherNumber)));
      expect(rowOf(summary, '0412 North').values['invoice.lines.qty01'], 20,
          reason: 'the quantities still add up');
    });

    test('without it, is added up as any number, as before', () async {
      final source = await withRecords(null);

      final summary = source.build(groupBy: SummaryKey.orgUnit);
      expect(summary.totals.values[voucherNumber], 240091);
    });
  });

  test('a form without repeats: by outcome, yes records out of records',
      () async {
    await storeTestOptionSet(
        db, 'outcomes', {'met': 'Met', 'absent': 'Absent'});
    final form = await storeVisitForm(db);
    Future<void> visit(String id, String outcome, bool reached, int people) =>
        storeTestRecord(db,
            id: id,
            formId: visitForm,
            assignment: 'a-south',
            data: visitRecord(
                visitDay: '2026-05-0${people % 3 + 1}',
                outcome: outcome,
                reached: reached,
                people: people));
    await visit('v1', 'met', true, 4);
    await visit('v2', 'met', false, 2);
    await visit('v3', 'absent', false, 0);

    final source = await sourceOf(form);
    expect(source.keys.map((key) => key.id),
        ['orgUnit', 'entryDay', 'main.vday1', 'main.out01', 'main.rch01']);
    final summary = source.build(
        groupBy: source.keys.singleWhere((key) => key.id == 'main.out01'));

    expect(summary.rows.map((row) => row.group.label), ['Met', 'Absent']);
    expect(rowOf(summary, 'Met').values['main.rch01'],
        const TrueOfRows(trueRows: 1, rows: 2));
    expect(rowOf(summary, 'Met').values['main.ppl01'], 6);
    expect(summary.totals.values['main.rch01'],
        const TrueOfRows(trueRows: 1, rows: 3));
    expect(summary.totals.rows, isEmpty);

    final byReached = source.build(
        groupBy: source.keys.singleWhere((key) => key.id == 'main.rch01'));
    expect(byReached.rows.map((row) => (row.group.label, row.records)),
        [('Yes', 1), ('No', 2)]);
  });

  group('teams, whatever order they are stored in', () {
    /// Teams 70, 8 and 10 beside the user's own 7, each on a village of
    /// its own with one record of [form] there.
    Future<void> storeTeams(String form, Map<String, dynamic> data) async {
      for (final (team, code) in [
        ('team-70', '70'),
        ('team-8', '8'),
        ('team-10', '10'),
      ]) {
        await storeTestTeam(db, team, code: code);
        await storeTestAssignment(db,
            assignment: 'a-$team', orgUnit: 'ou-$team', team: team);
      }
      for (final assignment in ['a-team-70', 'a-team-8', 'a-team-10']) {
        await storeTestRecord(db,
            id: 'r-$assignment',
            formId: form,
            assignment: assignment,
            data: data);
      }
      await storeTestRecord(db,
          id: 'r-north', formId: form, assignment: 'a-north', data: data);
    }

    for (final locale in const [Locale('ar'), Locale('en')]) {
      test(
          '${locale.languageCode}: grouped by team, the teams come in their '
          'codes\' order (7, 8, 10, 70), in the rows and in the filter\'s '
          'values', () async {
        final form = await storeHouseholdForm(db);
        await storeTeams(householdForm,
            householdRecord(households: [household(population: 3)]));
        await S.load(locale);

        final source = await sourceOf(form);
        final summary = source.build(groupBy: SummaryKey.team);

        const order = ['team-own', 'team-8', 'team-10', 'team-70'];
        expect(summary.rows.map((row) => row.group.id), order);
        expect(
            source.valuesOf(SummaryKey.team).map((value) => value.id), order);
        // The labels hold the code alone; the row names the team as a
        // screen does.
        expect(source.labels.places['a-team-8']!.teamCode, '8');
        expect(
            summary.rows.map((row) => row.group.label),
            locale.languageCode == 'ar'
                ? [
                    'الفريق \u20667\u2069',
                    'الفريق \u20668\u2069',
                    'الفريق \u206610\u2069',
                    'الفريق \u206670\u2069',
                  ]
                : ['Team 7', 'Team 8', 'Team 10', 'Team 70']);
        // Found by its words typed together, as a search folds them: the
        // marks around the code in the shown label are no letters.
        final word = locale.languageCode == 'ar' ? 'فريق8' : 'team8';
        expect(
            source
                .build(groupBy: SummaryKey.team, search: word)
                .rows
                .map((row) => row.group.id),
            ['team-8']);
      });

      test(
          '${locale.languageCode}: grouped by a Team field, its teams come '
          'in their codes\' order (7, 8, 10, 70); a team not on the phone '
          'last', () async {
        // Teams the user's own team manages, as a Team field offers them.
        for (final (team, code) in [
          ('field-70', '70'),
          ('field-8', '8'),
          ('field-10', '10'),
          ('field-7', '7'),
        ]) {
          await db.into(db.managedTeams).insert(ManagedTeamsCompanion.insert(
                id: team,
                code: Value(code),
                activity: testActivity,
                managedBy: 'team-own',
              ));
        }
        final form =
            await storeTestForm(db, 'form-team', label: 'Handover', sections: [
          testSection('main')
        ], fields: [
          testField('tm01', 'receiver', 'Team', 'main', 'Receiving team'),
        ]);
        for (final (id, receiver) in [
          ('h1', 'field-70'),
          ('h2', 'field-gone'),
          ('h3', 'field-8'),
          ('h4', 'field-10'),
          ('h5', 'field-7'),
        ]) {
          await storeTestRecord(db,
              id: id,
              formId: form.id,
              assignment: 'a-north',
              data: {
                'main': {'receiver': receiver}
              });
        }
        await S.load(locale);

        final source = await sourceOf(form);
        final summary = source.build(
            groupBy: source.keys.singleWhere((key) => key.id == 'main.tm01'));

        expect(summary.rows.map((row) => row.group.id),
            ['field-7', 'field-8', 'field-10', 'field-70', 'field-gone']);
        // The labels hold the code alone; a team not on the phone is
        // named by the value the record keeps.
        expect(source.labels.teamCodes['field-8'], '8');
        expect(summary.rows.last.group.label, 'field-gone');
      });
    }
  });

  test('an unreadable record counts as a record and adds nothing', () async {
    final form = await storeHouseholdForm(db);
    await storeTestRecord(db,
        id: 'good',
        formId: householdForm,
        assignment: 'a-north',
        data: householdRecord(households: [household(population: 3)]));
    await storeTestRecord(db,
        id: 'bad',
        formId: householdForm,
        assignment: 'a-north',
        data: householdRecord(households: [household(population: 3)]));
    await db.customStatement(
        "UPDATE data_instances SET form_data = '{broken' WHERE id = 'bad'");

    final source = await sourceOf(form);
    final summary = source.build(groupBy: source.keys.first);

    final north = rowOf(summary, '0412 North');
    expect(north.records, 2);
    expect(north.unreadable, 1);
    expect(north.values['households.rows.pop01'], 3);
    expect(summary.totals.unreadable, 1);
  });
}
