import 'package:datarunmobile/database/app_database.dart';
import 'package:datarunmobile/database/shared/form_template_model.dart';
import 'package:datarunmobile/di/injection.dart';
import 'package:datarunmobile/features/data_instance/presentation/table_screen.dart';
import 'package:datarunmobile/features/form/application/form_provider.dart';
import 'package:datarunmobile/features/form_summary/presentation/form_summary_screen.dart';
import 'package:drift/drift.dart' hide isNull, isNotNull;
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../support/records_harness.dart';
import '../../support/summary_forms.dart';

/// The records table and the summary reload after each write to the
/// records only while they show. Under the form they opened, each save
/// there would reload them; they reload once when they show again.
///
/// Every form, village and value here is invented.
void main() {
  late _SelectCounter counter;
  late AppDatabase db;

  setUp(() async {
    await appLocator.reset();
    SharedPreferences.setMockInitialValues({});
    counter = _SelectCounter();
    db = AppDatabase(
      executor: NativeDatabase.memory().interceptWith(counter),
      userId: 'test-user',
    );
    await registerRecordsServices(db);
  });

  tearDown(() async {
    await db.close();
    await appLocator.reset();
  });

  Future<FormTemplateModel> storeOneRecord() async {
    await storeTestAssignment(db,
        assignment: 'a-north',
        orgUnit: 'ou-north',
        orgUnitName: 'North',
        orgUnitCode: '0412');
    final form = await storeHouseholdForm(db);
    await storeTestRecord(db,
        id: 'r1',
        formId: householdForm,
        assignment: 'a-north',
        data: householdRecord(
            households: [household(population: 6), household(population: 7)]));
    return form;
  }

  Future<void> settle(WidgetTester tester, {int rounds = 8}) async {
    for (var i = 0; i < rounds; i++) {
      await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 30)));
      await tester.pump(const Duration(milliseconds: 100));
    }
  }

  /// Opens a screen over [screen], as the form opens over it; saves three
  /// times there; comes back.
  Future<({int whileHidden, int onReturn})> saveThreeTimesUnderAnother(
      WidgetTester tester, Type screen) async {
    Navigator.of(tester.element(find.byType(screen)))
        .push(MaterialPageRoute<void>(builder: (_) => const Scaffold()));
    await settle(tester);
    expect(find.byType(screen), findsNothing, reason: 'covered');

    counter.selects = 0;
    for (final population in [8, 9, 10]) {
      await tester.runAsync(() => db.dataInstancesDao.updateData('r1',
          data: householdRecord(households: [
            household(population: 6),
            household(population: 7),
            household(population: population),
          ])));
      await settle(tester, rounds: 3);
    }
    final whileHidden = counter.selects;

    Navigator.of(tester.element(find.byType(Scaffold).last)).pop();
    await settle(tester);
    return (whileHidden: whileHidden, onReturn: counter.selects - whileHidden);
  }

  testWidgets(
      'the records table does not reload under another screen; it shows '
      'the last save when it shows again', (tester) async {
    final form = (await tester.runAsync(storeOneRecord))!;
    await pumpRecordsScreen(
      tester,
      TableScreen(formId: form.id, assignmentId: 'a-north'),
      overrides: [
        formTemplateProvider(formId: form.id).overrideWith((ref) async => form),
      ],
      settle: false,
    );
    await settle(tester);
    expect(find.text('13'), findsOneWidget);

    // One reload while it shows: what one costs.
    counter.selects = 0;
    await tester.runAsync(() => db.dataInstancesDao.updateData('r1',
        data: householdRecord(households: [
          household(population: 6),
          household(population: 7),
          household(population: 1),
        ])));
    await settle(tester);
    final oneReload = counter.selects;
    expect(find.text('14'), findsOneWidget);
    expect(oneReload, greaterThan(0));

    final counts = await saveThreeTimesUnderAnother(tester, TableScreen);

    expect(counts.whileHidden, 0);
    expect(counts.onReturn, oneReload, reason: 'one reload, not three');
    expect(find.text('23'), findsOneWidget);
    expect(tester.takeException(), isNull);
    await unmountRecordsScreen(tester);
  });

  testWidgets(
      'the summary does not reload under another screen; it shows the last '
      'save when it shows again', (tester) async {
    final form = (await tester.runAsync(storeOneRecord))!;
    await pumpRecordsScreen(
      tester,
      FormSummaryScreen(activityId: testActivity, formId: form.id),
      screen: const Size(800, 640),
      overrides: [
        formTemplateProvider(formId: form.id).overrideWith((ref) async => form),
      ],
      settle: false,
    );
    await settle(tester);
    expect(find.text('13'), findsWidgets);

    counter.selects = 0;
    await tester.runAsync(() => db.dataInstancesDao.updateData('r1',
        data: householdRecord(households: [
          household(population: 6),
          household(population: 7),
          household(population: 1),
        ])));
    await settle(tester);
    final oneReload = counter.selects;
    expect(find.text('14'), findsWidgets);
    expect(oneReload, greaterThan(0));

    final counts = await saveThreeTimesUnderAnother(tester, FormSummaryScreen);

    expect(counts.whileHidden, 0);
    expect(counts.onReturn, oneReload, reason: 'one reload, not three');
    expect(find.text('23'), findsWidgets);
    expect(tester.takeException(), isNull);
    await unmountRecordsScreen(tester);
  });
}

class _SelectCounter extends QueryInterceptor {
  int selects = 0;

  @override
  Future<List<Map<String, Object?>>> runSelect(
      QueryExecutor executor, String statement, List<Object?> args) {
    selects++;
    return executor.runSelect(statement, args);
  }
}
