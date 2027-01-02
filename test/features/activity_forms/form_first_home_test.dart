import 'package:datarunmobile/core/auth/session_operation_tracker.dart';
import 'package:datarunmobile/core/settings/app_settings.dart';
import 'package:datarunmobile/core/sync/sync_metadata_repository.dart';
import 'package:datarunmobile/core/sync_manager/sync_manager.dart';
import 'package:datarunmobile/commons/custom_widgets/screen_title.dart';
import 'package:datarunmobile/app/stacked/app.router.dart';
import 'package:datarunmobile/commons/custom_widgets/choice_sheet.dart';
import 'package:datarunmobile/core/network/if_online_abstract.provider.dart';
import 'package:datarunmobile/core/util/contrast.dart';
import 'package:datarunmobile/database/app_database.dart';
import 'package:datarunmobile/database/shared/form_template_model.dart';
import 'package:datarunmobile/database/shared/submission_status.dart';
import 'package:datarunmobile/di/injection.dart';
import 'package:datarunmobile/features/activity_forms/application/activity_forms.dart';
import 'package:datarunmobile/features/activity_forms/application/current_activity.dart';
import 'package:datarunmobile/features/assignment/presentation/assignment_screen.dart';
import 'package:datarunmobile/features/form/application/form_provider.dart';
import 'package:datarunmobile/features/form_summary/presentation/form_summary_screen.dart';
import 'package:datarunmobile/features/home/presentation/home_wrapper_page.dart';
import 'package:datarunmobile/generated/l10n.dart';
import 'package:drift/drift.dart'
    show ApplyInterceptor, QueryExecutor, QueryInterceptor, Value;
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart' show RenderParagraph;
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:stacked_services/stacked_services.dart';

import '../../support/app_theme.dart';
import '../../support/place_finders.dart';
import '../../support/placement_forms.dart';
import '../../support/records_harness.dart';
import '../../support/summary_forms.dart';
import '../../support/sheet_heading.dart';

