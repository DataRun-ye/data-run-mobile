import 'package:data_table_2/data_table_2.dart';
import 'package:datarunmobile/database/app_database.dart';
import 'package:datarunmobile/database/shared/form_template_model.dart';
import 'package:datarunmobile/database/shared/submission_status.dart';
import 'package:datarunmobile/di/injection.dart';
import 'package:datarunmobile/features/data_instance/presentation/table_screen.dart';
import 'package:datarunmobile/features/form/application/form_provider.dart';
import 'package:datarunmobile/features/form_summary/presentation/form_summary_screen.dart';
import 'package:datarunmobile/generated/l10n.dart';
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart' hide TextDirection;
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../support/records_harness.dart';
import '../../support/summary_forms.dart';

/// The form summary screen: one row per group, a pinned totals row, a fixed
/// group column, sorting and filters, and a tap that opens the records
/// behind a row.
///
/// Every form, village and value here is invented.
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

  /// Lets the database, the summary pass's isolate and the frames run.
  Future<void> settle(WidgetTester tester, {int rounds = 8}) async {
    for (var i = 0; i < rounds; i++) {
      await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 50)));
      await tester.pump(const Duration(milliseconds: 20));
    }
  }

  Future<void> openSummary(
    WidgetTester tester,
    FormTemplateModel form, {
    Locale locale = const Locale('en'),
    Size screen = const Size(360, 640),
  }) async {
    await pumpRecordsScreen(
      tester,
      FormSummaryScreen(activityId: testActivity, formId: form.id),
      locale: locale,
      screen: screen,
      overrides: [
        formTemplateProvider(formId: form.id).overrideWith((ref) async => form),
      ],
      settle: false,
    );
    await settle(tester);
  }

  /// [villages] villages of the user's own team, the first [withRecords]
  /// holding one record each of a wide household form: a work day and a
  /// status, and eight counts inside each household.
  Future<FormTemplateModel> storeWideForm(
      {int villages = 26, int withRecords = 24}) async {
    await storeTestTeam(db, 'team-own', code: '7');
    await storeTestOptionSet(db, 'workDays', {'day-1': 'اليوم الأول'});
    for (var v = 1; v <= villages; v++) {
      final code = (400 + v).toString().padLeft(4, '0');
      await storeTestAssignment(db,
          assignment: 'a-$v',
          orgUnit: 'ou-$v',
          orgUnitName: 'قرية $v',
          orgUnitCode: code,
          team: 'team-own');
    }
    final form = await storeTestForm(db, 'form-wide',
        label: 'استمارة التوزيع',
        sections: [
          testSection('main'),
          testSection('households', order: 2),
          testSection(householdRows, repeatable: true, label: 'المنازل'),
        ],
        fields: [
          testField('day01', 'workDay', 'SelectOne', 'main', 'يوم العمل',
              optionSet: 'workDays'),
          testField('sts01', 'status', 'Progress', 'main', 'حالة العمل'),
          for (var i = 1; i <= 8; i++)
            testField('cnt0$i', 'count$i', 'IntegerZeroOrPositive',
                householdRows, 'عدد الفئة رقم $i'),
        ]);
    for (var v = 1; v <= withRecords; v++) {
      await storeTestRecord(db,
          id: 'r$v',
          formId: 'form-wide',
          assignment: 'a-$v',
          state: v.isEven ? InstanceSyncStatus.synced : InstanceSyncStatus.draft,
          createdDate: DateTime.utc(2026, 5, 1 + v % 28, 9),
          data: {
            'main': {'workDay': 'day-1', 'status': 'DONE'},
            'households': {
              'rows': [
                for (var h = 1; h <= 3; h++)
                  {for (var i = 1; i <= 8; i++) 'count$i': v * 10 + h + i},
              ],
            },
          });
    }
    return form;
  }

  testWidgets(
      'on a 360 dp phone in Arabic, about 12 columns scroll under a fixed '
      'group column and a pinned totals row, without overflow',
      (tester) async {
    final form = (await tester.runAsync(storeWideForm))!;
    const phone = Size(360, 640);
    await openSummary(tester, form, locale: const Locale('ar'), screen: phone);

    expect(tester.takeException(), isNull);
    expect(Directionality.of(tester.element(find.byType(FormSummaryScreen))),
        TextDirection.rtl);

    // Group, records, households, eight counts, not sent: 12 columns.
    final table = tester.widget<DataTable2>(find.byType(DataTable2));
    expect(table.columns.length, 12);
    expect(table.fixedLeftColumns, 1);
    expect(table.fixedTopRows, 2, reason: 'the header and the totals row');

    // The group column sits at the start, the right edge in Arabic.
    final groupHeader = find.text(S.current.village);
    final groupAt = tester.getRect(groupHeader);
    expect(groupAt.right, greaterThan(phone.width - 140));
    final totals = find.textContaining(S.current.summaryTotal(24));
    expect(isOnScreen(tester, totals, phone), isTrue);
    final totalsAt = tester.getRect(totals);

    // Sideways: the last column comes into view; the group column stays.
    final last = find.text(S.current.status);
    expect(isOnScreen(tester, last, phone), isFalse);
    for (var i = 0; i < 4 && !isOnScreen(tester, last, phone); i++) {
      await tester.drag(find.byType(DataTable2), const Offset(300, 0));
      await tester.pumpAndSettle();
    }
    expect(isOnScreen(tester, last, phone), isTrue);
    expect(tester.getRect(groupHeader), groupAt);

    // Down: a later village comes into view; the totals row stays.
    final lastVillage = find.text('0426 قرية 26');
    expect(isOnScreen(tester, lastVillage, phone), isFalse);
    await tester.drag(find.byType(DataTable2), const Offset(0, -2000));
    await tester.pumpAndSettle();
    expect(isOnScreen(tester, lastVillage, phone), isTrue);
    expect(tester.getRect(totals), totalsAt);
    expect(isOnScreen(tester, find.text('0401 قرية 1'), phone), isFalse);

    // The own team's villages without records show empty rows.
    expect(find.text('0425 قرية 25'), findsOneWidget);
    expect(find.text('—'), findsWidgets);
    expect(find.text(S.current.summaryThisPhoneOnly), findsOneWidget);
    expect(tester.takeException(), isNull);
    await unmountRecordsScreen(tester);
  });

  testWidgets(
      'past one page, the pager fits a 360 dp phone in Arabic at text size '
      '1.3, beside its buttons', (tester) async {
    tester.platformDispatcher.textScaleFactorTestValue = 1.3;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    final form =
        (await tester.runAsync(() => storeWideForm(villages: 60)))!;
    await openSummary(tester, form, locale: const Locale('ar'));

    expect(tester.takeException(), isNull);
    final next = find.byIcon(Icons.chevron_right);
    expect(next, findsOneWidget);
    expect(isOnScreen(tester, next, const Size(360, 640)), isTrue);
    await tester.tap(next);
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    await unmountRecordsScreen(tester);
  });

  testWidgets(
      'a search keeps the rows whose label or code holds it; the totals are '
      'those rows\', and the screen says so', (tester) async {
    final form = (await tester.runAsync(storeWideForm))!;
    await openSummary(tester, form, locale: const Locale('ar'));
    final s = S.current;
    String totalsRecords() {
      final table = tester.widget<DataTable2>(find.byType(DataTable2));
      final cell = table.rows.first.cells[1].child as Center;
      return (cell.child! as Text).data!;
    }

    int rows() => tester.widget<DataTable2>(find.byType(DataTable2)).rows.length;
    expect(totalsRecords(), '24');
    expect(find.text(s.summarySearchTotals), findsNothing);

    // A village's code: its row alone, its one record in the totals.
    await tester.enterText(
        find.byKey(const ValueKey('summary-search')), '0403');
    await tester.pumpAndSettle();
    expect(rows(), 2, reason: 'the totals row and village 3');
    expect(find.text('0403 قرية 3'), findsOneWidget);
    expect(totalsRecords(), '1');
    expect(find.text(s.summaryTotal(1)), findsOneWidget);
    expect(find.text(s.summarySearchTotals), findsOneWidget);

    // Two words, in the name or the code, spelling folded: «قريه» and a
    // 1, in villages 1, 10 to 19 and 21.
    await tester.enterText(
        find.byKey(const ValueKey('summary-search')), 'قريه 1');
    await tester.pumpAndSettle();
    expect(rows(), 1 + 12);
    expect(totalsRecords(), '12');

    // Cleared: every row and record again, and no notice.
    await tester.tap(find.byKey(const ValueKey('summary-search-clear')));
    await tester.pumpAndSettle();
    expect(totalsRecords(), '24');
    expect(find.text(s.summarySearchTotals), findsNothing);
    expect(tester.takeException(), isNull);
    await unmountRecordsScreen(tester);
  });

  testWidgets(
      'the state filter keeps any combination of states: the rows and the '
      'totals follow each tick, and the chip names the choice',
      (tester) async {
    // 24 records: the even villages' sent, the odd villages' drafts.
    final form = (await tester.runAsync(storeWideForm))!;
    await openSummary(tester, form, locale: const Locale('ar'));
    final s = S.current;
    Finder chip(String text) => find.descendant(
        of: find.byKey(const ValueKey('summary-state')),
        matching: find.text('${s.status}: $text'));
    // The totals row's records cell, as the table is given it.
    String totalsRecords() {
      final table = tester.widget<DataTable2>(find.byType(DataTable2));
      expect(table.rows.first.key, const ValueKey('summary-totals'));
      final cell = table.rows.first.cells[1].child as Center;
      return (cell.child! as Text).data!;
    }
    expect(chip(s.all), findsOneWidget);
    expect(totalsRecords(), '24');

    // Everything but drafts: every state is ticked for "all"; one tick
    // off leaves the others.
    await tester.tap(find.byKey(const ValueKey('summary-state')));
    await tester.pumpAndSettle();
    for (final state in InstanceSyncStatus.values) {
      expect(
          tester
              .widget<CheckboxListTile>(
                  find.byKey(ValueKey('summary-state-choice-${state.name}')))
              .value,
          isTrue);
    }
    await tester.tap(find.byKey(const ValueKey('summary-state-choice-draft')));
    await settle(tester, rounds: 3);
    expect(
        tester
            .widget<CheckboxListTile>(
                find.byKey(const ValueKey('summary-state-all')))
            .value,
        isFalse);
    // Closed by a tap outside it: the choice holds.
    await tester.tapAt(const Offset(180, 20));
    await tester.pumpAndSettle();
    expect(chip(s.summaryAllBut(s.draft)), findsOneWidget);
    expect(totalsRecords(), '12');

    // Failed only: the state kept is named.
    await tester.tap(find.byKey(const ValueKey('summary-state')));
    await tester.pumpAndSettle();
    for (final state in [
      InstanceSyncStatus.finalized,
      InstanceSyncStatus.uploading,
      InstanceSyncStatus.refused,
    ]) {
      await tester
          .tap(find.byKey(ValueKey('summary-state-choice-${state.name}')));
      await tester.pumpAndSettle();
    }
    // The last ticked state cannot be taken off: a summary keeps records.
    await tester.tap(find.byKey(const ValueKey('summary-state-choice-synced')));
    await tester.pumpAndSettle();
    expect(
        tester
            .widget<CheckboxListTile>(
                find.byKey(const ValueKey('summary-state-choice-syncFailed')))
            .onChanged,
        isNull);
    await tester.tapAt(const Offset(180, 20));
    await tester.pumpAndSettle();
    expect(chip(s.syncFailed), findsOneWidget);
    expect(totalsRecords(), '0');

    // "All" again.
    await tester.tap(find.byKey(const ValueKey('summary-state')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('summary-state-all')));
    await tester.pumpAndSettle();
    await tester.tapAt(const Offset(180, 20));
    await tester.pumpAndSettle();
    expect(chip(s.all), findsOneWidget);
    expect(totalsRecords(), '24');
    expect(tester.takeException(), isNull);
    await unmountRecordsScreen(tester);
  });

  testWidgets(
      'a row opens exactly its records; back returns to the same grouping, '
      'filter, sort and scroll', (tester) async {
    final form = (await tester.runAsync(storeWideForm))!;
    await openSummary(tester, form);

    // Group by the entry day.
    await tester.tap(find.byKey(const ValueKey('summary-group-by')));
    await tester.pumpAndSettle();
    await tester.tap(find.text(S.current.entryDay).last);
    await settle(tester, rounds: 3);
    // Keep every state but sent: the drafts.
    await tester.tap(find.byKey(const ValueKey('summary-state')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('summary-state-choice-synced')));
    await settle(tester, rounds: 3);
    await tester.tapAt(const Offset(180, 20));
    await tester.pumpAndSettle();
    // Sort by the first count, largest first: its header comes into view.
    await tester.ensureVisible(find.text('عدد الفئة رقم 1'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('عدد الفئة رقم 1'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('عدد الفئة رقم 1'));
    await tester.pumpAndSettle();
    // Scroll to the end of the rows.
    await tester.drag(find.byType(DataTable2), const Offset(0, -2000));
    await tester.pumpAndSettle();

    DataTable2 table() => tester.widget<DataTable2>(find.byType(DataTable2));
    final sortedBy = table().sortColumnIndex;
    final ascending = table().sortAscending;
    final offset = table().scrollController!.offset;
    expect(sortedBy, isNotNull);
    expect(ascending, isFalse);
    expect(offset, greaterThan(0));

    // Drafts are the odd villages, one a day: village 3 was made on
    // 2026-05-04; its first count holds 32 + 33 + 34 in its 3 households.
    await tester.tap(find.text('2026-05-04'));
    await settle(tester);
    await tester.pump(const Duration(milliseconds: 400));

    expect(find.byType(TableScreen), findsOneWidget);
    final screen = tester.widget<TableScreen>(find.byType(TableScreen));
    expect(screen.recordIds!.toList(), ['r3']);
    expect(screen.title, '2026-05-04');
    expect(find.text('99'), findsOneWidget);
    // Village 1's first count, 12 + 13 + 14, is not among them.
    expect(find.text('39'), findsNothing);

    // Back.
    Navigator.of(tester.element(find.byType(TableScreen))).pop();
    await settle(tester);
    await tester.pump(const Duration(milliseconds: 400));

    expect(find.byType(TableScreen), findsNothing);
    expect(
        find.descendant(
            of: find.byKey(const ValueKey('summary-group-by')),
            matching: find.textContaining(S.current.entryDay)),
        findsOneWidget);
    expect(
        find.descendant(
            of: find.byKey(const ValueKey('summary-state')),
            matching: find.textContaining(S.current.summaryAllBut(S.current.sent))),
        findsOneWidget);
    expect(table().sortColumnIndex, sortedBy);
    expect(table().sortAscending, ascending);
    expect(table().scrollController!.offset, offset);
    expect(tester.takeException(), isNull);
    await unmountRecordsScreen(tester);
  });

  testWidgets(
      'closing the entry-day sheet without a choice keeps the day filter '
      '(N2); choosing any day clears it', (tester) async {
    final form = (await tester.runAsync(storeWideForm))!;
    await openSummary(tester, form);
    Finder dayChip(String band) => find.descendant(
        of: find.byKey(const ValueKey('summary-entry-days')),
        matching: find.text('${S.current.entryDay}: $band'));

    // Choose this year.
    await tester.tap(find.byKey(const ValueKey('summary-entry-days')));
    await tester.pumpAndSettle();
    await tester.tap(find.text(Intl.message('thisYear')).last);
    await settle(tester, rounds: 3);
    expect(dayChip(Intl.message('thisYear')), findsOneWidget);

    // Open the sheet again and close it with a tap outside it.
    await tester.tap(find.byKey(const ValueKey('summary-entry-days')));
    await tester.pumpAndSettle();
    await tester.tapAt(const Offset(20, 20));
    await settle(tester, rounds: 3);
    expect(dayChip(Intl.message('thisYear')), findsOneWidget);

    // Any day is a choice of its own.
    await tester.tap(find.byKey(const ValueKey('summary-entry-days')));
    await tester.pumpAndSettle();
    await tester.tap(find.text(S.current.anyDay).last);
    await settle(tester, rounds: 3);
    expect(dayChip(S.current.anyDay), findsOneWidget);
    expect(tester.takeException(), isNull);
    await unmountRecordsScreen(tester);
  });

  testWidgets('a correction shows in the open summary',
      (tester) async {
    final form = (await tester.runAsync(() async {
      await storeTestAssignment(db,
          assignment: 'a-north',
          orgUnit: 'ou-north',
          orgUnitName: 'North',
          orgUnitCode: '0412');
      final form = await storeHouseholdForm(db);
      await storeTestRecord(db,
          id: 'r1',
          formId: householdForm,
          assignment: 'a-north',
          data: householdRecord(
              households: [household(population: 6), household(population: 7)]));
      return form;
    }))!;
    await openSummary(tester, form, screen: const Size(800, 640));
    expect(find.text('13'), findsWidgets);

    await tester.runAsync(() => db.dataInstancesDao.updateData('r1',
        data: householdRecord(households: [
          household(population: 6),
          household(population: 7),
          household(population: 10),
        ])));
    await settle(tester);

    expect(find.text('23'), findsWidgets);
    expect(find.text('13'), findsNothing);
    await unmountRecordsScreen(tester);
  });

  testWidgets(
      'says it shows this phone\'s entries only, and counts unreadable '
      'records and records on older versions', (tester) async {
    final form = (await tester.runAsync(() async {
      await storeTestAssignment(db,
          assignment: 'a-north', orgUnit: 'ou-north', orgUnitName: 'North');
      await storeTestForm(db, householdForm,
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
      final form = await storeHouseholdForm(db, version: 2);
      await storeTestRecord(db,
          id: 'old',
          formId: householdForm,
          version: 1,
          assignment: 'a-north',
          data: householdRecord(households: [household()]));
      await storeTestRecord(db,
          id: 'bad',
          formId: householdForm,
          version: 2,
          assignment: 'a-north',
          data: householdRecord(households: [household()]));
      await db.customStatement(
          "UPDATE data_instances SET form_data = '{broken' WHERE id = 'bad'");
      return form;
    }))!;
    await openSummary(tester, form);

    expect(find.text(S.current.summaryThisPhoneOnly), findsOneWidget);
    expect(find.text(S.current.summaryUnreadable(1)), findsOneWidget);
    expect(find.text(S.current.summaryOlderVersions(1)), findsOneWidget);
    expect(find.text(S.current.summaryNoMarkedFields), findsNothing);
    expect(tester.takeException(), isNull);
    await unmountRecordsScreen(tester);
  });

  testWidgets(
      'a form without marked fields says to sync the configuration, and '
      'still counts its records', (tester) async {
    final form = (await tester.runAsync(() async {
      await storeTestAssignment(db,
          assignment: 'a-north',
          orgUnit: 'ou-north',
          orgUnitName: 'North',
          orgUnitCode: '0412');
      final form = await storeTestForm(db, 'form-plain',
          sections: [testSection('main')],
          fields: [
            testField('txt01', 'note', 'Text', 'main', 'Note',
                showInSummary: false),
          ]);
      for (final id in ['p1', 'p2']) {
        await storeTestRecord(db,
            id: id,
            formId: 'form-plain',
            assignment: 'a-north',
            data: {
              'main': {'note': 'invented'}
            });
      }
      return form;
    }))!;
    await openSummary(tester, form);

    expect(find.text(S.current.summaryNoMarkedFields), findsOneWidget);
    expect(find.text('0412 North'), findsOneWidget);
    expect(find.text('2'), findsWidgets);
    expect(tester.takeException(), isNull);
    await unmountRecordsScreen(tester);
  });

  testWidgets('a quantity split by item shows one column per item',
      (tester) async {
    final form = (await tester.runAsync(() async {
      await storeTestAssignment(db,
          assignment: 'a-north',
          orgUnit: 'ou-north',
          orgUnitName: 'North',
          orgUnitCode: '0412');
      await storeTestOptionSet(db, 'items', {'nets': 'Nets', 'tags': 'Tags'});
      final form = await storeWarehouseForm(db,
          quantityProperties: {'summaryBy': 'category'});
      await storeTestRecord(db,
          id: 'w1',
          formId: warehouseForm,
          assignment: 'a-north',
          data: warehouseRecord(lines: [
            {'category': 'nets', 'quantity': 140},
            {'category': 'tags', 'quantity': 30},
            {'category': 'nets', 'quantity': 10},
          ]));
      return form;
    }))!;
    await openSummary(tester, form, screen: const Size(1280, 640));

    expect(find.text('Quantity: Nets'), findsOneWidget);
    expect(find.text('Quantity: Tags'), findsOneWidget);
    expect(find.text('Quantity'), findsNothing);
    expect(find.text('150'), findsWidgets);
    expect(find.text('30'), findsWidgets);
    expect(find.text('180'), findsNothing, reason: 'never added across items');
    expect(tester.takeException(), isNull);
    await unmountRecordsScreen(tester);
  });
}
