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
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../support/records_harness.dart';
import '../../support/summary_forms.dart';
import '../../support/summary_table.dart';

/// The summary's table builds only the rows and columns in view: the
/// place column stays at the start edge and the header and the totals at
/// the top while the rest scrolls; the pager shows another page of the
/// same table; a tap on any cell of a row opens its records.
///
/// Every village and value here is invented.
void main() {
  late AppDatabase db;
  const villages = 120;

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

  Future<void> settle(WidgetTester tester) async {
    for (var i = 0; i < 8; i++) {
      await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 50)));
      await tester.pump(const Duration(milliseconds: 20));
    }
  }

  /// [villages] villages where the form can be made, the first three with
  /// one record each.
  Future<FormTemplateModel> store() async {
    await storeTestTeam(db, 'team-own', code: '7');
    await storeTestOptionSet(db, 'workDays', {'d1': 'Day one'});
    for (var v = 1; v <= villages; v++) {
      await storeTestAssignment(db,
          assignment: 'a-$v',
          orgUnit: 'ou-$v',
          orgUnitName: 'Village $v',
          orgUnitCode: '${1000 + v}',
          team: 'team-own');
    }
    final form = await storeHouseholdForm(db);
    await grantTestForm(
        db, householdForm, [for (var v = 1; v <= villages; v++) 'a-$v']);
    for (var v = 1; v <= 3; v++) {
      await storeTestRecord(db,
          id: 'r$v',
          formId: householdForm,
          assignment: 'a-$v',
          state: InstanceSyncStatus.synced,
          data: householdRecord(workDay: 'd1', households: [
            household(population: 10 * v, nets: v, weight: 0.5),
          ]));
    }
    return form;
  }

  Future<void> open(WidgetTester tester, FormTemplateModel form,
      {required Locale locale}) async {
    await pumpRecordsScreen(
      tester,
      FormSummaryScreen(activityId: testActivity, formId: form.id),
      locale: locale,
      screen: const Size(360, 640),
      overrides: [
        formTemplateProvider(formId: form.id).overrideWith((ref) async => form),
      ],
      settle: false,
    );
    await settle(tester);
  }

  /// The group cell of the [row]th row of the page (1 is the first under
  /// the totals), as the table is given it.
  Finder rowCell(WidgetTester tester, int row) =>
      find.byKey(summaryCell(tester, row, 0).key!);

  /// The page's rows the table has built.
  int rowsBuilt() => find
      .byWidgetPredicate((widget) =>
          widget.key is ValueKey<String> &&
          (widget.key! as ValueKey<String>).value.startsWith('summary-row-'))
      .evaluate()
      .length;

  ScrollController sideways(WidgetTester tester) =>
      summaryTable(tester).horizontalController!;
  ScrollController down(WidgetTester tester) =>
      summaryTable(tester).verticalController!;

  for (final (locale, rtl) in [
    (const Locale('ar'), true),
    (const Locale('en'), false)
  ]) {
    testWidgets(
        '${rtl ? 'right to left' : 'left to right'}: the table starts at the '
        '${rtl ? 'right' : 'left'} edge; the place column stays there and '
        'the header and the totals at the top while the rest scrolls',
        (tester) async {
      final form = (await tester.runAsync(store))!;
      await open(tester, form, locale: locale);
      expect(tester.takeException(), isNull);
      final s = S.current;

      // From the start edge: the place column, then the records.
      final placeHeader = find.byTooltip(s.place);
      final recordsHeader = find.byTooltip(s.records);
      final placeAt = tester.getRect(placeHeader);
      final recordsAt = tester.getRect(recordsHeader);
      if (rtl) {
        expect(placeAt.right, closeTo(360, 0.5));
        expect(recordsAt.right, closeTo(placeAt.left, 0.5));
      } else {
        expect(placeAt.left, closeTo(0, 0.5));
        expect(recordsAt.left, closeTo(placeAt.right, 0.5));
      }
      final totals = find.byKey(const ValueKey('summary-totals'));
      final totalsAt = tester.getRect(totals);
      expect(totalsAt.top, greaterThanOrEqualTo(placeAt.bottom));

      // Sideways toward the end: the place column stays, the records
      // move under it.
      final firstRow = rowCell(tester, 1);
      final firstRowAt = tester.getRect(firstRow);
      expect(sideways(tester).position.maxScrollExtent, greaterThan(60));
      sideways(tester).jumpTo(60);
      await tester.pump();
      expect(tester.getRect(placeHeader), placeAt);
      expect(tester.getRect(firstRow), firstRowAt);
      expect(tester.getRect(totals), totalsAt);
      // The records toward the start, under the place column.
      expect(tester.getRect(recordsHeader).left,
          closeTo(recordsAt.left + (rtl ? 60 : -60), 0.5));

      // Down: the header and the totals stay; a later row comes into view
      // and the first leaves.
      final sixth = rowCell(tester, 6);
      final sixthAt = tester.getRect(sixth);
      down(tester).jumpTo(200);
      await tester.pump();
      expect(tester.getRect(placeHeader), placeAt);
      expect(tester.getRect(totals), totalsAt);
      expect(tester.getRect(sixth).top, closeTo(sixthAt.top - 200, 0.5));
      down(tester).jumpTo(down(tester).position.maxScrollExtent);
      await tester.pump();
      expect(firstRow, findsNothing, reason: 'scrolled far past');
      expect(rowCell(tester, 50), findsOneWidget);
      expect(tester.getRect(totals), totalsAt);
      expect(tester.takeException(), isNull);
      await unmountRecordsScreen(tester);
    });
  }

  testWidgets(
      'a page of 50 rows builds the rows in view; the pager shows the next '
      'page of the same table, from its top', (tester) async {
    final form = (await tester.runAsync(store))!;
    await open(tester, form, locale: const Locale('en'));
    final localizations = MaterialLocalizations.of(
        tester.element(find.byType(FormSummaryScreen)));

    expect(summaryTable(tester).rowCount, 1 + 50, reason: 'the totals');
    expect(rowsBuilt(), inExclusiveRange(0, 50));
    expect(rowCell(tester, 50), findsNothing, reason: 'not in view');
    final firstOfPage1 = summaryCell(tester, 1, 0).key;

    down(tester).jumpTo(300);
    await tester.pump();
    await tester.tap(find.byTooltip(localizations.nextPageTooltip));
    await settle(tester);
    expect(find.text(localizations.pageRowsInfoTitle(51, 100, villages, false)),
        findsOneWidget);
    expect(summaryTable(tester).rowCount, 1 + 50);
    expect(summaryCell(tester, 1, 0).key, isNot(firstOfPage1));
    expect(down(tester).offset, 0, reason: 'the new page from its top');
    expect(rowCell(tester, 1), findsOneWidget);

    await tester.tap(find.byTooltip(localizations.lastPageTooltip));
    await settle(tester);
    expect(
        find.text(
            localizations.pageRowsInfoTitle(101, villages, villages, false)),
        findsOneWidget);
    expect(summaryTable(tester).rowCount, 1 + villages - 100);
    expect(tester.takeException(), isNull);
    await unmountRecordsScreen(tester);
  });

  testWidgets(
      'a tap on a number cell of a row opens that row\'s records, as a tap '
      'on its place does', (tester) async {
    final form = (await tester.runAsync(store))!;
    await open(tester, form, locale: const Locale('ar'));

    // Village 2's records cell: in its row, under the records header.
    final village = find.byKey(const ValueKey('summary-row-ou-2'));
    final records = find.byTooltip(S.current.records);
    await tester.tapAt(
        Offset(tester.getCenter(records).dx, tester.getCenter(village).dy));
    await settle(tester);
    expect(find.byType(TableScreen), findsOneWidget);
    expect(
        tester
            .widget<TableScreen>(find.byType(TableScreen))
            .recordIds!
            .toList(),
        ['r2']);
    expect(tester.takeException(), isNull);
    await unmountRecordsScreen(tester);
  });

  testWidgets(
      'a screen reader hears each row as one node: its place, then each '
      'header and value, the states by name; the node opens the row\'s '
      'records', (tester) async {
    final semantics = tester.ensureSemantics();
    final form = (await tester.runAsync(store))!;
    await open(tester, form, locale: const Locale('en'));
    final s = S.current;
    final table = summaryTable(tester);
    final headers = [
      for (final column in table.columns.skip(1)) column.tooltip!,
    ];

    // Village 2: one record, sent, of 20 people and 2 nets.
    final village = find.bySemanticsLabel(RegExp('^Village 2, 1002, '));
    expect(village, findsOneWidget);
    final label = tester.getSemantics(village).label;
    expect(label, startsWith('Village 2, 1002, ${headers.first}: 1, '));
    for (final header in headers) {
      expect(label, contains('$header: '));
    }
    expect(label, contains('Population: 20'));
    expect(label, endsWith('${headers.last}: ${s.sent} 1'));
    expect(tester.getSemantics(village), isSemantics(hasTapAction: true));
    // Its number cells add no node of their own.
    expect(find.bySemanticsLabel('20'), findsNothing);

    // A village without a record: its 0, and its states' 0.
    final empty = find.bySemanticsLabel(RegExp('^Village 5, 1005, '));
    expect(
        tester.getSemantics(empty).label,
        allOf(
            contains('${headers.first}: 0, '), endsWith('${headers.last}: 0')));

    tester.semantics.tap(find.semantics.byLabel(RegExp('^Village 2, 1002, ')));
    await settle(tester);
    expect(
        tester
            .widget<TableScreen>(find.byType(TableScreen))
            .recordIds!
            .toList(),
        ['r2']);
    semantics.dispose();
    await unmountRecordsScreen(tester);
  });
}
