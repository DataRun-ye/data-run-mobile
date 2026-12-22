import 'dart:convert';

import 'package:datarunmobile/features/record_export/record_export.dart';
import 'package:datarunmobile/generated/l10n.dart';
import 'package:flutter/widgets.dart' show Locale;
import 'package:flutter_test/flutter_test.dart';

import '../../support/xlsx_reading.dart';

/// The exports' CSV: a file Excel opens with its Arabic intact, that says
/// what the screen says. Every value here is invented.
void main() {
  test('UTF-8 with a byte order mark, one CRLF line per row, Arabic intact',
      () {
    final csv = csvOf([
      ['المكان', 'السجلات'],
      ['0412 الشمال', '3'],
    ]);

    expect(csv.startsWith('\uFEFF'), isTrue);
    expect(csv, '\uFEFFالمكان,السجلات\r\n0412 الشمال,3\r\n');
    final bytes = utf8.encode(csv);
    expect(bytes.take(3), [0xEF, 0xBB, 0xBF], reason: 'the BOM, as UTF-8');
    expect(utf8.decode(bytes.skip(3).toList()), csv.substring(1),
        reason: 'the Arabic round-trips');
  });

  test(
      'a cell with a comma, a quote or a line break is quoted, its quotes '
      'doubled; others are not', () {
    expect(
        csvOf([
          ['a,b', 'say "yes"', 'two\nlines', 'plain', 'الفريق 7، الفريق 9'],
        ]),
        '\uFEFF"a,b","say ""yes""","two\nlines",plain,الفريق 7، الفريق 9\r\n');
  });

  test('blank stays blank and 0 stays 0', () {
    expect(
        csvOf([
          ['0412 الشمال', '0', '', '12'],
          ['', '', '', ''],
        ]),
        '\uFEFF0412 الشمال,0,,12\r\n,,,\r\n');
  });

  test(
      'a text a spreadsheet would read as a formula is written after an '
      'apostrophe; a number is written as it is', () {
    expect(
        csvOf([
          ['=1+2', '+place', '@name', '-note', '-5', '+3', '2.5'],
        ]),
        "\uFEFF'=1+2,'+place,'@name,'-note,-5,+3,2.5\r\n");
  });

  test(
      'the file is named by its form and the minute, without what a file '
      'name cannot hold, then .xlsx or .csv', () {
    final at = DateTime(2026, 12, 21, 8, 30);
    expect(exportName('استمارة التوزيع اليومي', at),
        startsWith('استمارة_التوزيع_اليومي_'));
    expect(exportName('a/b: c?', at), startsWith('a_b_c_'));
    expect(exportName('  ', at), startsWith('records_'));
    expect(exportName('x', at), matches(RegExp(r'^x_[0-9]+$')));
    final export = _export(name: exportName('x', at));
    expect(export.fileName(ExportFormat.xlsx),
        matches(RegExp(r'^x_[0-9]+\.xlsx$')));
    expect(
        export.fileName(ExportFormat.csv), matches(RegExp(r'^x_[0-9]+\.csv$')));
  });

  test(
      'the Excel file and the CSV hold the same lines: the header, the '
      'headings, bold in the Excel file, then the rows; the sheet right to '
      'left as the export says', () {
    for (final rightToLeft in [true, false]) {
      final export = _export(rightToLeft: rightToLeft);
      expect(export.csv, csvOf(export.lines));
      expect(xlsxLines(export.xlsx), asXlsxLines(export.lines));
      expect(xlsxRightToLeft(export.xlsx), rightToLeft);
      final headings = '${export.header.length + 1}';
      for (final MapEntry(key: ref, value: cell)
          in xlsxCells(export.xlsx).entries) {
        final row = RegExp(r'[0-9]+$').firstMatch(ref)![0];
        expect(cell.getAttribute('s'), row == headings ? '1' : null,
            reason: '$ref: the headings, and only they, bold');
      }
    }
  });

  test(
      'in a number column a count or a sum is a number cell, 0 too; a blank '
      'is no cell; a range, a share, a leading zero and a number too long '
      'for Excel stay text, as does every cell of another column', () {
    final export = _export();
    final cells = xlsxCells(export.xlsx);
    final first = export.header.length + 2;
    String? type(String ref) => cells[ref]?.getAttribute('t');
    // The totals: 12 records, ages 3–7, 2 of 5 yes.
    expect(type('A$first'), 'inlineStr');
    expect(type('B$first'), isNull, reason: 'a count');
    expect(xlsxCellText(cells['B$first']!), '12');
    expect(type('C$first'), 'inlineStr', reason: 'a range');
    expect(type('D$first'), 'inlineStr', reason: 'a share');
    expect(type('E$first'), isNull, reason: 'a sum');
    expect(xlsxCellText(cells['E$first']!), '-2.5');
    // 0412: 0 records and no age.
    expect(type('A${first + 1}'), 'inlineStr', reason: 'a code is text');
    expect(xlsxCellText(cells['A${first + 1}']!), '0412');
    expect(type('B${first + 1}'), isNull);
    expect(xlsxCellText(cells['B${first + 1}']!), '0', reason: '0 stays 0');
    expect(cells.containsKey('C${first + 1}'), isFalse, reason: 'blank');
    expect(type('E${first + 1}'), 'inlineStr',
        reason: '0012 is no number as a table writes it');
    // 15 digits are a number; 16 are more than Excel keeps.
    expect(type('B${first + 2}'), isNull);
    expect(type('E${first + 2}'), 'inlineStr');
    // A text that looks like a formula, in a text column.
    expect(type('A${first + 2}'), 'inlineStr');
    expect(xlsxCellText(cells['A${first + 2}']!), '=1+2');
  });

  for (final (format, type) in [
    (
      ExportFormat.xlsx,
      'application/vnd.openxmlformats-officedocument.spreadsheetml.sheet',
    ),
    (ExportFormat.csv, 'text/csv'),
  ]) {
    test(
        'a share in ${format.name} hands on exactly one .${format.name} '
        'file, and the text as it is', () async {
      final export = _export(name: 'Visit_202612210830');
      final params = exportShareParams(export, format);
      expect(params.text, export.text);
      expect(params.subject, 'Visit_202612210830');
      // The name the share sheet gives the file: a file made from bytes
      // has none of its own.
      expect(params.fileNameOverrides, ['Visit_202612210830.${format.name}']);
      expect(params.files, hasLength(1), reason: 'one file, never two');
      final file = params.files!.single;
      expect(file.mimeType, type);
      final bytes = await file.readAsBytes();
      switch (format) {
        case ExportFormat.xlsx:
          expect(xlsxLines(bytes), xlsxLines(export.xlsx));
        case ExportFormat.csv:
          expect(bytes, utf8.encode(export.csv),
              reason: 'its byte order mark too');
      }
    });
  }

  for (final (language, separator) in [('en', ', '), ('ar', '، ')]) {
    test(
        'the header joins the teams with the language\'s list separator: '
        '"$separator" in $language', () async {
      await S.load(Locale(language));
      final header = exportHeader(
        form: 'Visit',
        activity: 'Round one',
        teams: ['Team 7', 'Team 9'],
        at: DateTime(2026, 12, 21, 8, 30),
        filters: 'All',
      );
      expect(header[2], [S.current.teams, 'Team 7${separator}Team 9']);
    });
  }
}

/// An invented summary's export: its header, a place column, then a
/// count, an age range, a yes share and a sum, numbers after the first.
RecordExport _export({String name = 'Visit_1', bool rightToLeft = true}) =>
    RecordExport(
      name: name,
      header: const [
        ['الاستمارة', 'Visit'],
        ['سجلات هذا الهاتف فقط'],
        [],
      ],
      headings: const ['المكان', 'السجلات', 'العمر', 'نعم', 'الوزن'],
      rows: const [
        ['الإجمالي', '12', '3–7', '2 / 5', '-2.5'],
        ['0412', '0', '', '', '0012'],
        ['=1+2', '123456789012345', '', '', '1234567890123456'],
      ],
      numberColumns: const {1, 2, 3, 4},
      rightToLeft: rightToLeft,
      text: 'Visit\nسجلات هذا الهاتف فقط',
    );
