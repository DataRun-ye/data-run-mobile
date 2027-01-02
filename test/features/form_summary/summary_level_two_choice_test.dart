import 'package:datarunmobile/database/app_database.dart';
import 'package:datarunmobile/di/injection.dart';
import 'package:datarunmobile/features/form_summary/application/form_summary.dart';
import 'package:datarunmobile/features/form_summary/application/summary_choices.dart';
import 'package:datarunmobile/features/form_summary/application/summary_labels.dart';
import 'package:datarunmobile/features/form_summary/application/summary_layout.dart';
import 'package:datarunmobile/features/form_summary/application/summary_pass.dart';
import 'package:datarunmobile/features/form_summary/application/summary_preferences.dart';
import 'package:datarunmobile/features/form_summary/application/summary_reader.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../support/records_harness.dart';
import '../../support/summary_forms.dart';

/// The level-2 key, chosen and kept apart from the level-1 key (summary
/// grouping design 6, test plan item 11). 6.1.x's kept grouping is the
/// level-1 key, read unchanged.
///
/// Every form, place and value here is invented.
void main() {
  group('the choices', () {
    test('no level 2 by default; set and removed apart from level 1', () {
      final defaults = SummaryChoices.defaults;
      expect(defaults.thenBy, isNull);

      final two = defaults.withThenBy('main.day01');
      expect(two.thenBy, 'main.day01');
      expect(two.groupBy, defaults.groupBy);
      expect(two, isNot(defaults), reason: 'the rows are built again');
      expect(two.copyWith(search: 'x').thenBy, 'main.day01',
          reason: 'any other change keeps it');
      expect(two.copyWith(groupBy: 'entryDay').thenBy, 'main.day01');
      expect(two.withThenBy(null), defaults);
    });

    group('the keys they name among a form\'s', () {
      late AppDatabase db;
      late SummarySource source;

      setUp(() async {
        await appLocator.reset();
        SharedPreferences.setMockInitialValues({});
        db =
            AppDatabase(executor: NativeDatabase.memory(), userId: 'test-user');
        await registerRecordsServices(db);
        await storeTestAssignment(db,
            assignment: 'a-north', orgUnit: 'ou-north', orgUnitName: 'North');
        final form = await storeHouseholdForm(db);
        await storeTestRecord(db,
            id: 'r1',
            formId: householdForm,
            assignment: 'a-north',
            data: householdRecord(workDay: 'day-1', households: [household()]));
        final layout = SummaryLayout.of(form);
        final facts = summaryPass(await readSummaryInput(db,
            activityId: testActivity, formId: form.id, layout: layout));
        source = SummarySource(
            layout: layout,
            facts: facts,
            labels: await readSummaryLabels(db,
                activityId: testActivity,
                formId: form.id,
                layout: layout,
                facts: facts));
      });

      tearDown(() async {
        await db.close();
        await appLocator.reset();
      });

      test('both keys when the form offers them', () {
        final keys = SummaryChoices.defaults
            .copyWith(groupBy: 'main.day01')
            .withThenBy('orgUnit')
            .keysIn(source);

        expect(keys.groupBy.id, 'main.day01');
        expect(keys.thenBy, SummaryKey.orgUnit);
      });

      test(
          'a kept key the form no longer offers is dropped: level 1 falls back '
          'to the first key, level 2 to none', () {
        final keys = SummaryChoices.defaults
            .copyWith(groupBy: 'main.gone1')
            .withThenBy('main.gone2')
            .keysIn(source);

        expect(keys.groupBy, SummaryKey.orgUnit);
        expect(keys.thenBy, isNull);
      });

      test('a level 2 that is level 1\'s key is none', () {
        final keys = SummaryChoices.defaults
            .copyWith(groupBy: 'main.day01')
            .withThenBy('main.day01')
            .keysIn(source);

        expect(keys.groupBy.id, 'main.day01');
        expect(keys.thenBy, isNull);
      });
    });
  });

  group('kept on this phone', () {
    late SharedPreferences prefs;
    const form = 'form-hh';

    Future<void> keep(Map<String, Object> stored) async {
      SharedPreferences.setMockInitialValues(stored);
      prefs = await SharedPreferences.getInstance();
    }

    test('6.1.x\'s kept grouping is level 1, with no level 2', () async {
      await keep({'form_summary.$form.groupBy': 'main.day01'});
      final kept = SummaryPreferences(prefs);

      expect(kept.groupBy(form), 'main.day01');
      expect(kept.thenBy(form), isNull);
    });

    test(
        'level 2 is kept apart: setting or removing it leaves level 1, and '
        'reset forgets both', () async {
      await keep({});
      final kept = SummaryPreferences(prefs);

      await kept.setGroupBy(form, 'orgUnit');
      await kept.setThenBy(form, 'main.day01');
      expect(SummaryPreferences(prefs).groupBy(form), 'orgUnit');
      expect(SummaryPreferences(prefs).thenBy(form), 'main.day01');
      expect(SummaryPreferences(prefs).thenBy('form-other'), isNull,
          reason: 'per form');

      await kept.setGroupBy(form, 'entryDay');
      expect(kept.thenBy(form), 'main.day01');
      await kept.setThenBy(form, null);
      expect(kept.thenBy(form), isNull);
      expect(kept.groupBy(form), 'entryDay');

      await kept.setThenBy(form, 'main.sts01');
      await kept.clear(form);
      expect(kept.groupBy(form), isNull);
      expect(kept.thenBy(form), isNull);
    });
  });
}
