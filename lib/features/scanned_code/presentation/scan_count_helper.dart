import 'package:datarunmobile/generated/l10n.dart';
import 'package:scanned_code/scanned_code.dart';

/// The helper line of a count field a scan fills (scan-flow design 1.6):
/// «من الملصق: 50» while the field holds the count the bale's label
/// carries, `(37)`, and «على الملصق: 50» once it is changed, as for an
/// opened bale; null when the code [stored] carries no count.
({String text, bool changed})? scanCountHelper(
  String? stored,
  num? count, {
  ScannedCodeReader? reader,
}) {
  if (stored == null || stored.isEmpty) return null;
  final reading = (reader ?? ScannedCodeReader()).readStored(stored);
  if (reading is! CodeRead) return null;
  final onLabel = int.tryParse(reading.code.data('37') ?? '');
  if (onLabel == null) return null;
  return count == onLabel
      ? (text: S.current.scanCountFromLabel('$onLabel'), changed: false)
      : (text: S.current.scanCountOnLabel('$onLabel'), changed: true);
}
