import 'package:datarunmobile/app/stacked/app.router.dart';
import 'package:datarunmobile/commons/custom_widgets/choice_sheet.dart';
import 'package:datarunmobile/data/record_placement.dart';
import 'package:datarunmobile/database/app_database.dart';
import 'package:datarunmobile/database/shared/form_template_model.dart';
import 'package:datarunmobile/database/shared/submission_status.dart';
import 'package:datarunmobile/di/injection.dart';
import 'package:datarunmobile/features/data_instance/application/submission_table_service.dart';
import 'package:datarunmobile/features/data_instance/application/table.providers.dart';
import 'package:datarunmobile/features/data_instance/presentation/table_screen.dart';
import 'package:datarunmobile/features/form/application/form_provider.dart';
import 'package:datarunmobile/features/form_summary/presentation/form_summary_screen.dart';
import 'package:datarunmobile/generated/l10n.dart';
import 'package:drift/drift.dart' show Value;
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:stacked_services/stacked_services.dart';

import '../../support/app_theme.dart';
import '../../support/place_finders.dart';
import '../../support/records_harness.dart';
import '../../support/records_table.dart';
import '../../support/summary_controls.dart';
import '../../support/summary_forms.dart';

/// "Add" on the records table a summary row opens: on the place's one
/// assignment its records belong to, or on one picked from the assignments
/// the list would offer the form on.
///
/// Every village, team and value here is invented.
void main() {
  late AppDatabase db;
  late _RecordingNavigation navigation;

  setUp(() async {
    await appLocator.reset();
    SharedPreferences.setMockInitialValues({});
    db = AppDatabase(executor: NativeDatabase.memory(), userId: 'test-user');
    await registerRecordsServices(db);
    navigation = _RecordingNavigation();
    appLocator.registerSingleton<NavigationService>(navigation);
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

  Future<void> grant(String assignment, {bool add = true}) =>
      db.into(db.assignmentForms).insert(AssignmentFormsCompanion.insert(
          assignment: assignment,
          form: householdForm,
          canAddSubmissions: Value(add)));

  Future<void> record(String id, String assignment, {int day = 1}) =>
      storeTestRecord(db,
          id: id,
          formId: householdForm,
          assignment: assignment,
          state: InstanceSyncStatus.synced,
          createdDate: DateTime.utc(2026, 5, day, 9),
          data: householdRecord(households: [household()]));

  /// North and South, each one assignment of the own team; East held by
  /// the own team and a managed one; Closed disabled; Other granted
  /// another form only.
  Future<FormTemplateModel> store() async {
    await storeTestTeam(db, 'team-own', code: '7');
    final form = await storeHouseholdForm(db);
    for (final (assignment, orgUnit, name, code, team, disabled) in [
      ('a-north', 'ou-north', 'الشمال', '0412', 'team-own', false),
      ('a-south', 'ou-south', 'الجنوب', '0413', 'team-own', false),
      ('a-east-7', 'ou-east', 'الشرق', '0415', 'team-own', false),
      ('a-east-9', 'ou-east', 'الشرق', '0415', 'team-9', false),
      ('a-closed', 'ou-closed', 'المغلقة', '0416', 'team-own', true),
      ('a-other', 'ou-other', 'الأخرى', '0417', 'team-own', false),
    ]) {
      await storeTestAssignment(db,
          assignment: assignment,
          orgUnit: orgUnit,
          orgUnitName: name,
          orgUnitCode: code,
          team: team,
          disabled: disabled);
      if (assignment != 'a-other') await grant(assignment);
    }
    await record('r-north', 'a-north');
    await record('r-south', 'a-south', day: 2);
    await record('r-east-7', 'a-east-7');
    await record('r-east-9', 'a-east-9');
    await record('r-closed', 'a-closed');
    return form;
  }

  Future<void> openSummary(WidgetTester tester, FormTemplateModel form,
      {Size screen = const Size(360, 640)}) async {
    await pumpRecordsScreen(
      tester,
      FormSummaryScreen(activityId: testActivity, formId: form.id),
      locale: const Locale('ar'),
      screen: screen,
      overrides: [
        formTemplateProvider(formId: form.id).overrideWith((ref) async => form),
      ],
      settle: false,
    );
    await settle(tester);
  }

  /// Taps the row named [label] and waits for its records table.
  Future<void> openRow(WidgetTester tester, String label) async {
    await tester.tap(findShown(label).first);
    await settle(tester);
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.byType(TableScreen), findsOneWidget);
  }

  Future<void> groupByEntryDay(WidgetTester tester) async {
    await groupSummaryBy(tester, S.current.entryDay);
    await settle(tester, rounds: 3);
  }

  Finder addFinder() => find.byTooltip(S.current.newRecord);

  /// [store], plus West, one assignment of the own team, and Hill, held by
  /// the own team and a managed one: both granted the form, neither with a
  /// record.
  Future<FormTemplateModel> storeWithEmptyPlaces() async {
    final form = await store();
    for (final (assignment, orgUnit, name, code, team) in [
      ('a-west', 'ou-west', 'الغرب', '0418', 'team-own'),
      ('a-hill-7', 'ou-hill', 'التل', '0419', 'team-own'),
      ('a-hill-9', 'ou-hill', 'التل', '0419', 'team-9'),
    ]) {
      await storeTestAssignment(db,
          assignment: assignment,
          orgUnit: orgUnit,
          orgUnitName: name,
          orgUnitCode: code,
          team: team);
      await grant(assignment);
    }
    return form;
  }

  testWidgets(
      'the summary\'s "+" adds a record anywhere the form can be made: the '
      'place picker, the places worked today first, then by label; the pick '
      'opens the form', (tester) async {
    final form = (await tester.runAsync(() async {
      final form = await storeWithEmptyPlaces();
      await storeTestRecord(db,
          id: 'r-today',
          formId: householdForm,
          assignment: 'a-south',
          createdDate: DateTime.now().toUtc(),
          data: householdRecord(households: [household()]));
      return form;
    }))!;
    // Tall enough for the sheet to build its seven lines.
    await openSummary(tester, form, screen: const Size(360, 1000));

    final add = find.byTooltip(S.current.newRecord);
    expect(add, findsOneWidget);
    await tester.tap(add);
    await settle(tester, rounds: 3);
    await tester.pumpAndSettle();

    final sheet = find.byType(ChoiceSheet<String>);
    expect(sheet, findsOneWidget);
    final lines = [
      for (final tile in tester.widgetList<ListTile>(
          find.descendant(of: sheet, matching: find.byType(ListTile))))
        plainText(tile.title),
    ];
    expect(lines.first, '0413 الجنوب', reason: 'worked today');
    expect(lines.skip(1), [
      '0412 الشمال',
      '0415 الشرق',
      '0415 الشرق',
      '0418 الغرب',
      '0419 التل',
      '0419 التل',
    ]);
    await tester
        .tap(find.descendant(of: sheet, matching: findShown('0418 الغرب')));
    await settle(tester, rounds: 3);
    await tester.pumpAndSettle();
    expect(navigation.opened, [(householdForm, 'a-west')]);
    expect(navigation.placePicked, [true]);
    await unmountRecordsScreen(tester);
  });

  for (final brightness in Brightness.values) {
    testWidgets(
        'the summary\'s floating "+" and its records table\'s are the home '
        'card\'s "+": the tonal fill and its "on" colour, named «إضافة سجل», '
        'in the ${brightness.name} theme', (tester) async {
      final form = (await tester.runAsync(store))!;
      final theme = appTheme(brightness: brightness);
      final cs = theme.colorScheme;
      await pumpRecordsScreen(
        tester,
        FormSummaryScreen(activityId: testActivity, formId: form.id),
        locale: const Locale('ar'),
        screen: const Size(360, 640),
        theme: theme,
        overrides: [
          formTemplateProvider(formId: form.id)
              .overrideWith((ref) async => form),
        ],
        settle: false,
      );
      await settle(tester);

      void expectTonal(String where) {
        final add = find.byTooltip(S.current.newRecord);
        expect(add, findsOneWidget, reason: where);
        final fill = tester
            .widget<Material>(find
                .descendant(
                    of: find.byType(FloatingActionButton),
                    matching: find.byType(Material))
                .first)
            .color;
        final icon = tester
            .widget<RichText>(find.descendant(
                of: find.byIcon(Icons.add), matching: find.byType(RichText)))
            .text
            .style!
            .color;
        expect(fill, cs.secondaryContainer, reason: '$where: its fill');
        expect(icon, cs.onSecondaryContainer, reason: '$where: its icon');
      }

      expectTonal('the summary');
      await openRow(tester, '0412 الشمال');
      expectTonal('the records table');
      await unmountRecordsScreen(tester);
    });
  }

  testWidgets(
      'a form granted nowhere to add shows no "+" in its summary; its '
      'records still open', (tester) async {
    final form = (await tester.runAsync(() async {
      final form = await store();
      await db.update(db.assignmentForms).write(const AssignmentFormsCompanion(
          canAddSubmissions: Value(false), canViewSubmissions: Value(true)));
      return form;
    }))!;
    await openSummary(tester, form);

    expect(find.byTooltip(S.current.newRecord), findsNothing);
    await openRow(tester, '0412 الشمال');
    await unmountRecordsScreen(tester);
  });

  testWidgets(
      'an empty place row held by one assignment: a tap starts a record '
      'there at once, and the form may ask about the place', (tester) async {
    final form = (await tester.runAsync(storeWithEmptyPlaces))!;
    await openSummary(tester, form);

    await tester.tap(findShown('0418 الغرب'));
    await settle(tester, rounds: 3);
    await tester.pumpAndSettle();

    expect(find.byType(TableScreen), findsNothing,
        reason: 'an empty row has no records to open');
    expect(find.byType(ChoiceSheet<String>), findsNothing);
    expect(navigation.opened, [(householdForm, 'a-west')]);
    expect(navigation.placePicked, [false],
        reason: 'no sheet named the place: the place question applies');
    expect(tester.takeException(), isNull);
    await unmountRecordsScreen(tester);
  });

  testWidgets(
      'under a filter or a search, a row with no record kept starts nothing: '
      'a tap says no record there matches, a place holding records or none',
      (tester) async {
    final form = (await tester.runAsync(storeWithEmptyPlaces))!;
    await openSummary(tester, form);
    final noMatch = find.text(S.current.summaryRowNoMatch);

    Future<void> tapRow(String label) async {
      await tester.tap(findShown(label).first);
      await settle(tester, rounds: 3);
      await tester.pump(const Duration(milliseconds: 400));
    }

    // Every record here is sent: with «تم الإرسال» left out, North's one
    // record is filtered out and its row reads 0.
    await openSummaryControls(tester);
    await toggleSummaryState(tester, InstanceSyncStatus.synced);
    await closeSummaryControls(tester);
    for (final place in ['0412 الشمال', '0418 الغرب']) {
      await tapRow(place);
      expect(noMatch, findsOneWidget, reason: place);
      expect(find.byType(TableScreen), findsNothing, reason: place);
      expect(find.byType(ChoiceSheet<String>), findsNothing, reason: place);
      expect(navigation.opened, isEmpty,
          reason: '$place: no record is started under a filter');
      ScaffoldMessenger.of(tester.element(find.byType(FormSummaryScreen)))
          .removeCurrentSnackBar();
      await tester.pump(const Duration(milliseconds: 400));
    }

    // A search alone, the states all kept again.
    await openSummaryControls(tester);
    await tester.tap(find.byKey(const ValueKey('summary-sheet-reset')));
    await summaryFrames(tester);
    await tapSummaryBarAction(tester, 'summary-search-open');
    await tester.enterText(
        find.byKey(const ValueKey('summary-search')), 'الغرب');
    await summaryFrames(tester);
    await tapRow('0418 الغرب');
    expect(noMatch, findsOneWidget, reason: 'under a search');
    expect(navigation.opened, isEmpty);

    expect(tester.takeException(), isNull);
    await unmountRecordsScreen(tester);
  });

  testWidgets(
      'filters or a search that keep no record say so above the table, '
      'which keeps its headers and totals line; none set, or one keeping a '
      'record, says nothing', (tester) async {
    final form = (await tester.runAsync(storeWithEmptyPlaces))!;
    await openSummary(tester, form);
    final empty = find.byKey(const ValueKey('summary-no-record-matches'));
    expect(empty, findsNothing, reason: 'nothing narrows the summary');

    // Every record here is sent: with «تم الإرسال» left out none is kept.
    await openSummaryControls(tester);
    await toggleSummaryState(tester, InstanceSyncStatus.synced);
    await closeSummaryControls(tester);
    expect(empty, findsOneWidget);
    expect(
        find.descendant(
            of: empty, matching: find.text(S.current.summaryNoRecordMatches)),
        findsOneWidget);
    expect(find.byKey(const ValueKey('summary-totals')), findsOneWidget,
        reason: 'the table keeps its totals line, at 0');

    // A search alone, the states all kept again: one that keeps only an
    // empty place keeps no record; one that keeps North keeps its record.
    await openSummaryControls(tester);
    await tester.tap(find.byKey(const ValueKey('summary-sheet-reset')));
    await summaryFrames(tester);
    expect(empty, findsNothing, reason: 'reset');
    await tapSummaryBarAction(tester, 'summary-search-open');
    await tester.enterText(
        find.byKey(const ValueKey('summary-search')), 'الغرب');
    await summaryFrames(tester);
    expect(empty, findsOneWidget, reason: 'a search keeping an empty place');
    await tester.enterText(
        find.byKey(const ValueKey('summary-search')), 'الشمال');
    await summaryFrames(tester);
    expect(empty, findsNothing, reason: 'a search keeping a record');

    expect(tester.takeException(), isNull);
    await unmountRecordsScreen(tester);
  });

  testWidgets(
      'a double tap on the summary\'s "+", on an empty row or on a records '
      'table\'s "+" opens one place picker, none left behind it',
      (tester) async {
    final form = (await tester.runAsync(storeWithEmptyPlaces))!;
    await openSummary(tester, form, screen: const Size(360, 1000));
    final sheet = find.byType(ChoiceSheet<String>);

    Future<void> twice(Finder target, {required String pick}) async {
      await tester.tap(target.first);
      await tester.tap(target.first);
      await settle(tester, rounds: 3);
      await tester.pumpAndSettle();
      expect(sheet, findsOneWidget, reason: '$target');
      await tester
          .tap(find.descendant(of: sheet, matching: findShown(pick)).first);
      await settle(tester, rounds: 3);
      await tester.pumpAndSettle();
      expect(sheet, findsNothing,
          reason: '$target: no second picker behind the first');
    }

    await twice(find.byKey(const ValueKey('summary-add')), pick: '0418 الغرب');
    expect(navigation.opened, [(householdForm, 'a-west')]);
    // Hill: an empty row two teams hold.
    await twice(findShown('0419 التل'), pick: '0419 التل');
    expect(navigation.opened, hasLength(2));
    // East's records, two teams.
    await openRow(tester, '0415 الشرق');
    await twice(addFinder(), pick: '0415 الشرق');
    expect(navigation.opened, hasLength(3));
    expect(tester.takeException(), isNull);
    await unmountRecordsScreen(tester);
  });

  testWidgets(
      'an empty place row held by two teams: a tap offers both, by place and '
      'team; the pick starts without asking again', (tester) async {
    final form = (await tester.runAsync(storeWithEmptyPlaces))!;
    await openSummary(tester, form);

    await tester.tap(findShown('0419 التل'));
    await settle(tester, rounds: 3);
    await tester.pumpAndSettle();

    final sheet = find.byType(ChoiceSheet<String>);
    expect(sheet, findsOneWidget);
    final lines = find.descendant(of: sheet, matching: find.byType(ListTile));
    expect(lines, findsNWidgets(2), reason: 'Hill\'s two assignments only');
    expect(navigation.opened, isEmpty);

    await tester.tap(lines.last);
    await settle(tester, rounds: 3);
    await tester.pumpAndSettle();
    expect(navigation.opened.single.$2, anyOf('a-hill-7', 'a-hill-9'));
    expect(navigation.placePicked, [true]);
    await unmountRecordsScreen(tester);
  });

  testWidgets(
      'a village held by one assignment: add opens the form on it at once',
      (tester) async {
    final form = (await tester.runAsync(store))!;
    await openSummary(tester, form);
    await openRow(tester, '0412 الشمال');

    await tester.tap(addFinder());
    await settle(tester, rounds: 3);
    await tester.pumpAndSettle();

    expect(tester.widget<TableScreen>(find.byType(TableScreen)).titlePlace,
        'ou-north',
        reason: 'a place\'s row names its place while its records stay');
    expect(find.byType(ChoiceSheet<String>), findsNothing);
    expect(navigation.opened, [(householdForm, 'a-north')]);
    expect(navigation.placePicked, [false],
        reason: 'no sheet named the place: the form may ask');
    expect(tester.takeException(), isNull);
    await unmountRecordsScreen(tester);
  });

  testWidgets(
      'a record added from a row\'s records shows on that table with them, '
      'and no other record does', (tester) async {
    final form = (await tester.runAsync(store))!;
    await openSummary(tester, form);
    await openRow(tester, '0412 الشمال');
    Future<int> shown() async {
      final container =
          ProviderScope.containerOf(tester.element(find.byType(TableScreen)));
      final screen = tester.widget<TableScreen>(find.byType(TableScreen));
      final filter = container.read(dataInstanceFilterProvider(
          formId: householdForm, recordIds: screen.recordIds));
      final page = (await tester.runAsync(() =>
          appLocator<SubmissionTableService>()
              .fetchByFilter(filter, page: 0, pageSize: 50)))!;
      return page.totalCount;
    }

    expect(await shown(), 1);
    await tester.tap(addFinder());
    await settle(tester, rounds: 3);
    await tester.pumpAndSettle();
    expect(navigation.opened, [(householdForm, 'a-north')]);

    // The form saves its new record, as the bootstrapper makes it now.
    await tester.runAsync(() => storeTestRecord(db,
        id: 'r-new',
        formId: householdForm,
        assignment: 'a-north',
        createdDate: DateTime.now().toUtc(),
        data:
            householdRecord(households: [household(population: 77, nets: 3)])));
    await settle(tester);
    expect(await shown(), 2);
    await scrollRecordsToColumn(tester, 'Population');
    expect(find.text('77'), findsOneWidget);
    // South's record, made before, stays out.
    expect(findShown('0413 الجنوب'), findsNothing);
    await unmountRecordsScreen(tester);
  });

  testWidgets(
      'a village held by two teams, records in both: add offers the two, by '
      'village and team, and opens the one picked', (tester) async {
    final form = (await tester.runAsync(store))!;
    await openSummary(tester, form);
    await openRow(tester, '0415 الشرق');

    await tester.tap(addFinder());
    await settle(tester, rounds: 3);
    await tester.pumpAndSettle();
    final sheet = find.byType(ChoiceSheet<String>);
    final lines = find.descendant(of: sheet, matching: find.byType(ListTile));
    expect(lines, findsNWidgets(2));
    expect(find.descendant(of: sheet, matching: findShown('0415 الشرق')),
        findsNWidgets(2));
    expect(navigation.opened, isEmpty);

    await tester.tap(lines.last);
    await tester.pumpAndSettle();
    expect(navigation.opened, hasLength(1));
    expect(navigation.opened.single.$2, anyOf('a-east-7', 'a-east-9'));
    expect(navigation.placePicked, [true],
        reason: 'the sheet named the place: the form does not ask again');
    await unmountRecordsScreen(tester);
  });

  testWidgets(
      'a place two teams hold, its records on one: add offers both, by the '
      'picker\'s one rule (code, name, then team), and opens nothing unseen',
      (tester) async {
    final form = (await tester.runAsync(() async {
      final form = await store();
      await (db.delete(db.dataInstances)..where((r) => r.id.equals('r-east-9')))
          .go();
      return form;
    }))!;
    await openSummary(tester, form);
    await openRow(tester, '0415 الشرق');

    await tester.tap(addFinder());
    await settle(tester, rounds: 3);
    await tester.pumpAndSettle();
    final sheet = find.byType(ChoiceSheet<String>);
    final lines = find.descendant(of: sheet, matching: find.byType(ListTile));
    expect(lines, findsNWidgets(2));
    expect(navigation.opened, isEmpty, reason: 'not opened unseen');
    // Team 9 has no code on the phone: «الفريق» comes before «الفريق 7».
    expect(
        find.descendant(
            of: lines.last, matching: find.textContaining(teamLabelOf('7'))),
        findsOneWidget);
    await tester.tap(lines.first);
    await tester.pumpAndSettle();
    expect(navigation.opened, [(householdForm, 'a-east-9')]);
    await unmountRecordsScreen(tester);
  });

  testWidgets(
      'grouped by entry day, which names no assignment: add offers every '
      'assignment the list offers the form on, and no other', (tester) async {
    final form = (await tester.runAsync(store))!;
    await openSummary(tester, form);
    await groupByEntryDay(tester);
    // The first day holds North's and East's records only.
    await openRow(tester, '2026-05-01');
    expect(
        tester.widget<TableScreen>(find.byType(TableScreen)).titlePlace, isNull,
        reason: 'a day names no place');

    await tester.tap(addFinder());
    await settle(tester, rounds: 3);
    await tester.pumpAndSettle();
    final sheet = find.byType(ChoiceSheet<String>);
    final lines = find.descendant(of: sheet, matching: find.byType(ListTile));
    // North, South, East twice; not the disabled one, not the one without
    // the form.
    expect(lines, findsNWidgets(4));
    expect(find.descendant(of: sheet, matching: findShown('0413 الجنوب')),
        findsOneWidget);
    expect(find.descendant(of: sheet, matching: find.textContaining('0416')),
        findsNothing);
    expect(find.descendant(of: sheet, matching: find.textContaining('0417')),
        findsNothing);

    await tester.enterText(
        find.byKey(const ValueKey('choice-sheet-search')), 'جنوب');
    await tester.pump();
    expect(lines, findsOneWidget);
    await tester.tap(lines.first);
    await tester.pumpAndSettle();
    expect(navigation.opened, [(householdForm, 'a-south')]);
    await unmountRecordsScreen(tester);
  });

  testWidgets(
      'a row\'s "+" orders its picker by the one rule, the places worked '
      'today first and tagged «اليوم», as the summary\'s "+" does',
      (tester) async {
    final form = (await tester.runAsync(() async {
      final form = await store();
      await storeTestRecord(db,
          id: 'r-south-today',
          formId: householdForm,
          assignment: 'a-south',
          createdDate: DateTime.now().toUtc(),
          data: householdRecord(households: [household()]));
      return form;
    }))!;
    await openSummary(tester, form, screen: const Size(360, 900));
    await groupByEntryDay(tester);
    // The first day holds North's and East's records only.
    await openRow(tester, '2026-05-01');

    await tester.tap(addFinder());
    await settle(tester, rounds: 3);
    await tester.pumpAndSettle();
    final sheet = find.byType(ChoiceSheet<String>);
    final lines = [
      for (final tile in tester.widgetList<ListTile>(
          find.descendant(of: sheet, matching: find.byType(ListTile))))
        plainText(tile.title),
    ];
    expect(lines, ['0413 الجنوب', '0412 الشمال', '0415 الشرق', '0415 الشرق'],
        reason: 'South, worked today, first; then by code and team');
    expect(find.descendant(of: sheet, matching: find.text(S.current.today)),
        findsOneWidget,
        reason: 'South\'s line only');
    await unmountRecordsScreen(tester);
  });

  testWidgets(
      'the totals row\'s records, grouped by village: add offers every '
      'assignment the list offers the form on (N1)', (tester) async {
    final form = (await tester.runAsync(store))!;
    await openSummary(tester, form);
    // North, South, East and Closed hold records.
    await openRow(tester, S.current.summaryTotal(4));

    await tester.tap(addFinder());
    await settle(tester, rounds: 3);
    await tester.pumpAndSettle();
    expect(find.text(S.current.summaryCannotAddHere), findsNothing);
    final sheet = find.byType(ChoiceSheet<String>);
    final lines = find.descendant(of: sheet, matching: find.byType(ListTile));
    expect(lines, findsNWidgets(4), reason: 'North, South, East twice');
    // The team only where the place repeats: East's two lines (team 9 has
    // no code on the phone), never North's or South's, also team 7's.
    expect(
        find.descendant(
            of: sheet, matching: find.textContaining(teamLabelOf(null))),
        findsNWidgets(2));
    expect(
        find.descendant(
            of: sheet, matching: find.textContaining(teamLabelOf('7'))),
        findsOneWidget);
    expect(navigation.opened, isEmpty);
    await tester
        .tap(find.descendant(of: sheet, matching: findShown('0413 الجنوب')));
    await tester.pumpAndSettle();
    expect(navigation.opened, [(householdForm, 'a-south')]);
    await unmountRecordsScreen(tester);
  });

  /// The picker's one line, naming the village, not the [team]: no other
  /// line has the place, so the team tells nothing apart; nothing opened
  /// until it is tapped (N2).
  Future<void> expectOneLinePicker(WidgetTester tester,
      {required String village,
      required String team,
      required String opens}) async {
    await tester.tap(addFinder());
    await settle(tester, rounds: 3);
    await tester.pumpAndSettle();
    final sheet = find.byType(ChoiceSheet<String>);
    final lines = find.descendant(of: sheet, matching: find.byType(ListTile));
    expect(lines, findsOneWidget);
    expect(find.descendant(of: lines, matching: findShown(village)),
        findsOneWidget);
    expect(find.descendant(of: lines, matching: find.textContaining(team)),
        findsNothing);
    expect(navigation.opened, isEmpty, reason: 'not opened unseen');
    await tester.tap(lines);
    await tester.pumpAndSettle();
    expect(navigation.opened, [(householdForm, opens)]);
  }

  testWidgets(
      'a village whose records sit on a disabled assignment, another team\'s '
      'enabled there: add shows that one in the picker, by village and team, '
      'never opens it unseen (N2)', (tester) async {
    final form = (await tester.runAsync(() async {
      final form = await store();
      await storeTestAssignment(db,
          assignment: 'a-closed-9',
          orgUnit: 'ou-closed',
          orgUnitName: 'المغلقة',
          orgUnitCode: '0416',
          team: 'team-9');
      await grant('a-closed-9');
      return form;
    }))!;
    await openSummary(tester, form);
    await openRow(tester, '0416 المغلقة');
    await expectOneLinePicker(tester,
        village: '0416 المغلقة', team: teamLabelOf(null), opens: 'a-closed-9');
    await unmountRecordsScreen(tester);
  });

  testWidgets(
      'grouped by team, a team whose records sit in one village: add shows '
      'that village\'s assignment in the picker, never opens it unseen (N2)',
      (tester) async {
    final form = (await tester.runAsync(() async {
      final form = await store();
      await storeTestTeam(db, 'team-9', code: '9');
      return form;
    }))!;
    await openSummary(tester, form);
    await groupSummaryBy(tester, S.current.team);
    await settle(tester, rounds: 3);
    // Team 9's one record is East's.
    await openRow(tester, teamLabelOf('9'));
    await expectOneLinePicker(tester,
        village: '0415 الشرق', team: teamLabelOf('9'), opens: 'a-east-9');
    await unmountRecordsScreen(tester);
  });

  testWidgets(
      'grouped by entry day with one assignment to add on: the picker shows '
      'it, never opens it unseen (N2)', (tester) async {
    final form = (await tester.runAsync(() async {
      await storeTestTeam(db, 'team-own', code: '7');
      final form = await storeHouseholdForm(db);
      await storeTestAssignment(db,
          assignment: 'a-north',
          orgUnit: 'ou-north',
          orgUnitName: 'الشمال',
          orgUnitCode: '0412',
          team: 'team-own');
      await grant('a-north');
      await record('r-north', 'a-north');
      return form;
    }))!;
    await openSummary(tester, form);
    await groupByEntryDay(tester);
    await openRow(tester, '2026-05-01');
    await expectOneLinePicker(tester,
        village: '0412 الشمال', team: teamLabelOf('7'), opens: 'a-north');
    await unmountRecordsScreen(tester);
  });

  testWidgets(
      'a village whose grant only views the form: add opens nothing and says '
      'so, as the server would refuse its record (N6)', (tester) async {
    final form = (await tester.runAsync(() async {
      final form = await store();
      await storeTestAssignment(db,
          assignment: 'a-view',
          orgUnit: 'ou-view',
          orgUnitName: 'المشاهدة',
          orgUnitCode: '0418',
          team: 'team-own');
      await grant('a-view', add: false);
      await record('r-view', 'a-view');
      return form;
    }))!;
    await openSummary(tester, form);
    await openRow(tester, '0418 المشاهدة');

    await tester.tap(addFinder());
    await settle(tester, rounds: 3);
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.text(S.current.summaryCannotAddHere), findsOneWidget);
    expect(find.byType(ChoiceSheet<String>), findsNothing);
    expect(navigation.opened, isEmpty);
    await unmountRecordsScreen(tester);
  });

  testWidgets(
      'a village whose only assignment is disabled: add opens nothing and '
      'says so, as the list offers nothing there', (tester) async {
    final form = (await tester.runAsync(store))!;
    await openSummary(tester, form);
    await openRow(tester, '0416 المغلقة');

    await tester.tap(addFinder());
    await settle(tester, rounds: 3);
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.text(S.current.summaryCannotAddHere), findsOneWidget);
    expect(find.byType(ChoiceSheet<String>), findsNothing);
    expect(navigation.opened, isEmpty);
    await unmountRecordsScreen(tester);
  });

  testWidgets(
      'at 2,000 assignments the picker builds only its visible lines and '
      'its search finds one by code', (tester) async {
    const assignments = 2000;
    final form = (await tester.runAsync(() async {
      await storeTestTeam(db, 'team-own', code: '7');
      final form = await storeHouseholdForm(db);
      await db.batch((batch) {
        batch.insertAll(db.orgUnits, [
          for (var a = 0; a < assignments; a++)
            OrgUnitsCompanion.insert(
                id: 'ou-$a',
                name: 'قرية $a',
                code: Value('${7000 + a}'),
                path: 'ou-$a',
                level: 4),
        ]);
        batch.insertAll(db.assignments, [
          for (var a = 0; a < assignments; a++)
            AssignmentsCompanion.insert(
              id: 'a-$a',
              activity: testActivity,
              team: 'team-own',
              orgUnit: 'ou-$a',
              disabled: const Value(false),
            ),
        ]);
        batch.insertAll(db.assignmentForms, [
          for (var a = 0; a < assignments; a++)
            AssignmentFormsCompanion.insert(
                assignment: 'a-$a',
                form: householdForm,
                canAddSubmissions: const Value(true)),
        ]);
      });
      for (var r = 0; r < 5; r++) {
        await record('r$r', 'a-$r');
      }
      return form;
    }))!;
    await openSummary(tester, form);
    await groupByEntryDay(tester);
    await openRow(tester, '2026-05-01');

    final opening = Stopwatch()..start();
    await tester.tap(addFinder());
    await settle(tester, rounds: 3);
    await tester.pumpAndSettle();
    opening.stop();
    final sheet = find.byType(ChoiceSheet<String>);
    final lines = find.descendant(of: sheet, matching: find.byType(ListTile));
    expect(lines.evaluate().length, lessThan(20));

    final searching = Stopwatch()..start();
    await tester.enterText(
        find.byKey(const ValueKey('choice-sheet-search')), '8234');
    await tester.pump();
    searching.stop();
    expect(lines, findsOneWidget);
    await tester.tap(lines.first);
    await tester.pumpAndSettle();
    expect(navigation.opened, [(householdForm, 'a-1234')]);
    // ignore: avoid_print
    print('add picker at $assignments assignments: opened in '
        '${opening.elapsedMilliseconds} ms, searched in '
        '${searching.elapsedMilliseconds} ms (debug JIT, with the frames)');
    expect(searching.elapsedMilliseconds, lessThan(500));
    expect(tester.takeException(), isNull);
    await unmountRecordsScreen(tester);
  });
}

/// Records the forms the screens open instead of opening them.
class _RecordingNavigation extends NavigationService {
  final opened = <(String?, String?)>[];

  /// Whether each form opened says its place was just picked from a sheet.
  final placePicked = <bool>[];

  @override
  Future<T?>? navigateTo<T>(
    String routeName, {
    dynamic arguments,
    int? id,
    bool preventDuplicates = true,
    Map<String, String>? parameters,
    RouteTransitionsBuilder? transition,
  }) {
    if (routeName == Routes.formFlowBootstrapper &&
        arguments is FormFlowBootstrapperArguments) {
      opened.add((arguments.formId, arguments.assignmentId));
      placePicked.add(arguments.placePicked);
    }
    return Future<T?>.value();
  }
}
