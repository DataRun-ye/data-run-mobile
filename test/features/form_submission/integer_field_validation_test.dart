import 'package:datarunmobile/app/di/injection.dart';
import 'package:datarunmobile/core/form/builder/form_element_builder.dart';
import 'package:datarunmobile/core/form/builder/form_element_control_builder.dart';
import 'package:datarunmobile/core/form/element_template/field_template.entity.dart';
import 'package:datarunmobile/core/form/element_template/template.dart';
import 'package:datarunmobile/core/form/ui/factories/hint_provider.dart';
import 'package:datarunmobile/core/form/ui/factories/hint_provider_impl.dart';
import 'package:datarunmobile/data/form_template_repository.dart';
import 'package:datarunmobile/database/app_database.dart';
import 'package:datarunmobile/database/shared/value_type.dart';
import 'package:datarunmobile/features/form_submission/application/configure_form_completion_dialog.dart';
import 'package:datarunmobile/features/form_submission/application/element/form_element.dart';
import 'package:datarunmobile/features/form_submission/application/element/form_element_validator/form_element_validator.dart';
import 'package:datarunmobile/features/form_submission/application/element/form_instance.dart';
import 'package:datarunmobile/features/form_submission/application/element/form_metadata.dart';
import 'package:datarunmobile/features/form_submission/application/field_context_registry.dart';
import 'package:datarunmobile/features/form_submission/application/form_widget_factory.dart';
import 'package:datarunmobile/features/form_submission/application/repeat_row_edit_session.dart';
import 'package:datarunmobile/features/form_submission/presentation/field/q_text_type_field.widget.dart';
import 'package:datarunmobile/features/form_submission/presentation/field/unsupported_field.widget.dart';
import 'package:datarunmobile/features/form_submission/presentation/widgets/form_completion_dialog.dart';
import 'package:datarunmobile/generated/l10n.dart';
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:reactive_forms/reactive_forms.dart';

import '../../support/records_harness.dart';

