import 'package:flutter/services.dart';

/// Digits only: Arabic-Indic and Persian digits become 0-9, anything else is
/// dropped as it is typed or pasted. For login and password (management
/// request, mobile #37), and an unsigned integer field's box.
final List<TextInputFormatter> digitsOnlyInputFormatters = List.unmodifiable([
  const LatinDigitsInputFormatter(),
  FilteringTextInputFormatter.digitsOnly,
]);

/// Digits, and a minus as the first character: as [digitsOnlyInputFormatters],
/// a minus elsewhere dropped too. For a signed integer field's box.
final List<TextInputFormatter> signedDigitsInputFormatters = List.unmodifiable([
  const LatinDigitsInputFormatter(),
  FilteringTextInputFormatter.allow(RegExp('[0-9-]')),
  FilteringTextInputFormatter.deny(RegExp('(?<!^)-')),
]);

/// Digits, one decimal separator and a minus as the first character: as
/// [signedDigitsInputFormatters], and the Arabic decimal separator (٫) or a
/// comma, typed or pasted, becomes the decimal point; a second point is
/// dropped. For a decimal field's box.
final List<TextInputFormatter> decimalInputFormatters = List.unmodifiable([
  const LatinDigitsInputFormatter(),
  FilteringTextInputFormatter.deny(RegExp('[٫,]'), replacementString: '.'),
  FilteringTextInputFormatter.allow(RegExp('[0-9.-]')),
  FilteringTextInputFormatter.deny(RegExp('(?<!^)-')),
  FilteringTextInputFormatter.deny(RegExp(r'(?<=\..*)\.')),
]);

/// Keeps an edit only when it leaves the box a whole number the app can
/// hold, or on the way to one (empty, or a lone minus); otherwise the box
/// keeps what it had. After an integer field's digits formatters, what it
/// refuses is a number too large to hold.
class WholeNumberInputFormatter extends TextInputFormatter {
  const WholeNumberInputFormatter();

  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) {
    final text = newValue.text;
    return text.isEmpty || text == '-' || int.tryParse(text) != null
        ? newValue
        : oldValue;
  }
}

/// Keeps an edit only when it leaves the box a decimal the app can hold, or
/// on the way to one (empty, a lone minus or point, or both); otherwise the
/// box keeps what it had. After a decimal field's [decimalInputFormatters],
/// what it refuses is a number past the largest decimal, which would be
/// held as Infinity, which no record can save.
class DecimalNumberInputFormatter extends TextInputFormatter {
  const DecimalNumberInputFormatter();

  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) {
    final text = newValue.text;
    return const {'', '-', '.', '-.'}.contains(text) ||
            (double.tryParse(text)?.isFinite ?? false)
        ? newValue
        : oldValue;
  }
}

/// Converts Arabic-Indic (٠-٩) and Extended Arabic-Indic (۰-۹) digits to 0-9
/// as the user types or pastes.
///
/// Phones with an Arabic keyboard produce the former, while logins, passwords,
/// codes and numbers are stored and parsed with Latin digits. Every converted
/// digit is a single UTF-16 unit, so the cursor and selection stay valid.
class LatinDigitsInputFormatter extends TextInputFormatter {
  const LatinDigitsInputFormatter();

  static String normalize(String value) {
    StringBuffer? converted;
    for (var index = 0; index < value.length; index++) {
      final unit = value.codeUnitAt(index);
      final latin = _toLatin(unit);
      if (latin != unit && converted == null) {
        converted = StringBuffer(value.substring(0, index));
      }
      converted?.writeCharCode(latin);
    }
    return converted?.toString() ?? value;
  }

  static int _toLatin(int unit) {
    if (unit >= 0x0660 && unit <= 0x0669) return 0x30 + (unit - 0x0660);
    if (unit >= 0x06F0 && unit <= 0x06F9) return 0x30 + (unit - 0x06F0);
    return unit;
  }

  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) {
    final converted = normalize(newValue.text);
    if (identical(converted, newValue.text)) return newValue;
    return newValue.copyWith(text: converted);
  }
}
