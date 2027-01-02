import 'dart:convert';
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:archive/archive.dart';

/// The media type of an Excel workbook (.xlsx).
const xlsxMimeType =
    'application/vnd.openxmlformats-officedocument.spreadsheetml.sheet';

/// [rows] as an Excel workbook (.xlsx) of one sheet: the few XML parts a
/// spreadsheet needs, zipped.
///
/// A [num] is a number cell. A [String] is a text cell written inline, so
/// it is never a formula and keeps its leading zeros, whatever it starts
/// with. An empty text, or null, is no cell: blank stays blank, and 0, a
/// number, stays 0.
///
/// Row [boldRow] (from 0), the table's headings, is bold. The sheet reads
/// right to left when [rightToLeft]. Each column is as wide as its longest
/// cell, within [xlsxMinWidth] and [xlsxMaxWidth]; above [boldRow] a line's
/// last cell does not count, as its text runs on over the empty cells
/// beside it.
Uint8List xlsxOf(List<List<Object?>> rows,
    {int? boldRow, bool rightToLeft = false}) {
  final archive = Archive();
  for (final (name, content) in [
    ('[Content_Types].xml', _contentTypes),
    ('_rels/.rels', _rootRelations),
    ('xl/workbook.xml', _workbook),
    ('xl/_rels/workbook.xml.rels', _workbookRelations),
    (
      'xl/worksheets/sheet1.xml',
      _sheet(rows, boldRow: boldRow, rightToLeft: rightToLeft)
    ),
    ('xl/styles.xml', _styles),
  ]) {
    archive.add(ArchiveFile.string(name, content));
  }
  return ZipEncoder()
      .encodeBytes(archive, level: DeflateLevel.defaultCompression);
}

/// The narrowest and the widest a column is, in characters.
const xlsxMinWidth = 8;
const xlsxMaxWidth = 50;

const _xmlDeclaration =
    '<?xml version="1.0" encoding="UTF-8" standalone="yes"?>\n';
const _main = 'http://schemas.openxmlformats.org/spreadsheetml/2006/main';
const _packageRelations =
    'http://schemas.openxmlformats.org/package/2006/relationships';
const _documentRelations =
    'http://schemas.openxmlformats.org/officeDocument/2006/relationships';
const _officeType =
    'application/vnd.openxmlformats-officedocument.spreadsheetml';

const _contentTypes = '$_xmlDeclaration'
    '<Types xmlns="http://schemas.openxmlformats.org/package/2006/content-types">'
    '<Default Extension="rels" '
    'ContentType="application/vnd.openxmlformats-package.relationships+xml"/>'
    '<Default Extension="xml" ContentType="application/xml"/>'
    '<Override PartName="/xl/workbook.xml" '
    'ContentType="$_officeType.sheet.main+xml"/>'
    '<Override PartName="/xl/worksheets/sheet1.xml" '
    'ContentType="$_officeType.worksheet+xml"/>'
    '<Override PartName="/xl/styles.xml" '
    'ContentType="$_officeType.styles+xml"/>'
    '</Types>';

const _rootRelations = '$_xmlDeclaration'
    '<Relationships xmlns="$_packageRelations">'
    '<Relationship Id="rId1" Type="$_documentRelations/officeDocument" '
    'Target="xl/workbook.xml"/>'
    '</Relationships>';

const _workbook = '$_xmlDeclaration'
    '<workbook xmlns="$_main" xmlns:r="$_documentRelations">'
    '<sheets><sheet name="Sheet1" sheetId="1" r:id="rId1"/></sheets>'
    '</workbook>';

const _workbookRelations = '$_xmlDeclaration'
    '<Relationships xmlns="$_packageRelations">'
    '<Relationship Id="rId1" Type="$_documentRelations/worksheet" '
    'Target="worksheets/sheet1.xml"/>'
    '<Relationship Id="rId2" Type="$_documentRelations/styles" '
    'Target="styles.xml"/>'
    '</Relationships>';

