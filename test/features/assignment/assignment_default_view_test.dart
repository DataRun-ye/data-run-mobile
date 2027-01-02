import 'package:datarunmobile/core/form/element_template/field_template.entity.dart';
import 'package:datarunmobile/core/sync_manager/sync_manager.dart';
import 'package:datarunmobile/database/app_database.dart';
import 'package:datarunmobile/database/shared/assignment_model.dart';
import 'package:datarunmobile/database/shared/d_identifiable_model.dart';
import 'package:datarunmobile/database/shared/submission_status.dart';
import 'package:datarunmobile/database/shared/value_type.dart';
import 'package:datarunmobile/di/injection.dart';
import 'package:datarunmobile/features/assignment/application/assignment_filter.provider.dart';
import 'package:datarunmobile/features/assignment/presentation/assignment_card_view/assignments_card_view.dart';
import 'package:datarunmobile/features/assignment/presentation/assignment_screen.dart';
import 'package:datarunmobile/features/assignment/presentation/assignments_table/assignment_table_view.dart';
import 'package:datarunmobile/generated/l10n.dart';
import 'package:drift/drift.dart' show Value;
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../support/app_theme.dart';
import '../../support/real_fonts.dart';
import '../../support/records_harness.dart' show idleSessionSync;

const _activityId = 'activity-a';

/// Invented villages and teams, as long as real ones can be.
final _assignments = [
  for (var village = 1; village <= 3; village++)
    AssignmentModel(
      id: 'assignment-$village',
      orgUnit: IdentifiableModel(
        id: 'village-$village',
        code: 'V-01-02-00$village',
        name: 'قرية الوادي الكبير الشرقية $village',
      ),
      team: IdentifiableModel(
        id: 'team-$village',
        code: village == 3 ? 'T-103-NORTH-WEST-B' : 'T-10$village',
        name: 'فريق $village',
      ),
    ),
];

void main() {
  late AppDatabase db;

  // A phone's fonts: the table sizes its columns by its headings' words
  // as drawn, and the test font's glyphs, each a square one em wide, are
  // wider than a phone's (test/support/real_fonts.dart).
  setUpAll(loadRealFonts);

  setUp(() async {
    await appLocator.reset();
    db = AppDatabase(executor: NativeDatabase.memory(), userId: 'test-user');
    appLocator.registerSingleton<AppDatabase>(db);
    // The session's sync, which the place list follows.
    SharedPreferences.setMockInitialValues({});
    appLocator.registerSingleton<SyncManager>(
        idleSessionSync(await SharedPreferences.getInstance()));
    await _insertRecordsInEveryState(db, 'assignment-1');
  });

  tearDown(() async {
    await db.close();
    await appLocator.reset();
  });

  Future<void> openAssignments(
    WidgetTester tester,
    Size screen, {
    bool? cardView,
  }) async {
    tester.view.devicePixelRatio = 3;
    tester.view.physicalSize = screen * 3;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          filterAssignmentsProvider(_activityId)
              .overrideWith((ref) async => _assignments),
          if (cardView != null)
            filterQueryProvider.overrideWithValue(
              AssignmentFilterQuery(isCardView: cardView),
            ),
        ],
        child: MaterialApp(
          locale: const Locale('ar'),
          theme: withRealFonts(appTheme()),
          localizationsDelegates: const [
            S.delegate,
            GlobalMaterialLocalizations.delegate,
            GlobalCupertinoLocalizations.delegate,
            GlobalWidgetsLocalizations.delegate,
          ],
          supportedLocales: S.delegate.supportedLocales,
          home: const AssignmentScreen(activityId: _activityId),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  /// Unmounts the screen so its database streams close within the test.
  Future<void> closeScreen(WidgetTester tester) async {
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump(const Duration(milliseconds: 1));
    await tester.pump();
  }

  void expectOnScreen(WidgetTester tester, Finder shown, Size screen) {
    expect(shown, findsWidgets);
    final box = tester.getRect(shown.first);
    final visible = Offset.zero & screen;
    expect(
      visible.contains(box.topLeft) &&
          visible.contains(box.bottomRight - const Offset(0.01, 0.01)),
      isTrue,
      reason: '$shown lies at $box, outside the $screen screen',
    );
  }

  test('the assignment list opens on the table, whatever the platform', () {
    expect(AssignmentFilterQuery().isCardView, isFalse);
    expect(
        AssignmentFilterQuery().copyWith(searchQuery: 'x').isCardView, isFalse);
  });

  testWidgets('a phone opens the assignment list on the table', (tester) async {
    const phone = Size(360, 640);
    await openAssignments(tester, phone);

    expect(find.byType(AssignmentTableView), findsOneWidget);
    expect(find.byType(AssignmentsCardView), findsNothing);
    expectOnScreen(tester, find.text(S.current.team), phone);
    await closeScreen(tester);
  });

  testWidgets('the person can still switch to cards and back', (tester) async {
    await openAssignments(tester, const Size(1024, 768));
    final toggle = find.byTooltip(S.current.toggleBetweenListAndCardView);

    await tester.tap(toggle);
    await tester.pumpAndSettle();
    expect(find.byType(AssignmentsCardView), findsOneWidget);
    expect(find.byType(AssignmentTableView), findsNothing);

    await tester.tap(toggle);
    await tester.pumpAndSettle();
    expect(find.byType(AssignmentTableView), findsOneWidget);
    await closeScreen(tester);
  });

  for (final phone in const [Size(360, 640), Size(320, 568)]) {
    testWidgets(
        'on a ${phone.width.toInt()} dp phone in Arabic the assignment '
        'table shows every column, the team included', (tester) async {
      await openAssignments(tester, phone, cardView: false);

      expect(
        Directionality.of(tester.element(find.byType(AssignmentTableView))),
        TextDirection.rtl,
      );
      // The add button's column is headed by the button's sign, named
      // «إضافة سجل».
      expectOnScreen(
          tester,
          find.byWidgetPredicate((widget) =>
              widget is Icon && widget.semanticLabel == 'إضافة سجل'),
          phone);
      for (final header in [
        S.current.synced,
        S.current.place,
        S.current.team,
      ]) {
        expectOnScreen(tester, find.text(header), phone);
      }
      expectOnScreen(tester, find.text('T-101'), phone);
      expectOnScreen(tester, find.byIcon(Icons.group), phone);
      expectOnScreen(tester, find.byIcon(Icons.document_scanner), phone);
      expect(tester.takeException(), isNull);
      await closeScreen(tester);
    });
  }
}

Future<void> _insertRecordsInEveryState(
    AppDatabase db, String assignment) async {
  await db.customStatement('''
    INSERT INTO form_templates (id, name)
    VALUES ('form-1', 'View test form');
  ''');
  await db.into(db.formTemplateVersions).insert(
        FormTemplateVersion(
          id: 'version-1',
          template: 'form-1',
          versionNumber: 1,
          fields: [
            FieldTemplate(id: 'text', name: 'textField', type: ValueType.Text),
          ],
          sections: const [],
        ),
      );
  var number = 0;
  for (final state in InstanceSyncStatus.filterIcons) {
    for (var copy = 0; copy < 12; copy++) {
      number++;
      await db.into(db.dataInstances).insert(
            DataInstancesCompanion.insert(
              id: 'record${number.toString().padLeft(4, '0')}',
              formTemplate: 'form-1',
              templateVersion: 'version-1',
              assignment: Value(assignment),
              syncState: state,
              isToUpdate: state == InstanceSyncStatus.synced,
            ),
          );
    }
  }
}
