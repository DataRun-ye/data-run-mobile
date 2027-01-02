part of 'form_element.dart';

class FieldInstance<T> extends FormElementInstance<T> {
  FieldInstance({
    required FieldElementState<T> elementProperties,
    required super.form,
    required super.template,
    T? initialValue,
    this.choiceFilter,
    this.sentCodes = SentCodes.none,
    this.scanSettingsRefused = false,
    Map<String, ValidationMessageFunction> validationMessages = const {},
  })  : _retainedValue = initialValue,
        super(elementState: elementProperties) {
    this.validationMessages.addAll(validationMessages);
  }

  final ChoiceFilter? choiceFilter;

  /// The record's codes as the form opened it that the server holds
  /// already, which a scanned-code field does not judge: in a row not open
  /// (its value checked by [_validateDormantValue]) as in its control.
  final SentCodes sentCodes;

  /// Whether this scanned-code field's scan settings are refused on this
  /// phone (ScanFillTargets): it judges no stored code then
  /// (FieldValidators.getValidators), in a row not open as in its control.
  final bool scanSettingsRefused;

  FieldTemplate get template => _template as FieldTemplate;

  @override
  bool get unsupported => !template.type.isSupportedField;

  @override
  Iterable<RuleAction> get elementRuleActions => template.validationRule == null
      ? super.elementRuleActions
      : super
          .elementRuleActions
          .where((action) => action.action != RuleActionType.Error);

  @override
  bool get usesRuleErrorValidator =>
      template.validationRule != null || super.usesRuleErrorValidator;

  FieldElementState<T> get elementState =>
      _elementState as FieldElementState<T>;

  final Map<String, ValidationMessageFunction> validationMessages = {};

  String? _activeValidationRuleError;

  T? _retainedValue;
  Map<String, dynamic>? _dormantValidationErrors;


  dynamic get defaultValue => template.defaultValue;

  List<String> get dependencies => {
        ...template.dependencies,
        ...?choiceFilter?.dependencies,
      }.toList();

  Object? _lastNotifiedControlValue = _uninitializedControlValue;
  static final Object _uninitializedControlValue = Object();

  /// Called after each new value this field takes, by an entry, a rule or
  /// a fill: the record's codes of a repeat (RowCodes) follow a scanned-code
  /// field in a row so. One listener at a time.
  VoidCallback? valueListener;

  @override
  T? reduceValue() => mountedControl?.value ?? _retainedValue;

  @override
  T? get retainedValue => mountedControl?.value ?? _retainedValue;

  @override
  Map<String, dynamic> _collectErrors(_FormValidationPass validationPass) {
    // An unsupported field's stored value is not validated either: in a
    // repeat's row not open for editing, its type's own validator (an
    // email's) would otherwise give it an error the person cannot mend.
    if (hidden || unsupported) {
      return const {};
    }

    final controlErrors =
        mountedControl?.errors ?? _validateDormantValue(validationPass);
    return <String, dynamic>{...controlErrors, ...ruleErrors};
  }

  @override
  FormControl<T>? get mountedControl {
    final control = super.mountedControl;
    return control is FormControl<T> ? control : null;
  }

  @override
  FormControl<T> get elementControl =>
      mountedControl ?? (throw FormControlNotFoundException());

  /// Whether [value] is one [updateValue] takes: none, or one of the
  /// field's own type.
  bool canHold(Object? value) => value == null || value is T;

  @override
  void updateValue(T? value,
      {bool updateParent = true, bool emitEvent = true}) {
    if (_sameValue(value, retainedValue)) {
      return;
    }

    _retainedValue = _copyRetainedValue(value);
    _invalidateDormantValidation();
    mountedControl?.updateValue(
      value,
      updateParent: updateParent,
      emitEvent: emitEvent,
    );
    _notifyControlValueChanged(value, emitEvent: emitEvent);
  }

  void handleControlValueChanged(T? value) {
    _retainedValue = _copyRetainedValue(value);
    _invalidateDormantValidation();
    _notifyControlValueChanged(value);
  }