/// Two cell formats: 0, the plain one; 1, bold ([_bold]).
const _styles = '$_xmlDeclaration'
    '<styleSheet xmlns="$_main">'
    '<fonts count="2">'
    '<font><sz val="11"/><name val="Calibri"/></font>'
    '<font><b/><sz val="11"/><name val="Calibri"/></font>'
    '</fonts>'
    '<fills count="2">'
    '<fill><patternFill patternType="none"/></fill>'
    '<fill><patternFill patternType="gray125"/></fill>'
    '</fills>'
    '<borders count="1"><border><left/><right/><top/><bottom/><diagonal/>'
    '</border></borders>'
    '<cellStyleXfs count="1">'
    '<xf numFmtId="0" fontId="0" fillId="0" borderId="0"/>'
    '</cellStyleXfs>'
    '<cellXfs count="2">'
    '<xf numFmtId="0" fontId="0" fillId="0" borderId="0" xfId="0"/>'
    '<xf numFmtId="0" fontId="1" fillId="0" borderId="0" xfId="0" '
    'applyFont="1"/>'
    '</cellXfs>'
    '<cellStyles count="1">'
    '<cellStyle name="Normal" xfId="0" builtinId="0"/>'
    '</cellStyles>'
    '</styleSheet>';

/// The bold cell format of [_styles].
const _bold = 1;

String _sheet(List<List<Object?>> rows,
    {required int? boldRow, required bool rightToLeft}) {
  final out = StringBuffer(_xmlDeclaration)
    ..write('<worksheet xmlns="$_main">')
    ..write('<sheetViews><sheetView')
    ..write(rightToLeft ? ' rightToLeft="1"' : '')
    ..write(' workbookViewId="0"/></sheetViews>');
  final widths = _widths(rows, boldRow: boldRow);
  if (widths.isNotEmpty) {
    out.write('<cols>');
    for (final (i, width) in widths.indexed) {
      out.write('<col min="${i + 1}" max="${i + 1}" width="$width" '
          'customWidth="1"/>');
    }
    out.write('</cols>');
  }
  out.write('<sheetData>');
  for (final (r, row) in rows.indexed) {
    final style = r == boldRow ? ' s="$_bold"' : '';
    final cells = StringBuffer();
    for (final (c, cell) in row.indexed) {
      final ref = '${_column(c)}${r + 1}';
      switch (cell) {
        case null || '':
          break;
        case final num number when number.isFinite:
          cells.write('<c r="$ref"$style><v>$number</v></c>');
        case final num number:
          cells.write('<c r="$ref"$style t="inlineStr"><is><t>$number</t>'
              '</is></c>');
        case final String text:
          cells.write('<c r="$ref"$style t="inlineStr"><is>'
              '<t xml:space="preserve">${_text(text)}</t></is></c>');
        default:
          throw ArgumentError.value(cell, 'cell', 'neither a number nor text');
      }
    }
    if (cells.isNotEmpty) out.write('<row r="${r + 1}">$cells</row>');
  }
  out.write('</sheetData></worksheet>');
  return out.toString();
}

/// Each column's width: its longest cell's characters and a margin, within
/// [xlsxMinWidth] and [xlsxMaxWidth]. Above [boldRow] a line's last cell
/// does not count.
List<int> _widths(List<List<Object?>> rows, {required int? boldRow}) {
  final widths = <int>[];
  for (final (r, row) in rows.indexed) {
    final last = row.lastIndexWhere((cell) => cell != null && cell != '');
    for (final (c, cell) in row.indexed) {
      if (cell == null || cell == '') continue;
      if (boldRow != null && r < boldRow && c == last) continue;
      while (widths.length <= c) {
        widths.add(xlsxMinWidth);
      }
      final length = '$cell'.runes.length + (r == boldRow ? 3 : 2);
      widths[c] = math.max(widths[c], math.min(length, xlsxMaxWidth));
    }
  }
  return widths;
}

/// The letters of the column [index] (from 0): A to Z, then AA, AB...
String _column(int index) {
  var name = '';
  for (var n = index + 1; n > 0; n = (n - 1) ~/ 26) {
    name = String.fromCharCode(65 + (n - 1) % 26) + name;
  }
  return name;
}

/// [text] as XML text, as Excel reads it back: the XML specials escaped; a
/// character XML cannot hold, and an underscore that would start one of
/// Excel's `_xHHHH_` escapes, written as such an escape.
String _text(String text) => const HtmlEscape(HtmlEscapeMode.element)
    .convert(text)
    .replaceAllMapped(_excelEscaped, (match) => _excelEscape(match[0]!));

final _excelEscaped =
    RegExp(r'_(?=x[0-9A-Fa-f]{4}_)|[\x00-\x08\x0B\x0C\x0E-\x1F\uFFFE\uFFFF]');

/// Excel's escape of [char]: `_x`, its code in four hex digits, `_`.
String _excelEscape(String char) =>
    '_x${char.codeUnitAt(0).toRadixString(16).toUpperCase().padLeft(4, '0')}_';
