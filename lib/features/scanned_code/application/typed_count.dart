import 'package:datarunmobile/core/form/element_template/field_template.entity.dart';
import 'package:datarunmobile/features/form_submission/application/element/form_element_validator/form_element_validator.dart';
import 'package:datarunmobile/features/scanned_code/application/label_count_validator.dart';
import 'package:datarunmobile/generated/l10n.dart';
import 'package:reactive_forms/reactive_forms.dart';
import 'package:scanned_code/scanned_code.dart';

/// What the person is told of [text], typed as the count a scan fills into
/// [countField] (`scan.fills.count`): a typed bale's in typed entry, an
/// opened bale's in the row sheet. The count field's own validators judge
/// it, and the record's bound by the row's [label] (LabelCountValidator),
/// their messages the form's; an empty box, or a count the field needs and
/// lacks, asks for the count. Null when the field takes it: [text],
/// trimmed, is then a whole number.
String? typedCountProblem(FieldTemplate countField, String text,
    {NormalizedCode? label}) {
  final trimmed = text.trim();
  if (trimmed.isEmpty) return S.current.scanCountRequired;
  final value = int.tryParse(trimmed);
  final control = FormControl<int>(
    value: value,
    validators: [
      ...FieldValidators.getValidators(countField),
      if (label != null) LabelCountValidator(() => label),
    ],
  );
  final errors = value == null ? {'number': true} : control.errors;
  if (errors.isEmpty) return null;
  final MapEntry(:key, value: error) = errors.entries.first;
  final message = validationMessages()[key];
  return key == 'required' || message == null
      ? S.current.scanCountRequired
      : message(error);
}
