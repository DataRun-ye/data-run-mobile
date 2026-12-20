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
  });

  /// The field's path in the form's latest version; a record's own version
  /// is read at the same path, as the records table does.
  final String path;
  final SummaryValueKind kind;
  final String label;
}

/// A repeat outside any other repeat that holds a marked field: a summary
/// row counts its rows.
class SummaryRepeat {
  const SummaryRepeat({required this.path, required this.label});

  /// The section's path, which is also where a record keeps its rows.
  final String path;
  final String label;
}

/// What a form's summary shows of its records, read from the metadata of
/// the form's latest version alone: no form or field is named in code.
class SummaryLayout {
  const SummaryLayout({required this.values, required this.repeats});

  factory SummaryLayout.of(FormTemplateModel form) {
    final sections = {
      for (final section in form.sections)
        if (section.path != null) section.path!: section,
    };
    final values = <SummaryValueField>[];
    final repeats = <SummaryRepeat>[];

    for (final field in fieldsInFormOrder(form)) {
      if (!field.showInSummary || field.path == null) continue;
      final kind = _kindOf(field.type);
      if (kind == null) continue;
      values.add(SummaryValueField(
        path: field.path!,
        kind: kind,
        label: labelOf(field),
      ));
      final repeat = outermostRepeat(field.path!, sections);
      if (repeat != null && !repeats.any((r) => r.path == repeat.path)) {
        repeats.add(SummaryRepeat(path: repeat.path!, label: labelOf(repeat)));
      }
    }

    return SummaryLayout(values: values, repeats: repeats);
  }

  /// The marked fields a summary row adds up, in form order.
  final List<SummaryValueField> values;

  /// The repeats whose rows a summary row counts, in form order.
  final List<SummaryRepeat> repeats;

  /// The paths of the fields the summary pass reads.
  Set<String> get fieldPaths => {for (final value in values) value.path};

  static SummaryValueKind? _kindOf(ValueType? type) {
    if (type == null) return null;
    if (type == ValueType.Age) return SummaryValueKind.ageRange;
    if (type.isNumeric) return SummaryValueKind.sum;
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