  void _notifyControlValueChanged(T? value, {bool emitEvent = true}) {
    if (_sameValue(value, _lastNotifiedControlValue)) {
      return;
    }

    _lastNotifiedControlValue = value is List ? List.of(value) : value;
    valueListener?.call();
    notifySubscribers(emitEvent: emitEvent);
  }

  @override
  void captureMountedValues() {
    final control = mountedControl;
    if (control != null) {
      final value = control.value;
      _retainedValue = _copyRetainedValue(value);
      _invalidateDormantValidation();
    }
  }

  @override
  void onValidationStateChanged() => _invalidateDormantValidation();

  void _invalidateDormantValidation() {
    _dormantValidationErrors = null;
  }

  T? _copyRetainedValue(T? value) {
    if (template.type == ValueType.SelectMulti && value is Iterable) {
      return value.cast<String>().toList() as T;
    }
    return value;
  }

  Map<String, dynamic> _validateDormantValue(
    _FormValidationPass validationPass,
  ) {
    final cached = _dormantValidationErrors;
    if (cached != null) {
      return cached;
    }

    return _dormantValidationErrors = validationPass.validateDormantField(
      template,
      _retainedValue,
      mandatory: mandatory,
      sent: sentCodes,
      scanSettingsRefused: scanSettingsRefused,
    );
  }

  @override
  FormElementInstance<dynamic>? findElement(String path) => this;

  @override
  void forEachChild(
          void Function(FormElementInstance<dynamic> element) callback) =>
      <FormElementInstance<dynamic>>[];

  List<FormOption> get visibleOption => elementState.visibleOptions;

  @override
  // ignore: unnecessary_overrides
  void evaluate(
      {String? changedDependency,
      bool updateParent = true,
      bool emitEvent = true}) {
    super.evaluate(
        changedDependency: changedDependency,
        updateParent: updateParent,
        emitEvent: emitEvent);
    _evaluateValidationRule(
      updateParent: updateParent,
      emitEvent: emitEvent,
    );
    if (choiceFilter?.hasFilters == true) {
      _applyChoiceFilter(updateParent: updateParent, emitEvent: emitEvent);
    }
  }

  @override
  void restoreVisibilityAfterParentShown({
    bool updateParent = true,
    bool emitEvent = true,
  }) {
    super.restoreVisibilityAfterParentShown(
      updateParent: updateParent,
      emitEvent: emitEvent,
    );
    _evaluateValidationRule(
      updateParent: updateParent,
      emitEvent: emitEvent,
    );
    if (choiceFilter?.hasFilters == true) {
      _applyChoiceFilter(updateParent: updateParent, emitEvent: emitEvent);
    }
  }

  void _evaluateValidationRule({
    required bool updateParent,
    required bool emitEvent,
  }) {
    final validationRule = template.validationRule;
    if (validationRule == null) {
      return;
    }

    final error = validationRule.displayMessage;
    if (_activeValidationRuleError != null &&
        _activeValidationRuleError != error) {
      removeRuleError(
        _activeValidationRuleError!,
        updateParent: updateParent,
        emitEvent: emitEvent,
      );
    }

    if (visible && validationRule.evaluate(evalContext)) {
      _activeValidationRuleError = error;
      setRuleError(
        error,
        error,
        updateParent: updateParent,
        emitEvent: emitEvent,
      );
    } else {
      removeRuleError(
        error,
        updateParent: updateParent,
        emitEvent: emitEvent,
      );
      _activeValidationRuleError = null;
    }
  }

  void _applyChoiceFilter({
    required bool updateParent,
    required bool emitEvent,
  }) {
    final visibleOptions = choiceFilter!.evaluate(evalContext);
    logDebug('all field options: ${choiceFilter!.options.map((o) => o.name)}');
    logDebug('only result: ${visibleOptions.map((o) => o.name)}');

    if (!listEquals(elementState.visibleOptions, visibleOptions)) {
      updateStatus(
        elementState.copyWith(visibleOptions: visibleOptions),
        emitEvent: emitEvent,
      );
    }

    if (hidden) {
      return;
    }

    final retainedValue = _retainValueFromVisibleOptions(visibleOptions);
    if (!_sameValue(this.retainedValue, retainedValue)) {
      updateValue(
        retainedValue,
        updateParent: updateParent,
        emitEvent: emitEvent,
      );
    }
  }

