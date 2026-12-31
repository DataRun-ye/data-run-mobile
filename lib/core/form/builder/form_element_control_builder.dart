import 'package:datarunmobile/core/form/element_template/field_template.entity.dart';
import 'package:datarunmobile/core/form/element_template/section_template.entity.dart';
import 'package:datarunmobile/core/form/element_template/template.dart';
import 'package:datarunmobile/database/shared/value_type.dart';
import 'package:datarunmobile/data/form_template_repository.dart';
import 'package:datarunmobile/features/form_submission/application/element/form_element_validator/form_element_validator.dart';
import 'package:datarunmobile/features/scanned_code/application/scan_fill_targets.dart';
import 'package:datarunmobile/features/scanned_code/application/sent_codes.dart';
import 'package:reactive_forms/reactive_forms.dart';

/// The form's controls, each with its field's validators. [SentCodes]
/// given here are the record's as the form opened it, which its scanned-code
/// fields do not judge (FieldValidators.getValidators).
class FormElementControlBuilder {
  static Map<String, AbstractControl<dynamic>> formDataControls(
      FormTemplateRepository formFlatTemplate, initialValue,
      {SentCodes sent = SentCodes.none}) {
    final Map<String, AbstractControl<dynamic>> controls = {};

    for (var element in formFlatTemplate.rootSection.children) {
      controls[element.name!] = createElementControl(formFlatTemplate, element,
          initialValue: initialValue?[element.name], sent: sent);
    }

    return controls;
  }

  static AbstractControl<dynamic> createElementControl(
      FormTemplateRepository formFlatTemplate, Template fieldTemplate,
      {initialValue, SentCodes sent = SentCodes.none}) {
    if (fieldTemplate is SectionTemplate) {
      if (fieldTemplate.repeatable) {
        return createRepeatFormArray(formFlatTemplate, fieldTemplate,
            initialValue: initialValue);
      }
      return createSectionFormGroup(formFlatTemplate, fieldTemplate,
          initialValue: initialValue, sent: sent);
    } else {
      return createFieldFormControl(
          formFlatTemplate, fieldTemplate as FieldTemplate,
          initialValue: initialValue, sent: sent);
    }
  }

  static FormGroup createSectionFormGroup<T>(
      FormTemplateRepository formFlatTemplate, SectionTemplate fieldTemplate,
      {dynamic initialValue, SentCodes sent = SentCodes.none}) {
    final Map<String, AbstractControl<dynamic>> controls = {};

    for (var childTemplate in fieldTemplate.children) {
      controls[childTemplate.name!] = createElementControl(
          formFlatTemplate, childTemplate,
          initialValue: initialValue?[childTemplate.name], sent: sent);
    }
    return FormGroup(controls);
  }

  static FormArray<Map<String, Object?>> createRepeatFormArray(
      FormTemplateRepository formFlatTemplate, SectionTemplate fieldTemplate,
      {dynamic initialValue}) {
    final formArray = FormArray<Map<String, Object?>>(
      (initialValue ?? [])
          .map<AbstractControl<Map<String, Object?>>>(
            (value) => FormControl<Map<String, Object?>>(
              value: Map<String, Object?>.from(value as Map),
            ),
          )
          .toList(),
    );

    return formArray;
  }

