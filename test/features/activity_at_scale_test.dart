import 'package:datarunmobile/commons/custom_widgets/place_label.dart';
import 'package:datarunmobile/database/app_database.dart';
import 'package:datarunmobile/database/shared/form_template_model.dart';
import 'package:datarunmobile/database/shared/submission_status.dart';
import 'package:datarunmobile/di/injection.dart';
import 'package:datarunmobile/features/assignment/application/assignment_filter.provider.dart';
import 'package:datarunmobile/features/assignment/presentation/assignment_card_view/assignment_overview_item.dart';
import 'package:datarunmobile/features/assignment/presentation/assignment_screen.dart';
import 'package:datarunmobile/features/form/application/form_provider.dart';
import 'package:datarunmobile/features/form_summary/application/summary_labels.dart';
import 'package:datarunmobile/features/form_summary/application/summary_layout.dart';
import 'package:datarunmobile/features/form_summary/application/summary_pass.dart';
import 'package:datarunmobile/features/form_summary/application/summary_reader.dart';
import 'package:datarunmobile/features/form_summary/presentation/form_summary_screen.dart';
import 'package:datarunmobile/generated/l10n.dart';
import 'package:drift/drift.dart' hide isNull, isNotNull;
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../support/records_harness.dart';
import '../support/summary_controls.dart';
import '../support/summary_forms.dart';
import '../support/summary_table.dart';

