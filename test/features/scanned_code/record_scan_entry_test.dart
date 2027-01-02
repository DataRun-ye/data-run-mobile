import 'dart:math' as math;

import 'package:datarunmobile/app/di/injection.dart';
import 'package:datarunmobile/commons/custom_widgets/lazy_table.dart';
import 'package:datarunmobile/commons/custom_widgets/table_heading.dart';
import 'package:datarunmobile/core/form/ui/factories/hint_provider.dart';
import 'package:datarunmobile/core/form/ui/factories/hint_provider_impl.dart';
import 'package:datarunmobile/data/form_template_repository.dart';
import 'package:datarunmobile/database/app_database.dart';
import 'package:datarunmobile/features/form_submission/application/element/form_element.dart';
import 'package:datarunmobile/features/form_submission/application/element/form_instance.dart';
import 'package:datarunmobile/features/form_submission/application/repeat_row_edit_session.dart';
import 'package:datarunmobile/features/form_submission/presentation/section/repeat_table.widget.dart';
import 'package:datarunmobile/features/scanned_code/presentation/continuous_scan_screen.dart';
import 'package:datarunmobile/generated/l10n.dart';
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/intl.dart';

import '../../support/app_theme.dart';
import '../../support/real_fonts.dart';
import 'support/fake_scanner_platform.dart';
import 'support/receipt_form.dart';
import 'support/whole_numbers.dart';