  static AbstractControl<dynamic> createFieldFormControl(
      FormTemplateRepository formFlatTemplate, FieldTemplate elementTemplate,
      {initialValue, SentCodes sent = SentCodes.none}) {
    // A field the form cannot build keeps its stored value as it is, with
    // no validator: the person cannot change it, so it never blocks a save.
    if (!elementTemplate.type.isSupportedField) {
      return FormControl<Object?>(value: initialValue);
    }
    final initValue = initialFieldValue(elementTemplate, initialValue);
    final validators = FieldValidators.getValidators(elementTemplate,
        sent: sent,
        scanSettingsRefused: elementTemplate.type == ValueType.ScannedCode &&
            ScanFillTargets.of(formFlatTemplate, elementTemplate)
                is FillsRefused);
    switch (elementTemplate.type) {
      case ValueType.Text:
      case ValueType.OrganisationUnit:
      case ValueType.Team:
      case ValueType.Age:
      case ValueType.Progress:
        return FormControl<String>(
          value: initValue,
          validators: validators,
        );
      case ValueType.Calculated:
        return FormControl<dynamic>(
          value: initValue,
          validators: validators,
        );
      case ValueType.LongText:
      case ValueType.Letter:
        return FormControl<String>(
          value: initValue,
          validators: validators,
        );
      case ValueType.FullName:
        return FormControl<String>(
          value: initValue,
          validators: validators,
        );
      case ValueType.Email:
        return FormControl<String>(
          value: initValue,
          validators: validators,
        );
      case ValueType.Boolean:
      case ValueType.TrueOnly:
      case ValueType.YesNo:
        return FormControl<bool>(
          value: initValue,
          validators: validators,
        );
      case ValueType.Date:
      case ValueType.DateTime:
      case ValueType.Time:
        return FormControl<String>(
          value: initValue,
          validators: validators,
        );
      case ValueType.Integer:
      case ValueType.IntegerPositive:
      case ValueType.IntegerNegative:
      case ValueType.IntegerZeroOrPositive:
        return FormControl<int>(
          value: initValue,
          validators: validators,
        );
      case ValueType.Number:
      case ValueType.Percentage:
        return FormControl<double>(
          value: initValue,
          validators: validators,
        );
      case ValueType.SelectOne:
        return FormControl<String>(
          value: initValue,
          validators: validators,
        );
      case ValueType.SelectMulti:
        return FormControl<List<String>>(
          value: initValue,
          validators: validators,
        );
      case ValueType.Reference:
        return FormControl<String>(value: initValue, validators: validators);
      case ValueType.ScannedCode:
        return FormControl<String>(
          value: initValue,
          validators: validators,
        );
      default:
        throw UnsupportedError(
            'Template: ${elementTemplate.name}, unsupported element type: ${elementTemplate.type}');
    }
  }

  static dynamic initialFieldValue(
    FieldTemplate elementTemplate,
    dynamic initialValue,
  ) {
    switch (elementTemplate.type) {
      case ValueType.SelectMulti:
        return initialValue == null
            ? <String>[]
            : initialValue is List
                ? initialValue.cast<String>()
                : <String>[initialValue];
      default:
        return initialValue ?? defaultFor(elementTemplate);
    }
  }

  /// The field's `defaultValue`, any JSON value as the server keeps it, in
  /// the type its input holds ([valueFor]).
  static Object? defaultFor(FieldTemplate elementTemplate) =>
      valueFor(elementTemplate, elementTemplate.defaultValue);

  /// [value], a value the form's definition gives a field (its
  /// `defaultValue`, any JSON value; an Assign rule's `assignedValue`, a
  /// text on the server), in the type the field's input holds: a whole
  /// number for an integer, a decimal for a number, a boolean for a
  /// yes/no, a list of choice codes for a multiple choice (a list's texts,
  /// or one text as one choice), a text for a text; none when it cannot
  /// be one (a text that is no number, an object, a list).
  static Object? valueFor(FieldTemplate elementTemplate, Object? value) {
    if (value == null) return null;
    switch (elementTemplate.type) {
      case ValueType.Integer:
      case ValueType.IntegerPositive:
      case ValueType.IntegerNegative:
      case ValueType.IntegerZeroOrPositive:
        return switch (value) {
          int() => value,
          num() when value == value.roundToDouble() => value.toInt(),
          String() => int.tryParse(value.trim()),
          _ => null,
        };
      case ValueType.Number:
      case ValueType.Percentage:
        return switch (value) {
          num() => value.toDouble(),
          String() => double.tryParse(value.trim()),
          _ => null,
        };
      case ValueType.Boolean:
      case ValueType.TrueOnly:
      case ValueType.YesNo:
        return switch (value) {
          bool() => value,
          String() => switch (value.trim().toLowerCase()) {
              'true' => true,
              'false' => false,
              _ => null,
            },
          _ => null,
        };
      case ValueType.SelectMulti:
        return switch (value) {
          List() when value.every((code) => code is String) =>
            value.cast<String>().toList(),
          String() => <String>[value],
          _ => null,
        };
      case ValueType.Calculated:
        return value;
      default:
        return switch (value) {
          String() => value,
          num() || bool() => '$value',
          _ => null,
        };
    }
  }
}