/// A number field's errors, and whether its record can be made final, by
/// the field's type, whether it is mandatory, its value, and where it is:
/// in the form's main section, in a repeat's row not open for editing, or
/// in a row open in its editor. The record is stored and opened as the
/// form flow opens one (the controls, the element graph,
/// bindControlReferences, resolveDependencies, evaluate). In the main
/// section and in a closed row, «ok» is the completion sheet offering to
/// make the record final; in an open row, it is the row editor letting the
/// row be saved. Every name and value is invented.
void main() {
  late AppDatabase db;
  var records = 0;

  setUpAll(() => S.load(const Locale('en')));

  setUp(() async {
    await appLocator.reset();
    db = AppDatabase(executor: NativeDatabase.memory(), userId: 'number-test');
    appLocator
      ..registerSingleton<AppDatabase>(db)
      ..registerSingleton<HintProvider>(const HintProviderImpl());
  });

  tearDown(() async {
    await db.close();
    await appLocator.reset();
  });

  /// A record of a form whose one field, «count» of [type], is in the main
  /// section or, [inRow], in the one row of the repeat «rows»; holding
  /// [value], or nothing when it is null.
  Future<_Record> open(String type,
      {required bool mandatory, required bool inRow, Object? value}) async {
    final formId = 'form${++records}';
    final recordId = 'rec$records';
    final form = await storeTestForm(db, formId, sections: [
      testSection('main', label: 'Main'),
      testSection('rows', repeatable: true, order: 2, label: 'Rows'),
    ], fields: [
      {
        ...testField('cnt01', 'count', type, inRow ? 'rows' : 'main', 'Count'),
        'mandatory': mandatory,
      },
    ]);
    final data = inRow
        ? {
            'rows': [
              {'_id': 'row00000001', if (value != null) 'count': value},
            ],
          }
        : {
            'main': {if (value != null) 'count': value},
          };
    await storeTestRecord(db,
        id: recordId, formId: formId, assignment: 'a-1', data: data);
    final repository = FormTemplateRepository.inMemory(formTemplateModel: form);
    final group =
        FormGroup(FormElementControlBuilder.formDataControls(repository, data));
    final root = Section(
      template: repository.rootSection,
      form: group,
      elements: FormElementBuilder.buildFormElements(group, repository,
          initialFormValue: data),
    )
      ..bindControlReferences()
      ..resolveDependencies()
      ..evaluate(emitEvent: false);
    return _Record(
      FormInstance(
        submissionId: recordId,
        entryStarted: DateTime(2026),
        enabled: true,
        form: group,
        rootSection: root,
        formFlatTemplate: repository,
        formMetadata:
            FormMetadata(formId: formId, versionUid: testVersionId(formId, 1)),
        fieldKeysRegistery: FieldContextRegistry(),
      ),
      inRow: inRow,
    );
  }

  /// The field's errors, then «ok» or «blocked».
  String outcome(_Record record, _Place place) {
    if (place == _Place.openRow) {
      final row = record.row!;
      record.instance.materializeRepeatItem(row);
      final session = RepeatRowEditSession(
        formInstance: record.instance,
        parent: record.rows,
        item: row,
        isNew: false,
      );
      return '${record.count.errors} ${session.isValid ? 'ok' : 'blocked'}';
    }
    final sheet = const ConfigureFormCompletionDialog()(record.root);
    final canBeFinal =
        sheet.mainButton.action == FormBottomDialogActionType.MarkAsFinal;
    return '${record.count.errors} ${canBeFinal ? 'ok' : 'blocked'}';
  }

  /// [type]'s outcome for each value in [values], optional then mandatory,
  /// at [place].
  Future<Map<String, String>> outcomes(
      String type, List<Object?> values, _Place place) async {
    final table = <String, String>{};
    for (final mandatory in [false, true]) {
      for (final value in values) {
        final record = await open(type,
            mandatory: mandatory, inRow: place != _Place.main, value: value);
        table['${mandatory ? 'mandatory' : 'optional'} ${value ?? 'empty'}'] =
            outcome(record, place);
        record.instance.dispose();
      }
    }
    return table;
  }

  const integerValues = <Object?>[null, 5, 0, -5];

  /// Each integer type's outcome, the same in each place.
  const integerOutcomes = <String, Map<String, String>>{
    'Integer': {
      'optional empty': '{number: nullValue} blocked',
      'optional 5': '{} ok',
      'optional 0': '{} ok',
      'optional -5': '{} ok',
      'mandatory empty': '{number: nullValue, required: true} blocked',
      'mandatory 5': '{} ok',
      'mandatory 0': '{} ok',
      'mandatory -5': '{} ok',
    },
    'IntegerPositive': {
      'optional empty':
          '{number: nullValue, min: {min: 1, actual: null}} blocked',
      'optional 5': '{} ok',
      'optional 0': '{min: {min: 1, actual: 0}} blocked',
      'optional -5': '{min: {min: 1, actual: -5}} blocked',
      'mandatory empty': '{number: nullValue, min: {min: 1, actual: null}, '
          'required: true} blocked',
      'mandatory 5': '{} ok',
      'mandatory 0': '{min: {min: 1, actual: 0}} blocked',
      'mandatory -5': '{min: {min: 1, actual: -5}} blocked',
    },
    'IntegerZeroOrPositive': {
      'optional empty':
          '{number: nullValue, min: {min: 0, actual: null}} blocked',
      'optional 5': '{} ok',
      'optional 0': '{} ok',
      'optional -5':
          '{number: unsignedNumber, min: {min: 0, actual: -5}} blocked',
      'mandatory empty': '{number: nullValue, min: {min: 0, actual: null}, '
          'required: true} blocked',
      'mandatory 5': '{} ok',
      'mandatory 0': '{} ok',
      'mandatory -5':
          '{number: unsignedNumber, min: {min: 0, actual: -5}} blocked',
    },
    'IntegerNegative': {
      'optional empty':
          '{number: nullValue, max: {max: -1, actual: null}} blocked',
      'optional 5': '{max: {max: -1, actual: 5}} blocked',
      'optional 0': '{max: {max: -1, actual: 0}} blocked',
      'optional -5': '{} ok',
      'mandatory empty': '{number: nullValue, max: {max: -1, actual: null}, '
          'required: true} blocked',
      'mandatory 5': '{max: {max: -1, actual: 5}} blocked',
      'mandatory 0': '{max: {max: -1, actual: 0}} blocked',
      'mandatory -5': '{} ok',
    },
  };

  for (final MapEntry(key: type, value: expected) in integerOutcomes.entries) {
    for (final place in _Place.values) {
      test('$type, ${place.label}: errors and whether it can be made final',
          () async {
        expect(await outcomes(type, integerValues, place), expected);
      });
    }
  }

  /// What the field holds as the person types, the same for each integer
  /// type: a text that is no whole number holds nothing, as an empty field.
  const typedValues = <String, int?>{
    '7': 7,
    '-7': -7,
    '2.5': null,
    'abc': null,
    '': null,
  };

  /// What a person sees on an IntegerPositive field in the main section as
  /// they type each text.
  const typedOutcomes = <String, String>{
    "optional '7'": '{} ok',
    "optional '-7'": '{min: {min: 1, actual: -7}} blocked',
    "optional '2.5'":
        '{number: nullValue, min: {min: 1, actual: null}} blocked',
    "optional 'abc'":
        '{number: nullValue, min: {min: 1, actual: null}} blocked',
    "optional ''": '{number: nullValue, min: {min: 1, actual: null}} blocked',
    "mandatory '7'": '{} ok',
    "mandatory '-7'": '{min: {min: 1, actual: -7}} blocked',
    "mandatory '2.5'": '{number: nullValue, min: {min: 1, actual: null}, '
        'required: true} blocked',
    "mandatory 'abc'": '{number: nullValue, min: {min: 1, actual: null}, '
        'required: true} blocked',
    "mandatory ''": '{number: nullValue, min: {min: 1, actual: null}, '
        'required: true} blocked',
  };

  for (final type in integerOutcomes.keys) {
    testWidgets(
        '$type, typed in its input: a text that is no whole number is '
        'held as nothing, and judged as an empty field', (tester) async {
      final typed = <String, Object?>{};
      final judged = <String, String>{};
      for (final mandatory in [false, true]) {
        late _Record record;
        await tester.runAsync(() async {
          record = await open(type, mandatory: mandatory, inRow: false);
        });
        appLocator.registerSingleton<FormInstance>(record.instance);
        await tester.pumpWidget(ProviderScope(
          child: MaterialApp(
            localizationsDelegates: const [S.delegate],
            home: Scaffold(body: QTextTypeField(element: record.count)),
          ),
        ));
        final control = record.instance.form.control('main.count');
        for (final text in typedValues.keys) {
          await tester.enterText(find.byType(TextField), text);
          await tester.pump();
          typed[text] = control.value;
          judged["${mandatory ? 'mandatory' : 'optional'} '$text'"] =
              outcome(record, _Place.main);
        }
        await tester.pumpWidget(const SizedBox());
        appLocator.unregister<FormInstance>();
        record.instance.dispose();
      }

      expect(typed, typedValues);
      for (final mandatory in ['optional', 'mandatory']) {
        expect(judged["$mandatory '2.5'"], judged["$mandatory ''"]);
        expect(judged["$mandatory 'abc'"], judged["$mandatory ''"]);
      }
      if (type == 'IntegerPositive') expect(judged, typedOutcomes);
    });
  }

  test(
      'a stored value that is no whole number: the record does not open, '
      'in the main section or in a row', () async {
    for (final inRow in [false, true]) {
      for (final value in [2.5, 'abc', '', '7']) {
        await expectLater(
            open('IntegerPositive',
                mandatory: false, inRow: inRow, value: value),
            throwsA(isA<TypeError>()),
            reason: '$value, ${inRow ? 'in a row' : 'in the main section'}');
      }
    }
  });

  test(
      'an empty optional integer field is stored as the field with no value, '
      'in the main section and in a row', () async {
    for (final inRow in [false, true]) {
      final record =
          await open('IntegerPositive', mandatory: false, inRow: inRow);
      await record.instance.saveFormData();
      final stored =
          (await db.dataInstancesDao.getById(record.instance.submissionId))!
              .formData!;
      final holder = inRow
          ? (stored['rows'] as List).single as Map
          : stored['main'] as Map;
      expect(holder.containsKey('count'), isTrue);
      expect(holder['count'], isNull);
      record.instance.dispose();
    }
  });

  group('Percentage', () {
    /// Its outcome, the same in each place. Its maxLength(100) refuses no
    /// number: 150 passes.
    const expected = {
      'optional empty': '{min: {min: 0, actual: null}} blocked',
      'optional 50.0': '{} ok',
      'optional 0.0': '{} ok',
      'optional -5.0': '{min: {min: 0, actual: -5.0}} blocked',
      'optional 150.0': '{} ok',
      'mandatory empty': '{min: {min: 0, actual: null}, required: true} '
          'blocked',
      'mandatory 50.0': '{} ok',
      'mandatory 0.0': '{} ok',
      'mandatory -5.0': '{min: {min: 0, actual: -5.0}} blocked',
      'mandatory 150.0': '{} ok',
    };

    for (final place in _Place.values) {
      test('${place.label}: errors and whether it can be made final', () async {
        expect(
            await outcomes(
                'Percentage', const [null, 50.0, 0.0, -5.0, 150.0], place),
            expected);
      });
    }

    test('the form has no input for it: it shows as unsupported', () async {
      final record = await open('Percentage', mandatory: false, inRow: false);

      expect(FieldFactory.fromType(record.count), isA<UnsupportedField>());
      record.instance.dispose();
    });
  });

  test(
      'of every type the form builds, the types whose own validators refuse '
      'an empty optional field', () {
    final refusing = <String, String>{};
    for (final type in ValueType.supportedFieldTypes) {
      final template = Template.fromJsonFactory({
        'id': 'fld00000001',
        'name': 'field',
        'path': 'main.fld00000001',
        'type': type.name,
        'mandatory': false,
      }) as FieldTemplate;
      final control = FormControl<dynamic>(
          validators: FieldValidators.getValidators(template));
      // A field of a number type holds no text, so never an empty one.
      for (final empty in [null, if (!type.isNumeric) '']) {
        control.updateValue(empty);
        if (control.hasErrors) {
          refusing['${type.name} ${empty == null ? 'null' : "''"}'] =
              '${control.errors}';
        }
      }
    }

    expect(refusing, {
      'Integer null': '{number: nullValue}',
      'IntegerPositive null':
          '{number: nullValue, min: {min: 1, actual: null}}',
      'IntegerNegative null':
          '{number: nullValue, max: {max: -1, actual: null}}',
      'IntegerZeroOrPositive null':
          '{number: nullValue, min: {min: 0, actual: null}}',
      'Percentage null': '{min: {min: 0, actual: null}}',
    });
  });
}

enum _Place {
  main('in the main section'),
  closedRow('in a row not open'),
  openRow('in a row open in its editor');

  const _Place(this.label);

  final String label;
}

class _Record {
  _Record(this.instance, {required bool inRow}) : _inRow = inRow;

  final FormInstance instance;
  final bool _inRow;

  Section get root => instance.formSection;

  RepeatSection get rows => root.element('rows') as RepeatSection;

  RepeatItemInstance? get row => _inRow ? rows.elements.single : null;

  FieldInstance<dynamic> get count => (_inRow
          ? row!.element('count')
          : (root.element('main') as Section).element('count'))
      as FieldInstance<dynamic>;
}
