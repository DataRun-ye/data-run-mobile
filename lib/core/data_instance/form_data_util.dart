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
      final path = ElementTreeService.getNamePath(template);
      final raw = getRawByPath(data, path!);
      Aggregation aggregation = template.aggregation ??
          Template.getDefaultAggregation(template.type) ??
          Aggregation.concat;
      final aggregationValue = FormDataAggregator.aggregate(raw, aggregation);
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

  /// Returns either:
  ///  - a single primitive (String, num, bool),
  ///  - or a List of primitives if we traversed a repeatable section.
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
        // propagate into each item
        current = current
            .map((item) => item is Map<String, dynamic> ? item[seg] : null)
            .toList();
      } else {
        // primitive at non-terminal segment: dead-end
        return null;
      }
    }

    return current;
  }
}
