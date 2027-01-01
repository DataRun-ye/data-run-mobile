import 'package:reactive_forms/reactive_forms.dart';
import 'package:scanned_code/scanned_code.dart';

/// The count a label gives its row (D3): a bale's packed count, `(37)`;
/// 1 for a net; null for a bale whose code holds no count, as a typed one.
int? labelCountOf(NormalizedCode code) => switch (code.level) {
      CodeLevel.logisticUnit => int.tryParse(code.data('37') ?? ''),
      CodeLevel.tradeItem => 1,
      null => null,
    };

/// The count the label of [code] gives its row ([labelCountOf]) when
/// [count] is over it (the scan-flow design's rules across states, 2.2):
/// a bale's `(37)`, as an opened bale holds fewer nets than its label
/// says, never more; 1 for a net, a trade item with its serial, as its code
/// names one net. Null when [count] is within it, when there is no count,
/// or when the label gives none: a bale typed as its number alone, or one
/// counted through R4b's «كتابة العدد», whose typed count is the only one;
/// a class code, a GTIN alone, that names a kind and no one thing (the
/// field refuses it).
int? countOverLabel(NormalizedCode? code, int? count) {
  final onLabel = code == null ? null : labelCountOf(code);
  if (onLabel == null || count == null || count <= onLabel) return null;
  return onLabel;
}

/// [countOverLabel] as a field error of the count a scan fills, judged
/// against the code of its row ([_code]). The record cannot be made final
/// while a row's count is over its label; the person types the count
/// found, or scans the right label. The value is never rewritten here.
class LabelCountValidator extends Validator<dynamic> {
  LabelCountValidator(this._code);

  /// The error of a count over the `(37)` its label prints; its value is
  /// that count.
  static const errorKey = 'scannedCountOverLabel';

  /// The error of a net's count over 1: its label prints no count, so the
  /// person is told a net counts as one. Its value is 1.
  static const overOneErrorKey = 'scannedCountOverOne';

  /// The keys of this bound's errors.
  static const errorKeys = {errorKey, overOneErrorKey};

  /// The error of [count] beside [code]; null when the code bounds it not,
  /// or it is within.
  static Map<String, int>? errorOf(NormalizedCode? code, int? count) {
    final onLabel = countOverLabel(code, count);
    if (onLabel == null) return null;
    return {
      code?.level == CodeLevel.tradeItem ? overOneErrorKey : errorKey: onLabel,
    };
  }

  /// The code of the count's row as it is now; null for none.
  final NormalizedCode? Function() _code;

  @override
  Map<String, dynamic>? validate(AbstractControl<dynamic> control) {
    final value = control.value;
    return errorOf(_code(), value is int ? value : null);
  }
}
