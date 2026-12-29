import 'package:datarunmobile/core/data_instance/form_data_aggregator.dart';
import 'package:datarunmobile/database/app_database.dart';
import 'package:datarunmobile/database/shared/form_template_model.dart';
import 'package:datarunmobile/database/shared/submissions_filter.dart';
import 'package:datarunmobile/di/injection.dart';
import 'package:datarunmobile/features/data_instance/application/submission_table_service.dart';
import 'package:datarunmobile/features/data_instance/presentation/cell_widgets/submission_table_cell.dart';
import 'package:datarunmobile/features/form/application/form_provider.dart';
import 'package:datarunmobile/features/form_summary/application/form_summary.dart';
import 'package:datarunmobile/features/form_summary/application/summary_labels.dart';
import 'package:datarunmobile/features/form_summary/application/summary_layout.dart';
import 'package:datarunmobile/features/form_summary/application/summary_pass.dart';
import 'package:datarunmobile/features/form_summary/application/summary_reader.dart';
import 'package:datarunmobile/features/form_summary/presentation/form_summary_screen.dart';
import 'package:datarunmobile/generated/l10n.dart';
import 'package:drift/native.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../support/live_split_forms.dart';
import '../../support/records_harness.dart';
import '../../support/summary_table.dart';

/// What the forms that carry `summaryBy` in production show stays as it
/// is (summary grouping design, test plan item 2): fixtures in their two
/// shapes ([storeLiveItemsForm], [storeLiveHealthForm]), grouped by place,
/// by team and by entry day, give the same split columns, lines, totals,
/// sort and records-table cells, and the screen the same headers and
/// lines. Every expectation here was read from the summary at develop
/// `b9a1b292`, before the grouping work changed any of it, and checked by
/// hand against the records.
///
/// Every id, label, option, place, team and value here is invented.
void main() {
  late AppDatabase db;

  setUp(() async {
    await appLocator.reset();
    SharedPreferences.setMockInitialValues({});
    db = AppDatabase(executor: NativeDatabase.memory(), userId: 'test-user');
    await registerRecordsServices(db);
    await S.load(const Locale('en'));
    await storeLivePlaces(db);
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

  /// A value as plain text: a split's options in code order, so that the
  /// text names what is added and not the order it was added in.
  String text(Object? value) => switch (value) {
        SplitSums(:final sums, :final optionSet) => '{${[
            for (final choice in sums.keys.toList()..sort())
              '$choice: ${sums[choice]}',
          ].join(', ')}} $optionSet',
        _ => '$value',
      };

  /// Each line of [summary], then its totals line, as plain text.
  List<String> lines(FormSummary summary, List<String> paths) => [
        for (final row in [...summary.rows, summary.totals])
          [
            row.group.label,
            'records ${row.records}',
            'notSent ${row.notSent}',
            'lacks ${row.lacksColumns}',
            'rows ${row.rows}',
            for (final path in paths) text(row.values[path]),
          ].join(' | '),
      ];

  List<String> choices(SummarySource source, String path) => [
        for (final choice in source.splitChoices(path))
          '${choice.id}:${choice.label}',
      ];

  /// Each record's cell of [paths] in the records table: its value and the
  /// text the cell shows for a split.
  Future<Map<String, List<String>>> tableCells(
      String formId, List<String> paths) async {
    final table = await appLocator<SubmissionTableService>().fetchByFilter(
        SubmissionsFilter(formId: formId),
        page: 0,
        pageSize: 100);
    return {
      for (final record in table.items)
        record.id: [
          for (final path in paths)
            switch (record.formData[path]?.value) {
              final SplitSums split => '${text(split)} '
                  '«${await splitSumsText(split)}»',
              final value => text(value),
            },
        ],
    };
  }

  group('wh_quantity split by wh_category', () {
    test(
        'by place, by team and by entry day: the same columns, lines and '
        'totals; a record on the older version adds its plain sum to no '
        'option', () async {
      final source = await sourceOf(await storeLiveItemsForm(db));

      expect(source.layout.values.map((v) => (v.path, v.splitBy)),
          [(liveQuantity, 'wh_category')]);
      expect(choices(source, liveQuantity),
          ['nets:Nets', 'tags:Tags', 'misc:misc', ':']);
      expect(source.keys.map((key) => key.id), ['orgUnit', 'team', 'entryDay']);

      List<String> by(SummaryKey key) =>
          lines(source.build(groupBy: key), [liveQuantity]);
      const totals = ' | records 6 | notSent 3 | lacks 0 | '
          'rows {invoice.invoiceDetails: 12} | '
          '{: 18, misc: 2, nets: 146, tags: 36} wh-items';
      expect(by(SummaryKey.orgUnit), [
        '0412 North | records 2 | notSent 1 | lacks 0 | '
            'rows {invoice.invoiceDetails: 5} | '
            '{: 3, nets: 105, tags: 27} wh-items',
        '0413 South | records 2 | notSent 1 | lacks 0 | '
            'rows {invoice.invoiceDetails: 4} | '
            '{: 15, misc: 2, nets: 40} wh-items',
        '0420 West | records 2 | notSent 1 | lacks 0 | '
            'rows {invoice.invoiceDetails: 3} | {nets: 1, tags: 9} wh-items',
        totals,
      ]);
      expect(by(SummaryKey.team), [
        'Team 1 | records 4 | notSent 2 | lacks 0 | '
            'rows {invoice.invoiceDetails: 9} | '
            '{: 18, misc: 2, nets: 145, tags: 27} wh-items',
        'Team 2 | records 2 | notSent 1 | lacks 0 | '
            'rows {invoice.invoiceDetails: 3} | {nets: 1, tags: 9} wh-items',
        totals,
      ]);
      expect(by(SummaryKey.entryDay), [
        '2026-05-01 | records 2 | notSent 1 | lacks 0 | '
            'rows {invoice.invoiceDetails: 5} | '
            '{misc: 2, nets: 145, tags: 20} wh-items',
        '2026-05-02 | records 2 | notSent 1 | lacks 0 | '
            'rows {invoice.invoiceDetails: 4} | {: 18, tags: 7} wh-items',
        '2026-05-03 | records 2 | notSent 1 | lacks 0 | '
            'rows {invoice.invoiceDetails: 3} | {nets: 1, tags: 9} wh-items',
        totals,
      ]);

      expect([
        for (final row in sortSummaryRows(
            source.build(groupBy: SummaryKey.orgUnit).rows,
            SummaryColumn.value(liveQuantity, choice: 'tags'),
            ascending: false))
          row.group.label,
      ], [
        '0412 North',
        '0420 West',
        '0413 South'
      ], reason: 'South holds no tags: last');
    });

    test('the records table\'s cells', () async {
      await storeLiveItemsForm(db);

      expect(await tableCells(liveItemsForm, [liveQuantity]), {
        'w1': ['{nets: 105, tags: 20} wh-items «Nets: 105 · Tags: 20»'],
        'w2': ['{: 3, tags: 7} wh-items «Tags: 7 · —: 3»'],
        'w3': ['{misc: 2, nets: 40} wh-items «Nets: 40 · misc: 2»'],
        'w4': ['15'],
        'w5': ['null'],
        'w6': ['{nets: 1, tags: 9} wh-items «Tags: 9 · Nets: 1»'],
      });
    });
  });

  group('wh_quantity and consumed_quantity split by wh_category_hf', () {
    test(
        'by place, by team and by entry day: the same columns, lines and '
        'totals; a record on the older version adds its plain sums to no '
        'option', () async {
      final source = await sourceOf(await storeLiveHealthForm(db));

      expect(source.layout.values.map((v) => (v.path, v.splitBy)), [
        (liveHfQuantity, 'wh_category_hf'),
        (liveHfConsumed, 'wh_category_hf'),
      ]);
      expect(choices(source, liveHfQuantity), ['ors:ORS', 'zinc:Zinc', ':']);
      expect(choices(source, liveHfConsumed), ['ors:ORS', 'zinc:Zinc', ':']);

      List<String> by(SummaryKey key) =>
          lines(source.build(groupBy: key), [liveHfQuantity, liveHfConsumed]);
      const totals = ' | records 3 | notSent 0 | lacks 0 | '
          'rows {invoice.invoiceDetails: 6} | '
          '{: 5, ors: 11, zinc: 11} hf-items | {: 4, ors: 4, zinc: 6} hf-items';
      expect(by(SummaryKey.orgUnit), [
        '0412 North | records 1 | notSent 0 | lacks 0 | '
            'rows {invoice.invoiceDetails: 3} | '
            '{: 2, ors: 10, zinc: 6} hf-items | '
            '{: 1, ors: 4, zinc: 6} hf-items',
        '0413 South | records 1 | notSent 0 | lacks 0 | '
            'rows {invoice.invoiceDetails: 1} | 3 | 3',
        '0420 West | records 1 | notSent 0 | lacks 0 | '
            'rows {invoice.invoiceDetails: 2} | '
            '{ors: 1, zinc: 5} hf-items | {zinc: 0} hf-items',
        totals,
      ]);
      expect(by(SummaryKey.team), [
        'Team 1 | records 2 | notSent 0 | lacks 0 | '
            'rows {invoice.invoiceDetails: 4} | '
            '{: 5, ors: 10, zinc: 6} hf-items | '
            '{: 4, ors: 4, zinc: 6} hf-items',
        'Team 2 | records 1 | notSent 0 | lacks 0 | '
            'rows {invoice.invoiceDetails: 2} | '
            '{ors: 1, zinc: 5} hf-items | {zinc: 0} hf-items',
        totals,
      ]);
      expect(by(SummaryKey.entryDay), [
        '2026-05-01 | records 1 | notSent 0 | lacks 0 | '
            'rows {invoice.invoiceDetails: 3} | '
            '{: 2, ors: 10, zinc: 6} hf-items | '
            '{: 1, ors: 4, zinc: 6} hf-items',
        '2026-05-02 | records 2 | notSent 0 | lacks 0 | '
            'rows {invoice.invoiceDetails: 3} | '
            '{: 3, ors: 1, zinc: 5} hf-items | {: 3, zinc: 0} hf-items',
        totals,
      ]);
    });

    test('the records table\'s cells', () async {
      await storeLiveHealthForm(db);

      expect(
          await tableCells(liveHealthForm, [liveHfQuantity, liveHfConsumed]), {
        'h1': [
          '{: 2, ors: 10, zinc: 6} hf-items «ORS: 10 · Zinc: 6 · —: 2»',
          '{: 1, ors: 4, zinc: 6} hf-items «ORS: 4 · Zinc: 6 · —: 1»',
        ],
        'h2': ['3', '3'],
        'h3': [
          '{ors: 1, zinc: 5} hf-items «Zinc: 5 · ORS: 1»',
          '{zinc: 0} hf-items «Zinc: 0»',
        ],
      });
    });
  });

  group('the screen', () {
    Future<void> settle(WidgetTester tester) async {
      for (var i = 0; i < 8; i++) {
        await tester.runAsync(
            () => Future<void>.delayed(const Duration(milliseconds: 50)));
        await tester.pump(const Duration(milliseconds: 20));
      }
    }

    /// The summary of [store]'s form opened on the grouping kept as
    /// [groupBy]: its headers, then each line as a screen reader says it
    /// (every column's header and the text it shows), the totals first,
    /// each without the isolates around a header's labels ([summaryPlain]).
    Future<List<String>> shown(
        WidgetTester tester,
        Future<FormTemplateModel> Function(AppDatabase) store,
        String groupBy) async {
      final form = (await tester.runAsync(() async {
        final form = await store(db);
        SharedPreferences.setMockInitialValues(
            {'form_summary.${form.id}.groupBy': groupBy});
        await appLocator.unregister<SharedPreferences>();
        appLocator.registerSingleton<SharedPreferences>(
            await SharedPreferences.getInstance());
        return form;
      }))!;
      await pumpRecordsScreen(
        tester,
        FormSummaryScreen(activityId: testActivity, formId: form.id),
        screen: const Size(1280, 800),
        overrides: [
          formTemplateProvider(formId: form.id)
              .overrideWith((ref) async => form),
        ],
        settle: false,
      );
      await settle(tester);
      final table = summaryTable(tester);
      final shown = [
        [for (final column in table.columns) column.tooltip].join(', '),
        for (var row = 0; row < table.rowCount; row++)
          table.rowSemanticsLabel!(row),
      ].map(summaryPlain).toList();
      expect(tester.takeException(), isNull);
      await unmountRecordsScreen(tester);
      return shown;
    }

    const itemsHeaders = 'Records, Items, Quantity: Nets, Quantity: Tags, '
        'Quantity: misc, Quantity: No value, Status';
    const itemsTotals = 'Records: 6, Items: 12, Quantity: Nets: 146, '
        'Quantity: Tags: 36, Quantity: misc: 2, Quantity: No value: 18, '
        'Status: Draft 2, Finalized 1, Sent 3';
    const healthHeaders = 'Records, Items, Quantity: ORS, Quantity: Zinc, '
        'Quantity: No value, Consumed: ORS, Consumed: Zinc, '
        'Consumed: No value, Status';
    const healthTotals = 'Records: 3, Items: 6, Quantity: ORS: 11, '
        'Quantity: Zinc: 11, Quantity: No value: 5, Consumed: ORS: 4, '
        'Consumed: Zinc: 6, Consumed: No value: 4, Status: Sent 3';

    testWidgets('wh_quantity by wh_category, by place', (tester) async {
      expect(await shown(tester, storeLiveItemsForm, 'orgUnit'), [
        'Place, $itemsHeaders',
        'Total (3), $itemsTotals',
        'North, 0412, Records: 2, Items: 5, Quantity: Nets: 105, '
            'Quantity: Tags: 27, Quantity: misc: —, Quantity: No value: 3, '
            'Status: Draft 1, Sent 1',
        'South, 0413, Records: 2, Items: 4, Quantity: Nets: 40, '
            'Quantity: Tags: —, Quantity: misc: 2, Quantity: No value: 15, '
            'Status: Finalized 1, Sent 1',
        'West, 0420, Records: 2, Items: 3, Quantity: Nets: 1, '
            'Quantity: Tags: 9, Quantity: misc: —, Quantity: No value: —, '
            'Status: Draft 1, Sent 1',
      ]);
    });

    testWidgets('wh_quantity by wh_category, by team', (tester) async {
      expect(await shown(tester, storeLiveItemsForm, 'team'), [
        'Team, $itemsHeaders',
        'Total (2), $itemsTotals',
        'Team 1, Records: 4, Items: 9, Quantity: Nets: 145, '
            'Quantity: Tags: 27, Quantity: misc: 2, Quantity: No value: 18, '
            'Status: Draft 1, Finalized 1, Sent 2',
        'Team 2, Records: 2, Items: 3, Quantity: Nets: 1, '
            'Quantity: Tags: 9, Quantity: misc: —, Quantity: No value: —, '
            'Status: Draft 1, Sent 1',
      ]);
    });

    testWidgets('wh_quantity by wh_category, by entry day', (tester) async {
      expect(await shown(tester, storeLiveItemsForm, 'entryDay'), [
        'Entry day, $itemsHeaders',
        'Total (3), $itemsTotals',
        '2026-05-01, Records: 2, Items: 5, Quantity: Nets: 145, '
            'Quantity: Tags: 20, Quantity: misc: 2, Quantity: No value: —, '
            'Status: Finalized 1, Sent 1',
        '2026-05-02, Records: 2, Items: 4, Quantity: Nets: —, '
            'Quantity: Tags: 7, Quantity: misc: —, Quantity: No value: 18, '
            'Status: Draft 1, Sent 1',
        '2026-05-03, Records: 2, Items: 3, Quantity: Nets: 1, '
            'Quantity: Tags: 9, Quantity: misc: —, Quantity: No value: —, '
            'Status: Draft 1, Sent 1',
      ]);
    });

    testWidgets('two numbers by wh_category_hf, by place', (tester) async {
      expect(await shown(tester, storeLiveHealthForm, 'orgUnit'), [
        'Place, $healthHeaders',
        'Total (3), $healthTotals',
        'North, 0412, Records: 1, Items: 3, Quantity: ORS: 10, '
            'Quantity: Zinc: 6, Quantity: No value: 2, Consumed: ORS: 4, '
            'Consumed: Zinc: 6, Consumed: No value: 1, Status: Sent 1',
        'South, 0413, Records: 1, Items: 1, Quantity: ORS: —, '
            'Quantity: Zinc: —, Quantity: No value: 3, Consumed: ORS: —, '
            'Consumed: Zinc: —, Consumed: No value: 3, Status: Sent 1',
        'West, 0420, Records: 1, Items: 2, Quantity: ORS: 1, '
            'Quantity: Zinc: 5, Quantity: No value: —, Consumed: ORS: —, '
            'Consumed: Zinc: 0, Consumed: No value: —, Status: Sent 1',
      ]);
    });

    testWidgets('two numbers by wh_category_hf, by team', (tester) async {
      expect(await shown(tester, storeLiveHealthForm, 'team'), [
        'Team, $healthHeaders',
        'Total (2), $healthTotals',
        'Team 1, Records: 2, Items: 4, Quantity: ORS: 10, '
            'Quantity: Zinc: 6, Quantity: No value: 5, Consumed: ORS: 4, '
            'Consumed: Zinc: 6, Consumed: No value: 4, Status: Sent 2',
        'Team 2, Records: 1, Items: 2, Quantity: ORS: 1, '
            'Quantity: Zinc: 5, Quantity: No value: —, Consumed: ORS: —, '
            'Consumed: Zinc: 0, Consumed: No value: —, Status: Sent 1',
      ]);
    });

    testWidgets('two numbers by wh_category_hf, by entry day', (tester) async {
      expect(await shown(tester, storeLiveHealthForm, 'entryDay'), [
        'Entry day, $healthHeaders',
        'Total (2), $healthTotals',
        '2026-05-01, Records: 1, Items: 3, Quantity: ORS: 10, '
            'Quantity: Zinc: 6, Quantity: No value: 2, Consumed: ORS: 4, '
            'Consumed: Zinc: 6, Consumed: No value: 1, Status: Sent 1',
        '2026-05-02, Records: 2, Items: 3, Quantity: ORS: 1, '
            'Quantity: Zinc: 5, Quantity: No value: 3, Consumed: ORS: —, '
            'Consumed: Zinc: 0, Consumed: No value: 3, Status: Sent 2',
      ]);
    });
  });
}
