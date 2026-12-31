import 'package:datarunmobile/app/di/injection.dart';
import 'package:datarunmobile/core/form/element_template/scan_settings.dart';
import 'package:datarunmobile/data/form_template_repository.dart';
import 'package:datarunmobile/data/model/bottom_sheet_content_model.data.dart';
import 'package:datarunmobile/database/app_database.dart';
import 'package:datarunmobile/features/form_submission/application/configure_form_completion_dialog.dart';
import 'package:datarunmobile/features/form_submission/application/element/form_element.dart';
import 'package:datarunmobile/features/form_submission/application/repeat_row_edit_session.dart';
import 'package:datarunmobile/features/form_submission/presentation/widgets/form_completion_dialog.dart';
import 'package:datarunmobile/features/scanned_code/application/duplicate_code_validator.dart';
import 'package:datarunmobile/features/scanned_code/application/entered_code.dart';
import 'package:datarunmobile/features/scanned_code/application/scan_fill_targets.dart';
import 'package:datarunmobile/features/scanned_code/application/scan_fills.dart';
import 'package:datarunmobile/features/scanned_code/application/scanned_rows.dart';
import 'package:datarunmobile/generated/l10n.dart';
import 'package:drift/native.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:scanned_code/scanned_code.dart';

import 'support/itn_labels.dart';
import 'support/receipt_form.dart';

