import 'package:datarunmobile/core/form/element_template/scan_settings.dart';
import 'package:datarunmobile/features/scanned_code/presentation/label_date.dart';
import 'package:datarunmobile/features/scanned_code/presentation/scan_words.dart';
import 'package:datarunmobile/generated/l10n.dart';
import 'package:scanned_code/scanned_code.dart';

/// How a stored code reads on the screens (scan-flow design 1.6 and 1.7):
/// the level's word, then the tail of what names the thing, a bale's
/// number or a net's serial, as a left-to-right run with «…» at its left:
/// «بندل …8274», «ناموسية …61AD7», a word joiner holding «…» to the tail
/// so a line never ends on it. A value that does not read as a code (a
/// raw scan an older app stored) shows as stored, whole.
class CodeTexts {
  CodeTexts(this.words, [ScannedCodeReader? reader])
      : _reader = reader ?? ScannedCodeReader();

  final ScanWords words;
  final ScannedCodeReader _reader;
  final _codes = <String, NormalizedCode?>{};

  S get _s => words.strings;

  /// The code stored as [value], or null when it does not read as one.
  NormalizedCode? codeOf(String value) => _codes.putIfAbsent(
        value,
        () => switch (_reader.readStored(value)) {
          CodeRead(:final code) => code,
          _ => null,
        },
      );

  /// What names [code]'s thing, whose tail is shown: a bale's number, a
  /// net's serial; null for a code of neither level.
  static String? _named(NormalizedCode code) => switch (code.level) {
        CodeLevel.logisticUnit => code.data('00'),
        CodeLevel.tradeItem => code.data('21'),
        null => null,
      };

  /// The tail's length: the last 4 digits of a bale's number, the last 5
  /// characters of a net's serial.
  static int _tailOf(CodeLevel level) =>
      level == CodeLevel.logisticUnit ? 4 : 5;

  static String _isolated(String text) => '\u2066$text\u2069';

  /// [text] with each control character as its Control Pictures mark: a
  /// raw scan's GS shows as «␝», where a Text would draw nothing.
  static String _visible(String text) => text.replaceAllMapped(
        _control,
        (match) {
          final unit = match[0]!.codeUnitAt(0);
          return String.fromCharCode(unit == 0x7F ? 0x2421 : 0x2400 + unit);
        },
      );

  static final _control = RegExp('[\u0000-\u001F\u007F]');

  /// Whether [value]'s headline is [value] as stored, no code's words: one
  /// run with no place a line may break, to wrap where its line ends.
  bool shownAsStored(String value) {
    final code = codeOf(value);
    return code == null || _named(code) == null;
  }

  /// [value]'s headline, its tail [tail] characters long, or the level's
  /// own length; a value that is no code as stored, its control characters
  /// shown as marks.
  String headline(String value, {int? tail}) {
    final code = codeOf(value);
    final named = code == null ? null : _named(code);
    if (code == null || named == null) return _isolated(_visible(value));
    final length = tail ?? _tailOf(code.level!);
    final shown = length >= named.length
        ? named
        : '…\u2060${named.substring(named.length - length)}';
    return '${words.level(code.level!)} ${_isolated(shown)}';
  }

  /// A headline of [level]'s shape, its tail of the level's length in
  /// zeros: for a screen to measure the words of a row of that level.
  String headlineShapeOf(CodeLevel level) =>
      '${words.level(level)} ${_isolated('…\u2060${'0' * _tailOf(level)}')}';

  /// The headlines of a repeat's codes, by value: where two rows' tails are
  /// the same, both show more characters until they differ (design 1.7).
  Map<String, String> headlines(Iterable<String?> values) {
    final named = <CodeLevel, Set<String>>{};
    final distinct = {for (final value in values) if (value != null) value};
    for (final value in distinct) {
      final code = codeOf(value);
      if (code?.level case final level?) {
        if (_named(code!) case final name?) {
          (named[level] ??= {}).add(name);
        }
      }
    }
    // The longest end each name shares with another: neighbours once the
    // names are sorted read from their ends.
    final shared = <String, int>{};
    for (final names in named.values) {
      final byEnd = names.toList()
        ..sort((a, b) => _reversed(a).compareTo(_reversed(b)));
      for (var i = 1; i < byEnd.length; i++) {
        final common = _commonEnd(byEnd[i - 1], byEnd[i]);
        for (final name in [byEnd[i - 1], byEnd[i]]) {
          if ((shared[name] ?? 0) < common) shared[name] = common;
        }
      }
    }
    return {
      for (final value in distinct)
        value: switch (codeOf(value)) {
          final code? when _named(code) != null => headline(
              value,
              tail: [_tailOf(code.level!), (shared[_named(code)] ?? 0) + 1]
                  .reduce((a, b) => a > b ? a : b),
            ),
          _ => headline(value),
        },
    };
  }

  static String _reversed(String text) => text.split('').reversed.join();

  static int _commonEnd(String a, String b) {
    var common = 0;
    while (common < a.length &&
        common < b.length &&
        a[a.length - 1 - common] == b[b.length - 1 - common]) {
      common++;
    }
    return common;
  }

  /// [value] as a screen reader says it: «بندل ينتهي بـ 8274».
  String spoken(String value) {
    final code = codeOf(value);
    final named = code == null ? null : _named(code);
    if (code == null || named == null) return value;
    final length = _tailOf(code.level!);
    final tail =
        length >= named.length ? named : named.substring(named.length - length);
    return _s.scanSpokenTail(words.level(code.level!), tail);
  }

  /// The second line of [value] (design 1.6): «مكتوب» first for a typed
  /// code, then the count a bale's label gives (when [withCount]), its
  /// batch and its production date; null when there is nothing to say.
  String? details(String value, {EntryMethod? method, bool withCount = true}) {
    final code = codeOf(value);
    final date = code?.data('11');
    final parts = [
      if (method == EntryMethod.typed) _s.scanTyped,
      if (withCount && code?.level == CodeLevel.logisticUnit)
        if (code!.data('37') case final count?)
          _s.scanDetailCount(_isolated(count)),
      if (code?.data('10') case final batch?)
        _s.scanDetailBatch(_isolated(batch)),
      if (date != null) _s.scanDetailDate(_isolated(labelDate(date) ?? date)),
    ];
    return parts.isEmpty ? null : parts.join(' · ');
  }

  /// The word for how a code was entered: «ممسوح», «مكتوب».
  String methodWord(EntryMethod method) => switch (method) {
        EntryMethod.scanned => _s.scanScanned,
        EntryMethod.typed => _s.scanTyped,
      };

}