/// The record's way into the continuous scan (scan-flow design 2.2): the
/// repeat's «مسح الباركود», and the totals line above its table once rows
/// are there (S11), against the count the record expects. Every code here
/// is invented.
void main() {
  setUpAll(() async {
    Intl.defaultLocale = 'ar';
    await S.load(const Locale('ar'));
    await loadRealFonts();
  });
  tearDownAll(() => Intl.defaultLocale = null);
  final platform = useFakeScanner();

  late AppDatabase db;
  late Receipt receipt;

  setUp(() async {
    await appLocator.reset();
    db = AppDatabase(executor: NativeDatabase.memory(), userId: 'scan-entry');
    appLocator
      ..registerSingleton<AppDatabase>(db)
      ..registerSingleton<HintProvider>(const HintProviderImpl());
  });

  tearDown(() async {
    if (appLocator.isRegistered<FormInstance>()) {
      appLocator<FormInstance>().dispose();
    }
    await db.close();
    await appLocator.reset();
  });

  String ltr(Object text) => '\u2066$text\u2069';

  Future<void> settle(WidgetTester tester) async {
    for (var i = 0; i < 4; i++) {
      await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 20)));
      await tester.pump();
    }
  }

  Future<void> pumpRecord(
    WidgetTester tester, {
    List<Map<String, Object?>> rows = const [],
    int? expected,
    FormTemplateRepository? form,
    double textScale = 1,
    bool realFonts = false,
    Locale locale = const Locale('ar'),
    double width = 360,
    bool readOnly = false,
  }) async {
    tester.view.devicePixelRatio = 3;
    tester.view.physicalSize = Size(width, 640) * 3;
    addTearDown(tester.view.reset);
    if (locale.languageCode != 'ar') {
      Intl.defaultLocale = locale.languageCode;
      await S.load(locale);
      addTearDown(() async {
        Intl.defaultLocale = 'ar';
        await S.load(const Locale('ar'));
      });
    }
    receipt = (await tester.runAsync(
        () => openReceipt(db, form: form, rows: rows, expected: expected)))!;
    // As a record the person may not edit opens.
    if (readOnly) receipt.instance.form.markAsDisabled();
    await tester.pumpWidget(ProviderScope(
      child: MaterialApp(
        locale: locale,
        theme: realFonts ? withRealFonts(appTheme()) : appTheme(),
        localizationsDelegates: const [
          S.delegate,
          GlobalMaterialLocalizations.delegate,
          GlobalWidgetsLocalizations.delegate,
          GlobalCupertinoLocalizations.delegate,
        ],
        supportedLocales: S.delegate.supportedLocales,
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(context)
              .copyWith(textScaler: TextScaler.linear(textScale)),
          child: child!,
        ),
        home: Scaffold(
          body: SingleChildScrollView(
            child: RepeatTable(repeatInstance: receipt.transactions),
          ),
        ),
      ),
    ));
    await tester.pumpAndSettle();
  }

  final scan = find.byKey(const ValueKey('repeat-scan'));
  final totals = find.byKey(const ValueKey('repeat-scan-totals'));

  final receiptRows = [
    for (var i = 1; i <= 11; i++) receiptRow('b$i', baleWith(sscc(i)), 50),
    receiptRow('b12', baleWith(sscc(12)), 46),
    for (var i = 1; i <= 7; i++) receiptRow('n$i', netWith('03256${i}AD7'), 1),
  ];

  testWidgets(
      'a repeat set for scanning offers «مسح الباركود», and its totals '
      'above the table: the rows of each level, the total of the expected, '
      'and what is short', (tester) async {
    await pumpRecord(tester, rows: receiptRows, expected: 607);

    expect(find.widgetWithText(FilledButton, 'مسح الباركود'), findsOneWidget);
    expect(
        find.descendant(of: scan, matching: find.byIcon(Icons.qr_code_scanner)),
        findsOneWidget);
    expect(
        find.text('بندل: ${ltr(12)} · ناموسية: ${ltr(7)} · الإجمالي: '
            '${ltr(603)} من\u00A0${ltr(607)} · ينقص\u00A0${ltr(4)}'),
        findsOneWidget);
    expect(tester.getRect(totals).bottom,
        lessThanOrEqualTo(tester.getRect(find.text('#')).top));

    final expectedField =
        (receipt.instance.formSection.element('main') as Section)
            .element('expected_nets') as FieldInstance<int>;
    expectedField.updateValue(600);
    await tester.pumpAndSettle();
    expect(
        find.text('بندل: ${ltr(12)} · ناموسية: ${ltr(7)} · الإجمالي: '
            '${ltr(603)} من\u00A0${ltr(600)} · يزيد\u00A0${ltr(3)}'),
        findsOneWidget);
    expectedField.updateValue(null);
    await tester.pumpAndSettle();
    expect(
        find.text('بندل: ${ltr(12)} · ناموسية: ${ltr(7)} · الإجمالي: '
            '${ltr(603)}'),
        findsOneWidget,
        reason: 'no expected count: the totals alone');
  });

  for (final locale in const [Locale('ar'), Locale('en')]) {
    for (final scale in [1.0, 1.3, 2.0]) {
      for (final (total, expected) in const [(1301, 607), (12345, 20000)]) {
        testWidgets(
            'in ${locale.languageCode} at text $scale on a 360 dp phone, the '
            'totals line of $total of $expected parts no number',
            (tester) async {
          // 26 bales of 50 and a net; or 12 bales of 1000, one of 300 and
          // 45 nets.
          final bales = total == 1301
              ? [for (var i = 1; i <= 26; i++) 50]
              : [for (var i = 1; i <= 12; i++) 1000, 300];
          final nets = total == 1301 ? 1 : 45;
          await pumpRecord(tester,
              textScale: scale,
              realFonts: true,
              locale: locale,
              expected: expected,
              rows: [
                for (final (index, count) in bales.indexed)
                  receiptRow('b$index', baleWith(sscc(index + 1), count: count),
                      count),
                for (var i = 1; i <= nets; i++)
                  receiptRow('n$i',
                      netWith('032561AD${i.toString().padLeft(2, '0')}'), 1),
              ]);

          final line = tester.renderObject<RenderParagraph>(
              find.descendant(of: totals, matching: find.byType(RichText)));
          final words = line.text.toPlainText();
          expect(words, contains('$total'));
          expect(partedIn(line), isEmpty, reason: '«$words»');
          expect(tester.takeException(), isNull);
        });
      }
    }
  }

  testWidgets(
      '«مسح الباركود» opens the scan screen; back on the record, its table '
      'holds the rows scanned, and the totals line counts them',
      (tester) async {
    await pumpRecord(tester, expected: 100);
    expect(totals, findsNothing, reason: 'no rows yet');

    await tester.tap(scan);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    await settleCamera(tester);
    expect(find.byType(ContinuousScanScreen), findsOneWidget);
    platform().frame(
        [']C100${sscc(1)}', ']C102069733253918771125120010YE522545\x1D3750']);
    await tester.pump();
    await tester.pump();
    await tester.tap(find.widgetWithText(FilledButton, 'إنهاء'));
    await tester.pump();
    await settle(tester);
    await tester.pumpAndSettle();

    expect(find.byType(ContinuousScanScreen), findsNothing);
    expect(receipt.transactions.elements, hasLength(1));
    expect(
        find.text('بندل: ${ltr(1)} · ناموسية: ${ltr(0)} · الإجمالي: '
            '${ltr(50)} من\u00A0${ltr(100)} · ينقص\u00A0${ltr(50)}'),
        findsOneWidget);
  });

  testWidgets(
      'between two scans the table changes the rows: the scan screen lists '
      'them as the table left them, a row deleted, added, or rebuilt by a '
      'discarded edit, and acts on them', (tester) async {
    // In the app's fonts: the room kept under the band for an accept, and
    // so the rows in view, is measured in them.
    await pumpRecord(tester, realFonts: true, rows: [
      for (var i = 1; i <= 3; i++) receiptRow('b$i', baleWith(sscc(i)), 50),
    ]);
    final transactions = receipt.transactions;
    String head(int i) => 'بندل ${ltr('…\u2060${sscc(i).substring(14)}')}';

    Future<void> openScan() async {
      await tester.tap(scan);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));
      await settleCamera(tester);
      expect(find.byType(ContinuousScanScreen), findsOneWidget);
    }

    Future<void> finish() async {
      await tester.tap(find.widgetWithText(FilledButton, 'إنهاء'));
      await tester.pump();
      await settle(tester);
      await tester.pumpAndSettle();
      expect(find.byType(ContinuousScanScreen), findsNothing);
    }

    /// The list's rows, top first: each one's number and headline.
    List<(String, String)> listed() => [
          for (final tile in find
              .descendant(
                  of: find.byType(CustomScrollView),
                  matching: find.byType(InkWell))
              .evaluate())
            switch ([
              for (final text in find
                  .descendant(
                      of: find.byWidget(tile.widget),
                      matching: find.byType(Text))
                  .evaluate())
                switch (text.widget as Text) {
                  Text(:final data?) => data,
                  final Text text => text.textSpan?.toPlainText() ?? '',
                },
            ]) {
              [final number, final headline, ...] => (number, headline),
              final texts => ('?', '$texts'),
            },
        ];

    // A first scan session: the screen's rows as the record held them.
    await openScan();
    expect(listed(), [('3', head(3)), ('2', head(2)), ('1', head(1))]);
    await finish();

    // The table's delete of row 2, confirmed, calls this.
    receipt.instance
        .removeRepeatedItems([transactions.elements[1]], transactions);
    await tester.pumpAndSettle();
    await openScan();
    expect(listed(), [('2', head(3)), ('1', head(1))]);
    await finish();

    // The table's «إضافة صف» adds a row so.
    receipt.instance.appendRow(transactions,
        values: {'barcode-field': baleWith(sscc(4)), 'count-field': 50});
    await tester.pumpAndSettle();
    await openScan();
    expect(listed(), [('3', head(4)), ('2', head(3)), ('1', head(1))]);
    await finish();

    // The row editor, its edit discarded, rebuilds row 1.
    final first = transactions.elements.first;
    receipt.instance.materializeRepeatItem(first);
    final edit = RepeatRowEditSession(
        formInstance: receipt.instance,
        parent: transactions,
        item: first,
        isNew: false);
    (first.element('count') as FieldInstance<int>).updateValue(12);
    edit.discard();
    expect(identical(transactions.elements.first, first), isFalse);
    await tester.pumpAndSettle();
    await openScan();
    expect(listed(), [('3', head(4)), ('2', head(3)), ('1', head(1))]);
    final rowOne =
        find.ancestor(of: find.text(head(1)), matching: find.byType(InkWell));
    await tester.ensureVisible(rowOne);
    await tester.pumpAndSettle();
    await tester.tap(rowOne);
    await tester.pumpAndSettle();
    await tester.tap(find.text('حذف الصف'));
    await tester.pumpAndSettle();
    await settle(tester);
    expect(tester.takeException(), isNull);
    expect(listed(), [('2', head(4)), ('1', head(3))]);
    expect(transactions.elements, hasLength(2));
    await finish();
  });

  // The code column, the checkbox with it, stays at the table's start
  // only while each column that scrolls beside it fits there whole: on a
  // 360 dp phone at text 2.0, and at 1.3 in Arabic (its entry column, 141
  // dp, beside a 121 dp window), a column could never be read whole, and
  // the whole table scrolls instead. The widths are printed.
  for (final locale in const [Locale('ar'), Locale('en')]) {
    for (final (width, scale, pinnedIn) in const [
      (360.0, 1.0, {'ar': true, 'en': true}),
      (360.0, 1.3, {'ar': false, 'en': true}),
      (360.0, 2.0, {'ar': false, 'en': false}),
      (600.0, 2.0, {'ar': true, 'en': true}),
    ]) {
      final pinned = pinnedIn[locale.languageCode]!;
      final outcome = pinned
          ? 'it stays at the table\'s start while the other columns scroll '
              'beside it, each fitting there whole'
          : 'it scrolls with the others, one of which would not fit whole '
              'beside it';
      testWidgets(
          'in ${locale.languageCode} at text $scale on a ${width.round()} dp '
          'screen the code column is the table\'s first, each headline whole '
          'and in view, the level word and the tail; $outcome', (tester) async {
        await pumpRecord(tester,
            textScale: scale,
            realFonts: true,
            locale: locale,
            width: width,
            rows: [
              receiptRow('n1', netWith('032561AD7'), 1),
              for (var i = 1; i <= 6; i++)
                receiptRow('b$i', baleWith(sscc(i)), 50),
            ]);
        final s = S.current;
        final table = find.byType(LazyTable);
        final screen = Offset.zero & Size(width, 640);
        final heading = locale.languageCode == 'ar' ? 'الباركود' : 'Barcode';
        final count = locale.languageCode == 'ar' ? 'العدد' : 'Count';
        final lazyTable = tester.widget<LazyTable>(table);
        final columns = lazyTable.columns;
        expect([
          for (final column in columns) (column.label as TableHeaderLabel).label
        ], [
          heading,
          s.edit,
          s.delete,
          '#',
          count,
          isNotNull
        ], reason: 'the code column first');

        // The code column and the checkbox, as laid out, and the window
        // the other columns would scroll in beside them.
        final codeAndCheckbox =
            LazyTable.selectionWidth(16) + columns.first.width;
        final tableWidth = tester.getSize(table).width;
        final window = tableWidth - codeAndCheckbox;
        final widest = columns
            .skip(1)
            .fold<double>(0, (most, column) => math.max(most, column.width));
        // ignore: avoid_print
        print('${locale.languageCode} x$scale ${width.round()} dp: the code '
            'column and the checkbox ${codeAndCheckbox.toStringAsFixed(1)} '
            'dp of the table\'s ${tableWidth.toStringAsFixed(1)} '
            '(${(100 * codeAndCheckbox / tableWidth).round()} %), the window '
            '${window.toStringAsFixed(1)} dp, the widest other column '
            '${widest.toStringAsFixed(1)} dp');
        expect(window >= widest, pinned,
            reason: 'the widest other column, whole in the window');
        expect(lazyTable.pinnedColumnCount, pinned ? 1 : 0);
        expect(lazyTable.pinnedColumnsColor, pinned ? isNotNull : isNull);
        expect(lazyTable.cornerColor, pinned ? isNotNull : isNull);

        final cells = find.descendant(
            of: table, matching: find.textContaining('\u2066…'));
        expect(cells, findsNWidgets(5), reason: 'the first page\'s rows');
        Map<String, Rect> headlines() => {
              for (final cell in cells.evaluate())
                (cell.widget as Text).data!:
                    tester.getRect(find.byWidget(cell.widget)),
            };
        void whole(String when) {
          for (final cell in cells.evaluate()) {
            final paragraph = tester.renderObject<RenderParagraph>(
                find.descendant(
                    of: find.byWidget(cell.widget),
                    matching: find.byType(RichText)));
            final rect = tester.getRect(find.byWidget(cell.widget));
            final words = paragraph.text.toPlainText();
            expect(paragraph.didExceedMaxLines, isFalse,
                reason: '$when: $words is cut in ${paragraph.size.width}');
            expect(
                screen.contains(rect.topLeft) &&
                    screen.contains(rect.bottomRight - const Offset(1, 1)),
                isTrue,
                reason: '$when: $words at $rect, off the screen');
          }
        }

        whole('as the table opens');
        final before = headlines();
        Finder header(String text) =>
            find.descendant(of: table, matching: find.text(text));
        final editAt = tester.getRect(header(s.edit));
        final sideways = tester.state<ScrollableState>(find
            .descendant(
                of: table,
                matching: find.byWidgetPredicate((widget) =>
                    widget is Scrollable &&
                    axisDirectionToAxis(widget.axisDirection) ==
                        Axis.horizontal))
            .first);
        expect(sideways.position.maxScrollExtent, greaterThan(0),
            reason: 'the other columns scroll');
        sideways.position.jumpTo(sideways.position.maxScrollExtent);
        await tester.pumpAndSettle();

        if (pinned) {
          whole('scrolled to the table\'s end');
          expect(headlines(), before, reason: 'the code column stays');
        } else {
          expect(headlines(), isNot(before),
              reason: 'the code column scrolled with the others');
        }
        expect(
            header(s.edit).evaluate().isEmpty ||
                tester.getRect(header(s.edit)) != editAt,
            isTrue,
            reason: 'the edit column scrolled');
        final last = (columns.last.label as TableHeaderLabel).label;
        expect(header(last), findsOneWidget,
            reason: 'the last column scrolled into view');
        expect(screen.overlaps(tester.getRect(header(last))), isTrue);
        expect(tester.takeException(), isNull);
      });
    }
  }

  testWidgets(
      'with 500 rows, the table rebuilds without gathering its code column '
      'again: ten ticks of a row\'s box in well under the time one '
      'gathering a build took', (tester) async {
    await pumpRecord(tester, rows: [
      for (var i = 1; i <= 500; i++) receiptRow('b$i', baleWith(sscc(i)), 50),
    ]);
    final box = find
        .descendant(
            of: find.byType(RepeatTable), matching: find.byType(Checkbox))
        .at(1);

    final watch = Stopwatch()..start();
    for (var i = 0; i < 10; i++) {
      await tester.tap(box);
      await tester.pump();
    }
    watch.stop();

    // ignore: avoid_print
    print('ten ticks with 500 rows: ${watch.elapsedMilliseconds} ms');
    expect(watch.elapsedMilliseconds, lessThan(3000),
        reason: 'a build that gathers the column costs 1.5 s at 500 rows');
    expect(tester.takeException(), isNull);
  });

  testWidgets(
      'a code a rule changes, not through the row\'s editor, is measured '
      'again at the table\'s next build: the code column widens to its '
      'words, whole', (tester) async {
    await pumpRecord(tester, realFonts: true, rows: [
      for (var i = 1; i <= 3; i++) receiptRow('b$i', baleWith(sscc(i)), 50),
    ]);
    final table = find.byType(LazyTable);
    double codeColumn() => tester.widget<LazyTable>(table).columns.first.width;
    final before = codeColumn();
    Finder cellOf(String tail) => find.descendant(
        of: table, matching: find.textContaining('…\u2060$tail'));
    expect(cellOf('61AD7'), findsNothing);

    // As a rule gives it: to the row's field, the table not told.
    (receipt.transactions.elements[1].element('barcode')
            as FieldInstance<dynamic>)
        .updateValue(netWith('032561AD7'));
    // The table's next build: a row ticked.
    await tester.tap(find
        .descendant(
            of: find.byType(RepeatTable), matching: find.byType(Checkbox))
        .at(1));
    await tester.pumpAndSettle();

    final net = cellOf('61AD7');
    expect(net, findsOneWidget, reason: 'the row shows its new code');
    expect(codeColumn(), greaterThan(before));
    final paragraph = tester.renderObject<RenderParagraph>(
        find.descendant(of: net, matching: find.byType(RichText)));
    expect(paragraph.didExceedMaxLines, isFalse,
        reason: '${paragraph.text.toPlainText()} is cut in '
            '${paragraph.size.width}');
    expect(tester.takeException(), isNull);
  });

  // Where every row needs a code, the scan screen adds every row the
  // record can hold: the table offers no second way, which people would
  // take for the way to add a row. A row's «تعديل» still opens the editor.
  for (final readOnly in [false, true]) {
    testWidgets(
        'a repeat whose every row needs a code offers «مسح الباركود» and no '
        '«إضافة صف»${readOnly ? ', read-only as well' : ''}', (tester) async {
      await pumpRecord(tester,
          form: receiptForm(barcodeMandatory: true),
          rows: [receiptRow('b1', baleWith(sscc(1)), 50)],
          readOnly: readOnly);

      expect(find.widgetWithText(FilledButton, 'مسح الباركود'), findsOneWidget);
      expect(tester.widget<FilledButton>(scan).onPressed,
          readOnly ? isNull : isNotNull);
      expect(find.text('إضافة صف'), findsNothing);
      expect(find.byKey(const ValueKey('repeat-add')), findsNothing);
      expect(find.byIcon(Icons.edit), readOnly ? findsNothing : findsOneWidget,
          reason: 'the row\'s «تعديل»');
      expect(tester.takeException(), isNull);
    });
  }

  for (final (what, form, scans) in [
    (
      'no scan field',
      receiptForm(barcodeMandatory: true, scanSettings: false),
      false
    ),
    ('an optional scan field', receiptForm(), true),
  ]) {
    testWidgets('a repeat with $what keeps «إضافة صف»', (tester) async {
      await pumpRecord(tester, form: form);

      expect(find.widgetWithText(ElevatedButton, 'إضافة صف'), findsOneWidget);
      expect(find.widgetWithText(FilledButton, 'مسح الباركود'),
          scans ? findsOneWidget : findsNothing);
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('a repeat whose scan settings the form gets wrong offers no scan',
      (tester) async {
    await pumpRecord(tester, form: receiptForm(countFill: 'no_such_field'));
    expect(scan, findsNothing);
    expect(find.byKey(const ValueKey('repeat-add')), findsOneWidget);
  });
}
