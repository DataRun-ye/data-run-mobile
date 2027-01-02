import 'package:datarunmobile/app/stacked/app.router.dart';
import 'package:datarunmobile/commons/custom_widgets/choice_sheet.dart';
import 'package:datarunmobile/core/util/contrast.dart';
import 'package:datarunmobile/database/app_database.dart';
import 'package:datarunmobile/database/shared/form_template_model.dart';
import 'package:datarunmobile/database/shared/submission_status.dart';
import 'package:datarunmobile/di/injection.dart';
import 'package:datarunmobile/features/data_instance/presentation/record_place_actions.dart';
import 'package:datarunmobile/features/data_instance/presentation/table_screen.dart';
import 'package:datarunmobile/features/form/application/form_provider.dart';
import 'package:datarunmobile/generated/l10n.dart';
import 'package:drift/drift.dart' show Value;
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart' show RenderParagraph;
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:stacked_services/stacked_services.dart';

import '../../support/place_finders.dart';
import '../../support/placement_forms.dart';
import '../../support/records_harness.dart';
import '../../support/sheet_heading.dart';

/// Splitting rows of a record into a new record in another place, from the
/// records table, tap by tap.
/// Every place, name and value here is invented.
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

  /// One record in East: row 1 an entry added on this phone, row 2 a pick
  /// from East's list, row 3 another added entry.
  Future<FormTemplateModel> store() async {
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
        name: 'Added One', addedOnPhone: true);
    await storeEntry(db, 'pEast000003', 'ou-east',
        name: 'Added Three', addedOnPhone: true);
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
                for (final (i, entry)
                    in ['pEast000001', 'sEast000001', 'pEast000003'].indexed)
                  {'_id': 'row$i', '_index': i + 1, 'entry': entry, 'count': i},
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

  Future<void> openSplit(WidgetTester tester, FormTemplateModel form,
      {Size screen = const Size(360, 640),
      Locale locale = const Locale('ar'),
      double textScale = 1}) async {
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
      settle: false,
    );
    await wait(tester);
    await tester.tap(find.byType(Checkbox).last);
    await wait(tester, rounds: 3);
    // The header scrolls when its actions outgrow it (the test font, text
    // 2.0).
    await tester.ensureVisible(find.byKey(const ValueKey('record-move')));
    await tester.tap(find.byKey(const ValueKey('record-move')));
    await wait(tester);
    await tester.pumpAndSettle();
    // The move's sheet: the whole record, or rows of its repeat.
    await tester.tap(find.text(S.current.moveRowsOf('Rows')));
    await wait(tester);
    await tester.pumpAndSettle();
    expect(find.byType(SplitRecordScreen), findsOneWidget);
  }

  Future<void> choose(WidgetTester tester, String rowKey) async {
    final row = find.byKey(ValueKey('split-row-$rowKey'));
    await tester.scrollUntilVisible(row, 80,
        scrollable: find.descendant(
            of: find.byType(SplitRecordScreen),
            matching: find.byType(Scrollable)));
    await tester.ensureVisible(row);
    await tester.pumpAndSettle();
    await tester.tap(row);
    await tester.pumpAndSettle();
  }

  final choosePlace = find.byKey(const ValueKey('split-choose-place'));

  for (final (screen, scale, locale) in [
    (const Size(360, 640), 1.0, const Locale('ar')),
    (const Size(360, 640), 2.0, const Locale('ar')),
    (const Size(1280, 800), 1.3, const Locale('en')),
    (const Size(1920, 1080), 1.0, const Locale('ar')),
  ]) {
    testWidgets(
        'select, «نقل», «صفوف من "Rows"», tick rows, choose the place, '
        'confirm: a new record holds them (${screen.width.toInt()}, text $scale, '
        '${locale.languageCode})', (tester) async {
      final form = (await tester.runAsync(store))!;
      await openSplit(tester, form,
          screen: screen, locale: locale, textScale: scale);
      expect(find.text('Added One · Count: 0', skipOffstage: false),
          findsOneWidget);
      expect(tester.widget<FilledButton>(choosePlace).onPressed, isNull,
          reason: 'no row chosen yet');

      await choose(tester, 'row0');
      await choose(tester, 'row2');
      expect(find.text(S.current.splitChosen(2, 3)), findsOneWidget);
      expect(isOnScreen(tester, choosePlace, screen), isTrue);
      expect(tester.takeException(), isNull);
      await tester.tap(choosePlace);
      await wait(tester);
      await tester.pumpAndSettle();
      expectSheetHeading(tester, S.current.choosePlace, subtitle: 'Visits');
      await tester.tap(find
          .descendant(
              of: find.byType(ChoiceSheet<String>),
              matching: find.byType(ListTile))
          .first);
      await wait(tester);
      await tester.pumpAndSettle();

      final confirm = find.byKey(const ValueKey('record-split-confirm'));
      // Short lines: that it cannot be undone, what goes where, what
      // stays, what to do next.
      final lines = tester
          .widgetList<Text>(find.descendant(
              of: find.byKey(const ValueKey('placement-confirm')),
              matching: find.byType(Text)))
          .map(plainText)
          .toList();
      // Each place by its name, its code after it.
      final north = shownPlace('Place 0412', code: '0412');
      expect(lines.indexOf(S.current.splitCannotUndo),
          lessThan(lines.indexOf(S.current.splitTo(2, north))),
          reason: 'said first');
      for (final line in [
        S.current.placementFrom(shownPlace('Place 0415', code: '0415')),
        S.current.splitTo(2, north),
        S.current.splitRest(1),
        S.current.splitDraftsNext,
      ]) {
        expect(lines, contains(line));
      }
      final leftEmpty = S.current.splitLeftEmpty('').split(':').first;
      expect(lines.where((line) => line!.contains(leftEmpty)), isEmpty,
          reason: 'the work day is copied: nothing is left empty');
      await tester.ensureVisible(confirm);
      expect(isOnScreen(tester, confirm, screen), isTrue);
      expect(tester.takeException(), isNull);
      await tester.tap(confirm);
      await wait(tester);
      await tester.pumpAndSettle();

      expect(find.byType(SplitRecordScreen), findsNothing);
      expect(
          find.text(
              S.current.splitDone(shownPlace('Place 0412', code: '0412'))),
          findsOneWidget);
      final records =
          (await tester.runAsync(() => db.select(db.dataInstances).get()))!;
      expect(records, hasLength(2));
      final made = records.firstWhere((r) => r.id != 'rec00000001');
      expect(made.assignment, 'a-north');
      // A way to the new draft, out of sight in the other place's table.
      await tester.tap(find.text(S.current.splitOpenNew));
      await tester.pump();
      expect(navigation.opened, [(made.id, 'a-north')]);
      expect([
        for (final row in (made.formData!['visits'] as Map)['rows'] as List)
          (row as Map)['entry'],
      ], [
        'pEast000001',
        'pEast000003'
      ]);
      await unmountRecordsScreen(tester);
    });
  }

  testWidgets('a row with no values is named once by its number, not twice',
      (tester) async {
    final form = (await tester.runAsync(() async {
      final form = await store();
      await (db.update(db.dataInstances)
            ..where((r) => r.id.equals('rec00000001')))
          .write(const DataInstancesCompanion(
              formData: Value({
        'visits': {
          'rows': [
            {'_id': 'row0', '_index': 1},
            {'_id': 'row1', '_index': 2, 'count': 5},
          ],
        },
      })));
      return form;
    }))!;
    await openSplit(tester, form);
    expect(find.text(S.current.splitRow(1)), findsOneWidget);
    expect(find.text('Count: 5'), findsOneWidget);
    await unmountRecordsScreen(tester);
  });

  testWidgets(
      'on a wide screen a row\'s checkbox stays near its text: the rows keep '
      'a readable width', (tester) async {
    final form = (await tester.runAsync(store))!;
    await openSplit(tester, form, screen: const Size(1920, 1080));
    final row = find.byKey(const ValueKey('split-row-row0'));
    expect(tester.getSize(row).width, lessThanOrEqualTo(720));
    final box = tester
        .getRect(find.descendant(of: row, matching: find.byType(Checkbox)));
    final text = tester.getRect(
        find.descendant(of: row, matching: find.text('Added One · Count: 0')));
    expect((box.center.dx - text.center.dx).abs(), lessThan(720));
    expect(tester.takeException(), isNull);
    await unmountRecordsScreen(tester);
  });

  testWidgets(
      'the confirmation names, in one line, the values the new record leaves '
      'empty; none when it leaves none', (tester) async {
    final form = (await tester.runAsync(() async {
      final form = await store();
      await (db.update(db.dataInstances)
            ..where((r) => r.id.equals('rec00000001')))
          .write(const DataInstancesCompanion(
              formData: Value({
        'main': {'workDay': '2026-05-01', 'owner': 'sEast000001'},
        'visits': {
          'rows': [
            {'_id': 'row0', '_index': 1, 'entry': 'pEast000001', 'count': 0},
            {'_id': 'row1', '_index': 2, 'count': 1},
          ],
        },
      })));
      return form;
    }))!;
    await openSplit(tester, form, textScale: 2.0);
    await choose(tester, 'row0');
    await tester.tap(choosePlace);
    await wait(tester);
    await tester.pumpAndSettle();
    await tester.tap(find
        .descendant(
            of: find.byType(ChoiceSheet<String>),
            matching: find.byType(ListTile))
        .first);
    await wait(tester);
    await tester.pumpAndSettle();
    expect(find.text(S.current.splitLeftEmpty('Owner')), findsOneWidget);
    expect(tester.takeException(), isNull);
    await unmountRecordsScreen(tester);
  });

  testWidgets(
      'every row chosen is the whole record: the screen says so, and going '
      'on moves the whole record, never leaving an empty one', (tester) async {
    final form = (await tester.runAsync(() async {
      final form = await store();
      // Every row free to go: an added entry, a count, an added entry;
      // a pick from the list outside the rows.
      await (db.update(db.dataInstances)
            ..where((r) => r.id.equals('rec00000001')))
          .write(const DataInstancesCompanion(
              formData: Value({
        'main': {'workDay': '2026-05-01', 'owner': 'sEast000001'},
        'visits': {
          'rows': [
            {'_id': 'row0', '_index': 1, 'entry': 'pEast000001', 'count': 0},
            {'_id': 'row1', '_index': 2, 'count': 1},
            {'_id': 'row2', '_index': 3, 'entry': 'pEast000003', 'count': 2},
          ],
        },
      })));
      return form;
    }))!;
    await openSplit(tester, form, textScale: 1.3);
    for (final key in ['row0', 'row1', 'row2']) {
      await choose(tester, key);
    }
    expect(find.byKey(const ValueKey('move-all-rows')), findsOneWidget);
    expect(tester.widget<FilledButton>(choosePlace).onPressed, isNotNull);
    await tester.tap(choosePlace);
    await wait(tester);
    await tester.pumpAndSettle();
    expect(find.byType(SplitRecordScreen), findsNothing);
    // The whole record's move: its place picker.
    expect(find.byType(ChoiceSheet<String>), findsOneWidget);
    await tester.tap(find
        .descendant(
            of: find.byType(ChoiceSheet<String>),
            matching: find.byType(ListTile))
        .first);
    await wait(tester);
    await tester.pumpAndSettle();
    // Its list pick blocks it; no rows are offered again.
    expect(find.text(S.current.placementListEntries('Listed Entry')),
        findsOneWidget);
    final records =
        (await tester.runAsync(() => db.select(db.dataInstances).get()))!;
    expect(records, hasLength(1), reason: 'no new record');
    await unmountRecordsScreen(tester);
  });

  testWidgets(
      'rows carrying an entry whose name the new place\'s list holds: the '
      'same screen asks; from the list, the new record points at the '
      'list\'s entry', (tester) async {
    final form = (await tester.runAsync(() async {
      final form = await store();
      await storeEntry(db, 'sNorth00001', 'ou-north', name: 'Added One');
      return form;
    }))!;
    await openSplit(tester, form);
    await choose(tester, 'row0');
    await tester.tap(choosePlace);
    await wait(tester);
    await tester.pumpAndSettle();
    await tester.tap(find
        .descendant(
            of: find.byType(ChoiceSheet<String>),
            matching: find.byType(ListTile))
        .first);
    await wait(tester);
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('list-matches')), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('list-match-from-pEast000001')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('list-match-continue')));
    await wait(tester);
    await tester.pumpAndSettle();
    expect(find.text(S.current.recordEntriesFromList(1)), findsOneWidget);
    await tester
        .ensureVisible(find.byKey(const ValueKey('record-split-confirm')));
    await tester.tap(find.byKey(const ValueKey('record-split-confirm')));
    await wait(tester);
    await tester.pumpAndSettle();
    final records =
        (await tester.runAsync(() => db.select(db.dataInstances).get()))!;
    final made = records.firstWhere((r) => r.id != 'rec00000001');
    expect([
      for (final row in (made.formData!['visits'] as Map)['rows'] as List)
        (row as Map)['entry'],
    ], [
      'sNorth00001'
    ]);
    await unmountRecordsScreen(tester);
  });

  testWidgets(
      'a failure other than a block (the phone\'s database refuses the '
      'write) says nothing was changed, and nothing was', (tester) async {
    final form = (await tester.runAsync(store))!;
    await openSplit(tester, form);
    await tester.runAsync(() => db.customStatement(
        'CREATE TRIGGER refuse_write BEFORE UPDATE ON data_instances '
        "BEGIN SELECT RAISE(ABORT, 'disk full'); END;"));
    await choose(tester, 'row0');
    await tester.tap(choosePlace);
    await wait(tester);
    await tester.pumpAndSettle();
    await tester.tap(find
        .descendant(
            of: find.byType(ChoiceSheet<String>),
            matching: find.byType(ListTile))
        .first);
    await wait(tester);
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('record-split-confirm')));
    await wait(tester);
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);
    expect(find.byKey(const ValueKey('placement-failed')), findsOneWidget);
    expect(find.byType(SplitRecordScreen), findsOneWidget,
        reason: 'the rows stay chosen, to try again');
    final records =
        (await tester.runAsync(() => db.select(db.dataInstances).get()))!;
    expect(records, hasLength(1), reason: 'no new record');
    expect(((records.single.formData!['visits'] as Map)['rows'] as List),
        hasLength(3));
    await unmountRecordsScreen(tester);
  });

  /// A screen whose button starts the move of [recordId], as the header
  /// does.
  Future<void> pumpSplitButton(WidgetTester tester, String recordId) =>
      pumpRecordsScreen(
        tester,
        Scaffold(
          body: Builder(
            builder: (context) => Center(
              child: FilledButton(
                onPressed: () => moveRecordToAnotherPlace(context,
                    database: db, recordId: recordId),
                child: const Text('move'),
              ),
            ),
          ),
        ),
        locale: const Locale('ar'),
        screen: const Size(360, 640),
        settle: false,
      );

  testWidgets(
      'a record whose form version cannot be read says so, not that it has '
      'no rows', (tester) async {
    await tester.runAsync(() async {
      await store();
      await db.into(db.dataInstances).insert(DataInstancesCompanion.insert(
            id: 'rec00000002',
            formTemplate: listForm,
            templateVersion: 'missing-version',
            assignment: const Value('a-east'),
            syncState: InstanceSyncStatus.draft,
            isToUpdate: false,
          ));
    });
    await pumpSplitButton(tester, 'rec00000002');
    await tester.tap(find.text('move'));
    await wait(tester);
    await tester.pumpAndSettle();
    expect(find.text(S.current.placementUnreadable), findsOneWidget);
    expect(find.byType(SplitRecordScreen), findsNothing);
  });

  testWidgets(
      'a record of one row asks nothing of rows: «نقل» goes straight to the '
      'place', (tester) async {
    await tester.runAsync(() async {
      await store();
      await db.into(db.dataInstances).insert(DataInstancesCompanion.insert(
            id: 'rec00000002',
            formTemplate: listForm,
            templateVersion: testVersionId(listForm, 1),
            assignment: const Value('a-east'),
            syncState: InstanceSyncStatus.draft,
            isToUpdate: false,
            formData: const Value({
              'visits': {
                'rows': [
                  {'_id': 'onlyRow', '_index': 1, 'count': 4},
                ],
              },
            }),
          ));
    });
    await pumpSplitButton(tester, 'rec00000002');
    await tester.tap(find.text('move'));
    await wait(tester);
    await tester.pumpAndSettle();
    expect(find.byType(SplitRecordScreen), findsNothing);
    expect(find.text(S.current.moveWholeRecord), findsNothing,
        reason: 'no sheet');
    expect(find.byType(ChoiceSheet<String>), findsOneWidget,
        reason: 'the place picker');
  });

  group('one «نقل» for the record or its rows', () {
    /// Ticks the record and taps «نقل»: the sheet asking what moves.
    Future<void> openMove(WidgetTester tester, FormTemplateModel form) async {
      await pumpRecordsScreen(
        tester,
        TableScreen(formId: listForm, assignmentId: 'a-east'),
        overrides: [
          formTemplateProvider(formId: listForm)
              .overrideWith((ref) async => form),
        ],
        locale: const Locale('ar'),
        screen: const Size(360, 640),
        settle: false,
      );
      await wait(tester);
      await tester.tap(find.byType(Checkbox).last);
      await wait(tester, rounds: 3);
      await tester.tap(find.byKey(const ValueKey('record-move')));
      await wait(tester);
      await tester.pumpAndSettle();
    }

    Future<void> pickFirstPlace(WidgetTester tester) async {
      await tester.tap(find
          .descendant(
              of: find.byType(ChoiceSheet<String>),
              matching: find.byType(ListTile))
          .first);
      await wait(tester);
      await tester.pumpAndSettle();
    }

    Future<List<DataInstance>> records(WidgetTester tester) async =>
        (await tester.runAsync(() => db.select(db.dataInstances).get()))!;

    testWidgets(
        'the sheet «نقل السجل» names the place the record is in and asks '
        'what moves: «السجل كله» or «صفوف من "Rows"»; dismissed, nothing '
        'changes', (tester) async {
      final form = (await tester.runAsync(store))!;
      await openMove(tester, form);

      expectSheetHeading(tester, S.current.recordMoveTitle,
          subtitle:
              S.current.placementFrom(shownPlace('Place 0415', code: '0415')));
      expect(find.text(S.current.moveWholeRecord), findsOneWidget);
      expect(find.text(S.current.moveRowsOf('Rows')), findsOneWidget);
      await tester.tapAt(const Offset(180, 20));
      await tester.pumpAndSettle();
      expect(find.byType(ChoiceSheet<Object>), findsNothing);
      final all = await records(tester);
      expect(all, hasLength(1));
      expect(all.single.assignment, 'a-east');
      await unmountRecordsScreen(tester);
    });

    testWidgets(
        'the whole record held back by a pick from its place\'s list, rows '
        'added on the phone: the block says they can go alone and offers '
        'it; they come ticked, «متابعة» goes to the place already chosen, '
        'and a new record there holds them', (tester) async {
      final form = (await tester.runAsync(store))!;
      await openMove(tester, form);
      await tester.tap(find.text(S.current.moveWholeRecord));
      await wait(tester);
      await tester.pumpAndSettle();
      await pickFirstPlace(tester);

      expect(find.text(S.current.placementListEntriesRows('Listed Entry')),
          findsOneWidget);
      await tester.tap(find.byKey(const ValueKey('move-added-rows')));
      await wait(tester);
      await tester.pumpAndSettle();
      expect(find.byType(SplitRecordScreen), findsOneWidget);
      CheckboxListTile row(String key) => tester
          .widget<CheckboxListTile>(find.byKey(ValueKey('split-row-$key')));
      expect([row('row0').value, row('row2').value], [true, true]);
      // The list's row stays: shown unavailable, with its reason.
      final listed = find.byKey(const ValueKey('split-row-row1'));
      expect(find.descendant(of: listed, matching: find.byType(Checkbox)),
          findsNothing);
      expect(
          find.descendant(
              of: listed,
              matching: find.textContaining(S.current.splitRowFromList)),
          findsOneWidget);
      // Where the rows leave, and where they go: the place chosen.
      for (final line in [
        S.current.placementFrom(shownPlace('Place 0415', code: '0415')),
        S.current.recordMoveTo(shownPlace('Place 0412', code: '0412')),
      ]) {
        expect(
            find.descendant(
                of: find.byType(SplitRecordScreen), matching: find.text(line)),
            findsOneWidget,
            reason: line);
      }
      expect(find.text(S.current.moveContinue), findsOneWidget);
      await tester.tap(choosePlace);
      await wait(tester);
      await tester.pumpAndSettle();
      expect(find.byType(ChoiceSheet<String>), findsNothing,
          reason: 'the place is not asked again');
      await tester.tap(find.byKey(const ValueKey('record-split-confirm')));
      await wait(tester);
      await tester.pumpAndSettle();

      final all = await records(tester);
      expect(all, hasLength(2));
      final made = all.firstWhere((r) => r.id != 'rec00000001');
      final kept = all.firstWhere((r) => r.id == 'rec00000001');
      expect(made.assignment, 'a-north');
      expect([
        for (final r in (made.formData!['visits'] as Map)['rows'] as List)
          (r as Map)['entry'],
      ], [
        'pEast000001',
        'pEast000003'
      ]);
      expect(kept.assignment, 'a-east');
      expect([
        for (final r in (kept.formData!['visits'] as Map)['rows'] as List)
          (r as Map)['entry'],
      ], [
        'sEast000001'
      ]);
      await unmountRecordsScreen(tester);
    });

    testWidgets(
        'cancel at each step writes nothing: the block\'s offer, the rows\' '
        'screen, the confirmation', (tester) async {
      final form = (await tester.runAsync(store))!;
      Future<void> toOffer() async {
        await openMove(tester, form);
        await tester.tap(find.text(S.current.moveWholeRecord));
        await wait(tester);
        await tester.pumpAndSettle();
        await pickFirstPlace(tester);
      }

      Future<void> nothingChanged() async {
        final all = await records(tester);
        expect(all, hasLength(1));
        expect(all.single.assignment, 'a-east');
        expect(((all.single.formData!['visits'] as Map)['rows'] as List),
            hasLength(3));
        await unmountRecordsScreen(tester);
      }

      // The offer declined.
      await toOffer();
      await tester.tap(find.text(MaterialLocalizations.of(
              tester.element(find.byKey(const ValueKey('move-added-rows'))))
          .cancelButtonLabel));
      await tester.pumpAndSettle();
      await nothingChanged();

      // The rows' screen left.
      await toOffer();
      await tester.tap(find.byKey(const ValueKey('move-added-rows')));
      await wait(tester);
      await tester.pumpAndSettle();
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(find.byType(SplitRecordScreen), findsNothing);
      await nothingChanged();

      // The confirmation cancelled.
      await toOffer();
      await tester.tap(find.byKey(const ValueKey('move-added-rows')));
      await wait(tester);
      await tester.pumpAndSettle();
      await tester.tap(choosePlace);
      await wait(tester);
      await tester.pumpAndSettle();
      await tester.tap(find.text(MaterialLocalizations.of(
              tester.element(find.byKey(const ValueKey('placement-confirm'))))
          .cancelButtonLabel));
      await tester.pumpAndSettle();
      await nothingChanged();
    });

    testWidgets(
        'the whole record, no pick from a list: the confirmation says the '
        'whole record moves; it moves, and «فتح السجل» opens it there',
        (tester) async {
      final form = (await tester.runAsync(() async {
        final form = await store();
        await (db.update(db.dataInstances)
              ..where((r) => r.id.equals('rec00000001')))
            .write(DataInstancesCompanion(
                formData: Value({
          'main': {'workDay': '2026-05-01'},
          'visits': {
            'rows': [
              {'_id': 'row0', '_index': 1, 'entry': 'pEast000001', 'count': 0},
              {'_id': 'row2', '_index': 2, 'entry': 'pEast000003', 'count': 2},
            ],
          },
        })));
        return form;
      }))!;
      await openMove(tester, form);
      await tester.tap(find.text(S.current.moveWholeRecord));
      await wait(tester);
      await tester.pumpAndSettle();
      await pickFirstPlace(tester);

      expect(
          find.descendant(
              of: find.byKey(const ValueKey('placement-confirm')),
              matching: find.text(S.current.recordMoveAll)),
          findsOneWidget);
      await tester.tap(find.byKey(const ValueKey('record-move-confirm')));
      await wait(tester);
      await tester.pumpAndSettle();
      final all = await records(tester);
      expect(all.single.assignment, 'a-north');
      await tester.tap(find.text(S.current.splitOpenNew));
      await tester.pump();
      expect(navigation.opened, [('rec00000001', 'a-north')]);
      await unmountRecordsScreen(tester);
    });
  });

  testWidgets(
      'a record of two repeats: every row of one ticked is a rows move, '
      'not the whole record: the screen and the confirmation say the other '
      'repeat\'s rows stay, and only the ticked rows go', (tester) async {
    final form = (await tester.runAsync(() async {
      final form = await storeTwoRepeatsForm(db);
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
        await grantForm(db, assignment, twoRepeatsForm);
      }
      await db.into(db.dataInstances).insert(DataInstancesCompanion.insert(
            id: 'rec00000002',
            formTemplate: twoRepeatsForm,
            templateVersion: testVersionId(twoRepeatsForm, 1),
            assignment: const Value('a-east'),
            syncState: InstanceSyncStatus.finalized,
            isToUpdate: false,
            formData: Value({
              'main': {'workDay': '2026-05-01', 'status': 'DONE'},
              'visit': {
                'rows': [
                  for (var i = 1; i <= 2; i++)
                    {'_id': 'r$i', '_index': i, 'count': i},
                ],
                'notes': [
                  for (var i = 1; i <= 3; i++)
                    {'_id': 'n$i', '_index': i, 'note': 'Note $i'},
                ],
              },
            }),
          ));
      return form;
    }))!;
    await pumpRecordsScreen(
      tester,
      TableScreen(formId: twoRepeatsForm, assignmentId: 'a-east'),
      overrides: [
        formTemplateProvider(formId: twoRepeatsForm)
            .overrideWith((ref) async => form),
      ],
      locale: const Locale('ar'),
      screen: const Size(360, 640),
      settle: false,
    );
    await wait(tester);
    await tester.tap(find.byType(Checkbox).last);
    await wait(tester, rounds: 3);
    await tester.tap(find.byKey(const ValueKey('record-move')));
    await wait(tester);
    await tester.pumpAndSettle();
    await tester.tap(find.text(S.current.moveRowsOf('Rows')));
    await wait(tester);
    await tester.pumpAndSettle();
    await choose(tester, 'r1');
    await choose(tester, 'r2');

    final stays = S.current.splitRestOthers('"Notes"');
    expect(find.byKey(const ValueKey('move-all-rows')), findsNothing,
        reason: 'not the whole record');
    expect(find.text(stays), findsOneWidget);
    await tester.tap(choosePlace);
    await wait(tester);
    await tester.pumpAndSettle();
    expect(find.byType(SplitRecordScreen), findsOneWidget,
        reason: 'the rows\' move goes on');
    await tester.tap(find
        .descendant(
            of: find.byType(ChoiceSheet<String>),
            matching: find.byType(ListTile))
        .first);
    await wait(tester);
    await tester.pumpAndSettle();
    final confirmation = find.byKey(const ValueKey('placement-confirm'));
    expect(find.descendant(of: confirmation, matching: find.text(stays)),
        findsOneWidget);
    expect(
        find.descendant(
            of: confirmation, matching: find.text(S.current.recordMoveAll)),
        findsNothing);
    await tester.tap(find.byKey(const ValueKey('record-split-confirm')));
    await wait(tester);
    await tester.pumpAndSettle();

    final all =
        (await tester.runAsync(() => db.select(db.dataInstances).get()))!;
    expect(all, hasLength(2));
    final kept = all.firstWhere((r) => r.id == 'rec00000002');
    final made = all.firstWhere((r) => r.id != 'rec00000002');
    expect(kept.assignment, 'a-east');
    expect(((kept.formData!['visit'] as Map)['notes'] as List), hasLength(3));
    expect(((kept.formData!['visit'] as Map)['rows'] as List), isEmpty);
    expect(made.assignment, 'a-north');
    expect(((made.formData!['visit'] as Map)['rows'] as List), hasLength(2));
    expect(((made.formData!['visit'] as Map)['notes'] as List), isEmpty);
    expect(tester.takeException(), isNull);
    await unmountRecordsScreen(tester);
  });

  testWidgets(
      'a row holding a pick from the place\'s list is shown unavailable, '
      'with its reason, and cannot be ticked; the others can', (tester) async {
    final form = (await tester.runAsync(store))!;
    await openSplit(tester, form);
    final listed = find.byKey(const ValueKey('split-row-row1'));
    expect(listed, findsOneWidget);
    expect(find.descendant(of: listed, matching: find.byType(Checkbox)),
        findsNothing,
        reason: 'nothing to tick');
    expect(
        find.descendant(
            of: listed,
            matching: find.textContaining(S.current.splitRowFromList)),
        findsOneWidget);
    await tester.tap(listed);
    await tester.pumpAndSettle();
    expect(find.text(S.current.splitChosen(0, 3)), findsOneWidget);
    expect(tester.widget<FilledButton>(choosePlace).onPressed, isNull);
    // The words read 4.5:1 or more on the page.
    final page = Theme.of(tester.element(listed)).scaffoldBackgroundColor;
    for (final paragraph in tester.renderObjectList<RenderParagraph>(
        find.descendant(of: listed, matching: find.byType(RichText)))) {
      expect(contrastRatio(paragraph.text.style!.color!, page),
          greaterThanOrEqualTo(4.5),
          reason: paragraph.text.toPlainText());
    }
    await choose(tester, 'row0');
    expect(find.text(S.current.splitChosen(1, 3)), findsOneWidget);
    await unmountRecordsScreen(tester);
  });

  testWidgets(
      'the rows screen names the place the rows leave, and not one they go '
      'to before it is chosen', (tester) async {
    final form = (await tester.runAsync(store))!;
    await openSplit(tester, form);
    final screen = find.byType(SplitRecordScreen);
    expect(
        find.descendant(
            of: screen,
            matching: find.text(S.current
                .placementFrom(shownPlace('Place 0415', code: '0415')))),
        findsOneWidget);
    expect(
        find.descendant(
            of: screen,
            matching: find.textContaining(
                S.current.recordMoveTo('').replaceAll('.', '').trim())),
        findsNothing);
    await unmountRecordsScreen(tester);
  });
}

/// Records the records the screens open instead of opening them.
class _RecordingNavigation extends NavigationService {
  final opened = <(String?, String?)>[];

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
      opened.add((arguments.submissionId, arguments.assignmentId));
    }
    return Future<T?>.value();
  }
}
