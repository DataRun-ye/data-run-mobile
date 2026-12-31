import 'package:datarunmobile/app/di/injection.dart';
import 'package:datarunmobile/core/form/element_template/scan_settings.dart';
import 'package:datarunmobile/database/app_database.dart';
import 'package:datarunmobile/features/form_submission/application/element/form_instance.dart';
import 'package:datarunmobile/features/scanned_code/application/entered_code.dart';
import 'package:datarunmobile/features/scanned_code/application/scanned_rows.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:scanned_code/scanned_code.dart';

import 'support/receipt_form.dart';

/// The rows a continuous scan adds to a receipt (scan-flow design 2.2 and
/// 2.5), on the form shape of the accepted configuration proposal: each
/// accepted label a row at once, with its code, its count and how it was
/// entered, saved at once; removed, put back and recounted, each saved; the
/// record's counts against the count it expects. Every code is invented.
void main() {
  late AppDatabase db;

  setUp(() async {
    await appLocator.reset();
    db = AppDatabase(executor: NativeDatabase.memory(), userId: 'scan-rows');
    appLocator.registerSingleton<AppDatabase>(db);
  });

  tearDown(() async {
    if (appLocator.isRegistered<FormInstance>()) {
      appLocator<FormInstance>().dispose();
    }
    await db.close();
    await appLocator.reset();
  });

  NormalizedCode code(String value) =>
      (ScannedCodeReader().readStored(value) as CodeRead).code;

  EnteredCode scanned(String value) =>
      EnteredCode(code(value), EntryMethod.scanned);

  Future<ScannedRows> open({
    List<Map<String, Object?>> rows = const [],
    int? expected,
    Map<String, String> rowFields = const {},
    bool linkExpected = true,
  }) async {
    final receipt = await openReceipt(db,
        form: receiptForm(rowFields: rowFields, linkExpected: linkExpected),
        rows: rows,
        expected: expected);
    return ScannedRows.of(receipt.instance, receipt.transactions)!;
  }

  test(
      'each label accepted is a row at once, holding its code, its count '
      'and how it was entered, and saved at once: no row editor, no save '
      'to press', () async {
    final rows = await open();
    final bale = baleWith(sscc(1));
    final net = netWith('032561AD7');
    const typed = '(00)069733253918768274';

    rows.add(scanned(bale));
    rows.add(scanned(net));
    rows.add(EnteredCode(code(typed), EntryMethod.typed, count: 46));
    await rows.saved;

    expect(await storedRows(db), [
      {'barcode': bale, 'count': 50, 'entry_method': 'SCANNED'},
      {'barcode': net, 'count': 1, 'entry_method': 'SCANNED'},
      {'barcode': typed, 'count': 46, 'entry_method': 'TYPED'},
    ]);
    expect(rows.rows, hasLength(3));
    expect([for (final row in rows.rows) rows.numberOf(row)], [1, 2, 3]);
    expect(rows.countOf(rows.rows[2]), 46);
    expect(rows.methodOf(rows.rows[2]), EntryMethod.typed);
    expect(rows.rows.first.element('barcode').mountedControl, isNull,
        reason: 'the row stays dormant: no row editor was built for it');
  });

  test(
      'the receipt proposal\'s shape has no rule on the code, the count or '
      'the entry method: what a label gives its row stays, also once the '
      'record\'s rules run again, as on opening it', () async {
    final receipt = await openReceipt(db);
    for (final name in ['barcode', 'count', 'entry_method']) {
      final template = receipt.form
          .rootsFlatLookupMap()
          .values
          .firstWhere((template) => template.name == name);
      expect(template.rules, isEmpty, reason: name);
    }
    final rows = ScannedRows.of(receipt.instance, receipt.transactions)!;
    final bale = rows.add(scanned(baleWith(sscc(1))));
    final typed = rows.add(
        EnteredCode(code('(00)${sscc(2)}'), EntryMethod.typed, count: 46));

    receipt.instance.formSection.evaluate(emitEvent: false);
    await rows.saved;

    expect([rows.countOf(bale), rows.countOf(typed)], [50, 46]);
    expect([rows.methodOf(bale), rows.methodOf(typed)],
        [EntryMethod.scanned, EntryMethod.typed]);
    expect([for (final row in await storedRows(db)) row['count']], [50, 46]);
  });

  test(
      'a label the record holds already is found with its row\'s number, '
      'by its instance code: a typed bale number is the bale scanned whole',
      () async {
    final bale = baleWith(sscc(7));
    final rows = await open(rows: [
      receiptRow('row-1', netWith('A1'), 1),
      receiptRow('row-2', bale, 50),
    ]);

    expect(rows.duplicateRow(code(bale)), 2);
    expect(rows.duplicateRow(code('(00)${sscc(7)}')), 2);
    expect(rows.duplicateRow(code(netWith('A1'))), 1);
    expect(rows.duplicateRow(code(netWith('A2'))), isNull);

    rows.add(scanned(netWith('A2')));
    expect(rows.duplicateRow(code(netWith('A2'))), 3);
  });

  test(
      'a row removed is saved gone; put back, it is at its place again, '
      'as it was, and saved', () async {
    final rows = await open(rows: [
      receiptRow('row-1', baleWith(sscc(1)), 50),
      receiptRow('row-2', baleWith(sscc(2)), 46),
      receiptRow('row-3', netWith('A1'), 1),
    ]);
    final middle = rows.rows[1];

    final removed = rows.remove(middle);
    await rows.saved;
    expect([for (final row in await storedRows(db)) row['count']], [50, 1]);
    expect(rows.duplicateRow(code(baleWith(sscc(2)))), isNull);
    expect(rows.numberOf(middle), isNull);

    final back = rows.putBack(removed);
    await rows.saved;
    expect(await storedRows(db), [
      {'barcode': baleWith(sscc(1)), 'count': 50, 'entry_method': 'SCANNED'},
      {'barcode': baleWith(sscc(2)), 'count': 46, 'entry_method': 'SCANNED'},
      {'barcode': netWith('A1'), 'count': 1, 'entry_method': 'SCANNED'},
    ]);
    expect(back.uid, 'row-2');
    expect(rows.numberOf(back), 2);
    expect(rows.duplicateRow(code(baleWith(sscc(2)))), 2);
  });

  test(
      'an opened bale\'s count is changed and saved; a save the person '
      'declines keeps the count it had', () async {
    final rows = await open();
    final row = rows.add(scanned(baleWith(sscc(9))));

    expect(await rows.setCount(row, 46), isTrue);
    expect((await storedRows(db)).single['count'], 46);
    expect(rows.countOf(row), 46);

    var asked = 0;
    expect(
        await rows.setCount(row, 40, save: (_) async {
          asked++;
          return false;
        }),
        isFalse);
    expect(asked, 1);
    expect(rows.countOf(row), 46);
    expect((await storedRows(db)).single['count'], 46);
  });

  test(
      'the saves run in the order the changes were made: a quick run of '
      'labels, an undo among them, all land', () async {
    final rows = await open();
    for (var i = 1; i <= 12; i++) {
      rows.add(scanned(baleWith(sscc(i))));
    }
    rows.remove(rows.rows[4]);
    rows.add(scanned(netWith('N1')));
    await rows.saved;

    final stored = await storedRows(db);
    expect(stored, hasLength(12));
    expect(stored.map((row) => row['barcode']), [
      for (var i = 1; i <= 12; i++)
        if (i != 5) baleWith(sscc(i)),
      netWith('N1'),
    ]);
  });

  test(
      'the totals: the rows of each level, what their counts add up to, and '
      'the count the record expects', () async {
    final rows = await open(expected: 607, rows: [
      for (var i = 1; i <= 11; i++) receiptRow('b$i', baleWith(sscc(i)), 50),
      receiptRow('b12', baleWith(sscc(12)), 46),
      for (var i = 1; i <= 7; i++) receiptRow('n$i', netWith('N$i'), 1),
    ]);

    final totals = rows.totals;
    expect(totals.rowsAt(CodeLevel.logisticUnit), 12);
    expect(totals.rowsAt(CodeLevel.tradeItem), 7);
    expect(totals.counted, 603);
    expect(totals.expected, 607);
    expect(totals.shortBy, 4);
  });

  test(
      'without an expected count, linked or filled, the totals are counts '
      'only', () async {
    final unlinked = await open(expected: 607, linkExpected: false);
    expect(unlinked.totals.expected, isNull);
    expect(unlinked.totals.shortBy, isNull);
    appLocator<FormInstance>().dispose();
    appLocator.unregister<FormInstance>();
    await db.delete(db.dataInstances).go();

    final empty = await open();
    expect(empty.totals.expected, isNull);
    expect(empty.totals.counted, 0);
  });

  test(
      'a row needing a field the scan cannot fill names it: «ناقص»; a '
      'row the scan filled whole needs nothing', () async {
    final rows = await open(rowFields: {'pallet': 'Text'});
    final row = rows.add(scanned(baleWith(sscc(3))));

    expect(rows.missingIn(row)?.name, 'pallet');
    expect(ScannedRows.labelOf(rows.missingIn(row)!), isNot(contains('*')));

    appLocator<FormInstance>().dispose();
    appLocator.unregister<FormInstance>();
    await db.delete(db.dataInstances).go();
    final whole = await open();
    expect(whole.missingIn(whole.add(scanned(netWith('Z1')))), isNull);
  });

  test(
      'a repeat whose scanned-code field the form sets wrong for scanning '
      '(fills naming no field of it), or the record itself, is no scan\'s',
      () async {
    final receipt =
        await openReceipt(db, form: receiptForm(countFill: 'no_such_field'));
    expect(ScannedRows.of(receipt.instance, receipt.transactions), isNull);
    expect(ScannedRows.codeFieldOf(receipt.form, receipt.form.rootSection),
        isNull);
    expect(
        ScannedRows.codeFieldOf(receipt.form, receipt.transactions.template)
            ?.name,
        'barcode');
  });
}
