import 'package:datarunmobile/core/form/element_template/field_template.entity.dart';
import 'package:datarunmobile/core/form/element_template/scan_settings.dart';
import 'package:datarunmobile/core/form/element_template/template.dart';
import 'package:datarunmobile/core/logging/new_app_logging.dart';
import 'package:datarunmobile/data/form_template_repository.dart';
import 'package:datarunmobile/database/shared/value_type.dart';

/// The fields a scanned-code field's `fills` name, resolved once against
/// its form version, by id; or why the settings cannot be used.
sealed class ScanFillTargets {
  const ScanFillTargets();

  /// The field a typed bale's count goes to, whose rules typed entry keeps
  /// (typedCountProblem); null when the field fills none, or its fills are
  /// refused and it is entered into no more.
  FieldTemplate? get countField;

  static final _resolved = Expando<Map<String, ScanFillTargets>>();

  /// The targets of [field]'s fills in [form], resolved on first use; a
  /// refusal is logged then.
  static ScanFillTargets of(FormTemplateRepository form, FieldTemplate field) =>
      (_resolved[form] ??= {})[field.id] ??= switch (resolve(form, field)) {
        final FillsRefused refused => _logged(field, refused),
        final targets => targets,
      };

  static FillsRefused _logged(FieldTemplate field, FillsRefused refused) {
    logError('scanned code: `${field.name}` cannot be scanned: '
        '${refused.problems.join('; ')}');
    return refused;
  }

  static final _entryMethodIds = Expando<Set<String>>();

  /// Whether [field] is where a scanned-code field of [form] records how its
  /// code was entered: the field its `fills.entryMethod` names, its fills
  /// taken here ([FillTargets]). A scan and typed entry write it, the
  /// person never does: the scanned-code spec's D4 records it "in a
  /// read-only field", so the form builds it read-only. Fills refused
  /// ([FillsRefused]) fill nothing, and make nothing read-only.
  static bool recordsEntryMethod(
          FormTemplateRepository form, FieldTemplate field) =>
      (_entryMethodIds[form] ??= {
        for (final template in form.rootsFlatLookupMap().values)
          if (template is FieldTemplate &&
              template.type == ValueType.ScannedCode)
            if (of(form, template) case FillTargets(:final entryMethodId?))
              entryMethodId,
      })
          .contains(field.id);

  static final _countedBy = Expando<Map<String, String>>();

  /// The id of the scanned-code field of [form] whose scans fill [field]
  /// with a count: the field its `fills.count` names, its fills taken here
  /// ([FillTargets]); the first in the version's order when more than one
  /// does. Null when none does: fills refused ([FillsRefused]) fill no
  /// count, and bound none (LabelCountValidator).
  static String? countedBy(FormTemplateRepository form, FieldTemplate field) {
    final counted = _countedBy[form] ??= () {
      final byCount = <String, String>{};
      for (final template in form.rootsFlatLookupMap().values) {
        if (template is FieldTemplate &&
            template.type == ValueType.ScannedCode) {
          if (of(form, template) case FillTargets(:final countId?)) {
            byCount.putIfAbsent(countId, () => template.id);
          }
        }
      }
      return byCount;
    }();
    return counted[field.id];
  }

