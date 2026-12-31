import 'package:datarunmobile/app/di/injection.dart';
import 'package:datarunmobile/commons/custom_widgets/lazy_table.dart';
import 'package:datarunmobile/core/form/ui/factories/hint_provider.dart';
import 'package:datarunmobile/core/form/ui/factories/hint_provider_impl.dart';
import 'package:datarunmobile/data/form_template_repository.dart';
import 'package:datarunmobile/database/app_database.dart';
import 'package:datarunmobile/features/form_submission/presentation/form_submission_screen.widget.dart';
import 'package:datarunmobile/features/form_submission/presentation/section/edit_row_screen.dart';
import 'package:datarunmobile/generated/l10n.dart';
import 'package:drift/drift.dart' show Value;
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../support/app_theme.dart';
import '../../support/records_harness.dart';
import '../scanned_code/support/receipt_form.dart';

/// The row editor's «حذف الصف», opened from the record's table: the remedy
/// a row's error names («… أو احذف الصف»), where it is named. The table
/// deletes the row as its own delete does, once confirmed; a row just
/// added has none, back takes it away. Every code here is invented.
void main() {
  setUpAll(() => S.load(const Locale('ar')));

  late AppDatabase db;
  late Receipt receipt;

  setUp(() async {
    await appLocator.reset();
    db = AppDatabase(executor: NativeDatabase.memory(), userId: 'row-delete');
    appLocator
      ..registerSingleton<AppDatabase>(db)
      ..registerSingleton<HintProvider>(const HintProviderImpl());
  });

  tearDown(() async {
    receipt.instance.dispose();
    await db.close();
    await appLocator.reset();
  });

  final bale1 = baleWith(sscc(1));

  /// A draft receipt holding [rows], in a place whose team has the form,
  /// open on the form screen at 360 dp, its rows' table in view.
  Future<void> openForm(
      WidgetTester tester, List<Map<String, Object?>> rows) async {
    await tester.runAsync(() async {
      receipt = await openReceipt(db, rows: rows);
      await storeTestAssignment(db, assignment: 'a-1', orgUnit: 'ou-1');
      await grantTestForm(db, 'receipt', ['a-1']);
      await (db.update(db.dataInstances)..where((r) => r.id.equals(receiptId)))
          .write(const DataInstancesCompanion(assignment: Value('a-1')));
    });
    appLocator.registerSingleton<FormTemplateRepository>(receipt.form);
    tester.view.devicePixelRatio = 3;
    tester.view.physicalSize = const Size(360, 640) * 3;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(ProviderScope(
      child: MaterialApp(
        locale: const Locale('ar'),
        theme: appTheme(),
        localizationsDelegates: const [
          S.delegate,
          GlobalMaterialLocalizations.delegate,
          GlobalCupertinoLocalizations.delegate,
          GlobalWidgetsLocalizations.delegate,
        ],
        supportedLocales: S.delegate.supportedLocales,
        home: const FormSubmissionScreen(
          submissionId: receiptId,
          formId: 'receipt',
          versionId: 'receipt-v2',
        ),
      ),
    ));
    for (var frame = 0; find.byType(LazyTable).evaluate().isEmpty; frame++) {
      if (frame >= 500) fail('the rows\' table: not within 500 frames');
      await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 2)));
      await tester.pump(const Duration(milliseconds: 16));
    }
    await tester.pumpAndSettle();
  }

  /// Scrolls [finder] into view and taps it.
  Future<void> tapInView(WidgetTester tester, Finder finder) async {
    Scrollable.ensureVisible(tester.element(finder), alignment: 0.5);
    await tester.pumpAndSettle();
    await tester.tap(finder);
    await tester.pumpAndSettle();
  }

  Finder editOfRow(int row) => find
      .descendant(of: find.byType(LazyTable), matching: find.byIcon(Icons.edit))
      .at(row - 1);
  final deleteRow = find.text('حذف الصف');
  final confirm = find.text('سيتم حذف 1 عنصر، هل أنت متأكد؟');
  final rowHasErrors = find.textContaining('يحوي أخطاء');

  testWidgets(
      'R6 in the editor of row 2, opened from the table: «حذف الصف» asks the '
      'table\'s confirm; «إلغاء» keeps the row, «حذف» takes it away and '
      'both rows clear; a row then added offers none', (tester) async {
    await openForm(tester, [
      receiptRow('r0', bale1, 50),
      receiptRow('r1', '(00)${sscc(1)}', 50, method: 'TYPED'),
    ]);
    expect(rowHasErrors, findsNWidgets(2));

    await tapInView(tester, editOfRow(2));
    expect(
        find.text('هذا الملصق مُضاف أيضًا في الصف 1. امسح الملصق الصحيح، أو '
            'احذف الصف.'),
        findsOneWidget);
    await tester.tap(deleteRow);
    await tester.pumpAndSettle();
    expect(find.byType(EditRowScreen), findsNothing);
    expect(confirm, findsOneWidget);
    await tester.tap(find.widgetWithText(TextButton, 'إلغاء'));
    await tester.pumpAndSettle();
    expect(receipt.transactions.elements, hasLength(2));
    expect(rowHasErrors, findsNWidgets(2));

    await tapInView(tester, editOfRow(2));
    await tester.tap(deleteRow);
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(ElevatedButton, 'حذف'));
    await tester.pumpAndSettle();

    expect([
      for (final row in receipt.transactions.elements)
        row.element('barcode').value,
    ], [
      bale1
    ]);
    expect(rowHasErrors, findsNothing);
    expect(receipt.instance.formSection.hasErrors, isFalse);

    await tapInView(tester, find.byKey(const ValueKey('repeat-add')));
    expect(find.byType(EditRowScreen), findsOneWidget);
    expect(deleteRow, findsNothing, reason: 'a row just added goes with back');
  });
}
