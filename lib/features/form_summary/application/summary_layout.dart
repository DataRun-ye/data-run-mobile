import 'package:datarunmobile/core/data_instance/form_data_aggregator.dart';
import 'package:datarunmobile/core/data_instance/form_data_util.dart';
import 'package:datarunmobile/core/form/element_template/get_item_local_string.dart';
import 'package:datarunmobile/core/form/element_template/template.dart';
import 'package:datarunmobile/database/shared/form_template_model.dart';
import 'package:datarunmobile/database/shared/value_type.dart';

/// How a summary row adds up the record values of a marked field.
enum SummaryValueKind {
  /// A number: the sum of the records' values, each the sum of its rows.
  sum,

  /// An age: the youngest and the oldest, in years when each record was
  /// made.
  ageRange,

  /// A date: the earliest and the latest.
  dateRange,

  /// A yes/no: the rows that hold yes out of the rows, inside a repeat; the
  /// records that hold yes out of the records, outside.
  yesShare,
}

/// A field marked `showInSummary` that a summary row adds up.
class SummaryValueField {
  const SummaryValueField({
    required this.path,
    required this.kind,
    required this.label,
    this.inRepeat = false,
    this.splitBy,
    this.splitOptionSet,
  });

  /// The field's path in the form's latest version; a record's own version
  /// is read at the same path, as the records table does.
  final String path;
  final SummaryValueKind kind;
  final String label;

  /// The field lies inside a repeat, by the form's layout: a record
  /// without the repeat's rows holds no value of it, not one empty row.
  final bool inRepeat;

  /// For a number inside a repeat: the name of the choice of its repeat
  /// that its `summaryBy` property names. Its sum is then split by that
  /// choice, one column per choice, never added across choices.
  final String? splitBy;

  /// The choice's option set, where the split columns' labels and order
  /// come from.
  final String? splitOptionSet;
}

/// A repeat outside any other repeat that holds a marked field: a summary
/// row counts its rows.
class SummaryRepeat {
  const SummaryRepeat({required this.path, required this.label});

  /// The section's path, which is also where a record keeps its rows.
  final String path;
  final String label;
}

/// A field marked `showInSummary` outside any repeat whose value can group
/// records: a choice, a status, a yes/no, a date, a team or a place.
class SummaryKeyField {
  const SummaryKeyField({
    required this.path,
    required this.type,
    required this.label,
    this.optionSet,
  });

  final String path;
  final ValueType type;
  final String label;

  /// A choice's own option set, where its labels and order come from.
  final String? optionSet;

  /// The types whose value groups records. A multi-select would put one
  /// record in several groups; text and numbers are not groups.
  static bool groups(ValueType? type) =>
      type == ValueType.SelectOne ||
      type == ValueType.Progress ||
      type == ValueType.YesNo ||
      type == ValueType.Boolean ||
      type == ValueType.TrueOnly ||
      type == ValueType.Date ||
      type == ValueType.DateTime ||
      type == ValueType.Team ||
      type == ValueType.OrganisationUnit;
}

/// What a form's summary shows of its records, read from the metadata of
/// the form's latest version alone: no form or field is named in code.
class SummaryLayout {
  const SummaryLayout({
    required this.values,
    required this.repeats,
    this.keys = const [],
  });

  factory SummaryLayout.of(FormTemplateModel form) {
    final sections = {
      for (final section in form.sections)
        if (section.path != null) section.path!: section,
    };
    final values = <SummaryValueField>[];
    final repeats = <SummaryRepeat>[];
    final keys = <SummaryKeyField>[];

    for (final field in fieldsInFormOrder(form)) {
      if (!field.showInSummary || field.path == null) continue;
      if (SummaryKeyField.groups(field.type) &&
          outermostRepeat(field.path!, sections) == null) {
        keys.add(SummaryKeyField(
          path: field.path!,
          type: field.type!,
          label: labelOf(field),
          optionSet: field.optionSet,
        ));
      }
      final kind = _kindOf(field);
      if (kind == null) continue;
      final repeat = outermostRepeat(field.path!, sections);
      final splitBy = kind == SummaryValueKind.sum && repeat != null
          ? FormDataUtil.splitByOf(field, form.fields)
          : null;
      values.add(SummaryValueField(
        path: field.path!,
        kind: kind,
        label: labelOf(field),
        inRepeat: repeat != null,
        splitBy: splitBy?.name,
        splitOptionSet: splitBy?.optionSet,
      ));
      if (repeat != null && !repeats.any((r) => r.path == repeat.path)) {
        repeats.add(SummaryRepeat(path: repeat.path!, label: labelOf(repeat)));
      }
    }

    return SummaryLayout(values: values, repeats: repeats, keys: keys);
  }

  /// The marked fields a summary row adds up, in form order.
  final List<SummaryValueField> values;

  /// The repeats whose rows a summary row counts, in form order.
  final List<SummaryRepeat> repeats;

  /// The marked fields outside repeats that can group records, in form
  /// order.
  final List<SummaryKeyField> keys;

  /// The paths of the fields the summary pass reads.
  Set<String> get fieldPaths => {
        for (final value in values) value.path,
        for (final key in keys) key.path,
      };

  /// How a row adds up [field], or null when it does not. A field whose
  /// aggregation is `none` is never added up; a number is added up only
  /// when its records' values add up across records (a sum or a count of
  /// rows), never an average, a smallest or a largest value.
  static SummaryValueKind? _kindOf(Template field) {
    final type = field.type;
    if (type == null) return null;
    final aggregation = FormDataUtil.aggregationOf(field);
    if (aggregation == Aggregation.none) return null;
    if (type == ValueType.Age) return SummaryValueKind.ageRange;
    if (type.isNumeric) {
      return aggregation == Aggregation.sum || aggregation == Aggregation.count
          ? SummaryValueKind.sum
          : null;
    }
    if (type == ValueType.Date || type == ValueType.DateTime) {
      return SummaryValueKind.dateRange;
    }
    if (type.isBoolean || type == ValueType.YesNo) {
      return SummaryValueKind.yesShare;
    }
    return null;
  }
}

/// The form's fields in the order the form shows them.
List<Template> fieldsInFormOrder(FormTemplateModel form) {
  final fields = <Template>[];
  void walk(Iterable<Template> nodes) {
    for (final node in nodes) {
      if (node.type != null) {
        fields.add(node);
      } else {
        walk(node.children);
      }
    }
  }

  walk(form.elementTree);
  return fields;
}

/// The outermost repeatable section that holds the element at [path], or
/// null when no repeat holds it.
Template? outermostRepeat(String path, Map<String, Template> sectionsByPath) {
  final segments = path.split('.');
  for (var i = 1; i < segments.length; i++) {
    final section = sectionsByPath[segments.take(i).join('.')];
    if (section != null && section.repeatable) return section;
  }
  return null;
}

String labelOf(Template element) =>
    getItemLocalString(element.label.unlock, defaultString: element.name);