  T? _retainValueFromVisibleOptions(List<FormOption> visibleOptions) {
    final currentValue = retainedValue;
    if (currentValue is List<String>) {
      return currentValue
          .map((selectedValue) =>
              findFormOptionByValue(visibleOptions, selectedValue)?.code)
          .whereType<String>()
          .toList() as T;
    }

    return findFormOptionByValue(visibleOptions, currentValue)?.code as T?;
  }

  bool _sameValue(Object? left, Object? right) {
    if (left is List && right is List) {
      return listEquals(left, right);
    }
    return left == right;
  }
}

class ReferenceFieldInstance extends FieldInstance<String> {
  ReferenceFieldInstance({
    required super.elementProperties,
    required super.form,
    required super.template,
    super.initialValue,
  });

  bool Function(ReferenceFieldInstance field)? _duplicateLookup;
  void Function()? _referenceStateChanged;
  FormControl<String>? _duplicateValidationControl;
  late final Validator<String> _duplicateValidator =
      _ReferenceDuplicateValidator(() => hasDuplicateValue);

  bool get hasDuplicateValue => _duplicateLookup?.call(this) ?? false;

  void configureReferenceValidation({
    required bool Function(ReferenceFieldInstance field) duplicateLookup,
    required void Function() onReferenceStateChanged,
  }) {
    _duplicateLookup = duplicateLookup;
    _referenceStateChanged = onReferenceStateChanged;
    _bindDuplicateValidator();
  }

  @override
  Map<String, dynamic> _collectErrors(_FormValidationPass validationPass) {
    final errors =
        Map<String, dynamic>.of(super._collectErrors(validationPass));
    if (visible && hasDuplicateValue) {
      errors[ReferenceValidationMessage.duplicate] = true;
    }
    return errors;
  }

  @override
  void bindControlReferences() {
    super.bindControlReferences();
    _bindDuplicateValidator();
  }

  void _bindDuplicateValidator() {
    final control = mountedControl;
    if (control != null && !identical(control, _duplicateValidationControl)) {
      _duplicateValidationControl = control;
      control.setValidators(
        [...control.validators, _duplicateValidator],
        autoValidate: true,
        updateParent: false,
        emitEvent: false,
      );
    }
  }

  @override
  void releaseControlReferences() {
    _duplicateValidationControl = null;
    super.releaseControlReferences();
  }

  @override
  void handleControlValueChanged(String? value) {
    final changed = _retainedValue != value;
    super.handleControlValueChanged(value);
    if (changed) {
      _referenceStateChanged?.call();
    }
  }

  @override
  void updateValue(
    String? value, {
    bool updateParent = true,
    bool emitEvent = true,
  }) {
    final changed = retainedValue != value;
    super.updateValue(
      value,
      updateParent: updateParent,
      emitEvent: emitEvent,
    );
    if (changed) {
      _referenceStateChanged?.call();
    }
  }

  @override
  void markAsHidden({bool updateParent = true, bool emitEvent = true}) {
    final wasVisible = visible;
    super.markAsHidden(updateParent: updateParent, emitEvent: emitEvent);
    if (wasVisible && hidden) {
      _referenceStateChanged?.call();
    }
  }

  @override
  void markAsVisible({bool updateParent = true, bool emitEvent = true}) {
    final wasHidden = hidden;
    super.markAsVisible(updateParent: updateParent, emitEvent: emitEvent);
    if (wasHidden && visible) {
      _referenceStateChanged?.call();
    }
  }

  void refreshReferenceValidation() {
    onValidationStateChanged();
    mountedControl?.updateValueAndValidity(
      updateParent: false,
      emitEvent: true,
    );
  }
}

class _ReferenceDuplicateValidator extends Validator<String> {
  _ReferenceDuplicateValidator(this._hasDuplicate);

  final bool Function() _hasDuplicate;

