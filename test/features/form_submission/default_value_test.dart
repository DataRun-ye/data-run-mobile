import 'package:datarunmobile/core/form/builder/form_element_builder.dart';
import 'package:datarunmobile/core/form/builder/form_element_control_builder.dart';
import 'package:datarunmobile/features/form_submission/application/element/form_element.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:reactive_forms/reactive_forms.dart';

import '../../dev/support/form_template_fixture.dart';

/// A field's `defaultValue`, which the server keeps as any JSON value
/// (FormDataElementConf.defaultValue is an Object): a new record's field
/// starts with it, in the type its input holds, or with none when it
/// cannot. Every value here is invented.
void main() {
  /// A new record of a form whose fields are [defaults]' (name: (type,
  /// default)).
  Map<String, Object?> newRecord(Map<String, (String, Object?)> defaults) {
    final repository = formRepositoryFromJson({
      'uid': 'defaults-form-v1',
      'name': 'Defaults',
      'versionUid': 'defaults-form-v1',
      'versionNumber': 1,
      'fields': [
        for (final MapEntry(key: name, value: (type, value))
            in defaults.entries)
          {
            'id': '$name-field',
            'name': name,
            'type': type,
            'defaultValue': value,
          },
      ],
      'sections': <Object?>[],
      'options': <Object?>[],
    });
    final group = FormGroup(
        FormElementControlBuilder.formDataControls(repository, const {}));
    Section(
      template: repository.rootSection,
      form: group,
      elements: FormElementBuilder.buildFormElements(group, repository,
          initialFormValue: const {}),
    ).bindControlReferences();
    return group.value;
  }

  test('a default of the input\'s own type is taken as it is', () {
    expect(
        newRecord({
          'count': ('Integer', 3),
          'weight': ('Number', 2.5),
          'consent': ('Boolean', true),
          'note': ('Text', 'none'),
        }),
        {'count': 3, 'weight': 2.5, 'consent': true, 'note': 'none'});
  });

  test(
      'a default of another JSON type is converted to the input\'s type, '
      'or left out', () {
    final values = newRecord({
      'count': ('Integer', '3'),
      'whole': ('IntegerPositive', 4.0),
      'weight': ('Number', 2),
      'share': ('Percentage', '12.5'),
      'consent': ('Boolean', 'true'),
      'agreed': ('YesNo', 'no idea'),
      'note': ('Text', 5),
      'flag': ('LongText', false),
      'odd': ('Text', {'any': 1}),
      'parts': ('Integer', [1, 2]),
    });

    expect(values, {
      'count': 3,
      'whole': 4,
      'weight': 2.0,
      'share': 12.5,
      'consent': true,
      'agreed': null,
      'note': '5',
      'flag': 'false',
      'odd': null,
      'parts': null,
    });
    expect(values['weight'], isA<double>());
  });
}
