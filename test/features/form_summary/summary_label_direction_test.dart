import 'package:datarunmobile/database/app_database.dart';
import 'package:datarunmobile/database/shared/form_template_model.dart';
import 'package:datarunmobile/di/injection.dart';
import 'package:datarunmobile/features/form/application/form_provider.dart';
import 'package:datarunmobile/features/form_summary/presentation/form_summary_screen.dart';
import 'package:datarunmobile/generated/l10n.dart';
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../support/app_theme.dart';
import '../../support/movement_forms.dart';
import '../../support/real_fonts.dart';
import '../../support/records_harness.dart';
import '../../support/summary_controls.dart';

/// A field's label inside the summary's sentences keeps its own direction,
/// in either language (summary grouping design 4.6): an Arabic label in
/// the English screen, a Latin one in the Arabic screen, reads whole
/// between its quotes, and the punctuation after it stays after it. Each
/// label is isolated (FSI … PDI) in the message.
///
/// Every form, place and value here is invented.
void main() {
  late AppDatabase db;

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

  /// A store's count over two days, declared not added across the day,
  /// with the labels [day] and [count].
  Future<FormTemplateModel> storeLedger(String day, String count) async {
    await storeMovementOptions(db);
    await storeTestAssignment(db,
        assignment: 'a-1',
        orgUnit: 'ou-1',
        orgUnitName: 'Store 1',
        orgUnitCode: '01');
    final form = await storeMovementForm(db, fields: {
      'wday1': testField('wday1', 'workday', 'SelectOne', 'main', day,
          optionSet: 'days'),
      'stk01': testField('stk01', 'stock', 'Integer', 'main.counts', count,
          properties: {
            'summaryNotAddedAcross': ['workday']
          }),
    });
    for (final (id, day) in [('c1', 'd1'), ('c2', 'd2')]) {
      await storeMovement(db, id,
          assignment: 'a-1', day: day, kind: 'opening', count: 100);
    }
    return form;
  }

  /// Where [part] of [paragraph]'s text is laid out: its left and its
  /// right edge.
  (double, double) laidOut(RenderParagraph paragraph, String part) {
    final start = paragraph.text.toPlainText().indexOf(part);
    expect(start, isNot(-1), reason: part);
    final boxes = paragraph.getBoxesForSelection(
        TextSelection(baseOffset: start, extentOffset: start + part.length));
    return (
      boxes.map((box) => box.left).reduce((a, b) => a < b ? a : b),
      boxes.map((box) => box.right).reduce((a, b) => a > b ? a : b),
    );
  }

  for (final (locale, day, count, parts) in [
    (
      const Locale('en'),
      'يوم العمل',
      'رصيد المخزن',
      ['“', 'يوم العمل', '”', ':', 'رصيد المخزن'],
    ),
    (
      const Locale('ar'),
      'Work day',
      'Count',
      ['«', 'Work day', '»', ':', 'Count'],
    ),
  ]) {
    final ltr = locale.languageCode == 'en';
    testWidgets(
        '${locale.languageCode}: the held-back notice reads «$day» whole '
        'between its quotes, then the colon, then «$count»', (tester) async {
      final form = (await tester.runAsync(() => storeLedger(day, count)))!;
      await pumpRecordsScreen(
        tester,
        FormSummaryScreen(activityId: testActivity, formId: form.id),
        locale: locale,
        overrides: [
          formTemplateProvider(formId: form.id)
              .overrideWith((ref) async => form),
        ],
        settle: false,
      );
      await settle(tester);
      final paragraph = tester.renderObject<RenderParagraph>(find.descendant(
          of: find.byKey(const ValueKey('summary-held-back')),
          matching: find.byWidgetPredicate((widget) =>
              widget is RichText &&
              widget.text.toPlainText().contains(count))));
      for (var i = 0; i + 1 < parts.length; i++) {
        final (left, right) = laidOut(paragraph, parts[i]);
        final (nextLeft, nextRight) = laidOut(paragraph, parts[i + 1]);
        expect(ltr ? right : nextRight,
            lessThanOrEqualTo((ltr ? nextLeft : left) + 0.5),
            reason: '«${parts[i]}» before «${parts[i + 1]}», read '
                '${ltr ? 'left to right' : 'right to left'}');
      }
      await unmountRecordsScreen(tester);
    });
  }

  /// A store's movements, an IN on day one and an OUT on day two, the
  /// quantity split by the kind; the day's, the kind's and the quantity's
  /// labels and the kinds' names in this language.
  Future<FormTemplateModel> storeSplit(String day, String kind, String quantity,
      Map<String, String> kinds) async {
    await storeTestOptionSet(db, 'days', {'d1': '1', 'd2': '2'});
    await storeTestOptionSet(db, 'movements', kinds);
    await storeTestAssignment(db,
        assignment: 'a-1',
        orgUnit: 'ou-1',
        orgUnitName: 'Store 1',
        orgUnitCode: '01');
    final form = await storeMovementForm(db, fields: {
      'wday1': testField('wday1', 'workday', 'SelectOne', 'main', day,
          optionSet: 'days'),
      'trx01': testField('trx01', 'transaction', 'SelectOne', 'main', kind,
          optionSet: 'movements'),
      'qty01': testField('qty01', 'quantity', 'Integer', 'main', quantity,
          properties: {'summaryBy': 'transaction'}),
    }, without: {
      'mat01',
      'stk01',
      'itm01',
      'lqt01'
    });
    for (final (id, day, kind) in [('m1', 'd1', 'IN'), ('m2', 'd2', 'OUT')]) {
      await storeMovement(db, id,
          assignment: 'a-1', day: day, kind: kind, quantity: 5);
    }
    return form;
  }

  for (final (locale, day, kind, quantity, kinds) in [
    (
      const Locale('ar'),
      'Day',
      'Kind',
      'Qty',
      {'IN': 'In', 'OUT': 'Out'},
    ),
    (
      const Locale('en'),
      'اليوم',
      'النوع',
      'الكمية',
      {'IN': 'وارد', 'OUT': 'صادر'},
    ),
  ]) {
    final ltr = locale.languageCode == 'en';
    final into = kinds['IN']!;
    testWidgets(
        '${locale.languageCode}: a split number\'s header reads «$quantity», '
        'the colon, then «$into»; two keys\' header «$day», the slash, then '
        '«$kind»', (tester) async {
      final form = (await tester
          .runAsync(() => storeSplit(day, kind, quantity, kinds)))!;
      Future<void> open(Map<String, Object> kept) async {
        SharedPreferences.setMockInitialValues({
          for (final MapEntry(:key, :value) in kept.entries)
            'form_summary.${form.id}.$key': value,
        });
        await appLocator.unregister<SharedPreferences>();
        appLocator.registerSingleton<SharedPreferences>(
            await SharedPreferences.getInstance());
        await pumpRecordsScreen(
          tester,
          FormSummaryScreen(activityId: testActivity, formId: form.id),
          locale: locale,
          // In the fonts a phone draws.
          screen: const Size(1280, 800),
          theme: withRealFonts(appTheme()),
          overrides: [
            formTemplateProvider(formId: form.id)
                .overrideWith((ref) async => form),
          ],
          settle: false,
        );
        await settle(tester);
      }

      /// The header that holds every one of [parts], in [parts]' order
      /// as one reads it.
      void expectReadInOrder(List<String> parts) {
        final paragraph =
            tester.renderObject<RenderParagraph>(find.byWidgetPredicate(
          (widget) =>
              widget is RichText &&
              parts.every(widget.text.toPlainText().contains),
        ));
        // Short labels: on one line, where the order is the glyphs'.
        expect(paragraph.getMaxIntrinsicWidth(double.infinity),
            lessThanOrEqualTo(paragraph.size.width + 0.5),
            reason: 'on one line');
        for (var i = 0; i + 1 < parts.length; i++) {
          final (left, right) = laidOut(paragraph, parts[i]);
          final (nextLeft, nextRight) = laidOut(paragraph, parts[i + 1]);
          expect(ltr ? right : nextRight,
              lessThanOrEqualTo((ltr ? nextLeft : left) + 0.5),
              reason: '«${parts[i]}» before «${parts[i + 1]}», read '
                  '${ltr ? 'left to right' : 'right to left'}');
        }
      }

      await open({'groupBy': movementDay});
      expectReadInOrder([quantity, ':', into]);
      await unmountRecordsScreen(tester);

      await open({'groupBy': movementDay, 'thenBy': movementKind});
      expectReadInOrder([day, '/', kind]);
      await unmountRecordsScreen(tester);
    });
  }

  for (final (locale, kind, kinds) in [
    (const Locale('ar'), 'Kind', {'IN': 'In', 'OUT': 'Out'}),
    (const Locale('en'), 'النوع', {'IN': 'وارد', 'OUT': 'صادر'}),
  ]) {
    final ltr = locale.languageCode == 'en';
    final into = kinds['IN']!;
    testWidgets(
        '${locale.languageCode}: a value a filter keeps reads under the '
        'summary\'s title as «$kind», the colon, then «$into»', (tester) async {
      final form = (await tester.runAsync(() => storeSplit(
          ltr ? 'اليوم' : 'Day', kind, ltr ? 'الكمية' : 'Qty', kinds)))!;
      await pumpRecordsScreen(
        tester,
        FormSummaryScreen(activityId: testActivity, formId: form.id),
        locale: locale,
        // In the fonts a phone draws, the line whole.
        screen: const Size(1280, 800),
        theme: withRealFonts(appTheme()),
        overrides: [
          formTemplateProvider(formId: form.id)
              .overrideWith((ref) async => form),
        ],
        settle: false,
      );
      await settle(tester);
      await openSummaryControls(tester);
      await tapInSummaryControls(
          tester, find.byKey(const ValueKey('summary-add-filter')));
      await tester.tap(find.text(kind).last);
      await tester.pumpAndSettle();
      // The value's line, its records' count after it.
      await tester.tap(find.textContaining('$into (').last);
      await tester.pumpAndSettle();
      await closeSummaryControls(tester);
      await settle(tester, rounds: 3);

      final paragraph = tester.renderObject<RenderParagraph>(find.descendant(
          of: find.byKey(const ValueKey('screen-subtitle')),
          matching: find.byType(RichText)));
      expect(paragraph.text.toPlainText(), contains(into));
      expect(paragraph.getMaxIntrinsicWidth(double.infinity),
          lessThanOrEqualTo(paragraph.size.width + 0.5),
          reason: 'on one line');
      final parts = [kind, ':', into];
      for (var i = 0; i + 1 < parts.length; i++) {
        final (left, right) = laidOut(paragraph, parts[i]);
        final (nextLeft, nextRight) = laidOut(paragraph, parts[i + 1]);
        expect(ltr ? right : nextRight,
            lessThanOrEqualTo((ltr ? nextLeft : left) + 0.5),
            reason: '«${parts[i]}» before «${parts[i + 1]}», read '
                '${ltr ? 'left to right' : 'right to left'}');
      }
      await unmountRecordsScreen(tester);
    });
  }

  /// A store's quantity and count over two days, both declared not added
  /// across [across] (the work day, or a field the form lacks), labelled
  /// [quantity] and [count].
  Future<FormTemplateModel> storeTwoNumbers(
      String across, String quantity, String count) async {
    await storeMovementOptions(db);
    await storeTestAssignment(db,
        assignment: 'a-1',
        orgUnit: 'ou-1',
        orgUnitName: 'Store 1',
        orgUnitCode: '01');
    final declared = {
      'summaryNotAddedAcross': [across]
    };
    final form = await storeMovementForm(db, fields: {
      'qty01': testField('qty01', 'quantity', 'Integer', 'main', quantity,
          properties: declared),
      'stk01': testField('stk01', 'stock', 'Integer', 'main.counts', count,
          properties: declared),
    }, without: {
      'mat01',
      'itm01',
      'lqt01'
    });
    for (final (id, day) in [('c1', 'd1'), ('c2', 'd2')]) {
      await storeMovement(db, id,
          assignment: 'a-1',
          day: day,
          kind: 'opening',
          quantity: 5,
          count: 100);
    }
    return form;
  }

  for (final (locale, quantity, count) in [
    // Two labels in the other script: a mixed pair reads in order without
    // isolates, so only these show each label is isolated.
    (const Locale('ar'), 'Qty', 'Count'),
    (const Locale('en'), 'الكمية', 'الرصيد'),
  ]) {
    final ltr = locale.languageCode == 'en';
    for (final (notice, across) in [
      ('summary-held-back', 'workday'),
      ('summary-setting-incomplete', 'shift'),
    ]) {
      testWidgets(
          '${locale.languageCode}: the numbers «$notice» lists read one by '
          'one in the screen\'s order, «$quantity» then «$count»',
          (tester) async {
        final form = (await tester
            .runAsync(() => storeTwoNumbers(across, quantity, count)))!;
        await pumpRecordsScreen(
          tester,
          FormSummaryScreen(activityId: testActivity, formId: form.id),
          locale: locale,
          // In the fonts a phone draws, the notice on one line.
          screen: const Size(1280, 800),
          theme: withRealFonts(appTheme()),
          overrides: [
            formTemplateProvider(formId: form.id)
                .overrideWith((ref) async => form),
          ],
          settle: false,
        );
        await settle(tester);
        final paragraph = tester.renderObject<RenderParagraph>(find.descendant(
            of: find.byKey(ValueKey(notice)),
            matching: find.byWidgetPredicate((widget) =>
                widget is RichText &&
                widget.text.toPlainText().contains(count))));
        final text = paragraph.text.toPlainText();
        expect(text.indexOf(quantity), lessThan(text.indexOf(count)),
            reason: 'the form\'s order: $text');
        expect(paragraph.getMaxIntrinsicWidth(double.infinity),
            lessThanOrEqualTo(paragraph.size.width + 0.5),
            reason: 'on one line');
        final (left, right) = laidOut(paragraph, quantity);
        final (nextLeft, nextRight) = laidOut(paragraph, count);
        expect(ltr ? right : nextRight,
            lessThanOrEqualTo((ltr ? nextLeft : left) + 0.5),
            reason: '«$quantity» before «$count», read '
                '${ltr ? 'left to right' : 'right to left'}');
        await unmountRecordsScreen(tester);
      });
    }
  }

  for (final languageCode in ['en', 'ar']) {
    test(
        '$languageCode: every message that takes a field\'s label isolates '
        'it', () async {
      final s = await S.load(Locale(languageCode));
      String isolated(String label) => '\u2068$label\u2069';
      const a = 'يوم العمل', b = 'Place';
      // A list of numbers ({numbers}) the screen isolates label by label.
      expect(s.summaryNotAddedUpAcross(a, b),
          allOf(contains(isolated(a)), isNot(contains(isolated(b)))));
      expect(s.summarySettingIncomplete(a), isNot(contains(isolated(a))));
      expect(s.summaryThenByKey(a), contains(isolated(a)));
      expect(s.summaryViewChip(a, b),
          allOf(contains(isolated(a)), contains(isolated(b))));
      expect(s.summaryKeysPath(a, b),
          allOf(contains(isolated(a)), contains(isolated(b))));
      expect(s.summaryFold(a), contains(isolated(a)));
      expect(s.summaryUnfold(a), contains(isolated(a)));
    });
  }
}
