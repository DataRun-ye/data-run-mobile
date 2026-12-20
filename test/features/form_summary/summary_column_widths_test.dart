import 'package:data_table_2/data_table_2.dart';
import 'package:datarunmobile/database/app_database.dart';
import 'package:datarunmobile/database/shared/form_template_model.dart';
import 'package:datarunmobile/database/shared/submission_status.dart';
import 'package:datarunmobile/di/injection.dart';
import 'package:datarunmobile/features/form/application/form_provider.dart';
import 'package:datarunmobile/features/form_summary/presentation/form_summary_screen.dart';
import 'package:datarunmobile/generated/l10n.dart';
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../support/real_fonts.dart';
import '../../support/records_harness.dart';
import '../../support/summary_forms.dart';

/// The summary's columns on a 360 dp phone in Arabic, in real fonts: the
/// group column fits its labels up to about 45 % of the screen and wraps a
/// long label on two lines; no number is cut.
///
/// Every village, label and value here is invented.
void main() {
  late AppDatabase db;
  const phone = Size(360, 640);

  setUpAll(loadRealFonts);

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

  Future<void> settle(WidgetTester tester, {int rounds = 8}) async {
    for (var i = 0; i < rounds; i++) {
      await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 50)));
      await tester.pump(const Duration(milliseconds: 20));
    }
  }

  /// One village per name, each with one record of the household form.
  Future<FormTemplateModel> store(List<String> villages,
      {int population = 5}) async {
    await storeTestTeam(db, 'team-own', code: '7');
    await storeTestOptionSet(db, 'workDays', {'d1': 'اليوم الأول'});
    final form = await storeHouseholdForm(db);
    for (final (index, name) in villages.indexed) {
      await storeTestAssignment(db,
          assignment: 'a-$index',
          orgUnit: 'ou-$index',
          orgUnitName: name,
          orgUnitCode: '${4100 + index}',
          team: 'team-own');
      await storeTestRecord(db,
          id: 'r$index',
          formId: householdForm,
          assignment: 'a-$index',
          state: InstanceSyncStatus.synced,
          data: householdRecord(workDay: 'd1', households: [
            household(population: population, nets: 2, weight: 0.25),
          ]));
    }
    return form;
  }

  Future<void> open(WidgetTester tester, FormTemplateModel form) async {
    await pumpRecordsScreen(
      tester,
      FormSummaryScreen(activityId: testActivity, formId: form.id),
      locale: const Locale('ar'),
      screen: phone,
      theme: withRealFonts(ThemeData()),
      overrides: [
        formTemplateProvider(formId: form.id).overrideWith((ref) async => form),
      ],
      settle: false,
    );
    await settle(tester);
  }

  DataTable2 table(WidgetTester tester) =>
      tester.widget<DataTable2>(find.byType(DataTable2));

  /// The group column's width on screen: the table adds its start margin.
  double groupWidthOnScreen(WidgetTester tester) {
    final t = table(tester);
    return (t.columns.first as DataColumn2).fixedWidth! + t.horizontalMargin!;
  }

  RenderParagraph paragraphOf(WidgetTester tester, String text) =>
      tester.renderObject<RenderParagraph>(find.text(text).first);

  /// The lines [text] takes where it is drawn.
  int linesOf(WidgetTester tester, String text) {
    final paragraph = paragraphOf(tester, text);
    final line = paragraph.getMaxIntrinsicHeight(double.infinity);
    return (paragraph.size.height / line).round();
  }

  testWidgets(
      'long Arabic village names: the column grows to about 45 % of the '
      'screen and a name wraps on two lines, whole', (tester) async {
    const long = 'بيت الفقيه الجديد على طريق الساحل الغربي';
    const longer = 'قرية وادي الحمراء الشرقية العليا قرب السوق';
    final form = (await tester.runAsync(
        () => store(['الشعب', long, longer, 'السهل'])))!;
    await open(tester, form);

    expect(tester.takeException(), isNull);
    expect(Directionality.of(tester.element(find.byType(FormSummaryScreen))),
        TextDirection.rtl);
    final width = groupWidthOnScreen(tester);
    expect(width, lessThanOrEqualTo(phone.width * 0.45 + 0.5));
    expect(width, greaterThan(130), reason: 'wider than the former 130 dp');

    for (final name in ['4101 $long', '4102 $longer']) {
      expect(linesOf(tester, name), 2, reason: name);
      final paragraph = paragraphOf(tester, name);
      expect(paragraph.didExceedMaxLines, isFalse,
          reason: '$name is whole on two lines');
      // Its row holds both lines.
      // The table's cell: the nearest box around the label.
      final cell = find
          .ancestor(of: find.text(name), matching: find.byType(Container))
          .first;
      expect(tester.getRect(cell).height,
          greaterThanOrEqualTo(paragraph.size.height));
    }
    // A short name keeps one line, at the start (the right) of the screen.
    expect(linesOf(tester, '4100 الشعب'), 1);
    expect(tester.getRect(find.text('4100 الشعب')).right,
        greaterThan(phone.width - 60));
    await unmountRecordsScreen(tester);
  });

  testWidgets('short names: the column fits them, narrower than 45 %',
      (tester) async {
    final form =
        (await tester.runAsync(() => store(['الشعب', 'السهل', 'الجرف'])))!;
    await open(tester, form);

    final width = groupWidthOnScreen(tester);
    expect(width, lessThan(phone.width * 0.45 - 20));
    for (final name in ['4100 الشعب', '4101 السهل', '4102 الجرف']) {
      expect(linesOf(tester, name), 1, reason: name);
      expect(paragraphOf(tester, name).didExceedMaxLines, isFalse);
    }
    // The totals row's title fits too.
    expect(paragraphOf(tester, S.current.summaryTotal(3)).didExceedMaxLines,
        isFalse);
    expect(tester.takeException(), isNull);
    await unmountRecordsScreen(tester);
  });

  testWidgets(
      'no number is cut: each number column is as wide as its widest '
      'number, at the person\'s text size', (tester) async {
    tester.platformDispatcher.textScaleFactorTestValue = 1.3;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    // Nine-digit sums in every row and in the totals.
    final form = (await tester.runAsync(() => store(
        ['الشعب', 'السهل', 'الجرف', 'الوادي'],
        population: 123456789)))!;
    await open(tester, form);

    final numbers = find.descendant(
        of: find.byType(DataTable2),
        matching: find.byWidgetPredicate((widget) =>
            widget is Text &&
            RegExp(r'^[\d.,/ –-]+$').hasMatch(widget.data ?? '')));
    expect(find.text('493827156'), findsOneWidget, reason: 'the totals sum');
    var checked = 0;
    for (final element in numbers.evaluate()) {
      final paragraph = element.renderObject! as RenderParagraph;
      final whole = paragraph.getMaxIntrinsicWidth(double.infinity);
      expect(whole, lessThanOrEqualTo(paragraph.constraints.maxWidth + 0.01),
          reason: (element.widget as Text).data);
      expect(paragraph.didExceedMaxLines, isFalse);
      checked++;
    }
    expect(checked, greaterThan(10));
    expect(tester.takeException(), isNull);
    await unmountRecordsScreen(tester);
  });
}
