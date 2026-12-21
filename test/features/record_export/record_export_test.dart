import 'dart:convert';

import 'package:datarunmobile/features/record_export/record_export.dart';
import 'package:datarunmobile/generated/l10n.dart';
import 'package:flutter/widgets.dart' show Locale;
import 'package:flutter_test/flutter_test.dart';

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
      'name cannot hold', () {
    final at = DateTime(2026, 12, 21, 8, 30);
    expect(exportFileName('استمارة التوزيع اليومي', at),
        startsWith('استمارة_التوزيع_اليومي_'));
    expect(exportFileName('a/b: c?', at), startsWith('a_b_c_'));
    expect(exportFileName('  ', at), startsWith('records_'));
    expect(exportFileName('x', at), endsWith('.csv'));
    expect(exportFileName('x', at), matches(RegExp(r'^x_[0-9]+\.csv$')));
  });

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
