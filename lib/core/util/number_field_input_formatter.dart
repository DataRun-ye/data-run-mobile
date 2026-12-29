import 'package:datarunmobile/core/util/latin_digits_input_formatter.dart';
import 'package:flutter/services.dart';

/// What a number field's box keeps of each edit, by the field's type:
/// Arabic-Indic and Persian digits become 0-9, the type's filters drop what
/// the box does not take, and the box refuses a number it cannot hold,
/// keeping what it had.
class NumberFieldInputFormatter extends TextInputFormatter {
  NumberFieldInputFormatter._(this._filters, this._holds);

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
  /// (٫) or a comma becomes, and a minus as the first character; a second
  /// point is dropped; a number past the largest decimal, which would be
  /// held as Infinity, which no record can save, is refused.
  static final decimal = NumberFieldInputFormatter._([
    FilteringTextInputFormatter.deny(RegExp('[٫,]'), replacementString: '.'),
    FilteringTextInputFormatter.allow(RegExp('[0-9.-]')),
    FilteringTextInputFormatter.deny(RegExp('(?<!^)-')),
    FilteringTextInputFormatter.deny(RegExp(r'(?<=\..*)\.')),
  ], _holdsDecimal);

  /// What the box keeps of an edit's characters, in order.
  final List<TextInputFormatter> _filters;

  /// Whether the box can hold [text] the filters kept, or [text] is on the
  /// way to a number it can hold.
  final bool Function(String text) _holds;

  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) {
    final kept = _filters.fold(
      const LatinDigitsInputFormatter().formatEditUpdate(oldValue, newValue),
      (value, filter) => filter.formatEditUpdate(oldValue, value),
    );
    return _holds(kept.text) ? kept : oldValue;
  }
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
