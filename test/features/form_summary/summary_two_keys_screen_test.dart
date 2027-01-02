import 'package:datarunmobile/commons/custom_widgets/choice_sheet.dart';
import 'package:datarunmobile/commons/custom_widgets/table_pager.dart';
import 'package:datarunmobile/database/app_database.dart';
import 'package:datarunmobile/database/shared/form_template_model.dart';
import 'package:datarunmobile/di/injection.dart';
import 'package:datarunmobile/features/form/application/form_provider.dart';
import 'package:datarunmobile/features/form_summary/application/form_summary.dart';
import 'package:datarunmobile/features/form_summary/presentation/form_summary_screen.dart';
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../support/movement_forms.dart';
import '../../support/records_harness.dart';
import '../../support/summary_controls.dart';
import '../../support/summary_table.dart';

/// The summary grouped by two keys (summary grouping design 3.2, 4.2 G2,
/// G10, 9; test plan items 8 and 13): each level-1 group a header line,
/// tinted and in the semibold weight, its subtotals computed from its
/// records, above its level-2 lines, indented 16 dp; a sort orders the
/// level-1 groups only; a page holds whole groups.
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

  Future<void> storeStores(int count) async {
    await storeMovementOptions(db);
    for (var store = 1; store <= count; store++) {
      await storeTestAssignment(db,
          assignment: 'a-$store',
          orgUnit: 'ou-$store',
          orgUnitName: 'Store $store',
          orgUnitCode: store.toString().padLeft(2, '0'));
    }
  }

  /// Three stores: the first moves 10 and 5 on day 1 and 7 on day 2, the
  /// second 3 on day 1, the third 20 on day 2.
  Future<FormTemplateModel> storeThree() async {
    await storeStores(3);
    final form = await storeMovementForm(db);
    for (final (id, store, day, quantity) in [
      ('q11', 1, 'd1', 10),
      ('q12', 1, 'd1', 5),
      ('q13', 1, 'd2', 7),
      ('q21', 2, 'd1', 3),
      ('q31', 3, 'd2', 20),
    ]) {
      await storeMovement(db, id,
          assignment: 'a-$store', day: day, kind: 'IN', quantity: quantity);
    }
    return form;
  }

  Future<void> open(WidgetTester tester, FormTemplateModel form,
      {Map<String, Object> kept = const {},
      Locale locale = const Locale('en')}) async {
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
      overrides: [
        formTemplateProvider(formId: form.id).overrideWith((ref) async => form),
      ],
      settle: false,
    );
    await settle(tester);
  }

  int columnOf(WidgetTester tester, String label) =>
      summaryColumnOf(tester, label);

  Text textOf(Widget cell) => switch (cell) {
        Tooltip(:final child?) => textOf(child),
        Center(:final child?) => textOf(child),
        Padding(:final child?) => textOf(child),
        final Text text => text,
        _ => throw StateError('no text in $cell'),
      };

  /// Each line under the totals by its label cell's key: a header line by
  /// its group, a level-2 line by its group and its own value.
  List<String> lines(WidgetTester tester) => [
        for (var row = 1; row < summaryTable(tester).rowCount; row++)
          (summaryCell(tester, row, 0).key! as ValueKey<String>)
              .value
              .replaceFirst('summary-row-', ''),
      ];

  List<String> column(WidgetTester tester, String label) => [
        for (var row = 0; row < summaryTable(tester).rowCount; row++)
          textOf(summaryCell(tester, row, columnOf(tester, label))).data!,
      ];

  testWidgets(
      'by place, then by day: each store a header line with its subtotals, '
      'tinted and semibold, above its days, indented 16 dp, in day order',
      (tester) async {
    final form = (await tester.runAsync(storeThree))!;
    await open(tester, form, kept: {'thenBy': movementDay});
    expect(tester.takeException(), isNull);

    expect(lines(tester), [
      'ou-1',
      'ou-1/d1',
      'ou-1/d2',
      'ou-2',
      'ou-2/d1',
      'ou-3',
      'ou-3/d2',
    ]);
    expect(column(tester, 'Quantity'),
        ['45', '22', '15', '7', '3', '3', '20', '20']);
    expect(column(tester, 'Records'), ['5', '3', '2', '1', '1', '1', '1', '1']);

    final table = summaryTable(tester);
    final theme = Theme.of(tester.element(summaryTableFinder));
    final header = table.rowDecoration!(1)! as BoxDecoration;
    expect(header.color, theme.colorScheme.surfaceContainerHigh);
    expect(table.rowDecoration!(2), isNull, reason: 'a level-2 line');
    expect(table.rowDecoration!(0), isNot(header), reason: 'the totals');
    expect(
        textOf(summaryCell(tester, 1, columnOf(tester, 'Quantity')))
            .style
            ?.fontWeight,
        FontWeight.w600);
    expect(
        textOf(summaryCell(tester, 2, columnOf(tester, 'Quantity')))
            .style
            ?.fontWeight,
        isNull);

    final indent = find.descendant(
        of: find.byKey(const ValueKey('summary-row-ou-1/d1')),
        matching: find.byType(Padding));
    expect(
        tester
            .widgetList<Padding>(indent)
            .map((padding) => padding.padding)
            .contains(const EdgeInsetsDirectional.only(start: 16)),
        isTrue);
    expect(table.columns.first.tooltip,
        '\u2068Place\u2069 / \u2068Work day\u2069');
    await unmountRecordsScreen(tester);
  });

  testWidgets(
      'every label of the label column on one line after the chevron\'s '
      'room, the totals\' too: the column is fitted to each as it leads',
      (tester) async {
    // Short labels: the totals' is the widest.
    final form = (await tester.runAsync(storeThree))!;
    await open(tester, form,
        kept: {'groupBy': movementDay, 'thenBy': SummaryKey.team.id});
    for (final key in [
      'summary-totals',
      'summary-row-${lines(tester)[0]}',
      'summary-row-${lines(tester)[1]}',
    ]) {
      final paragraphs = tester.renderObjectList<RenderParagraph>(
          find.descendant(
              of: find.byKey(ValueKey(key)), matching: find.byType(RichText)));
      final label = paragraphs.last;
      expect(label.getMaxIntrinsicWidth(double.infinity),
          lessThanOrEqualTo(label.size.width + 0.5),
          reason: '$key on one line');
    }
    await unmountRecordsScreen(tester);
  });

  testWidgets(
      'a sort orders the level-1 groups by their subtotals; the days inside '
      'a store keep their order', (tester) async {
    final form = (await tester.runAsync(storeThree))!;
    await open(tester, form, kept: {'thenBy': movementDay});

    summaryTable(tester).columns[columnOf(tester, 'Quantity')].onSort!(true);
    await tester.pump();
    summaryTable(tester).columns[columnOf(tester, 'Quantity')].onSort!(false);
    await tester.pump();
    expect(lines(tester), [
      'ou-1',
      'ou-1/d1',
      'ou-1/d2',
      'ou-3',
      'ou-3/d2',
      'ou-2',
      'ou-2/d1',
    ]);
    await unmountRecordsScreen(tester);
  });

  testWidgets(
      'a page holds whole level-1 groups: 50 stores and their days, then '
      'the last 10; the pager counts the groups', (tester) async {
    final form = (await tester.runAsync(() async {
      await storeStores(60);
      final form = await storeMovementForm(db);
      for (var store = 1; store <= 60; store++) {
        for (final day in ['d1', 'd2']) {
          await storeMovement(db, 'q$store$day',
              assignment: 'a-$store', day: day, kind: 'IN', quantity: store);
        }
      }
      return form;
    }))!;
    await open(tester, form, kept: {'thenBy': movementDay});

    final pager = tester
        .widget<TablePagerView>(find.byKey(const ValueKey('summary-pager')));
    expect((pager.first, pager.perPage, pager.total), (0, 50, 60));
    expect(summaryTable(tester).rowCount, 1 + 50 * 3);
    expect(lines(tester).last, 'ou-50/d2');
    pager.onNext();
    await tester.pump();
    expect(summaryTable(tester).rowCount, 1 + 10 * 3);
    expect(lines(tester).first, 'ou-51');
    await unmountRecordsScreen(tester);
  });

  testWidgets(
      'a kept level 2 the form no longer offers is dropped: one key, as '
      'today', (tester) async {
    final form = (await tester.runAsync(storeThree))!;
    await open(tester, form, kept: {'thenBy': 'main.gone'});

    expect(lines(tester), ['ou-1', 'ou-2', 'ou-3']);
    expect(summaryTable(tester).rowDecoration!(1), isNull);
    expect(summaryTable(tester).columns.first.tooltip, 'Place');
    await unmountRecordsScreen(tester);
  });

  testWidgets(
      'a header line\'s chevron folds its group: its lines hide, no number '
      'changes; it reads «Fold»/«Unfold» and its group, a screen reader '
      'gets it as the line\'s action; every label keeps the chevron\'s room',
      (tester) async {
    final form = (await tester.runAsync(storeThree))!;
    await open(tester, form, kept: {'thenBy': movementDay});
    final before = column(tester, 'Quantity');

    final chevron = find.descendant(
        of: find.byKey(const ValueKey('summary-row-ou-1')),
        matching: find.byType(IconButton));
    expect(chevron, findsOneWidget);
    expect(tester.widget<IconButton>(chevron).tooltip,
        'Collapse \u2068Store 1 01\u2069');
    expect(tester.getSize(chevron).width, 48);
    expect(
        find.descendant(of: chevron, matching: find.byIcon(Icons.expand_more)),
        findsOneWidget);
    await tester.tap(chevron);
    await tester.pump();
    expect(lines(tester), ['ou-1', 'ou-2', 'ou-2/d1', 'ou-3', 'ou-3/d2']);
    expect(
        column(tester, 'Quantity'), [before[0], before[1], ...before.skip(4)]);
    final folded = find.descendant(
        of: find.byKey(const ValueKey('summary-row-ou-1')),
        matching: find.byType(IconButton));
    expect(tester.widget<IconButton>(folded).tooltip,
        'Expand \u2068Store 1 01\u2069');
    expect(
        find.descendant(of: folded, matching: find.byIcon(Icons.chevron_right)),
        findsOneWidget);
    expect(Icons.chevron_right.matchTextDirection, isTrue,
        reason: 'it points toward the reading end: left in Arabic');

    // The screen reader's action on the line unfolds it.
    final actions = summaryTable(tester).rowSemanticsActions!(1);
    expect(actions.keys.map((action) => action.label),
        ['Expand \u2068Store 1 01\u2069']);
    actions.values.single();
    await tester.pump();
    expect(lines(tester), hasLength(7));
    expect(summaryTable(tester).rowSemanticsActions!(2), isEmpty,
        reason: 'a level-2 line folds nothing');

    // The totals' and the level-2 lines' labels keep the chevron's room.
    double startOf(String key) {
      final text = find.descendant(
          of: find.byKey(ValueKey(key)), matching: find.byType(RichText));
      // The label: after the chevron's icon, itself a text.
      return tester.getRect(text.last).left;
    }

    expect(startOf('summary-totals'), closeTo(startOf('summary-row-ou-1'), 1));
    expect(startOf('summary-row-ou-1/d1'),
        closeTo(startOf('summary-row-ou-1') + 16, 1));
    await unmountRecordsScreen(tester);
  });

  Finder inChoiceSheet(Finder finder) => find.descendant(
      of: find.byWidgetPredicate((widget) => widget is ChoiceSheet),
      matching: finder);

  String? kept(String formId, String name) =>
      appLocator<SharedPreferences>().getString('form_summary.$formId.$name');

  testWidgets(
      'the sheet adds a level from «Add a level» under the level-1 list: '
      'the «Then by» list holds the keys, level 1\'s disabled with «Level '
      '1»; once set it reads «Then by: {key}», kept, and its ✕ removes it',
      (tester) async {
    final form = (await tester.runAsync(storeThree))!;
    await open(tester, form);
    await openSummaryControls(tester);

    final add = find.byKey(const ValueKey('summary-add-level'));
    expect(find.descendant(of: add, matching: find.text('Add a level')),
        findsOneWidget);
    await tapInSummaryControls(tester, add);
    expect(inChoiceSheet(find.text('Then by')), findsOneWidget);
    final place = tester.widget<ListTile>(find.ancestor(
        of: inChoiceSheet(find.text('Place')),
        matching: find.byType(ListTile)));
    expect(place.enabled, isFalse);
    expect(inChoiceSheet(find.text('Level 1')), findsOneWidget);
    await tester.tap(inChoiceSheet(find.text('Work day')));
    await summaryFrames(tester);

    final level2 = find.byKey(const ValueKey('summary-then-by'));
    expect(
        find.descendant(
            of: level2, matching: find.text('Then by: \u2068Work day\u2069')),
        findsOneWidget);
    expect(add, findsNothing);
    expect(lines(tester), hasLength(7), reason: 'applied behind the sheet');
    expect(kept(form.id, 'thenBy'), movementDay);

    await tapInSummaryControls(
        tester, find.byKey(const ValueKey('summary-then-by-remove')));
    expect(level2, findsNothing);
    expect(add, findsOneWidget);
    expect(lines(tester), ['ou-1', 'ou-2', 'ou-3']);
    expect(kept(form.id, 'thenBy'), isNull);
    await closeSummaryControls(tester);
    await unmountRecordsScreen(tester);
  });

  testWidgets(
      'level 1 set to the key that holds level 2 swaps the two; set to '
      'another, level 2 stays', (tester) async {
    final form = (await tester.runAsync(storeThree))!;
    await open(tester, form, kept: {'thenBy': movementDay});
    await openSummaryControls(tester);

    await tapInSummaryControls(
        tester, find.widgetWithText(RadioListTile<String>, 'Work day'));
    expect(
        find.descendant(
            of: find.byKey(const ValueKey('summary-then-by')),
            matching: find.text('Then by: \u2068Place\u2069')),
        findsOneWidget);
    expect(lines(tester).take(3), ['d1', 'd1/ou-1', 'd1/ou-2']);
    expect((kept(form.id, 'groupBy'), kept(form.id, 'thenBy')),
        (movementDay, 'orgUnit'));

    await tapInSummaryControls(
        tester, find.widgetWithText(RadioListTile<String>, 'Entry day'));
    expect(
        find.descendant(
            of: find.byKey(const ValueKey('summary-then-by')),
            matching: find.text('Then by: \u2068Place\u2069')),
        findsOneWidget);
    await closeSummaryControls(tester);
    await unmountRecordsScreen(tester);
  });

  testWidgets(
      'off the form\'s default, the view is one chip after the filters, '
      '«تجميع: {key 1} ثم {key 2}»; its ✕ opens the form\'s default',
      (tester) async {
    final form = (await tester.runAsync(storeThree))!;
    await open(tester, form,
        kept: {'thenBy': movementDay}, locale: const Locale('ar'));

    expect(summaryChipText(tester, 'summary-chip-group'),
        'تجميع: \u2068المكان\u2069 ثم \u2068Work day\u2069');
    final line = find.byKey(const ValueKey('summary-active-line'));
    expect(find.descendant(of: line, matching: find.byType(InputChip)),
        findsOneWidget);
    await tester.tap(find.descendant(
        of: find.byKey(const ValueKey('summary-chip-group')),
        matching: find.byIcon(Icons.close)));
    await tester.pump();
    expect(find.byKey(const ValueKey('summary-chip-group')), findsNothing);
    expect(lines(tester), ['ou-1', 'ou-2', 'ou-3']);
    expect(kept(form.id, 'thenBy'), isNull);
    await unmountRecordsScreen(tester);
  });

  testWidgets(
      'a sort by a column the level 2 no longer shows, a number split by the '
      'choice it groups by, is the group sort: its arrow on the label '
      'column, which a tap turns over', (tester) async {
    final form = (await tester.runAsync(() async {
      await storeStores(3);
      final form = await storeMovementForm(db,
          quantityProperties: {'summaryBy': 'transaction'});
      // One kind a store: no subtotal adds across kinds.
      for (final (id, store, kind, quantity) in [
        ('m1', 1, 'IN', 10),
        ('m2', 2, 'IN', 30),
        ('m3', 3, 'OUT', 20),
      ]) {
        await storeMovement(db, id,
            assignment: 'a-$store', day: 'd1', kind: kind, quantity: quantity);
      }
      return form;
    }))!;
    // Grouped by the kind under each store: the quantity in one column.
    await open(tester, form, kept: {'thenBy': movementKind});
    final quantity = find.descendant(
        of: summaryTableFinder, matching: find.byTooltip('Quantity'));
    await tester.tap(quantity);
    await tester.pump();
    await tester.tap(quantity);
    await tester.pump();
    List<String> stores() => [
          for (final line in lines(tester))
            if (!line.contains('/')) line
        ];
    expect(stores(), ['ou-2', 'ou-3', 'ou-1'], reason: '30, 20, 10');

    // Level 2 removed: the quantity in a column a kind, the one sorted by
    // gone.
    await openSummaryControls(tester);
    await tapInSummaryControls(
        tester, find.byKey(const ValueKey('summary-then-by-remove')));
    await closeSummaryControls(tester);
    expect(columnOf(tester, 'Quantity'), -1);
    expect(columnOf(tester, 'Quantity: In'), isNot(-1));
    final table = summaryTable(tester);
    expect((table.sortColumnIndex, table.sortAscending), (0, true));
    expect(stores(), ['ou-1', 'ou-2', 'ou-3']);

    await tester.tap(find.descendant(
        of: summaryTableFinder, matching: find.byTooltip('Place')));
    await tester.pump();
    expect((
      summaryTable(tester).sortColumnIndex,
      summaryTable(tester).sortAscending
    ), (
      0,
      false
    ));
    expect(stores(), ['ou-3', 'ou-2', 'ou-1']);
    await unmountRecordsScreen(tester);
  });

  testWidgets(
      '«إعادة الضبط» forgets the level-2 key with every kept part: the '
      'form\'s default, one key', (tester) async {
    final form = (await tester.runAsync(storeThree))!;
    await open(tester, form,
        kept: {'groupBy': movementDay, 'thenBy': 'orgUnit'},
        locale: const Locale('ar'));
    expect(lines(tester).take(2), ['d1', 'd1/ou-1']);

    await tester.tap(find.byKey(const ValueKey('summary-reset')));
    await tester.pump();
    expect(lines(tester), ['ou-1', 'ou-2', 'ou-3']);
    expect((kept(form.id, 'groupBy'), kept(form.id, 'thenBy')), (null, null));
    expect(find.byKey(const ValueKey('summary-chip-group')), findsNothing);
    await unmountRecordsScreen(tester);
  });
}
