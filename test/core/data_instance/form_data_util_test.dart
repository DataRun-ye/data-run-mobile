import 'package:datarunmobile/core/data_instance/form_data_util.dart';
import 'package:datarunmobile/core/form/element_template/field_template.entity.dart';
import 'package:flutter_test/flutter_test.dart';

/// What the records table reads for each field of a record: one value per
/// record, aggregated over repeated rows.
///
/// Every form and value here is invented.
void main() {
  FieldTemplate field(String name, String type, String path,
          {String? optionSet}) =>
      FieldTemplate.fromJson({
        'id': name,
        'name': name,
        'type': type,
        'path': path,
        if (optionSet != null) 'optionSet': optionSet,
      });

  test('a select field\'s value keeps the field\'s option set', () {
    final values = FormDataUtil.extractTemplateValue(
      {
        'main': {'workDay': 'd1'},
      },
      [field('workDay', 'SelectOne', 'main.workDay', optionSet: 'workDays')],
    );

    expect(values['main.workDay']!.value, 'd1');
    expect(values['main.workDay']!.optionSet, 'workDays');
  });
}
