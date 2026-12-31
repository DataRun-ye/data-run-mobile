import 'package:datarunmobile/app/di/injection.dart';
import 'package:datarunmobile/core/form/element_template/get_item_local_string.dart';
import 'package:datarunmobile/database/shared/form_option.dart';
import 'package:datarunmobile/features/form_submission/application/element/form_element.dart';
import 'package:datarunmobile/features/form_submission/application/element/form_element_validator/form_element_validator.dart';
import 'package:datarunmobile/features/form_submission/application/element/form_instance.dart';
import 'package:flutter/material.dart';
import 'package:reactive_forms/reactive_forms.dart';

/// A single choice the form records itself, the person never
/// (FormElementState.readOnly): its option's label in a read-only box, as
/// a read-only text field shows a value, with no options to pick from. A
/// value no option has shows as stored. The field's control stays as the
/// form holds it, its value saved and checked as any field's.
class QReadOnlyChoiceField extends StatefulWidget {
  const QReadOnlyChoiceField({super.key, required this.element});

  final FieldInstance<String> element;

  @override
  State<QReadOnlyChoiceField> createState() => _QReadOnlyChoiceFieldState();
}

class _QReadOnlyChoiceFieldState extends State<QReadOnlyChoiceField> {
  late final _optionLabel =
      _OptionLabelAccessor(() => widget.element.visibleOption);

  @override
  Widget build(BuildContext context) {
    final control = appLocator<FormInstance>()
        .form
        .control(widget.element.elementPath!) as FormControl<String>;
    return ReactiveTextField<String>(
      formControl: control,
      readOnly: true,
      valueAccessor: _optionLabel,
      validationMessages: validationMessages(),
      decoration: InputDecoration(
        errorMaxLines: 2,
        enabled: control.enabled,
        labelText: widget.element.label,
      ),
    );
  }
}

/// The label of the option a code names, in the app's language; the code
/// itself when no option has it. The box is never typed into: a text back
/// leaves the value as it is.
class _OptionLabelAccessor extends ControlValueAccessor<String, String> {
  _OptionLabelAccessor(this._options);

  final List<FormOption> Function() _options;

  @override
  String? modelToViewValue(String? modelValue) {
    if (modelValue == null) return null;
    for (final option in _options()) {
      if (option.code == modelValue) {
        return getItemLocalString(option.label, defaultString: option.name);
      }
    }
    return modelValue;
  }

  @override
  String? viewToModelValue(String? viewValue) => control?.value;
}
