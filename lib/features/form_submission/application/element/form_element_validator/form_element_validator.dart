import 'package:datarunmobile/core/form/element_template/field_template.entity.dart';
import 'package:datarunmobile/database/shared/value_type.dart';
import 'package:datarunmobile/data/reference_uid.dart';
import 'package:datarunmobile/features/form_submission/application/element/form_element_validator/full_name_validator.dart';
import 'package:datarunmobile/features/form_submission/application/element/form_element_validator/future_date_policy.dart';
import 'package:datarunmobile/features/scanned_code/application/duplicate_code_validator.dart';
import 'package:datarunmobile/features/scanned_code/application/label_count_validator.dart';
import 'package:datarunmobile/features/scanned_code/application/sent_codes.dart';
import 'package:datarunmobile/features/scanned_code/application/stored_code_validator.dart';
import 'package:datarunmobile/generated/l10n.dart';
import 'package:reactive_forms/reactive_forms.dart';

class FieldValidators {
  static String ArReg1 =
      r'^[\u0621-\u064A]{2,}[ ]{1}[\u0621-\u064A]{2,}[ ]{1}[\u0621-\u064A]{2,}[ ]{1}[\u0621-\u064A]{2,}[ ]{0,1}[\u0621-\u064A]{0,}[ ]{0,1}$';

  /// [element]'s validators; [sent], the codes of the record as the form
  /// opened it that the server holds already, which a scanned-code field
  /// does not judge. A scanned-code field whose scan settings the phone
  /// refuses ([scanSettingsRefused], ScanFillTargets) judges no stored
  /// code: the person can neither scan nor type into it, so a code there
  /// could never be mended on the phone; it shows its settings are wrong
  /// and to tell the supervisor, and the upload judges the code.
  static List<Validator<dynamic>> getValidators(FieldTemplate element,
      {SentCodes sent = SentCodes.none, bool scanSettingsRefused = false}) {
    Set<Validator<dynamic>> validators = Set();

    // if (element.type == ValueType.FullName)
    //   validators.add(Validators.pattern(ArReg1));
    if (element.type == ValueType.FullName)
      validators.add(const ArEnFullNameValidator());

    if (element.mandatory) validators.add(const RequiredFieldValidator());
    if (element.type == ValueType.Email) validators.add(Validators.email);
    if (element.type == ValueType.Reference) {
      validators.add(const ReferenceUidValidator());
    }
    if (element.type == ValueType.ScannedCode && !scanSettingsRefused) {
      validators.add(StoredCodeValidator(element.scan, sent: sent.at(element)));
    }
    if (FutureDatePolicy.appliesTo(element)) {
      validators.add(const NoFutureDateValidator());
    }
    // A number's validators judge a value only: an empty field is
    // RequiredFieldValidator's to refuse, when the field is mandatory.
    if (element.type.isInteger)
      validators.add(Validators.number(allowNull: true));
    if (element.type == ValueType.IntegerZeroOrPositive)
      validators.addAll([
        Validators.number(allowNull: true, allowNegatives: false),
        _UnlessEmpty(Validators.min(0)),
      ]);
    if (element.type == ValueType.IntegerNegative)
      validators.add(_UnlessEmpty(Validators.max(-1)));
    if (element.type == ValueType.IntegerPositive)
      validators.add(_UnlessEmpty(Validators.min(1)));
    if (element.type == ValueType.Percentage)
      validators
          .addAll([_UnlessEmpty(Validators.min(0)), Validators.maxLength(100)]);
    return validators.toList();
  }
}

/// [_validator] on a control that holds a value; one that holds none passes.
/// For the package's validators with no `allowNull` (min, max), which
/// refuse an empty control.
class _UnlessEmpty extends Validator<dynamic> {
  const _UnlessEmpty(this._validator);

  final Validator<dynamic> _validator;

  @override
  Map<String, dynamic>? validate(AbstractControl<dynamic> control) =>
      control.value == null ? null : _validator.validate(control);
}

class ReferenceUidValidator extends Validator<dynamic> {
  const ReferenceUidValidator();

  @override
  Map<String, dynamic>? validate(AbstractControl<dynamic> control) {
    final value = control.value;
    if (value == null || value.isEmpty || ReferenceUid.isValid(value)) {
      return null;
    }
    return const <String, dynamic>{
      ReferenceValidationMessage.invalidUid: true,
    };
  }
}

class RequiredFieldValidator extends RequiredValidator {
  const RequiredFieldValidator();

  @override
  Map<String, dynamic>? validate(AbstractControl<dynamic> control) {
    final value = control.value;
    if (value is Iterable && value.isEmpty) {
      return <String, dynamic>{ValidationMessage.required: true};
    }

    return super.validate(control);
  }
}

class RuleErrorsValidator extends Validator<dynamic> {
  RuleErrorsValidator(this._errors);

  final Map<String, dynamic> Function() _errors;

  @override
  Map<String, dynamic>? validate(AbstractControl<dynamic> control) {
    final errors = _errors();
    return errors.isEmpty ? null : Map<String, dynamic>.of(errors);
  }
}

Map<String, ValidationMessageFunction> validationMessages() => {
      // 'pattern': (error) => S.current.fullNameIsRequired,
      'fullName': (error) {
        if (error == 'invalidCharacters') return S.current.pleaseUseLettersOnly;
        if (error == 'tooFewParts')
          return S.current.pleaseEnterAtLeastFourNameParts;
        return S.current.fullNameIsRequired;
      },
      'required': (error) => S.current.thisFieldIsRequired,
      'email': (error) => S.current.pleaseEnterAValidEmailAddress,
      'number': (error) => S.current.enterAValidNumber,
      'min': (error) =>
          S.current.valueMustBeGreaterThanOrEqualToError(_bound(error, 'min')),
      'max': (error) =>
          S.current.valueMustBeLessThanOrEqualToError(_bound(error, 'max')),
      'maxLength': (error) => S.current
          .maximumAllowedLengthIsError(_bound(error, 'requiredLength')),
      ReferenceValidationMessage.invalidUid: (error) =>
          S.current.referenceUidInvalid,
      ReferenceValidationMessage.duplicate: (error) =>
          S.current.referenceAlreadySelected,
      FutureDatePolicy.errorKey: (error) => S.current.dateAfterToday,
      StoredCodeValidator.errorKey: (error) => S.current.scanStoredCodeRefused,
      DuplicateCodeValidator.errorKey: (error) =>
          S.current.scanDuplicateInRow('$error'),
      LabelCountValidator.errorKey: (error) =>
          S.current.scanCountOverLabel('$error'),
      LabelCountValidator.overOneErrorKey: (error) =>
          S.current.scanCountOverOne,
    };

/// The bound a min, max or maxLength error holds the value to.
/// reactive_forms reports these errors as maps: `{'min': 1, 'actual': 0}`,
/// `{'max': -1, 'actual': 5}`, `{'requiredLength': 3, 'actualLength': 4}`.
/// An error without the bound under [key] is shown as it is.
Object _bound(Object error, String key) {
  if (error is Map && error[key] != null) return error[key] as Object;
  return error;
}
