import 'package:datarunmobile/commons/custom_widgets/day_band_label.dart';
import 'package:datarunmobile/commons/custom_widgets/filter_button.dart';
import 'package:datarunmobile/database/app_database.dart';
import 'package:datarunmobile/database/shared/assignment_model.dart';
import 'package:datarunmobile/database/shared/d_identifiable_model.dart';
import 'package:datarunmobile/database/shared/submission_status.dart';
import 'package:datarunmobile/database/shared/submissions_filter.dart';
import 'package:datarunmobile/di/injection.dart';
import 'package:datarunmobile/features/assignment/application/assignment_filter.provider.dart';
import 'package:datarunmobile/features/assignment/presentation/assignment_screen.dart';
import 'package:datarunmobile/features/data_instance/presentation/table_screen.dart';
import 'package:datarunmobile/features/form/application/form_provider.dart';
import 'package:datarunmobile/features/form_summary/presentation/form_summary_screen.dart';
import 'package:datarunmobile/generated/l10n.dart';
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../support/records_harness.dart';
import '../support/summary_controls.dart';
import '../support/summary_forms.dart';

/// The app's screens that filter records speak one language: the same
/// filter icon with its badge, «تصفية» for filter, «إعادة الضبط» to put
/// every filter back. The assignment list filters nothing: it searches.
///
/// Every village, team and value here is invented.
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

  Future<void> settle(WidgetTester tester) async {
    for (var i = 0; i < 8; i++) {
      await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 30)));
      await tester.pump(const Duration(milliseconds: 20));
    }
  }

  Future<void> storeRecords() async {
    await storeTestTeam(db, 'team-own', code: '7');
    await storeTestAssignment(db,
        assignment: 'a-north',
        orgUnit: 'ou-north',
        orgUnitName: 'الشمال',
        team: 'team-own');
    for (final state in [InstanceSyncStatus.draft, InstanceSyncStatus.synced]) {
      await storeTestRecord(db,
          id: 'r-${state.name}',
          formId: householdForm,
          assignment: 'a-north',
          state: state,
          data: householdRecord(households: [household()]));
    }
  }

  /// The badge's number on [button]; 0 when it shows none.
  int badgeOf(WidgetTester tester, Finder button) {
    final badge = tester.widget<Badge>(
        find.descendant(of: button, matching: find.byType(Badge)));
    return badge.isLabelVisible ? int.parse((badge.label! as Text).data!) : 0;
  }

  void expectTheFilterIcon(WidgetTester tester, Finder button) {
    expect(find.descendant(of: button, matching: find.byIcon(Icons.filter_list)),
        findsOneWidget);
    expect(FilterButton.icon, Icons.filter_list);
  }

  testWidgets(
      'the records table: the filter icon with its badge, «تصفية», and '
      '«إعادة الضبط» that puts every filter back', (tester) async {
    final form = (await tester.runAsync(() async {
      final form = await storeHouseholdForm(db);
      await storeRecords();
      return form;
    }))!;
    await pumpRecordsScreen(
      tester,
      TableScreen(formId: form.id, assignmentId: 'a-north'),
      locale: const Locale('ar'),
      screen: const Size(360, 640),
      overrides: [
        formTemplateProvider(formId: form.id).overrideWith((ref) async => form),
      ],
      settle: false,
    );
    await settle(tester);
    final button = find.byType(FilterButton);
    expect(button, findsOneWidget);
    expectTheFilterIcon(tester, button);
    expect(badgeOf(tester, button), 0);
    expect(tester.widget<FilterButton>(button).tooltip, 'تصفية');

    await tester.tap(button);
    await settle(tester);
    expect(find.text('تصفية'), findsOneWidget, reason: 'the section');
    // A state filter: the badge counts it.
    await tester.tap(find.byType(FilterChip).first);
    await settle(tester);
    expect(badgeOf(tester, button), 1);
    // At the drawer's foot, built once scrolled to.
    final reset = find.widgetWithText(TextButton, 'إعادة الضبط');
    await tester.dragUntilVisible(
        reset,
        find.descendant(
            of: find.byType(Drawer), matching: find.byType(Scrollable)),
        const Offset(0, -200));
    await tester.pump();
    await tester.tap(reset);
    await settle(tester);
    await tester.pump(const Duration(milliseconds: 500));
    expect(find.byType(Drawer), findsNothing);
    expect(badgeOf(tester, button), 0);
    expect(tester.takeException(), isNull);
    await unmountRecordsScreen(tester);
  });

  testWidgets(
      'the records table names the day band as the summary does: «يوم '
      'الإدخال», «أي يوم» and the same bands', (tester) async {
    final form = (await tester.runAsync(() async {
      final form = await storeHouseholdForm(db);
      await storeRecords();
      return form;
    }))!;
    await pumpRecordsScreen(
      tester,
      TableScreen(formId: form.id, assignmentId: 'a-north'),
      locale: const Locale('ar'),
      screen: const Size(360, 640),
      overrides: [
        formTemplateProvider(formId: form.id).overrideWith((ref) async => form),
      ],
      settle: false,
    );
    await settle(tester);
    await tester.tap(find.byType(FilterButton));
    await settle(tester);
    final drawer = find.byType(Drawer);
    final dropdown = find.descendant(
        of: drawer, matching: find.byType(DropdownButtonFormField<DateFilterBand?>));
    await tester.dragUntilVisible(dropdown,
        find.descendant(of: drawer, matching: find.byType(Scrollable)),
        const Offset(0, -200));
    await tester.pump();
    expect(find.descendant(of: drawer, matching: find.text('يوم الإدخال')),
        findsOneWidget);
    expect(find.descendant(of: drawer, matching: find.text('أي يوم')),
        findsOneWidget);
    expect(find.text('الوقت'), findsNothing);
    expect(find.text('كل الأوقات'), findsNothing);

    await tester.tap(dropdown);
    await tester.pumpAndSettle();
    for (final band in DateFilterBand.values) {
      expect(find.text(dayBandLabel(band)).last, findsOneWidget,
          reason: band.name);
    }
    expect(dayBandLabel(DateFilterBand.thisWeek), 'هذا الأسبوع');
    await tester.tap(find.text(dayBandLabel(DateFilterBand.today)).last);
    await tester.pumpAndSettle();
    // The chip under the table says the same.
    Navigator.of(tester.element(drawer)).pop();
    await settle(tester);
    expect(find.widgetWithText(Chip, 'اليوم'), findsOneWidget);
    expect(tester.takeException(), isNull);
    await unmountRecordsScreen(tester);
  });

  testWidgets(
      'the summary: the same icon and badge, «تصفية» in its sheet, and '
      '«إعادة الضبط» on its line and in its sheet', (tester) async {
    final form = (await tester.runAsync(() async {
      final form = await storeHouseholdForm(db);
      await storeRecords();
      return form;
    }))!;
    await pumpRecordsScreen(
      tester,
      FormSummaryScreen(activityId: testActivity, formId: form.id),
      locale: const Locale('ar'),
      screen: const Size(360, 640),
      overrides: [
        formTemplateProvider(formId: form.id).overrideWith((ref) async => form),
      ],
      settle: false,
    );
    await settle(tester);
    expectTheFilterIcon(tester, summaryControlsButton);
    expect(tester.widget<FilterButton>(summaryControlsButton).tooltip,
        'العرض والتصفية');

    await openSummaryControls(tester);
    await toggleSummaryState(tester, InstanceSyncStatus.draft);
    expect(badgeOf(tester, summaryControlsButton), 1);
    expect(
        find.descendant(
            of: find.byKey(const ValueKey('summary-sheet-reset')),
            matching: find.text('إعادة الضبط')),
        findsOneWidget);
    expect(
        find.descendant(
            of: summaryControlsSheet, matching: find.text('تصفية حسب')),
        findsOneWidget);
    await closeSummaryControls(tester);
    expect(
        find.descendant(
            of: find.byKey(const ValueKey('summary-reset')),
            matching: find.text('إعادة الضبط')),
        findsOneWidget);
    expect(tester.takeException(), isNull);
    await unmountRecordsScreen(tester);
  });

  testWidgets(
      'the assignment list searches and filters nothing: no filter icon, no '
      'reset', (tester) async {
    await pumpRecordsScreen(
      tester,
      const AssignmentScreen(activityId: testActivity),
      locale: const Locale('ar'),
      screen: const Size(360, 640),
      overrides: [
        filterAssignmentsProvider(testActivity).overrideWith((ref) async => [
              AssignmentModel(
                id: 'a-north',
                orgUnit: IdentifiableModel(id: 'ou-north', name: 'الشمال'),
                team: IdentifiableModel(id: 'team-own', name: 'فريق 7'),
              ),
            ]),
      ],
    );
    expect(find.text(S.current.search), findsOneWidget);
    expect(find.byType(FilterButton), findsNothing);
    expect(find.byIcon(Icons.filter_list), findsNothing);
    expect(find.text('إعادة الضبط'), findsNothing);
    expect(find.text('تفريق الكل'), findsNothing);
    expect(tester.takeException(), isNull);
    await unmountRecordsScreen(tester);
  });
}
