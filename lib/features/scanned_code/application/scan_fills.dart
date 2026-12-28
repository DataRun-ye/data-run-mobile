import 'package:datarunmobile/core/form/element_template/scan_settings.dart';
import 'package:datarunmobile/data/form_template_repository.dart';
import 'package:datarunmobile/database/shared/value_type.dart';
import 'package:datarunmobile/features/form_submission/application/element/form_element.dart';
import 'package:datarunmobile/features/scanned_code/application/scan_fill_targets.dart';
import 'package:scanned_code/scanned_code.dart';

/// Where a scanned-code field's fills write (data-run-api's
/// `ScanSettingsValidator`): beside the field, in the row a scan fills when
/// the field repeats, a plain group inside the row included, or in the
/// record when it does not; never into a repeat nested deeper.
abstract final class ScanFillScope {
  /// The row [element] is in, or the record's root section when it is in
  /// none.
  static Section? of(FormElementInstance<dynamic> element) {
    var at = element.parentSection;
    while (at != null) {
      if (at is RepeatItemInstance) return at;
      final parent = at.parentSection;
      if (parent == null) return at is Section ? at : null;
      at = parent;
    }
    return null;
  }

  /// The field of id [id] in [scope], not looking inside its repeats.
  static FieldInstance<dynamic>? field(Section scope, String id) {
    for (final element in scope.elements.values) {
      switch (element) {
        case FieldInstance<dynamic>() when element.template.id == id:
          return element;
        case Section():
          if (field(element, id) case final found?) return found;
        case FieldInstance<dynamic>() || RepeatSection():
          break;
      }
    }
    return null;
  }

  /// The scanned-code fields in [scope], not looking inside its repeats.
  static Iterable<FieldInstance<String>> codeFields(Section scope) sync* {
    for (final element in scope.elements.values) {
      switch (element) {
        case FieldInstance<String>()
            when element.template.type == ValueType.ScannedCode:
          yield element;
        case Section():
          yield* codeFields(element);
        case FieldInstance<dynamic>() || RepeatSection():
          break;
      }
    }
  }
}

/// The count a label gives its row (D3): a bale's packed count, `(37)`;
/// 1 for a net; null for a bale whose code holds no count, as a typed one.
int? labelCountOf(NormalizedCode code) => switch (code.level) {
      CodeLevel.logisticUnit => int.tryParse(code.data('37') ?? ''),
      CodeLevel.tradeItem => 1,
      null => null,
    };

/// Writes what an accepted [code] fills beside [field] (scan-flow design
/// 1.4 and 1.5), into [targets]: its count, [count] when given (a typed
/// bale's), else the label's; and how it was entered.
void writeScanFills(
  FieldInstance<String> field,
  FillTargets targets,
  NormalizedCode code,
  EntryMethod method, {
  int? count,
}) {
  final scope = ScanFillScope.of(field);
  if (scope == null) return;
  if (targets.countId case final id?) {
    final value = count ?? labelCountOf(code);
    if (value != null) {
      if (ScanFillScope.field(scope, id) case final FieldInstance<int> target) {
        _fill(target, value);
      }
    }
  }
  if (targets.entryMethodId case final id?) {
    // A Text field and a SelectOne whose options are coded SCANNED and
    // TYPED hold the same value: the code.
    if (ScanFillScope.field(scope, id) case final FieldInstance<String> target) {
      _fill(target, method.stableName);
    }
  }
}

void _fill<T>(FieldInstance<T> target, T value) {
  target.updateValue(value);
  target.mountedControl?.markAsDirty();
}

/// The scanned-code field beside [countField] whose scans fill it with a
/// count, in [form]; null for none.
FieldInstance<String>? codeFieldCounting(
  FieldInstance<dynamic> countField,
  FormTemplateRepository form,
) {
  final scope = ScanFillScope.of(countField);
  if (scope == null) return null;
  for (final code in ScanFillScope.codeFields(scope)) {
    if (ScanFillTargets.of(form, code.template)
        case FillTargets(:final countId?) when countId == countField.template.id) {
      return code;
    }
  }
  return null;
}

/// The scanned-code field beside [methodField] whose scans fill it with how
/// the code was entered, in [form]; null for none.
FieldInstance<String>? codeFieldMarking(
  FieldInstance<dynamic> methodField,
  FormTemplateRepository form,
) {
  final scope = ScanFillScope.of(methodField);
  if (scope == null) return null;
  for (final code in ScanFillScope.codeFields(scope)) {
    if (ScanFillTargets.of(form, code.template) case FillTargets(
          :final entryMethodId?
        ) when entryMethodId == methodField.template.id) {
      return code;
    }
  }
  return null;
}

/// How [codeField]'s code was entered, as the field its settings fill with
/// it holds it; null when they name none, or it holds no method.
EntryMethod? entryMethodOf(
  FieldInstance<String> codeField,
  FormTemplateRepository form,
) {
  final scope = ScanFillScope.of(codeField);
  if (scope == null) return null;
  if (ScanFillTargets.of(form, codeField.template) case FillTargets(
        :final entryMethodId?
      )) {
    return EntryMethod.named(ScanFillScope.field(scope, entryMethodId)?.value);
  }
  return null;
}
