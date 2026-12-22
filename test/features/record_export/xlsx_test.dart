import 'dart:convert';
import 'dart:io';

import 'package:archive/archive.dart';
import 'package:datarunmobile/features/record_export/xlsx.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:xml/xml.dart';

import '../../support/xlsx_reading.dart';

/// The Excel file an export shares: the parts a spreadsheet needs, a text
/// never a formula, a number a number, blank blank and 0 a 0, right to
/// left in Arabic, the headings bold, the columns fitted. Every value here
/// is invented.
void main() {
  const sheetPart = 'xl/worksheets/sheet1.xml';

  /// An export's shape: two lines before the table, an empty line, the
  /// headings (row 3, from 0), then the rows.
  final sample = <List<Object?>>[
    ['الاستمارة', 'التوزيع اليومي'],
    ['سجلات هذا الهاتف فقط'],
    [],
    ['المكان', 'السجلات', 'الوزن', 'ملاحظة'],
    ['0412 الشمال', 4, 0, '=1+2'],
    ['0413', 12.5, null, '+place'],
    ['', 0, '', '-note'],
    ['@name', -3, '', 'a < b & "c"'],
  ];

  test(
      'the six parts a spreadsheet needs, zipped, each valid XML, the content '
      'types first; no shared strings', () {
    final bytes = xlsxOf(sample, boldRow: 3, rightToLeft: true);
    expect(bytes.take(2), utf8.encode('PK'), reason: 'a ZIP');
    final names = [
      for (final file in ZipDecoder().decodeBytes(bytes)) file.name,
    ];
    expect(names, [
      '[Content_Types].xml',
      '_rels/.rels',
      'xl/workbook.xml',
      'xl/_rels/workbook.xml.rels',
      sheetPart,
      'xl/styles.xml',
    ]);
    final parts = xlsxParts(bytes);
    expect(parts.keys, names);
    final types = parts['[Content_Types].xml']!;
    expect(
        types
            .findAllElements('Override')
            .map((o) => o.getAttribute('PartName')),
        ['/xl/workbook.xml', '/xl/worksheets/sheet1.xml', '/xl/styles.xml']);
    expect(names.where((name) => name.contains('sharedStrings')), isEmpty);
  });

  test(
      'a text starting with =, +, - or @ is a plain inline string, never a '
      'formula', () {
    final cells = xlsxCells(xlsxOf(sample, boldRow: 3));
    final sheet = xlsxParts(xlsxOf(sample, boldRow: 3))[sheetPart]!;
    expect(sheet.findAllElements('f'), isEmpty, reason: 'no formula at all');
    for (final (ref, text) in [
      ('D5', '=1+2'),
      ('D6', '+place'),
      ('D7', '-note'),
      ('A8', '@name'),
    ]) {
      final cell = cells[ref]!;
      expect(cell.getAttribute('t'), 'inlineStr', reason: ref);
      expect(cell.getElement('v'), isNull, reason: '$ref has no value part');
      expect(xlsxCellText(cell), text, reason: '$ref as written');
    }
  });

  test('a number is a number cell, a negative and a decimal too', () {
    final cells = xlsxCells(xlsxOf(sample, boldRow: 3));
    for (final (ref, value) in [('B5', '4'), ('B6', '12.5'), ('B8', '-3')]) {
      final cell = cells[ref]!;
      expect(cell.getAttribute('t'), isNull, reason: '$ref is a number');
      expect(cell.getElement('v')!.innerText, value, reason: ref);
      expect(cell.getElement('is'), isNull, reason: ref);
    }
  });

  test('blank stays empty, no cell at all; 0 stays 0, a number', () {
    final cells = xlsxCells(xlsxOf(sample, boldRow: 3));
    expect(cells['C5']!.getElement('v')!.innerText, '0');
    expect(cells['C5']!.getAttribute('t'), isNull);
    expect(cells['B7']!.getElement('v')!.innerText, '0');
    for (final blank in ['C6', 'A7', 'C7', 'C8']) {
      expect(cells.containsKey(blank), isFalse, reason: '$blank is blank');
    }
    final sheet = xlsxParts(xlsxOf(sample, boldRow: 3))[sheetPart]!;
    expect(sheet.findAllElements('row').map((row) => row.getAttribute('r')),
        isNot(contains('3')),
        reason: 'the empty line is no row');
  });

  test('a code keeps its leading zero: it is text', () {
    final cells = xlsxCells(xlsxOf(sample, boldRow: 3));
    expect(cells['A6']!.getAttribute('t'), 'inlineStr');
    expect(xlsxCellText(cells['A6']!), '0413');
    expect(xlsxCellText(cells['A5']!), '0412 الشمال');
  });

  test('Arabic is written as UTF-8 and reads back as written', () {
    final bytes = xlsxOf(sample, boldRow: 3);
    final raw = ZipDecoder().decodeBytes(bytes).findFile(sheetPart)!.content;
    final text = utf8.decode(raw);
    expect(text, startsWith('<?xml version="1.0" encoding="UTF-8"'));
    expect(text, contains('سجلات هذا الهاتف فقط'),
        reason: 'the letters themselves, not character references');
    expect(xlsxLines(bytes)[1], ['سجلات هذا الهاتف فقط']);
    expect(xlsxLines(bytes)[0], ['الاستمارة', 'التوزيع اليومي']);
  });

  test('right to left when asked; left to right otherwise', () {
    XmlElement view(bool rightToLeft) => xlsxParts(
            xlsxOf(sample, boldRow: 3, rightToLeft: rightToLeft))[sheetPart]!
        .findAllElements('sheetView')
        .single;
    expect(view(true).getAttribute('rightToLeft'), '1');
    expect(view(false).getAttribute('rightToLeft'), isNull);
  });

  test('the headings row is bold, and only it', () {
    final bytes = xlsxOf(sample, boldRow: 3);
    final styles = xlsxParts(bytes)['xl/styles.xml']!;
    final fonts = styles.findAllElements('font').toList();
    final formats =
        styles.findAllElements('cellXfs').single.findElements('xf').toList();
    bool bold(XmlElement cell) {
      final format = formats[int.parse(cell.getAttribute('s') ?? '0')];
      final font = fonts[int.parse(format.getAttribute('fontId')!)];
      return font.getElement('b') != null;
    }

    const headings = {'A4', 'B4', 'C4', 'D4'};
    for (final MapEntry(key: ref, value: cell) in xlsxCells(bytes).entries) {
      expect(bold(cell), headings.contains(ref), reason: ref);
    }
  });

  test(
      'each column fits its longest cell, within limits; above the headings a '
      'line\'s last cell runs on and does not count', () {
    final long = 'ا' * 80;
    final bytes = xlsxOf([
      ['label', long],
      ['a heading', 'x', 'y', long],
      ['0412', 7, null, 'short'],
    ], boldRow: 1);
    final widths = [
      for (final col in xlsxParts(bytes)[sheetPart]!.findAllElements('col'))
        num.parse(col.getAttribute('width')!),
    ];
    expect(widths, hasLength(4));
    expect(widths[0], 'a heading'.length + 3, reason: 'the bold heading');
    expect(widths[1], xlsxMinWidth,
        reason: 'the long line above the headings runs on: no width');
    expect(widths[2], xlsxMinWidth, reason: 'narrow: the least');
    expect(widths[3], xlsxMaxWidth, reason: 'long: the most');
  });

  test(
      'XML\'s own characters, a character XML cannot hold and a text that '
      'looks like Excel\'s escape read back as written', () {
    final bytes = xlsxOf([
      ['a < b & "c"', 'tab\there', 'bell\u0007', '_x0041_'],
    ]);
    final xml = utf8
        .decode(ZipDecoder().decodeBytes(bytes).findFile(sheetPart)!.content);
    expect(xml, contains('a &lt; b &amp; "c"'));
    expect(xml, contains('bell_x0007_'), reason: 'Excel\'s escape for it');
    expect(xml, contains('_x005F_x0041_'),
        reason: 'the underscore escaped, so Excel shows _x0041_, not A');
    expect(xlsxLines(bytes).single.take(2), ['a < b & "c"', 'tab\there']);
  });

  test('past Z the columns go on AA, AB', () {
    final cells = xlsxCells(xlsxOf([
      [for (var i = 0; i < 28; i++) 'c$i'],
    ]));
    expect(cells.keys, containsAll(['A1', 'Z1', 'AA1', 'AB1']));
    expect(xlsxCellText(cells['AB1']!), 'c27');
  });

  test(
      'the parts\' structure matches the golden '
      '(flutter test --update-goldens rewrites it)', () {
    final parts = xlsxParts(xlsxOf(sample, boldRow: 3, rightToLeft: true));
    final shown = [
      for (final MapEntry(key: name, value: part) in parts.entries)
        '== $name ==\n${part.toXmlString(
          pretty: true,
          indent: '  ',
          preserveWhitespace: (node) =>
              node is XmlElement && node.name.local == 't',
        )}\n',
    ].join('\n');
    final golden = File('test/features/record_export/goldens/xlsx_parts.txt');
    if (autoUpdateGoldenFiles) {
      golden
        ..createSync(recursive: true)
        ..writeAsStringSync(shown);
    }
    expect(shown, golden.readAsStringSync());
  });
}