/// R6 as the record owns it (scan-flow design 2.5): a label may be in only
/// one row of a record. A row whose code another row holds has an error at
/// its scanned-code field, naming the other row, and so does that row; the
/// record cannot be made final while one remains; whatever wrote the code.
/// The rule judges a scanned-code field with scan settings, in a repeat's
/// rows. Every code here is invented.
void main() {
  setUpAll(() => S.load(const Locale('ar')));

  late AppDatabase db;

  setUp(() async {
    await appLocator.reset();
    db = AppDatabase(executor: NativeDatabase.memory(), userId: 'r6-test');
    appLocator.registerSingleton<AppDatabase>(db);
  });

  tearDown(() async {
    await db.close();
    await appLocator.reset();
  });

  final bale1 = baleWith(sscc(1));
  final bale2 = baleWith(sscc(2));
  final bale3 = baleWith(sscc(3));

  /// Bale 1 typed: its number alone, the same bale as scanned whole.
  final typed1 = '(00)${sscc(1)}';
  final net1 = netWith('032561AD01');

  /// The same net as [net1], read from a label of another batch: its
  /// identity is its product and serial.
  const net1OtherBatch =
      '(01)$itnGtin(10)YE522546(11)251200(21)032561AD01';
  final net2 = netWith('032561AD02');

  late Receipt receipt;

  Future<Receipt> open(List<Map<String, Object?>> rows,
      {FormTemplateRepository? form}) async {
    receipt = await openReceipt(db, form: form ?? receiptForm(), rows: rows);
    addTearDown(receipt.instance.dispose);
    return receipt;
  }

  /// The stored rows holding [codes], each counting 50.
  List<Map<String, Object?>> rowsOf(List<String> codes) => [
        for (final (i, code) in codes.indexed) receiptRow('r$i', code, 50),
      ];

  List<RepeatItemInstance> rows() => receipt.transactions.elements;

  FieldInstance<String> codeField(RepeatItemInstance row) =>
      row.element('barcode') as FieldInstance<String>;

  /// The other row each row's code error names, in the rows' order; null
  /// for a row without one.
  List<Object?> named() => [
        for (final row in rows())
          codeField(row).errors[DuplicateCodeValidator.errorKey],
      ];

  bool recordHasErrors() => receipt.instance.formSection.hasErrors;

  FormCompletionDialog completion() =>
      const ConfigureFormCompletionDialog()(receipt.instance.formSection);

  group('which rows hold one label', () {
    final cases = <({
      String name,
      List<String> stored,
      void Function()? then,
      List<int?> named,
    })>[
      (name: 'one row', stored: [bale1], then: null, named: [null]),
      (
        name: 'two rows, one bale: scanned whole, and typed as its (00)',
        stored: [bale1, bale2, typed1],
        then: null,
        named: [3, null, 1],
      ),
      (
        name: 'two rows, one net: its (01) and (21), from another batch',
        stored: [net1, net2, net1OtherBatch],
        then: null,
        named: [3, null, 1],
      ),
      (
        name: 'three rows, one bale: each names the first other',
        stored: [bale1, bale2, bale1, typed1],
        then: null,
        named: [3, null, 1, 1],
      ),
      (
        name: 'a code freed by a change: neither names the other',
        stored: [bale1, bale1],
        then: () => codeField(rows()[1]).updateValue(bale2),
        named: [null, null],
      ),
      (
        name: 'a code freed by a delete',
        stored: [bale1, bale2, bale1],
        then: () => receipt.instance
            .removeRepeatedItems([rows().first], receipt.transactions),
        named: [null, null],
      ),
      (
        name: 'a code taken by a change',
        stored: [bale1, bale2],
        then: () => codeField(rows()[1]).updateValue(typed1),
        named: [2, 1],
      ),
      (
        name: 'its own row scanned again: no duplicate of itself',
        stored: [typed1, bale2],
        then: () => codeField(rows().first).updateValue(bale1),
        named: [null, null],
      ),
    ];
    for (final c in cases) {
      test(c.name, () async {
        await open(rowsOf(c.stored));
        c.then?.call();

        expect(named(), c.named);
        expect(recordHasErrors(), c.named.any((row) => row != null));
      });
    }

    test(
        'a code freed by an undo: a scan\'s row added, then «تراجع» on '
        'the strip', () async {
      await open(rowsOf([bale1]));
      final scan = ScannedRows.of(receipt.instance, receipt.transactions)!;
      addTearDown(scan.dispose);
      final added = scan.add(EnteredCode(code(bale1), EntryMethod.scanned));
      expect(named(), [2, 1]);

      scan.remove(added);
      await scan.saved;

      expect(named(), [null]);
      expect(recordHasErrors(), isFalse);
    });

    test(
        'a field without scan settings, as a receipt of version 3 has it: '
        'one bale in two rows (received, then returned) is no error',
        () async {
      await open(rowsOf([bale1, bale1]),
          form: receiptForm(scanSettings: false));

      expect(named(), [null, null]);
      expect(recordHasErrors(), isFalse);
    });

    test(
        'a field whose scan settings the phone refuses (its count fills a '
        'header field): one bale in two rows is no error, as no code there '
        'is, and the entry dialogs ask nothing; the person can neither scan '
        'nor type there', () async {
      await open(rowsOf([bale1, bale1]),
          form: receiptForm(countFill: 'expected_nets'));
      expect(codeField(rows().first).scanSettingsRefused, isTrue);

      expect(named(), [null, null]);
      expect(recordHasErrors(), isFalse);
      expect(receipt.instance.duplicateRowOf(codeField(rows()[1])), isNull);
    });

    test(
        'a code a rule hides is in no row\'s codes: the record is saved '
        'without it; shown again, both rows name each other', () async {
      await open([
        receiptRow('r0', bale1, 50),
        receiptRow('r1', bale1, 50),
      ], form: receiptForm(barcodeShownWhen: '#{count} > 1'));
      expect(named(), [2, 1]);

      (rows()[1].element('count') as FieldInstance<int>).updateValue(1);
      expect(codeField(rows()[1]).hidden, isTrue);
      expect(named(), [null, null]);
      expect(recordHasErrors(), isFalse);

      (rows()[1].element('count') as FieldInstance<int>).updateValue(50);
      expect(named(), [2, 1]);
    });
  });

  group('what the entry dialogs ask the record', () {
    test(
        'a row\'s field: the other row that holds a label, by its number; '
        'never the field\'s own row', () async {
      await open(rowsOf([bale1, bale2, net1]));
      final check =
          receipt.instance.duplicateRowOf(codeField(rows()[1]))!;

      for (final (value, row) in [
        (typed1, 1),
        (bale2, null),
        ('(00)${sscc(2)}', null),
        (net1OtherBatch, 3),
        (bale3, null),
      ]) {
        expect(check(code(value)), row, reason: value);
      }
    });

    test(
        'a row\'s field without scan settings, as a receipt of version 3 has '
        'it: no check, as the record judges none there', () async {
      await open(rowsOf([bale1, bale2]),
          form: receiptForm(scanSettings: false));

      expect(receipt.instance.duplicateRowOf(codeField(rows()[1])), isNull);
    });

    test('a field in no repeat\'s row: no check', () async {
      await open(rowsOf([bale1]), form: receiptForm(headerCode: true));
      final seal = (receipt.instance.formSection.element('main') as Section)
          .element('seal') as FieldInstance<String>;

      expect(receipt.instance.duplicateRowOf(seal), isNull);
    });
  });

  group('each writer of a code into a row meets R6', () {
    /// The record is not offered as final: its completion asks to check the
    /// fields, and names R6 at each row's code.
    void expectNotFinal(List<String> messages) {
      expect(recordHasErrors(), isTrue);
      final dialog = completion();
      expect(dialog.mainButton.action, FormBottomDialogActionType.CheckFields);
      final body = dialog.bottomSheetContentModel.body as ErrorsBody;
      expect(
          [
            for (final issues in body.fieldsWithIssues.values)
              for (final issue in issues) issue.message,
          ],
          messages);
    }

    String message(int row) =>
        'هذا الملصق مُضاف أيضًا في الصف $row. امسح الملصق الصحيح، أو احذف '
        'الصف.';

    test(
        'a draft stored with one bale in two rows: both show it as the '
        'record opens, nothing asked first', () async {
      await open(rowsOf([bale1, bale2, bale1]));

      expect(named(), [3, null, 1]);
      expectNotFinal([message(3), message(1)]);
    });

    test('the camera, on the scan screen: a row added with a bale row 1 holds',
        () async {
      await open(rowsOf([bale1]));
      final scan = ScannedRows.of(receipt.instance, receipt.transactions)!;
      addTearDown(scan.dispose);

      scan.add(EnteredCode(code(bale1), EntryMethod.scanned));
      await scan.saved;

      expect(named(), [2, 1]);
      expectNotFinal([message(2), message(1)]);
    });

    test(
        'typed entry, in the row editor: the open row\'s control refuses it '
        'and the other row shows it; typed again right, both clear',
        () async {
      await open(rowsOf([bale1, bale2]));
      final row = rows()[1];
      receipt.instance.materializeRepeatItem(row);
      final field = codeField(row);
      final control = field.elementControl;

      // As the field enters a typed code: the control given the value, the
      // fills written, the field told by its control's stream.
      void type(String value, int count) {
        control.markAsTouched();
        control.updateValue(value);
        writeScanFills(field,
            ScanFillTargets.of(receipt.form, field.template) as FillTargets,
            code(value), EntryMethod.typed,
            count: count);
        field.handleControlValueChanged(value);
      }

      type(typed1, 50);
      expect(control.errors, {DuplicateCodeValidator.errorKey: 1});
      expect(named(), [2, 1]);
      expect(
          RepeatRowEditSession(
                  formInstance: receipt.instance,
                  parent: receipt.transactions,
                  item: row,
                  isNew: false)
              .isValid,
          isFalse,
          reason: 'the row editor cannot save it');
      expectNotFinal([message(2), message(1)]);

      type('(00)${sscc(2)}', 50);
      expect(control.errors, isEmpty);
      expect(named(), [null, null]);
      expect(recordHasErrors(), isFalse);
    });

    test(
        'the undo of a delete: a row deleted, its bale then given to '
        'another row, then «تراجع»', () async {
      await open(rowsOf([bale1, bale2]));
      final scan = ScannedRows.of(receipt.instance, receipt.transactions)!;
      addTearDown(scan.dispose);
      final removed = scan.remove(rows().first);
      codeField(rows().single).updateValue(typed1);
      expect(named(), [null]);

      scan.putBack(removed);
      await scan.saved;

      expect(named(), [2, 1]);
      expectNotFinal([message(2), message(1)]);
    });

    test(
        'a discarded edit: a row\'s bale changed in its editor, given to '
        'another row meanwhile, then the edit discarded', () async {
      await open(rowsOf([bale1, bale2]));
      final first = rows().first;
      receipt.instance.materializeRepeatItem(first);
      final session = RepeatRowEditSession(
        formInstance: receipt.instance,
        parent: receipt.transactions,
        item: first,
        isNew: false,
      );
      codeField(first).updateValue(bale3);
      codeField(rows()[1]).updateValue(typed1);
      expect(named(), [null, null]);

      session.discard();

      expect(codeField(rows().first).value, bale1);
      expect(named(), [2, 1]);
      expectNotFinal([message(2), message(1)]);
    });

    test(
        'appendRow: a row given a bale another row holds, as it is added '
        'or once it is', () async {
      await open(rowsOf([bale1]));

      receipt.instance.appendRow(receipt.transactions,
          values: {'barcode-field': typed1, 'count-field': 50});
      expect(named(), [2, 1]);

      // As the table's «إضافة» adds one, then its code and count given.
      final empty = receipt.instance.appendRow(receipt.transactions);
      codeField(empty).updateValue(bale1);
      (empty.element('count') as FieldInstance<int>).updateValue(50);
      expect(named(), [2, 1, 1]);
      expectNotFinal([message(2), message(1), message(1)]);
    });

    test(
        'a row open in its editor is judged again when another row takes or '
        'lets go of its bale', () async {
      await open(rowsOf([bale1, bale2]));
      final first = rows().first;
      receipt.instance.materializeRepeatItem(first);
      final control = codeField(first).elementControl;
      expect(control.valid, isTrue);

      codeField(rows()[1]).updateValue(typed1);
      expect(control.errors, {DuplicateCodeValidator.errorKey: 2});
      expect(first.elementControl.valid, isFalse);

      codeField(rows()[1]).updateValue(bale2);
      expect(control.valid, isTrue);
      expect(first.elementControl.valid, isTrue);
    });

    test(
        'a row open in its editor whose own code a rule hides, then shows: '
        'hidden, neither row names the other and the record can be final; '
        'shown, its control and the other row name each other again',
        () async {
      await open([
        receiptRow('r0', bale1, 50),
        receiptRow('r1', typed1, 50),
      ], form: receiptForm(barcodeShownWhen: '#{count} > 1'));
      final second = rows()[1];
      receipt.instance.materializeRepeatItem(second);
      final control = codeField(second).elementControl;
      final count = second.element('count') as FieldInstance<int>;
      // As the row editor changes the count: its control given the value,
      // the field told by its control's stream.
      void countIs(int value) {
        count.elementControl.updateValue(value);
        count.handleControlValueChanged(value);
      }

      expect(control.errors, {DuplicateCodeValidator.errorKey: 1});
      expect(named(), [2, 1]);

      countIs(1);
      expect(codeField(second).hidden, isTrue);
      expect(control.errors, isEmpty);
      expect(second.elementControl.valid, isTrue);
      expect(named(), [null, null]);
      expect(recordHasErrors(), isFalse);

      countIs(50);
      expect(codeField(second).hidden, isFalse);
      expect(control.errors, {DuplicateCodeValidator.errorKey: 1});
      expect(named(), [2, 1]);
      expectNotFinal([message(2), message(1)]);
    });
  });
}

/// [value], a code as stored, read.
NormalizedCode code(String value) =>
    (ScannedCodeReader().readStored(value) as CodeRead).code;
