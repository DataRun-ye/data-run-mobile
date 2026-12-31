import 'package:reactive_forms/reactive_forms.dart';

/// R6 as a field error (scan-flow design 2.5): a code another row of the
/// record holds, as the record's codes of the field's repeat find it
/// (RowCodes). The record cannot be made final while two rows hold one
/// label; the person scans or types the right label, or deletes a row. The
/// value is never rewritten here.
class DuplicateCodeValidator extends Validator<dynamic> {
  DuplicateCodeValidator(this._rowHolding);

  /// The error's key; its value is the other row's number, counted from 1.
  static const errorKey = 'scannedCodeDuplicate';

  /// The row, by its number, other than the field's own, that holds the
  /// label of the value given; null for none.
  final int? Function(String value) _rowHolding;

  @override
  Map<String, dynamic>? validate(AbstractControl<dynamic> control) {
    final value = control.value;
    if (value is! String || value.isEmpty) return null;
    final row = _rowHolding(value);
    return row == null ? null : {errorKey: row};
  }
}
