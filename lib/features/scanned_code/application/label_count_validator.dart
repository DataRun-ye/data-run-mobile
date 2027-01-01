import 'package:reactive_forms/reactive_forms.dart';
import 'package:scanned_code/scanned_code.dart';

/// The count a label gives its row (D3): a bale's packed count, `(37)`;
/// 1 for a net; null for a bale whose code holds no count, as a typed one.
int? labelCountOf(NormalizedCode code) => switch (code.level) {
      CodeLevel.logisticUnit => int.tryParse(code.data('37') ?? ''),
      CodeLevel.tradeItem => 1,
      null => null,
    };

/// The count a bale's label carries, `(37)`, when [count] is over it (the
/// scan-flow design's rules across states, 2.2): an opened bale holds fewer
/// nets than its label says, never more. Null when [count] is within it,
/// when there is no count, or when [code] carries no `(37)`: a net's, a
/// bale typed as its number alone, or one counted through R4b's «كتابة
/// العدد», whose typed count is the only one.
int? countOverLabel(NormalizedCode? code, int? count) {
  final onLabel = int.tryParse(code?.data('37') ?? '');
  if (onLabel == null || count == null || count <= onLabel) return null;
  return onLabel;
}

/// [countOverLabel] as a field error of the count a scan fills, judged
/// against the code of its row ([_code]). The record cannot be made final
/// while a row's count is over its label; the person types the count
/// found, or scans the right label. The value is never rewritten here.
class LabelCountValidator extends Validator<dynamic> {
  LabelCountValidator(this._code);

  /// The error's key; its value is the label's count.
  static const errorKey = 'scannedCountOverLabel';

  /// The code of the count's row as it is now; null for none.
  final NormalizedCode? Function() _code;

  @override
  Map<String, dynamic>? validate(AbstractControl<dynamic> control) {
    final value = control.value;
    final onLabel = countOverLabel(_code(), value is int ? value : null);
    return onLabel == null ? null : {errorKey: onLabel};
  }
}
