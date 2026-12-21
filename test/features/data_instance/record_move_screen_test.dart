import 'package:datarunmobile/commons/custom_widgets/choice_sheet.dart';
import 'package:datarunmobile/core/main_constants.dart';
import 'package:datarunmobile/core/util/contrast.dart';
import 'package:datarunmobile/database/app_database.dart';
import 'package:datarunmobile/database/shared/form_template_model.dart';
import 'package:datarunmobile/database/shared/submission_status.dart';
import 'package:datarunmobile/di/injection.dart';
import 'package:datarunmobile/features/data_instance/presentation/record_place_actions.dart';
import 'package:datarunmobile/features/data_instance/presentation/table_screen.dart';
import 'package:datarunmobile/features/form/application/form_provider.dart';
import 'package:datarunmobile/generated/l10n.dart';
import 'package:drift/drift.dart'
    show ApplyInterceptor, QueryExecutor, QueryInterceptor, Value;
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart'
    show
        RenderDecoratedBox,
        RenderObject,
        RenderParagraph,
        RenderPhysicalModel,
        RenderPhysicalShape;
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../support/app_theme.dart';
import '../../support/checkbox_paint.dart';
import '../../support/place_finders.dart';
import '../../support/placement_forms.dart';
import '../../support/records_harness.dart';
import '../../support/sheet_heading.dart';