  @override
  Map<String, dynamic>? validate(AbstractControl<String> control) {
    if (control.value == null || !_hasDuplicate()) {
      return null;
    }
    return const <String, dynamic>{
      ReferenceValidationMessage.duplicate: true,
    };
  }
}

/// A scanned-code field. In a repeat's row, the record judges its code by
/// R6 ([judgeDuplicates], scan-flow design 2.5): a code another row holds
/// is an error of both rows' fields ([DuplicateCodeValidator]), in a row
/// open for editing (its control's validator) as in a row not open, and
/// the record cannot be made final while one remains. Whatever wrote the
/// code: a scan, typed entry, an undo, a discarded edit, a draft stored
/// with it.
class ScannedCodeFieldInstance extends FieldInstance<String> {
  ScannedCodeFieldInstance({
    required super.elementProperties,
    required super.form,
    required super.template,
    super.initialValue,
    super.sentCodes,
    super.scanSettingsRefused,
    this.countFieldId,
  });

  /// The id of the field beside it that its scans fill with a count
  /// (`fills.count`); null when they fill none. Its code bounds that count
  /// ([ScannedCountFieldInstance]), which is judged again as this field's
  /// code, or whether a rule hides it, changes.
  final String? countFieldId;

  /// The row, by its number, other than this field's, that holds the label
  /// of a value; null when none does, or the record judges none here.
  int? Function(String value)? _rowHolding;

  /// The control the duplicate validator was given to, while the row is
  /// open.
  FormControl<String>? _judgedControl;

  late final Validator<dynamic> _duplicateValidator =
      DuplicateCodeValidator((value) => _rowHolding?.call(value));

  /// The row, by its number, other than this field's, that holds this
  /// field's label (R6); null for none, for a field a rule hides, or where
  /// the record judges none.
  int? get duplicateRow {
    final rowHolding = _rowHolding;
    final value = _judgedControl?.value ?? _retainedValue;
    if (rowHolding == null || hidden || value == null || value.isEmpty) {
      return null;
    }
    return rowHolding(value);
  }

  /// The record judges this field's codes by R6, as [rowHolding] finds the
  /// other row that holds a label. Its control, once its row is open, is
  /// given the validator ([bindControlReferences]).
  void judgeDuplicates(int? Function(String value) rowHolding) {
    _rowHolding = rowHolding;
  }

  /// The rows that hold this field's label changed: its open control is
  /// validated again. A row not open is judged as its errors are read.
  void judgeDuplicateAgain() => _judgedControl?.updateValueAndValidity();

  @override
  Map<String, dynamic> _collectErrors(_FormValidationPass validationPass) {
    final errors = super._collectErrors(validationPass);
    final row = duplicateRow;
    if (row == null && !errors.containsKey(DuplicateCodeValidator.errorKey)) {
      return errors;
    }
    // As the rows hold the codes now, whatever the control last judged.
    return {
      for (final MapEntry(:key, :value) in errors.entries)
        if (key != DuplicateCodeValidator.errorKey) key: value,
      if (row != null) DuplicateCodeValidator.errorKey: row,
    };
  }

  @override
  void bindControlReferences() {
    super.bindControlReferences();
    if (_rowHolding == null) return;
    final control = mountedControl;
    if (control != null && !identical(control, _judgedControl)) {
      _judgedControl = control;
      control.setValidators(
        [...control.validators, _duplicateValidator],
        autoValidate: true,
        updateParent: false,
        emitEvent: false,
      );
    }
  }

  @override
  void releaseControlReferences() {
    _judgedControl = null;
    super.releaseControlReferences();
  }

  @override
  void _notifyControlValueChanged(String? value, {bool emitEvent = true}) {
    final changed = !_sameValue(value, _lastNotifiedControlValue);
    super._notifyControlValueChanged(value, emitEvent: emitEvent);
    if (changed) _judgeCountAgain();
  }

  @override
  void onValidationStateChanged() {
    super.onValidationStateChanged();
    _judgeCountAgain();
  }

