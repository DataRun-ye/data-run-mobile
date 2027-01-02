import 'package:datarunmobile/database/app_database.dart';
import 'package:datarunmobile/database/shared/submission_status.dart';
import 'package:datarunmobile/di/injection.dart';
import 'package:datarunmobile/features/data_instance/presentation/table_screen.dart';
import 'package:datarunmobile/features/form/application/form_provider.dart';
import 'package:drift/drift.dart' hide isNull, isNotNull;
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../support/records_harness.dart';
import '../../support/summary_forms.dart';

/// Each row of the records table shows its record's state as the page read
/// it: no statement of its own, none again after a save.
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

  Future<void> settle(WidgetTester tester) async {
    for (var i = 0; i < 8; i++) {
      await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 30)));
      await tester.pump(const Duration(milliseconds: 20));
    }
  }

  testWidgets(
      'each row shows its state from the page; a save runs only the page\'s '
      'statements', (tester) async {
    final form = (await tester.runAsync(() async {
      await storeTestAssignment(db, assignment: 'a-north', orgUnit: 'ou-north');
      final form = await storeHouseholdForm(db);
      for (final state in [
        InstanceSyncStatus.draft,
        InstanceSyncStatus.finalized,
        InstanceSyncStatus.syncFailed,
        InstanceSyncStatus.refused,
        InstanceSyncStatus.synced,
      ]) {
        await storeTestRecord(db,
            id: 'r-${state.name}',
            formId: householdForm,
            assignment: 'a-north',
            state: state,
            data: householdRecord(households: [household()]));
      }
      return form;
    }))!;
    await pumpRecordsScreen(
      tester,
      TableScreen(formId: form.id, assignmentId: 'a-north'),
      overrides: [
        formTemplateProvider(formId: form.id).overrideWith((ref) async => form),
      ],
      settle: false,
    );
    await settle(tester);

    for (final icon in [
      Icons.edit_note,
      Icons.cloud_upload,
      Icons.error,
      Icons.block,
      Icons.cloud_done,
    ]) {
      expect(find.byIcon(icon), findsWidgets, reason: '$icon');
    }

    counter.selects = 0;
    await tester.runAsync(() => db.dataInstancesDao.markFinal('r-draft'));
    await settle(tester);

    // The page's count, rows and places (whether they span places), and
    // the screen's own badges for the assignment's form: no statement per
    // row.
    expect(counter.selects, 4);
    expect(find.byIcon(Icons.edit_note), findsNothing);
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
