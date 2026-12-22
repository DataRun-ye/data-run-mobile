import 'package:datarunmobile/database/app_database.dart';
import 'package:datarunmobile/database/shared/submission_status.dart';
import 'package:datarunmobile/di/injection.dart';
import 'package:datarunmobile/features/data_instance/presentation/table_screen.dart';
import 'package:datarunmobile/features/form/application/form_provider.dart';
import 'package:datarunmobile/generated/l10n.dart';
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../support/records_harness.dart';
import '../../support/records_table.dart';

/// The open records table shows a record as it is now: a save that keeps the
/// number of records, such as a corrected record, reaches the page.
///
/// Every form, label and value here is invented.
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

  Map<String, dynamic> households(List<int> counts) => {
        'main': <String, dynamic>{},
        'households': {
          'rows': [
            for (final count in counts) {'count': count}
          ],
        },
      };

  testWidgets('a corrected record shows its new values on the open table',
      (tester) async {
    final form = (await tester.runAsync(() async {
      await storeTestAssignment(db,
          assignment: 'assignment-1', orgUnit: 'org-unit-1');
      final form = await storeTestForm(db, 'form-rows', fields: [
        testField('cnt01', 'count', 'IntegerZeroOrPositive', 'households.rows',
            'Count'),
      ], sections: [
        testSection('main'),
        testSection('households', order: 2),
        testSection('households.rows', repeatable: true),
      ]);
      await storeTestRecord(db,
          id: 'record-a',
          formId: 'form-rows',
          assignment: 'assignment-1',
          data: households([6, 7]));
      return form;
    }))!;

    await pumpRecordsScreen(
      tester,
      TableScreen(formId: form.id, assignmentId: 'assignment-1'),
      overrides: [
        formTemplateProvider(formId: form.id).overrideWith((ref) async => form),
      ],
      settle: false,
    );
    Future<void> settle() async {
      for (var i = 0; i < 6; i++) {
        await tester.runAsync(
            () => Future<void>.delayed(const Duration(milliseconds: 40)));
        await tester.pump(const Duration(milliseconds: 20));
      }
    }

    await settle();
    expect(find.text('13'), findsOneWidget);

    // The correction adds a household; the record count stays one.
    await tester.runAsync(() => db.dataInstancesDao
        .updateData('record-a', data: households([6, 7, 10])));
    await settle();
    expect(find.text('23'), findsOneWidget);
    expect(find.text('13'), findsNothing);

    // Made final: the page holds the record's new state too.
    await tester.runAsync(() => db.dataInstancesDao.markFinal('record-a'));
    await settle();
    final stored =
        (await tester.runAsync(() => db.dataInstancesDao.getById('record-a')))!;
    expect(stored.syncState, InstanceSyncStatus.finalized);
    expect(find.text('23'), findsOneWidget);

    await unmountRecordsScreen(tester);
  });

  testWidgets(
      'a change of the rows a page shows the page, at the new size, that '
      'holds the first record shown, with its records', (tester) async {
    final form = (await tester.runAsync(() async {
      await storeTestAssignment(db,
          assignment: 'assignment-1', orgUnit: 'org-unit-1');
      final form = await storeTestForm(db, 'form-rows', fields: [
        testField('cnt01', 'count', 'IntegerZeroOrPositive', 'households.rows',
            'Count'),
      ], sections: [
        testSection('main'),
        testSection('households', order: 2),
        testSection('households.rows', repeatable: true),
      ]);
      for (var i = 1; i <= 25; i++) {
        await storeTestRecord(db,
            id: 'record-$i',
            formId: 'form-rows',
            assignment: 'assignment-1',
            data: households([100 + i]),
            createdDate: DateTime.utc(2026, 5, 1, 0, i));
      }
      return form;
    }))!;

    await pumpRecordsScreen(
      tester,
      TableScreen(formId: form.id, assignmentId: 'assignment-1'),
      overrides: [
        formTemplateProvider(formId: form.id).overrideWith((ref) async => form),
      ],
      settle: false,
    );
    Future<void> settle() async {
      for (var i = 0; i < 6; i++) {
        await tester.runAsync(
            () => Future<void>.delayed(const Duration(milliseconds: 40)));
        await tester.pump(const Duration(milliseconds: 20));
      }
    }

    await settle();
    final l =
        MaterialLocalizations.of(tester.element(find.byType(TableScreen)));
    // The page's counts, each row's, in view or not: the table builds only
    // the rows in view.
    Iterable<int> counts() => recordsColumnValues(tester, 'Count').cast<int>();
    await tester.tap(find.byTooltip(l.nextPageTooltip));
    await settle();
    expect(find.text(l.pageRowsInfoTitle(11, 20, 25, false)), findsOneWidget);
    final second = counts().toSet();
    expect(second, hasLength(10));

    await tester.tap(find.byTooltip(l.rowsPerPageTitle));
    await tester.pumpAndSettle();
    await tester.tap(find.text(S.current.rowsAPage(20)).last);
    await settle();
    // Record 11 is on the first page of 20.
    expect(find.text(l.pageRowsInfoTitle(1, 20, 25, false)), findsOneWidget);
    expect(counts(), hasLength(20));
    expect(counts().toSet().containsAll(second), isTrue);

    await unmountRecordsScreen(tester);
  });
}