  /// Has the count beside this field judged again by the code it holds now.
  void _judgeCountAgain() {
    final id = countFieldId;
    if (id == null) return;
    final scope = ScanFillScope.of(this);
    if (scope == null) return;
    if (ScanFillScope.field(scope, id)
        case final ScannedCountFieldInstance count) {
      count.judgeLabelAgain();
    }
  }
}

/// A count a scan fills (`fills.count`), beside the scanned-code field of
/// id [codeFieldId]: in its row, or in the record when that field does not
/// repeat. The field's code bounds it (scan-flow design 2.2) by the count
/// its label gives ([countOverLabel]): a bale's `(37)`, a net's 1. A count
/// over it is an error of this field ([LabelCountValidator]), in a row open
/// for editing (its control's validator) as in a row not open, and the
/// record cannot be made final while one remains. Whatever wrote the
/// count: the row sheet, the row editor, a draft stored with it. A bale's
/// code without `(37)`, or a code a rule hides, bounds nothing.
class ScannedCountFieldInstance extends FieldInstance<int> {
  ScannedCountFieldInstance({
    required super.elementProperties,
    required super.form,
    required super.template,
    super.initialValue,
    required this.codeFieldId,
  });

  /// The id of the scanned-code field whose scans fill this count.
  final String codeFieldId;

  static final _reader = ScannedCodeReader();

  /// The code last read, with the value it was read from.
  (String, NormalizedCode?)? _read;

  /// The control the bound's validator was given to, while the row is
  /// open.
  FormControl<int>? _judgedControl;

  late final Validator<dynamic> _labelValidator =
      LabelCountValidator(() => _label);

  /// The code beside this count, read; null when the field holds none, a
  /// rule hides it, or its value reads as no code.
  NormalizedCode? get _label {
    final scope = ScanFillScope.of(this);
    final field =
        scope == null ? null : ScanFillScope.field(scope, codeFieldId);
    final value = field?.value;
    if (field == null || field.hidden || value is! String || value.isEmpty) {
      return null;
    }
    if (_read case (final read, final code) when read == value) return code;
    final code = switch (_reader.readStored(value)) {
      CodeRead(:final code) => code,
      _ => null,
    };
    _read = (value, code);
    return code;
  }

  /// The bound's error of this count, as the code beside it reads now;
  /// null for none, or for a field a rule hides.
  Map<String, int>? get _overLabel =>
      hidden ? null : LabelCountValidator.errorOf(_label, value);

  /// The code beside this count, or whether a rule hides it, changed: its
  /// open control is validated again. A row not open is judged as its
  /// errors are read.
  void judgeLabelAgain() => _judgedControl?.updateValueAndValidity();

  @override
  Map<String, dynamic> _collectErrors(_FormValidationPass validationPass) {
    final errors = super._collectErrors(validationPass);
    final over = _overLabel;
    const keys = LabelCountValidator.errorKeys;
    if (over == null && !errors.keys.any(keys.contains)) return errors;
    // As the code beside it reads now, whatever the control last judged.
    return {
      for (final MapEntry(:key, :value) in errors.entries)
        if (!keys.contains(key)) key: value,
      ...?over,
    };
  }

  @override
  void bindControlReferences() {
    super.bindControlReferences();
    final control = mountedControl;
    if (control != null && !identical(control, _judgedControl)) {
      _judgedControl = control;
      control.setValidators(
        [...control.validators, _labelValidator],
        autoValidate: true,
        updateParent: false,
        emitEvent: false,
      );
    }
  }

  @override
  void releaseControlReferences() {
    _judgedControl = null;
    super.releaseControlReferences();
  }
}

class CalculatedFieldInstance<T> extends FieldInstance<T> {
  CalculatedFieldInstance({
    required super.elementProperties,
    required super.form,
    required super.template,
    super.initialValue,
    this.calculatedExpression,
  });

  final CalculatedExpression? calculatedExpression;

  List<String> get dependencies =>
      [...template.dependencies, ...template.calculationDependencies];

