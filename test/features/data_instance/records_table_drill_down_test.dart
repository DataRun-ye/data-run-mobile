import 'package:datarunmobile/database/app_database.dart';
import 'package:datarunmobile/database/shared/submission_status.dart';
import 'package:datarunmobile/database/shared/submissions_filter.dart';
import 'package:datarunmobile/di/injection.dart';
import 'package:datarunmobile/features/data_instance/application/submission_table_service.dart';
import 'package:datarunmobile/features/data_instance/presentation/table_screen.dart';
import 'package:datarunmobile/features/form/application/form_provider.dart';
import 'package:datarunmobile/generated/l10n.dart';
import 'package:drift/drift.dart' show Value;
import 'package:drift/native.dart';
import 'package:fast_immutable_collections/fast_immutable_collections.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart' show RenderParagraph;
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../support/app_theme.dart';
import '../../support/place_finders.dart';
import '../../support/records_harness.dart';
import '../../support/summary_forms.dart';

/// The records table opened on given records, as a summary row opens it:
/// exactly those records, across villages, with a column naming each one's
/// village and a header naming the group.
///
/// Every form, village and value here is invented.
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

  Future<void> storeRecords() async {
    await storeTestAssignment(db,
        assignment: 'a-north',
        orgUnit: 'ou-north',
        orgUnitName: 'North',
        orgUnitCode: '0412');
    await storeTestAssignment(db,
        assignment: 'a-south',
        orgUnit: 'ou-south',
        orgUnitName: 'South',
        orgUnitCode: '0413');
    var day = 1;
    for (final (id, assignment, people) in [
      ('r1', 'a-north', 11),
      ('r2', 'a-north', 22),
      ('r3', 'a-south', 33),
      ('r4', 'a-south', 44),
    ]) {
      await storeTestRecord(db,
          id: id,
          formId: householdForm,
          assignment: assignment,
          state: InstanceSyncStatus.finalized,
          createdDate: DateTime.utc(2026, 5, day++),
          data: householdRecord(
              households: [household(population: people, nets: 1)]));
    }
  }

  test('the records query keeps only the given records', () async {
    await storeHouseholdForm(db);
    await storeRecords();

    final page = await appLocator<SubmissionTableService>().fetchByFilter(
        SubmissionsFilter(
            formId: householdForm, recordIds: ISet(const ['r1', 'r3'])),
        page: 0,
        pageSize: 10);

    expect(page.totalCount, 2);
    expect(page.items.map((item) => item.id), unorderedEquals(['r1', 'r3']));
    expect(
        page.items.map((item) => item.orgUnitLabel),
        unorderedEquals(['0412 North', '0413 South']));
  });

  testWidgets(
      'opened on records across villages, the table shows exactly them, '
      'their villages and the group\'s name', (tester) async {
    final form = (await tester.runAsync(() async {
      final form = await storeHouseholdForm(db);
      await storeRecords();
      return form;
    }))!;

    await pumpRecordsScreen(
      tester,
      TableScreen(
        formId: form.id,
        recordIds: ISet(const ['r1', 'r3']),
        title: 'Day one',
        showOrgUnit: true,
      ),
      overrides: [
        formTemplateProvider(formId: form.id).overrideWith((ref) async => form),
      ],
      settle: false,
    );
    for (var i = 0; i < 6; i++) {
      await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 40)));
      await tester.pump(const Duration(milliseconds: 20));
    }

    // The form's name over what the records are: every place, the day.
    expect(find.text('Distribution'), findsOneWidget);
    expect(find.text('${S.current.allPlaces} · \u2068Day one\u2069'), findsOneWidget);
    // The place column, named generically; each place by its name, its
    // code after it.
    expect(find.text('Place'), findsOneWidget);
    expect(findPlace('North', code: '0412'), findsOneWidget);
    expect(findPlace('South', code: '0413'), findsOneWidget);
    // Its whole on long-press, as it shows: the name, then the code.
    expect(
        tester
            .widget<Tooltip>(find.ancestor(
                of: findPlace('North', code: '0412'),
                matching: find.byType(Tooltip)))
            .message,
        'North 0412');
    expect(find.text('11'), findsOneWidget);
    expect(find.text('33'), findsOneWidget);
    expect(find.text('22'), findsNothing);
    expect(find.text('44'), findsNothing);
    expect(tester.takeException(), isNull);

    await unmountRecordsScreen(tester);
  });

  testWidgets(
      'on an assignment, the heading names its place as a place shows: its '
      'name, then its code, smaller and muted', (tester) async {
    final form = (await tester.runAsync(() async {
      final form = await storeHouseholdForm(db);
      await storeRecords();
      return form;
    }))!;
    await pumpRecordsScreen(
      tester,
      TableScreen(formId: form.id, assignmentId: 'a-north'),
      overrides: [
        formTemplateProvider(formId: form.id).overrideWith((ref) async => form),
      ],
      settle: false,
    );
    for (var i = 0; i < 6; i++) {
      await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 40)));
      await tester.pump(const Duration(milliseconds: 20));
    }

    final about = tester.renderObject<RenderParagraph>(find.descendant(
        of: find.byKey(const ValueKey('screen-subtitle')),
        matching: find.byType(RichText)));
    expect(about.text.toPlainText(), startsWith('North'));
    TextStyle? styleOf(String text) {
      TextStyle? found;
      about.text.visitChildren((span) {
        if (span is TextSpan && (span.text ?? '').contains(text)) {
          found = span.style;
        }
        return found == null;
      });
      return found;
    }

    final base = about.text.style!;
    final code = styleOf('0412');
    expect(code?.fontSize, lessThan(base.fontSize!),
        reason: 'the code smaller than the name');
    await unmountRecordsScreen(tester);
  });

  Future<void> wait(WidgetTester tester) async {
    for (var i = 0; i < 6; i++) {
      await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 40)));
      await tester.pump(const Duration(milliseconds: 20));
    }
  }

  Future<void> moveTo(WidgetTester tester, String id, String assignment) async {
    await tester.runAsync(() => (db.update(db.dataInstances)
          ..where((r) => r.id.equals(id)))
        .write(DataInstancesCompanion(assignment: Value(assignment))));
    await wait(tester);
  }

  testWidgets(
      'a place\'s row: once a record shown is in another place, the place '
      'column shows and the title no longer names the place; both come back '
      'with the record', (tester) async {
    final form = (await tester.runAsync(() async {
      final form = await storeHouseholdForm(db);
      await storeRecords();
      return form;
    }))!;
    await pumpRecordsScreen(
      tester,
      TableScreen(
        formId: form.id,
        recordIds: ISet(const ['r1', 'r2']),
        title: '0412 North',
        titlePlace: 'ou-north',
      ),
      overrides: [
        formTemplateProvider(formId: form.id).overrideWith((ref) async => form),
      ],
      settle: false,
    );
    await wait(tester);
    // The place under the form's name: its name, then its code.
    expect(find.text('Distribution'), findsOneWidget);
    expect(find.text(shownPlace('North', code: '0412')), findsOneWidget);
    expect(find.text('Place'), findsNothing);

    await moveTo(tester, 'r2', 'a-south');
    expect(find.text('Place'), findsOneWidget,
        reason: 'the records shown span places');
    expect(findPlace('South', code: '0413'), findsOneWidget);
    expect(findPlace('North', code: '0412'), findsOneWidget,
        reason: 'in the place column');
    expect(find.textContaining(shownPlace('North', code: '0412')), findsNothing,
        reason: 'not in the title');
    expect(find.text('Distribution'), findsOneWidget);
    expect(find.text(S.current.allPlaces), findsOneWidget);

    await moveTo(tester, 'r2', 'a-north');
    expect(find.text('Place'), findsNothing);
    expect(find.text(shownPlace('North', code: '0412')), findsOneWidget);
    expect(tester.takeException(), isNull);
    await unmountRecordsScreen(tester);
  });

  testWidgets(
      'at 360 dp, text 2.0, Arabic, dark: the place column comes and the '
      'title gives up the place without overflow', (tester) async {
    final form = (await tester.runAsync(() async {
      final form = await storeHouseholdForm(db);
      await storeRecords();
      return form;
    }))!;
    tester.platformDispatcher.textScaleFactorTestValue = 2.0;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    await pumpRecordsScreen(
      tester,
      TableScreen(
        formId: form.id,
        recordIds: ISet(const ['r1', 'r2']),
        title: '0412 North',
        titlePlace: 'ou-north',
      ),
      overrides: [
        formTemplateProvider(formId: form.id).overrideWith((ref) async => form),
      ],
      locale: const Locale('ar'),
      screen: const Size(360, 640),
      theme: appTheme(brightness: Brightness.dark),
      settle: false,
    );
    await wait(tester);
    await moveTo(tester, 'r2', 'a-south');
    expect(find.text(S.current.place), findsOneWidget);
    expect(find.textContaining(shownPlace('North', code: '0412')), findsNothing);
    expect(find.text(S.current.allPlaces), findsOneWidget);
    expect(tester.takeException(), isNull);
    await unmountRecordsScreen(tester);
  });

  testWidgets(
      'a title that names no place (a day) stays when the records come to span '
      'places; the place column shows', (tester) async {
    final form = (await tester.runAsync(() async {
      final form = await storeHouseholdForm(db);
      await storeRecords();
      return form;
    }))!;
    await pumpRecordsScreen(
      tester,
      TableScreen(
        formId: form.id,
        recordIds: ISet(const ['r1', 'r2']),
        title: 'Day one',
      ),
      overrides: [
        formTemplateProvider(formId: form.id).overrideWith((ref) async => form),
      ],
      settle: false,
    );
    await wait(tester);
    expect(find.text('Place'), findsNothing);
    await moveTo(tester, 'r2', 'a-south');
    expect(find.text('Place'), findsOneWidget);
    expect(find.text('Distribution'), findsOneWidget);
    expect(find.text('${S.current.allPlaces} · \u2068Day one\u2069'), findsOneWidget);
    await unmountRecordsScreen(tester);
  });

  testWidgets('a village\'s table has no village column', (tester) async {
    final form = (await tester.runAsync(() async {
      final form = await storeHouseholdForm(db);
      await storeRecords();
      return form;
    }))!;

    await pumpRecordsScreen(
      tester,
      TableScreen(formId: form.id, assignmentId: 'a-north'),
      overrides: [
        formTemplateProvider(formId: form.id).overrideWith((ref) async => form),
      ],
      settle: false,
    );
    for (var i = 0; i < 6; i++) {
      await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 40)));
      await tester.pump(const Duration(milliseconds: 20));
    }

    expect(find.text('Place'), findsNothing);
    expect(find.text('11'), findsOneWidget);
    expect(find.text('22'), findsOneWidget);
    expect(find.byType(Text), findsWidgets);

    await unmountRecordsScreen(tester);
  });
}
