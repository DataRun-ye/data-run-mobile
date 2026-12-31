import 'package:datarunmobile/database/app_database.dart';
import 'package:datarunmobile/database/shared/form_template_model.dart';
import 'package:datarunmobile/di/injection.dart';
import 'package:datarunmobile/features/form_summary/application/form_summary.dart';
import 'package:datarunmobile/features/form_summary/application/summary_labels.dart';
import 'package:datarunmobile/features/form_summary/application/summary_layout.dart';
import 'package:datarunmobile/features/form_summary/application/summary_pass.dart';
import 'package:datarunmobile/features/form_summary/application/summary_reader.dart';
import 'package:datarunmobile/generated/l10n.dart';
import 'package:drift/native.dart';
import 'package:flutter/widgets.dart' show Locale;
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../support/movement_forms.dart';
import '../../support/records_harness.dart';

/// The records behind one split cell (summary grouping design 4.3, test
/// plan item 12): a tap on a split cell opens its option's records only,
/// those of its line that hold the number in that option.
///
/// Every form, place and value here is invented.
void main() {
  late AppDatabase db;

  setUp(() async {
    await appLocator.reset();
    SharedPreferences.setMockInitialValues({});
    db = AppDatabase(executor: NativeDatabase.memory(), userId: 'test-user');
    await registerRecordsServices(db);
    await S.load(const Locale('en'));
    await storeMovementOptions(db);
    await storeTestAssignment(db,
        assignment: 'a-main', orgUnit: 'ou-main', orgUnitName: 'Main store');
  });

  tearDown(() async {
    await db.close();
    await appLocator.reset();
  });

  Future<SummarySource> sourceOf(FormTemplateModel form) async {
    final layout = SummaryLayout.of(form);
    final facts = summaryPass(await readSummaryInput(db,
        activityId: testActivity, formId: form.id, layout: layout));
    final labels = await readSummaryLabels(db,
        activityId: testActivity,
        formId: form.id,
        layout: layout,
        facts: facts);
    return SummarySource(layout: layout, facts: facts, labels: labels);
  }

  SummaryRow line(FormSummary summary, String label) =>
      summary.rows.singleWhere((row) => row.group.label == label);

  test(
      'a record-level split: each option\'s records of the line, the '
      'records without the number in none', () async {
    final form = await storeMovementForm(db,
        quantityProperties: {'summaryBy': 'transaction'});
    for (final (id, day, kind, quantity) in [
      ('m1', 'd1', 'IN', 500),
      ('m2', 'd1', 'OUT', 120),
      ('m3', 'd1', 'IN', 30),
      ('m4', 'd2', 'IN', 200),
      ('m5', 'd1', null, 9),
    ]) {
      await storeMovement(db, id,
          assignment: 'a-main', day: day, kind: kind, quantity: quantity);
    }
    await storeMovement(db, 'm6', assignment: 'a-main', day: 'd1', kind: 'IN');
    final source = await sourceOf(form);
    final summary = source.build(groupBy: source.keyOf(movementDay)!);
    final day1 = line(summary, 'Day 1');

    expect(source.splitRecordIds(day1, movementQuantity, 'IN'), ['m1', 'm3']);
    expect(source.splitRecordIds(day1, movementQuantity, 'OUT'), ['m2']);
    expect(source.splitRecordIds(day1, movementQuantity, ''), ['m5'],
        reason: 'no kind: the no-option column');
    expect(source.splitRecordIds(day1, movementQuantity, 'closing'), isEmpty);
    expect(day1.recordIds, contains('m6'),
        reason: 'the line holds it; no option cell does');
    expect(source.splitRecordIds(summary.totals, movementQuantity, 'IN'),
        ['m1', 'm3', 'm4']);
  });

  test(
      'a repeat\'s split: a record with rows in two options is behind both; '
      'a record on a version without the split is behind the no-option '
      'column', () async {
    await storeMovementForm(db);
    final form = await storeMovementForm(db,
        version: 2, lineProperties: {'summaryBy': 'item'});
    await storeMovement(db, 'r1', assignment: 'a-main', version: 2, lines: [
      {'item': 'nets', 'lineQuantity': 10},
      {'item': 'tags', 'lineQuantity': 4},
    ]);
    await storeMovement(db, 'r2', assignment: 'a-main', version: 2, lines: [
      {'item': 'nets', 'lineQuantity': 7},
    ]);
    await storeMovement(db, 'r3', assignment: 'a-main', lines: [
      {'item': 'tags', 'lineQuantity': 5},
    ]);
    final source = await sourceOf(form);
    final summary = source.build(groupBy: SummaryKey.orgUnit);
    final place = summary.rows.single;

    expect(source.splitRecordIds(place, movementLineQuantity, 'nets'),
        ['r1', 'r2']);
    expect(source.splitRecordIds(place, movementLineQuantity, 'tags'), ['r1']);
    expect(source.splitRecordIds(place, movementLineQuantity, ''), ['r3']);
  });
}
