import 'package:datarunmobile/data/form_template_list_service.dart';
import 'package:datarunmobile/data/option_set_service.dart';
import 'package:datarunmobile/database/app_database.dart';
import 'package:datarunmobile/database/shared/assignment_model.dart';
import 'package:datarunmobile/database/shared/d_identifiable_model.dart';
import 'package:datarunmobile/di/injection.dart';
import 'package:datarunmobile/features/assignment/presentation/assignments_table/form_display.dart';
import 'package:datarunmobile/features/assignment_detail/presentation/assignment_detail_page.dart';
import 'package:drift/drift.dart' show Value;
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../support/records_harness.dart';

/// The assignment detail page reads the assignment's own forms: the list
/// gives it the assignment alone.
///
/// Every form, village and team here is invented.
void main() {
  late AppDatabase db;

  setUp(() async {
    await appLocator.reset();
    SharedPreferences.setMockInitialValues({});
    db = AppDatabase(executor: NativeDatabase.memory(), userId: 'test-user');
    await registerRecordsServices(db);
    appLocator.registerSingleton<FormTemplateListService>(
        FormTemplateListService(optionSetService: OptionSetService()));
  });

  tearDown(() async {
    await db.close();
    await appLocator.reset();
  });

  testWidgets(
      'lists the assignment\'s forms stored on the phone, and counts the '
      'others', (tester) async {
    await tester.runAsync(() async {
      await storeTestAssignment(db,
          assignment: 'a-1', orgUnit: 'ou-1', orgUnitName: 'North');
      await storeTestAssignment(db,
          assignment: 'a-2', orgUnit: 'ou-2', orgUnitName: 'South');
      for (final form in ['form-stored', 'form-other']) {
        await storeTestForm(db, form,
            label: 'Label of $form',
            sections: [testSection('main')],
            fields: [testField('txt01', 'note', 'Text', 'main', 'Note')]);
      }
      await db.batch((batch) => batch.insertAll(db.assignmentForms, [
            // Granted to add, stored on the phone.
            AssignmentFormsCompanion.insert(
                assignment: 'a-1',
                form: 'form-stored',
                canAddSubmissions: const Value(true)),
            // Granted, not stored yet.
            AssignmentFormsCompanion.insert(
                assignment: 'a-1', form: 'form-missing'),
            // Another assignment's.
            AssignmentFormsCompanion.insert(
                assignment: 'a-2', form: 'form-other'),
          ]));
    });

    await pumpRecordsScreen(
      tester,
      AssignmentDetailPage(
        assignment: AssignmentModel(
          id: 'a-1',
          orgUnit: IdentifiableModel(id: 'ou-1', code: '0412', name: 'North'),
          team: IdentifiableModel(id: 'team-1', code: '1', name: '1'),
        ),
      ),
      settle: false,
    );
    for (var i = 0; i < 10; i++) {
      await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 10)));
      await tester.pump(const Duration(milliseconds: 16));
    }

    expect(find.byType(FormDisplay), findsOneWidget);
    expect(find.textContaining('Label of form-stored'), findsOneWidget);
    expect(find.textContaining('Label of form-other'), findsNothing);
    expect(find.text('(1/2 forms available)'), findsOneWidget);
    final add =
        tester.widget<FloatingActionButton>(find.byType(FloatingActionButton));
    expect(add.onPressed, isNotNull);
    expect(tester.takeException(), isNull);
    await unmountRecordsScreen(tester);
  });
}