/// The assignment list, the summary's form chooser and the form summary at
/// the size measured on a field account (2026-12-20): one activity of 1,985
/// assignments, 14,679 assignment-form rows, 9 records. Here: 2,000
/// assignments, 15,000 assignment-form rows (7 or 8 forms each), 9 records.
///
/// What is counted does not depend on the machine: the statements run, the
/// rows they return to the screen's isolate, and the table rows built. Times
/// are printed (`SCALE ...`), not asserted: on a loaded machine one stall
/// can take seconds.
///
/// Every village, team, form and value here is invented.
void main() {
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
  const assignments = 2000;
  const ownTeam = 'team-1';
  late _Counter counter;
  late AppDatabase db;

  setUp(() async {
    await appLocator.reset();
    SharedPreferences.setMockInitialValues({});
    counter = _Counter();
    db = AppDatabase(
      executor: NativeDatabase.memory().interceptWith(counter),
      userId: 'scale',
    );
    await registerRecordsServices(db);
  });

  tearDown(() async {
    await db.close();
    await appLocator.reset();
  });

  /// 2,000 villages of one team, each assignment granted the household form
  /// and six others, every other one an eighth: 15,000 grants. Nine records
  /// of the household form, in every state.
  Future<FormTemplateModel> storeActivity() async {
    await db.into(db.activities).insert(ActivitiesCompanion.insert(
        id: testActivity, name: 'Campaign'));
    await storeTestTeam(db, ownTeam, code: '1');
    final form = await storeHouseholdForm(db);
    final others = [for (var f = 1; f <= 7; f++) 'form-$f'];
    for (final other in others) {
      await storeTestForm(db, other, label: 'Form $other', sections: [
        testSection('main')
      ], fields: [
        testField('txt01', 'note', 'Text', 'main', 'Note',
            showInSummary: false),
      ]);
    }
    await db.batch((batch) {
      batch.insertAll(db.orgUnits, [
        for (var a = 0; a < assignments; a++)
          OrgUnitsCompanion.insert(
            id: 'ou-$a',
            name: 'Village $a',
            code: Value(_code(a)),
            path: 'ou-$a',
            level: 4,
          ),
      ]);
      batch.insertAll(db.assignments, [
        for (var a = 0; a < assignments; a++)
          AssignmentsCompanion.insert(
            id: _assignment(a),
            activity: testActivity,
            team: ownTeam,
            orgUnit: 'ou-$a',
            disabled: const Value(false),
          ),
      ]);
      batch.insertAll(db.assignmentForms, [
        for (var a = 0; a < assignments; a++)
          for (final grant in [
            householdForm,
            ...others.take(a.isEven ? 7 : 6),
          ])
            AssignmentFormsCompanion.insert(
              assignment: _assignment(a),
              form: grant,
              canAddSubmissions: const Value(true),
              canViewSubmissions: const Value(true),
            ),
      ]);
    });
    for (final (r, state) in _states.indexed) {
      await storeTestRecord(db,
          id: 'rec-$r',
          formId: householdForm,
          assignment: _assignment(r % 5),
          state: state,
          createdDate: DateTime.utc(2026, 12, 1 + r, 9),
          data: householdRecord(households: [
            household(population: 4 + r, nets: 2),
            household(population: 6, nets: 3),
          ]));
    }
    return form;
  }

  /// Lets the database, the isolates and the frames run until [shown]
  /// shows.
  Future<void> pumpUntil(WidgetTester tester, Finder shown) async {
    for (var frame = 0; frame < 3000; frame++) {
      if (shown.evaluate().isNotEmpty) return;
      await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 2)));
      await tester.pump(const Duration(milliseconds: 16));
    }
    fail('$shown did not show');
  }

  /// A few frames with real time between them, for streams to settle.
  Future<void> settle(WidgetTester tester, {int frames = 10}) async {
    for (var frame = 0; frame < frames; frame++) {
      await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 5)));
      await tester.pump(const Duration(milliseconds: 16));
    }
  }

  /// A village's code in each table row, the rows built: it starts a row
  /// of the place list; the summary shows it after the village's name
  /// ([PlaceLabel]).
  final villageCode = RegExp(r'^V\d{4}');
  final villageCells = find.byWidgetPredicate((widget) =>
      (widget is Text && villageCode.hasMatch(widget.data ?? '')) ||
      (widget is PlaceLabel && villageCode.hasMatch(widget.code ?? '')));

  test('the assignment list reads one row per assignment', () async {
    await storeActivity();
    final container = ProviderContainer();
    addTearDown(container.dispose);

    counter.reset();
    final watch = Stopwatch()..start();
    final list =
        await container.read(filterAssignmentsProvider(testActivity).future);
    watch.stop();
    final load = counter.take('list-load', watch);

    expect(list.length, assignments);
    expect(list.where((a) => a.formCount == 8).length, assignments / 2);
    expect(list.where((a) => a.formCount == 7).length, assignments / 2);
    expect(list.every((a) => a.availableFormCount == a.formCount), isTrue);
    // The assignments with their form counts, the managed teams' codes, the
    // teams the filter offers. No grant row is read.
    expect(load.selects, lessThanOrEqualTo(3));
    expect(load.rowsRead, lessThanOrEqualTo(assignments + 10));
  });

  test('the summary\'s form chooser reads each granted form once', () async {
    await storeActivity();
    counter.reset();
    final watch = Stopwatch()..start();
    final forms = await readActivityForms(db, activityId: testActivity);
    watch.stop();
    final chooser = counter.take('chooser', watch);

    expect(forms.length, 8);
    expect(forms.singleWhere((f) => f.formId == householdForm).records, 9);
    expect(forms.where((f) => f.formId != householdForm).map((f) => f.records),
        everyElement(0));
    // The granted forms, the records counted by form, the forms' names.
    expect(chooser.selects, 3);
    expect(chooser.rowsRead, lessThanOrEqualTo(8 + 1 + 8));
  });

  test(
      'the summary reads the form\'s places once, and on each reload only '
      'the places of the records', () async {
    final form = await storeActivity();
    final layout = SummaryLayout.of(form);
    final facts = summaryPass(await readSummaryInput(db,
        activityId: testActivity, formId: householdForm, layout: layout));

    counter.reset();
    final placesWatch = Stopwatch()..start();
    final places = await readFormPlaces(db,
        activityId: testActivity, formId: householdForm);
    placesWatch.stop();
    final once = counter.take('summary-form-places', placesWatch);

    counter.reset();
    final labelsWatch = Stopwatch()..start();
    final labels = await readSummaryLabels(db,
        activityId: testActivity,
        formId: householdForm,
        layout: layout,
        facts: facts,
        formPlaces: places);
    labelsWatch.stop();
    final reload = counter.take('summary-labels', labelsWatch);

    expect(places.length, assignments);
    expect(places['ou-7']!.orgUnitLabel, 'V0007 Village 7');
    // The add rule's one statement, one row per place.
    expect(once.selects, 1);
    expect(once.rowsRead, assignments);
    expect(labels.places.keys,
        unorderedEquals([for (var a = 0; a < 5; a++) _assignment(a)]));
    expect(labels.places[_assignment(3)]!.orgUnitLabel, 'V0003 Village 3');
    expect(reload.rowsRead, lessThan(60));
  });

  testWidgets('the assignment table builds one page of rows', (tester) async {
    await tester.runAsync(storeActivity);
    counter.reset();
    final open = Stopwatch()..start();
    await pumpRecordsScreen(
      tester,
      const AssignmentScreen(activityId: testActivity),
      screen: const Size(360, 640),
      settle: false,
    );
    await pumpUntil(tester, villageCells);
    open.stop();
    final table = counter.take('list-table', open,
        rowsBuilt: villageCells.evaluate().length);

    // One record changes: what runs again on the open list.
    await settle(tester);
    counter.reset();
    final write = Stopwatch()..start();
    await tester.runAsync(() => db.dataInstancesDao.markFinal('rec-0'));
    await settle(tester);
    write.stop();
    final afterWrite = counter.take('list-table-after-write', write);

    // One page of 20 rows, out of 2,000; every badge from one statement.
    expect(table.rowsBuilt, 20);
    expect(find.text('1–20 of 2,000'), findsOneWidget);
    expect(table.selects, lessThanOrEqualTo(4));
    expect(table.rowsRead, lessThanOrEqualTo(assignments + 20));
    expect(afterWrite.selects, 1);

    // The cards: those shown are built; their badges share the statement.
    counter.reset();
    final toCards = Stopwatch()..start();
    await tester.tap(find.byTooltip(S.current.toggleBetweenListAndCardView));
    await pumpUntil(tester, find.byType(AssignmentOverviewItem));
    await settle(tester, frames: 3);
    toCards.stop();
    final cards = counter.take('list-cards', toCards,
        rowsBuilt: find.byType(AssignmentOverviewItem).evaluate().length);
    expect(cards.rowsBuilt, lessThan(10));
    expect(cards.selects, lessThanOrEqualTo(1));
    expect(tester.takeException(), isNull);
    await tester.tap(find.byTooltip(S.current.toggleBetweenListAndCardView));
    await settle(tester, frames: 3);

    // The next page; a search starts again from the first.
    await tester.tap(find.byTooltip('Next page'));
    await settle(tester, frames: 3);
    expect(find.text('21–40 of 2,000'), findsOneWidget);
    expect(villageCells.evaluate().length, 20);
    await tester.enterText(find.byType(TextFormField), 'V1999');
    await settle(tester, frames: 5);
    expect(find.text('1–1 of 1'), findsOneWidget);
    expect(find.text('V1999-Village 1999', findRichText: true), findsOneWidget);
    expect(tester.takeException(), isNull);
    await unmountRecordsScreen(tester);
  });

  testWidgets(
      'the summary is given one page of rows and builds those in view, and '
      'nothing again on a frame that changes nothing',
      (tester) async {
    final form = (await tester.runAsync(storeActivity))!;
    counter.reset();
    final open = Stopwatch()..start();
    await pumpRecordsScreen(
      tester,
      const FormSummaryScreen(activityId: testActivity, formId: householdForm),
      screen: const Size(360, 640),
      overrides: [
        formTemplateProvider(formId: householdForm)
            .overrideWith((ref) async => form),
      ],
      settle: false,
    );
    // Five villages hold the nine records.
    final totals = find.textContaining(S.current.summaryTotal(5));
    await pumpUntil(tester, totals);
    open.stop();
    final opened = counter.take('summary-open', open,
        rowsBuilt: villageCells.evaluate().length);

    // A frame that changes nothing builds no summary again.
    counter.reset();
    final builds = summaryBuildsForTesting;
    final rebuild = Stopwatch()..start();
    tester.element(find.byType(FormSummaryScreen)).markNeedsBuild();
    await tester.pump();
    rebuild.stop();
    counter.take('summary-rebuild', rebuild,
        rowsBuilt: villageCells.evaluate().length);
    expect(summaryBuildsForTesting, builds);

    // One record changes while the summary shows.
    await settle(tester);
    counter.reset();
    final write = Stopwatch()..start();
    await tester.runAsync(() => db.dataInstancesDao.markFinal('rec-0'));
    await settle(tester, frames: 30);
    write.stop();
    final afterWrite = counter.take('summary-after-write', write,
        rowsBuilt: villageCells.evaluate().length);

    // One page of 50 villages under the totals, of which the table builds
    // those in view; the villages are read once, when the summary opens,
    // not again after a save.
    expect(summaryTable(tester).rowCount, 1 + 50);
    expect(opened.rowsBuilt, inExclusiveRange(0, 50));
    expect(find.text('1–50 of 2,000'), findsOneWidget);
    expect(opened.rowsRead, lessThanOrEqualTo(assignments + 60));
    expect(afterWrite.rowsRead, lessThan(60));
    expect(afterWrite.rowsBuilt, opened.rowsBuilt);

    // The next page, then a choice that starts again from the first.
    counter.reset();
    final nextPage = Stopwatch()..start();
    await tester.tap(find.byTooltip('Next page'));
    await tester.pump();
    nextPage.stop();
    counter.take('summary-next-page', nextPage,
        rowsBuilt: villageCells.evaluate().length);
    expect(find.text('51–100 of 2,000'), findsOneWidget);
    expect(summaryTable(tester).rowCount, 1 + 50);
    expect(villageCells.evaluate().length, opened.rowsBuilt);
    expect(totals, findsOneWidget);
    expect(summaryBuildsForTesting, builds + 1, reason: 'after the save only');
    // A record being sent spins its icon: frames, not pumpAndSettle.
    await openSummaryControls(tester);
    await toggleSummaryState(tester, InstanceSyncStatus.synced);
    await closeSummaryControls(tester);
    await settle(tester, frames: 3);
    expect(find.text('1–50 of 2,000'), findsOneWidget);
    expect(tester.takeException(), isNull);
    await unmountRecordsScreen(tester);
  });
}

