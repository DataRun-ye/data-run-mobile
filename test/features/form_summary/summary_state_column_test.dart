import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:data_table_2/data_table_2.dart';
import 'package:datarunmobile/core/main_constants.dart';
import 'package:datarunmobile/database/app_database.dart';
import 'package:datarunmobile/database/shared/form_template_model.dart';
import 'package:datarunmobile/database/shared/submission_status.dart';
import 'package:datarunmobile/di/injection.dart';
import 'package:datarunmobile/features/form/application/form_provider.dart';
import 'package:datarunmobile/features/form_submission/presentation/widgets/status_icon.dart';
import 'package:datarunmobile/features/form_summary/presentation/form_summary_screen.dart';
import 'package:datarunmobile/generated/l10n.dart';
import 'package:datarunmobile/main.dart' show App;
import 'package:drift/drift.dart' show Value;
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../support/real_fonts.dart';
import '../../support/records_harness.dart';
import '../../support/summary_forms.dart';

/// The summary's state column and totals row: each state's count beside
/// the app's state icon, in the display order, states without records left
/// out, named on long-press; the totals row the same, painted in its own
/// shade, its text and icons legible on it. Every count lies inside its own
/// row, at the phone's text size.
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

  /// North holds one record in every state; South two sent and a draft.
  Future<FormTemplateModel> storeEveryState() async {
    await storeTestTeam(db, 'team-1', code: '1');
    await storeTestAssignment(db,
        assignment: 'a-north',
        orgUnit: 'ou-north',
        orgUnitName: 'الشمال',
        orgUnitCode: '0412');
    await storeTestAssignment(db,
        assignment: 'a-south',
        orgUnit: 'ou-south',
        orgUnitName: 'الجنوب',
        orgUnitCode: '0413');
    final form = await storeHouseholdForm(db);
    var id = 0;
    Future<void> record(String assignment, InstanceSyncStatus state) =>
        storeTestRecord(db,
            id: 'r${id++}',
            formId: householdForm,
            assignment: assignment,
            state: state,
            data: householdRecord(households: [household()]));
    for (final state in InstanceSyncStatus.values) {
      await record('a-north', state);
    }
    await record('a-south', InstanceSyncStatus.synced);
    await record('a-south', InstanceSyncStatus.synced);
    await record('a-south', InstanceSyncStatus.draft);
    return form;
  }

  Future<void> settle(WidgetTester tester) async {
    for (var i = 0; i < 8; i++) {
      await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 40)));
      await tester.pump(const Duration(milliseconds: 20));
    }
  }

  /// The states a row's state cell shows, from the start of the line (the
  /// right in Arabic), with their counts.
  List<(InstanceSyncStatus, String)> statesIn(
      WidgetTester tester, Finder row) {
    final shown = [
      for (final state in InstanceSyncStatus.values)
        if (find
            .descendant(
                of: row,
                matching: find.byKey(ValueKey('summary-state-${state.name}')))
            .evaluate()
            .isNotEmpty)
          state,
    ];
    Finder item(InstanceSyncStatus state) => find.descendant(
        of: row, matching: find.byKey(ValueKey('summary-state-${state.name}')));
    // Line by line, and right to left on a line: the first state lies
    // furthest right on the first line.
    shown.sort((a, b) {
      final at = tester.getCenter(item(a));
      final bt = tester.getCenter(item(b));
      final byLine = (at.dy - bt.dy).abs() > 4 ? at.dy.compareTo(bt.dy) : 0;
      return byLine != 0 ? byLine : bt.dx.compareTo(at.dx);
    });
    return [
      for (final state in shown)
        (
          state,
          tester
              .widget<Text>(
                  find.descendant(of: item(state), matching: find.byType(Text)))
              .data!,
        ),
    ];
  }

  /// The table cell [item] lies in, on the screen.
  Rect cellOf(WidgetTester tester, Finder item) {
    var node = tester.renderObject(item);
    while (node.parent is! RenderTable) {
      node = node.parent!;
    }
    final box = node as RenderBox;
    return MatrixUtils.transformRect(
        box.getTransformTo(null), Offset.zero & box.size);
  }

  testWidgets(
      'on a 360 dp phone in Arabic a row with every state shows each count '
      'beside its icon, in the display order, and names it on long-press',
      (tester) async {
    final form = (await tester.runAsync(storeEveryState))!;
    const phone = Size(360, 640);
    await pumpRecordsScreen(
      tester,
      FormSummaryScreen(activityId: testActivity, formId: form.id),
      locale: const Locale('ar'),
      screen: phone,
      overrides: [
        formTemplateProvider(formId: form.id).overrideWith((ref) async => form),
      ],
      settle: false,
    );
    await settle(tester);
    expect(Directionality.of(tester.element(find.byType(FormSummaryScreen))),
        TextDirection.rtl);

    // The state column is the last; bring it into view.
    for (var i = 0; i < 6; i++) {
      // On the totals row: two villages leave the table's middle empty.
      await tester.dragFrom(
          tester.getRect(find.byType(DataTable2)).topCenter +
              const Offset(0, 70),
          const Offset(300, 0));
      await tester.pump(const Duration(milliseconds: 300));
    }
    final header = find.text(S.current.status);
    expect(isOnScreen(tester, header, phone), isTrue);


    // Each state cell is a Wrap: the totals', North's and South's.
    final cells = tester
        .widgetList<Wrap>(find.ancestor(
            of: find.byKey(const ValueKey('summary-state-synced')),
            matching: find.byType(Wrap)))
        .toList();
    expect(cells.length, 3, reason: 'totals, North, South');
    final byCounts = {
      for (final cell in cells)
        statesIn(tester, find.byWidget(cell)).map((e) => e.$2).join(' '):
            statesIn(tester, find.byWidget(cell)).map((e) => e.$1).toList(),
    };
    expect(byCounts, {
      // North: one in every state, in the display order.
      '1 1 1 1 1 1': InstanceSyncStatus.displayOrder,
      // South: no zero states.
      '1 2': [InstanceSyncStatus.draft, InstanceSyncStatus.synced],
      // Totals: the same rule over both villages.
      '2 1 1 1 1 3': InstanceSyncStatus.displayOrder,
    });
    for (final cell in cells) {
      for (final (state, _) in statesIn(tester, find.byWidget(cell))) {
        final item = find.descendant(
            of: find.byWidget(cell),
            matching: find.byKey(ValueKey('summary-state-${state.name}')));
        // The app's own icon for the state, with a number beside it.
        expect(
            find.descendant(of: item, matching: find.byType(StatusIcon)),
            findsOneWidget);
        expect(isOnScreen(tester, item, phone), isTrue, reason: '$state');
      }
    }

    // A long-press names the state in Arabic.
    final uploading = find.byKey(const ValueKey('summary-state-uploading'));
    await tester.longPress(uploading.first);
    await tester.pump(const Duration(milliseconds: 500));
    expect(find.text('جارٍ الإرسال: 1'), findsOneWidget);
    await tester.pump(const Duration(seconds: 3));
    expect(tester.takeException(), isNull);
    await unmountRecordsScreen(tester);
  });

  group(
      'on a 360 dp phone in Arabic, in real fonts, every state count lies '
      'inside its own cell and on screen (B1)', () {
    setUpAll(loadRealFonts);

    /// The household form's records: North's by state in [north], South's
    /// in [south].
    Future<FormTemplateModel> storeCounts(
      Map<InstanceSyncStatus, int> north,
      Map<InstanceSyncStatus, int> south,
    ) async {
      await storeTestTeam(db, 'team-1', code: '1');
      await storeTestAssignment(db,
          assignment: 'a-north',
          orgUnit: 'ou-north',
          orgUnitName: 'الشمال',
          orgUnitCode: '0412');
      await storeTestAssignment(db,
          assignment: 'a-south',
          orgUnit: 'ou-south',
          orgUnitName: 'الجنوب',
          orgUnitCode: '0413');
      final form = await storeHouseholdForm(db);
      var id = 0;
      await db.batch((batch) => batch.insertAll(db.dataInstances, [
            for (final (assignment, counts) in [
              ('a-north', north),
              ('a-south', south),
            ])
              for (final MapEntry(key: state, value: count) in counts.entries)
                for (var i = 0; i < count; i++)
                  DataInstancesCompanion.insert(
                    id: 'r${id++}',
                    formTemplate: householdForm,
                    templateVersion: testVersionId(householdForm, 1),
                    assignment: Value(assignment),
                    createdDate: Value(DateTime.utc(2026, 5, 1)),
                    formData: Value(householdRecord(households: [household()])),
                    syncState: state,
                    isToUpdate: state == InstanceSyncStatus.synced,
                  ),
          ]));
      return form;
    }

    Map<InstanceSyncStatus, int> every(int first) => {
          for (final (index, state) in InstanceSyncStatus.displayOrder.indexed)
            state: first + index,
        };

    final dataSets =
        <String, (Map<InstanceSyncStatus, int>, Map<InstanceSyncStatus, int>)>{
      // The committed fixture: nine records, the totals' counts one digit.
      'one digit': (
        {for (final state in InstanceSyncStatus.values) state: 1},
        {InstanceSyncStatus.synced: 2, InstanceSyncStatus.draft: 1},
      ),
      'two digits': (
        every(10),
        {InstanceSyncStatus.synced: 2, InstanceSyncStatus.draft: 1},
      ),
      'three digits': (
        every(100),
        {InstanceSyncStatus.synced: 20, InstanceSyncStatus.draft: 1},
      ),
      // Six four-digit totals (6,015 records at North), and South with
      // counts of one to three digits.
      'four digits': (
        every(1000),
        {
          InstanceSyncStatus.draft: 1,
          InstanceSyncStatus.finalized: 22,
          InstanceSyncStatus.uploading: 3,
          InstanceSyncStatus.syncFailed: 4,
          InstanceSyncStatus.refused: 5,
          InstanceSyncStatus.synced: 333,
        },
      ),
    };

    for (final MapEntry(key: name, value: (north, south)) in dataSets.entries) {
      testWidgets('counts of $name, at text size 1.0 and 1.3', (tester) async {
        final form = (await tester.runAsync(() => storeCounts(north, south)))!;
        final totals = {
          for (final state in InstanceSyncStatus.values)
            if ((north[state] ?? 0) + (south[state] ?? 0) case final count
                when count > 0)
              state: count,
        };
        const phone = Size(360, 640);
        final theme =
            withRealFonts(_appTheme(ColorSeed.values[5], Brightness.light));
        addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);

        for (final scale in [1.0, 1.3]) {
          tester.platformDispatcher.textScaleFactorTestValue = scale;
          await pumpRecordsScreen(
            tester,
            FormSummaryScreen(activityId: testActivity, formId: form.id),
            locale: const Locale('ar'),
            screen: phone,
            theme: theme,
            overrides: [
              formTemplateProvider(formId: form.id)
                  .overrideWith((ref) async => form),
            ],
            settle: false,
          );
          for (var i = 0;
              i < 200 &&
                  find
                      .byKey(const ValueKey('summary-state-synced'))
                      .evaluate()
                      .isEmpty;
              i++) {
            await tester.runAsync(
                () => Future<void>.delayed(const Duration(milliseconds: 20)));
            await tester.pump(const Duration(milliseconds: 20));
          }
          await settle(tester);
          expect(
              MediaQuery.textScalerOf(
                      tester.element(find.byType(FormSummaryScreen)))
                  .scale(10),
              closeTo(10 * scale, 0.001));
          // The group column stays at the right; the states show to its left.
          final groupColumn =
              cellOf(tester, find.text(S.current.summaryTotal(2)));
          // The state column is the last, at the left; bring it into view,
          // dragging a row, and let the overscroll stretch settle.
          for (var i = 0; i < 6; i++) {
            await tester.dragFrom(groupColumn.centerLeft - const Offset(60, 0),
                const Offset(300, 0));
            await tester.pump(const Duration(milliseconds: 300));
          }
          for (var i = 0; i < 4; i++) {
            await tester.pump(const Duration(milliseconds: 500));
          }
          final reason = '$name at $scale';
          final cells = <Rect, List<(InstanceSyncStatus, String, Rect)>>{};
          for (final state in InstanceSyncStatus.values) {
            final items = find.byKey(ValueKey('summary-state-${state.name}'));
            for (var i = 0; i < items.evaluate().length; i++) {
              final item = items.at(i);
              final number =
                  find.descendant(of: item, matching: find.byType(Text));
              final count = tester.widget<Text>(number).data!;
              (cells[cellOf(tester, item)] ??= [])
                  .add((state, count, tester.getRect(item)));
              // The icon right beside its number, on its line: at its
              // right, in Arabic.
              final icon = tester.getRect(
                  find.descendant(of: item, matching: find.byType(StatusIcon)));
              final text = tester.getRect(number);
              expect((icon.center.dy - text.center.dy).abs(), lessThan(1),
                  reason: '$name at $scale, $state $count');
              expect(icon.left - text.right, inInclusiveRange(0, 4),
                  reason: '$name at $scale, $state $count');
            }
          }
          // The totals, North, South: the totals pinned at the top.
          final rows = cells.keys.toList()
            ..sort((a, b) => a.top.compareTo(b.top));
          expect(rows, hasLength(3), reason: reason);
          for (final (index, expected) in [totals, north, south].indexed) {
            final cell = rows[index];
            final shown = cells[cell]!;
            expect({
              for (final (state, count, _) in shown) state: count
            }, {
              for (final MapEntry(key: state, value: count) in expected.entries)
                state: '$count',
            },
                reason: '$reason, row $index: every state, zero states left '
                    'out');
            for (final (state, count, rect) in shown) {
              final what = '$reason, row $index, $state $count: $rect in '
                  '$cell';
              expect(cell.contains(rect.topLeft), isTrue, reason: what);
              expect(cell.contains(rect.bottomRight - const Offset(0.01, 0.01)),
                  isTrue,
                  reason: what);
              // Not under the pinned group column, and on the phone.
              expect(rect.left, greaterThanOrEqualTo(0), reason: what);
              expect(rect.right, lessThanOrEqualTo(groupColumn.left + 0.01),
                  reason: what);
              expect(rect.bottom, lessThanOrEqualTo(phone.height),
                  reason: what);
            }
          }
          final lines = {
            for (final (_, _, rect) in cells[rows.first]!) rect.top.round(),
          }.length;
          // ignore: avoid_print
          print('B1 $reason: state column ${rows.first.width} dp, rows '
              '${rows.first.height} dp, totals on $lines lines');
          expect(tester.takeException(), isNull, reason: reason);
          await unmountRecordsScreen(tester);
        }
      });
    }

    testWidgets(
        'four-digit counts at text 2.0, the column dragged to its widest: '
        'every state lies beside the pinned column, and the header and the '
        'totals take at most half the table, keyboard up too (N3)',
        (tester) async {
      final (north, south) = dataSets['four digits']!;
      final form = (await tester.runAsync(() => storeCounts(north, south)))!;
      const phone = Size(360, 640);
      tester.platformDispatcher.textScaleFactorTestValue = 2.0;
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      await pumpRecordsScreen(
        tester,
        FormSummaryScreen(activityId: testActivity, formId: form.id),
        locale: const Locale('ar'),
        screen: phone,
        theme: withRealFonts(_appTheme(ColorSeed.values[5], Brightness.light)),
        overrides: [
          formTemplateProvider(formId: form.id)
              .overrideWith((ref) async => form),
        ],
        settle: false,
      );
      for (var i = 0;
          i < 200 &&
              find
                  .byKey(const ValueKey('summary-state-synced'))
                  .evaluate()
                  .isEmpty;
          i++) {
        await tester.runAsync(
            () => Future<void>.delayed(const Duration(milliseconds: 20)));
        await tester.pump(const Duration(milliseconds: 20));
      }
      await settle(tester);
      final handle = find.byKey(const ValueKey('summary-group-resize'));
      final fitted =
          (tester.widget<DataTable2>(find.byType(DataTable2)).columns.first
                  as DataColumn2)
              .fixedWidth!;
      // Toward the middle: left in Arabic.
      await tester.drag(handle, const Offset(-400, 0));
      await tester.pump(const Duration(milliseconds: 300));

      for (final keyboard in [0.0, 260.0]) {
        tester.view.viewInsets = FakeViewPadding(bottom: keyboard * 3);
        addTearDown(tester.view.resetViewInsets);
        await tester.pump(const Duration(milliseconds: 300));
        final table = tester.widget<DataTable2>(find.byType(DataTable2));
        final widest = (table.columns.first as DataColumn2).fixedWidth!;
        final tableRect = tester.getRect(find.byType(DataTable2));
        final pinned = table.headingRowHeight! + table.dataRowHeight!;
        final reason = 'keyboard $keyboard dp: column $widest dp (fitted '
            '$fitted), header and totals $pinned dp of '
            '${tableRect.height} dp';
        // ignore: avoid_print
        print('N3 $reason');
        // Within half the table; or, where the fitted column already
        // passes it (text 2.0 with the keyboard up), no wider than fitted.
        if (pinned > tableRect.height / 2) {
          expect(widest, fitted, reason: reason);
        } else {
          expect(widest, greaterThan(fitted), reason: '$reason: it widens');
        }

        // The state column into view: every item of the rows shown lies
        // beside the pinned column, on the phone.
        final groupColumn =
            cellOf(tester, find.text(S.current.summaryTotal(2)));
        for (var i = 0; i < 6; i++) {
          await tester.dragFrom(
              Offset(groupColumn.left - 40, tableRect.top + 70),
              const Offset(300, 0));
          await tester.pump(const Duration(milliseconds: 300));
        }
        for (var i = 0; i < 4; i++) {
          await tester.pump(const Duration(milliseconds: 500));
        }
        var checked = 0;
        for (final state in InstanceSyncStatus.values) {
          final items = find.byKey(ValueKey('summary-state-${state.name}'));
          for (var i = 0; i < items.evaluate().length; i++) {
            final rect = tester.getRect(items.at(i));
            if (rect.top >= tableRect.bottom) continue;
            expect(rect.right, lessThanOrEqualTo(groupColumn.left + 0.01),
                reason: '$reason, $state at $rect');
            expect(rect.left, greaterThanOrEqualTo(0),
                reason: '$reason, $state at $rect');
            checked++;
          }
        }
        expect(checked, greaterThanOrEqualTo(6), reason: reason);
        expect(tester.takeException(), isNull, reason: reason);
      }
      tester.view.resetViewInsets();
      await unmountRecordsScreen(tester);
    });
  });

  group(
      'the totals row is painted in its own shade, apart from the rows, '
      'its text and every state icon legible on it (B2)', () {
    setUpAll(loadRealFonts);

    for (final brightness in Brightness.values) {
      testWidgets(
          'in the ${brightness.name} theme, on a 360 dp phone in '
          'Arabic', (tester) async {
        final form = (await tester.runAsync(storeEveryState))!;
        // The app's own default: the yellow seed.
        final theme = withRealFonts(_appTheme(ColorSeed.values[5], brightness));
        final shade = summaryTotalsColor(theme.colorScheme);
        const phone = Size(360, 640);
        final screen = GlobalKey();
        await pumpRecordsScreen(
          tester,
          RepaintBoundary(
            key: screen,
            child: FormSummaryScreen(activityId: testActivity, formId: form.id),
          ),
          locale: const Locale('ar'),
          screen: phone,
          theme: theme,
          overrides: [
            formTemplateProvider(formId: form.id)
                .overrideWith((ref) async => form),
          ],
          settle: false,
        );
        await settle(tester);
        final table = tester.widget<DataTable2>(find.byType(DataTable2));
        expect(table.columnSpacing, 16);
        expect(table.horizontalMargin, 12);
        expect(table.rows.first.key, const ValueKey('summary-totals'));

        // The pinned village cell of the totals; then its state cell, the
        // last, scrolled into view.
        final title = find.text(S.current.summaryTotal(2));
        final village = cellOf(tester, title);
        for (var i = 0; i < 6; i++) {
          await tester.dragFrom(
              village.centerLeft - const Offset(60, 0), const Offset(300, 0));
          await tester.pump(const Duration(milliseconds: 300));
        }
        for (var i = 0; i < 4; i++) {
          await tester.pump(const Duration(milliseconds: 500));
        }
        Finder itemsOf(InstanceSyncStatus state) =>
            find.byKey(ValueKey('summary-state-${state.name}'));
        final items = [
          for (final state in InstanceSyncStatus.displayOrder)
            for (var i = 0; i < itemsOf(state).evaluate().length; i++)
              if (cellOf(tester, itemsOf(state).at(i)).top == village.top)
                (state, itemsOf(state).at(i)),
        ];
        expect([for (final (state, _) in items) state],
            InstanceSyncStatus.displayOrder,
            reason: 'the totals row shows every state');
        final states = cellOf(tester, items.first.$2);
        // North's state cell: the only other row with a refused record.
        final refused = itemsOf(InstanceSyncStatus.refused);
        final north = [
          for (var i = 0; i < refused.evaluate().length; i++)
            cellOf(tester, refused.at(i)),
        ].singleWhere((cell) => cell.top >= states.bottom - 1);

        // What is painted, pixel by pixel.
        final boundary =
            tester.renderObject<RenderRepaintBoundary>(find.byKey(screen));
        final image = (await tester.runAsync(() => boundary.toImage()))!;
        addTearDown(image.dispose);
        final pixels = (await tester.runAsync(
            () => image.toByteData(format: ui.ImageByteFormat.rawRgba)))!;
        Color painted(Offset at) {
          final i = (at.dy.floor() * image.width + at.dx.floor()) * 4;
          return Color.fromARGB(pixels.getUint8(i + 3), pixels.getUint8(i),
              pixels.getUint8(i + 1), pixels.getUint8(i + 2));
        }

        // The margins of the row's end cells, where nothing else is drawn:
        // the pinned village cell at the right, the state cell at the left.
        final inVillage = painted(village.centerRight - const Offset(4, 0));
        final inStates = painted(states.centerLeft + const Offset(4, 0));
        final inRow = painted(north.centerLeft + const Offset(4, 0));
        for (final (where, color) in [
          ('village cell', inVillage),
          ('state cell', inStates),
        ]) {
          expect(_channels(color, shade), lessThanOrEqualTo(1.5 / 255),
              reason: '$where: $color painted, $shade expected');
        }
        expect(_distance(inRow, shade), greaterThan(0.01),
            reason: 'an ordinary row: $inRow');

        // Its text, and each state's icon and count, on what is painted.
        Color textColor(Finder text) => tester
            .renderObject<RenderParagraph>(
                find.descendant(of: text, matching: find.byType(RichText)))
            .text
            .style!
            .color!;
        expect(
            _contrast(textColor(title), inVillage), greaterThanOrEqualTo(4.5),
            reason: 'the title');
        for (final (state, item) in items) {
          final icon = tester
              .widget<Icon>(
                  find.descendant(of: item, matching: find.byType(Icon)))
              .color!;
          final count = find.descendant(of: item, matching: find.byType(Text));
          expect(_contrast(icon, inStates), greaterThanOrEqualTo(4.5),
              reason: '$state icon $icon');
          expect(
              _contrast(textColor(count), inStates), greaterThanOrEqualTo(4.5),
              reason: '$state count');
        }
        // ignore: avoid_print
        print('B2 ${brightness.name}: totals $inStates, a row $inRow, text '
            '${_contrast(textColor(title), inVillage).toStringAsFixed(1)}:1, '
            'icons ${[
          for (final (state, item) in items)
            '${state.name} ${_contrast(tester.widget<Icon>(find.descendant(of: item, matching: find.byType(Icon))).color!, inStates).toStringAsFixed(1)}:1',
        ].join(', ')}');
        expect(tester.takeException(), isNull);
        await unmountRecordsScreen(tester);
      });
    }
  });

  test(
      'the totals shade is opaque, lighter than before, apart from the '
      'header, the village column and the rows, its text and every state '
      'icon legible on it, in every theme the app offers', () {
    for (final seed in ColorSeed.values) {
      for (final brightness in Brightness.values) {
        final theme = _appTheme(seed, brightness);
        final cs = theme.colorScheme;
        final shade = summaryTotalsColor(cs);
        final reason = '${seed.name} ${brightness.name}';

        expect(shade.a, 1.0, reason: reason);
        expect(_contrast(theme.dataTableTheme.dataTextStyle!.color!, shade),
            greaterThanOrEqualTo(7),
            reason: reason);
        for (final state in InstanceSyncStatus.values) {
          final icon = statusIconColor(state, cs, background: shade);
          expect(_contrast(icon, shade), greaterThanOrEqualTo(4.5),
              reason: '$reason $state');
        }
        // What the table paints around it: the rows show the screen's
        // background, the header its tint over it.
        final rows = theme.scaffoldBackgroundColor;
        final header = Color.alphaBlend(
            theme.dataTableTheme.headingRowColor!.resolve({})!, rows);
        final corner =
            Color.alphaBlend(cs.primaryContainer.withValues(alpha: 0.7), rows);
        expect(_distance(shade, header), greaterThan(0.03), reason: reason);
        expect(_distance(shade, corner), greaterThan(0.03), reason: reason);
        expect(_distance(shade, cs.surfaceContainer), greaterThan(0.03),
            reason: reason);
        expect(_distance(shade, rows), greaterThan(0.03), reason: reason);
        if (brightness == Brightness.light) {
          final before = Color.alphaBlend(
              cs.secondaryContainer.withValues(alpha: 0.6), cs.surface);
          expect(
              shade.computeLuminance(), greaterThan(before.computeLuminance()),
              reason: reason);
        }
      }
    }
  });
}

/// The app's theme, as `main.dart` builds it for [seed] and [brightness].
ThemeData _appTheme(ColorSeed seed, Brightness brightness) =>
    const App().buildTheme(
      colorSeed: seed,
      base: brightness == Brightness.light
          ? ThemeData.light(useMaterial3: true)
          : ThemeData.dark(useMaterial3: true),
      platform: TargetPlatform.android,
      brightness: brightness,
    );

/// The largest difference of two colors in one channel, from 0 to 1.
double _channels(Color a, Color b) => [
      (a.a - b.a).abs(),
      (a.r - b.r).abs(),
      (a.g - b.g).abs(),
      (a.b - b.b).abs(),
    ].reduce(math.max);

/// The WCAG contrast ratio of two opaque colors.
double _contrast(Color a, Color b) {
  final la = a.computeLuminance();
  final lb = b.computeLuminance();
  return (math.max(la, lb) + 0.05) / (math.min(la, lb) + 0.05);
}

double _distance(Color a, Color b) =>
    (a.computeLuminance() - b.computeLuminance()).abs() +
    ((a.r - b.r).abs() + (a.g - b.g).abs() + (a.b - b.b).abs()) / 3;
