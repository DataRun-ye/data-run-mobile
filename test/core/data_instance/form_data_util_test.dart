import 'package:datarunmobile/core/data_instance/form_data_aggregator.dart';
import 'package:datarunmobile/core/data_instance/form_data_util.dart';
import 'package:datarunmobile/core/form/element_template/field_template.entity.dart';
import 'package:datarunmobile/core/form/element_template/template.dart';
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
  // A section at [path]; its id and name are the path's last segment.
  Template section(String path, {bool repeatable = false}) {
    final segments = path.split('.');
    return Template.fromJsonFactory({
      'id': segments.last,
      'name': segments.last,
      'path': path,
      if (segments.length > 1) 'parent': segments[segments.length - 2],
      'repeatable': repeatable,
    });
  }

  test('a select field\'s value keeps the field\'s option set', () {
    final values = FormDataUtil.extractTemplateValue(
      {
        'main': {'workDay': 'd1'},
      },
      [field('workDay', 'SelectOne', 'main.workDay', optionSet: 'workDays')],
      sections: [section('main')],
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
      ], sections: [
        section('houses', repeatable: true),
        section('houses.rooms', repeatable: true),
      ])['houses.rooms.beds']!
          .value,
      6,
    );
  });

  group('a yes/no, true-only or boolean field', () {
    Object? valueOf(String type, Map<String, dynamic> data, String path) =>
        FormDataUtil.extractTemplateValue(data, [field('answer', type, path)],
                sections: [
                  section('main'),
                  section('rows', repeatable: true),
                ])[path]!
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
        sections: [section('members', repeatable: true)],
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
        sections: [section('main')],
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
    final sections = [
      section('invoice'),
      section('invoice.lines', repeatable: true),
    ];

    test('sums each choice apart, never across choices', () {
      final values = FormDataUtil.extractTemplateValue(
          data,
          [
            quantity(properties: {'summaryBy': 'category'}),
            category,
          ],
          sections: sections);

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
          data, [quantity(), category],
          sections: sections);

      expect(values['invoice.lines.qty01']!.value, 175);
    });

    test('naming no choice of its repeat is the plain sum', () {
      for (final by in ['missing', 'note']) {
        final values = FormDataUtil.extractTemplateValue(
            data,
            [
              quantity(properties: {'summaryBy': by}),
              category,
              note,
            ],
            sections: sections);
        expect(values['invoice.lines.qty01']!.value, 175, reason: by);
      }
    });

    test('the property survives the phone\'s own storage', () {
      final stored = FieldTemplate.fromJson(
          quantity(properties: {'summaryBy': 'category'}).toJson());

      expect(stored.properties['summaryBy'], 'category');
    });

    // A split number and its choice, in the section [parent] at
    // [parentPath], and the record's value for the number.
    List<FieldTemplate> splitFields(String parent, String parentPath) => [
          FieldTemplate.fromJson({
            'id': 'qty01',
            'name': 'quantity',
            'type': 'IntegerZeroOrPositive',
            'parent': parent,
            'path': '$parentPath.qty01',
            'properties': {'summaryBy': 'category'},
          }),
          FieldTemplate.fromJson({
            'id': 'cat01',
            'name': 'category',
            'type': 'SelectOne',
            'parent': parent,
            'path': '$parentPath.cat01',
            'optionSet': 'items',
          }),
        ];
    Object? splitValue(
            Map<String, dynamic> data, String parent, String parentPath,
            {List<Template>? within}) =>
        FormDataUtil.extractTemplateValue(
                data, splitFields(parent, parentPath),
                sections: within ?? sections)['$parentPath.qty01']!
            .value;

    test('lists the choices in the order the rows first hold them', () {
      final value = splitValue({
        'invoice': {
          'lines': [
            {'category': 'tags', 'quantity': 20},
            {'category': 'nets', 'quantity': 100},
            {'category': 'tags', 'quantity': 5},
          ],
        },
      }, 'lines', 'invoice.lines');

      expect((value as SplitSums).sums.keys, ['tags', 'nets']);
      expect(value.sums, {'tags': 25, 'nets': 100});
    });

    test(
        'inside a repeat inside a repeat, sums the inner rows of every outer '
        'row; an outer row without them adds nothing', () {
      expect(
        splitValue({
          'invoice': {
            'boxes': [
              {
                'lines': [
                  {'category': 'nets', 'quantity': 2},
                  {'category': 'tags', 'quantity': 1},
                ],
              },
              <String, dynamic>{},
              {
                'lines': [
                  {'category': 'nets', 'quantity': 3},
                ],
              },
            ],
          },
        }, 'lines', 'invoice.boxes.lines', within: [
          section('invoice'),
          section('invoice.boxes', repeatable: true),
          section('invoice.boxes.lines', repeatable: true),
        ]),
        const SplitSums(sums: {'nets': 5, 'tags': 1}, optionSet: 'items'),
      );
    });

    test(
        'in a plain section inside the row, sums the rows that hold it; a '
        'row without it adds nothing', () {
      expect(
        splitValue({
          'invoice': {
            'lines': [
              {
                'detail': {'category': 'nets', 'quantity': 4},
              },
              {
                'detail': {'category': 'nets', 'quantity': 6},
              },
              <String, dynamic>{},
            ],
          },
        }, 'detail', 'invoice.lines.detail', within: [
          ...sections,
          section('invoice.lines.detail'),
        ]),
        const SplitSums(sums: {'nets': 10}, optionSet: 'items'),
      );
    });

    test(
        'a row whose quantity is no number adds nothing; a choice stored as '
        'a number is its text; a row of no choice is the blank choice', () {
      expect(
        splitValue({
          'invoice': {
            'lines': [
              {'category': 'nets', 'quantity': '12'},
              {'category': 'tags', 'quantity': 3},
              {'category': 7, 'quantity': 1},
              {'category': null, 'quantity': 2},
              'not a row',
            ],
          },
        }, 'lines', 'invoice.lines'),
        const SplitSums(sums: {'tags': 3, '7': 1, '': 2}, optionSet: 'items'),
      );
    });

    test('no row holding a number is no split: the plain sum, none', () {
      for (final lines in [
        <Object?>[],
        [
          {'category': 'nets'},
        ],
        null,
      ]) {
        expect(
            splitValue({
              'invoice': {'lines': lines},
            }, 'lines', 'invoice.lines'),
            isNull,
            reason: '$lines');
      }
    });

    test('outside every repeat, no split: the number as the record holds it',
        () {
      expect(
          splitValue({
            'invoice': {'category': 'nets', 'quantity': 4},
          }, 'invoice', 'invoice'),
          4);
    });
  });

  group('a field\'s aggregation set in its properties', () {
    FieldTemplate field(
      String type, {
      String path = 'invoice.vno01',
      String parent = 'invoice',
      Map<String, dynamic>? properties,
    }) =>
        FieldTemplate.fromJson({
          'id': path.split('.').last,
          'name': 'value',
          'type': type,
          'parent': parent,
          'path': path,
          if (properties != null) 'properties': properties,
        });
    FieldTemplate line(Map<String, dynamic>? properties) =>
        field('IntegerZeroOrPositive',
            path: 'invoice.lines.qty01',
            parent: 'lines',
            properties: properties);
    final category = FieldTemplate.fromJson({
      'id': 'cat01',
      'name': 'category',
      'type': 'SelectOne',
      'parent': 'lines',
      'path': 'invoice.lines.cat01',
      'optionSet': 'items',
    });
    final lines = {
      'invoice': {
        'value': 120045,
        'lines': [
          {'category': 'nets', 'value': 12},
          {'category': 'tags', 'value': 15},
        ],
      },
    };

    test('none on a voucher number: shown as the record holds it', () {
      final voucher =
          field('IntegerPositive', properties: {'aggregation': 'none'});

      expect(voucher.aggregation, Aggregation.none);
      expect(FormDataUtil.valueOf(lines, voucher), 120045);
    });

    test('none inside a repeat: the rows\' values listed, never added', () {
      expect(
          FormDataUtil.valueOf(lines, line({'aggregation': 'none'})), '12,15');
    });

    test('none is never split by a choice either', () {
      final split = line({'aggregation': 'none', 'summaryBy': 'category'});

      expect(FormDataUtil.splitByOf(split, [split, category]), isNull);
      expect(
          FormDataUtil.extractTemplateValue(
                  lines, [split, category], sections: [
            section('invoice'),
            section('invoice.lines', repeatable: true),
          ])['invoice.lines.qty01']!
              .value,
          '12,15');
    });

    test('any other aggregation replaces the type\'s own', () {
      expect(FormDataUtil.valueOf(lines, line({'aggregation': 'max'})), 15);
      expect(FormDataUtil.valueOf(lines, line({'aggregation': 'count'})), 2);
    });

    test('without it, or naming no aggregation, the type\'s own, as before',
        () {
      for (final properties in [
        null,
        {'aggregation': 'total'},
        {'aggregation': 3},
      ]) {
        final quantity = line(properties);
        expect(quantity.aggregation, Aggregation.sum, reason: '$properties');
        expect(FormDataUtil.valueOf(lines, quantity), 27,
            reason: '$properties');
      }
    });

    test('its name is read in any case', () {
      expect(line({'aggregation': 'NONE'}).aggregation, Aggregation.none);
    });

    test('it survives the phone\'s own storage', () {
      final stored = FieldTemplate.fromJson(
          field('IntegerPositive', properties: {'aggregation': 'none'})
              .toJson());

      expect(stored.aggregation, Aggregation.none);
      expect(stored.properties['aggregation'], 'none');
    });
  });
}
