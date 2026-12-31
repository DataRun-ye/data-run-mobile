import 'package:datarunmobile/core/sync_manager/sync_manager.dart';
import 'package:datarunmobile/database/app_database.dart';
import 'package:datarunmobile/database/shared/assignment_model.dart';
import 'package:datarunmobile/database/shared/d_identifiable_model.dart';
import 'package:datarunmobile/di/injection.dart';
import 'package:datarunmobile/features/assignment/application/assignment_filter.provider.dart';
import 'package:datarunmobile/features/assignment/presentation/assignment_screen.dart';
import 'package:datarunmobile/features/assignment/presentation/assignments_table/assignment_table_view.dart';
import 'package:datarunmobile/generated/l10n.dart';
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart' show RenderParagraph;
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../support/app_theme.dart';
import '../../support/real_fonts.dart';
import '../../support/records_harness.dart' show idleSessionSync;

const _activityId = 'activity-a';

/// Invented villages and teams.
final _assignments = [
  for (var village = 1; village <= 3; village++)
    AssignmentModel(
      id: 'assignment-$village',
      orgUnit: IdentifiableModel(
        id: 'village-$village',
        code: 'V-01-02-00$village',
        name: 'قرية الوادي $village',
      ),
      team: IdentifiableModel(id: 'team-$village', code: '$village', name: ''),
      addableFormCount: 1,
    ),
];

/// The places table's first column is the add button's: at a phone's
/// width and the largest text size, in a phone's fonts, its heading
/// shows whole above its buttons, and «إضافة سجل» stays a long press and a
/// screen reader away, on the heading and on each button.
void main() {
  late AppDatabase db;

  setUp(() async {
    await appLocator.reset();
    db = AppDatabase(executor: NativeDatabase.memory(), userId: 'test-user');
    appLocator.registerSingleton<AppDatabase>(db);
    SharedPreferences.setMockInitialValues({});
    appLocator.registerSingleton<SyncManager>(
        idleSessionSync(await SharedPreferences.getInstance()));
  });

  tearDown(() async {
    await db.close();
    await appLocator.reset();
  });

  for (final (locale, words) in const [
    (Locale('ar'), 'إضافة سجل'),
    (Locale('en'), 'Add record'),
  ]) {
    testWidgets(
        '${locale.languageCode}, 360 dp, text 2.0: the add button\'s heading '
        'is whole in its column and names «$words»', (tester) async {
      await tester.runAsync(loadRealFonts);
      const screen = Size(360, 640);
      tester.view.devicePixelRatio = 3;
      tester.view.physicalSize = screen * 3;
      addTearDown(tester.view.reset);
      tester.platformDispatcher.textScaleFactorTestValue = 2;
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      final semantics = tester.ensureSemantics();
      await tester.pumpWidget(ProviderScope(
        overrides: [
          filterAssignmentsProvider(_activityId)
              .overrideWith((ref) async => _assignments),
          filterQueryProvider
              .overrideWithValue(AssignmentFilterQuery(isCardView: false)),
        ],
        child: MaterialApp(
          locale: locale,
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
      ));
      await tester.pumpAndSettle();

      final table = find.byType(AssignmentTableView);
      // What the heading shows: its words, or a sign that carries them.
      final heading = find.descendant(
          of: table,
          matching: find.byWidgetPredicate((widget) =>
              (widget is Text && widget.data == words) ||
              (widget is Icon && widget.semanticLabel == words)));
      expect(heading, findsOneWidget);
      if (tester.renderObject(heading) case final RenderParagraph paragraph) {
        expect(
            paragraph.size.width + 0.5,
            greaterThanOrEqualTo(
                paragraph.getMinIntrinsicWidth(double.infinity)),
            reason: 'its words whole');
      }
      final rect = tester.getRect(heading);
      expect((Offset.zero & screen).contains(rect.topLeft), isTrue,
          reason: '$rect on the screen');
      expect((Offset.zero & screen).contains(rect.bottomRight), isTrue,
          reason: '$rect on the screen');
      // Above its buttons, one a row, and clear of the next heading.
      final buttons = find.ancestor(
          of: find.byIcon(Icons.document_scanner),
          matching: find.byType(IconButton));
      expect(buttons, findsNWidgets(_assignments.length));
      final button = tester.getRect(buttons.first);
      expect(rect.left, greaterThanOrEqualTo(button.left - 0.5),
          reason: 'over its buttons: $rect, a button $button');
      expect(rect.right, lessThanOrEqualTo(button.right + 0.5),
          reason: 'over its buttons: $rect, a button $button');
      expect(
          rect.overlaps(tester.getRect(find.text(S.current.synced))), isFalse,
          reason: 'clear of the next heading');

      expect(find.descendant(of: table, matching: find.bySemanticsLabel(words)),
          findsWidgets,
          reason: 'a screen reader names the heading');
      // The words on a long press: the heading's, and each button's.
      expect(find.descendant(of: table, matching: find.byTooltip(words)),
          findsNWidgets(1 + _assignments.length));
      expect(tester.takeException(), isNull);
      semantics.dispose();
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump(const Duration(milliseconds: 1));
    });
  }
}