/// The form-first home (the owner's decision (b), 2026-12-21, and the
/// coordinator's design of the same day): the home is the current
/// activity's forms; the activity is the bar's title, with a ▾ when there
/// are several. Every activity, place, team and value is invented.
void main() {
  late AppDatabase db;
  late _RecordingNavigation navigation;
  late SharedPreferences prefs;
  late FormTemplateModel householdModel;

  const second = 'activity-2';

  setUp(() async {
    await appLocator.reset();
    SharedPreferences.setMockInitialValues({});
    db = AppDatabase(executor: NativeDatabase.memory(), userId: 'test-user');
    await registerRecordsServices(db);
    prefs = await SharedPreferences.getInstance();
    navigation = _RecordingNavigation();
    appLocator
      ..registerSingleton<NavigationService>(navigation)
      ..registerSingleton<CurrentActivityStore>(
          CurrentActivityStore.forSession(prefs, () => testSession));
  });

  tearDown(() async {
    await db.close();
    await appLocator.reset();
  });

  Future<void> activity(String id, String name, {bool disabled = false}) =>
      db.into(db.activities).insert(ActivitiesCompanion.insert(
            id: id,
            name: name,
            disabled: Value(disabled),
          ));

  Future<void> grant(String assignment, String form, {bool add = true}) =>
      db.into(db.assignmentForms).insert(AssignmentFormsCompanion.insert(
          assignment: assignment, form: form, canAddSubmissions: Value(add)));

  /// The survey: North, South and Hill (two teams) granted the household
  /// form, North the visit form only to view, and a form granted but not
  /// on the phone; two household records in North, one made today and not
  /// sent, one sent before. With [twoActivities], a second activity whose
  /// store is granted the store form, with one record not sent.
  Future<void> store({bool twoActivities = false}) async {
    await activity(testActivity, 'المسح');
    await storeTestTeam(db, 'team-own', code: '7');
    householdModel = await storeHouseholdForm(db);
    await storeVisitForm(db);
    for (final (assignment, place, name, code, team) in [
      ('a-north', 'ou-north', 'الشمال', '0412', 'team-own'),
      ('a-south', 'ou-south', 'الجنوب', '0413', 'team-own'),
      ('a-hill-7', 'ou-hill', 'التل', '0410', 'team-own'),
      ('a-hill-9', 'ou-hill', 'التل', '0410', 'team-9'),
    ]) {
      await storeTestAssignment(db,
          assignment: assignment,
          orgUnit: place,
          orgUnitName: name,
          orgUnitCode: code,
          team: team);
      await grant(assignment, householdForm);
    }
    await grant('a-north', visitForm, add: false);
    await grant('a-north', 'form-not-here');
    await storeTestRecord(db,
        id: 'r-today',
        formId: householdForm,
        assignment: 'a-north',
        createdDate: DateTime.now().toUtc(),
        data: householdRecord(households: [household()]));
    await storeTestRecord(db,
        id: 'r-before',
        formId: householdForm,
        assignment: 'a-north',
        state: InstanceSyncStatus.synced,
        createdDate: DateTime.utc(2026, 5, 1),
        data: householdRecord(households: [household()]));
    if (!twoActivities) return;
    await activity(second, 'الجولة الثانية');
    await storeWarehouseForm(db);
    await storeTestAssignment(db,
        assignment: 'a-store',
        orgUnit: 'ou-store',
        orgUnitName: 'المخزن',
        orgUnitCode: '0900',
        team: 'team-own',
        activity: second);
    await grant('a-store', warehouseForm);
    await storeTestRecord(db,
        id: 'w-draft',
        formId: warehouseForm,
        assignment: 'a-store',
        createdDate: DateTime.utc(2026, 5, 2),
        data: warehouseRecord(lines: []));
  }

  Future<void> settle(WidgetTester tester, {int rounds = 8}) async {
    for (var i = 0; i < rounds; i++) {
      await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 30)));
      await tester.pump(const Duration(milliseconds: 30));
    }
  }

  Future<void> openHome(WidgetTester tester,
      {Size screen = const Size(360, 640),
      Locale locale = const Locale('ar')}) async {
    await pumpRecordsScreen(tester, const HomeWrapperPage(),
        locale: locale,
        screen: screen,
        settle: false,
        overrides: [
          // The summary reads its form through the form services.
          formTemplateProvider(formId: householdForm)
              .overrideWith((ref) async => householdModel),
        ]);
    await settle(tester);
  }

  /// Puts a session's sync that counts the runs asked of it in place of the
  /// idle one; read it after a tap ([_CountingSync.runs]).
  _CountingSync countRuns() {
    final sync = _CountingSync(prefs);
    appLocator
      ..unregister<SyncManager>()
      ..registerSingleton<SyncManager>(sync);
    return sync;
  }

  final switcher = find.byKey(const ValueKey('activity-switch'));
  String title(WidgetTester tester) =>
      switch (tester.widget(find.byKey(const ValueKey('activity-name')))) {
        ScreenTitle(:final title) => title,
        final widget => (widget as Text).data!,
      };
  Finder card(String form) => find.byKey(ValueKey('form-card-$form'));
  final placeList = find.byType(AssignmentScreen, skipOffstage: false);

  group('one activity', () {
    testWidgets(
        'the home is its forms: its name as plain text, no ▾; a card per '
        'form the person may add or holds records of, with today\'s and the '
        'unsent records and a "+"; one granted but not on the phone says to '
        'sync', (tester) async {
      await tester.runAsync(store);
      await openHome(tester);
      final s = S.current;

      expect(title(tester), 'المسح');
      expect(switcher, findsNothing);
      expect(find.byKey(const ValueKey('places-list')), findsOneWidget);
      expect(find.text(s.placesList), findsOneWidget);

      final household = card(householdForm);
      expect(
          find.descendant(of: household, matching: find.text('Distribution')),
          findsOneWidget);
      expect(
          find.descendant(
              of: household, matching: find.text(s.formTodayCount(1))),
          findsOneWidget);
      expect(
          find.descendant(
              of: household, matching: find.text(s.formNotSentCount(1))),
          findsOneWidget);
      expect(
          find.descendant(
              of: household,
              matching: find.byKey(const ValueKey('form-card-add'))),
          findsOneWidget);
      expect(card(visitForm), findsNothing,
          reason: 'granted only to view, and no record on the phone');
      final missing = find.byKey(const ValueKey('forms-not-on-phone'));
      expect(
          find.descendant(
              of: missing, matching: find.text(s.formsNotOnPhone(1))),
          findsOneWidget);
      expect(
          find.descendant(
              of: missing, matching: find.text(s.formNotOnPhoneNext)),
          findsOneWidget);
      expect(
          find.descendant(
              of: missing,
              matching: find.byKey(const ValueKey('form-card-add'))),
          findsNothing);
      expect(tester.takeException(), isNull);
      await unmountRecordsScreen(tester);
    });

    testWidgets(
        'the main path never goes through the place list: a card opens its '
        'summary, whose "+" opens the form; the card\'s "+" with several '
        'places asks which, those worked today first; the pick opens the '
        'form', (tester) async {
      await tester.runAsync(store);
      await openHome(tester);

      await tester.tap(find.text('Distribution'));
      await settle(tester);
      await tester.pumpAndSettle();
      expect(find.byType(FormSummaryScreen), findsOneWidget);
      expect(
          tester
              .widget<FormSummaryScreen>(find.byType(FormSummaryScreen))
              .formId,
          householdForm,
          reason: 'the card opens its form\'s summary, with no chooser');
      expect(placeList, findsNothing);

      // The summary's "+": the same picker; the pick opens the form.
      await tester.tap(find.byKey(const ValueKey('summary-add')));
      await settle(tester);
      await tester.pumpAndSettle();
      final summarySheet = find.byType(ChoiceSheet<String>);
      expect(summarySheet, findsOneWidget);
      await tester.tap(find.descendant(
          of: summarySheet, matching: findPlace('الشمال', code: '0412')));
      await settle(tester);
      await tester.pumpAndSettle();
      expect(navigation.opened, [(householdForm, 'a-north')]);
      expect(placeList, findsNothing);
      await tester.binding.handlePopRoute();
      await settle(tester);
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(const ValueKey('form-card-add')));
      await settle(tester);
      await tester.pumpAndSettle();
      final sheet = find.byType(ChoiceSheet<String>);
      expect(sheet, findsOneWidget);
      final lines = [
        for (final tile in tester.widgetList<ListTile>(
            find.descendant(of: sheet, matching: find.byType(ListTile))))
          plainText(tile.title),
      ];
      expect(lines, ['0412 الشمال', '0410 التل', '0410 التل', '0413 الجنوب'],
          reason: 'North, worked today, first; then by code and team');
      expect(placeList, findsNothing);

      await tester.tap(findPlace('الجنوب', code: '0413'));
      await settle(tester);
      await tester.pumpAndSettle();
      expect(navigation.opened,
          [(householdForm, 'a-north'), (householdForm, 'a-south')]);
      expect(navigation.placePicked, [true, true],
          reason: 'the sheet named the place: no question follows');
      expect(placeList, findsNothing);
      await unmountRecordsScreen(tester);
    });

    testWidgets(
        'a card counts today\'s records only when there are some: no «اليوم '
        '0»', (tester) async {
      await tester.runAsync(() async {
        await store();
        // North's record of today made the day before.
        await (db.update(db.dataInstances)
              ..where((r) => r.id.equals('r-today')))
            .write(DataInstancesCompanion(
                createdDate: Value(DateTime.utc(2026, 5, 2))));
      });
      await openHome(tester);

      final household = card(householdForm);
      expect(household, findsOneWidget, reason: 'it holds records');
      expect(
          find.descendant(
              of: household,
              matching: find.byKey(const ValueKey('form-card-today'))),
          findsNothing);
      expect(find.text(S.current.formTodayCount(0)), findsNothing);
      expect(
          find.descendant(
              of: household,
              matching: find.text(S.current.formNotSentCount(1))),
          findsOneWidget,
          reason: 'the unsent count stays');
      await unmountRecordsScreen(tester);
    });

    testWidgets(
        'a double tap on «إضافة سجل» opens one place picker, none left behind it; '
        'with one place, the form once', (tester) async {
      await tester.runAsync(store);
      await openHome(tester);
      final add = find.byKey(const ValueKey('form-card-add'));
      final sheet = find.byType(ChoiceSheet<String>);

      // Two taps, no frame between them.
      await tester.tap(add);
      await tester.tap(add);
      await settle(tester);
      await tester.pumpAndSettle();
      expect(sheet, findsOneWidget);
      await tester.tap(find.descendant(
          of: sheet, matching: findPlace('الجنوب', code: '0413')));
      await settle(tester);
      await tester.pumpAndSettle();
      expect(sheet, findsNothing, reason: 'no second picker behind the first');
      expect(navigation.opened, [(householdForm, 'a-south')]);

      // One place: no picker, the form once.
      await tester.runAsync(() => (db.delete(db.assignmentForms)
            ..where((g) => g.assignment.isNotIn(['a-north'])))
          .go());
      await tester.tap(add);
      await tester.tap(add);
      await settle(tester);
      await tester.pumpAndSettle();
      expect(navigation.opened,
          [(householdForm, 'a-south'), (householdForm, 'a-north')]);
      await unmountRecordsScreen(tester);
    });

    testWidgets(
        '"+" with one place opens the form at once, and the place question '
        'may follow', (tester) async {
      await tester.runAsync(() async {
        await store();
        await (db.delete(db.assignmentForms)
              ..where((g) => g.assignment.isNotIn(['a-north'])))
            .go();
      });
      await openHome(tester);

      await tester.tap(find.byKey(const ValueKey('form-card-add')));
      await settle(tester);
      await tester.pumpAndSettle();

      expect(find.byType(ChoiceSheet<String>), findsNothing);
      expect(navigation.opened, [(householdForm, 'a-north')]);
      expect(navigation.placePicked, [false]);
      expect(placeList, findsNothing);
      await unmountRecordsScreen(tester);
    });

    testWidgets(
        'the "+" picker is titled «اختر المكان» over the form\'s label; each '
        'line names its place over its nearest parent, and the places worked '
        'today carry «اليوم»', (tester) async {
      await tester.runAsync(() async {
        await store();
        await storeTestPlace(db, 'ou-district', name: 'المديرية', code: '04');
        for (final (place, name, code) in [
          ('ou-north', 'الشمال', '0412'),
          ('ou-south', 'الجنوب', '0413'),
        ]) {
          await storeTestPlace(db, place,
              name: name, code: code, level: 2, parents: ['ou-district']);
        }
      });
      await openHome(tester, screen: const Size(360, 800));

      await tester.tap(find.byKey(const ValueKey('form-card-add')));
      await settle(tester);
      await tester.pumpAndSettle();
      final sheet = find.byType(ChoiceSheet<String>);
      final heading = find.descendant(
          of: sheet,
          matching: find.byKey(const ValueKey('choice-sheet-heading')));
      expect(
          find.descendant(
              of: heading, matching: find.text(S.current.choosePlace)),
          findsOneWidget);
      expect(find.descendant(of: heading, matching: find.text('Distribution')),
          findsOneWidget);

      ListTile line(String place, {int at = 0}) => tester
          .widgetList<ListTile>(
              find.descendant(of: sheet, matching: find.byType(ListTile)))
          .where((tile) => plainText(tile.title) == place)
          .elementAt(at);
      bool tagged(String place) => find
          .descendant(
              of: find.byWidget(line(place)),
              matching: find.text(S.current.today))
          .evaluate()
          .isNotEmpty;
      expect((line('0412 الشمال').subtitle as Text?)?.data, 'المديرية');
      expect((line('0413 الجنوب').subtitle as Text?)?.data, 'المديرية');
      expect(tagged('0412 الشمال'), isTrue, reason: 'a record made today');
      expect(tagged('0413 الجنوب'), isFalse);
      expect(tagged('0410 التل'), isFalse);
      expect(tester.takeException(), isNull);
      await unmountRecordsScreen(tester);
    });

    testWidgets('«الأماكن» opens the place list, for this release',
        (tester) async {
      await tester.runAsync(store);
      await openHome(tester);

      await tester.tap(find.byKey(const ValueKey('places-list')));
      await settle(tester);
      await tester.pumpAndSettle();

      expect(find.byType(AssignmentScreen), findsOneWidget);
      expect(
          tester
              .widget<AssignmentScreen>(find.byType(AssignmentScreen))
              .activityId,
          testActivity);
      await unmountRecordsScreen(tester);
    });

    testWidgets(
        'with the server\'s home at "places", the place list opens over the '
        'home, as before 6.1.3', (tester) async {
      await tester.runAsync(() async {
        await store();
        await keepTestSettings({'home': 'places'});
      });
      await openHome(tester);
      await tester.pumpAndSettle();

      expect(find.byType(AssignmentScreen), findsOneWidget);
      await tester.binding.handlePopRoute();
      await settle(tester);
      await tester.pumpAndSettle();
      expect(title(tester), 'المسح', reason: 'back: the forms home');
      await unmountRecordsScreen(tester);
    });
  });

  for (final brightness in Brightness.values) {
    testWidgets(
        'in the app\'s ${brightness.name} theme a card\'s "+" reads 3:1 or '
        'more on its fill, and its unsent count 4.5:1 on its own',
        (tester) async {
      await tester.runAsync(store);
      await pumpRecordsScreen(tester, const HomeWrapperPage(),
          locale: const Locale('ar'),
          screen: const Size(360, 640),
          settle: false,
          theme: appTheme(brightness: brightness));
      await settle(tester);
      final cs =
          Theme.of(tester.element(find.byType(HomeWrapperPage))).colorScheme;

      final plus = IconTheme.of(tester.element(find.descendant(
              of: find.byKey(const ValueKey('form-card-add')),
              matching: find.byIcon(Icons.add))))
          .color;
      final icon = tester.widget<Icon>(find.descendant(
          of: find.byKey(const ValueKey('form-card-add')),
          matching: find.byIcon(Icons.add)));
      expect(contrastRatio(icon.color ?? plus!, cs.secondaryContainer),
          greaterThanOrEqualTo(3));
      final pill = tester.widget<Text>(find.descendant(
          of: find.byKey(const ValueKey('form-card-not-sent')),
          matching: find.byType(Text)));
      expect(contrastRatio(pill.style!.color!, cs.secondaryContainer),
          greaterThanOrEqualTo(4.5));
      await unmountRecordsScreen(tester);
    });
  }

  for (final brightness in Brightness.values) {
    testWidgets(
        'in the app\'s ${brightness.name} theme the ▾\'s badge reads 3:1 or '
        'more on the bar', (tester) async {
      await tester.runAsync(() => store(twoActivities: true));
      await pumpRecordsScreen(tester, const HomeWrapperPage(),
          locale: const Locale('ar'),
          screen: const Size(360, 640),
          settle: false,
          theme: appTheme(brightness: brightness));
      await settle(tester);
      final theme = Theme.of(tester.element(find.byType(HomeWrapperPage)));
      final bar = theme.appBarTheme.backgroundColor!;
      final badge = tester
          .widget<Badge>(find.byKey(const ValueKey('activity-switch-badge')));

      expect(badge.isLabelVisible, isTrue);
      expect(
          contrastRatio(badge.backgroundColor!, bar), greaterThanOrEqualTo(3));
      await unmountRecordsScreen(tester);
    });
  }

  testWidgets(
      'an activity is named as a form is: its label in the person\'s '
      'language, else its name', (tester) async {
    await tester.runAsync(() async {
      await store();
      await (db.update(db.activities)..where((a) => a.id.equals(testActivity)))
          .write(const ActivitiesCompanion(
              label: Value({'ar': 'مسح الأسر', 'en': 'Household survey'})));
    });
    await openHome(tester);
    expect(title(tester), 'مسح الأسر');
    await unmountRecordsScreen(tester);

    await openHome(tester, locale: const Locale('en'));
    expect(title(tester), 'Household survey');
    await unmountRecordsScreen(tester);

    await tester.runAsync(() => (db.update(db.activities)
          ..where((a) => a.id.equals(testActivity)))
        .write(const ActivitiesCompanion(label: Value({}))));
    await openHome(tester);
    expect(title(tester), 'المسح', reason: 'no label: the name');
    expect(tester.takeException(), isNull);
    await unmountRecordsScreen(tester);
  });

  group('several activities', () {
    testWidgets(
        'the title carries a ▾ whose sheet lists them with their unsent '
        'records; a pick switches the forms and is kept', (tester) async {
      await tester.runAsync(() => store(twoActivities: true));
      await openHome(tester);
      final s = S.current;

      expect(title(tester), 'الجولة الثانية', reason: 'the first by name');
      expect(card(warehouseForm), findsOneWidget);
      await tester.tap(switcher);
      await settle(tester);
      await tester.pumpAndSettle();

      final sheet = find.byType(ChoiceSheet<String>);
      expect(sheet, findsOneWidget);
      expectSheetHeading(tester, s.switchActivity);
      for (final (name, unsent) in [
        ('الجولة الثانية', s.formNotSentCount(1)),
        ('المسح', s.formNotSentCount(1)),
      ]) {
        expect(find.descendant(of: sheet, matching: find.text(name)),
            findsOneWidget);
        expect(find.descendant(of: sheet, matching: find.text(unsent)),
            findsWidgets);
      }
      await tester
          .tap(find.descendant(of: sheet, matching: find.text('المسح')));
      await settle(tester);
      await tester.pumpAndSettle();

      expect(title(tester), 'المسح');
      expect(card(householdForm), findsOneWidget);
      expect(card(warehouseForm), findsNothing);
      expect(appLocator<CurrentActivityStore>().kept, testActivity);
      await unmountRecordsScreen(tester);
    });

    testWidgets('the app opens on the activity last used', (tester) async {
      await tester.runAsync(() async {
        await store(twoActivities: true);
        await appLocator<CurrentActivityStore>().keep(testActivity);
      });
      await openHome(tester);

      expect(title(tester), 'المسح');
      expect(card(householdForm), findsOneWidget);
      await unmountRecordsScreen(tester);
    });

    testWidgets(
        'an activity disabled since disappears, and the home falls back to '
        'the next one', (tester) async {
      await tester.runAsync(() async {
        await store(twoActivities: true);
        await appLocator<CurrentActivityStore>().keep(second);
        await (db.update(db.activities)..where((a) => a.id.equals(second)))
            .write(const ActivitiesCompanion(disabled: Value(true)));
      });
      await openHome(tester);

      expect(title(tester), 'المسح');
      expect(switcher, findsNothing, reason: 'one enabled activity left');
      await unmountRecordsScreen(tester);
    });

    testWidgets(
        'the ▾ carries a badge while another activity holds unsent records, '
        'and none when only the current one does', (tester) async {
      await tester.runAsync(() => store(twoActivities: true));
      await openHome(tester);
      Badge badge() => tester
          .widget<Badge>(find.byKey(const ValueKey('activity-switch-badge')));

      expect(badge().isLabelVisible, isTrue,
          reason: 'the survey holds an unsent record');

      await tester.runAsync(() => (db.update(db.dataInstances)
            ..where((r) => r.id.equals('r-today')))
          .write(const DataInstancesCompanion(
              syncState: Value(InstanceSyncStatus.synced))));
      await settle(tester);
      expect(badge().isLabelVisible, isFalse,
          reason: 'only this activity\'s store voucher is unsent');
      await unmountRecordsScreen(tester);
    });

    testWidgets(
        'at 360 dp and text 2.0 a long name ends in an ellipsis beside the '
        '▾ and «الأماكن»; the sheet shows it whole', (tester) async {
      const long = 'الحملة الوطنية الموسعة للتوزيع والمتابعة الميدانية';
      await tester.runAsync(() async {
        await store(twoActivities: true);
        await (db.update(db.activities)..where((a) => a.id.equals(second)))
            .write(const ActivitiesCompanion(name: Value(long)));
      });
      tester.platformDispatcher.textScaleFactorTestValue = 2.0;
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      await openHome(tester);

      expect(tester.takeException(), isNull);
      final name = find.byKey(const ValueKey('activity-name'));
      expect(tester.widget<Text>(name).overflow, TextOverflow.ellipsis);
      expect(tester.widget<Text>(name).maxLines, 1);
      expect(isOnScreen(tester, switcher, const Size(360, 640)), isTrue);
      expect(
          isOnScreen(tester, find.byKey(const ValueKey('places-list')),
              const Size(360, 640)),
          isTrue);

      await tester.tap(switcher);
      await settle(tester);
      await tester.pumpAndSettle();
      expect(
          find.descendant(
              of: find.byType(ChoiceSheet<String>), matching: find.text(long)),
          findsOneWidget);
      expect(tester.takeException(), isNull);
      await unmountRecordsScreen(tester);
    });

    for (final online in [true, false]) {
      testWidgets(
          'forms granted but not on the phone show as one card, «استمارتان '
          'غير متاحتين على هذا الهاتف»; its «مزامنة الآن» ${online ? 'starts a sync' : 'offline says to connect, and starts none'}',
          (tester) async {
        await tester.runAsync(() async {
          await store();
          await grant('a-south', 'form-also-not-here');
        });
        final sync = countRuns();
        await pumpRecordsScreen(tester, const HomeWrapperPage(),
            locale: const Locale('ar'),
            screen: const Size(360, 640),
            settle: false,
            overrides: [
              isOnlineNowProvider.overrideWith((ref) async => online),
            ]);
        await settle(tester);
        final s = S.current;

        final missing = find.byKey(const ValueKey('forms-not-on-phone'));
        expect(missing, findsOneWidget);
        expect(find.text(s.formsNotOnPhone(2)), findsOneWidget);
        expect(s.formsNotOnPhone(2), 'استمارتان غير متاحتين على هذا الهاتف');
        expect(card('form-not-here'), findsNothing);
        expect(card('form-also-not-here'), findsNothing);

        // The provider's value arrives before the tap.
        await tester.runAsync(
            () => Future<void>.delayed(const Duration(milliseconds: 20)));
        await tester.pump();
        // Its one action is a button that says what it does.
        await tester
            .tap(find.descendant(of: missing, matching: find.text(s.syncNow)));
        await tester.pump();
        if (online) {
          // Behind the home, as the drawer's: no sync screen.
          expect(navigation.replacedWith, isEmpty);
          expect(sync.runs, 1);
        } else {
          expect(navigation.replacedWith, isEmpty);
          expect(find.text(s.noConnectionMessage), findsOneWidget);
        }
        await unmountRecordsScreen(tester);
      });
    }

    testWidgets(
        'every empty or error state that names a next step offers it: «زامن '
        'الآن» where no activity or no form is on the phone, «إعادة '
        'المحاولة» where the forms could not be read', (tester) async {
      Finder syncNow() => find.ancestor(
          of: find.text(S.current.syncNow),
          matching: find.byWidgetPredicate((widget) => widget is FilledButton));

      final sync = countRuns();
      Future<void> home({required Future<void> Function() given}) async {
        await tester.runAsync(given);
        await pumpRecordsScreen(tester, const HomeWrapperPage(),
            locale: const Locale('ar'),
            screen: const Size(360, 640),
            settle: false,
            overrides: [
              isOnlineNowProvider.overrideWith((ref) async => true),
            ]);
        await settle(tester);
      }

      // No activity on the phone.
      await home(given: () async {});
      expect(find.text(S.current.noActivitiesYet), findsOneWidget);
      await tester.tap(syncNow());
      await tester.pump();
      // Behind the home, as the drawer's: no sync screen.
      expect(navigation.replacedWith, isEmpty);
      expect(sync.runs, 1);
      await unmountRecordsScreen(tester);

      // An activity with no form for the person.
      await home(given: () async {
        await activity(testActivity, 'المسح');
      });
      expect(find.text(S.current.activityNoForms), findsOneWidget);
      await tester.tap(syncNow());
      await tester.pump();
      expect(navigation.replacedWith, isEmpty);
      expect(sync.runs, 2);
      await unmountRecordsScreen(tester);
    });

    testWidgets(
        'forms that could not be read: «إعادة المحاولة» reads them again',
        (tester) async {
      final failing = _FailingReads();
      await tester.runAsync(() async {
        await db.close();
        await appLocator.reset();
        db = AppDatabase(
            executor: NativeDatabase.memory().interceptWith(failing),
            userId: 'test-user');
        await registerRecordsServices(db);
        appLocator
          ..registerSingleton<NavigationService>(navigation)
          ..registerSingleton<CurrentActivityStore>(
              CurrentActivityStore.forSession(prefs, () => testSession));
        await store();
        failing.on = true;
      });
      await openHome(tester);
      final s = S.current;
      expect(find.text(s.activityFormsCouldNotLoad), findsOneWidget);

      failing.on = false;
      await tester.tap(find.ancestor(
          of: find.text(s.retry),
          matching:
              find.byWidgetPredicate((widget) => widget is FilledButton)));
      await settle(tester);
      expect(find.text(s.activityFormsCouldNotLoad), findsNothing);
      expect(card(householdForm), findsOneWidget);
      await unmountRecordsScreen(tester);
    });

    for (final scale in [1.0, 2.0]) {
      testWidgets(
          'at 360 dp and text $scale a card names its two actions, «الملخص» '
          'and «إضافة سجل» with its "+", both on screen; «الملخص» opens the '
          'summary, and a form granted only to view has no «إضافة سجل»',
          (tester) async {
        await tester.runAsync(() async {
          await store();
          // The visit form, granted only to view, has a record here.
          await storeTestRecord(db,
              id: 'v-1',
              formId: visitForm,
              assignment: 'a-north',
              data: const {});
        });
        tester.platformDispatcher.textScaleFactorTestValue = scale;
        addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
        await openHome(tester, screen: const Size(360, 900));
        final s = S.current;

        expect(tester.takeException(), isNull);
        final household = card(householdForm);
        final summary = find.descendant(
            of: household,
            matching: find.byKey(const ValueKey('form-card-summary')));
        final add = find.descendant(
            of: household,
            matching: find.byKey(const ValueKey('form-card-add')));
        expect(
            find.descendant(of: summary, matching: find.text(s.summaryAction)),
            findsOneWidget);
        expect(find.descendant(of: add, matching: find.text(s.newRecord)),
            findsOneWidget);
        expect(find.descendant(of: add, matching: find.byIcon(Icons.add)),
            findsOneWidget);
        for (final action in [summary, add]) {
          expect(isOnScreen(tester, action, const Size(360, 900)), isTrue);
          expect(
              tester.getRect(household).contains(tester.getRect(action).center),
              isTrue,
              reason: 'inside its card');
        }
        final visit = card(visitForm);
        expect(
            find.descendant(
                of: visit,
                matching: find.byKey(const ValueKey('form-card-summary'))),
            findsOneWidget);
        expect(
            find.descendant(
                of: visit,
                matching: find.byKey(const ValueKey('form-card-add'))),
            findsNothing);

        await tester.tap(summary);
        await settle(tester);
        await tester.pumpAndSettle();
        expect(find.byType(FormSummaryScreen), findsOneWidget);
        await unmountRecordsScreen(tester);
      });
    }

    for (final (name, scale, why) in [
      ('المسح', 2.0, 'the text above 1.3'),
      (
        'الحملة الوطنية الموسعة للتوزيع والمتابعة',
        1.0,
        'a name that does not fit beside the label'
      ),
    ]) {
      testWidgets(
          'at 360 dp, with $why, «الأماكن» is an icon named by its tooltip, '
          'and the name takes the room', (tester) async {
        await tester.runAsync(() async {
          await store();
          await (db.update(db.activities)
                ..where((a) => a.id.equals(testActivity)))
              .write(ActivitiesCompanion(name: Value(name)));
        });
        tester.platformDispatcher.textScaleFactorTestValue = scale;
        addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
        await openHome(tester);

        final places = find.byKey(const ValueKey('places-list'));
        expect(find.descendant(of: find.byType(AppBar), matching: places),
            findsOneWidget);
        expect(tester.widget(places), isA<IconButton>());
        expect(find.byTooltip(S.current.placesList), findsOneWidget);
        expect(find.text(S.current.placesList), findsNothing,
            reason: 'no label beside the name');
        // The bar less the drawer's button, the icon and the spacing.
        expect(
            tester.getSize(find.byKey(const ValueKey('activity-name'))).width,
            greaterThan(name == 'المسح' ? 0 : 200));
        if (name == 'المسح') {
          final paragraph = tester.renderObject<RenderParagraph>(
              find.descendant(
                  of: find.byKey(const ValueKey('activity-name')),
                  matching: find.byType(RichText)));
          expect(paragraph.didExceedMaxLines, isFalse,
              reason: 'a short name shows whole at text 2.0');
        }
        await tester.tap(places);
        await settle(tester);
        await tester.pumpAndSettle();
        expect(placeList, findsOneWidget);
        await unmountRecordsScreen(tester);
      });
    }
  });

  group('the counts and the order', () {
    test('unsent and today\'s records by activity and form', () async {
      await store(twoActivities: true);
      await storeTestRecord(db,
          id: 'r-refused',
          formId: householdForm,
          assignment: 'a-south',
          state: InstanceSyncStatus.refused,
          createdDate: DateTime.now().toUtc(),
          data: householdRecord(households: [household()]));

      final counts = await readRecordCounts(db);

      expect(counts[testActivity]![householdForm]!.notSent, 1,
          reason: 'a sent or refused record is no unsent one');
      expect(counts[testActivity]![householdForm]!.today, 2);
      expect(counts[second]![warehouseForm]!.notSent, 1);
      expect(counts[second]![warehouseForm]!.today, 0);
      expect(notSentIn(counts[second]), 1);
    });
  });
}

