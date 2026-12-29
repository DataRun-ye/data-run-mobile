import 'package:datarunmobile/app/di/injection.dart';
import 'package:datarunmobile/core/form/ui/factories/hint_provider.dart';
import 'package:datarunmobile/core/form/ui/factories/hint_provider_impl.dart';
import 'package:datarunmobile/data/form_template_repository.dart';
import 'package:datarunmobile/database/app_database.dart';
import 'package:datarunmobile/features/form_submission/application/element/form_element.dart';
import 'package:datarunmobile/features/form_submission/application/element/form_instance.dart';
import 'package:datarunmobile/features/form_submission/presentation/section/repeat_table.widget.dart';
import 'package:datarunmobile/features/scanned_code/presentation/continuous_scan_screen.dart';
import 'package:datarunmobile/generated/l10n.dart';
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/intl.dart';

import '../../support/app_theme.dart';
import 'support/fake_scanner_platform.dart';
import 'support/receipt_form.dart';

/// The record's way into the continuous scan (scan-flow design 2.2): the
/// repeat's «مسح الباركود», and the totals line above its table once rows
/// are there (S11), against the count the record expects. Every code here
/// is invented.
void main() {
  setUpAll(() async {
    Intl.defaultLocale = 'ar';
    await S.load(const Locale('ar'));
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
  }) async {
    tester.view.devicePixelRatio = 3;
    tester.view.physicalSize = const Size(360, 640) * 3;
    addTearDown(tester.view.reset);
    receipt = (await tester.runAsync(
        () => openReceipt(db, form: form, rows: rows, expected: expected)))!;
    await tester.pumpWidget(ProviderScope(
      child: MaterialApp(
        locale: const Locale('ar'),
        theme: appTheme(),
        localizationsDelegates: const [
          S.delegate,
          GlobalMaterialLocalizations.delegate,
          GlobalWidgetsLocalizations.delegate,
          GlobalCupertinoLocalizations.delegate,
        ],
        supportedLocales: S.delegate.supportedLocales,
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
        find.text('بندل: ${ltr(12)} · ناموسية: ${ltr(7)} · المجموع: '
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
        find.text('بندل: ${ltr(12)} · ناموسية: ${ltr(7)} · المجموع: '
            '${ltr(603)} من\u00A0${ltr(600)} · يزيد\u00A0${ltr(3)}'),
        findsOneWidget);
    expectedField.updateValue(null);
    await tester.pumpAndSettle();
    expect(
        find.text('بندل: ${ltr(12)} · ناموسية: ${ltr(7)} · المجموع: '
            '${ltr(603)}'),
        findsOneWidget,
        reason: 'no expected count: the totals alone');
  });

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
        find.text('بندل: ${ltr(1)} · ناموسية: ${ltr(0)} · المجموع: '
            '${ltr(50)} من\u00A0${ltr(100)} · ينقص\u00A0${ltr(50)}'),
        findsOneWidget);
  });

  testWidgets('a repeat whose scan settings the form gets wrong offers no scan',
      (tester) async {
    await pumpRecord(tester, form: receiptForm(countFill: 'no_such_field'));
    expect(scan, findsNothing);
    expect(find.byKey(const ValueKey('repeat-add')), findsOneWidget);
  });
}
