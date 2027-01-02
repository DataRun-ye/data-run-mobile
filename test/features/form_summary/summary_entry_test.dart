import 'package:datarunmobile/database/app_database.dart';
import 'package:datarunmobile/database/shared/assignment_model.dart';
import 'package:datarunmobile/database/shared/d_identifiable_model.dart';
import 'package:datarunmobile/di/injection.dart';
import 'package:datarunmobile/features/assignment/application/assignment_filter.provider.dart';
import 'package:datarunmobile/features/assignment/presentation/assignment_screen.dart';
import 'package:datarunmobile/features/form/application/form_provider.dart';
import 'package:datarunmobile/features/form_summary/application/summary_reader.dart';
import 'package:datarunmobile/features/form_summary/presentation/form_summary_screen.dart';
import 'package:datarunmobile/generated/l10n.dart';
import 'package:drift/drift.dart' show Value;
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../support/records_harness.dart';
import '../../support/summary_forms.dart';

/// The summary opens from the activity's assignment list: an icon in the
/// app bar, then the form, skipped when one form alone has records.
///
/// Every form, village and value here is invented.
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

  Future<void> grant(String assignment, String form) =>
      db.into(db.assignmentForms).insert(AssignmentFormsCompanion.insert(
            assignment: assignment,
            form: form,
            canAddSubmissions: const Value(true),
          ));

  /// Two forms granted in the activity; [visits] visit records beside two
  /// household records.
  Future<void> storeActivity({int visits = 1}) async {
    await storeTestAssignment(db,
        assignment: 'a-north', orgUnit: 'ou-north', orgUnitName: 'North');
    await storeTestAssignment(db,
        assignment: 'a-far',
        orgUnit: 'ou-far',
        orgUnitName: 'Far',
        activity: 'activity-other');
    await storeHouseholdForm(db);
    await storeVisitForm(db);
    await storeWarehouseForm(db);
    await grant('a-north', householdForm);
    await grant('a-north', visitForm);
    await grant('a-far', warehouseForm);
    for (final id in ['h1', 'h2']) {
      await storeTestRecord(db,
          id: id,
          formId: householdForm,
          assignment: 'a-north',
          data: householdRecord(households: [household()]));
    }
    for (var v = 0; v < visits; v++) {
      await storeTestRecord(db,
          id: 'v$v',
          formId: visitForm,
          assignment: 'a-north',
          data: visitRecord(people: 1));
    }
    await storeTestRecord(db,
        id: 'w1',
        formId: warehouseForm,
        assignment: 'a-far',
        data: warehouseRecord(lines: []));
  }

  test('lists the activity\'s forms with their records on this phone',
      () async {
    await storeActivity(visits: 0);

    final forms = await readActivityForms(db, activityId: testActivity);

    expect(forms.map((form) => (form.formId, form.label, form.records)), [
      (householdForm, 'Distribution', 2),
      (visitForm, 'Visit', 0),
    ]);
  });

  Future<void> openAssignments(WidgetTester tester, Size screen) =>
      pumpRecordsScreen(
        tester,
        const AssignmentScreen(activityId: testActivity),
        locale: const Locale('ar'),
        screen: screen,
        overrides: [
          filterAssignmentsProvider(testActivity).overrideWith((ref) async => [
                AssignmentModel(
                  id: 'a-north',
                  orgUnit: IdentifiableModel(
                      id: 'ou-north', code: 'V-01', name: 'قرية الشمال'),
                  team: IdentifiableModel(
                      id: 'team-1', code: 'T-101', name: 'فريق'),
                ),
              ]),
          for (final form in [householdForm, visitForm])
            formTemplateProvider(formId: form).overrideWith((ref) async =>
                throw StateError('not read in this test')),
        ],
      );

  for (final phone in const [Size(320, 568), Size(360, 640)]) {
    testWidgets(
        'on a ${phone.width.toInt()} dp phone the summary icon fits the '
        'assignment list\'s app bar', (tester) async {
      await openAssignments(tester, phone);

      final icon = find.byTooltip(S.current.summaryOfRecords);
      expect(icon, findsOneWidget);
      expect(isOnScreen(tester, icon, phone), isTrue);
      expect(isOnScreen(tester, find.byType(TextFormField), phone), isTrue);
      expect(tester.takeException(), isNull);
      await unmountRecordsScreen(tester);
    });
  }

  testWidgets(
      'with records in two forms, the icon asks which form, then opens its '
      'summary', (tester) async {
    await tester.runAsync(() => storeActivity(visits: 1));
    await openAssignments(tester, const Size(360, 640));

    await tester.tap(find.byTooltip(S.current.summaryOfRecords));
    for (var i = 0; i < 4; i++) {
      await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 30)));
      await tester.pump(const Duration(milliseconds: 100));
    }
    await tester.pump(const Duration(milliseconds: 400));

    expect(find.text(S.current.chooseForm), findsOneWidget);
    expect(find.text('Distribution'), findsOneWidget);
    expect(find.text('Visit'), findsOneWidget);
    expect(find.text('Store voucher'), findsNothing,
        reason: 'a form of another activity');

    await tester.tap(find.text('Visit'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));

    final summary =
        tester.widget<FormSummaryScreen>(find.byType(FormSummaryScreen));
    expect(summary.formId, visitForm);
    expect(summary.activityId, testActivity);
    await unmountRecordsScreen(tester);
  });

  testWidgets('with records in one form only, the icon opens its summary',
      (tester) async {
    await tester.runAsync(() => storeActivity(visits: 0));
    await openAssignments(tester, const Size(360, 640));

    await tester.tap(find.byTooltip(S.current.summaryOfRecords));
    for (var i = 0; i < 4; i++) {
      await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 30)));
      await tester.pump(const Duration(milliseconds: 100));
    }
    await tester.pump(const Duration(milliseconds: 400));

    expect(find.text(S.current.chooseForm), findsNothing);
    expect(
        tester.widget<FormSummaryScreen>(find.byType(FormSummaryScreen)).formId,
        householdForm);
    await unmountRecordsScreen(tester);
  });
}
