import 'dart:convert';
import 'dart:io';

import 'package:datarunmobile/generated/l10n.dart';
import 'package:flutter/widgets.dart' show Locale;
import 'package:flutter_test/flutter_test.dart';

/// Arabic counts: 3 to 10 take a plural (few, «صفوف»), 11 to 99 a singular
/// in the accusative (many, «صفًا»), 100 to 102 a singular in the genitive
/// (other, «صف»). Without its many form, a text reads 11 to 99 through
/// other and must spell one of the two wrongly.
void main() {
  test('every Arabic count with a few form has its many form too', () {
    final texts = (jsonDecode(File('lib/l10n/intl_ar.arb').readAsStringSync())
        as Map<String, dynamic>);
    expect({
      for (final MapEntry(key: key, value: text) in texts.entries)
        if (!key.startsWith('@') &&
            text is String &&
            text.contains('few{') &&
            !text.contains('many{'))
          key: text,
    }, isEmpty);
  });

  test('a count of rows reads as Arabic counts it: 3, 11 and 100', () async {
    final s = await S.load(const Locale('ar'));
    expect([for (final n in [3, 11, 99, 100, 102]) s.hiddenDropRows(n)],
        ['3 صفوف', '11 صفًا', '99 صفًا', '100 صف', '102 صف']);
    expect([for (final n in [11, 100]) s.hiddenDropInRows(n)],
        ['في 11 صفًا', 'في 100 صف']);
    expect([for (final n in [11, 100]) s.splitRest(n)],
        ['يبقى 11 صفًا في هذا السجل.', 'يبقى 100 صف في هذا السجل.']);
    expect([for (final n in [11, 100]) s.splitTo(n, 'P')],
        ['ينتقل 11 صفًا إلى سجل جديد في: P.', 'ينتقل 100 صف إلى سجل جديد في: P.']);
    expect([for (final n in [11, 100]) s.splitInnerRows(n)],
        ['ومعه 11 صفًا داخليًا', 'ومعه 100 صف داخلي']);
    expect([for (final n in [11, 100]) s.placementEntriesNotOnPhone(n)],
        ['11 عنصرًا ليست على هذا الهاتف', '100 عنصر ليست على هذا الهاتف']);
  });
}
