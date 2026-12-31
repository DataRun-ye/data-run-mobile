import 'package:datarunmobile/app/stacked/app.router.dart';
import 'package:datarunmobile/commons/custom_widgets/lazy_table.dart';
import 'package:datarunmobile/database/app_database.dart';
import 'package:datarunmobile/database/shared/form_template_model.dart';
import 'package:datarunmobile/database/shared/submission_status.dart';
import 'package:datarunmobile/di/injection.dart';
import 'package:datarunmobile/features/data_instance/presentation/cell_widgets/edit_action_icon_cell.dart';
import 'package:datarunmobile/features/data_instance/presentation/table_screen.dart';
import 'package:datarunmobile/features/form/application/form_provider.dart';
import 'package:datarunmobile/generated/l10n.dart';
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/intl.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:stacked_services/stacked_services.dart';

import '../../support/records_harness.dart';
import '../../support/records_table.dart';
import '../../support/summary_forms.dart';

/// The records table builds only the rows and columns in view
/// ([LazyTable]): it starts at the start edge in either direction; the
/// header stays at the top and, set so, the checkboxes, the state and the
/// action at the start edge while the rest scrolls; the pager shows the
/// other pages; a tap on a row ticks it; a row is one node for a screen
/// reader, which says each column's header and value.
///
/// Every village, record and value here is invented.
void main() {
  late AppDatabase db;
  late _RecordingNavigation navigation;
  const records = 30;
  const phone = Size(360, 640);

  setUp(() async {
    await appLocator.reset();
    SharedPreferences.setMockInitialValues({});
    db = AppDatabase(executor: NativeDatabase.memory(), userId: 'test-user');
    await registerRecordsServices(db);
    navigation = _RecordingNavigation();
    appLocator.registerSingleton<NavigationService>(navigation);
  });

  tearDown(() async {
    await db.close();
    await appLocator.reset();
  });

  Future<void> settle(WidgetTester tester) async {
    for (var i = 0; i < 8; i++) {
      await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 40)));
      await tester.pump(const Duration(milliseconds: 20));
    }
  }

  /// [records] records of one village: record n of n + 100 people, made
  /// on day n; record 28 failed, the other even ones sent, the rest
  /// drafts. The newest first: record 28 is on the first page.
  Future<FormTemplateModel> store() async {
    await storeTestOptionSet(
        db, 'workDays', {'d1': 'Day one', 'd2': 'Day two'});
    await storeTestAssignment(db,
        assignment: 'a-1',
        orgUnit: 'ou-1',
        orgUnitName: 'Village one',
        orgUnitCode: '1001');
    final form = await storeHouseholdForm(db);
    await grantTestForm(db, householdForm, ['a-1']);
    for (var r = 1; r <= records; r++) {
      await storeTestRecord(db,
          id: 'r$r',
          formId: householdForm,
          assignment: 'a-1',
          state: r == 28
              ? InstanceSyncStatus.syncFailed
              : r.isEven
                  ? InstanceSyncStatus.synced
                  : InstanceSyncStatus.draft,
          createdDate: DateTime.utc(2026, 11, r, 9),
          data: householdRecord(
              workDay: r.isEven ? 'd1' : 'd2',
              households: [household(population: 100 + r, nets: 2)]));
    }
    return form;
  }

  Future<void> open(WidgetTester tester, FormTemplateModel form,
      {Locale locale = const Locale('en'), bool pinned = false}) async {
    if (pinned) {
      SharedPreferences.setMockInitialValues({'fixedActionColumns': true});
      await appLocator.unregister<SharedPreferences>();
      appLocator.registerSingleton<SharedPreferences>(
          await SharedPreferences.getInstance());
    }
    await pumpRecordsScreen(
      tester,
      TableScreen(formId: form.id, assignmentId: 'a-1'),
      locale: locale,
      screen: phone,
      overrides: [
        formTemplateProvider(formId: form.id).overrideWith((ref) async => form),
      ],
      settle: false,
    );
    await settle(tester);
  }

  /// The record of the page's [row], from the table's own cells: its edit
  /// action names it.
  String recordOf(WidgetTester tester, int row) =>
      (recordsCell(tester, row, 1) as EditActionIconCell).submissionId;

  /// The edit action of [record]'s row, where the table built it.
  Finder editOf(String record) => find.byWidgetPredicate((widget) =>
      widget is EditActionIconCell && widget.submissionId == record);

  /// The rows the table has built.
  int rowsBuilt() =>
      find.byType(EditActionIconCell, skipOffstage: false).evaluate().length;

  for (final (locale, rtl, pinned) in [
    (const Locale('ar'), true, true),
    (const Locale('en'), false, false),
  ]) {
    testWidgets(
        '${rtl ? 'right to left' : 'left to right'}: the table starts at the '
        '${rtl ? 'right' : 'left'} edge, its header stays at the top, and the '
        'checkboxes, the state and the action '
        '${pinned ? 'stay at that edge' : 'scroll'} sideways', (tester) async {
      final form = (await tester.runAsync(store))!;
      await open(tester, form, locale: locale, pinned: pinned);
      expect(tester.takeException(), isNull);
      final s = S.current;
      final table = recordsTable(tester);
      expect(table.pinnedColumnCount, pinned ? 2 : 0);

      // From the start edge: the checkboxes, then the state.
      final checkboxes = LazyTable.selectionWidth(table.horizontalMargin);
      // The action's header, after the checkboxes and the state.
      final before = checkboxes + table.columns.first.width;
      // The action column's header: its tooltip, «فتح», is also each view
      // row's, so it is found by the header's own icon.
      final header = find.ancestor(
          of: find.byIcon(Icons.edit_outlined),
          matching: find.byTooltip(s.editView));
      final status = tester.getRect(header);
      if (rtl) {
        expect(status.right, closeTo(phone.width - before, 0.5));
      } else {
        expect(status.left, closeTo(before, 0.5));
      }

      // Down: the header stays; the rows move under it.
      final first = recordOf(tester, 0);
      final firstAt = tester.getRect(editOf(first));
      await tester.drag(editOf(first), const Offset(0, -120));
      await tester.pumpAndSettle();
      expect(tester.getRect(header), status);
      expect(tester.getRect(editOf(first)).top, lessThan(firstAt.top));

      // Sideways toward the end: the pinned columns stay, a field's header
      // moves toward the start edge.
      final edit = tester.getRect(editOf(first));
      final work = tester.getRect(find.byTooltip('Work day'));
      // A jump of 150 comes to rest on the edge nearest it of the columns
      // that scroll, from the scroll's start: after the pinned ones (the
      // checkboxes' with them), or the table's start with none pinned.
      // The table sets each edge on a grid of 1/64 dp from its start.
      double onGrid(double extent) => (extent * 64).roundToDouble() / 64;
      final staying = pinned ? 1 + table.pinnedColumnCount : 0;
      var sum = 0.0;
      final ends = [
        for (final width in [
          checkboxes,
          for (final column in table.columns) column.width,
        ])
          onGrid(sum += width),
      ];
      final pinnedEdge = staying == 0 ? 0.0 : ends[staying - 1];
      final edges = [
        0.0,
        for (final end in ends.skip(staying)) end - pinnedEdge,
      ];
      final by = edges.reduce((nearest, edge) =>
          (edge - 150).abs() < (nearest - 150).abs() ? edge : nearest);
      recordsSideways(tester).jumpTo(150);
      await tester.pumpAndSettle();
      expect(recordsSideways(tester).pixels, by,
          reason: 'the edges: ${edges.take(5)}');
      final moved = tester.getRect(find.byTooltip('Work day'));
      expect(moved.left, closeTo(work.left + (rtl ? by : -by), 0.5));
      if (pinned) {
        expect(tester.getRect(editOf(first)), edit);
        expect(tester.getRect(header), status);
      } else {
        expect(tester.getRect(editOf(first)).left,
            closeTo(edit.left + (rtl ? by : -by), 0.5));
      }
      expect(tester.takeException(), isNull);
      await unmountRecordsScreen(tester);
    });
  }

  testWidgets(
      'the pager shows the next and the last page and a page of 30; the '
      'table builds only the rows in view of the page it is given',
      (tester) async {
    final form = (await tester.runAsync(store))!;
    await open(tester, form);
    final l =
        MaterialLocalizations.of(tester.element(find.byType(TableScreen)));
    List<String> page() => [
          for (var row = 0; row < recordsTable(tester).rowCount; row++)
            recordOf(tester, row),
        ];

    final first = page();
    expect(first, hasLength(10));
    expect(
        find.text(l.pageRowsInfoTitle(1, 10, records, false)), findsOneWidget);

    await tester.tap(find.byTooltip(l.nextPageTooltip));
    await settle(tester);
    expect(
        find.text(l.pageRowsInfoTitle(11, 20, records, false)), findsOneWidget);
    final second = page();
    expect(second, hasLength(10));
    expect(second.toSet().intersection(first.toSet()), isEmpty);

    await tester.tap(find.byTooltip(l.lastPageTooltip));
    await settle(tester);
    expect(
        find.text(l.pageRowsInfoTitle(21, 30, records, false)), findsOneWidget);
    final third = page();
    expect({...first, ...second, ...third}, hasLength(records));

    await tester.tap(find.byTooltip(l.rowsPerPageTitle));
    await tester.pumpAndSettle();
    await tester.tap(find.text(S.current.rowsAPage(30)).last);
    await settle(tester);
    expect(
        find.text(l.pageRowsInfoTitle(1, 30, records, false)), findsOneWidget);
    expect(page(), hasLength(records));
    expect(rowsBuilt(), lessThan(records ~/ 2));
    expect(tester.takeException(), isNull);
    await unmountRecordsScreen(tester);
  });

  testWidgets(
      'a tap on any cell of a row ticks it, and again unticks it; its box '
      'too; the header\'s box ticks the page', (tester) async {
    final form = (await tester.runAsync(store))!;
    await open(tester, form);
    final selected = find.byKey(const ValueKey('records-selected'));
    String count() => tester.widget<Text>(selected).data!;

    // The first row's population, its cell scrolled into view.
    await scrollRecordsToColumn(tester, 'Population');
    final population = recordsColumnValues(tester, 'Population').first;
    final cell = find.text('$population');
    await tester.tap(cell);
    await settle(tester);
    expect(count(), S.current.recordsSelected(1));
    expect(recordsTable(tester).selection!.isSelected(0), isTrue);
    await tester.tap(cell);
    await settle(tester);
    expect(selected, findsNothing);

    recordsSideways(tester).jumpTo(0);
    await tester.pumpAndSettle();
    final boxes = find.byType(Checkbox);
    await tester.tap(boxes.at(1));
    await settle(tester);
    expect(count(), S.current.recordsSelected(1));
    await tester.tap(boxes.first);
    await settle(tester);
    expect(count(), S.current.recordsSelected(10));
    expect(navigation.opened, isEmpty, reason: 'a tick opens nothing');
    await unmountRecordsScreen(tester);
  });

  testWidgets(
      'a row is one node for a screen reader: each column\'s header and '
      'value, an option by its label; whether it is ticked; its tap ticks '
      'it; it opens its record, and says why it was not sent', (tester) async {
    final semantics = tester.ensureSemantics();
    final form = (await tester.runAsync(store))!;
    await open(tester, form);
    final s = S.current;
    final labels = recordsRowLabels(tester);
    final failed = labels.indexWhere((label) => label.contains(s.syncFailed));
    expect(failed, isNot(-1));
    final record = recordOf(tester, failed);
    expect(record, 'r28');
    final created = DateFormat.yMMMMd()
        .add_jm()
        .format(DateTime.utc(2026, 11, 28, 9).toLocal());
    expect(
        labels[failed],
        startsWith('${s.status}: ${s.syncFailed}, Work day: Day one, '
            'Population: 128, Nets: 2, '));
    expect(labels[failed], contains('${s.created}: $created'));
    expect(find.bySemanticsLabel('Day one'), findsNothing,
        reason: 'a cell adds no node');

    // The rows in view, each one node with its label.
    final node = find.semantics.byLabel(labels[0]);
    expect(node, findsOne);
    expect(
        tester.getSemantics(find.bySemanticsLabel(labels[0])),
        isSemantics(
            label: labels[0],
            hasCheckedState: true,
            isChecked: false,
            hasTapAction: true,
            customActions: [CustomSemanticsAction(label: s.editView)]));
    tester.semantics.tap(node);
    await settle(tester);
    expect(find.text(s.recordsSelected(1)), findsOneWidget);

    final failedNode = find.semantics.byLabel(labels[failed]);
    expect(failedNode, findsOne);
    expect(
        tester.getSemantics(find.bySemanticsLabel(labels[failed])),
        isSemantics(label: labels[failed], customActions: [
          CustomSemanticsAction(label: s.editView),
          CustomSemanticsAction(label: s.syncDetails),
        ]));
    tester.semantics
        .customAction(failedNode, CustomSemanticsAction(label: s.editView));
    expect(navigation.opened, [record]);
    tester.semantics
        .customAction(failedNode, CustomSemanticsAction(label: s.syncDetails));
    await tester.pumpAndSettle();
    expect(find.byType(AlertDialog), findsOneWidget);
    expect(
        find.descendant(
            of: find.byType(AlertDialog), matching: find.text(s.syncFailed)),
        findsWidgets);
    semantics.dispose();
    await unmountRecordsScreen(tester);
  });
}

class _RecordingNavigation extends NavigationService {
  final opened = <String?>[];

  @override
  Future<T?>? navigateTo<T>(
    String routeName, {
    dynamic arguments,
    int? id,
    bool preventDuplicates = true,
    Map<String, String>? parameters,
    RouteTransitionsBuilder? transition,
  }) {
    if (routeName == Routes.formFlowBootstrapper &&
        arguments is FormFlowBootstrapperArguments) {
      opened.add(arguments.submissionId);
    }
    return Future<T?>.value();
  }
}
