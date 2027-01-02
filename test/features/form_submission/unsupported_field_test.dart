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

  group('no rule makes an unsupported field block completion', () {
    const answered = "#{visit} == 'first'";
    const errorMessage = {'en': 'Not allowed', 'ar': 'غير مسموح'};

    /// [visit] (Text), the trigger; [unsupported] (Coordinate) under
    /// [rule], or with [validationRule].
    Map<String, dynamic> ruled({
      bool mandatory = true,
      Map<String, dynamic>? rule,
      Map<String, dynamic>? validationRule,
    }) =>
        {
          'uid': 'ruled-form-v1',
          'name': 'Ruled',
          'versionUid': 'ruled-form-v1',
          'versionNumber': 1,
          'fields': [
            {
              'id': 'visit-field',
              'name': 'visit',
              'label': {'en': 'The visit'},
              'type': 'Text',
            },
            {
              'id': 'location-field',
              'name': 'location',
              'label': {'en': 'The location'},
              'type': 'Coordinate',
              'mandatory': mandatory,
              if (rule != null) 'rules': [rule],
              if (validationRule != null) 'validationRule': validationRule,
            },
          ],
          'sections': <Object?>[],
          'options': <Object?>[],
        };

    /// A new record of the form, built as the form screen builds it
    /// (bindControlReferences, resolveDependencies, evaluate); then the
    /// visit answered, which the rule follows. The location has no value,
    /// and the person cannot give it one.
    ({FormGroup group, Section root, FieldInstance<dynamic> location})
        answerTheVisit(Map<String, dynamic> json) {
      final repository = formRepositoryFromJson(json);
      const before = <String, dynamic>{};
      final group = FormGroup(
          FormElementControlBuilder.formDataControls(repository, before));
      final root = Section(
        template: repository.rootSection,
        form: group,
        elements: FormElementBuilder.buildFormElements(
          group,
          repository,
          initialFormValue: before,
        ),
      )
        ..bindControlReferences()
        ..resolveDependencies()
        ..evaluate(emitEvent: false);
      (root.element('visit') as FieldInstance<String>).updateValue('first');
      return (
        group: group,
        root: root,
        location: root.element('location') as FieldInstance<dynamic>,
      );
    }

    void expectNothingBlocks(
        ({
          FormGroup group,
          Section root,
          FieldInstance<dynamic> location
        }) form) {
      expect(
          '${form.location.visible} ${form.location.mandatory} '
          '${form.location.errors} ${form.group.control('location').errors} '
          '${form.group.valid} ${form.root.hasErrors}',
          'true false {} {} true false',
          reason: 'visible, mandatory, its errors, its control\'s, the form '
              'valid, the form with errors');
      expect(form.location.label, 'The location');
    }

    test('a Show rule shows it, still not mandatory', () {
      final form = answerTheVisit(
          ruled(rule: {'expression': answered, 'action': 'Show'}));

      expectNothingBlocks(form);
    });

    test('a Mandatory rule does not make it mandatory', () {
      final form = answerTheVisit(ruled(
          mandatory: false,
          rule: {'expression': answered, 'action': 'Mandatory'}));

      expectNothingBlocks(form);
    });

    test('an Error rule gives it no error', () {
      final form = answerTheVisit(ruled(rule: {
        'expression': answered,
        'action': 'Error',
        'message': errorMessage,
      }));

      expectNothingBlocks(form);
    });

    test('its validation rule gives it no error', () {
      final form = answerTheVisit(ruled(validationRule: {
        'expression': answered,
        'validationMessage': errorMessage,
      }));

      expectNothingBlocks(form);
    });
  });

  test(
      'an unsupported field in a repeat\'s row not open for editing holds '
      'no error, whatever its value', () {
    final repository = formRepositoryFromJson({
      'uid': 'repeat-form-v1',
      'name': 'Repeat',
      'versionUid': 'repeat-form-v1',
      'versionNumber': 1,
      'fields': [
        {
          'id': 'contact-field',
          'name': 'contact',
          'parent': 'members-section',
          'label': {'en': 'The contact'},
          'type': 'Email',
          'mandatory': true,
        },
      ],
      'sections': [
        {
          'id': 'members-section',
          'name': 'members',
          'repeatable': true,
          'label': {'en': 'Members'},
        },
      ],
      'options': <Object?>[],
    });
    final stored = {
      'members': [
        {'_id': 'row00000001', 'contact': 'not an address'},
        {'_id': 'row00000002'},
      ],
    };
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
    )
      ..bindControlReferences()
      ..resolveDependencies()
      ..evaluate(emitEvent: false);

    final rows = (root.element('members') as RepeatSection).elements;
    expect(
        [
          for (final row in rows)
            (row.element('contact') as FieldInstance<dynamic>).errors,
        ],
        [{}, {}]);
    expect(root.hasErrors, isFalse);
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
