import 'package:datarunmobile/commons/custom_widgets/lazy_table.dart';
import 'package:datarunmobile/database/app_database.dart';
import 'package:datarunmobile/database/shared/form_template_model.dart';
import 'package:datarunmobile/database/shared/submission_status.dart';
import 'package:datarunmobile/di/injection.dart';
import 'package:datarunmobile/features/form/application/form_provider.dart';
import 'package:datarunmobile/features/form_summary/presentation/form_summary_screen.dart';
import 'package:datarunmobile/generated/l10n.dart';
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../support/app_theme.dart';
import '../../support/place_finders.dart';
import '../../support/real_fonts.dart';
import '../../support/records_harness.dart';
import '../../support/summary_forms.dart';
import '../../support/summary_table.dart';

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

  Future<void> open(WidgetTester tester, FormTemplateModel form,
      {Locale locale = const Locale('ar'), Size screen = phone}) async {
    await pumpRecordsScreen(
      tester,
      FormSummaryScreen(activityId: testActivity, formId: form.id),
      locale: locale,
      screen: screen,
      theme: withRealFonts(appTheme()),
      overrides: [
        formTemplateProvider(formId: form.id).overrideWith((ref) async => form),
      ],
      settle: false,
    );
    await settle(tester);
  }

  LazyTable table(WidgetTester tester) => summaryTable(tester);

  /// The group column's width on screen: the table adds its start margin.
  double groupWidthOnScreen(WidgetTester tester) {
    return table(tester).columns.first.width;
  }

  /// A place's label as drawn ([PlaceLabel]: its name, then its code), or
  /// any other text; [text] in plain text, the code first.
  RenderParagraph paragraphOf(WidgetTester tester, String text) =>
      tester.renderObject<RenderParagraph>(find
          .descendant(of: findShown(text), matching: find.byType(RichText))
          .first);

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
      expect(paragraph.text.toPlainText(), isNot(contains('\u2026')),
          reason: '$name is not cut');
      // Its row holds both lines.
      // The table's cell: the nearest box around the label.
      final cell = find
          .ancestor(of: findShown(name), matching: find.byType(Container))
          .first;
      expect(tester.getRect(cell).height,
          greaterThanOrEqualTo(paragraph.size.height));
    }
    // A short name keeps one line, at the start (the right) of the screen.
    expect(linesOf(tester, '4100 الشعب'), 1);
    expect(tester.getRect(findShown('4100 الشعب')).right,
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
    // The population's sums into view.
    await scrollSummaryToColumn(tester, 'Population');

    final numbers = find.descendant(
        of: summaryTableFinder,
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

  double groupWidth(WidgetTester tester) => summaryGroupWidth(tester);

  final handle = find.byKey(const ValueKey('summary-group-resize'));
  const widthKey = 'form_summary.$householdForm.groupWidth';

  /// The app closed and opened again: the preferences read from storage.
  Future<void> restart(WidgetTester tester) async {
    await unmountRecordsScreen(tester);
    SharedPreferences.resetStatic();
    appLocator.unregister<SharedPreferences>();
    appLocator.registerSingleton<SharedPreferences>(
        await SharedPreferences.getInstance());
  }

  testWidgets(
      'by finger on a 360 dp phone in Arabic, the handle on the group '
      'header\'s edge resizes the column, which keeps its width per form '
      'after a restart', (tester) async {
    final form = (await tester.runAsync(
        () => store(['الشعب', 'السهل', 'الجرف'])))!;
    await open(tester, form);
    final fitted = groupWidth(tester);

    // The handle straddles the column's end edge, on the left in Arabic.
    final edge = phone.width - (fitted + table(tester).horizontalMargin);
    expect(tester.getCenter(handle).dx, closeTo(edge, 1));
    expect(tester.getSize(handle).width, greaterThanOrEqualTo(32));
    expect(tester.getSize(handle).height, greaterThanOrEqualTo(48));

    // Dragged toward the screen's middle (left) it widens.
    await tester.drag(handle, const Offset(-40, 0));
    await tester.pumpAndSettle();
    expect(groupWidth(tester), closeTo(fitted + 40, 1));
    final prefs = appLocator<SharedPreferences>();
    expect(prefs.getDouble(widthKey), closeTo(fitted + 40, 1));

    // Dragged far back, it stops at its narrowest.
    await tester.drag(handle, const Offset(300, 0));
    await tester.pumpAndSettle();
    expect(groupWidth(tester), 96);
    // Dragged far out, it stops at three quarters of the screen.
    await tester.drag(handle, const Offset(-400, 0));
    await tester.pumpAndSettle();
    final widest = groupWidth(tester);
    expect(widest + table(tester).horizontalMargin,
        closeTo(phone.width * 0.75, 1));
    expect(tester.takeException(), isNull);

    // A tap on the handle does not sort the column.
    final ascending = table(tester).sortAscending;
    await tester.tap(handle);
    await tester.pumpAndSettle(const Duration(milliseconds: 400));
    expect(table(tester).sortAscending, ascending);

    await restart(tester);
    await open(tester, form);
    expect(groupWidth(tester), widest);
    expect(tester.takeException(), isNull);
    await unmountRecordsScreen(tester);
  });

  testWidgets(
      'by mouse on a desktop in English: the resize cursor on the handle, a '
      'drag to the right widens; a double tap fits the labels again',
      (tester) async {
    const desktop = Size(1280, 800);
    final form = (await tester.runAsync(
        () => store(['الشعب', 'السهل', 'الجرف'])))!;
    await open(tester, form, locale: const Locale('en'), screen: desktop);
    final fitted = groupWidth(tester);
    expect(tester.getCenter(handle).dx,
        closeTo(fitted + table(tester).horizontalMargin, 1));

    // A test mouse is device 1.
    final mouse = await tester.createGesture(kind: PointerDeviceKind.mouse);
    await mouse.addPointer(location: const Offset(600, 700));
    addTearDown(mouse.removePointer);
    await tester.pump();
    await mouse.moveTo(tester.getCenter(handle));
    await tester.pump();
    expect(
        RendererBinding.instance.mouseTracker.debugDeviceActiveCursor(1),
        SystemMouseCursors.resizeColumn);

    await mouse.down(tester.getCenter(handle));
    for (var i = 0; i < 5; i++) {
      await mouse.moveBy(const Offset(10, 0));
      await tester.pump();
    }
    await mouse.up();
    await tester.pumpAndSettle();
    expect(groupWidth(tester), closeTo(fitted + 50, 2));
    expect(appLocator<SharedPreferences>().getDouble(widthKey), isNotNull);

    // Another form's summary keeps its own width.
    expect(
        appLocator<SharedPreferences>()
            .getDouble('form_summary.another-form.groupWidth'),
        isNull);

    await tester.tap(handle);
    await tester.pump(const Duration(milliseconds: 50));
    await tester.tap(handle);
    await tester.pumpAndSettle();
    expect(groupWidth(tester), fitted);
    expect(appLocator<SharedPreferences>().getDouble(widthKey), isNull);
    expect(tester.takeException(), isNull);
    await unmountRecordsScreen(tester);
  });
}
