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

import '../../support/movement_forms.dart';
import '../../support/records_harness.dart';

/// A field's label inside the summary's sentences keeps its own direction,
/// in either language (summary grouping design 4.6): an Arabic label in
/// the English screen, a Latin one in the Arabic screen, reads whole
/// between its quotes, and the punctuation after it stays after it. Each
/// label is isolated (FSI … PDI) in the message.
///
/// Every form, place and value here is invented.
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

  for (final languageCode in ['en', 'ar']) {
    test(
        '$languageCode: every message that takes a field\'s label isolates '
        'it', () async {
      final s = await S.load(Locale(languageCode));
      String isolated(String label) => '\u2068$label\u2069';
      const a = 'يوم العمل', b = 'Place';
      expect(s.summaryNotAddedUpAcross(a, b),
          allOf(contains(isolated(a)), contains(isolated(b))));
      expect(s.summarySettingIncomplete(a), contains(isolated(a)));
      expect(s.summaryThenByKey(a), contains(isolated(a)));
      expect(s.summaryViewChip(a, b),
          allOf(contains(isolated(a)), contains(isolated(b))));
      expect(s.summaryKeysPath(a, b),
          allOf(contains(isolated(a)), contains(isolated(b))));
    });
  }
}
