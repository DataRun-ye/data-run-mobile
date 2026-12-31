import 'package:collection/collection.dart' show compareNatural;
import 'package:intl/intl.dart';

/// A team as a screen shows it, or a line of text writes it: «الفريق» and
/// its code, the code isolated (teamWithCode); «الفريق» alone when it has
/// none. A display text only: the data, the sorts and the lookups keep the
/// team's id and its code ([compareTeamCodes]). Looked up by name, as
/// `team` is, so that it reads the same wherever the messages are loaded.
String teamLabelOf(String? code) {
  final shown = _shownCode(code);
  return shown.isEmpty
      ? Intl.message('team')
      : Intl.message('Team $shown', name: 'teamWithCode', args: [shown]);
}

/// Two teams' codes in their natural order: a number in a code by its
/// value, so 7, 8, 10, 70; a team without a code first. Codes that differ
/// only in the spaces around them are equal, as their labels are.
int compareTeamCodes(String? a, String? b) =>
    compareNatural(_shownCode(a), _shownCode(b));

/// The teams of [codes] as a line names them ([teamLabelOf]): each code
/// once, in [compareTeamCodes]'s order.
List<String> teamLabelsInOrder(Iterable<String?> codes) => [
      for (final code
          in {for (final code in codes) _shownCode(code)}.toList()
            ..sort(compareTeamCodes))
        teamLabelOf(code),
    ];

String _shownCode(String? code) => code?.trim() ?? '';
