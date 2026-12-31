import 'package:datarunmobile/core/data_instance/field_value.dart';
import 'package:datarunmobile/core/data_instance/form_data_aggregator.dart';
import 'package:datarunmobile/core/data_instance/record_rows.dart';
import 'package:datarunmobile/core/form/element_template/field_template.entity.dart';
import 'package:datarunmobile/core/form/element_template/template.dart';
import 'package:datarunmobile/core/form/template_util/element_tree_service.dart';
import 'package:datarunmobile/database/shared/value_type.dart';

class FormDataUtil {
  /// A record's value for each of [fields], as the records table shows it:
  /// its [valueOf]; for a number whose field names a choice of its own
  /// repeat ([splitByOf]), its [splitSums] over the record's rows, read
  /// with the version's [fields] and [sections], when the rows hold any.
  static Map<String, FieldValue> extractTemplateValue(
      Map<String, dynamic> data, Iterable<Template> fields,
      {required Iterable<Template> sections, DateTime? createdAt}) {
    Map<String, FieldValue> formValues = {};
    List<RecordRow>? rows;

    for (final template in fields) {
      final splitBy = splitByOf(template, fields);
      final aggregationValue = (splitBy == null
              ? null
              : splitSums(
                  rows ??= RecordRows.of(data,
                      fields: fields, sections: sections),
                  template,
                  splitBy)) ??
          valueOf(data, template);
      formValues[template.path!] = FieldValue(
          id: template.id,
          name: template.name!,
          properties: template.properties.unlock,
          valueType: template.type!,
          appearance: (template as FieldTemplate).appearance,
          optionSet: template.optionSet,
          value: aggregationValue,
          createdAt: createdAt,
          scan: template.scan);
    }

    return formValues;
  }

  /// A record's value for [template], as the records table shows it: read
  /// at the field's name path in the record's [data], and aggregated over
  /// repeated rows by the field's aggregation (by default, by its type).
  /// It is never split by a choice: see [splitSums].
  static Object? valueOf(Map<String, dynamic> data, Template template) {
    final raw = getRawByPath(data, ElementTreeService.getNamePath(template)!);
    return FormDataAggregator.aggregate(raw, aggregationOf(template));
  }

  /// The sum of [template]'s numbers over [rows], each choice of [splitBy]
  /// apart; a row without a choice is the blank choice. The choices come in
  /// the order the rows first hold them. Null when no row holds a number
  /// for [template]: a number outside every repeat has none.
  static SplitSums? splitSums(
    Iterable<RecordRow> rows,
    Template template,
    Template splitBy,
  ) {
    final byChoice = <String, List<num>>{};
    for (final row in rows) {
      final value = row.values[template.id];
      if (value is! num) continue;
      final choice = row.values[splitBy.id]?.toString() ?? '';
      byChoice.putIfAbsent(choice, () => []).add(value);
    }
    if (byChoice.isEmpty) return null;
    return SplitSums(
      sums: {
        for (final MapEntry(key: choice, value: values) in byChoice.entries)
          choice: FormDataAggregator.exactSum(values),
      },
      optionSet: splitBy.optionSet,
    );
  }

  /// How a record's value for [template] is aggregated over repeated rows:
  /// the field's own aggregation (its properties may set it), else its
  /// type's.
  static Aggregation aggregationOf(Template template) =>
      template.aggregation ??
      Template.getDefaultAggregation(template.type) ??
      Aggregation.concat;

  /// The field property that names, for a number inside a repeat, a
  /// select-one field of the same repeated section whose choices its sum is
  /// split by.
  static const summaryByProperty = 'summaryBy';

  /// The select-one field among [fields] that [template]'s `summaryBy`
  /// names: in the same section, by name. Null for a field that is not a
  /// number, has no such property, or names no select-one there; such a
  /// number sums its rows as before. Only a sum is split: a number whose
  /// aggregation is not [Aggregation.sum] (as `none`) has no split.
  static Template? splitByOf(Template template, Iterable<Template> fields) {
    final name = template.properties[summaryByProperty];
    if (name is! String ||
        template.type?.isNumeric != true ||
        aggregationOf(template) != Aggregation.sum) {
      return null;
    }
    for (final field in fields) {
      if (field.parent == template.parent &&
          field.name == name &&
          field.type == ValueType.SelectOne) {
        return field;
      }
    }
    return null;
  }

  /// Returns either:
  ///  - a single primitive (String, num, bool),
  ///  - or a List of primitives if we traversed a repeatable section: one
  ///    item per row; the rows of a nested repeat are flattened, so a field
  ///    inside nested repeats yields one item per innermost row.
  static dynamic getRawByPath(
    Map<String, dynamic> data,
    String path, {
    String delimiter = '.',
  }) {
    final segments = path.split(delimiter);
    dynamic current = data;

    for (final seg in segments) {
      if (current == null) return null;

      if (current is Map<String, dynamic>) {
        current = current[seg];
      } else if (current is List) {
        // propagate into each row
        current = _rows(current)
            .map((item) => item is Map<String, dynamic> ? item[seg] : null)
            .toList();
      } else {
        // primitive at non-terminal segment: dead-end
        return null;
      }
    }

    return current;
  }

  /// The rows of a repeat, with each nested repeat's rows in place of the
  /// list that holds them.
  static Iterable<dynamic> _rows(List<dynamic> rows) sync* {
    for (final row in rows) {
      if (row is List) {
        yield* _rows(row);
      } else {
        yield row;
      }
    }
  }
}
