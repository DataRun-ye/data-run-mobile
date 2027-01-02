import 'dart:async';

import 'package:datarunmobile/core/form/element_template/field_template.entity.dart';
import 'package:datarunmobile/core/form/element_template/get_item_local_string.dart';
import 'package:datarunmobile/core/form/element_template/scan_settings.dart';
import 'package:datarunmobile/core/form/element_template/template.dart';
import 'package:datarunmobile/core/logging/new_app_logging.dart';
import 'package:datarunmobile/data/form_template_repository.dart';
import 'package:datarunmobile/features/form_submission/application/element/form_element.dart';
import 'package:datarunmobile/features/form_submission/application/element/form_instance.dart';
import 'package:datarunmobile/features/scanned_code/application/entered_code.dart';
import 'package:datarunmobile/features/scanned_code/application/label_count_validator.dart';
import 'package:datarunmobile/features/scanned_code/application/row_codes.dart';
import 'package:datarunmobile/features/scanned_code/application/scan_fill_targets.dart';
import 'package:datarunmobile/features/scanned_code/application/scan_fills.dart';
import 'package:datarunmobile/database/shared/value_type.dart';
import 'package:flutter/foundation.dart';
import 'package:scanned_code/scanned_code.dart';

/// A row taken out of the repeat ([ScannedRows.remove]): where it stood and
/// what it held, to put it back ([ScannedRows.putBack]).
final class RemovedRow {
  const RemovedRow._(this.index, this.value);

  final int index;
  final Map<String, Object?> value;
}

/// The record's counts as the continuous scan shows them (scan-flow design
/// S1 and S11): the rows of each level, what their counts add up to, and
/// the count the record expects, when the form links one (Q2).
final class ScanTotals {
  const ScanTotals({
    required this.rowsByLevel,
    required this.counted,
    this.expected,
  });

  final Map<CodeLevel, int> rowsByLevel;

  /// The rows' counts added up.
  final int counted;

  /// The record's expected count; null when the form links none or it is
  /// left empty.
  final int? expected;

  int rowsAt(CodeLevel level) => rowsByLevel[level] ?? 0;

  /// What is still to count: positive when short, negative when over; null
  /// without an expected count.
  int? get shortBy => switch (expected) {
        final expected? => expected - counted,
        null => null,
      };
}

/// One repeat's rows as the continuous scan (scan-flow design 2.2) adds,
/// changes and removes them: each accepted label is a row at once
/// ([FormInstance.appendRow]: the code, its count, how it was entered),
/// saved at once as the row editor saves its row (design 2.5). No row
/// editor is built for a label. The record's duplicate check reads the
/// code set the record keeps ([FormInstance.rowCodes]).
///
/// The rows are the repeat's own, read each time: whatever changes them,
/// here, in the record's table or in the row editor, they are never a copy
/// the change left behind.
///
/// The saves run one after the other, in the order the changes were made:
/// a later save never lands before an earlier one.
class ScannedRows extends ChangeNotifier {
  ScannedRows._(
    this.form,
    this.repeat,
    this.codeField,
    this.targets,
    this.expectedField,
    ScannedCodeReader? reader,
  )   : _reader = reader ?? ScannedCodeReader(),
        _codes = form.rowCodes(repeat, codeField.id);

  /// The rows a continuous scan adds to [repeat], or null when the repeat
  /// cannot be scanned so: it holds no scanned-code field with scan
  /// settings, or that field's fills are refused ([FillsRefused]).
  static ScannedRows? of(FormInstance form, RepeatSection repeat,
      {ScannedCodeReader? reader}) {
    final templates = form.formFlatTemplate;
    final field = codeFieldOf(templates, repeat.template);
    if (field == null) return null;
    final targets = ScanFillTargets.of(templates, field);
    if (targets is! FillTargets) return null;
    return ScannedRows._(
      form,
      repeat,
      field,
      targets,
      _expectedFieldOf(form.formSection, field.scan!.expectedCount),
      reader,
    );
  }

  /// The scanned-code field with scan settings in the rows of [repeat]: in
  /// the row's section or a plain group inside it, never in a repeat
  /// nested deeper. The first in the version's order when it holds more
  /// than one (a choice: the design names one field per repeat).
  static FieldTemplate? codeFieldOf(
      FormTemplateRepository form, Template repeat) {
    final path = repeat.path;
    if (path == null) return null;
    final templates = form.rootsFlatLookupMap().values;
    final repeats = {
      for (final template in templates)
        if (template is! FieldTemplate &&
            template.repeatable &&
            template.path != null)
          template.path!,
    };
    for (final template in templates) {
      if (template is! FieldTemplate ||
          template.type != ValueType.ScannedCode ||
          template.scan == null) {
        continue;
      }
      final parts = (template.path ?? '').split('.');
      String? nearest;
      for (var end = parts.length - 1; end > 0; end--) {
        final at = parts.sublist(0, end).join('.');
        if (repeats.contains(at)) {
          nearest = at;
          break;
        }
      }
      if (nearest == path) return template;
    }
    return null;
  }

