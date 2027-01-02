import 'package:collection/collection.dart';
import 'package:datarunmobile/database/app_database.dart';
import 'package:datarunmobile/database/shared/form_template_model.dart';
import 'package:datarunmobile/database/shared/submission_status.dart';
import 'package:datarunmobile/features/form_summary/application/form_summary.dart';
import 'package:datarunmobile/features/form_summary/application/summary_labels.dart';
import 'package:datarunmobile/features/form_summary/application/summary_layout.dart';
import 'package:datarunmobile/features/form_summary/application/summary_pass.dart';
import 'package:datarunmobile/features/form_summary/application/summary_reader.dart';
import 'package:drift/drift.dart' show Value, driftRuntimeOptions;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../support/records_harness.dart';

/// The summary of a phone with a long history adds up right, and its times
/// are printed.
///
/// Measured in production, records per user per form: median 8, 90th
/// percentile 48, 99th 275, maximum 2,009. These runs take 1,000 and 3,000
/// records of 24 households, and records of 200 households; and, grouped
/// by two keys with a number not added across work days (summary grouping
/// design 8.1, test plan item 15), 2,009 and 3,000 records of 24.
///
/// The times (`SUMMARY-VOLUME ...`) are not asserted: with other suites
/// running beside it one stall took 11.7 s in a step that takes 4 ms. Only
/// the grouping, filtering and sorting, which run on the screen's isolate
/// with nothing to wait for, keep a limit, generous (about a hundred times
/// what they take). The budget of the release build on the lowest-end
/// campaign phone is a device check.
///
/// Every form, village and value here is invented.
void main() {
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
  const villages = 35;
  const rows = 'households.rows';
  const stock = 'main.stk01';
  int stockOf(int r) => 100 + r % 50;

  int populationOf(int records, int households) {
    var population = 0;
    for (var r = 0; r < records; r++) {
      for (var h = 0; h < households; h++) {
        population += 5 + (r + h) % 6;
      }
    }
    return population;
  }

  /// [withStock] adds a stock count on the record, not added across work
  /// days, and spreads each village's records over the days.
  Future<(AppDatabase, FormTemplateModel)> storeHistory(
      int records, int households,
      {bool withStock = false}) async {
    String dayOf(int r) => 'day-${(withStock ? r ~/ villages : r) % 7 + 1}';
    final db = AppDatabase(executor: NativeDatabase.memory(), userId: 'volume');
    await storeTestTeam(db, 'team-1', code: '1');
    for (var v = 0; v < villages; v++) {
      await storeTestAssignment(db,
          assignment: 'a-$v',
          orgUnit: 'ou-$v',
          orgUnitName: 'Village $v',
          orgUnitCode: '${4000 + v}');
    }
    await storeTestOptionSet(
        db, 'workDays', {for (var d = 1; d <= 7; d++) 'day-$d': 'Day $d'});
    final form = await storeTestForm(db, 'form-volume', sections: [
      testSection('main'),
      testSection('households', order: 2),
      testSection(rows, repeatable: true, label: 'Households'),
    ], fields: [
      testField('day01', 'workDay', 'SelectOne', 'main', 'Work day',
          optionSet: 'workDays'),
      testField('sts01', 'status', 'Progress', 'main', 'Status'),
      if (withStock)
        testField('stk01', 'stock', 'IntegerZeroOrPositive', 'main', 'Stock',
            properties: {
              'summaryNotAddedAcross': ['workDay'],
            }),
      testField('ser01', 'serial', 'IntegerPositive', rows, 'Serial',
          showInSummary: false),
      testField('ref01', 'reference', 'Text', rows, 'Reference',
          showInSummary: false),
      for (final (id, name) in [
        ('pop01', 'population'),
        ('mal01', 'males'),
        ('fem01', 'females'),
        ('prg01', 'pregnant'),
        ('chm01', 'boys'),
        ('chf01', 'girls'),
        ('dis01', 'displaced'),
        ('net01', 'nets'),
      ])
        testField(id, name, 'IntegerZeroOrPositive', rows, name),
    ]);

    const chunk = 200;
    for (var start = 0; start < records; start += chunk) {
      await db.batch((batch) {
        batch.insertAll(db.dataInstances, [
          for (var r = start; r < records && r < start + chunk; r++)
            DataInstancesCompanion.insert(
              id: 'r${r.toString().padLeft(8, '0')}',
              formTemplate: 'form-volume',
              templateVersion: testVersionId('form-volume', 1),
              assignment: Value('a-${r % villages}'),
              createdDate: Value(
                  DateTime.utc(2026, 12, 1).add(Duration(minutes: 7 * r))),
              syncState: r % 5 == 0
                  ? InstanceSyncStatus.draft
                  : InstanceSyncStatus.synced,
              isToUpdate: r % 5 != 0,
              formData: Value({
                'main': {
                  'workDay': dayOf(r),
                  'status': 'DONE',
                  if (withStock) 'stock': stockOf(r),
                },
                'households': {
                  'rows': [
                    for (var h = 0; h < households; h++)
                      {
                        '_id':
                            '01JF${(r * 1000 + h).toString().padLeft(22, '0')}',
                        '_index': h,
                        '_parentId': 'r$r',
                        '_submissionUid': 'r$r',
                        'serial': h + 1,
                        'reference':
                            'Ref${(r * 1000 + h).toString().padLeft(8, '0')}',
                        'population': 5 + (r + h) % 6,
                        'males': 2 + (r + h) % 3,
                        'females': 3 + (r * h) % 3,
                        'pregnant': (r + h) % 2,
                        'boys': (r + 2 * h) % 3,
                        'girls': (2 * r + h) % 3,
                        'displaced': (r + h) % 4 == 0 ? 2 : 0,
                        'nets': 2 + (r + h) % 3,
                      },
                  ],
                },
              }),
            ),
        ]);
      });
    }
    return (db, form);
  }

  for (final (records, households) in const [
    (1000, 24),
    (3000, 24),
    (300, 200),
    (1000, 200),
  ]) {
    test('$records records of $households households add up', () async {
      final (db, form) = await storeHistory(records, households);
      final layout = SummaryLayout.of(form);

      final total = Stopwatch()..start();
      final read = Stopwatch()..start();
      final input = await readSummaryInput(db,
          activityId: testActivity, formId: 'form-volume', layout: layout);
      read.stop();
      final pass = Stopwatch()..start();
      final facts = await runSummaryPass(input);
      pass.stop();
      final labelsWatch = Stopwatch()..start();
      final labels = await readSummaryLabels(db,
          activityId: testActivity,
          formId: 'form-volume',
          layout: layout,
          facts: facts);
      labelsWatch.stop();
      final source =
          SummarySource(layout: layout, facts: facts, labels: labels);
      final build = Stopwatch()..start();
      final byVillage = source.build(groupBy: SummaryKey.orgUnit);
      final day = source.keys.singleWhere((k) => k.id == 'main.day01');
      final sheet = source.build(
          groupBy: SummaryKey.orgUnit,
          filter: SummaryFilter(keyValues: {day.id: 'day-3'}));
      final sorted = sortSummaryRows(
          byVillage.rows, SummaryColumn.value('$rows.net01'),
          ascending: false);
      build.stop();
      total.stop();

      // The numbers hold at volume.
      expect(byVillage.totals.records, records);
      expect(byVillage.rows.length, villages);
      expect(sorted.length, villages);
      expect(byVillage.totals.rows[rows], records * households);
      expect(byVillage.totals.values['$rows.pop01'],
          populationOf(records, households));
      expect(
          sheet.totals.records,
          [for (var r = 0; r < records; r++) r]
              .where((r) => r % 7 == 2)
              .length);
      expect(facts.where((f) => f.unreadable), isEmpty);

      final megabytes = input.records
              .fold<int>(0, (sum, r) => sum + (r.formData?.length ?? 0)) /
          1e6;
      // ignore: avoid_print
      print('SUMMARY-VOLUME records=$records households=$households '
          'json=${megabytes.toStringAsFixed(1)}MB '
          'readMs=${read.elapsedMilliseconds} '
          'passOffScreenMs=${pass.elapsedMilliseconds} '
          'labelsMs=${labelsWatch.elapsedMilliseconds} '
          'groupSortMs=${build.elapsedMilliseconds} '
          'totalMs=${total.elapsedMilliseconds}');
      // Grouping, filtering and sorting run on the screen's isolate; they
      // take 1 to 12 ms here.
      expect(build.elapsedMilliseconds, lessThan(1000));
      await db.close();
    }, timeout: const Timeout(Duration(minutes: 5)));
  }

  for (final (records, households) in const [(2009, 24), (3000, 24)]) {
    test(
        '$records records of $households households, grouped by two keys, '
        'add up', () async {
      final (db, form) =
          await storeHistory(records, households, withStock: true);
      final layout = SummaryLayout.of(form);
      expect(layout.failSafe, isEmpty);
      final input = await readSummaryInput(db,
          activityId: testActivity, formId: 'form-volume', layout: layout);
      final pass = Stopwatch()..start();
      final facts = await runSummaryPass(input);
      pass.stop();
      final source = SummarySource(
          layout: layout,
          facts: facts,
          labels: await readSummaryLabels(db,
              activityId: testActivity,
              formId: 'form-volume',
              layout: layout,
              facts: facts));
      final day = source.keyOf('main.day01')!;
      final population = SummaryColumn.value('$rows.pop01');

      // Each change the person makes, timed on its own: the first time
      // (the code not yet compiled) and the best of five more.
      final times = <String, (int, int)>{};
      T timed<T>(String change, T Function() run) {
        final first = Stopwatch()..start();
        final result = run();
        first.stop();
        var best = first.elapsedMicroseconds;
        for (var i = 0; i < 5; i++) {
          final again = Stopwatch()..start();
          run();
          again.stop();
          if (again.elapsedMicroseconds < best) {
            best = again.elapsedMicroseconds;
          }
        }
        times[change] = (first.elapsedMilliseconds, (best / 1000).ceil());
        return result;
      }

      final byVillage = timed('villageDay',
          () => source.build(groupBy: SummaryKey.orgUnit, thenBy: day));
      final byDay = timed('dayVillage',
          () => source.build(groupBy: day, thenBy: SummaryKey.orgUnit));
      final filtered = timed(
          'filter',
          () => source.build(
              groupBy: SummaryKey.orgUnit,
              thenBy: day,
              filter: SummaryFilter(keyValues: {day.id: 'day-3'})));
      final searched = timed(
          'search',
          () => source.build(
              groupBy: SummaryKey.orgUnit, thenBy: day, search: 'Day 3'));
      final sorted = timed(
          'sort',
          () => sortSummaryGroups(byVillage.groups, population,
              ascending: false));
      final page =
          timed('page', () => summaryPage(sorted, page: 1, perPage: 10));

      // The numbers hold at volume.
      final onDay3 = [
        for (var r = 0; r < records; r++)
          if ((r ~/ villages) % 7 == 2) r,
      ];
      for (final summary in [byVillage, byDay]) {
        expect(summary.totals.records, records);
        expect(summary.totals.rows[rows], records * households);
        expect(summary.totals.values['$rows.pop01'],
            populationOf(records, households));
        expect(summary.totals.values[stock], const HeldBack({'main.day01'}));
        expect(summary.heldBack, {
          'main.day01': {stock}
        });
        for (final group in summary.groups) {
          final header = group.line;
          expect(header.records,
              [for (final line in group.lines) line.records].sum);
          expect(
              header.values['$rows.pop01'],
              [
                for (final line in group.lines)
                  line.values['$rows.pop01'] as int
              ].sum);
          for (final line in group.lines) {
            expect(line.values[stock], isA<int>(),
                reason: 'one village on one day');
          }
        }
      }
      expect(byVillage.groupCount, villages);
      expect(byVillage.groups.map((g) => g.lines.length).toSet(), {7});
      for (final group in byVillage.groups) {
        expect(group.line.values[stock], const HeldBack({'main.day01'}),
            reason: 'a village over its days');
      }
      expect(byDay.groupCount, 7);
      for (final (index, group) in byDay.groups.indexed) {
        expect(group.lines, hasLength(villages));
        expect(
            group.line.values[stock],
            [
              for (var r = 0; r < records; r++)
                if ((r ~/ villages) % 7 == index) stockOf(r),
            ].sum,
            reason: 'a day over its villages');
      }
      for (final kept in [filtered, searched]) {
        expect(kept.totals.records, onDay3.length);
        expect(kept.totals.values[stock],
            [for (final r in onDay3) stockOf(r)].sum);
        expect(kept.groupCount, villages);
        expect(kept.groups.map((g) => g.lines.length).toSet(), {1});
      }
      final headers = [
        for (final group in sorted) group.line.values['$rows.pop01'] as int,
      ];
      expect(headers, [...headers]..sort((a, b) => b.compareTo(a)));
      expect(page.pages, 4);
      expect(page.groups, sorted.sublist(10, 20));

      // ignore: avoid_print
      print('SUMMARY-VOLUME-TWO-KEYS records=$records households=$households '
          'passOffScreenMs=${pass.elapsedMilliseconds} '
          '${[
        for (final MapEntry(key: change, value: (first, best)) in times.entries)
          '${change}Ms=$first/$best'
      ].join(' ')}');
      // Each change runs on the screen's isolate: the generous limit, on
      // the first time.
      for (final MapEntry(key: change, value: (first, _)) in times.entries) {
        expect(first, lessThan(1000), reason: change);
      }
      await db.close();
    }, timeout: const Timeout(Duration(minutes: 5)));
  }
}