class _RecordingNavigation extends NavigationService {
  final opened = <(String?, String?)>[];
  final placePicked = <bool>[];
  final replacedWith = <String>[];

  @override
  Future<T?>? replaceWith<T>(
    String routeName, {
    dynamic arguments,
    int? id,
    bool preventDuplicates = true,
    Map<String, String>? parameters,
    RouteTransitionsBuilder? transition,
  }) {
    replacedWith.add(routeName);
    return Future<T?>.value();
  }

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

/// Fails every read while [on]: a database that cannot be read.
class _FailingReads extends QueryInterceptor {
  bool on = false;

  @override
  Future<List<Map<String, Object?>>> runSelect(
      QueryExecutor executor, String statement, List<Object?> args) {
    if (on) throw StateError('the database cannot be read');
    return executor.runSelect(statement, args);
  }
}

/// A session's sync that counts the runs asked of it and runs none.
class _CountingSync extends SyncManager {
  _CountingSync(SharedPreferences prefs)
      : super(
          operationTracker: SessionOperationTracker(),
          settings: _NoSettings(),
          metadata: SyncMetadataRepository.forSession(prefs, () => testSession),
          resources: const [],
        );

  var runs = 0;

  @override
  Future<void> syncAll() async => runs++;
}

class _NoSettings implements AppSettingsReader {
  @override
  Future<void> refresh() async {}

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}
