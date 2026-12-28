import 'package:datarunmobile/core/data_instance/form_data_aggregator.dart';
import 'package:datarunmobile/database/app_database.dart';
import 'package:datarunmobile/database/shared/form_template_model.dart';
import 'package:datarunmobile/database/shared/submission_status.dart';
import 'package:datarunmobile/database/shared/submissions_filter.dart';
import 'package:datarunmobile/di/injection.dart';
import 'package:datarunmobile/features/data_instance/application/submission_table_service.dart';
import 'package:datarunmobile/features/form_summary/application/form_summary.dart';
import 'package:datarunmobile/features/form_summary/application/summary_layout.dart';
import 'package:datarunmobile/features/form_summary/application/summary_pass.dart';
import 'package:datarunmobile/features/form_summary/application/summary_reader.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../support/records_harness.dart';
import '../../support/summary_forms.dart';

/// The summary pass reads each record of a form once, off the screen's
/// isolate, and keeps only what a summary row adds up.
///
/// Every form, village and value here is invented.
void main() {
  late AppDatabase db;

  setUp(() async {
    await appLocator.reset();
    SharedPreferences.setMockInitialValues({});
    db = AppDatabase(executor: NativeDatabase.memory(), userId: 'test-user');
    await registerRecordsServices(db);
    await storeTestAssignment(db,
        assignment: 'a-north', orgUnit: 'ou-north', orgUnitName: 'North');
    await storeTestAssignment(db,
        assignment: 'a-south', orgUnit: 'ou-south', orgUnitName: 'South');
  });

  tearDown(() async {
    await db.close();
    await appLocator.reset();
  });

  Future<Map<String, RecordFacts>> factsOf(FormTemplateModel form,
      {String activity = testActivity}) async {
    final input = await readSummaryInput(db,
        activityId: activity,
        formId: form.id,
        layout: SummaryLayout.of(form));
    return {for (final facts in summaryPass(input)) facts.id: facts};
  }

  group('a household-like form', () {
    late FormTemplateModel form;

    setUp(() async {
      form = await storeHouseholdForm(db);
      await storeTestRecord(db,
          id: 'r1',
          formId: householdForm,
          assignment: 'a-north',
          state: InstanceSyncStatus.synced,
          createdDate: DateTime.utc(2026, 5, 1),
          data: householdRecord(workDay: 'day-1', status: 'DONE', households: [
            household(
                population: 6,
                nets: 3,
                weight: 0.1,
                headAge: '1990-03-15T00:00:00.000Z',
                hasNet: true),
            household(
                population: 7,
                nets: 3,
                weight: 0.2,
                headAge: '2001-01-02T00:00:00.000Z',
                hasNet: false),
          ]));
      await storeTestRecord(db,
          id: 'r2',
          formId: householdForm,
          assignment: 'a-south',
          createdDate: DateTime.utc(2026, 5, 2),
          data: householdRecord(workDay: 'day-2', households: [
            household(population: 4, nets: 2, weight: 1.25, hasNet: true),
          ]));
    });

    test('keeps the marked values the summary adds up, by type', () async {
      final facts = await factsOf(form);

      final r1 = facts['r1']!;
      expect(r1.state, InstanceSyncStatus.synced);
      expect(r1.assignment, 'a-north');
      expect(r1.unreadable, isFalse);
      expect(r1.lacksColumns, isFalse);
      expect(r1.rows, {householdRows: 2});
      expect(r1.values['$householdRows.pop01'], 13);
      expect(r1.values['$householdRows.net01'], 6);
      expect(r1.values['$householdRows.kg01'], 0.3);
      expect(r1.values['$householdRows.age01'],
          const ValueRange<num>(min: 25, max: 36));
      expect(r1.values['$householdRows.yes01'],
          const TrueOfRows(trueRows: 1, rows: 2));
      // Text, select-one and status fields are not added up.
      expect(r1.values.containsKey('$householdRows.nam01'), isFalse);
      expect(r1.values.containsKey('main.day01'), isFalse);

      final r2 = facts['r2']!;
      expect(r2.state, InstanceSyncStatus.draft);
      expect(r2.rows, {householdRows: 1});
      expect(r2.values['$householdRows.pop01'], 4);
      expect(r2.values.containsKey('$householdRows.age01'), isFalse);
    });

    test(
        'a yes/no inside a repeat: a record without the repeat\'s rows adds '
        'no row (N1)', () async {
      // An empty draft, and a record whose households a rule hid: neither
      // keeps the repeat's key.
      await storeTestRecord(db,
          id: 'r-empty', formId: householdForm, assignment: 'a-north', data: {
        'main': <String, dynamic>{},
      });
      await storeTestRecord(db,
          id: 'r-hidden',
          formId: householdForm,
          assignment: 'a-north',
          data: {
            'main': {'workDay': 'day-1'},
          });
      final facts = await factsOf(form);

      for (final id in ['r-empty', 'r-hidden']) {
        expect(facts[id]!.values['$householdRows.yes01'],
            const TrueOfRows(trueRows: 0, rows: 0),
            reason: id);
        expect(facts[id]!.rows, {householdRows: 0}, reason: id);
      }
      // P1 of the review: North holds r1 (2 households, one yes) and the
      // two: 1 yes out of 2 households, as its households column says.
      final north = combineValues(SummaryValueKind.yesShare, [
        for (final id in ['r1', 'r-empty', 'r-hidden'])
          facts[id]!.values['$householdRows.yes01'],
      ]);
      expect(north, const TrueOfRows(trueRows: 1, rows: 2));
    });

    test('a record\'s sums are the records table\'s values', () async {
      final facts = await factsOf(form);
      final table = await appLocator<SubmissionTableService>().fetchByFilter(
          const SubmissionsFilter(formId: householdForm),
          page: 0,
          pageSize: 10);

      final layout = SummaryLayout.of(form);
      final sums =
          layout.values.where((v) => v.kind == SummaryValueKind.sum).toList();
      expect(sums.map((v) => v.label),
          ['Population', 'Nets', 'Weight'],
          reason: 'number columns in form order');
      for (final record in table.items) {
        for (final column in sums) {
          expect(facts[record.id]!.values[column.path],
              record.formData[column.path]!.value,
              reason: '${record.id} ${column.label}');
        }
      }
    });

    test('reads only the records the activity\'s assignments hold, and not '
        'a deleted one', () async {
      await storeTestAssignment(db,
          assignment: 'a-other',
          orgUnit: 'ou-other',
          activity: 'activity-other');
      await storeTestRecord(db,
          id: 'r-other',
          formId: householdForm,
          assignment: 'a-other',
          data: householdRecord(households: [household()]));
      await storeTestRecord(db,
          id: 'r-deleted',
          formId: householdForm,
          assignment: 'a-north',
          data: householdRecord(households: [household()]));
      await db.customStatement(
          "UPDATE data_instances SET deleted = 1 WHERE id = 'r-deleted'");

      expect((await factsOf(form)).keys, unorderedEquals(['r1', 'r2']));
      expect((await factsOf(form, activity: 'activity-other')).keys,
          ['r-other']);
    });

    test('a record on an older version without a column says so and adds '
        'nothing there', () async {
      // Version 1 had no weight; version 2 adds it.
      final latest = await storeTestForm(db, 'form-older',
          version: 2,
          sections: [
            testSection('main'),
            testSection('households', order: 2),
            testSection(householdRows, repeatable: true),
          ],
          fields: [
            testField('pop01', 'population', 'IntegerZeroOrPositive',
                householdRows, 'Population'),
            testField('kg01', 'weight', 'Number', householdRows, 'Weight'),
          ]);
      await storeTestForm(db, 'form-older',
          version: 1,
          sections: [
            testSection('main'),
            testSection('households', order: 2),
            testSection(householdRows, repeatable: true),
          ],
          fields: [
            testField('pop01', 'population', 'IntegerZeroOrPositive',
                householdRows, 'Population'),
          ]);
      await storeTestRecord(db,
          id: 'old',
          formId: 'form-older',
          version: 1,
          assignment: 'a-north',
          data: householdRecord(households: [household(population: 3)]));
      await storeTestRecord(db,
          id: 'new',
          formId: 'form-older',
          version: 2,
          assignment: 'a-north',
          data: householdRecord(
              households: [household(population: 2, weight: 1.5)]));

      final facts = await factsOf(latest);

      expect(facts['old']!.lacksColumns, isTrue);
      expect(facts['old']!.values, {'$householdRows.pop01': 3});
      expect(facts['new']!.lacksColumns, isFalse);
      expect(facts['new']!.values,
          {'$householdRows.pop01': 2, '$householdRows.kg01': 1.5});
    });

    test('a record that cannot be read counts as unreadable, and nothing '
        'throws', () async {
      await storeTestRecord(db,
          id: 'r-broken',
          formId: householdForm,
          assignment: 'a-north',
          state: InstanceSyncStatus.finalized,
          data: householdRecord(households: [household()]));
      await storeTestRecord(db,
          id: 'r-list',
          formId: householdForm,
          assignment: 'a-north',
          data: householdRecord(households: [household()]));
      await storeTestRecord(db,
          id: 'r-odd',
          formId: householdForm,
          assignment: 'a-north',
          data: {
            'main': 'not a section',
            'households': {'rows': 'not rows'},
          });
      await db.customStatement(
          "UPDATE data_instances SET form_data = '{broken' WHERE id = 'r-broken'");
      await db.customStatement(
          "UPDATE data_instances SET form_data = '[1, 2]' WHERE id = 'r-list'");

      final facts = await factsOf(form);

      expect(facts['r-broken']!.unreadable, isTrue);
      expect(facts['r-broken']!.state, InstanceSyncStatus.finalized);
      expect(facts['r-broken']!.values, isEmpty);
      expect(facts['r-list']!.unreadable, isTrue);
      // A record of an unexpected shape is read: it holds no values.
      expect(facts['r-odd']!.unreadable, isFalse);
      expect(facts['r-odd']!.rows, {householdRows: 0});
      expect(facts['r1']!.unreadable, isFalse);
    });

    test(
        'a repeat\'s rows are counted as the record stores them: with their '
        'metadata or without, none in an empty list', () async {
      await storeTestRecord(db,
          id: 'r-saved',
          formId: householdForm,
          assignment: 'a-north',
          data: householdRecord(households: [
            {
              ...household(),
              '_id': '01JROWA0000000000000000000',
              '_index': 1,
              '_parentId': 'r-saved',
              '_submissionUid': 'r-saved',
            },
            household(),
            household(),
          ]));
      await storeTestRecord(db,
          id: 'r-none',
          formId: householdForm,
          assignment: 'a-north',
          data: householdRecord(households: []));

      final facts = await factsOf(form);

      expect(facts['r-saved']!.rows, {householdRows: 3});
      expect(facts['r-none']!.rows, {householdRows: 0});
    });

    test('runs on another isolate with the same result', () async {
      final input = await readSummaryInput(db,
          activityId: testActivity,
          formId: householdForm,
          layout: SummaryLayout.of(form));

      final there = await runSummaryPass(input);
      final here = summaryPass(input);

      expect(there.map((f) => [f.id, f.state, f.values, f.rows]).toList(),
          here.map((f) => [f.id, f.state, f.values, f.rows]).toList());
    });
  });

  test(
      'two repeats of one name under different sections are counted apart, '
      'each by its own path', () async {
    const east = 'east.rows';
    const west = 'west.rows';
    final form = await storeTestForm(db, 'form-two-lists',
        sections: [
          testSection('main'),
          testSection('east', order: 2),
          testSection(east, repeatable: true, label: 'East rows'),
          testSection('west', order: 3),
          testSection(west, repeatable: true, label: 'West rows'),
        ],
        fields: [
          testField('pplE0000001', 'people_east', 'IntegerZeroOrPositive',
              east, 'People east'),
          testField('pplW0000001', 'people_west', 'IntegerZeroOrPositive',
              west, 'People west'),
        ]);
    await storeTestRecord(db,
        id: 't1',
        formId: 'form-two-lists',
        assignment: 'a-north',
        data: {
          'east': {
            'rows': [
              {'people_east': 2},
              {'people_east': 3},
              {'people_east': 4},
            ],
          },
          'west': {
            'rows': [
              {'people_west': 5},
            ],
          },
        });

    final facts = await factsOf(form);

    expect(SummaryLayout.of(form).repeats.map((r) => r.path), [east, west]);
    expect(facts['t1']!.rows, {east: 3, west: 1});
  });

  test(
      'a repeat inside the counted repeat: the record\'s rows are the outer '
      'rows, however many inner rows each holds', () async {
    const members = '$householdRows.members';
    final form = await storeTestForm(db, 'form-nested',
        sections: [
          testSection('main'),
          testSection('households', order: 2),
          testSection(householdRows, repeatable: true, label: 'Households'),
          testSection(members, repeatable: true, label: 'Members'),
        ],
        fields: [
          testField('pop01', 'population', 'IntegerZeroOrPositive',
              householdRows, 'Population'),
          testField('slp01', 'sleepers', 'IntegerZeroOrPositive', members,
              'Sleepers'),
        ]);
    await storeTestRecord(db,
        id: 'n1',
        formId: 'form-nested',
        assignment: 'a-north',
        data: householdRecord(households: [
          {
            'population': 3,
            'members': [
              {'sleepers': 1},
              {'sleepers': 2},
            ],
          },
          {'population': 2},
          {
            'population': 1,
            'members': [
              {'sleepers': 4},
            ],
          },
        ]));

    final facts = await factsOf(form);

    expect(SummaryLayout.of(form).repeats.map((r) => r.path), [householdRows]);
    expect(facts['n1']!.rows, {householdRows: 3});
    expect(facts['n1']!.values,
        {'$householdRows.pop01': 6, '$members.slp01': 7});
  });

  test('a form without repeats: dates and yes/no on the record', () async {
    final form = await storeVisitForm(db);
    await storeTestRecord(db,
        id: 'v1',
        formId: visitForm,
        assignment: 'a-north',
        data: visitRecord(
            visitDay: '2026-05-03', outcome: 'met', reached: true, people: 4));
    await storeTestRecord(db,
        id: 'v2',
        formId: visitForm,
        assignment: 'a-north',
        data: visitRecord(outcome: 'absent', reached: false));

    final facts = await factsOf(form);

    expect(SummaryLayout.of(form).repeats, isEmpty);
    expect(facts['v1']!.rows, isEmpty);
    expect(facts['v1']!.values, {
      'main.vday1': ValueRange<DateTime>(
          min: DateTime.parse('2026-05-03'), max: DateTime.parse('2026-05-03')),
      'main.rch01': const TrueOfRows(trueRows: 1, rows: 1),
      'main.ppl01': 4,
    });
    expect(facts['v2']!.values, {
      'main.rch01': const TrueOfRows(trueRows: 0, rows: 1),
    });
  });
}