/// Moving a record to another place from the records table, tap by tap.
/// Every place, name and value here is invented.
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

  Future<FormTemplateModel> store({required List<String> entries}) async {
    final form = await storeListForm(db);
    await storeTestTeam(db, 'team-7', code: '7');
    for (final (assignment, place, code) in [
      ('a-east', 'ou-east', '0415'),
      ('a-north', 'ou-north', '0412'),
    ]) {
      await storeTestAssignment(db,
          assignment: assignment,
          orgUnit: place,
          orgUnitName: 'Place $code',
          orgUnitCode: code,
          team: 'team-7');
      await grantForm(db, assignment, listForm);
    }
    await storeEntry(db, 'sEast000001', 'ou-east', name: 'Listed Entry');
    await storeEntry(db, 'pEast000001', 'ou-east',
        name: 'Added Entry', addedOnPhone: true);
    await db.into(db.dataInstances).insert(DataInstancesCompanion.insert(
          id: 'rec00000001',
          formTemplate: listForm,
          templateVersion: testVersionId(listForm, 1),
          assignment: const Value('a-east'),
          syncState: InstanceSyncStatus.finalized,
          isToUpdate: false,
          formData: Value({
            'main': {'workDay': '2026-05-01'},
            'visits': {
              'rows': [
                for (final (i, entry) in entries.indexed)
                  {'_id': 'row$i', '_index': i + 1, 'entry': entry, 'count': 7},
              ],
            },
          }),
        ));
    return form;
  }

  Future<void> wait(WidgetTester tester, {int rounds = 8}) async {
    for (var i = 0; i < rounds; i++) {
      await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 30)));
      await tester.pump(const Duration(milliseconds: 30));
    }
  }

  Future<void> openTable(WidgetTester tester, FormTemplateModel form,
      {Size screen = const Size(360, 640),
      Locale locale = const Locale('ar'),
      double textScale = 1,
      ThemeData? theme}) async {
    tester.platformDispatcher.textScaleFactorTestValue = textScale;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    await pumpRecordsScreen(
      tester,
      TableScreen(formId: listForm, assignmentId: 'a-east'),
      overrides: [
        formTemplateProvider(formId: listForm)
            .overrideWith((ref) async => form),
      ],
      locale: locale,
      screen: screen,
      theme: theme,
      settle: false,
    );
    await wait(tester);
  }

  final moveAction = find.byKey(const ValueKey('record-move'));

  Future<void> selectTheRecordAndMove(WidgetTester tester) async {
    expect(moveAction, findsNothing, reason: 'offered once a record is ticked');
    await tester.tap(find.byType(Checkbox).last);
    await wait(tester, rounds: 3);
    // The header scrolls when its actions outgrow it (the test font, text
    // 2.0).
    await tester.ensureVisible(moveAction);
    await tester.tap(moveAction);
    await wait(tester);
    await tester.pumpAndSettle();
  }

  for (final (screen, scale, locale) in [
    (const Size(360, 640), 1.0, const Locale('ar')),
    (const Size(360, 640), 2.0, const Locale('ar')),
    (const Size(1280, 800), 1.3, const Locale('en')),
    (const Size(1920, 1080), 1.0, const Locale('ar')),
  ]) {
    testWidgets(
        'select, «نقل إلى مكان آخر», pick the place, confirm: the record and '
        'its added entry move (${screen.width.toInt()}, text $scale, '
        '${locale.languageCode})', (tester) async {
      final form =
          (await tester.runAsync(() => store(entries: ['pEast000001'])))!;
      await openTable(tester, form,
          screen: screen, locale: locale, textScale: scale);
      await selectTheRecordAndMove(tester);

      expectSheetHeading(tester, S.current.choosePlace, subtitle: 'Visits');
      final sheet = find.byType(ChoiceSheet<String>);
      final lines = find.descendant(of: sheet, matching: find.byType(ListTile));
      expect(lines, findsOneWidget, reason: 'North only, not East itself');
      await tester.tap(lines.first);
      await wait(tester);
      await tester.pumpAndSettle();

      final confirm = find.byKey(const ValueKey('record-move-confirm'));
      expect(confirm, findsOneWidget);
      expect(find.byKey(const ValueKey('list-matches')), findsNothing,
          reason: 'North\'s list holds no such name');
      // Each place by its name, its code after it.
      expect(
          find.text(
              S.current.placementFrom(shownPlace('Place 0415', code: '0415'))),
          findsOneWidget,
          reason: 'the source, to check both');
      expect(
          find.text(
              S.current.recordMoveTo(shownPlace('Place 0412', code: '0412'))),
          findsOneWidget);
      expect(find.text(S.current.recordEntriesGo(1)), findsOneWidget);
      await tester.ensureVisible(confirm);
      expect(isOnScreen(tester, confirm, screen), isTrue);
      expect(tester.takeException(), isNull);
      await tester.tap(confirm);
      await wait(tester);

      final record = (await tester.runAsync(() => (db.select(db.dataInstances)
            ..where((r) => r.id.equals('rec00000001')))
          .getSingle()))!;
      expect(record.assignment, 'a-north');
      final entry = (await tester.runAsync(() => (db.select(db.referenceEntries)
            ..where((r) => r.uid.equals('pEast000001')))
          .getSingle()))!;
      expect(entry.orgUnitUid, 'ou-north');
      expect(
          find.text(
              S.current.recordMoved(shownPlace('Place 0412', code: '0412'))),
          findsOneWidget);
      // East's table no longer holds it.
      expect(find.text('7'), findsNothing);
      await unmountRecordsScreen(tester);
    });
  }

  for (final (screen, scale, locale) in [
    (const Size(360, 640), 1.0, const Locale('ar')),
    (const Size(360, 640), 1.3, const Locale('ar')),
    (const Size(360, 640), 2.0, const Locale('ar')),
    (const Size(1280, 800), 1.0, const Locale('en')),
  ]) {
    testWidgets(
        'the selection header names the record\'s one «نقل», on screen; no '
        '«تقسيم» (${screen.width.toInt()}, text $scale, '
        '${locale.languageCode})', (tester) async {
      final form =
          (await tester.runAsync(() => store(entries: ['pEast000001'])))!;
      await openTable(tester, form,
          screen: screen, locale: locale, textScale: scale);
      expect(moveAction, findsNothing);
      await tester.tap(find.byType(Checkbox).last);
      await wait(tester, rounds: 3);
      expect(tester.takeException(), isNull);
      expect(moveAction, findsOneWidget);
      expect(
          find.descendant(
              of: moveAction, matching: find.text(S.current.recordMoveAction)),
          findsOneWidget);
      expect(isOnScreen(tester, moveAction, screen), isTrue);
      expect(find.byKey(const ValueKey('record-split')), findsNothing);
      expect(find.textContaining('تقسيم'), findsNothing);
      await unmountRecordsScreen(tester);
    });
  }

  testWidgets(
      'the selection header counts the records in the app\'s words, «تم '
      'اختيار سجل واحد» and «تم اختيار سجلين», never «عنصر»', (tester) async {
    final form = (await tester.runAsync(() async {
      final form = await store(entries: ['pEast000001']);
      await db.into(db.dataInstances).insert(DataInstancesCompanion.insert(
            id: 'rec00000002',
            formTemplate: listForm,
            templateVersion: testVersionId(listForm, 1),
            assignment: const Value('a-east'),
            syncState: InstanceSyncStatus.draft,
            isToUpdate: false,
            formData: const Value({
              'main': {'workDay': '2026-05-02'}
            }),
          ));
      return form;
    }))!;
    await openTable(tester, form);
    final header = find.byKey(const ValueKey('records-header'));
    bool says(String text) => find
        .descendant(of: header, matching: find.text(text))
        .evaluate()
        .isNotEmpty;

    await tester.tap(find.byType(Checkbox).at(1));
    await wait(tester, rounds: 3);
    expect(says('تم اختيار سجل واحد'), isTrue);
    await tester.tap(find.byType(Checkbox).at(2));
    await wait(tester, rounds: 3);
    expect(says('تم اختيار سجلين'), isTrue);
    expect(find.descendant(of: header, matching: find.textContaining('عنصر')),
        findsNothing);
    expect(tester.takeException(), isNull);
    await unmountRecordsScreen(tester);
  });

  for (final brightness in Brightness.values) {
    testWidgets(
        'the header\'s actions read 4.5:1 or more on the selection header in '
        'the app\'s ${brightness.name} theme', (tester) async {
      final form =
          (await tester.runAsync(() => store(entries: ['pEast000001'])))!;
      await openTable(tester, form, theme: appTheme(brightness: brightness));
      await tester.tap(find.byType(Checkbox).last);
      await wait(tester, rounds: 3);
      final header = Theme.of(tester.element(find.byType(TableScreen)))
          .secondaryHeaderColor;
      for (final label in [S.current.recordMoveAction]) {
        final paragraph = tester.renderObject<RenderParagraph>(find.descendant(
            of: find.byType(TextButton), matching: find.text(label)));
        expect(contrastRatio(paragraph.text.style!.color!, header),
            greaterThanOrEqualTo(4.5),
            reason: label);
      }
      await unmountRecordsScreen(tester);
    });
  }

  for (final brightness in Brightness.values) {
    testWidgets(
        'the records\' checkboxes, ticked and not, are the scheme\'s at 3:1 '
        'or more in the app\'s ${brightness.name} theme', (tester) async {
      final form =
          (await tester.runAsync(() => store(entries: ['pEast000001'])))!;
      final theme = appTheme(brightness: brightness);
      final cs = theme.colorScheme;
      await openTable(tester, form, theme: theme);
      await tester.tap(find.byType(Checkbox).last);
      await wait(tester, rounds: 3);
      final page = theme.scaffoldBackgroundColor;
      final heading = checkboxPaint(tester, find.byType(Checkbox).first);
      final ticked = checkboxPaint(tester, find.byType(Checkbox).last);
      expect(ticked.fill, cs.primary, reason: 'a ticked box');
      expect(ticked.check, cs.onPrimary, reason: 'its tick');
      expect(heading.side, cs.onSurfaceVariant, reason: 'a box not ticked');
      expect(contrastRatio(heading.side, page), greaterThanOrEqualTo(3));
      expect(contrastRatio(ticked.fill, page), greaterThanOrEqualTo(3));
      await unmountRecordsScreen(tester);
    });
  }

  testWidgets(
      'the move picker follows the one rule: a place worked today on the '
      'phone carries «اليوم»', (tester) async {
    final form = (await tester.runAsync(() async {
      final form = await store(entries: ['pEast000001']);
      await storeTestRecord(db,
          id: 'rec00000009',
          formId: listForm,
          assignment: 'a-north',
          createdDate: DateTime.now().toUtc(),
          data: const {});
      return form;
    }))!;
    await openTable(tester, form);
    await selectTheRecordAndMove(tester);

    final sheet = find.byType(ChoiceSheet<String>);
    final north = find.ancestor(
        of: find.descendant(
            of: sheet, matching: findPlace('Place 0412', code: '0412')),
        matching: find.byType(ListTile));
    expect(north, findsOneWidget);
    expect(find.descendant(of: north, matching: find.text(S.current.today)),
        findsOneWidget);
    await unmountRecordsScreen(tester);
  });

  testWidgets(
      'between the pick and the confirmation a progress shows, says what it '
      'waits for, reads 3:1 as painted, and the table below takes no tap',
      (tester) async {
    // A phone holding a campaign's records: each read takes a while.
    final slow = _SlowReads();
    final form = (await tester.runAsync(() async {
      await db.close();
      await appLocator.reset();
      db = AppDatabase(
          executor: NativeDatabase.memory().interceptWith(slow),
          userId: 'test-user');
      await registerRecordsServices(db);
      return store(entries: ['pEast000001']);
    }))!;
    await openTable(tester, form);
    await selectTheRecordAndMove(tester);
    slow.delay = const Duration(milliseconds: 200);
    await tester.tap(find
        .descendant(
            of: find.byType(ChoiceSheet<String>),
            matching: find.byType(ListTile))
        .first);
    // The plan reads every record on the phone: not done yet.
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));
    final busy = find.byKey(const ValueKey('placement-busy'));
    expect(busy, findsOneWidget);
    expect(find.byType(ModalBarrier), findsWidgets);
    expect(contrastRatio(arcColor(busy), paintedBehind(tester, busy)),
        greaterThanOrEqualTo(3),
        reason: 'the progress against what is painted behind it');
    expect(find.text(S.current.placementChecking), findsOneWidget,
        reason: 'the wait says what it is');
    slow.delay = Duration.zero;
    for (var i = 0; i < 20; i++) {
      await tester.pump(const Duration(milliseconds: 200));
    }
    await wait(tester);
    await tester.pumpAndSettle();
    expect(busy, findsNothing);
    expect(find.byKey(const ValueKey('record-move-confirm')), findsOneWidget);
    await tester.tap(find.text(MaterialLocalizations.of(
            tester.element(find.byKey(const ValueKey('record-move-confirm'))))
        .cancelButtonLabel));
    await tester.pumpAndSettle();
    await unmountRecordsScreen(tester);
  });

  for (final brightness in Brightness.values) {
    testWidgets(
        'the checks\' progress reads 3:1 and its words 4.5:1 as painted, on '
        'their card, in every seed of the app\'s ${brightness.name} theme; '
        'the card fits 360 dp at text 2.0', (tester) async {
      for (final (seed, scale) in [
        for (final seed in ColorSeed.values) (seed, 1.0),
        (ColorSeed.values.first, 2.0),
      ]) {
        tester.platformDispatcher.textScaleFactorTestValue = scale;
        addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
        await pumpRecordsScreen(
          tester,
          Builder(
            builder: (context) => Scaffold(
              body: Center(
                child: FilledButton(
                  onPressed: () => showDialog<void>(
                      context: context,
                      barrierDismissible: false,
                      builder: (_) => const Center(child: PlacementBusy())),
                  child: const Text('wait'),
                ),
              ),
            ),
          ),
          locale: const Locale('ar'),
          screen: const Size(360, 640),
          theme: appTheme(brightness: brightness, seed: seed),
          settle: false,
        );
        await tester.pump();
        await tester.tap(find.text('wait'));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 400));
        expect(tester.takeException(), isNull, reason: 'text $scale');
        final busy = find.byKey(const ValueKey('placement-busy'));
        expect(contrastRatio(arcColor(busy), paintedBehind(tester, busy)),
            greaterThanOrEqualTo(3),
            reason: seed.name);
        final words = find.text(S.current.placementChecking);
        expect(
            contrastRatio(
                tester.renderObject<RenderParagraph>(words).text.style!.color!,
                paintedBehind(tester, words)),
            greaterThanOrEqualTo(4.5),
            reason: seed.name);
      }
    });
  }

  testWidgets(
      'the app bar holds no implied drawer icon, whatever is selected; the '
      'footer\'s filter button is the one way to the filters', (tester) async {
    final form = (await tester.runAsync(() async {
      final form = await store(entries: ['pEast000001']);
      await db.into(db.dataInstances).insert(DataInstancesCompanion.insert(
            id: 'rec00000002',
            formTemplate: listForm,
            templateVersion: testVersionId(listForm, 1),
            assignment: const Value('a-east'),
            syncState: InstanceSyncStatus.draft,
            isToUpdate: false,
            formData: const Value({
              'main': {'workDay': '2026-05-02'}
            }),
          ));
      return form;
    }))!;
    await openTable(tester, form);
    final appBar = find.byType(AppBar);
    final drawerIcon =
        find.descendant(of: appBar, matching: find.byType(EndDrawerButton));
    expect(drawerIcon, findsNothing);
    for (var ticked = 1; ticked <= 2; ticked++) {
      await tester.tap(find.byType(Checkbox).at(ticked));
      await wait(tester, rounds: 3);
      expect(drawerIcon, findsNothing, reason: '$ticked selected');
      // The bar's one icon is its menu («مشاركة» and the ⓘ's note), the
      // same whatever is selected.
      expect(find.descendant(of: appBar, matching: find.byType(IconButton)),
          findsOneWidget,
          reason: 'no icon whose meaning changes with the selection');
      expect(
          find.descendant(
              of: find.byKey(const ValueKey('records-more')),
              matching: find.byType(IconButton)),
          findsOneWidget);
    }
    await tester.tap(find.byTooltip(S.current.filters));
    await tester.pumpAndSettle();
    expect(find.byType(Drawer), findsOneWidget);
    await unmountRecordsScreen(tester);
  });

  for (final brightness in Brightness.values) {
    testWidgets(
        'two selected: «نقل» stays, drawn unavailable yet read 4.5:1, lighter '
        'than an action that acts, in the ${brightness.name} theme; a tap says '
        'to select one record', (tester) async {
      final form = (await tester.runAsync(() async {
        final form = await store(entries: ['pEast000001']);
        await db.into(db.dataInstances).insert(DataInstancesCompanion.insert(
              id: 'rec00000002',
              formTemplate: listForm,
              templateVersion: testVersionId(listForm, 1),
              assignment: const Value('a-east'),
              syncState: InstanceSyncStatus.draft,
              isToUpdate: false,
              formData: const Value({
                'main': {'workDay': '2026-05-02'}
              }),
            ));
        return form;
      }))!;
      await openTable(tester, form,
          textScale: 2.0, theme: appTheme(brightness: brightness));
      await tester.tap(find.byType(Checkbox).at(1));
      await tester.tap(find.byType(Checkbox).at(2));
      await wait(tester, rounds: 3);
      expect(moveAction, findsOneWidget);
      expect(tester.takeException(), isNull);
      // Unavailable, yet read: 4.5:1 or more on the header, plainly lighter
      // than an action that acts («إلغاء»).
      final theme = Theme.of(tester.element(find.byType(TableScreen)));
      // As painted: a colour with alpha over the header.
      Color colorOf(String label) => Color.alphaBlend(
          tester
              .renderObject<RenderParagraph>(find.descendant(
                  of: find.byType(TextButton), matching: find.text(label)))
              .text
              .style!
              .color!,
          theme.secondaryHeaderColor);
      final header = theme.secondaryHeaderColor;
      final unavailable =
          contrastRatio(colorOf(S.current.recordMoveAction), header);
      expect(unavailable, greaterThanOrEqualTo(4.5));
      expect(unavailable,
          lessThan(contrastRatio(colorOf(S.current.cancel), header) - 2),
          reason: 'it reads as unavailable');
      for (final action in [moveAction]) {
        await tester.ensureVisible(action);
        await tester.tap(action);
        await wait(tester, rounds: 2);
        expect(find.text(S.current.placementOneRecord), findsOneWidget);
        expect(find.byType(ChoiceSheet<String>), findsNothing);
        ScaffoldMessenger.of(tester.element(find.byType(TableScreen)))
            .removeCurrentSnackBar();
        await tester.pumpAndSettle();
      }
      await unmountRecordsScreen(tester);
    });
  }

  group('a moved entry whose name the new place\'s list holds', () {
    final matchScreen = find.byKey(const ValueKey('list-matches'));
    final allFromList = find.byKey(const ValueKey('list-match-all'));
    final carryOn = find.byKey(const ValueKey('list-match-continue'));

    /// North's list holds «Added Entry» too, as the server knows it.
    Future<FormTemplateModel> storeWithMatch() async {
      final form = await store(entries: ['pEast000001']);
      await storeEntry(db, 'sNorth00001', 'ou-north', name: 'Added Entry');
      return form;
    }

    Future<void> pickNorth(WidgetTester tester) async {
      await tester.tap(find
          .descendant(
              of: find.byType(ChoiceSheet<String>),
              matching: find.byType(ListTile))
          .first);
      await wait(tester);
      await tester.pumpAndSettle();
    }

    Future<DataInstance> theRecord(WidgetTester tester) async =>
        (await tester.runAsync(() => (db.select(db.dataInstances)
              ..where((r) => r.id.equals('rec00000001')))
            .getSingle()))!;

    for (final (screen, scale, locale, brightness) in [
      (const Size(360, 640), 1.0, const Locale('ar'), Brightness.light),
      (const Size(360, 640), 2.0, const Locale('ar'), Brightness.dark),
      (const Size(1280, 800), 1.3, const Locale('en'), Brightness.dark),
    ]) {
      testWidgets(
          'one screen lists it, both names; «من القائمة للجميع», continue, '
          'confirm: the record points at the list\'s entry '
          '(${screen.width.toInt()}, text $scale, ${locale.languageCode}, '
          '${brightness.name})', (tester) async {
        final form = (await tester.runAsync(storeWithMatch))!;
        await openTable(tester, form,
            screen: screen,
            locale: locale,
            textScale: scale,
            theme: appTheme(brightness: brightness));
        await selectTheRecordAndMove(tester);
        await pickNorth(tester);

        expect(matchScreen, findsOneWidget);
        // At a large text size the line is below the intro: scrolled to.
        await tester.scrollUntilVisible(
            find.text(S.current.listMatchInList('Added Entry')), 100,
            scrollable: find.descendant(
                of: matchScreen, matching: find.byType(Scrollable)));
        expect(
            find.text(S.current.listMatchAdded('Added Entry')), findsOneWidget);
        expect(find.text(S.current.listMatchInList('Added Entry')),
            findsOneWidget);
        expect(tester.widget<FilledButton>(carryOn).onPressed, isNull,
            reason: 'each line needs its answer');
        expect(tester.takeException(), isNull);
        await tester.tap(allFromList);
        await tester.pumpAndSettle();
        await tester.ensureVisible(carryOn);
        expect(isOnScreen(tester, carryOn, screen), isTrue);
        await tester.tap(carryOn);
        await wait(tester);
        await tester.pumpAndSettle();

        expect(find.text(S.current.recordEntriesFromList(1)), findsOneWidget);
        expect(find.text(S.current.recordEntriesGo(1)), findsNothing);
        final confirm = find.byKey(const ValueKey('record-move-confirm'));
        await tester.ensureVisible(confirm);
        await tester.tap(confirm);
        await wait(tester);
        final record = await theRecord(tester);
        expect(record.assignment, 'a-north');
        expect([
          for (final row in (record.formData!['visits'] as Map)['rows'] as List)
            (row as Map)['entry'],
        ], [
          'sNorth00001'
        ]);
        await unmountRecordsScreen(tester);
      });
    }

    testWidgets(
        '«أبقها جديدة»: the added entry moves with the record, as it is',
        (tester) async {
      final form = (await tester.runAsync(storeWithMatch))!;
      await openTable(tester, form);
      await selectTheRecordAndMove(tester);
      await pickNorth(tester);
      await tester
          .tap(find.byKey(const ValueKey('list-match-keep-pEast000001')));
      await tester.pumpAndSettle();
      await tester.tap(carryOn);
      await wait(tester);
      await tester.pumpAndSettle();
      expect(find.text(S.current.recordEntriesGo(1)), findsOneWidget);
      await tester.tap(find.byKey(const ValueKey('record-move-confirm')));
      await wait(tester);
      final entry = (await tester.runAsync(() => (db.select(db.referenceEntries)
            ..where((r) => r.uid.equals('pEast000001')))
          .getSingle()))!;
      expect(entry.orgUnitUid, 'ou-north');
      await unmountRecordsScreen(tester);
    });

    testWidgets('back from the screen writes nothing', (tester) async {
      final form = (await tester.runAsync(storeWithMatch))!;
      await openTable(tester, form);
      await selectTheRecordAndMove(tester);
      await pickNorth(tester);
      expect(matchScreen, findsOneWidget);
      await tester.binding.handlePopRoute();
      await wait(tester);
      await tester.pumpAndSettle();
      expect(matchScreen, findsNothing);
      expect(find.byKey(const ValueKey('record-move-confirm')), findsNothing);
      expect((await theRecord(tester)).assignment, 'a-east');
      await unmountRecordsScreen(tester);
    });
  });

  testWidgets(
      'a failure other than a block (the phone\'s database refuses the '
      'write) says nothing was changed, and nothing was', (tester) async {
    await tester.runAsync(() async {
      await store(entries: ['pEast000001']);
      await db.customStatement(
          'CREATE TRIGGER refuse_write BEFORE UPDATE ON data_instances '
          "BEGIN SELECT RAISE(ABORT, 'disk full'); END;");
    });
    await pumpRecordsScreen(
      tester,
      Scaffold(
        body: Builder(
          builder: (context) => Center(
            child: FilledButton(
              onPressed: () => moveRecordToAnotherPlace(context,
                  database: db, recordId: 'rec00000001'),
              child: const Text('move'),
            ),
          ),
        ),
      ),
      locale: const Locale('ar'),
      screen: const Size(360, 640),
      settle: false,
    );
    await tester.tap(find.text('move'));
    await wait(tester);
    await tester.pumpAndSettle();
    await tester.tap(find
        .descendant(
            of: find.byType(ChoiceSheet<String>),
            matching: find.byType(ListTile))
        .first);
    await wait(tester);
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('record-move-confirm')));
    await wait(tester);
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);
    expect(find.byKey(const ValueKey('placement-failed')), findsOneWidget);
    final record = (await tester.runAsync(() => (db.select(db.dataInstances)
          ..where((r) => r.id.equals('rec00000001')))
        .getSingle()))!;
    expect(record.assignment, 'a-east');
    final entry = (await tester.runAsync(() => (db.select(db.referenceEntries)
          ..where((r) => r.uid.equals('pEast000001')))
        .getSingle()))!;
    expect(entry.orgUnitUid, 'ou-east');
  });

  testWidgets(
      'a pick from the place\'s list blocks the whole record, alone: the '
      'reason names it, and nothing moves', (tester) async {
    final form =
        (await tester.runAsync(() => store(entries: ['sEast000001'])))!;
    await openTable(tester, form, textScale: 2.0);
    await selectTheRecordAndMove(tester);
    await tester.tap(find
        .descendant(
            of: find.byType(ChoiceSheet<String>),
            matching: find.byType(ListTile))
        .first);
    await wait(tester);
    await tester.pumpAndSettle();

    expect(find.byKey(const ValueKey('placement-blocked')), findsOneWidget);
    expect(find.text(S.current.placementListEntries('Listed Entry')),
        findsOneWidget);
    expect(find.byKey(const ValueKey('move-added-rows')), findsNothing,
        reason: 'no row could move');
    expect(find.byKey(const ValueKey('record-move-confirm')), findsNothing);
    // At 360 dp and text 2.0 the reason reads whole and its button is
    // reachable.
    expect(tester.takeException(), isNull);
    final ok = find.descendant(
        of: find.byKey(const ValueKey('placement-blocked')),
        matching: find.byType(FilledButton));
    await tester.ensureVisible(ok);
    expect(isOnScreen(tester, ok, const Size(360, 640)), isTrue);
    final record = (await tester.runAsync(() => (db.select(db.dataInstances)
          ..where((r) => r.id.equals('rec00000001')))
        .getSingle()))!;
    expect(record.assignment, 'a-east');
    await tester.tap(find.text(
        MaterialLocalizations.of(tester.element(find.byType(AlertDialog)))
            .okButtonLabel));
    await tester.pumpAndSettle();
    await unmountRecordsScreen(tester);
  });

  testWidgets(
      'with the server\'s moveSplit off, a ticked record offers no «نقل»',
      (tester) async {
    final form = (await tester.runAsync(() async {
      await keepTestSettings({'moveSplit': false});
      return store(entries: ['pEast000001']);
    }))!;
    await openTable(tester, form);

    await tester.tap(find.byType(Checkbox).last);
    await wait(tester, rounds: 3);

    expect(moveAction, findsNothing);
    expect(tester.takeException(), isNull);
    await unmountRecordsScreen(tester);
  });
}

