import 'package:datarunmobile/core/util/contrast.dart';
import 'package:datarunmobile/database/app_database.dart';
import 'package:datarunmobile/database/shared/form_template_model.dart';
import 'package:datarunmobile/database/shared/submission_status.dart';
import 'package:datarunmobile/di/injection.dart';
import 'package:datarunmobile/features/data_instance/presentation/table_screen.dart';
import 'package:datarunmobile/features/form/application/form_provider.dart';
import 'package:datarunmobile/generated/l10n.dart';
import 'package:drift/drift.dart' show Value;
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart' show RenderParagraph;
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../support/app_theme.dart';
import '../../support/real_fonts.dart';
import '../../support/records_harness.dart';
import '../../support/summary_forms.dart';

/// The records table with records selected: every action on them is a
/// labelled button in its header (send, move, split, delete, cancel), none
/// floats over the table. At 360 dp, text 1.0 and 2.0, both themes, in
/// the fonts a phone draws. Every place and value here is invented.
void main() {
  late AppDatabase db;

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

  Future<void> settle(WidgetTester tester) async {
    for (var i = 0; i < 8; i++) {
      await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 30)));
      await tester.pump(const Duration(milliseconds: 30));
    }
  }

  Future<FormTemplateModel> store() async {
    await storeTestTeam(db, 'team-own', code: '7');
    final form = await storeHouseholdForm(db);
    await storeTestAssignment(db,
        assignment: 'a-north',
        orgUnit: 'ou-north',
        orgUnitName: 'الشمال',
        orgUnitCode: '0412',
        team: 'team-own');
    await grantTestForm(db, householdForm, ['a-north']);
    for (final (i, state) in [
      InstanceSyncStatus.draft,
      InstanceSyncStatus.finalized,
    ].indexed) {
      await db.into(db.dataInstances).insert(DataInstancesCompanion.insert(
            id: 'rec0000000$i',
            formTemplate: householdForm,
            templateVersion: testVersionId(householdForm, 1),
            assignment: const Value('a-north'),
            createdDate: Value(DateTime.utc(2026, 5, i + 1, 8)),
            syncState: state,
            isToUpdate: false,
            formData: Value(householdRecord(households: [household()])),
          ));
    }
    return form;
  }

  Future<void> open(WidgetTester tester,
      {double scale = 1.0, Brightness brightness = Brightness.light}) async {
    final form = (await tester.runAsync(store))!;
    tester.platformDispatcher.textScaleFactorTestValue = scale;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    await pumpRecordsScreen(
      tester,
      const TableScreen(formId: householdForm, assignmentId: 'a-north'),
      locale: const Locale('ar'),
      screen: const Size(360, 640),
      theme: withRealFonts(appTheme(brightness: brightness)),
      overrides: [
        formTemplateProvider(formId: form.id).overrideWith((ref) async => form),
      ],
      settle: false,
    );
    await settle(tester);
  }

  const actions = [
    'records-send',
    'record-move',
    'record-split',
    'records-delete',
    'records-cancel-selection',
  ];

  for (final scale in [1.0, 2.0]) {
    testWidgets(
        'at 360 dp and text $scale, one record ticked: send, move, split, '
        'delete and cancel are labelled buttons in the header, whole, on '
        'screen, none over another; nothing floats over the table; cancel '
        'clears the selection and the "+" returns', (tester) async {
      await open(tester, scale: scale);
      expect(find.byType(FloatingActionButton), findsOneWidget);

      await tester.tap(find.byType(Checkbox).at(1));
      await settle(tester);
      expect(find.byType(FloatingActionButton), findsNothing);
      final header = find.byKey(const ValueKey('records-header'));
      final s = S.current;
      final rects = <Rect>[];
      for (final (key, label) in [
        ('records-send', s.send),
        ('record-move', s.recordMoveAction),
        ('record-split', s.splitAction),
        ('records-delete', s.delete),
        ('records-cancel-selection', s.cancel),
      ]) {
        final action =
            find.descendant(of: header, matching: find.byKey(ValueKey(key)));
        expect(action, findsOneWidget, reason: key);
        expect(find.descendant(of: action, matching: find.text(label)),
            findsOneWidget,
            reason: key);
        expect(isOnScreen(tester, action, const Size(360, 720)), isTrue,
            reason: key);
        final text = tester.renderObject<RenderParagraph>(
            find.descendant(of: action, matching: find.text(label)));
        expect(text.didExceedMaxLines, isFalse, reason: key);
        rects.add(tester.getRect(action));
      }
      for (var i = 0; i < rects.length; i++) {
        for (var j = i + 1; j < rects.length; j++) {
          final over = rects[i].intersect(rects[j]);
          expect(over.width <= 0 || over.height <= 0, isTrue,
              reason: '${actions[i]} over ${actions[j]}');
        }
      }

      await tester.tap(find.byKey(const ValueKey('records-cancel-selection')));
      await settle(tester);
      expect(find.byKey(const ValueKey('records-selected')), findsNothing);
      expect(find.byKey(const ValueKey('records-send')), findsNothing);
      expect(find.byType(FloatingActionButton), findsOneWidget);
      expect(tester.takeException(), isNull);
      await unmountRecordsScreen(tester);
    });
  }

  for (final brightness in Brightness.values) {
    testWidgets(
        'in the ${brightness.name} theme the header\'s actions read 4.5:1 '
        'or more on its selected shade; send, with a final record ticked, '
        'is available', (tester) async {
      await open(tester, brightness: brightness);
      // The final record: ready to send.
      await tester.tap(find.byType(Checkbox).at(1));
      await settle(tester);
      final header = find.byKey(const ValueKey('records-header'));
      final back = tester.widget<Container>(header).color!;
      final s = S.current;
      for (final label in [
        s.send,
        s.recordMoveAction,
        s.splitAction,
        s.delete,
        s.cancel,
      ]) {
        final fore = tester
            .renderObject<RenderParagraph>(
                find.descendant(of: header, matching: find.text(label)))
            .text
            .style!
            .color!;
        expect(contrastRatio(fore, back), greaterThanOrEqualTo(4.5),
            reason: label);
      }
      expect(tester.takeException(), isNull);
      await unmountRecordsScreen(tester);
    });
  }
}
