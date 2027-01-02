import 'package:datarunmobile/database/app_database.dart';
import 'package:datarunmobile/database/shared/form_template_model.dart';
import 'package:datarunmobile/database/shared/submission_status.dart';
import 'package:datarunmobile/di/injection.dart';
import 'package:datarunmobile/features/form/application/form_provider.dart';
import 'package:datarunmobile/features/form_summary/presentation/form_summary_screen.dart';
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../support/app_theme.dart';
import '../../support/records_harness.dart';
import '../../support/summary_forms.dart';
import '../../support/summary_table.dart';

/// The summary's number cells carry no tooltip: each column is as wide as
/// its widest number, so a number shows whole and a tooltip only repeated
/// it. Each tooltip is an overlay portal, and with the phone's
/// accessibility on (any accessibility service, not only a screen reader)
/// every semantics update walks every portal once for each node it
/// changes; scrolling the table changes every cell's node. On the SM-T395
/// tablet a page of 50 rows held about 350 tooltips and each scroll frame
/// took up to a second in that walk (profile build, 2026-12-22).
///
/// The place column keeps its tooltip: a long name is cut after two lines,
/// and the tooltip shows it whole. A state keeps its own: it names the
/// state its icon stands for.
///
/// Every village, label and value here is invented.
void main() {
  late AppDatabase db;
  const villages = ['Hill', 'Valley', 'Shore'];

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

  Future<void> settle(WidgetTester tester) async {
    for (var i = 0; i < 8; i++) {
      await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 50)));
      await tester.pump(const Duration(milliseconds: 20));
    }
  }

  Future<FormTemplateModel> store() async {
    await storeTestTeam(db, 'team-own', code: '7');
    await storeTestOptionSet(db, 'workDays', {'d1': 'Day one'});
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
            household(population: 5, nets: 2, weight: 0.25),
          ]));
    }
    return form;
  }

  Future<void> open(WidgetTester tester, FormTemplateModel form) async {
    await pumpRecordsScreen(
      tester,
      FormSummaryScreen(activityId: testActivity, formId: form.id),
      locale: const Locale('en'),
      screen: const Size(800, 1280),
      theme: appTheme(),
      overrides: [
        formTemplateProvider(formId: form.id).overrideWith((ref) async => form),
      ],
      settle: false,
    );
    await settle(tester);
  }

  testWidgets(
      'a tooltip on each header, place and state, none on a number: the '
      'number columns add none', (tester) async {
    final form = (await tester.runAsync(store))!;
    await open(tester, form);
    expect(tester.takeException(), isNull);

    final table = summaryTable(tester);
    final columns = table.columns.length;
    expect(columns, greaterThan(4), reason: 'several number columns');
    // The table builds the columns in view: its tooltips at its start,
    // then at its end, each cell's once.
    final tooltips = <Element, String>{};
    void collect() {
      for (final element in find
          .descendant(of: summaryTableFinder, matching: find.byType(Tooltip))
          .evaluate()) {
        tooltips[element] = (element.widget as Tooltip).message!;
      }
    }

    collect();
    final sideways = table.horizontalController!.position;
    sideways.jumpTo(sideways.maxScrollExtent);
    await tester.pump();
    collect();
    final messages = tooltips.values.toList();
    expect(messages.where((message) => num.tryParse(message) != null), isEmpty,
        reason: 'no tooltip repeats a number');
    // Each header; the totals' title and each place; and the one state
    // («Sent») of the totals and of each place, whose icon it names.
    expect(messages, hasLength(columns + 2 * (1 + villages.length)));
    await unmountRecordsScreen(tester);
  });

  testWidgets(
      'a number reads once: its cell has no tooltip repeating it, and its '
      'row\'s one node for a screen reader says it once', (tester) async {
    final semantics = tester.ensureSemantics();
    final form = (await tester.runAsync(store))!;
    await open(tester, form);

    // A weight, one household's: a value column, which had a tooltip.
    final weight = find.text('0.25');
    expect(weight, findsNWidgets(villages.length));
    expect(find.ancestor(of: weight.first, matching: find.byType(Tooltip)),
        findsNothing);
    final row = find.bySemanticsLabel(RegExp('^${villages.first}, 4100, '));
    expect(row, findsOneWidget);
    final node = tester.getSemantics(row);
    expect(RegExp('0\\.25').allMatches(node.label), hasLength(1));
    expect(node.tooltip, isEmpty);
    semantics.dispose();
    await unmountRecordsScreen(tester);
  });
}