/// Delays every read by [delay], as a phone holding many records does.
class _SlowReads extends QueryInterceptor {
  Duration delay = Duration.zero;

  @override
  Future<List<Map<String, Object?>>> runSelect(
      QueryExecutor executor, String statement, List<Object?> args) async {
    if (delay > Duration.zero) await Future<void>.delayed(delay);
    return executor.runSelect(statement, args);
  }
}

/// The colour the progress indicator [indicator] paints its arc in.
Color arcColor(Finder indicator) {
  Color? color;
  expect(
      indicator,
      paints
        ..everything((method, arguments) {
          if (method == #drawArc) color = (arguments[4] as Paint).color;
          return true;
        }));
  return color!;
}

/// The opaque colour painted right behind [finder]: the nearest surface
/// above it in its route (a card's, its tint included), else the route's
/// barrier over the page under it.
Color paintedBehind(WidgetTester tester, Finder finder) {
  Color? opaque(Color? color) => color != null && color.a == 1 ? color : null;
  RenderObject? node = tester.renderObject(finder).parent;
  while (node != null) {
    final color = switch (node) {
      RenderPhysicalShape() => opaque(node.color),
      RenderPhysicalModel() => opaque(node.color),
      RenderDecoratedBox(decoration: BoxDecoration(:final color)) =>
        opaque(color),
      RenderDecoratedBox(decoration: ShapeDecoration(:final color)) =>
        opaque(color),
      _ => null,
    };
    if (color != null) return color;
    node = node.parent;
  }
  final barrier =
      tester.widgetList<ModalBarrier>(find.byType(ModalBarrier)).last.color!;
  final page = Theme.of(tester.element(finder)).scaffoldBackgroundColor;
  return Color.alphaBlend(barrier, page);
}
