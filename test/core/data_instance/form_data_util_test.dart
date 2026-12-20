import 'package:datarunmobile/core/data_instance/form_data_aggregator.dart';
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

  test('a field inside a nested repeat is read from every inner row', () {
    final data = {
      'houses': [
        {
          'rooms': [
            {'beds': 2},
            {'beds': 1},
          ],
        },
        {
          'rooms': [
            {'beds': 3},
          ],
        },
      ],
    };

    expect(FormDataUtil.getRawByPath(data, 'houses.rooms.beds'), [2, 1, 3]);
    expect(
      FormDataUtil.extractTemplateValue(data, [
        field('beds', 'IntegerZeroOrPositive', 'houses.rooms.beds')
      ])['houses.rooms.beds']!
          .value,
      6,
    );
  });

  group('a yes/no, true-only or boolean field', () {
    Object? valueOf(String type, Map<String, dynamic> data, String path) =>
        FormDataUtil.extractTemplateValue(
                data, [field('answer', type, path)])[path]!
            .value;

    for (final type in ['YesNo', 'TrueOnly', 'Boolean']) {
      test('inside a repeat counts the yes rows out of the rows ($type)', () {
        final data = {
          'rows': [
            {'answer': true},
            {'answer': false},
            {'answer': true},
            {'answer': null},
            {'answer': true},
          ],
        };

        expect(valueOf(type, data, 'rows.answer'),
            const TrueOfRows(trueRows: 3, rows: 5));
      });

      test('inside a repeat counts every row yes when all are yes ($type)', () {
        final data = {
          'rows': [
            {'answer': true},
            {'answer': true},
          ],
        };

        expect(valueOf(type, data, 'rows.answer'),
            const TrueOfRows(trueRows: 2, rows: 2));
      });

      test('outside repeats stays yes or no ($type)', () {
        expect(
            valueOf(
                type,
                {
                  'main': {'answer': true}
                },
                'main.answer'),
            isTrue);
        expect(
            valueOf(
                type,
                {
                  'main': {'answer': false}
                },
                'main.answer'),
            isFalse);
        expect(valueOf(type, {'main': {}}, 'main.answer'), isNull);
      });
    }

    test('inside a repeat with no rows has no value', () {
      expect(valueOf('YesNo', {'rows': []}, 'rows.answer'), isNull);
    });
  });
}
