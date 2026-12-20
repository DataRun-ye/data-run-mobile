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

/// The summary on a wide window: the data columns start against the pinned
/// group column, right to left and left to right.
///
/// In real fonts. Every form, village, label and value here is invented.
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

  /// Long labels, as a spraying form's: the households sprayed, the rooms,
  /// the closed and refusing homes, the people protected, and so on.
  const longLabels = [
    'عدد المساكن المرشوشة بالكامل',
    'عدد المساكن المرشوشة جزئياً',
    'عدد الغرف المرشوشة',
    'المنازل المغلقة وقت الزيارة',
    'المنازل الرافضة للرش',
    'السكان المحميون بالرش',
    'الأطفال دون سن الخامسة',
    'عدد العبوات المستخدمة',
    'خلايا المبيد الفارغة المعادة',
  ];

  /// Three villages, one record each, of a form whose summary has
  /// [dataColumns] columns beside the group: 3 (the records, one count,
  /// the states) or 12 (the records, the households' rows, nine counts,
  /// the states).
  Future<FormTemplateModel> store(int dataColumns) async {
    await storeTestTeam(db, 'team-own', code: '7');
    final few = dataColumns == 3;
    final parent = few ? 'main' : 'households.rows';
    final labels = few ? ['عدد المساكن المرشوشة'] : longLabels;
    final form = await storeTestForm(db, 'form-spray',
        label: 'الرش بالمبيد',
        sections: [
          testSection('main'),
          if (!few) ...[
            testSection('households', order: 2),
            testSection('households.rows', repeatable: true, label: 'المساكن'),
          ],
        ],
        fields: [
          for (final (i, label) in labels.indexed)
            testField('n0$i', 'count$i', 'IntegerZeroOrPositive', parent,
                label),
        ]);
    for (var v = 1; v <= 3; v++) {
      await storeTestAssignment(db,
          assignment: 'a-$v',
          orgUnit: 'ou-$v',
          orgUnitName: 'قرية $v',
          orgUnitCode: '04$v',
          team: 'team-own');
      final values = {
        for (var i = 0; i < labels.length; i++) 'count$i': v * 3 + i,
      };
      await storeTestRecord(db,
          id: 'r$v',
          formId: 'form-spray',
          assignment: 'a-$v',
          state: InstanceSyncStatus.synced,
          data: few
              ? {'main': values}
              : {
                  'households': {
                    'rows': [values, values],
                  },
                });
    }
    return form;
  }

  Future<void> open(WidgetTester tester, FormTemplateModel form,
      {required Size screen, required Locale locale}) async {
    await pumpRecordsScreen(
      tester,
      FormSummaryScreen(activityId: testActivity, formId: form.id),
      locale: locale,
      screen: screen,
      theme: withRealFonts(ThemeData()),
      overrides: [
        formTemplateProvider(formId: form.id).overrideWith((ref) async => form),
      ],
      settle: false,
    );
    await settle(tester);
  }

  /// The table cell that holds [finder], on the screen.
  Rect cellOf(WidgetTester tester, Finder finder) {
    var node = tester.renderObject(finder.first);
    while (node.parent is! RenderTable) {
      node = node.parent!;
    }
    final box = node as RenderBox;
    return MatrixUtils.transformRect(
        box.getTransformTo(null), Offset.zero & box.size);
  }

  for (final dataColumns in [3, 12]) {
    for (final screen in const [Size(1920, 1080), Size(1280, 800)]) {
      for (final locale in const [Locale('ar'), Locale('en')]) {
        final rtl = locale.languageCode == 'ar';
        testWidgets(
            '$dataColumns data columns on ${screen.width.toInt()} x '
            '${screen.height.toInt()}, ${rtl ? 'right to left' : 'left to '
                'right'}: the first starts against the pinned group column',
            (tester) async {
          final form = (await tester.runAsync(() => store(dataColumns)))!;
          await open(tester, form, screen: screen, locale: locale);
          expect(tester.takeException(), isNull);
          final table = tester.widget<DataTable2>(find.byType(DataTable2));
          expect(table.columns, hasLength(dataColumns + 1));

          final s = S.current;
          final group = cellOf(tester, find.text(s.village));
          final first = cellOf(tester, find.text(s.records));
          final reason = 'group column $group, first data column $first';
          if (rtl) {
            expect(group.right, closeTo(screen.width, 0.5), reason: reason);
            expect(first.right, closeTo(group.left, 1), reason: reason);
          } else {
            expect(group.left, closeTo(0, 0.5), reason: reason);
            expect(first.left, closeTo(group.right, 1), reason: reason);
          }
          await unmountRecordsScreen(tester);
        });
      }
    }
  }
}