  /// Whether the continuous scan adds every row [repeat] can hold, so that
  /// the record's table offers no other way to add one (scan-flow design
  /// 2.2): the repeat can be scanned ([of]), and every row needs a code,
  /// its scan field mandatory with no rule to hide it, nor a group between
  /// it and the row. A hidden field is never mandatory, and a row without
  /// a code is one only the row editor adds.
  static bool addsEveryRow(FormTemplateRepository form, Template repeat) {
    final field = codeFieldOf(form, repeat);
    if (field == null ||
        !field.mandatory ||
        ScanFillTargets.of(form, field) is! FillTargets) {
      return false;
    }
    final row = repeat.path!;
    final path = field.path!;
    // The field, and each group between it and the row.
    bool holdsTheCode(Template template) => switch (template.path) {
          final at? =>
            at == path || (at.startsWith('$row.') && path.startsWith('$at.')),
          null => false,
        };
    return !form.rootsFlatLookupMap().values.any((template) =>
        holdsTheCode(template) &&
        (template.rules?.any((rule) => rule.ruleAction.action.isVisibility) ??
            false));
  }

  /// The field outside every repeat named [name]; null for none.
  static FieldInstance<dynamic>? _expectedFieldOf(Section root, String? name) {
    if (name == null) return null;
    for (final element in root.elements.values) {
      switch (element) {
        case FieldInstance<dynamic>() when element.template.name == name:
          return element;
        case Section():
          if (_expectedFieldOf(element, name) case final found?) return found;
        case FieldInstance<dynamic>() || RepeatSection():
          break;
      }
    }
    return null;
  }

  final FormInstance form;
  final RepeatSection repeat;

  /// The scanned-code field the scan fills, in each row.
  final FieldTemplate codeField;

  /// Where its fills write.
  final FillTargets targets;

  /// The header field that holds the expected count
  /// ([ScanSettings.expectedCount]); null when the form links none.
  final FieldInstance<dynamic>? expectedField;

  final ScannedCodeReader _reader;
  final RowCodes _codes;

  ScanSettings get settings => codeField.scan!;

  /// Called with a save that failed: the rows stay in the record, to be
  /// saved with it.
  void Function(Object error, StackTrace stackTrace)? onSaveError;

  final _read = <String, NormalizedCode?>{};
  Future<void> _saving = Future.value();

  /// The rows, in the repeat's order, as the repeat holds them now.
  List<RepeatItemInstance> get rows => repeat.elements;

  /// The rows' saves so far, done.
  Future<void> get saved => _saving;

  /// Tells the listeners that the rows changed out of here, as the row
  /// editor changes them: what shows them is built again.
  void refresh() => notifyListeners();

  /// [row]'s number, counted from 1 as the repeat's table numbers it; null
  /// for a row no longer in it.
  int? numberOf(RepeatItemInstance row) {
    final index = repeat.elements.indexWhere((each) => identical(each, row));
    return index < 0 ? null : index + 1;
  }

  /// The row, by its number, that holds [code]'s label already (R6), for
  /// the scan's check.
  int? duplicateRow(NormalizedCode code) => _codes.rowHolding(code);

  /// [row]'s code as stored, or null.
  String? valueOf(RepeatItemInstance row) =>
      switch (ScanFillScope.field(row, codeField.id)?.value) {
        final String value when value.isNotEmpty => value,
        _ => null,
      };

  /// [row]'s code, read; null for none, or a value that is no code.
  NormalizedCode? codeOf(RepeatItemInstance row) {
    final value = valueOf(row);
    if (value == null) return null;
    return _read.putIfAbsent(
        value,
        () => switch (_reader.readStored(value)) {
              CodeRead(:final code) => code,
              _ => null,
            });
  }

  FieldInstance<dynamic>? _countField(RepeatItemInstance row) =>
      switch (targets.countId) {
        final id? => ScanFillScope.field(row, id),
        null => null,
      };

  /// [row]'s count: its count field's, when the scan fills one, else its
  /// label's ([labelCountOf]); null for none.
  int? countOf(RepeatItemInstance row) {
    final field = _countField(row);
    if (field != null) {
      return switch (field.value) {
        final num value => value.toInt(),
        _ => null
      };
    }
    final code = codeOf(row);
    return code == null ? null : labelCountOf(code);
  }

  /// Whether the scan fills [row]'s count, which can then be changed (the
  /// row sheet's «العدد الموجود»).
  bool countsIn(RepeatItemInstance row) =>
      _countField(row) is FieldInstance<int>;

  /// How [row]'s code was entered, as its entry-method field holds it; null
  /// when the scan fills none.
  EntryMethod? methodOf(RepeatItemInstance row) =>
      switch (targets.entryMethodId) {
        final id? => EntryMethod.named(ScanFillScope.field(row, id)?.value),
        null => null,
      };

