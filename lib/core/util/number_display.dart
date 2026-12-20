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
