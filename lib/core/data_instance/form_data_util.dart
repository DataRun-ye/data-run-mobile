import 'package:datarunmobile/core/data_instance/field_value.dart';
import 'package:datarunmobile/core/data_instance/form_data_aggregator.dart';
import 'package:datarunmobile/core/form/element_template/field_template.entity.dart';
import 'package:datarunmobile/core/form/element_template/template.dart';
import 'package:datarunmobile/core/form/template_util/element_tree_service.dart';

class FormDataUtil {
  static Map<String, FieldValue> extractTemplateValue(
      Map<String, dynamic> data, Iterable<Template> fields,
      {DateTime? createdAt}) {
    Map<String, FieldValue> formValues = {};

    for (final template in fields) {
      final aggregationValue = valueOf(data, template);
      formValues[template.path!] = FieldValue(
          id: template.id,
          name: template.name!,
          properties: template.properties.unlock,
          valueType: template.type!,
          appearance: (template as FieldTemplate).appearance,
          optionSet: template.optionSet,
          value: aggregationValue,
          createdAt: createdAt);
    }

    return formValues;
  }

  /// A record's value for [template], as the records table shows it: read
  /// at the field's name path in the record's [data], and aggregated over
  /// repeated rows by the field's aggregation (by default, by its type).
  static Object? valueOf(Map<String, dynamic> data, Template template) {
    final raw = getRawByPath(data, ElementTreeService.getNamePath(template)!);
    final aggregation = template.aggregation ??
        Template.getDefaultAggregation(template.type) ??
        Aggregation.concat;
    return FormDataAggregator.aggregate(raw, aggregation);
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
