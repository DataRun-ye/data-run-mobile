import 'dart:convert';

import 'package:archive/archive.dart';
import 'package:xml/xml.dart';

/// The parts of an Excel file (.xlsx), in the order they are zipped, each
/// parsed as XML: a part that is not valid XML throws.
Map<String, XmlDocument> xlsxParts(List<int> bytes) => {
      for (final file in ZipDecoder().decodeBytes(bytes))
        if (file.isFile)
          file.name: XmlDocument.parse(utf8.decode(file.content)),
    };

/// The sheet's cells by their reference (A1, B1...).
Map<String, XmlElement> xlsxCells(List<int> bytes) => {
      for (final cell
          in xlsxParts(bytes)['xl/worksheets/sheet1.xml']!.findAllElements('c'))
        cell.getAttribute('r')!: cell,
    };

/// The text a cell shows: its inline text or its number.
String xlsxCellText(XmlElement cell) => cell.getAttribute('t') == 'inlineStr'
    ? cell.findAllElements('t').map((t) => t.innerText).join()
    : cell.getElement('v')!.innerText;

/// The sheet as lines of text, as a CSV holds them: a row the sheet leaves
/// out is an empty line, a cell it leaves out is blank, and each line
/// ends at its last cell.
List<List<String>> xlsxLines(List<int> bytes) {
  final lines = <List<String>>[];
  for (final MapEntry(key: ref, value: cell) in xlsxCells(bytes).entries) {
    final match = RegExp(r'^([A-Z]+)(\d+)$').firstMatch(ref)!;
    final row = int.parse(match[2]!) - 1;
    final column = match[1]!
            .codeUnits
            .fold(0, (index, letter) => index * 26 + letter - 64) -
        1;
    while (lines.length <= row) {
      lines.add(<String>[]);
    }
    final line = lines[row];
    while (line.length <= column) {
      line.add('');
    }
    line[column] = xlsxCellText(cell);
  }
  return lines;
}