  @override
  // ignore: unnecessary_overrides
  void evaluate(
      {String? changedDependency,
      bool updateParent = true,
      bool emitEvent = true}) {
    super.evaluate(
        changedDependency: changedDependency,
        updateParent: updateParent,
        emitEvent: emitEvent);
    // if (calculatedExpression?.expression != null) {
    //   final result = calculatedExpression!.evaluate(evalContext);
    //   logDebug(
    //       'calculated field evaluation: ${name}, expression: ${calculatedExpression?.expression} ');
    //   final oldState = elementState.copyWith(); // clone
    //   final newState = elementState.copyWith(value: result);
    //   logDebug(
    //       '$name, calculate Field changed: ${oldState.value != newState.value},  ${oldState.value} => ${newState.value}');
    //   updateStatus(newState);
    //   elementControl.updateValue(newState.value);
    // }
  }
}

extension FormFieldModelExtensions<T> on FieldInstance<T> {
  TextInputType? get inputType {
    return switch (type) {
      ValueType.Text => TextInputType.text,
      ValueType.LongText => TextInputType.multiline,
      ValueType.Letter => TextInputType.text,
      ValueType.Number =>
        const TextInputType.numberWithOptions(decimal: true, signed: true),
      ValueType.UnitInterval =>
        const TextInputType.numberWithOptions(decimal: true),
      ValueType.Percentage => TextInputType.number,
      ValueType.IntegerNegative ||
      ValueType.Integer =>
        const TextInputType.numberWithOptions(signed: true),
      ValueType.IntegerPositive ||
      ValueType.IntegerZeroOrPositive =>
        TextInputType.number,
      ValueType.PhoneNumber => TextInputType.phone,
      ValueType.Email => TextInputType.emailAddress,
      ValueType.URL => TextInputType.url,
      _ => TextInputType.text
    };
  }

  /// What the box keeps as the person types or pastes; Arabic digits become
  /// 0-9. The keyboard alone lets other characters through, so an integer's
  /// box keeps digits only, and a leading minus when signed, as the
  /// platform's number field does; and refuses a number too large to hold.
  /// A decimal's box keeps one decimal point too, which the Arabic decimal
  /// separator or a typed comma becomes; and refuses a number past the
  /// largest decimal, or a 16th digit, past what a decimal holds as typed.
  /// In a paste, spaces, line breaks, invisible formatting characters, a
  /// comma and the Arabic thousands separator are dropped, and a paste the
  /// box would have to change otherwise is refused whole
  /// (NumberFieldInputFormatter). Any other box keeps all.
  List<TextInputFormatter> get inputFormatters => switch (type) {
        ValueType.IntegerPositive || ValueType.IntegerZeroOrPositive => [
            NumberFieldInputFormatter.unsigned
          ],
        ValueType.Integer || ValueType.IntegerNegative => [
            NumberFieldInputFormatter.signed
          ],
        ValueType.Number => [NumberFieldInputFormatter.decimal],
        _ => const [LatinDigitsInputFormatter()],
      };

  TextInputAction? get inputAction {
    return TextInputAction.none;
    // return when(
    //     keyboardActionType, <KeyboardActionType, TextInputAction Function()>{
    //   KeyboardActionType.NEXT: () => TextInputAction.next,
    //   KeyboardActionType.DONE: () => TextInputAction.done,
    //   KeyboardActionType.ENTER: () => TextInputAction.none,
    // });
  }

  int? get maxLength {
    switch (type) {
      case ValueType.Text:
        return 255;
      case ValueType.LongText:
      case ValueType.Letter:
        return 500;
      default:
        return null;
    }
  }

  int get maxLines {
    switch (type) {
      case ValueType.LongText:
      case ValueType.Letter:
        return 2;
      default:
        return 1;
    }
  }

  //
  TextInputAction? get textInputAction {
    // if (keyboardActionType != null) {
    //   return when(
    //       keyboardActionType, <KeyboardActionType, TextInputAction Function()>{
    //     KeyboardActionType.NEXT: () => TextInputAction.next,
    //     KeyboardActionType.DONE: () => TextInputAction.done,
    //     KeyboardActionType.ENTER: () => TextInputAction.none
    //   });
    // }
    return null;
  }
}