/// One record in each state, and three sent.
const _states = [
  InstanceSyncStatus.draft,
  InstanceSyncStatus.draft,
  InstanceSyncStatus.finalized,
  InstanceSyncStatus.uploading,
  InstanceSyncStatus.syncFailed,
  InstanceSyncStatus.refused,
  InstanceSyncStatus.synced,
  InstanceSyncStatus.synced,
  InstanceSyncStatus.synced,
];

String _assignment(int a) => 'a-${a.toString().padLeft(4, '0')}';

String _code(int a) => 'V${a.toString().padLeft(4, '0')}';

class _Measure {
  const _Measure(this.selects, this.rowsRead, this.writes, this.rowsBuilt);

  final int selects;
  final int rowsRead;
  final int writes;
  final int rowsBuilt;
}

/// Counts the statements the app runs and the rows they return.
class _Counter extends QueryInterceptor {
  int selects = 0;
  int rowsRead = 0;
  int writes = 0;

  void reset() {
    selects = 0;
    rowsRead = 0;
    writes = 0;
  }

  _Measure take(String name, Stopwatch watch, {int rowsBuilt = 0}) {
    // ignore: avoid_print
    print('SCALE $name selects=$selects rowsRead=$rowsRead writes=$writes '
        'rowsBuilt=$rowsBuilt ms=${watch.elapsedMilliseconds}');
    return _Measure(selects, rowsRead, writes, rowsBuilt);
  }

  @override
  Future<List<Map<String, Object?>>> runSelect(
      QueryExecutor executor, String statement, List<Object?> args) async {
    selects++;
    final rows = await executor.runSelect(statement, args);
    rowsRead += rows.length;
    return rows;
  }

  @override
  Future<int> runInsert(
      QueryExecutor executor, String statement, List<Object?> args) {
    writes++;
    return executor.runInsert(statement, args);
  }

  @override
  Future<int> runUpdate(
      QueryExecutor executor, String statement, List<Object?> args) {
    writes++;
    return executor.runUpdate(statement, args);
  }

  @override
  Future<int> runDelete(
      QueryExecutor executor, String statement, List<Object?> args) {
    writes++;
    return executor.runDelete(statement, args);
  }
}
