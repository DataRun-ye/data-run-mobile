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

/// Whether the sheet reads right to left.
bool xlsxRightToLeft(List<int> bytes) =>
    xlsxParts(bytes)['xl/worksheets/sheet1.xml']!
        .findAllElements('sheetView')
        .single
        .getAttribute('rightToLeft') ==
    '1';

/// What a cell is: 'text' (an inline string), 'number', or null where
/// there is no cell.
String? xlsxKind(XmlElement? cell) => switch (cell) {
      null => null,
      _ when cell.getAttribute('t') == 'inlineStr' => 'text',
      _ => 'number',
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

/// A cell's reference from its row and column, each from 0: (0, 0) is A1.
String xlsxRef(int row, int column) {
  var letters = '';
  for (var n = column + 1; n > 0; n = (n - 1) ~/ 26) {
    letters = String.fromCharCode(65 + (n - 1) % 26) + letters;
  }
  return '$letters${row + 1}';
}

/// [lines], a CSV's, as [xlsxLines] reads them back from a sheet of the
/// same cells: each line up to its last cell that is not blank, without
/// the empty lines at the end.
List<List<String>> asXlsxLines(List<List<String>> lines) {
  final trimmed = [
    for (final line in lines)
      line.sublist(0, line.lastIndexWhere((cell) => cell.isNotEmpty) + 1),
  ];
  while (trimmed.isNotEmpty && trimmed.last.isEmpty) {
    trimmed.removeLast();
  }
  return trimmed;
}