  /// The first field of [row] it needs and has no value for: shown, made
  /// mandatory, and empty (design 2.2, «ناقص»). Null when none.
  FieldInstance<dynamic>? missingIn(RepeatItemInstance row) => _missingIn(row);

  static FieldInstance<dynamic>? _missingIn(Section section) {
    for (final element in section.elements.values) {
      if (element.hidden) continue;
      switch (element) {
        case FieldInstance<dynamic>()
            when element.mandatory && _empty(element.value):
          return element;
        case Section():
          if (_missingIn(element) case final found?) return found;
        case FieldInstance<dynamic>() || RepeatSection():
          break;
      }
    }
    return null;
  }

  static bool _empty(Object? value) => switch (value) {
        null => true,
        final String text => text.trim().isEmpty,
        final Iterable<Object?> items => items.isEmpty,
        _ => false,
      };

  /// [field]'s name as the form shows it, without the mandatory mark.
  static String labelOf(FieldInstance<dynamic> field) =>
      getItemLocalString(field.template.label.unlockView,
          defaultString: field.name);

  /// The totals, as the counter and the record's line show them: over the
  /// rows as they are now, whatever changed them.
  ScanTotals get totals {
    final byLevel = <CodeLevel, int>{};
    var counted = 0;
    for (final row in repeat.elements) {
      if (codeOf(row)?.level case final level?) {
        byLevel[level] = (byLevel[level] ?? 0) + 1;
      }
      counted += countOf(row) ?? 0;
    }
    return ScanTotals(
      rowsByLevel: byLevel,
      counted: counted,
      expected: expected,
    );
  }

  /// The record's expected count, as its header field holds it now.
  int? get expected => switch (expectedField) {
        final field? when field.visible => switch (field.value) {
            final num value => value.toInt(),
            _ => null,
          },
        _ => null,
      };

  /// Adds [entered] as a row at the end of the repeat: its code, its count
  /// (a typed bale's, else the label's: `(37)`, or 1 for a net) and how it
  /// was entered, each where the scan's fills write; then saves it.
  RepeatItemInstance add(EnteredCode entered) {
    final code = entered.code;
    final values = <String, Object?>{codeField.id: code.value};
    if (targets.countId case final id?) {
      if (entered.count ?? labelCountOf(code) case final count?) {
        values[id] = count;
      }
    }
    if (targets.entryMethodId case final id?) {
      values[id] = entered.method.stableName;
    }
    final row = form.appendRow(repeat, values: values);
    repeat.elementControl.markAsTouched();
    notifyListeners();
    _save(row);
    return row;
  }

  /// Removes [row], and saves the record without it; what it held, to put
  /// it back.
  RemovedRow remove(RepeatItemInstance row) {
    final index = repeat.elements.indexWhere((each) => identical(each, row));
    if (index < 0) {
      throw ArgumentError.value(row, 'row', 'is no row of the repeat');
    }
    final removed = RemovedRow._(index, Map.of(row.retainedValue));
    form.removeRepeatedItems([row], repeat);
    notifyListeners();
    // Within the row gone: what a rule hides anywhere stays as stored.
    _save(row);
    return removed;
  }

  /// Puts [removed] back where it stood, and saves it.
  RepeatItemInstance putBack(RemovedRow removed) {
    final row = form.restoreRemovedRow(
        repeat, removed.index.clamp(0, repeat.elements.length), removed.value);
    notifyListeners();
    _save(row);
    return row;
  }

  /// Gives [row] the count [count] (an opened bale's, design T2), once the
  /// saves before it are done, and saves it with [save]: the screen's,
  /// which asks first about what a rule would then delete inside the row.
  /// When [save] does not save, the row keeps its count. Returns whether
  /// it saved.
  Future<bool> setCount(
    RepeatItemInstance row,
    int count, {
    Future<bool> Function(RepeatItemInstance row)? save,
  }) {
    final field = _countField(row);
    if (field is! FieldInstance<int>) {
      throw StateError('The scan fills no count in this repeat');
    }
    final done = Completer<bool>();
    _saving = _saving.then((_) async {
      final before = field.value;
      if (before == count) return done.complete(true);
      field.updateValue(count);
      field.mountedControl?.markAsDirty();
      repeat.elementControl.markAsDirty();
      notifyListeners();
      try {
        final saved = save == null
            ? await form.saveFormData(within: row).then((_) => true)
            : await save(row);
        if (!saved) {
          field.updateValue(before);
          notifyListeners();
        }
        done.complete(saved);
      } catch (error, stackTrace) {
        _failed(error, stackTrace);
        done.complete(false);
      }
    });
    return done.future;
  }

  void _save(RepeatItemInstance row) {
    _saving = _saving.then((_) async {
      try {
        await form.saveFormData(within: row);
      } catch (error, stackTrace) {
        _failed(error, stackTrace);
      }
    });
  }

  void _failed(Object error, StackTrace stackTrace) {
    logError('scanned code: a row\'s save failed; the record keeps the row',
        data: {'error': '$error'}, stackTrace: stackTrace);
    onSaveError?.call(error, stackTrace);
  }
}
