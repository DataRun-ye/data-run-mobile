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
import '../../support/records_table.dart';
import '../../support/summary_forms.dart';

/// The records table at 360 dp and the text sizes a phone offers, in the
/// fonts a phone draws: its form's name, its column headers and its pager
/// show whole, and the rows-per-page choice stays on screen. Every place
/// and value here is invented.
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

  /// North's records, one of each state but sending.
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
      InstanceSyncStatus.synced,
      InstanceSyncStatus.syncFailed,
    ].indexed) {
      await db.into(db.dataInstances).insert(DataInstancesCompanion.insert(
            id: 'rec0000000$i',
            formTemplate: householdForm,
            templateVersion: testVersionId(householdForm, 1),
            assignment: const Value('a-north'),
            createdDate: Value(DateTime.utc(2026, 5, i + 1, 8)),
            syncState: state,
            isToUpdate: state == InstanceSyncStatus.synced,
            formData: Value(householdRecord(households: [household()])),
          ));
    }
    return form;
  }

  /// The texts of [finder] that are cut: drawn narrower than they are, or
  /// on fewer lines than they need.
  List<String> cut(WidgetTester tester, Finder finder) => [
        for (final element in finder.evaluate())
          if (element.renderObject case final RenderParagraph paragraph
              when paragraph.didExceedMaxLines ||
                  paragraph.size.width + 0.5 <
                      paragraph.getMinIntrinsicWidth(double.infinity))
            paragraph.text.toPlainText(),
      ];

  for (final scale in [1.0, 2.0]) {
    testWidgets(
        'at 360 dp and text $scale: the form\'s name, every column header '
        'and the pager show whole; the rows-per-page choice and the first, '
        'previous, next and last pages are on screen', (tester) async {
      final form = (await tester.runAsync(store))!;
      tester.platformDispatcher.textScaleFactorTestValue = scale;
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      await pumpRecordsScreen(
        tester,
        const TableScreen(formId: householdForm, assignmentId: 'a-north'),
        locale: const Locale('ar'),
        screen: const Size(360, 720),
        theme: withRealFonts(appTheme()),
        overrides: [
          formTemplateProvider(formId: form.id)
              .overrideWith((ref) async => form),
        ],
        settle: false,
      );
      await settle(tester);
      expect(tester.takeException(), isNull);

      final header = find.byKey(const ValueKey('records-header'));
      expect(
          cut(tester,
              find.descendant(of: header, matching: find.text('Distribution'))),
          isEmpty,
          reason: 'the form\'s name');
      // Every column's header, each scrolled into view: the table builds
      // the columns in view.
      final columns = recordsTable(tester).columns.length;
      for (var index = 0; index < columns; index++) {
        final label = recordsTable(tester).columns[index].tooltip!;
        if (index >= recordsTable(tester).pinnedColumnCount) {
          await scrollRecordsToColumn(tester, label);
        }
        final heading = find.descendant(
            of: find.byWidget(recordsTable(tester).columns[index].label),
            matching: find.byType(RichText));
        expect(heading, findsWidgets, reason: label);
        expect(cut(tester, heading), isEmpty, reason: 'the header $label');
      }
      recordsSideways(tester).jumpTo(0);
      await tester.pumpAndSettle();

      final pager = find.byKey(const ValueKey('records-pager'));
      expect(pager, findsOneWidget);
      final localizations =
          MaterialLocalizations.of(tester.element(find.byType(TableScreen)));
      final info = find.descendant(
          of: pager,
          matching: find.text(localizations.pageRowsInfoTitle(1, 4, 4, false)));
      expect(info, findsOneWidget);
      expect(cut(tester, info), isEmpty, reason: 'the pager');
      final perPage = find.descendant(
          of: pager, matching: find.byTooltip(localizations.rowsPerPageTitle));
      expect(perPage, findsOneWidget);
      expect(isOnScreen(tester, perPage, const Size(360, 720)), isTrue);
      for (final tip in [
        localizations.firstPageTooltip,
        localizations.previousPageTooltip,
        localizations.nextPageTooltip,
        localizations.lastPageTooltip,
      ]) {
        final page = find.descendant(of: pager, matching: find.byTooltip(tip));
        expect(page, findsOneWidget, reason: tip);
        expect(isOnScreen(tester, page, const Size(360, 720)), isTrue,
            reason: tip);
      }
      expect(S.current.records, 'السجلات');

      // One record ticked: the count and both actions, whole.
      await tester.tap(find.byType(Checkbox).at(1));
      await settle(tester);
      final count = find.descendant(
          of: header, matching: find.text(S.current.recordsSelected(1)));
      expect(count, findsOneWidget);
      expect(cut(tester, count), isEmpty, reason: 'the count selected');
      for (final action in ['record-move']) {
        expect(
            isOnScreen(
                tester, find.byKey(ValueKey(action)), const Size(360, 720)),
            isTrue,
            reason: action);
      }
      expect(tester.takeException(), isNull);
      await unmountRecordsScreen(tester);
    });
  }
}
