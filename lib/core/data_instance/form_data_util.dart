import 'package:datarunmobile/core/data_instance/field_value.dart';
import 'package:datarunmobile/core/data_instance/form_data_aggregator.dart';
import 'package:datarunmobile/core/form/element_template/field_template.entity.dart';
import 'package:datarunmobile/core/form/element_template/template.dart';
import 'package:datarunmobile/core/form/template_util/element_tree_service.dart';
import 'package:datarunmobile/database/shared/value_type.dart';

class FormDataUtil {
  static Map<String, FieldValue> extractTemplateValue(
      Map<String, dynamic> data, Iterable<Template> fields,
      {DateTime? createdAt}) {
    Map<String, FieldValue> formValues = {};

    for (final template in fields) {
      final aggregationValue =
          valueOf(data, template, splitBy: splitByOf(template, fields));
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
  ///
  /// A number whose field names a choice of its own repeat (see
  /// [splitByOf]) gives the sum of each choice apart, a [SplitSums].
  static Object? valueOf(
    Map<String, dynamic> data,
    Template template, {
    Template? splitBy,
  }) {
    if (splitBy != null) {
      final split = _splitSums(data, template, splitBy);
      if (split != null) return split;
    }
    final raw = getRawByPath(data, ElementTreeService.getNamePath(template)!);
    return FormDataAggregator.aggregate(raw, aggregationOf(template));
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

  static SplitSums? _splitSums(
    Map<String, dynamic> data,
    Template template,
    Template splitBy,
  ) {
    final segments = ElementTreeService.getNamePath(template)!.split('.');
    if (segments.length < 2) return null;
    final rows =
        getRawByPath(data, segments.sublist(0, segments.length - 1).join('.'));
    if (rows is! List) return null;
    final byChoice = <String, List<num>>{};
    for (final row in _rows(rows)) {
      if (row is! Map) continue;
      final value = row[template.name];
      if (value is! num) continue;
      final choice = row[splitBy.name]?.toString() ?? '';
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
