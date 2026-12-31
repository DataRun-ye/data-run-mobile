import 'package:datarunmobile/core/form/element_template/scan_settings.dart';
import 'package:scanned_code/scanned_code.dart';

/// A code the user gave a scanned-code field, scanned or typed, with what
/// fills beside it: how it was entered, and a typed bale's count.
final class EnteredCode {
  const EnteredCode(this.code, this.method, {this.count});

  final NormalizedCode code;
  final EntryMethod method;

  /// The count typed for a bale, which a typed bale's code, `(00)` alone,
  /// does not hold; null for a scanned label, whose count is its own.
  final int? count;

  @override
  String toString() => 'EnteredCode($code, ${method.stableName}, $count)';
}
