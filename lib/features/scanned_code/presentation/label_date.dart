/// A label's date, `YYMMDD` as GS1 prints it, as the scan screens show it
/// (scan-flow design 1.7): a day `00` reads as its month, `251200` →
/// `12/2025`; a full date reads `15/12/2025`. Latin digits; null for text
/// that is not six digits.
String? labelDate(String yymmdd) {
  if (!RegExp(r'^\d{6}$').hasMatch(yymmdd)) return null;
  final year = '20${yymmdd.substring(0, 2)}';
  final month = yymmdd.substring(2, 4);
  final day = yymmdd.substring(4, 6);
  return day == '00' ? '$month/$year' : '$day/$month/$year';
}
