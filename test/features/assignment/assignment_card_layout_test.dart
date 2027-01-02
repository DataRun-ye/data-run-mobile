import 'package:datarunmobile/database/app_database.dart';
import 'package:datarunmobile/database/shared/assignment_model.dart';
import 'package:datarunmobile/database/shared/d_identifiable_model.dart';
import 'package:datarunmobile/database/shared/submission_status.dart';
import 'package:datarunmobile/di/injection.dart';
import 'package:datarunmobile/features/assignment/application/assignment_filter.provider.dart';
import 'package:datarunmobile/features/assignment/presentation/assignment_card_view/assignment_overview_item.dart';
import 'package:datarunmobile/features/assignment/presentation/assignment_screen.dart';
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../support/records_harness.dart';

/// An assignment card fits a narrow phone: its records in every state, and
/// its form counts, in Arabic and English.
///
/// Every village, team and form here is invented.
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

  final assignment = AssignmentModel(
    id: 'a-1',
    orgUnit: IdentifiableModel(
        id: 'ou-1', code: 'V-01-02-001', name: 'قرية الوادي الكبير الشرقية'),
    team: IdentifiableModel(id: 'team-1', code: 'T-103', name: 'T-103'),
    formCount: 8,
    availableFormCount: 7,
  );

  for (final locale in const [Locale('ar'), Locale('en')]) {
    for (final phone in const [Size(360, 640), Size(320, 568)]) {
      testWidgets(
          'on a ${phone.width.toInt()} dp phone in ${locale.languageCode} a '
          'card with records in every state fits', (tester) async {
        await tester.runAsync(() async {
          await storeTestAssignment(db, assignment: 'a-1', orgUnit: 'ou-1');
          for (final (r, state) in InstanceSyncStatus.values.indexed) {
            for (var copy = 0; copy < 12; copy++) {
              await storeTestRecord(db,
                  id: 'r$r-$copy',
                  formId: 'form-1',
                  assignment: 'a-1',
                  state: state,
                  data: const {});
            }
          }
        });
        await pumpRecordsScreen(
          tester,
          const AssignmentScreen(activityId: testActivity),
          locale: locale,
          screen: phone,
          overrides: [
            filterAssignmentsProvider(testActivity)
                .overrideWith((ref) async => [assignment]),
            filterQueryProvider
                .overrideWithValue(AssignmentFilterQuery(isCardView: true)),
          ],
          settle: false,
        );
        for (var i = 0; i < 6; i++) {
          await tester.runAsync(
              () => Future<void>.delayed(const Duration(milliseconds: 10)));
          await tester.pump(const Duration(milliseconds: 16));
        }

        expect(find.byType(AssignmentOverviewItem), findsOneWidget);
        expect(find.text('12'), findsNWidgets(6));
        expect(find.textContaining('7/'), findsOneWidget);
        expect(tester.takeException(), isNull);
        await unmountRecordsScreen(tester);
      });
    }
  }
}
