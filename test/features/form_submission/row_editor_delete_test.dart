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
/// a row's error names («… أو احذف الصف»), where it is named. The table's
/// confirm asks over the editor, the one question, an edit in the row or
/// not: «إلغاء» leaves the editor open as it was, «حذف» deletes the row as
/// the record holds it, as the table's own delete does; a row just added
/// has none, back takes it away. Every code here is invented.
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

  /// Frames, the database's futures running between them, until [done]
  /// holds; not within 500 frames, the test fails, saying [what].
  Future<void> pumpUntil(
      WidgetTester tester, bool Function() done, String what) async {
    for (var frame = 0; !done(); frame++) {
      if (frame >= 500) fail('$what: not within 500 frames');
      await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 2)));
      await tester.pump(const Duration(milliseconds: 16));
    }
  }

  /// A draft receipt holding [rows], over [form] when given, in a place
  /// whose team has the form, open on the form screen at 360 dp, its rows'
  /// table in view.
  Future<void> openForm(WidgetTester tester, List<Map<String, Object?>> rows,
      {FormTemplateRepository? form}) async {
    await tester.runAsync(() async {
      receipt = await openReceipt(db, form: form, rows: rows);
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
    await pumpUntil(tester, () => find.byType(LazyTable).evaluate().isNotEmpty,
        'the rows\' table');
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
  final editor = find.byType(EditRowScreen);

  /// The row editor's box of the row's pallet.
  Finder palletBox() => find.ancestor(
      of: find.textContaining('الحقل pallet'),
      matching: find.byType(TextField));

  /// Each row the record holds now: its bale and its pallet.
  List<(Object?, Object?)> heldRows() => [
        for (final row in receipt.transactions.elements)
          (row.element('barcode').value, row.element('pallet').value),
      ];

  /// The pallet of each row of the record as stored.
  Future<List<Object?>> storedPallets(WidgetTester tester) async => [
        for (final row in await tester.runAsync(() => storedRows(db)) ?? [])
          row['pallet'],
      ];

  final bale2 = baleWith(sscc(2));

  /// A receipt of two rows, each with a pallet, row 2 open in the editor
  /// from the table, its pallet edited to p9 and not saved, then
  /// «حذف الصف»: the table's confirm.
  Future<void> deleteRowTwoEdited(WidgetTester tester) async {
    await openForm(tester, form: receiptForm(rowFields: {'pallet': 'Text'}), [
      {...receiptRow('r0', bale1, 50), 'pallet': 'p1'},
      {...receiptRow('r1', bale2, 50), 'pallet': 'p2'},
    ]);
    await tapInView(tester, editOfRow(2));
    await tester.enterText(palletBox(), 'p9');
    await tester.pumpAndSettle();
    await tester.tap(deleteRow);
    await tester.pumpAndSettle();
    expect(confirm, findsOneWidget);
    expect(find.byType(AlertDialog), findsOneWidget,
        reason: 'one question, the table\'s: it covers the edit too');
    expect(editor, findsOneWidget, reason: 'it asks over the editor');
  }

  testWidgets(
      'an edit not saved, then «حذف الصف» and «إلغاء»: the editor stays '
      'open, the edit in it, and its save keeps the edit', (tester) async {
    await deleteRowTwoEdited(tester);
    await tester.tap(find.widgetWithText(TextButton, 'إلغاء'));
    await tester.pumpAndSettle();

    expect(confirm, findsNothing);
    expect(editor, findsOneWidget);
    expect(find.descendant(of: palletBox(), matching: find.text('p9')),
        findsOneWidget);
    expect(heldRows(), [(bale1, 'p1'), (bale2, 'p9')]);

    await tester.tap(find.byTooltip(S.current.saveAndClose));
    await pumpUntil(tester, () => editor.evaluate().isEmpty,
        'the row editor saved and closed');
    await tester.pumpAndSettle();

    expect(heldRows(), [(bale1, 'p1'), (bale2, 'p9')]);
    expect(await storedPallets(tester), ['p1', 'p9']);
  });

  testWidgets(
      'an edit not saved, then «حذف الصف» and «حذف»: the row goes as the '
      'record held it, its edit not with it; the delete waits for the '
      'record\'s save, as the table\'s own does', (tester) async {
    await deleteRowTwoEdited(tester);
    await tester.tap(find.widgetWithText(ElevatedButton, 'حذف'));
    await tester.pumpAndSettle();

    expect(find.byType(AlertDialog), findsNothing,
        reason: 'nothing asked a second time');
    expect(editor, findsNothing);
    expect(heldRows(), [(bale1, 'p1')]);
    expect(find.text('p9'), findsNothing);
    expect(receipt.instance.form.dirty, isTrue,
        reason: 'the delete waits for the record\'s save');
    expect(await storedPallets(tester), ['p1', 'p2']);
  });

  testWidgets(
      'R6 in the editor of row 2, opened from the table: «حذف الصف» asks the '
      'table\'s confirm over the editor; «إلغاء» keeps the row, «حذف» takes '
      'it away and both rows clear; a row then added offers none',
      (tester) async {
    await openForm(tester, [
      receiptRow('r0', bale1, 50),
      receiptRow('r1', '(00)${sscc(1)}', 50, method: 'TYPED'),
    ]);
    expect(rowHasErrors, findsNWidgets(2));

    await tapInView(tester, editOfRow(2));
    final duplicate =
        find.text('هذا الملصق مُضاف أيضًا في الصف 1. امسح الملصق الصحيح، أو '
            'احذف الصف.');
    expect(duplicate, findsOneWidget);
    await tester.tap(deleteRow);
    await tester.pumpAndSettle();
    expect(confirm, findsOneWidget);
    expect(editor, findsOneWidget, reason: 'it asks over the editor');
    await tester.tap(find.widgetWithText(TextButton, 'إلغاء'));
    await tester.pumpAndSettle();
    expect(editor, findsOneWidget);
    expect(duplicate, findsOneWidget);
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(editor, findsNothing);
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
    expect(editor, findsOneWidget);
    expect(deleteRow, findsNothing, reason: 'a row just added goes with back');
  });
}
