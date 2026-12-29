import 'package:datarunmobile/database/app_database.dart';
import 'package:datarunmobile/database/shared/submissions_filter.dart';
import 'package:datarunmobile/di/injection.dart';
import 'package:datarunmobile/features/data_instance/application/submission_table_service.dart';
import 'package:datarunmobile/features/form_summary/application/form_summary.dart';
import 'package:datarunmobile/features/form_summary/application/summary_labels.dart';
import 'package:datarunmobile/features/form_summary/application/summary_layout.dart';
import 'package:datarunmobile/features/form_summary/application/summary_pass.dart';
import 'package:datarunmobile/features/form_summary/application/summary_reader.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../support/movement_forms.dart';
import '../../support/records_harness.dart';

/// A repeat's number whose `summaryBy` the summary cannot apply fails safe
/// (summary grouping design 3.3, test plan items 3 and 5): it is held
/// back in every line, never added across what it names. Before, the
/// summary ignored it and added every row. Part 1 splits a repeat's
/// number by a choice of its own row only; a choice of its record is part
/// 2's, through inherited keys. The records table reads such a number as
/// before.
///
/// Every form, place and value here is invented.
void main() {
  late AppDatabase db;

  setUp(() async {
    await appLocator.reset();
    SharedPreferences.setMockInitialValues({});
    db = AppDatabase(executor: NativeDatabase.memory(), userId: 'test-user');
    await registerRecordsServices(db);
    await storeMovementOptions(db);
    await storeTestAssignment(db,
        assignment: 'a-main', orgUnit: 'ou-main', orgUnitName: 'Main store');
  });

  tearDown(() async {
    await db.close();
    await appLocator.reset();
  });

  for (final (name, properties) in [
    ('a choice of its record', {'summaryBy': 'transaction'}),
    ('a field the form lacks', {'summaryBy': 'shift'}),
    ('a field of its row that is not a choice', {'summaryBy': 'lineQuantity'}),
    ('a name that is not text', {'summaryBy': 3}),
    (
      'a choice of its row, on a count of rows',
      {'summaryBy': 'item', 'aggregation': 'count'}
    ),
  ]) {
    test('naming $name: held back in every line; the records table as before',
        () async {
      final form = await storeMovementForm(db, lineProperties: properties);
      await storeMovement(db, 'm1', assignment: 'a-main', kind: 'IN', lines: [
        {'item': 'nets', 'lineQuantity': 10},
        {'item': 'tags', 'lineQuantity': 3},
      ]);
      final layout = SummaryLayout.of(form);
      final facts = summaryPass(await readSummaryInput(db,
          activityId: testActivity, formId: form.id, layout: layout));
      final source = SummarySource(
          layout: layout,
          facts: facts,
          labels: await readSummaryLabels(db,
              activityId: testActivity,
              formId: form.id,
              layout: layout,
              facts: facts));

      expect(layout.failSafe.map((v) => v.path), [movementLineQuantity]);
      expect(source.splitChoices(movementLineQuantity), isEmpty);
      final summary = source.build(groupBy: SummaryKey.orgUnit);
      for (final row in [...summary.rows, summary.totals]) {
        expect(row.values[movementLineQuantity], HeldBack.failSafe,
            reason: row.group.label);
      }

      final table = await appLocator<SubmissionTableService>().fetchByFilter(
          const SubmissionsFilter(formId: movementForm),
          page: 0,
          pageSize: 10);
      expect(table.items.single.formData[movementLineQuantity]!.value,
          properties.containsKey('aggregation') ? 2 : 13);
    });
  }

  test('a choice of its own row splits as before', () async {
    final form =
        await storeMovementForm(db, lineProperties: {'summaryBy': 'item'});

    final number = SummaryLayout.of(form)
        .values
        .singleWhere((v) => v.path == movementLineQuantity);
    expect(number.failsSafe, isFalse);
    expect(number.splitBy, 'item');
    expect(number.splitField, isNull,
        reason: 'read from each record\'s own version, as before');
  });
}
