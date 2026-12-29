import 'package:datarunmobile/core/util/latin_digits_input_formatter.dart';
import 'package:flutter/services.dart';

/// What a number field's box keeps of each edit, by the field's type.
/// Arabic-Indic and Persian digits become 0-9. Typing is filtered key by
/// key: the type's filters drop what the box does not take. A paste is
/// kept whole or refused whole: its spaces, line breaks and invisible
/// formatting characters, its comma and the Arabic thousands separator (٬)
/// are dropped (around a number or among its digits, none is part of it),
/// and its Arabic decimal separator (٫) is a decimal point; then a paste
/// the filters would have to change (a sign the box does not take, a
/// second point, a point in a whole number's box, a letter or any other
/// character) is refused. Either way, the box refuses a number it cannot
/// hold, and a decimal's box refuses digits past what a decimal holds. A
/// refused edit leaves what the box had.
///
/// A paste is an edit that adds more than one character at once while the
/// keyboard is not composing: a key adds one. What the keyboard composes is
/// typing, its commit included: a keyboard that composes may send all it
/// has composed at each key, in its own characters, in place of the box's
/// text, and may end the composition by committing that text once more; an
/// edit made while the keyboard composes, or one that ends its
/// composition, is typing. Told apart by the edit alone: the clipboard is
/// not read. So the box's Paste, from its menu or a shortcut, ends the
/// keyboard's composition before it pastes (QTextTypeField): Flutter's
/// paste keeps the composing range, stretched over the pasted text.
class NumberFieldInputFormatter extends TextInputFormatter {
  NumberFieldInputFormatter._(this._filters, this._holds, [this._digits]);

  /// IntegerPositive and IntegerZeroOrPositive: digits only; a number too
  /// large to hold is refused.
  static final unsigned = NumberFieldInputFormatter._(
    [FilteringTextInputFormatter.digitsOnly],
    _holdsWholeNumber,
  );

  /// Integer and IntegerNegative: digits, and a minus as the first
  /// character; a number too large to hold is refused.
  static final signed = NumberFieldInputFormatter._([
    FilteringTextInputFormatter.allow(RegExp('[0-9-]')),
    FilteringTextInputFormatter.deny(RegExp('(?<!^)-')),
  ], _holdsWholeNumber);

  /// Number: digits, one decimal point, which the Arabic decimal separator
  /// (٫) or a typed comma becomes (some keyboards send a comma for their
  /// decimal key), and a minus as the first character; a second point is
  /// dropped; a number past the largest decimal, which would be
  /// held as Infinity, which no record can save, is refused. So is a 16th
  /// digit, counted from the first that is not zero: a decimal holds any
  /// 15 digits as typed, and no more (2^53 + 1 is held as 2^53), so once
  /// the person leaves the box, it shows each digit typed.
  static final decimal = NumberFieldInputFormatter._([
    FilteringTextInputFormatter.deny(RegExp('[٫,]'), replacementString: '.'),
    FilteringTextInputFormatter.allow(RegExp('[0-9.-]')),
    FilteringTextInputFormatter.deny(RegExp('(?<!^)-')),
    FilteringTextInputFormatter.deny(RegExp(r'(?<=\..*)\.')),
  ], _holdsDecimal, 15);

  /// What the box keeps of an edit's characters, in order.
  final List<TextInputFormatter> _filters;

  /// Whether the box can hold [text] the filters kept, or [text] is on the
  /// way to a number it can hold.
  final bool Function(String text) _holds;

  /// The most digits the box takes, counted from the first that is not
  /// zero; none: as many as its number holds. An edit that only takes
  /// characters away is kept whatever its digits, so a stored number of
  /// more can still be shortened.
  final int? _digits;

  /// A paste's marks, as the box reads them: spaces and line breaks (a
  /// copied cell may end in one), invisible formatting characters (Unicode's
  /// category Cf: the direction marks, embeddings and isolates text copied
  /// from an Arabic app often carries, zero-width spaces and joiners, the
  /// byte order mark), a comma and the Arabic thousands separator (٬) are
  /// dropped; the Arabic decimal separator (٫) is a decimal point.
  static final _pasteMarks = [
    FilteringTextInputFormatter.deny(RegExp(r'[\s\p{Cf},٬]', unicode: true)),
    FilteringTextInputFormatter.deny('٫', replacementString: '.'),
  ];

  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) {
    final edit =
        const LatinDigitsInputFormatter().formatEditUpdate(oldValue, newValue);
    final paste = _isPaste(oldValue, edit);
    final read = paste ? _apply(_pasteMarks, oldValue, edit) : edit;
    final kept = _apply(_filters, oldValue, read);
    if (paste && kept.text != read.text) return oldValue;
    if (!_holds(kept.text)) return oldValue;
    final most = _digits;
    return most != null &&
            _digitsFromFirstNotZero(kept.text) > most &&
            _added(oldValue.text, kept.text) > 0
        ? oldValue
        : kept;
  }
}

/// [newValue] as [formatters] leave it, in order.
TextEditingValue _apply(
  List<TextInputFormatter> formatters,
  TextEditingValue oldValue,
  TextEditingValue newValue,
) =>
    formatters.fold(
      newValue,
      (value, formatter) => formatter.formatEditUpdate(oldValue, value),
    );

/// Whether [newValue] pastes into [oldValue]: adds more than one character
/// while the keyboard is not composing, before the edit or after it.
bool _isPaste(TextEditingValue oldValue, TextEditingValue newValue) =>
    !_composing(oldValue) &&
    !_composing(newValue) &&
    _added(oldValue.text, newValue.text) > 1;

/// Whether the keyboard is composing [value]'s text, or part of it.
bool _composing(TextEditingValue value) =>
    value.composing.isValid && !value.composing.isCollapsed;

/// How many characters [text] adds to [old]: its length less the start
/// and the end it shares with [old].
int _added(String old, String text) {
  final shorter = old.length < text.length ? old.length : text.length;
  var start = 0;
  while (start < shorter && old.codeUnitAt(start) == text.codeUnitAt(start)) {
    start++;
  }
  var end = 0;
  while (end < shorter - start &&
      old.codeUnitAt(old.length - 1 - end) ==
          text.codeUnitAt(text.length - 1 - end)) {
    end++;
  }
  return text.length - start - end;
}

/// How many digits [text] has, from its first that is not zero.
int _digitsFromFirstNotZero(String text) {
  var digits = 0;
  for (final unit in text.codeUnits) {
    if ((unit > 0x30 && unit <= 0x39) || (unit == 0x30 && digits > 0)) {
      digits++;
    }
  }
  return digits;
}

/// A whole number the app can hold, or on the way to one (empty, or a lone
/// minus).
bool _holdsWholeNumber(String text) =>
    text.isEmpty || text == '-' || int.tryParse(text) != null;

/// A decimal the app can hold, or on the way to one (empty, a lone minus
/// or point, or both).
bool _holdsDecimal(String text) =>
    const {'', '-', '.', '-.'}.contains(text) ||
    (double.tryParse(text)?.isFinite ?? false);
