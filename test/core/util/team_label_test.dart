import 'package:datarunmobile/core/util/team_label.dart';
import 'package:datarunmobile/generated/l10n.dart';
import 'package:flutter/widgets.dart' show Locale;
import 'package:flutter_test/flutter_test.dart';

/// A team is its code: lists of teams follow the codes' natural order, and
/// only the label a screen shows or a line writes carries the isolates
/// around the code. Every code here is invented.
void main() {
  group('compareTeamCodes: the codes in natural order', () {
    for (final (what, codes, ordered)
        in <(String, List<String?>, List<String?>)>[
      (
        'single and multi-digit',
        ['10', '7', '70', '8'],
        ['7', '8', '10', '70']
      ),
      ('one code the prefix of another', ['70', '7'], ['7', '70']),
      ('three digits after two', ['100', '99', '9'], ['9', '99', '100']),
      ('letters, then a number', ['T10', 'T9', 'T1'], ['T1', 'T9', 'T10']),
      ('a team without a code first', ['7', null, '10'], [null, '7', '10']),
      ('an empty code as none', ['7', ''], ['', '7']),
      (
        'a number before a letter after it',
        ['7A', '7', '10'],
        ['7', '7A', '10']
      ),
      (
        'the same number, fewer zeros first',
        ['007', '7', '07'],
        ['7', '07', '007']
      ),
    ]) {
      test(what, () {
        expect([...codes]..sort(compareTeamCodes), ordered);
      });
    }

    for (final (a, b) in [('7', '7'), (' 7 ', '7'), (null, ''), ('A1', 'A1')]) {
      test('"$a" and "$b" are equal codes', () {
        expect(compareTeamCodes(a, b), 0);
        expect(compareTeamCodes(b, a), 0);
      });
    }
  });

  group('teamLabelsInOrder: a line\'s teams', () {
    const lri = '\u2066', pdi = '\u2069';
    for (final (locale, labels) in [
      (
        const Locale('ar'),
        [
          'الفريق',
          'الفريق ${lri}7$pdi',
          'الفريق ${lri}8$pdi',
          'الفريق ${lri}10$pdi',
          'الفريق ${lri}70$pdi',
        ],
      ),
      (
        const Locale('en'),
        ['Team', 'Team 7', 'Team 8', 'Team 10', 'Team 70'],
      ),
    ]) {
      test(
          '${locale.languageCode}: each code once, in the codes\' order, '
          'named as a screen names it', () async {
        await S.load(locale);
        expect(teamLabelsInOrder(['70', '8', null, '10', '7', '8', ' 7', '']),
            labels);
      });
    }

    test('none: no line', () {
      expect(teamLabelsInOrder(const []), isEmpty);
    });
  });
}
