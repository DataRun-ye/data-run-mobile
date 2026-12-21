import 'package:data_table_2/data_table_2.dart';
import 'package:datarunmobile/database/app_database.dart';
import 'package:datarunmobile/database/shared/form_template_model.dart';
import 'package:datarunmobile/database/shared/submission_status.dart';
import 'package:datarunmobile/di/injection.dart';
import 'package:datarunmobile/features/form/application/form_provider.dart';
import 'package:datarunmobile/features/form_summary/presentation/form_summary_screen.dart';
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../support/app_theme.dart';
import '../../support/real_fonts.dart';
import '../../support/records_harness.dart';
import '../../support/summary_controls.dart';

/// The summary's search, which opens on demand in its bar: the table keeps
/// a gap under what is above it, and nothing above it jumps when the field
/// takes or leaves the keyboard. In real fonts and the app's theme. Every
/// place and value here is invented.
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

  Future<void> settle(WidgetTester tester, {int rounds = 8}) async {
    for (var i = 0; i < rounds; i++) {
      await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 50)));
      await tester.pump(const Duration(milliseconds: 20));
    }
  }

  /// Four places, three with a record each, sent and draft.
  Future<FormTemplateModel> store() async {
    await storeTestTeam(db, 'team-own', code: '7');
    for (var v = 1; v <= 4; v++) {
      await storeTestAssignment(db,
          assignment: 'a-$v',
          orgUnit: 'ou-$v',
          orgUnitName: 'مكان $v',
          orgUnitCode: '04$v',
          team: 'team-own');
    }
    final form = await storeTestForm(db, 'form-count',
        label: 'استمارة',
        sections: [testSection('main')],
        fields: [
          testField('cnt01', 'count', 'IntegerZeroOrPositive', 'main', 'العدد'),
        ]);
    await grantTestForm(db, 'form-count', ['a-1', 'a-2', 'a-3', 'a-4']);
    for (var v = 1; v <= 3; v++) {
      await storeTestRecord(db,
          id: 'r$v',
          formId: 'form-count',
          assignment: 'a-$v',
          state: v.isEven ? InstanceSyncStatus.synced : InstanceSyncStatus.draft,
          data: {
            'main': {'count': v},
          });
    }
    return form;
  }

  Future<void> open(WidgetTester tester, FormTemplateModel form,
      {Brightness brightness = Brightness.light,
      Locale locale = const Locale('ar'),
      double textScale = 1}) async {
    tester.platformDispatcher.textScaleFactorTestValue = textScale;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    await pumpRecordsScreen(
      tester,
      FormSummaryScreen(activityId: testActivity, formId: form.id),
      locale: locale,
      screen: const Size(360, 640),
      theme: withRealFonts(appTheme(brightness: brightness)),
      overrides: [
        formTemplateProvider(formId: form.id).overrideWith((ref) async => form),
      ],
      settle: false,
    );
    await settle(tester);
  }

  double tableTop(WidgetTester tester) =>
      tester.getTopLeft(find.byType(DataTable2)).dy;

  double barBottom(WidgetTester tester) =>
      tester.getBottomLeft(find.byType(AppBar)).dy;

  /// The app's spacing scale: its small step.
  const gap = 10.0;

  for (final brightness in Brightness.values) {
    testWidgets(
        'the table keeps a gap under the bar, the same with the search open '
        '(${brightness.name}, right to left)', (tester) async {
      final form = (await tester.runAsync(store))!;
      await open(tester, form, brightness: brightness);
      final top = tableTop(tester);
      expect(top - barBottom(tester), greaterThanOrEqualTo(gap));

      await tapSummaryBarAction(tester, 'summary-search-open');
      await tester.pump(const Duration(milliseconds: 500));
      expect(find.byKey(const ValueKey('summary-search')), findsOneWidget);
      expect(tableTop(tester), top, reason: 'the table does not move');
      expect(tester.takeException(), isNull);
      await unmountRecordsScreen(tester);
    });

    testWidgets(
        'with a filter set, what is above the table steps aside as the search '
        'takes the keyboard, and comes back when it leaves it, never in one '
        'jump (${brightness.name}, right to left)', (tester) async {
      final form = (await tester.runAsync(store))!;
      await open(tester, form, brightness: brightness);
      await openSummaryControls(tester);
      await toggleSummaryState(tester, InstanceSyncStatus.draft);
      await closeSummaryControls(tester);
      expect(summaryActiveLine, findsOneWidget);
      final withLine = tableTop(tester);

      await tapSummaryBarAction(tester, 'summary-search-open');
      // A frame into the change: the table is on its way, not there.
      await tester.pump(const Duration(milliseconds: 60));
      final between = tableTop(tester);
      await tester.pump(const Duration(milliseconds: 600));
      final withoutLine = tableTop(tester);
      expect(withoutLine, lessThan(withLine));
      expect(between, lessThan(withLine));
      expect(between, greaterThan(withoutLine));
      expect(withoutLine - barBottom(tester), greaterThanOrEqualTo(gap));

      // The keyboard leaves: the line comes back the same way.
      FocusManager.instance.primaryFocus?.unfocus();
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 60));
      final back = tableTop(tester);
      await tester.pump(const Duration(milliseconds: 600));
      expect(back, greaterThan(withoutLine));
      expect(tableTop(tester), greaterThan(back));
      expect(tester.takeException(), isNull);
      await unmountRecordsScreen(tester);
    });
  }

  testWidgets(
      'at text 2.0 on 360 dp the open search fits its bar, the table under '
      'its gap', (tester) async {
    final form = (await tester.runAsync(store))!;
    await open(tester, form, textScale: 2.0);
    await tapSummaryBarAction(tester, 'summary-search-open');
    await tester.pump(const Duration(milliseconds: 500));
    expect(tester.takeException(), isNull);
    expect(tableTop(tester) - barBottom(tester), greaterThanOrEqualTo(gap));
    await unmountRecordsScreen(tester);
  });
}
