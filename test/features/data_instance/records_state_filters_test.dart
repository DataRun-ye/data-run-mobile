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
import '../../support/summary_forms.dart';

/// The records table's state filters speak the app's one language of
/// states ([StatusBadge]): each by its icon and its word, the word every
/// other screen gives it. Every record here is invented.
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

  testWidgets(
      'its filters name each state by its icon and its word, as the '
      'summary does: «مُرسل», never «مزامنة»; a state kept shows so in the '
      'footer', (tester) async {
    final form = (await tester.runAsync(() async {
      final form = await storeHouseholdForm(db);
      await storeTestTeam(db, 'team-own', code: '7');
      await storeTestAssignment(db,
          assignment: 'a-north',
          orgUnit: 'ou-north',
          orgUnitName: 'الشمال',
          team: 'team-own');
      await storeTestRecord(db,
          id: 'r-1',
          formId: householdForm,
          assignment: 'a-north',
          state: InstanceSyncStatus.synced,
          data: householdRecord(households: [household()]));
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
    for (var i = 0; i < 8; i++) {
      await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 30)));
      await tester.pump(const Duration(milliseconds: 20));
    }
    await tester.tap(find.byTooltip(S.current.filters));
    await tester.pumpAndSettle();
    final drawer = find.byType(Drawer);
    final word = {
      InstanceSyncStatus.draft: S.current.draft,
      InstanceSyncStatus.finalized: S.current.finalized,
      InstanceSyncStatus.synced: S.current.sent,
    };
    for (final state in word.keys) {
      expect(
          find.descendant(
              of: find.descendant(
                  of: drawer, matching: find.byType(FilterChip)),
              matching: find.text(word[state]!)),
          findsOneWidget,
          reason: '$state');
    }
    expect(find.descendant(of: drawer, matching: find.text('مزامنة')),
        findsNothing);
    await tester
        .tap(find.descendant(of: drawer, matching: find.text(S.current.draft)));
    await tester.pumpAndSettle();
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(
        find.descendant(
            of: find.byType(Chip), matching: find.text(S.current.draft)),
        findsOneWidget,
        reason: 'the footer names the state kept');
    // The heading: the form's name over the place and the state kept.
    expect(find.text('Distribution'), findsOneWidget);
    expect(find.text('الشمال · \u2068${S.current.draft}\u2069'), findsOneWidget);
    expect(tester.takeException(), isNull);
    await unmountRecordsScreen(tester);
  });
}
