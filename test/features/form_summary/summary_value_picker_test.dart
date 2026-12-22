import 'package:data_table_2/data_table_2.dart';
import 'package:datarunmobile/commons/custom_widgets/choice_sheet.dart';
import 'package:datarunmobile/database/app_database.dart';
import 'package:datarunmobile/database/shared/form_template_model.dart';
import 'package:datarunmobile/database/shared/submission_status.dart';
import 'package:datarunmobile/di/injection.dart';
import 'package:datarunmobile/features/form/application/form_provider.dart';
import 'package:datarunmobile/features/form_summary/presentation/form_summary_screen.dart';
import 'package:datarunmobile/generated/l10n.dart';
import 'package:drift/drift.dart' show Value;
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart' show RenderParagraph;
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../support/place_finders.dart';
import '../../support/records_harness.dart';
import '../../support/summary_controls.dart';
import '../../support/summary_forms.dart';
import '../../support/sheet_heading.dart';

/// The summary's value sheet searches a key's values by name or code, and
/// stays fast and lazy at 2,000 villages.
///
/// Every village, name and value here is invented.
void main() {
  late AppDatabase db;
  const villages = 2000;

  /// Ten invented names; the third is spelled with a hamza on its alef.
  const names = [
    'الوادي',
    'الشعب',
    'أحمد',
    'السهل',
    'الجرف',
    'المنصورة',
    'الحصن',
    'بيت سالم',
    'الربوة',
    'القاع',
  ];
  String code(int v) => '${5000 + v}';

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

  Future<void> settle(WidgetTester tester, {int rounds = 10}) async {
    for (var i = 0; i < rounds; i++) {
      await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 50)));
      await tester.pump(const Duration(milliseconds: 20));
    }
  }

  /// 2,000 villages of the user's own team, each with one record.
  Future<FormTemplateModel> store() async {
    await storeTestTeam(db, 'team-own', code: '7');
    final form = await storeHouseholdForm(db);
    await db.batch((batch) {
      batch.insertAll(db.orgUnits, [
        for (var v = 0; v < villages; v++)
          OrgUnitsCompanion.insert(
            id: 'ou-$v',
            name: 'قرية ${names[v % names.length]} $v',
            code: Value(code(v)),
            path: 'ou-$v',
            level: 4,
          ),
      ]);
      batch.insertAll(db.assignments, [
        for (var v = 0; v < villages; v++)
          AssignmentsCompanion.insert(
            id: 'a-$v',
            activity: testActivity,
            team: 'team-own',
            orgUnit: 'ou-$v',
            disabled: const Value(false),
          ),
      ]);
      batch.insertAll(db.dataInstances, [
        for (var v = 0; v < villages; v++)
          DataInstancesCompanion.insert(
            id: 'r$v',
            formTemplate: householdForm,
            templateVersion: testVersionId(householdForm, 1),
            assignment: Value('a-$v'),
            createdDate: Value(DateTime.utc(2026, 5, 1)),
            formData: Value(householdRecord(households: [household()])),
            syncState: InstanceSyncStatus.synced,
            isToUpdate: true,
          ),
      ]);
    });
    return form;
  }

  testWidgets(
      'at 2,000 villages the value sheet builds only its visible lines, and '
      'its search finds a village by code or by name, spelling variants '
      'included', (tester) async {
    final form = (await tester.runAsync(store))!;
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
    expect(find.byType(DataTable2), findsOneWidget);

    await openSummaryControls(tester);
    await tapInSummaryControls(
        tester, find.byKey(const ValueKey('summary-add-filter')));
    await tester.pumpAndSettle();
    // The fields, under what they are for; then the field's values, under
    // its name.
    expectSheetHeading(tester, S.current.summaryAddFilter);
    await tester.tap(find.text(S.current.place).last);
    await tester.pumpAndSettle();
    expectSheetHeading(tester, S.current.place,
        subtitle: S.current.summaryAddFilter);

    final sheet = find.byType(ChoiceSheet<String>);
    final lines = find.descendant(of: sheet, matching: find.byType(ListTile));
    expect(sheet, findsOneWidget);
    expect(lines.evaluate().length, lessThan(30),
        reason: 'only the lines on screen of 2,000');

    // By code.
    final search = find.byKey(const ValueKey('choice-sheet-search'));
    final byCode = Stopwatch()..start();
    await tester.enterText(search, code(1234));
    await tester.pump();
    byCode.stop();
    expect(lines, findsOneWidget);
    expect(find.descendant(of: sheet, matching: find.textContaining('1234')),
        findsOneWidget);

    // By name, typed without the hamza, with another word: every word in
    // any order. Village 1232 is the one named «أحمد» among 1230-1239.
    final byName = Stopwatch()..start();
    await tester.enterText(search, 'احمد 1232');
    await tester.pump();
    byName.stop();
    expect(lines, findsOneWidget);
    expect(
        find.descendant(
            of: sheet,
            matching: find.textContaining(
                shownPlace('قرية أحمد 1232', code: code(1232)))),
        findsOneWidget);

    // A name every tenth village holds: 200 matches, still lazy.
    await tester.enterText(search, 'احمد');
    await tester.pump();
    expect(lines.evaluate().length, lessThan(30));

    // Nothing matches.
    await tester.enterText(search, 'zzz');
    await tester.pump();
    expect(lines, findsNothing);
    expect(find.text(S.current.nothingMatches), findsOneWidget);

    // A search taken back shows every line again; then the chosen line
    // filters the summary.
    await tester.enterText(search, code(1234));
    await tester.pump();
    await tester.tap(lines.first);
    await tester.pumpAndSettle();
    expect(sheet, findsNothing);
    await closeSummaryControls(tester);
    await settle(tester, rounds: 4);
    expect(
        find.descendant(
            of: summaryActiveLine,
            matching: find.textContaining('\u2066${code(1234)}\u2069')),
        findsOneWidget);
    // The bar names it under the form's name: its name, then its code,
    // smaller.
    final about = tester.renderObject<RenderParagraph>(find.descendant(
        of: find.byKey(const ValueKey('screen-subtitle')),
        matching: find.byType(RichText)));
    expect(about.text.toPlainText(), contains(code(1234)));
    final codeSpans = <TextStyle?>[];
    about.text.visitChildren((span) {
      if (span is TextSpan && (span.text ?? '').contains(code(1234))) {
        codeSpans.add(span.style);
      }
      return true;
    });
    expect(codeSpans.single?.fontSize, lessThan(about.text.style!.fontSize!),
        reason: 'the code smaller than the name');
    final table = tester.widget<DataTable2>(find.byType(DataTable2));
    // The totals count that village's one record.
    final records = table.rows.first.cells[1].child as Center;
    expect((records.child! as Text).data, '1');

    // ignore: avoid_print
    print('value sheet search at $villages villages: by code '
        '${byCode.elapsedMilliseconds} ms, by name '
        '${byName.elapsedMilliseconds} ms (debug JIT, with the frame)');
    expect(byCode.elapsedMilliseconds, lessThan(500));
    expect(byName.elapsedMilliseconds, lessThan(500));
    expect(tester.takeException(), isNull);
    await unmountRecordsScreen(tester);
  });
}
