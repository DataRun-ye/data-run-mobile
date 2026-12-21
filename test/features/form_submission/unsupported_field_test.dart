import 'package:datarunmobile/core/form/builder/form_element_builder.dart';
import 'package:datarunmobile/core/form/builder/form_element_control_builder.dart';
import 'package:datarunmobile/core/form/element_template/field_template.entity.dart';
import 'package:datarunmobile/core/form/element_template/template.dart';
import 'package:datarunmobile/database/shared/value_type.dart';
import 'package:datarunmobile/features/form_submission/application/element/form_element.dart';
import 'package:datarunmobile/features/form_submission/application/form_widget_factory.dart';
import 'package:datarunmobile/generated/l10n.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:reactive_forms/reactive_forms.dart';

import '../../dev/support/form_template_fixture.dart';

/// A field the form cannot show: a type this app does not know (the
/// server's `Activity`, `Entity`, or one added later), or a known type the
/// form has no input for (a coordinate, an image, an email). The form opens,
/// the field shows «حقل غير مدعوم», and its stored value is kept. Every
/// value here is invented.
void main() {
  const stored = {
    'visit': 'first',
    'activity': 'Act0000001a',
    'location': '[44.2, 15.3]',
    'contact': 'someone@example.invalid',
  };

  Map<String, dynamic> form() => {
        'uid': 'unsupported-form-v1',
        'name': 'Unsupported fields',
        'versionUid': 'unsupported-form-v1',
        'versionNumber': 1,
        'fields': [
          for (final (name, type) in [
            ('visit', 'Text'),
            ('activity', 'Activity'),
            ('location', 'Coordinate'),
            ('contact', 'Email'),
          ])
            {
              'id': '$name-field',
              'name': name,
              'label': {'en': 'The $name', 'ar': 'ال$name'},
              'type': type,
              'mandatory': true,
            },
        ],
        'sections': <Object?>[],
        'options': <Object?>[],
      };

  test('a field type the app does not know is read as Unknown, not a section',
      () {
    final template = Template.fromJsonFactory({
      'id': 'activity-field',
      'name': 'activity',
      'path': 'main.activity-field',
      'type': 'Activity',
    });

    expect(template, isA<FieldTemplate>());
    expect(template.type, ValueType.Unknown);
  });

  test(
      'the form opens, every unsupported field keeps its stored value, '
      'and nothing unsupported blocks it', () {
    final repository = formRepositoryFromJson(form());
    final group = FormGroup(
        FormElementControlBuilder.formDataControls(repository, stored));
    final root = Section(
      template: repository.rootSection,
      form: group,
      elements: FormElementBuilder.buildFormElements(
        group,
        repository,
        initialFormValue: stored,
      ),
    )..bindControlReferences();

    expect(group.value, stored);
    for (final name in ['activity', 'location', 'contact']) {
      final field = root.element(name) as FieldInstance<dynamic>;
      expect(field.elementState.readOnly, isTrue, reason: name);
      expect(field.elementState.mandatory, isFalse, reason: name);
    }
    expect(group.control('location').valid, isTrue);
  });

  for (final (locale, title) in [
    (const Locale('ar'), 'حقل غير مدعوم'),
    (const Locale('en'), 'Unsupported field'),
  ]) {
    testWidgets(
        'an unsupported field shows its label and «حقل غير مدعوم» '
        '(${locale.languageCode})', (tester) async {
      final repository = formRepositoryFromJson(form());
      final group = FormGroup(
          FormElementControlBuilder.formDataControls(repository, stored));
      final root = Section(
        template: repository.rootSection,
        form: group,
        elements: FormElementBuilder.buildFormElements(
          group,
          repository,
          initialFormValue: stored,
        ),
      )..bindControlReferences();

      await tester.pumpWidget(MaterialApp(
        locale: locale,
        localizationsDelegates: const [
          S.delegate,
          GlobalMaterialLocalizations.delegate,
          GlobalWidgetsLocalizations.delegate,
          GlobalCupertinoLocalizations.delegate,
        ],
        supportedLocales: S.delegate.supportedLocales,
        home: Scaffold(
          body: Column(children: [
            for (final name in ['activity', 'location', 'contact'])
              FieldFactory.fromType(
                  root.element(name) as FieldInstance<dynamic>),
          ]),
        ),
      ));

      expect(tester.takeException(), isNull);
      expect(find.byKey(const ValueKey('unsupported-field')), findsNWidgets(3));
      expect(find.text(title), findsNWidgets(3));
    });
  }
}
