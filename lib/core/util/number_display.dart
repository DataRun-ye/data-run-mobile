/// A number as a table shows it: a whole number without a decimal point, a
/// decimal with its own digits.
///
/// A sum of decimals can carry a binary float artifact (0.1 + 0.2 is
/// 0.30000000000000004). Twelve significant digits drop it and keep every
/// digit a person enters.
String displayNumber(num value) {
  if (value is int || !value.isFinite) return '$value';
  final clean = double.parse(value.toStringAsPrecision(12));
  if (clean == clean.truncateToDouble() && clean.abs() < 1e15) {
    return clean.toInt().toString();
  }
  return clean.toString();
}

/// A decimal written out in full: the shortest text that reads back as the
/// same number (Dart's own), with no exponent and no trailing .0. 2.567 is
/// 2.567, 5.0 is 5, 1e-7 is 0.0000001, 1e25 is 10000000000000000000000000.
///
/// Unlike [displayNumber], nothing is rounded: a decimal field's box shows
/// it, and the box's text is read back as the field's value.
String exactDecimalText(double value) {
  if (!value.isFinite) return '$value';
  final text = value.toString();
  final exponent = text.indexOf('e');
  final plain = exponent == -1
      ? text
      : _withoutExponent(
          text.substring(0, exponent), int.parse(text.substring(exponent + 1)));
  return plain.endsWith('.0') ? plain.substring(0, plain.length - 2) : plain;
}

/// [mantissa] (as 1.5 or -2) times ten to the [exponent], written out.
String _withoutExponent(String mantissa, int exponent) {
  final negative = mantissa.startsWith('-');
  final unsigned = negative ? mantissa.substring(1) : mantissa;
  final point = unsigned.indexOf('.');
  final digits = unsigned.replaceFirst('.', '');
  final shifted = (point == -1 ? unsigned.length : point) + exponent;
  final plain = shifted <= 0
      ? '0.${'0' * -shifted}$digits'
      : shifted >= digits.length
          ? digits + '0' * (shifted - digits.length)
          : '${digits.substring(0, shifted)}.${digits.substring(shifted)}';
  return negative ? '-$plain' : plain;
}