  /// Resolves [field]'s fills as data-run-api's publish check judges them
  /// (`ScanSettingsValidator`): each names a field of the form in the
  /// scanned field's repeat scope (its row, a plain group inside the row
  /// included, or the record when it does not repeat); `count` a number
  /// field that can hold a count; `entryMethod` a Text field, or a
  /// SelectOne whose option set holds options in use coded SCANNED and
  /// TYPED.
  static ScanFillTargets resolve(
    FormTemplateRepository form,
    FieldTemplate field,
  ) {
    final fills = field.scan?.fills;
    if (fills == null || fills.isEmpty) return const FillTargets();
    final templates = form.rootsFlatLookupMap().values;
    // Two fields of one name: the first in the version's order, as the
    // publish check takes it (its toMap keeps the first).
    final fieldsByName = <String, FieldTemplate>{};
    for (final template in templates) {
      if (template is FieldTemplate && template.name != null) {
        fieldsByName.putIfAbsent(template.name!, () => template);
      }
    }
    final sectionsByPath = {
      for (final template in templates)
        if (template is! FieldTemplate && template.path != null)
          template.path!: template,
    };
    final scope = _scopeOf(field, sectionsByPath);

    FieldTemplate? target(String setting, String? name, List<String> problems,
        String? Function(FieldTemplate) typeProblem) {
      if (name == null) return null;
      final where = 'fills.$setting';
      final found = fieldsByName[name];
      if (found == null) {
        problems.add('$where names `$name`, which is no field of this form');
        return null;
      }
      final targetScope = _scopeOf(found, sectionsByPath);
      if (targetScope != scope) {
        problems.add('$where names `$name`, which is ${_placeOf(targetScope)}:'
            ' a fill writes beside the scanned field, ${_placeOf(scope)}');
        return null;
      }
      if (typeProblem(found) case final problem?) {
        problems.add('$where names `$name`, $problem');
        return null;
      }
      return found;
    }

    final problems = <String>[];
    final count = target('count', fills.count, problems, (found) {
      if (_countTypes.contains(found.type)) return null;
      return 'whose type is ${found.type.name}: count needs a number field '
          'that can hold a count (${_countTypes.map((t) => t.name).join(', ')})';
    });
    final entryMethod =
        target('entryMethod', fills.entryMethod, problems, (found) {
      if (found.type == ValueType.Text) return null;
      if (found.type != ValueType.SelectOne) {
        return 'whose type is ${found.type.name}: entryMethod needs a Text '
            'field, or a SelectOne whose options are coded SCANNED and TYPED';
      }
      final optionSet = found.optionSet;
      if (optionSet == null) {
        return 'a SelectOne field without an option set';
      }
      final codes = {
        for (final option in form.optionMap[optionSet] ?? const [])
          if (!option.deleted) option.code,
      };
      final missing =
          EntryMethod.values.map((m) => m.stableName).where((c) => !codes.contains(c));
      if (missing.isEmpty) return null;
      return 'whose option set `$optionSet` has no option coded '
          '${missing.join(' and ')}';
    });
    if (problems.isNotEmpty) return FillsRefused(problems);
    return FillTargets(countField: count, entryMethodId: entryMethod?.id);
  }

  /// The types a counted quantity fits, as data-run-api's publish check
  /// takes them: the whole numbers that are never negative. Number and
  /// Integer are refused.
  static const _countTypes = {
    ValueType.IntegerPositive,
    ValueType.IntegerZeroOrPositive,
  };

  /// The path of [template]'s nearest repeated section, the section it is
  /// in or one that section is nested in; null when it is in none.
  static String? _scopeOf(
      Template template, Map<String, Template> sectionsByPath) {
    final parts = (template.path ?? '').split('.');
    for (var end = parts.length - 1; end > 0; end--) {
      final path = parts.sublist(0, end).join('.');
      if (sectionsByPath[path]?.repeatable ?? false) return path;
    }
    return null;
  }

  static String _placeOf(String? scope) => scope == null
      ? 'outside any repeated section'
      : 'in the rows of `$scope`';
}

/// The fills' target fields; null for a fill not set.
final class FillTargets extends ScanFillTargets {
  const FillTargets({this.countField, this.entryMethodId});

  /// The field the count goes to, whose rules a count typed for it keeps
  /// (typedCountProblem).
  @override
  final FieldTemplate? countField;

  String? get countId => countField?.id;
  final String? entryMethodId;
}

/// Fills a publish check refuses, with its problems: the field fills
/// nothing and cannot be scanned until the form is corrected.
final class FillsRefused extends ScanFillTargets {
  const FillsRefused(this.problems);

  final List<String> problems;

  @override
  FieldTemplate? get countField => null;

  @override
  String toString() => 'FillsRefused(${problems.join('; ')})';
}
