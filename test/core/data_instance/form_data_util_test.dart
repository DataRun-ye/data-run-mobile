import 'package:datarunmobile/core/data_instance/form_data_aggregator.dart';
import 'package:datarunmobile/core/data_instance/form_data_util.dart';
import 'package:datarunmobile/core/form/element_template/field_template.entity.dart';
import 'package:datarunmobile/core/util/number_display.dart';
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

  group('a decimal number inside a repeat', () {
    num sumOf(List<num> values) => FormDataAggregator.aggregate(
        [for (final value in values) value], Aggregation.sum) as num;

    test('sums to the decimal the rows add up to, not a float artifact', () {
      expect(sumOf([0.1, 0.2]), 0.3);
      expect(sumOf([1.25, 2.5, 0.05]), 3.8);
      expect(sumOf([for (var i = 0; i < 10; i++) 0.1]), 1.0);
      expect(sumOf([0.333, 0.333, 0.334]), 1.0);
    });

    test('whole numbers stay whole', () {
      final sum = sumOf([2, 3, 4]);
      expect(sum, 9);
      expect(sum, isA<int>());
    });
  });

  group('a number shown in a table', () {
    test('a whole number shows no decimal point', () {
      expect(displayNumber(12), '12');
      expect(displayNumber(12.0), '12');
      expect(displayNumber(-3.0), '-3');
    });

    test('a decimal shows its own digits, without a float artifact', () {
      expect(displayNumber(2.5), '2.5');
      expect(displayNumber(0.1 + 0.2), '0.3');
      expect(displayNumber(1234.75), '1234.75');
      expect(displayNumber(0.125), '0.125');
    });
  });

  group('an age field', () {
    test('inside a repeat gives the earliest and latest date of birth', () {
      final values = FormDataUtil.extractTemplateValue(
        {
          'members': [
            {'born': '2010-06-01T00:00:00.000Z'},
            {'born': '1990-03-15T00:00:00.000Z'},
            {'born': '2001-11-30T00:00:00.000Z'},
          ],
        },
        [field('born', 'Age', 'members.born')],
      );

      expect(
        values['members.born']!.value,
        ValueRange<DateTime>(
          min: DateTime.parse('1990-03-15T00:00:00.000Z'),
          max: DateTime.parse('2010-06-01T00:00:00.000Z'),
        ),
      );
    });

    test('outside repeats stays the date of birth', () {
      final values = FormDataUtil.extractTemplateValue(
        {
          'main': {'born': '1990-03-15T00:00:00.000Z'},
        },
        [field('born', 'Age', 'main.born')],
      );

      expect(values['main.born']!.value, '1990-03-15T00:00:00.000Z');
    });
  });

  group('a number inside a repeat marked summaryBy a choice', () {
    FieldTemplate quantity({Map<String, dynamic>? properties}) =>
        FieldTemplate.fromJson({
          'id': 'qty01',
          'name': 'quantity',
          'type': 'IntegerZeroOrPositive',
          'parent': 'lines',
          'path': 'invoice.lines.qty01',
          if (properties != null) 'properties': properties,
        });
    final category = FieldTemplate.fromJson({
      'id': 'cat01',
      'name': 'category',
      'type': 'SelectOne',
      'parent': 'lines',
      'path': 'invoice.lines.cat01',
      'optionSet': 'items',
    });
    final note = FieldTemplate.fromJson({
      'id': 'not01',
      'name': 'note',
      'type': 'Text',
      'parent': 'lines',
      'path': 'invoice.lines.not01',
    });
    final data = {
      'invoice': {
        'lines': [
          {'category': 'nets', 'quantity': 100, 'note': 'a'},
          {'category': 'tags', 'quantity': 20, 'note': 'b'},
          {'category': 'nets', 'quantity': 50, 'note': 'a'},
          {'quantity': 5},
        ],
      },
    };

    test('sums each choice apart, never across choices', () {
      final values = FormDataUtil.extractTemplateValue(data, [
        quantity(properties: {'summaryBy': 'category'}),
        category,
      ]);

      expect(
        values['invoice.lines.qty01']!.value,
        const SplitSums(
          sums: {'nets': 150, 'tags': 20, '': 5},
          optionSet: 'items',
        ),
      );
    });

    test('without summaryBy is the plain sum, as before', () {
      final values = FormDataUtil.extractTemplateValue(
          data, [quantity(), category]);

      expect(values['invoice.lines.qty01']!.value, 175);
    });

    test('naming no choice of its repeat is the plain sum', () {
      for (final by in ['missing', 'note']) {
        final values = FormDataUtil.extractTemplateValue(data, [
          quantity(properties: {'summaryBy': by}),
          category,
          note,
        ]);
        expect(values['invoice.lines.qty01']!.value, 175, reason: by);
      }
    });

    test('the property survives the phone\'s own storage', () {
      final stored = FieldTemplate.fromJson(
          quantity(properties: {'summaryBy': 'category'}).toJson());

      expect(stored.properties['summaryBy'], 'category');
    });
  });
}
