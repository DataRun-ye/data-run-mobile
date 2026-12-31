import 'package:datarunmobile/commons/custom_widgets/lazy_table.dart';
import 'package:datarunmobile/database/app_database.dart';
import 'package:datarunmobile/database/shared/form_template_model.dart';
import 'package:datarunmobile/database/shared/submission_status.dart';
import 'package:datarunmobile/di/injection.dart';
import 'package:datarunmobile/features/data_instance/presentation/cell_widgets/table_header_label.dart';
import 'package:datarunmobile/features/form/application/form_provider.dart';
import 'package:datarunmobile/features/form_summary/application/form_summary.dart';
import 'package:datarunmobile/features/form_summary/application/summary_preferences.dart';
import 'package:datarunmobile/features/form_summary/presentation/form_summary_screen.dart';
import 'package:datarunmobile/generated/l10n.dart';
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../support/records_harness.dart';
import '../../support/summary_controls.dart';
import '../../support/summary_forms.dart';
import '../../support/summary_table.dart';

/// What a form's summary keeps from one opening to the next, after the
/// app is closed: its grouping, its sort and its group column's width,
/// per form. Never what leaves records out: the states, a value filter
/// and the search. Each opening shows every record.
///
/// Every village, label and value here is invented.
void main() {
  late AppDatabase db;

  setUp(() async {
    await appLocator.reset();
    SharedPreferences.setMockInitialValues({});
    db = AppDatabase(executor: NativeDatabase.memory(), userId: 'test-user');
    await registerRecordsServices(db);
  });

  tearDown(() async {
    await db.close();
    await appLocator.reset();
  });

  Future<void> settle(WidgetTester tester, {int rounds = 8}) async {
    for (var i = 0; i < rounds; i++) {
      await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 50)));
      await tester.pump(const Duration(milliseconds: 20));
    }
  }

  /// Three villages of the own team, a draft and a sent record each, on
  /// two work days; and a second form with one record.
  Future<(FormTemplateModel, FormTemplateModel)> store() async {
    await storeTestTeam(db, 'team-own', code: '7');
    await storeTestOptionSet(
        db, 'workDays', {'d1': 'Day one', 'd2': 'Day two'});
    final form = await storeHouseholdForm(db);
    for (var v = 1; v <= 3; v++) {
      await storeTestAssignment(db,
          assignment: 'a-$v',
          orgUnit: 'ou-$v',
          orgUnitName: 'Village $v',
          orgUnitCode: '04$v',
          team: 'team-own');
      for (final (suffix, state, day, people) in [
        ('d', InstanceSyncStatus.draft, 'd1', v * 10),
        ('s', InstanceSyncStatus.synced, 'd2', v * 100),
      ]) {
        await storeTestRecord(db,
            id: 'r$v$suffix',
            formId: householdForm,
            assignment: 'a-$v',
            state: state,
            createdDate: DateTime.utc(2026, 5, v, 9),
            data: householdRecord(workDay: day, households: [
              household(population: people, nets: v),
            ]));
      }
    }
    final other =
        await storeTestForm(db, 'form-other', label: 'Other', sections: [
      testSection('main')
    ], fields: [
      testField('day01', 'workDay', 'SelectOne', 'main', 'Work day',
          optionSet: 'workDays'),
    ]);
    await storeTestRecord(db,
        id: 'r-other',
        formId: 'form-other',
        assignment: 'a-1',
        data: {
          'main': {'workDay': 'd1'}
        });
    return (form, other);
  }

  Future<void> open(WidgetTester tester, FormTemplateModel form) async {
    await pumpRecordsScreen(
      tester,
      FormSummaryScreen(activityId: testActivity, formId: form.id),
      screen: const Size(1280, 800),
      overrides: [
        formTemplateProvider(formId: form.id).overrideWith((ref) async => form),
      ],
      settle: false,
    );
    await settle(tester);
  }

  /// The app closed and opened again: the preferences read from storage.
  Future<void> restart(WidgetTester tester) async {
    await unmountRecordsScreen(tester);
    SharedPreferences.resetStatic();
    appLocator.unregister<SharedPreferences>();
    appLocator.registerSingleton<SharedPreferences>(
        await SharedPreferences.getInstance());
  }

  LazyTable table(WidgetTester tester) => summaryTable(tester);

  /// The group column's header: what the rows are grouped by.
  String groupedBy(WidgetTester tester) =>
      (table(tester).columns.first.label as TableHeaderLabel).label;

  String totalsRecords(WidgetTester tester) => summaryTotalsRecords(tester);

  testWidgets(
      'after a restart the summary opens on its last grouping and sort, '
      'with every state, no filter and no search', (tester) async {
    final (form, other) = (await tester.runAsync(store))!;
    await open(tester, form);
    final s = S.current;
    expect(groupedBy(tester), s.place);
    expect(summaryActiveLine, findsNothing);
    expect(totalsRecords(tester), '6');

    // Grouped by the work day, sorted by population, largest first.
    await groupSummaryBy(tester, 'Work day');
    await settle(tester, rounds: 3);
    await tester.tap(find.text('Population'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Population'));
    await tester.pumpAndSettle();
    final sortedBy = table(tester).sortColumnIndex;
    expect(sortedBy, isNotNull);
    expect(table(tester).sortAscending, isFalse);

    // Everything but drafts, and one work day.
    await openSummaryControls(tester);
    await toggleSummaryState(tester, InstanceSyncStatus.draft);
    await tapInSummaryControls(
        tester, find.byKey(const ValueKey('summary-add-filter')));
    await tester.tap(find.text('Work day').last);
    await tester.pumpAndSettle();
    await tester.tap(find.textContaining('Day two').last);
    await tester.pumpAndSettle();
    await closeSummaryControls(tester);
    await settle(tester, rounds: 3);
    expect(summaryBadgeCount(tester), 2);
    expect(totalsRecords(tester), isNot('6'), reason: 'records left out');
    await searchSummary(tester, 'Day two');

    await restart(tester);
    await open(tester, form);

    expect(groupedBy(tester), 'Work day');
    expect(summaryChipText(tester, 'summary-chip-group'),
        '${s.groupBy}: Work day');
    expect(table(tester).sortColumnIndex, sortedBy);
    expect(table(tester).sortAscending, isFalse);
    // Nothing that leaves records out: no chip, no badge, no search.
    expect(find.byKey(const ValueKey('summary-chip-states')), findsNothing);
    expect(
        find.descendant(
            of: summaryActiveLine, matching: find.byType(InputChip)),
        findsOneWidget,
        reason: 'the grouping only; the sort shows on its header');
    expect(summaryBadgeCount(tester), 0);
    expect(find.byKey(const ValueKey('summary-search')), findsNothing);
    expect(totalsRecords(tester), '6', reason: 'every record');
    // The largest population first: day two's records hold 600, day
    // one's 60.
    expect(summaryCell(tester, 1, 0),
        isA<Tooltip>().having((tip) => tip.message, 'the row', 'Day two'));

    // Another form keeps its own: it opens on the village, unsorted.
    await unmountRecordsScreen(tester);
    await open(tester, other);
    expect(groupedBy(tester), s.place);
    expect(summaryActiveLine, findsNothing);
    expect(table(tester).sortColumnIndex, 0, reason: 'by the group');
    expect(table(tester).sortAscending, isTrue);
    expect(tester.takeException(), isNull);
    await unmountRecordsScreen(tester);
  });

  for (final locale in const [Locale('ar'), Locale('en')]) {
    for (final width in const [320.0, 360.0, 488.0]) {
      testWidgets(
          'a kept sort on a column off a $width dp screen opens with that '
          'column\'s header, and its arrow, in view, at rest on a column\'s '
          'edge (${locale.languageCode})', (tester) async {
        final (form, _) = (await tester.runAsync(store))!;
        await tester.runAsync(() =>
            SummaryPreferences(appLocator<SharedPreferences>()).setSort(
                form.id, SummaryColumn.value('$householdRows.yes01'), false));
        await pumpRecordsScreen(
          tester,
          FormSummaryScreen(activityId: testActivity, formId: form.id),
          locale: locale,
          screen: Size(width, 640),
          overrides: [
            formTemplateProvider(formId: form.id)
                .overrideWith((ref) async => form),
          ],
          settle: false,
        );
        await settle(tester);
        await tester.pumpAndSettle();

        final sorted = table(tester).sortColumnIndex!;
        expect((table(tester).columns[sorted].label as TableHeaderLabel).label,
            'Has a net');
        final header = tester.getRect(find
            .descendant(
                of: summaryTableFinder, matching: find.text('Has a net'))
            .first);
        expect(header.left, greaterThanOrEqualTo(0), reason: '$header');
        expect(header.right, lessThanOrEqualTo(width), reason: '$header');

        // At rest on a column's edge, the sorted column whole beside the
        // pinned one and the screen's far edge.
        final columns = table(tester).columns;
        final pixels = table(tester).horizontalController!.offset;
        var edge = 0.0;
        final edges = [
          0.0,
          for (final column in columns.skip(1)) edge += column.width,
        ];
        expect(edges.any((edge) => (edge - pixels).abs() < 0.05), isTrue,
            reason: 'at $pixels, edges $edges');
        final start = edges[sorted - 1] - pixels;
        expect(start, greaterThanOrEqualTo(-0.05), reason: 'its start');
        expect(start + columns[sorted].width,
            lessThanOrEqualTo(width - columns.first.width + 0.05),
            reason: 'its end');
        expect(tester.takeException(), isNull);
        await unmountRecordsScreen(tester);
      });
    }
  }

  double groupWidth(WidgetTester tester) => summaryGroupWidth(tester);

  /// Every choice off its default, the column widened, and a search: the
  /// grouping, the sort and the width then kept for [form].
  Future<double> changeEverything(
      WidgetTester tester, FormTemplateModel form) async {
    final fitted = groupWidth(tester);
    await openSummaryControls(tester);
    await tapInSummaryControls(
        tester, find.widgetWithText(RadioListTile<String>, 'Work day'));
    await toggleSummaryState(tester, InstanceSyncStatus.draft);
    await tapInSummaryControls(
        tester, find.byKey(const ValueKey('summary-add-filter')));
    await tester.tap(find.text('Work day').last);
    await tester.pumpAndSettle();
    await tester.tap(find.textContaining('Day two').last);
    await tester.pumpAndSettle();
    await closeSummaryControls(tester);
    // The sort is the table's: its header, largest first.
    await tester.tap(find.text('Population'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Population'));
    await tester.pumpAndSettle();
    await tester.drag(find.byKey(const ValueKey('summary-group-resize')),
        const Offset(60, 0));
    await tester.pumpAndSettle();
    await searchSummary(tester, 'Day');
    FocusManager.instance.primaryFocus?.unfocus();
    await summaryFrames(tester);

    final prefs = appLocator<SharedPreferences>();
    for (final name in ['groupBy', 'sort', 'groupWidth']) {
      expect(prefs.get('form_summary.${form.id}.$name'), isNotNull,
          reason: name);
    }
    expect(groupWidth(tester), greaterThan(fitted));
    expect(summaryBadgeCount(tester), 2);
    expect(find.byKey(const ValueKey('summary-search')), findsOneWidget);
    return fitted;
  }

  /// The summary at its defaults: by village, sorted by it, every state,
  /// no value, no search, the column fitted; nothing kept for
  /// [form], and [other]'s kept layout untouched.
  Future<void> expectDefaults(WidgetTester tester, FormTemplateModel form,
      {required double fitted}) async {
    final s = S.current;
    expect(groupedBy(tester), s.place);
    expect(table(tester).sortColumnIndex, 0);
    expect(table(tester).sortAscending, isTrue);
    expect(summaryActiveLine, findsNothing);
    expect(summaryBadgeCount(tester), 0);
    expect(find.byKey(const ValueKey('summary-search')), findsNothing);
    // The search offered: its icon, or its line in the bar's menu.
    expect(
        find
                .byKey(const ValueKey('summary-search-open'))
                .evaluate()
                .isNotEmpty ||
            find.byKey(const ValueKey('summary-more')).evaluate().isNotEmpty,
        isTrue);
    expect(totalsRecords(tester), '6', reason: 'every record');
    expect(groupWidth(tester), fitted);
    final prefs = appLocator<SharedPreferences>();
    for (final name in ['groupBy', 'sort', 'groupWidth']) {
      expect(prefs.get('form_summary.${form.id}.$name'), isNull, reason: name);
    }
    expect(prefs.getString('form_summary.form-other.groupBy'), isNotNull,
        reason: 'another form keeps its own');
  }

  testWidgets(
      '«إعادة الضبط» on the line restores every default and forgets the '
      'form\'s kept grouping, sort and width, after a restart too',
      (tester) async {
    final (form, other) = (await tester.runAsync(store))!;
    await open(tester, other);
    await groupSummaryBy(tester, 'Work day');
    await unmountRecordsScreen(tester);
    await open(tester, form);
    final fitted = await changeEverything(tester, form);

    final reset = find.byKey(const ValueKey('summary-reset'));
    expect(
        find.descendant(of: summaryActiveLine, matching: reset), findsOneWidget,
        reason: 'at the end of the line');
    await tester.ensureVisible(reset);
    await tester.pump();
    await tester.tap(reset);
    await summaryFrames(tester);
    await settle(tester, rounds: 3);
    await expectDefaults(tester, form, fitted: fitted);

    await restart(tester);
    await open(tester, form);
    await expectDefaults(tester, form, fitted: fitted);
    expect(tester.takeException(), isNull);
    await unmountRecordsScreen(tester);
  });

  testWidgets('«إعادة الضبط» in the sheet does the same and closes the sheet',
      (tester) async {
    final (form, other) = (await tester.runAsync(store))!;
    await open(tester, other);
    await groupSummaryBy(tester, 'Work day');
    await unmountRecordsScreen(tester);
    await open(tester, form);
    final fitted = await changeEverything(tester, form);

    await openSummaryControls(tester);
    await tester.tap(find.byKey(const ValueKey('summary-sheet-reset')));
    await summaryFrames(tester);
    await summaryFrames(tester);
    await settle(tester, rounds: 3);
    expect(summaryControlsSheet, findsNothing);
    await expectDefaults(tester, form, fitted: fitted);
    expect(tester.takeException(), isNull);
    await unmountRecordsScreen(tester);
  });
}
