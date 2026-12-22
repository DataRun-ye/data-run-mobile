import 'package:data_table_2/data_table_2.dart';
import 'package:datarunmobile/commons/custom_widgets/choice_sheet.dart';
import 'package:datarunmobile/core/util/contrast.dart';
import 'package:datarunmobile/database/app_database.dart';
import 'package:datarunmobile/database/shared/form_template_model.dart';
import 'package:datarunmobile/database/shared/submission_status.dart';
import 'package:datarunmobile/features/data_instance/presentation/cell_widgets/table_header_label.dart';
import 'package:datarunmobile/di/injection.dart';
import 'package:datarunmobile/features/form/application/form_provider.dart';
import 'package:datarunmobile/features/form_summary/presentation/form_summary_screen.dart';
import 'package:datarunmobile/generated/l10n.dart';
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../support/app_theme.dart';
import '../../support/real_fonts.dart';
import '../../support/records_harness.dart';
import '../../support/summary_controls.dart';

/// The summary's controls on a small phone: one «تصفية وترتيب» button in
/// the bar with a badge, its sheet, a line of the active choices shown only
/// when one is off its default, the search as an icon in the bar, and the
/// "this phone only" note as an ⓘ. The table takes the rest of the screen.
///
/// In real fonts, right to left. Every village, label and value here is
/// invented.
void main() {
  late AppDatabase db;
  const phone = Size(360, 640);

  setUpAll(loadRealFonts);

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

  /// 26 villages of the own team, 24 with one record: the even ones sent,
  /// the odd ones drafts, made on 24 days. A work day, a status and eight
  /// counts in three households each.
  Future<FormTemplateModel> store() async {
    await storeTestTeam(db, 'team-own', code: '7');
    await storeTestOptionSet(db, 'workDays', {'day-1': 'اليوم الأول'});
    for (var v = 1; v <= 26; v++) {
      await storeTestAssignment(db,
          assignment: 'a-$v',
          orgUnit: 'ou-$v',
          orgUnitName: 'قرية $v',
          orgUnitCode: (400 + v).toString().padLeft(4, '0'),
          team: 'team-own');
    }
    final form = await storeTestForm(db, 'form-wide',
        label: 'استمارة التوزيع',
        sections: [
          testSection('main'),
          testSection('households', order: 2),
          testSection('households.rows', repeatable: true, label: 'المنازل'),
        ],
        fields: [
          testField('day01', 'workDay', 'SelectOne', 'main', 'يوم العمل',
              optionSet: 'workDays'),
          testField('sts01', 'status', 'Progress', 'main', 'حالة العمل'),
          for (var i = 1; i <= 8; i++)
            testField('cnt0$i', 'count$i', 'IntegerZeroOrPositive',
                'households.rows', 'عدد الفئة رقم $i'),
        ]);
    for (var v = 1; v <= 24; v++) {
      await storeTestRecord(db,
          id: 'r$v',
          formId: 'form-wide',
          assignment: 'a-$v',
          state:
              v.isEven ? InstanceSyncStatus.synced : InstanceSyncStatus.draft,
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

  Future<void> open(WidgetTester tester, FormTemplateModel form,
      {Widget Function(Widget summary)? around,
      Locale locale = const Locale('ar'),
      Size screen = phone,
      Brightness brightness = Brightness.light}) async {
    final summary =
        FormSummaryScreen(activityId: testActivity, formId: form.id);
    await pumpRecordsScreen(
      tester,
      around == null ? summary : around(summary),
      locale: locale,
      screen: screen,
      theme: withRealFonts(appTheme(brightness: brightness)),
      overrides: [
        formTemplateProvider(formId: form.id).overrideWith((ref) async => form),
      ],
      settle: false,
    );
    await settle(tester);
  }

  void textSize(WidgetTester tester, double scale) {
    tester.platformDispatcher.textScaleFactorTestValue = scale;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
  }

  DataTable2 table(WidgetTester tester) =>
      tester.widget<DataTable2>(find.byType(DataTable2));

  String totalsRecords(WidgetTester tester) {
    final cell = table(tester).rows.first.cells[1].child as Center;
    return (cell.child! as Text).data!;
  }

  Rect tableRect(WidgetTester tester) =>
      tester.getRect(find.byType(DataTable2));

  final appBar = find.byType(AppBar);

  /// The line [text] of the choice sheet open over the summary's sheet.
  Finder inChoiceSheet(String text) => find
      .descendant(
          of: find.byWidgetPredicate((widget) => widget is ChoiceSheet),
          matching: find.textContaining(text))
      .first;

  testWidgets(
      'on a 360 x 640 phone in Arabic at text 1.0, 1.3 and 2.0, the bar holds '
      'the search, the «العرض والتصفية» button and a menu of «مشاركة» and the '
      'ⓘ\'s note, the search in the menu too when the name needs its room, '
      'and the table takes the rest of the screen', (tester) async {
    final form = (await tester.runAsync(store))!;
    for (final scale in [1.0, 1.3, 2.0]) {
      textSize(tester, scale);
      await open(tester, form);
      expect(tester.takeException(), isNull, reason: 'text $scale');
      // Collapsed: the search went into the menu («مشاركة» and the ⓘ's
      // note are there anyway).
      final collapsed =
          find.byKey(const ValueKey('summary-search-open')).evaluate().isEmpty;
      for (final key in [
        if (!collapsed) 'summary-search-open',
        'summary-filters',
        'summary-more',
      ]) {
        final button = find.byKey(ValueKey(key));
        expect(button, findsOneWidget, reason: key);
        expect(find.descendant(of: appBar, matching: button), findsOneWidget,
            reason: '$key in the bar');
        expect(isOnScreen(tester, button, phone), isTrue, reason: key);
        expect(tester.getSize(button).width, greaterThanOrEqualTo(48),
            reason: '$key is a finger wide');
      }
      // Nothing is off its default: no line, no note, no field.
      expect(summaryActiveLine, findsNothing);
      expect(find.text(S.current.summaryThisPhoneOnly), findsNothing);
      expect(find.byKey(const ValueKey('summary-search')), findsNothing);
      final rect = tableRect(tester);
      expect(rect.top, closeTo(tester.getRect(appBar).bottom + 10, 0.5),
          reason: 'the table starts the app\'s small step (10 dp) under the '
              'bar at text $scale');
      expect(rect.bottom, closeTo(phone.height, 0.5),
          reason: 'and ends at the screen\'s foot');
      // ignore: avoid_print
      print('text $scale: table ${rect.height.toStringAsFixed(0)} dp of '
          '${phone.height.toStringAsFixed(0)}, bar '
          '${tester.getRect(appBar).height.toStringAsFixed(0)} dp');
      await unmountRecordsScreen(tester);
    }
  });

  testWidgets(
      'with the keyboard up over a search and a state filter on, at text '
      '1.0, 1.3 and 2.0, nothing overflows and the table shows its header, '
      'its totals and a row; at 2.0, with its headers on two lines, more '
      'than half a row (N4)', (tester) async {
    final form = (await tester.runAsync(store))!;
    for (final scale in [1.0, 1.3, 2.0]) {
      textSize(tester, scale);
      await open(tester, form);
      await openSummaryControls(tester);
      await toggleSummaryState(tester, InstanceSyncStatus.draft);
      await closeSummaryControls(tester);
      // A 260 dp keyboard.
      tester.view.viewInsets = const FakeViewPadding(bottom: 260 * 3);
      addTearDown(tester.view.resetViewInsets);
      await searchSummary(tester, 'قرية 1');
      await summaryFrames(tester);
      expect(tester.takeException(), isNull, reason: 'text $scale');
      // Typing, the line and the search's notice step aside; the badge
      // still counts the filter.
      expect(summaryActiveLine, findsNothing);
      expect(find.text(S.current.summarySearchTotals), findsNothing);
      expect(summaryBadgeCount(tester), 1);

      final t = table(tester);
      final rect = tableRect(tester);
      final needed =
          t.headingRowHeight! + t.dataRowHeight! * (scale < 2 ? 2 : 1.5);
      // ignore: avoid_print
      print('text $scale, keyboard up: table ${rect.height.toStringAsFixed(0)}'
          ' dp; header ${t.headingRowHeight!.toStringAsFixed(0)}, totals '
          'and ${scale < 2 ? 'a' : 'half a'} '
          '${t.dataRowHeight!.toStringAsFixed(0)} dp row need '
          '${needed.toStringAsFixed(0)} dp');
      expect(rect.height, greaterThanOrEqualTo(needed), reason: 'text $scale');
      expect(rect.bottom, closeTo(phone.height - 260, 0.5));

      // The keyboard closed: the line and the notice are back over the
      // search's rows.
      FocusManager.instance.primaryFocus?.unfocus();
      tester.view.resetViewInsets();
      await summaryFrames(tester);
      expect(summaryActiveLine, findsOneWidget);
      expect(find.text(S.current.summarySearchTotals), findsOneWidget);
      expect(find.byKey(const ValueKey('summary-search')), findsOneWidget);
      expect(tester.takeException(), isNull, reason: 'text $scale');
      await unmountRecordsScreen(tester);
    }
  });

  testWidgets(
      'the badge counts the filters that leave records out: the states and '
      'each value; the grouping and the sort count none', (tester) async {
    final form = (await tester.runAsync(store))!;
    await open(tester, form);
    final s = S.current;
    expect(summaryBadgeCount(tester), 0);

    // Grouped by the work day: no record left out.
    await openSummaryControls(tester);
    await tapInSummaryControls(
        tester, find.widgetWithText(RadioListTile<String>, 'يوم العمل'));
    await closeSummaryControls(tester);
    expect(summaryBadgeCount(tester), 0);
    expect(totalsRecords(tester), '24');

    // Every state but drafts, and the work day's value.
    await openSummaryControls(tester);
    await toggleSummaryState(tester, InstanceSyncStatus.draft);
    await tapInSummaryControls(
        tester, find.byKey(const ValueKey('summary-add-filter')));
    await tester.tap(inChoiceSheet('يوم العمل'));
    await summaryFrames(tester);
    await tester.tap(inChoiceSheet('اليوم الأول (24)'));
    await summaryFrames(tester);
    // Applied as chosen: the badge counts them with the sheet still open.
    expect(summaryControlsSheet, findsOneWidget);
    expect(summaryBadgeCount(tester), 2);
    await closeSummaryControls(tester);
    expect(summaryBadgeCount(tester), 2);

    // Each chip's ✕ takes one away.
    Future<void> remove(Finder chip) async {
      await tester.ensureVisible(chip);
      await tester.pump();
      await tester
          .tap(find.descendant(of: chip, matching: find.byIcon(Icons.close)));
      await summaryFrames(tester);
    }

    await remove(find.byKey(const ValueKey('summary-chip-states')));
    expect(summaryBadgeCount(tester), 1);
    await remove(find.byWidgetPredicate((w) =>
        w is InputChip &&
        '${(w.key as ValueKey?)?.value}'.startsWith('summary-chip-value-')));
    expect(summaryBadgeCount(tester), 0);
    expect(totalsRecords(tester), '24');
    expect(find.text('${s.groupBy}: يوم العمل'), findsOneWidget,
        reason: 'the grouping stays');
    expect(tester.takeException(), isNull);
    await unmountRecordsScreen(tester);
  });

  testWidgets(
      'the active-filters line appears with the first choice off its '
      'default, one removable chip each, scrolls sideways, and goes with '
      'the last', (tester) async {
    final form = (await tester.runAsync(store))!;
    await open(tester, form);
    final s = S.current;
    expect(summaryActiveLine, findsNothing);
    final tableTop = tableRect(tester).top;

    // One state left out: the line, with its chip.
    await openSummaryControls(tester);
    await toggleSummaryState(tester, InstanceSyncStatus.draft);
    await closeSummaryControls(tester);
    expect(summaryActiveLine, findsOneWidget);
    expect(summaryChipText(tester, 'summary-chip-states'),
        '${s.status}: ${s.summaryAllBut(s.draft)}');
    expect(totalsRecords(tester), '12');
    expect(tableRect(tester).top, greaterThan(tableTop));

    // Its ✕: every record, and no line.
    await tester.tap(find.descendant(
        of: find.byKey(const ValueKey('summary-chip-states')),
        matching: find.byIcon(Icons.close)));
    await summaryFrames(tester);
    expect(summaryActiveLine, findsNothing);
    expect(totalsRecords(tester), '24');
    expect(tableRect(tester).top, tableTop);

    // Three choices off their defaults: three chips, wider than the phone.
    await openSummaryControls(tester);
    await tapInSummaryControls(
        tester, find.widgetWithText(RadioListTile<String>, 'حالة العمل'));
    await toggleSummaryState(tester, InstanceSyncStatus.synced);
    await tapInSummaryControls(
        tester, find.byKey(const ValueKey('summary-add-filter')));
    await tester.tap(inChoiceSheet('يوم العمل'));
    await summaryFrames(tester);
    await tester.tap(inChoiceSheet('اليوم الأول (24)'));
    await summaryFrames(tester);
    await closeSummaryControls(tester);
    for (final key in [
      'summary-chip-group',
      'summary-chip-states',
    ]) {
      expect(find.byKey(ValueKey(key)), findsOneWidget, reason: key);
    }
    expect(summaryChipText(tester, 'summary-chip-group'),
        '${s.groupBy}: حالة العمل');
    final line = tester.widget<SingleChildScrollView>(find.descendant(
        of: summaryActiveLine, matching: find.byType(SingleChildScrollView)));
    expect(line.scrollDirection, Axis.horizontal);
    final scrollable = tester.state<ScrollableState>(find.descendant(
        of: summaryActiveLine, matching: find.byType(Scrollable)));
    expect(scrollable.position.maxScrollExtent, greaterThan(0),
        reason: 'three chips are wider than 360 dp');

    // Removing the grouping groups by village again, sorted by it.
    await tester
        .ensureVisible(find.byKey(const ValueKey('summary-chip-group')));
    await tester.pump();
    await tester.tap(find.descendant(
        of: find.byKey(const ValueKey('summary-chip-group')),
        matching: find.byIcon(Icons.close)));
    await summaryFrames(tester);
    expect(find.byKey(const ValueKey('summary-chip-group')), findsNothing);
    expect(table(tester).sortColumnIndex, 0,
        reason: 'a new grouping sorts by itself');
    for (final key in ['summary-chip-states']) {
      await tester.ensureVisible(find.byKey(ValueKey(key)));
      await tester.pump();
      await tester.tap(find.descendant(
          of: find.byKey(ValueKey(key)), matching: find.byIcon(Icons.close)));
      await summaryFrames(tester);
    }
    expect(summaryActiveLine, findsOneWidget, reason: 'a value is left');
    await tester.tap(find.descendant(
        of: summaryActiveLine, matching: find.byIcon(Icons.close)));
    await summaryFrames(tester);
    expect(summaryActiveLine, findsNothing);
    expect(totalsRecords(tester), '24');
    expect(tester.takeException(), isNull);
    await unmountRecordsScreen(tester);
  });

  testWidgets(
      'the sheet applies each change as it is made, the summary updating '
      'behind it; closed by «تم», a tap above it, a swipe down or back, it '
      'keeps them all', (tester) async {
    final form = (await tester.runAsync(store))!;
    await open(tester, form);
    final s = S.current;
    String groupHeader() =>
        (table(tester).columns.first.label as TableHeaderLabel).label;

    await openSummaryControls(tester);
    // Behind the open sheet, at once: grouped by the work day.
    await tapInSummaryControls(
        tester, find.widgetWithText(RadioListTile<String>, 'يوم العمل'));
    expect(summaryControlsSheet, findsOneWidget);
    expect(groupHeader(), 'يوم العمل');
    // And the drafts left out: the badge and the totals follow.
    await toggleSummaryState(tester, InstanceSyncStatus.draft);
    expect(summaryControlsSheet, findsOneWidget);
    expect(summaryBadgeCount(tester), 1);
    expect(totalsRecords(tester), '12');
    // Closed by a tap above it: nothing is lost.
    await tester.tapAt(const Offset(180, 20));
    await summaryFrames(tester);
    expect(summaryControlsSheet, findsNothing);
    expect(groupHeader(), 'يوم العمل');
    expect(summaryBadgeCount(tester), 1);
    expect(totalsRecords(tester), '12');

    // Swiped down: kept too.
    await openSummaryControls(tester);
    await tapInSummaryControls(
        tester, find.byKey(const ValueKey('summary-add-filter')));
    await tester.tap(inChoiceSheet('يوم العمل'));
    await summaryFrames(tester);
    await tester.tap(inChoiceSheet('اليوم الأول (24)'));
    await summaryFrames(tester);
    expect(summaryBadgeCount(tester), 2);
    // By its handle, above the sections.
    await tester.flingFrom(
        tester.getRect(find.byType(BottomSheet)).topCenter +
            const Offset(0, 12),
        const Offset(0, 600),
        2000);
    await summaryFrames(tester);
    await summaryFrames(tester);
    expect(summaryControlsSheet, findsNothing);
    expect(summaryBadgeCount(tester), 2);

    // Back: kept too.
    await openSummaryControls(tester);
    await toggleSummaryState(tester, InstanceSyncStatus.draft);
    await tester.binding.handlePopRoute();
    await summaryFrames(tester);
    await summaryFrames(tester);
    expect(summaryControlsSheet, findsNothing);
    expect(summaryBadgeCount(tester), 1);

    // «تم» closes.
    await openSummaryControls(tester);
    expect(
        find.descendant(
            of: find.byKey(const ValueKey('summary-done')),
            matching: find.text(s.sheetDone)),
        findsOneWidget);
    await closeSummaryControls(tester);
    expect(summaryBadgeCount(tester), 1);
    expect(tester.takeException(), isNull);
    await unmountRecordsScreen(tester);
  });

  testWidgets(
      'the bar\'s search opens a field over the bar; emptied, it closes; '
      'back closes the search before the screen', (tester) async {
    final form = (await tester.runAsync(store))!;
    await open(tester, form,
        around: (summary) => Builder(
              builder: (context) => Center(
                child: TextButton(
                  onPressed: () => Navigator.of(context)
                      .push(MaterialPageRoute<void>(builder: (_) => summary)),
                  child: const Text('open'),
                ),
              ),
            ));
    await tester.tap(find.text('open'));
    await settle(tester);
    final field = find.byKey(const ValueKey('summary-search'));
    final title = find.textContaining('استمارة التوزيع');
    expect(title, findsOneWidget);

    await searchSummary(tester, '0403');
    expect(find.descendant(of: appBar, matching: field), findsOneWidget);
    expect(title, findsNothing, reason: 'the field is over the bar');
    expect(table(tester).rows, hasLength(2), reason: 'the totals and 0403');
    // The notice shows once the field lets the focus go.
    expect(find.text(S.current.summarySearchTotals), findsNothing);
    FocusManager.instance.primaryFocus?.unfocus();
    await summaryFrames(tester);
    expect(find.text(S.current.summarySearchTotals), findsOneWidget);

    // Its clear button empties it and closes it.
    await tester.tap(find.byKey(const ValueKey('summary-search-clear')));
    await summaryFrames(tester);
    expect(field, findsNothing);
    expect(title, findsOneWidget);
    expect(totalsRecords(tester), '24');
    expect(find.text(S.current.summarySearchTotals), findsNothing);

    // Opened, left empty: it closes when it loses the focus.
    await tapSummaryBarAction(tester, 'summary-search-open');
    expect(field, findsOneWidget);
    FocusManager.instance.primaryFocus?.unfocus();
    await summaryFrames(tester);
    expect(field, findsNothing);

    // A search kept when the focus leaves; back closes it, then the screen.
    await searchSummary(tester, '0403');
    FocusManager.instance.primaryFocus?.unfocus();
    await summaryFrames(tester);
    expect(field, findsOneWidget);
    await tester.binding.handlePopRoute();
    await summaryFrames(tester);
    expect(field, findsNothing);
    expect(find.byType(FormSummaryScreen), findsOneWidget);
    expect(totalsRecords(tester), '24');
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(find.byType(FormSummaryScreen), findsNothing);
    expect(tester.takeException(), isNull);
    await unmountRecordsScreen(tester);
  });

  testWidgets(
      'the sheet holds no sort and no rolling days: a header tap sorts, and '
      'the sort is kept for the form', (tester) async {
    final form = (await tester.runAsync(store))!;
    await open(tester, form);
    await openSummaryControls(tester);
    for (final key in [
      'summary-sort-column',
      'summary-sort-ascending',
      'summary-sort-descending',
      'summary-day-any',
      'summary-day-today',
    ]) {
      expect(find.byKey(ValueKey(key)), findsNothing, reason: key);
    }
    // No rolling day («اليوم», «هذا الأسبوع»...); grouping by the entry
    // day stays.
    expect(
        find.descendant(
            of: summaryControlsSheet, matching: find.text(S.current.today)),
        findsNothing);
    await closeSummaryControls(tester);

    // The records' column, twice: largest first.
    final records = find.descendant(
        of: find.byType(DataTable2), matching: find.text(S.current.records));
    await tester.tap(records.first);
    await summaryFrames(tester);
    await tester.tap(records.first);
    await summaryFrames(tester);
    expect(table(tester).sortColumnIndex, 1);
    expect(table(tester).sortAscending, isFalse);
    expect(
        appLocator<SharedPreferences>()
            .getString('form_summary.form-wide.sort'),
        contains('"ascending":false'));
    expect(tester.takeException(), isNull);
    await unmountRecordsScreen(tester);
  });

  testWidgets('the ⓘ explains on tap that only this phone\'s records count',
      (tester) async {
    final form = (await tester.runAsync(store))!;
    textSize(tester, 2.0);
    await open(tester, form);
    await tapSummaryBarAction(tester, 'summary-this-phone');
    expect(find.byType(AlertDialog), findsOneWidget);
    expect(find.text(S.current.summaryThisPhoneOnly), findsOneWidget);
    expect(find.text(S.current.summaryThisPhoneOnlyDetail), findsOneWidget);
    expect(tester.takeException(), isNull);
    await tester.tap(find.text(
        MaterialLocalizations.of(tester.element(find.byType(AlertDialog)))
            .closeButtonLabel));
    await summaryFrames(tester);
    expect(find.byType(AlertDialog), findsNothing);
    await unmountRecordsScreen(tester);
  });

  for (final scale in [1.0, 2.0]) {
    testWidgets(
        'at 360 dp and text $scale the sheet is two titled sections, «العرض» '
        'with one round marker per grouping and «التصفية» with an even grid '
        'of check items, a drill-in row and each value with its ✕, over a '
        'fixed footer of «إعادة الضبط» and «تم»', (tester) async {
      final form = (await tester.runAsync(store))!;
      textSize(tester, scale);
      await open(tester, form);
      final s = S.current;
      await openSummaryControls(tester);
      // A value chosen, to show its row.
      await tapInSummaryControls(
          tester, find.byKey(const ValueKey('summary-add-filter')));
      await tester.tap(inChoiceSheet('يوم العمل'));
      await summaryFrames(tester);
      await tester.tap(inChoiceSheet('اليوم الأول (24)'));
      await summaryFrames(tester);
      Finder inSheet(Finder finder) =>
          find.descendant(of: summaryControlsSheet, matching: finder);

      final view = inSheet(find.text(s.summaryView));
      final filter = inSheet(find.text(s.summaryFilter));
      expect(view, findsOneWidget);
      expect(filter, findsOneWidget);
      expect(tester.getRect(view).top, lessThan(tester.getRect(filter).top));
      // «العرض»: one choice, a round marker per grouping, between the
      // titles.
      final groups = inSheet(find.byType(RadioListTile<String>));
      expect(groups, findsNWidgets(4),
          reason: 'the place, the entry day and the two choice fields');
      expect(inSheet(find.byType(RadioGroup<String>)), findsOneWidget);
      expect(inSheet(find.byType(ChoiceChip)), findsNothing);
      // «التصفية»: the states' check items, all one width, two a line at
      // text 1.0 and one at 2.0.
      final checks = inSheet(find.byType(CheckboxListTile));
      expect(checks, findsNWidgets(InstanceSyncStatus.values.length + 1));
      final widths = {
        for (final element in checks.evaluate())
          tester.getSize(find.byWidget(element.widget)).width.round(),
      };
      expect(widths, hasLength(1), reason: 'an even grid: $widths');
      final lines = {
        for (final element in checks.evaluate())
          tester.getRect(find.byWidget(element.widget)).top.round(),
      };
      expect(lines.length, scale == 1.0 ? 4 : 7);
      expect(inSheet(find.byType(FilterChip)), findsNothing);
      // The drill-in row, and the value chosen with its ✕.
      final drill = find.byKey(const ValueKey('summary-add-filter'));
      expect(
          find.descendant(
              of: drill, matching: find.byIcon(Icons.chevron_right)),
          findsOneWidget);
      final value =
          find.byKey(const ValueKey('summary-sheet-value-main.day01'));
      expect(find.descendant(of: value, matching: find.byIcon(Icons.close)),
          findsOneWidget);
      // The footer stays below the sections, scrolled or not.
      final done = find.byKey(const ValueKey('summary-done'));
      final reset = find.byKey(const ValueKey('summary-sheet-reset'));
      for (final at in [view, drill]) {
        await tester.ensureVisible(at);
        await tester.pump();
        expect(isOnScreen(tester, done, phone), isTrue);
        expect(isOnScreen(tester, reset, phone), isTrue);
        expect(find.ancestor(of: done, matching: find.byType(Scrollable)),
            findsNothing,
            reason: 'outside the scroll');
      }
      expect(find.descendant(of: done, matching: find.text(s.sheetDone)),
          findsOneWidget);
      expect(find.descendant(of: reset, matching: find.text(s.reset)),
          findsOneWidget);
      // Its ✕ takes the value away.
      await tester.ensureVisible(value);
      await tester.pump();
      await tester
          .tap(find.descendant(of: value, matching: find.byIcon(Icons.close)));
      await summaryFrames(tester);
      expect(value, findsNothing);
      expect(summaryBadgeCount(tester), 0);
      expect(tester.takeException(), isNull);
      await unmountRecordsScreen(tester);
    });
  }

  testWidgets(
      'the sheet on a 360 dp phone at text 1.0, 1.3 and 2.0: every section '
      'scrolls into view and «تم» always shows', (tester) async {
    final form = (await tester.runAsync(store))!;
    for (final scale in [1.0, 1.3, 2.0]) {
      textSize(tester, scale);
      await open(tester, form);
      await openSummaryControls(tester);
      final done = find.byKey(const ValueKey('summary-done'));
      expect(isOnScreen(tester, done, phone), isTrue, reason: 'text $scale');
      for (final key in [
        'summary-group-orgUnit',
        'summary-state-choice-synced',
        'summary-add-filter',
      ]) {
        final item = find.byKey(ValueKey(key));
        await tester.ensureVisible(item);
        await tester.pump();
        expect(isOnScreen(tester, item, phone), isTrue,
            reason: '$key at text $scale');
        expect(isOnScreen(tester, done, phone), isTrue,
            reason: '«تم» with $key at text $scale');
      }
      expect(tester.takeException(), isNull, reason: 'text $scale');
      await tester.tapAt(const Offset(180, 10));
      await summaryFrames(tester);
      await unmountRecordsScreen(tester);
    }
  });

  testWidgets(
      'on a 360 dp phone at text 1.0, 1.3 and 2.0, right to left and left to '
      'right, the line shows first the chips that leave records out, then '
      'the grouping; «إعادة الضبط» stays whole at its end, '
      'outside the scroll (F1)', (tester) async {
    final form = (await tester.runAsync(store))!;
    for (final (locale, scale) in const [
      (Locale('ar'), 1.0),
      (Locale('ar'), 1.3),
      (Locale('ar'), 2.0),
      (Locale('en'), 1.0),
    ]) {
      final reason = '${locale.languageCode}, text $scale';
      textSize(tester, scale);
      await open(tester, form, locale: locale);
      // Every kind of chip: the grouping kept, then a state and a value set
      // later.
      await openSummaryControls(tester);
      await tapInSummaryControls(
          tester, find.widgetWithText(RadioListTile<String>, 'يوم العمل'));
      await toggleSummaryState(tester, InstanceSyncStatus.draft);
      await tapInSummaryControls(
          tester, find.byKey(const ValueKey('summary-add-filter')));
      await tester.tap(inChoiceSheet('يوم العمل'));
      await summaryFrames(tester);
      await tester.tap(inChoiceSheet('اليوم الأول (24)'));
      await summaryFrames(tester);
      await closeSummaryControls(tester);
      expect(tester.takeException(), isNull, reason: reason);

      final chips = [
        for (final element in find
            .descendant(of: summaryActiveLine, matching: find.byType(InputChip))
            .evaluate())
          '${(element.widget.key! as ValueKey).value}',
      ];
      expect(
          chips,
          [
            'summary-chip-states',
            'summary-chip-value-main.day01',
            'summary-chip-group',
          ],
          reason: '$reason: what leaves records out first');

      // The first chip that leaves records out, and the reset, are whole
      // on the phone before any scroll.
      final first = find.byKey(const ValueKey('summary-chip-states'));
      final reset = find.byKey(const ValueKey('summary-reset'));
      expect(isOnScreen(tester, first, phone), isTrue,
          reason: '$reason: ${tester.getRect(first)}');
      expect(isOnScreen(tester, reset, phone), isTrue,
          reason: '$reason: ${tester.getRect(reset)}');
      expect(tester.getSize(reset).height, greaterThanOrEqualTo(48),
          reason: '$reason: a finger tall');
      // At the line's end edge: left in Arabic, right in English.
      final rtl = locale.languageCode == 'ar';
      final line = tester.getRect(summaryActiveLine);
      final resetRect = tester.getRect(reset);
      if (rtl) {
        expect(resetRect.left, lessThanOrEqualTo(line.left + 8.5),
            reason: reason);
      } else {
        expect(resetRect.right, greaterThanOrEqualTo(line.right - 8.5),
            reason: reason);
      }
      // Outside the scroll: scrolled to its end, the line keeps the reset
      // where it was, and no chip lies under it.
      expect(find.ancestor(of: reset, matching: find.byType(Scrollable)),
          findsNothing,
          reason: reason);
      final scrolling = find.descendant(
          of: summaryActiveLine, matching: find.byType(Scrollable));
      await tester.drag(scrolling, Offset(rtl ? 600 : -600, 0));
      await summaryFrames(tester);
      expect(tester.getRect(reset), resetRect, reason: reason);
      final view = tester.getRect(scrolling);
      expect(
          rtl
              ? view.left >= resetRect.right - 0.5
              : view.right <= resetRect.left + 0.5,
          isTrue,
          reason: '$reason: the chips scroll beside the reset, never under '
              'it ($view, $resetRect)');
      // ignore: avoid_print
      print('$reason: first chip ${tester.getRect(first)}, reset $resetRect');
      await unmountRecordsScreen(tester);
    }
  });

  testWidgets(
      'in the app\'s light and dark themes the sheet\'s choices read as '
      'painted: each label at 4.5:1 or more on the sheet, the chosen round '
      'marker and every ticked box at 3:1 or more, the last state ticked '
      'included (F2)', (tester) async {
    final form = (await tester.runAsync(store))!;

    for (final brightness in Brightness.values) {
      await open(tester, form, brightness: brightness);
      await openSummaryControls(tester);
      final sheetMaterial = tester.widget<Material>(find
          .ancestor(of: summaryControlsSheet, matching: find.byType(Material))
          .first);
      final sheet = sheetMaterial.surfaceTintColor == null
          ? sheetMaterial.color!
          : ElevationOverlay.applySurfaceTint(sheetMaterial.color!,
              sheetMaterial.surfaceTintColor, sheetMaterial.elevation);
      final context = tester.element(summaryControlsSheet);
      final cs = Theme.of(context).colorScheme;
      const chosen = {WidgetState.selected};
      final marker =
          RadioTheme.of(context).fillColor?.resolve(chosen) ?? cs.primary;
      final box =
          CheckboxTheme.of(context).fillColor?.resolve(chosen) ?? cs.primary;
      // Every state but one ticked off: the last stays ticked.
      for (final state in InstanceSyncStatus.displayOrder.skip(1)) {
        await toggleSummaryState(tester, state);
      }
      final items = {
        'the grouping': find.byKey(const ValueKey('summary-group-orgUnit')),
        'every state': find.byKey(const ValueKey('summary-state-all')),
        'the last state': find.byKey(ValueKey(
            'summary-state-choice-${InstanceSyncStatus.displayOrder.first.name}')),
        'a state ticked off': find.byKey(ValueKey(
            'summary-state-choice-${InstanceSyncStatus.displayOrder.last.name}')),
      };
      for (final MapEntry(key: name, value: item) in items.entries) {
        await tester.ensureVisible(item);
        await tester.pump();
        final label = tester
            .renderObject<RenderParagraph>(
                find.descendant(of: item, matching: find.byType(RichText)).last)
            .text
            .style!
            .color!;
        final ratio = contrastRatio(Color.alphaBlend(label, sheet), sheet);
        // ignore: avoid_print
        print('${brightness.name}: $name ${ratio.toStringAsFixed(1)}:1');
        expect(ratio, greaterThanOrEqualTo(4.5),
            reason: '${brightness.name} theme, $name');
      }
      expect(contrastRatio(marker, sheet), greaterThanOrEqualTo(3),
          reason: '${brightness.name}: the chosen marker');
      expect(contrastRatio(box, sheet), greaterThanOrEqualTo(3),
          reason: '${brightness.name}: a ticked box');
      expect(tester.widget<CheckboxListTile>(items['the last state']!).value,
          isTrue);
      await unmountRecordsScreen(tester);
    }
  });

  testWidgets(
      'at text 1.0, 1.3 and 2.0 the badge on the filter button keeps its '
      'size, so it covers no more of the icon than at 1.0 (F3)',
      (tester) async {
    final form = (await tester.runAsync(store))!;
    final covered = <double, double>{};
    for (final scale in [1.0, 1.3, 2.0]) {
      textSize(tester, scale);
      await open(tester, form);
      await openSummaryControls(tester);
      await toggleSummaryState(tester, InstanceSyncStatus.draft);
      await tapInSummaryControls(
          tester, find.byKey(const ValueKey('summary-add-filter')));
      await tester.tap(inChoiceSheet('يوم العمل'));
      await summaryFrames(tester);
      await tester.tap(inChoiceSheet('اليوم الأول (24)'));
      await summaryFrames(tester);
      await closeSummaryControls(tester);
      expect(summaryBadgeCount(tester), 2);
      final label = find.descendant(
          of: find.descendant(
              of: summaryControlsButton, matching: find.byType(Badge)),
          matching: find.text('2'));
      // The disc around the number.
      final disc = tester.getRect(
          find.ancestor(of: label, matching: find.byType(Container)).first);
      final icon = tester.getRect(find.descendant(
          of: summaryControlsButton, matching: find.byType(Icon)));
      final overlap = disc.intersect(icon);
      covered[scale] = overlap.isEmpty
          ? 0
          : overlap.width * overlap.height / (icon.width * icon.height);
      // ignore: avoid_print
      print('text $scale: badge ${disc.size}, icon ${icon.size}, covers '
          '${(covered[scale]! * 100).toStringAsFixed(0)} % of the icon');
      await unmountRecordsScreen(tester);
    }
    for (final scale in [1.3, 2.0]) {
      expect(covered[scale], lessThanOrEqualTo(covered[1.0]! + 0.001),
          reason: 'text $scale');
    }
  });

  testWidgets(
      'under a back button on a 360 dp phone, the form\'s name gets the '
      'width it needs: the search and the ⓘ go into one menu before it is '
      'cut; a longer name is cut at its end, its start shown, and what the '
      'summary covers («كل الأماكن») shows under it, both whole on '
      'long-press (F4, UI pass 2)', (tester) async {
    const names = [
      'الرش بالمبيد',
      'استمارة التوزيع',
      'استمارة استلام وصرف المواد في المخزن الفرعي للمديرية',
    ];
    final forms = (await tester.runAsync(() async {
      final form = await store();
      return [
        for (final name in names)
          FormTemplateModel(
            id: form.id,
            name: form.name,
            label: {'en': name, 'ar': name},
            versionUid: form.versionUid,
            versionNumber: form.versionNumber,
            fields: form.fields,
            sections: form.sections,
          ),
      ];
    }))!;
    final shapes = <(String, double, int), (int, bool, bool)>{};
    // Each name where it shows something: the short ones whole beside the
    // icons, and the long one cut once the icons gave way, at every size.
    for (final (locale, scale, i) in const [
      (Locale('ar'), 1.0, 0),
      (Locale('ar'), 1.0, 1),
      (Locale('ar'), 1.0, 2),
      (Locale('ar'), 1.3, 1),
      (Locale('ar'), 1.3, 2),
      (Locale('ar'), 2.0, 0),
      (Locale('ar'), 2.0, 2),
      (Locale('en'), 1.0, 2),
    ]) {
      final form = forms[i];
      final name = names[i];
      final reason = '«$name», ${locale.languageCode}, text $scale';
      textSize(tester, scale);
      await open(tester, form,
          locale: locale,
          around: (summary) => Builder(
                builder: (context) => Center(
                  child: TextButton(
                    onPressed: () => Navigator.of(context)
                        .push(MaterialPageRoute<void>(builder: (_) => summary)),
                    child: const Text('open'),
                  ),
                ),
              ));
      await tester.tap(find.text('open'));
      await settle(tester);
      expect(tester.takeException(), isNull, reason: reason);
      expect(find.byType(BackButton), findsOneWidget, reason: reason);

      final title = find.byKey(const ValueKey('screen-title'));
      final about = find.byKey(const ValueKey('screen-subtitle'));
      expect(tester.widget<Text>(about).textSpan!.toPlainText(),
          S.current.allPlaces,
          reason: reason);
      expect(tester.getRect(about).bottom,
          lessThanOrEqualTo(tester.getRect(find.byType(AppBar)).bottom),
          reason: '$reason: the context inside the bar');
      final paragraph = tester.renderObject<RenderParagraph>(
          find.descendant(of: title, matching: find.byType(RichText)));
      final line = paragraph.getMaxIntrinsicHeight(double.infinity);
      final lines = (paragraph.size.height / line).round();
      final oneLine = paragraph.getMaxIntrinsicWidth(double.infinity);
      final whole = lines == 1
          ? oneLine <= paragraph.size.width + 0.5
          : !paragraph.didExceedMaxLines;
      // Collapsed: the search went into the menu («مشاركة» and the ⓘ's
      // note are there anyway).
      final collapsed =
          find.byKey(const ValueKey('summary-search-open')).evaluate().isEmpty;
      final bar = tester.getRect(find.byType(AppBar));
      // ignore: avoid_print
      print('$reason: title ${tester.getSize(title).width.toStringAsFixed(0)}'
          ' dp, needs ${oneLine.toStringAsFixed(0)}'
          ' on one line; $lines line(s); ${whole ? 'whole' : 'cut'}; '
          '${collapsed ? 'search and ⓘ in the menu' : 'three icons'}');

      // The filter button and its badge always stay in the bar.
      expect(
          find.descendant(
              of: find.byType(AppBar), matching: summaryControlsButton),
          findsOneWidget,
          reason: reason);
      // The icons give way before the name is cut.
      if (!whole) expect(collapsed, isTrue, reason: '$reason: cut first');
      if (collapsed) {
        expect(find.byKey(const ValueKey('summary-more')), findsOneWidget);
      }
      if (collapsed && i == 2) {
        await tester.tap(find.byKey(const ValueKey('summary-more')));
        await summaryFrames(tester);
        expect(
            find.byKey(const ValueKey('summary-search-open')), findsOneWidget);
        expect(
            find.byKey(const ValueKey('summary-this-phone')), findsOneWidget);
        await tester.tapAt(const Offset(180, 400));
        await summaryFrames(tester);
      }
      if (!collapsed) {
        expect(lines, 1, reason: reason);
        expect(whole, isTrue, reason: reason);
      }
      // A name cut on one line shows its start: only its end is cut.
      if (lines == 1 && !whole) {
        final start = paragraph
            .getOffsetForCaret(const TextPosition(offset: 0), Rect.zero)
            .dx;
        expect(start, inInclusiveRange(-0.5, paragraph.size.width + 0.5),
            reason: '$reason: its start at $start, the title '
                '${paragraph.size.width} wide');
      }
      // One line, over the context's.
      expect(lines, 1, reason: reason);
      expect(paragraph.size.height, lessThanOrEqualTo(bar.height + 0.5),
          reason: '$reason: inside the bar');
      // The whole name on long-press.
      expect(
          tester
              .widget<Tooltip>(find
                  .ancestor(of: title, matching: find.byType(Tooltip))
                  .first)
              .message,
          contains(name),
          reason: reason);
      shapes[(locale.languageCode, scale, i)] = (lines, whole, collapsed);
      await unmountRecordsScreen(tester);
    }
    // In the smaller title style over its context line, the two short
    // names are whole beside the three icons at every size; the long one
    // pushes the search and the ⓘ into the menu, then is cut at its end.
    for (final scale in [1.0, 2.0]) {
      expect(shapes[('ar', scale, 0)], (1, true, false), reason: '$scale');
    }
    expect(shapes[('ar', 1.0, 1)], (1, true, false));
    expect(shapes[('ar', 1.3, 1)], (1, true, false));
    for (final shape in [
      ('ar', 1.0, 2),
      ('ar', 1.3, 2),
      ('ar', 2.0, 2),
      ('en', 1.0, 2),
    ]) {
      expect(shapes[shape], (1, false, true), reason: '$shape');
    }
  });
}
