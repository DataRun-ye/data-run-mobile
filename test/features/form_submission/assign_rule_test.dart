import 'dart:convert';

import 'package:datarunmobile/core/form/builder/form_element_builder.dart';
import 'package:datarunmobile/core/form/builder/form_element_control_builder.dart';
import 'package:datarunmobile/core/form/element_template/template.dart';
import 'package:datarunmobile/features/form_submission/application/element/form_element.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:reactive_forms/reactive_forms.dart';

import '../../dev/support/form_template_fixture.dart';

/// An Assign rule, as the server sends it (DataFieldRule: `expression`,
/// `action`, `message` and `assignedValue`, a String), through the stored
/// version and the form engine: when its expression holds, its field takes
/// the value in the type its input holds, as a field's `defaultValue` is
/// given; a value that cannot be one is left out. Every label, code and
/// value is invented.
void main() {
  /// A field of [type] with an Assign rule of [assignedValue] that applies
  /// once `trigger` is 'go', as the server sends it.
  Map<String, Object?> assigned(String name, String type, Object? value,
          {String? optionSet}) =>
      {
        'id': '$name-field',
        'name': name,
        'type': type,
        if (optionSet != null) 'optionSet': optionSet,
        'rules': [
          {
            'expression': "#{trigger} == 'go'",
            'action': 'Assign',
            'message': null,
            'assignedValue': value,
          },
        ],
      };

  /// The form's elements as the phone stores them and reads them back
  /// (Template.toJsonFactory, the database's JSON, fromJsonFactory).
  Map<String, Object?> stored(Map<String, Object?> element) =>
      jsonDecode(jsonEncode(Template.toJsonFactory(
              Template.fromJsonFactory(Map<String, dynamic>.from(element)))))
          as Map<String, Object?>;

  /// Builds a record of the form's [fields] from [initialValue], then
  /// answers `trigger` with 'go' and returns the record's values.
  Map<String, Object?> applyRules(List<Map<String, Object?>> fields,
      {Map<String, Object?> initialValue = const {}}) {
    final repository = formRepositoryFromJson({
      'uid': 'assign-form-v1',
      'name': 'Assign',
      'versionUid': 'assign-form-v1',
      'versionNumber': 1,
      'fields': [
        stored({'id': 'trigger-field', 'name': 'trigger', 'type': 'Text'}),
        for (final field in fields) stored(field),
      ],
      'sections': <Object?>[],
      'optionMap': {
        'os-parts': [
          for (final (order, code) in ['a', 'b', 'c'].indexed)
            {
              'id': 'opt-$code',
              'optionSet': 'os-parts',
              'code': code,
              'name': 'Part $code',
              'order': order,
            },
        ],
      },
    });
    final group = FormGroup(
        FormElementControlBuilder.formDataControls(repository, initialValue));
    final root = Section(
      template: repository.rootSection,
      form: group,
      elements: FormElementBuilder.buildFormElements(group, repository,
          initialFormValue: initialValue),
    )
      ..bindControlReferences()
      ..resolveDependencies()
      ..evaluate(emitEvent: false);
    (root.element('trigger') as FieldInstance<String>).updateValue('go');
    final values = {
      for (final element in root.elements.values)
        element.name!: element.retainedValue,
    };
    root.dispose();
    return values;
  }

  test(
      'an Assign rule\'s text value is given its field\'s type: a whole '
      'number, a decimal, a yes/no, a choice of the field\'s options, a date, '
      'a text', () {
    final values = applyRules([
      assigned('count', 'Integer', '3'),
      assigned('weight', 'Number', '2.5'),
      assigned('share', 'Percentage', '12'),
      assigned('consent', 'Boolean', 'true'),
      assigned('agreed', 'YesNo', 'false'),
      assigned('kind', 'SelectOne', 'b', optionSet: 'os-parts'),
      assigned('day', 'Date', '2026-05-02'),
      assigned('note', 'Text', '3'),
    ]);

    expect(values, {
      'trigger': 'go',
      'count': 3,
      'weight': 2.5,
      'share': 12.0,
      'consent': true,
      'agreed': false,
      'kind': 'b',
      'day': '2026-05-02',
      'note': '3',
    });
  });

  test(
      'a value its field cannot hold is left out, the field keeping its '
      'answer: no number, NaN or Infinity, a code none of its options holds, '
      'a date that does not parse; a multiple choice and a list entry take '
      'none until the server defines their format', () {
    final values = applyRules([
      assigned('count', 'Integer', 'many'),
      assigned('weight', 'Number', '2,5'),
      assigned('ratio', 'Number', 'NaN'),
      assigned('share', 'Percentage', 'Infinity'),
      assigned('consent', 'Boolean', 'maybe'),
      assigned('kind', 'SelectOne', 'zzz', optionSet: 'os-parts'),
      assigned('day', 'Date', 'not a date'),
      assigned('parts', 'SelectMulti', 'b', optionSet: 'os-parts'),
      assigned('both', 'SelectMulti', 'a,b', optionSet: 'os-parts'),
      assigned('owner', 'Reference', 'entry-1'),
    ], initialValue: {
      'count': 7,
      'weight': 1.5,
      'ratio': 0.5,
      'share': 40.0,
      'consent': false,
      'kind': 'a',
      'day': '2026-01-01',
      'parts': ['c'],
      'both': ['a'],
      'owner': 'entry-0',
    });

    expect(values, {
      'trigger': 'go',
      'count': 7,
      'weight': 1.5,
      'ratio': 0.5,
      'share': 40.0,
      'consent': false,
      'kind': 'a',
      'day': '2026-01-01',
      'parts': ['c'],
      'both': ['a'],
      'owner': 'entry-0',
    });
    expect(jsonEncode(values), isNotEmpty, reason: 'no NaN to save');
  });

  test('an Assign rule without a value does nothing: it clears no answer', () {
    final values = applyRules([
      assigned('note', 'Text', null),
      assigned('count', 'Integer', null),
    ], initialValue: {
      'note': 'kept',
      'count': 7,
    });

    expect(values, {'trigger': 'go', 'note': 'kept', 'count': 7});
  });
}
