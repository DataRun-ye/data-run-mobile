import 'package:datarunmobile/app/di/injection.dart';
import 'package:datarunmobile/core/form/builder/form_element_builder.dart';
import 'package:datarunmobile/core/form/builder/form_element_control_builder.dart';
import 'package:datarunmobile/core/form/ui/factories/hint_provider.dart';
import 'package:datarunmobile/core/form/ui/factories/hint_provider_impl.dart';
import 'package:datarunmobile/data/form_template_repository.dart';
import 'package:datarunmobile/database/app_database.dart';
import 'package:datarunmobile/features/form_submission/application/element/form_element.dart';
import 'package:datarunmobile/features/form_submission/application/element/form_instance.dart';
import 'package:datarunmobile/features/form_submission/application/element/form_metadata.dart';
import 'package:datarunmobile/features/form_submission/application/field_context_registry.dart';
import 'package:datarunmobile/features/form_submission/application/repeat_row_edit_session.dart';
import 'package:datarunmobile/features/form_submission/presentation/field/field.widget.dart';
import 'package:datarunmobile/features/form_submission/presentation/section/edit_row_screen.dart';
import 'package:datarunmobile/features/form_submission/presentation/widgets/form_metadata_inherit_widget.dart';
import 'package:datarunmobile/generated/l10n.dart';
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:reactive_forms/reactive_forms.dart';

import '../../support/records_harness.dart';

/// What a number field's box keeps as a person types or pastes in it, what
/// the field then holds, and what its record saves: through the field's own
/// widget, in the form's main section and in a repeat's row open in its
/// editor. Every name and value is invented.
void main() {
  late AppDatabase db;
  var records = 0;
  String? clipboard;

  setUpAll(() => S.load(const Locale('en')));

  setUp(() async {
    clipboard = null;
    await appLocator.reset();
    db = AppDatabase(executor: NativeDatabase.memory(), userId: 'input-test');
    appLocator
      ..registerSingleton<AppDatabase>(db)
      ..registerSingleton<HintProvider>(const HintProviderImpl())
      ..registerSingleton<FieldContextRegistry>(FieldContextRegistry());
  });

  tearDown(() async {
    await db.close();
    await appLocator.reset();
  });

  /// A record of a form whose one field, «count» of [type], is empty, in
  /// the main section or, [inRow], in the one row of the repeat «rows».
  Future<_Record> open(String type,
      {required bool inRow, bool mandatory = false}) async {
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
              {'_id': 'row00000001'},
            ],
          }
        : {'main': <String, Object?>{}};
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
        fieldKeysRegistery: appLocator<FieldContextRegistry>(),
      ),
      inRow: inRow,
    );
  }

  /// Shows [record]'s field as the form shows it: in the main section, or
  /// in its row's editor.
  Future<void> show(WidgetTester tester, _Record record) async {
    appLocator.registerSingleton<FormInstance>(record.instance);
    final Widget home;
    if (record.inRow) {
      final row = record.row!;
      record.instance.materializeRepeatItem(row);
      final session = record.session = RepeatRowEditSession(
        formInstance: record.instance,
        parent: record.rows,
        item: row,
        isNew: false,
      );
      home = FormMetadataWidget(
        formMetadata: record.instance.formMetadata,
        child: ReactiveForm(
          formGroup: row.elementControl,
          child: EditRowScreen(
            item: row,
            session: session,
            onSave: () async {
              await session.save();
              return true;
            },
            onSaveError: (_, __) {},
          ),
        ),
      );
    } else {
      home = Scaffold(
        body: CustomScrollView(slivers: [
          FieldWidget(
            key: appLocator<FieldContextRegistry>()
                .getOrCreateKey(record.count.elementPath!),
            element: record.count,
          ),
        ]),
      );
    }
    await tester.pumpWidget(ProviderScope(
      child: MaterialApp(
        localizationsDelegates: const [S.delegate],
        home: home,
      ),
    ));
    await tester.pump();
  }

  Future<void> hide(WidgetTester tester, _Record record) async {
    await tester.pumpWidget(const SizedBox());
    appLocator.unregister<FormInstance>();
    record.instance.dispose();
  }

  String box(WidgetTester tester) =>
      tester.widget<EditableText>(find.byType(EditableText)).controller.text;

  /// Types [keys] one at a time at the end of the box, as a keyboard does.
  Future<void> typeKeys(WidgetTester tester, String keys) async {
    for (final key in keys.split('')) {
      await tester.enterText(find.byType(TextField), box(tester) + key);
      await tester.pump();
    }
  }

  /// Pastes [text] into the box from its menu.
  Future<void> paste(WidgetTester tester, String text) async {
    clipboard = text;
    await tester.showKeyboard(find.byType(TextField));
    await tester
        .state<EditableTextState>(find.byType(EditableText))
        .pasteText(SelectionChangedCause.toolbar);
    await tester.pump();
  }

  /// What the record holds for the field once saved, as the form's save and
  /// the row editor's save keep it.
  Future<Object?> saved(WidgetTester tester, _Record record) async {
    Object? value;
    await tester.runAsync(() async {
      if (record.inRow) {
        await record.session!.save();
      } else {
        await record.instance.saveFormData();
      }
      final stored =
          (await db.dataInstancesDao.getById(record.instance.submissionId))!
              .formData!;
      final holder = record.inRow
          ? (stored['rows'] as List).single as Map
          : stored['main'] as Map;
      value = holder['count'];
    });
    return value;
  }

  /// [type]'s keyboard, then what each entry, typed one key at a time into
  /// the emptied box or pasted into it, leaves: the box's text, then once
  /// the person leaves the box, what the field holds, and what its record
  /// saves.
  Future<Map<String, String>> entries(
      WidgetTester tester, String type, _Place place) async {
    final table = <String, String>{};
    late _Record record;
    await tester.runAsync(() async {
      record = await open(type, inRow: place == _Place.row);
    });
    await show(tester, record);
    final control = record.instance.form.control(record.count.elementPath!);
    final keyboard = tester
        .widget<EditableText>(find.byType(EditableText))
        .keyboardType
        .toJson();
    table['keyboard'] = '${keyboard['name']}, signed: ${keyboard['signed']}, '
        'decimal: ${keyboard['decimal']}';
    for (final (how, text) in _entries) {
      await tester.enterText(find.byType(TextField), '');
      await tester.pump();
      how == _How.typed
          ? await typeKeys(tester, text)
          : await paste(tester, text);
      final shown = box(tester);
      FocusManager.instance.primaryFocus?.unfocus();
      await tester.pump();
      table['${how.name} $text'] = "box '$shown', left '${box(tester)}', "
          'holds ${control.value}, saved ${await saved(tester, record)}';
    }
    await hide(tester, record);
    return table;
  }

  for (final MapEntry(key: type, value: expected) in _expected.entries) {
    for (final place in _Place.values) {
      testWidgets('$type, ${place.label}: what its box keeps, typed or pasted',
          (tester) async {
        tester.binding.defaultBinaryMessenger
            .setMockMethodCallHandler(SystemChannels.platform, (call) async {
          return switch (call.method) {
            'Clipboard.getData' => {'text': clipboard},
            'Clipboard.hasStrings' => {'value': clipboard != null},
            _ => null,
          };
        });
        addTearDown(() => tester.binding.defaultBinaryMessenger
            .setMockMethodCallHandler(SystemChannels.platform, null));

        expect(await entries(tester, type, place), expected);
      });
    }
  }

  for (final place in _Place.values) {
    testWidgets(
        'a mandatory IntegerPositive field, ${place.label}: what it shows '
        'when 2.5 is typed and the person leaves the box', (tester) async {
      late _Record record;
      await tester.runAsync(() async {
        record = await open('IntegerPositive',
            mandatory: true, inRow: place == _Place.row);
      });
      await show(tester, record);
      await typeKeys(tester, '2.5');
      FocusManager.instance.primaryFocus?.unfocus();
      await tester.pump();

      expect(box(tester), '25');
      expect(find.text('This field is required.'), findsNothing);
      expect(record.instance.form.control(record.count.elementPath!).value, 25);
      await hide(tester, record);
    });

    testWidgets(
        'a mandatory Integer field, ${place.label}: what it shows when a '
        'lone minus is typed and the person leaves the box', (tester) async {
      late _Record record;
      await tester.runAsync(() async {
        record =
            await open('Integer', mandatory: true, inRow: place == _Place.row);
      });
      await show(tester, record);
      await typeKeys(tester, '-');
      FocusManager.instance.primaryFocus?.unfocus();
      await tester.pump();

      expect(box(tester), '');
      expect(find.text('This field is required.'), findsOneWidget);
      await hide(tester, record);
    });
  }
}

enum _How { typed, pasted }

/// Each typed: a decimal point, a comma, the Arabic decimal separator, a
/// space, a plus, a letter, a minus in the middle, a leading minus, two
/// minuses, a minus alone, leading zeros, Arabic-Indic and Extended
/// Arabic-Indic digits, the largest whole number then one more digit. Each
/// pasted: a number with a thousands comma, a negative number, and a number
/// too large to hold as a whole number.
const _entries = [
  (_How.typed, '1.2'),
  (_How.typed, '1,2'),
  (_How.typed, '1٫2'),
  (_How.typed, '1 2'),
  (_How.typed, '1+2'),
  (_How.typed, '1a2'),
  (_How.typed, '12-3'),
  (_How.typed, '-7'),
  (_How.typed, '--7'),
  (_How.typed, '-'),
  (_How.typed, '007'),
  (_How.typed, '-0'),
  (_How.typed, '١٢٣'),
  (_How.typed, '۴۵'),
  (_How.typed, '92233720368547758070'),
  (_How.pasted, '1,234'),
  (_How.pasted, '-12'),
  (_How.pasted, '12345678901234567890'),
];

/// Integer and IntegerNegative, the same in each place: the box keeps
/// digits, Arabic ones as 0-9, and a minus only as its first character; any
/// other character typed or pasted is dropped. Once left, it shows what the
/// field holds.
const _signed = {
  'typed 1.2': "box '12', left '12', holds 12, saved 12",
  'typed 1,2': "box '12', left '12', holds 12, saved 12",
  'typed 1٫2': "box '12', left '12', holds 12, saved 12",
  'typed 1 2': "box '12', left '12', holds 12, saved 12",
  'typed 1+2': "box '12', left '12', holds 12, saved 12",
  'typed 1a2': "box '12', left '12', holds 12, saved 12",
  'typed 12-3': "box '123', left '123', holds 123, saved 123",
  'typed -7': "box '-7', left '-7', holds -7, saved -7",
  'typed --7': "box '-7', left '-7', holds -7, saved -7",
  'typed -': "box '-', left '', holds null, saved null",
  'typed 007': "box '007', left '7', holds 7, saved 7",
  'typed -0': "box '-0', left '0', holds 0, saved 0",
  'typed ١٢٣': "box '123', left '123', holds 123, saved 123",
  'typed ۴۵': "box '45', left '45', holds 45, saved 45",
  'typed 92233720368547758070': "box '9223372036854775807', "
      "left '9223372036854775807', holds 9223372036854775807, "
      'saved 9223372036854775807',
  'pasted 1,234': "box '1234', left '1234', holds 1234, saved 1234",
  'pasted -12': "box '-12', left '-12', holds -12, saved -12",
  'pasted 12345678901234567890': "box '', left '', holds null, saved null",
};

/// IntegerPositive and IntegerZeroOrPositive: the box keeps digits only,
/// Arabic ones as 0-9; any other character typed or pasted is dropped. Once
/// left, it shows what the field holds.
const _unsigned = {
  'typed 1.2': "box '12', left '12', holds 12, saved 12",
  'typed 1,2': "box '12', left '12', holds 12, saved 12",
  'typed 1٫2': "box '12', left '12', holds 12, saved 12",
  'typed 1 2': "box '12', left '12', holds 12, saved 12",
  'typed 1+2': "box '12', left '12', holds 12, saved 12",
  'typed 1a2': "box '12', left '12', holds 12, saved 12",
  'typed 12-3': "box '123', left '123', holds 123, saved 123",
  'typed -7': "box '7', left '7', holds 7, saved 7",
  'typed --7': "box '7', left '7', holds 7, saved 7",
  'typed -': "box '', left '', holds null, saved null",
  'typed 007': "box '007', left '7', holds 7, saved 7",
  'typed -0': "box '0', left '0', holds 0, saved 0",
  'typed ١٢٣': "box '123', left '123', holds 123, saved 123",
  'typed ۴۵': "box '45', left '45', holds 45, saved 45",
  'typed 92233720368547758070': "box '9223372036854775807', "
      "left '9223372036854775807', holds 9223372036854775807, "
      'saved 9223372036854775807',
  'pasted 1,234': "box '1234', left '1234', holds 1234, saved 1234",
  'pasted -12': "box '12', left '12', holds 12, saved 12",
  'pasted 12345678901234567890': "box '', left '', holds null, saved null",
};

const _unsignedKeyboard = 'TextInputType.number, signed: false, decimal: false';
const _signedKeyboard = 'TextInputType.number, signed: true, decimal: false';

/// Each type's outcome, the same in each place. Number (a decimal) is here
/// to show its box is left as it is.
const _expected = <String, Map<String, String>>{
  'IntegerPositive': {'keyboard': _unsignedKeyboard, ..._unsigned},
  'IntegerZeroOrPositive': {'keyboard': _unsignedKeyboard, ..._unsigned},
  'Integer': {'keyboard': _signedKeyboard, ..._signed},
  'IntegerNegative': {'keyboard': _signedKeyboard, ..._signed},
  'Number': {
    'keyboard': 'TextInputType.number, signed: true, decimal: true',
    'typed 1.2': "box '1.2', left '1.2', holds 1.2, saved 1.2",
    'typed 1,2': "box '1,2', left '1,2', holds null, saved null",
    'typed 1٫2': "box '1٫2', left '1٫2', holds null, saved null",
    'typed 1 2': "box '1 2', left '1 2', holds null, saved null",
    'typed 1+2': "box '1+2', left '1+2', holds null, saved null",
    'typed 1a2': "box '1a2', left '1a2', holds null, saved null",
    'typed 12-3': "box '12-3', left '12-3', holds null, saved null",
    'typed -7': "box '-7', left '-7', holds -7.0, saved -7.0",
    'typed --7': "box '--7', left '--7', holds null, saved null",
    'typed -': "box '-', left '-', holds null, saved null",
    'typed 007': "box '007', left '007', holds 7.0, saved 7.0",
    'typed -0': "box '-0', left '-0', holds -0.0, saved -0.0",
    'typed ١٢٣': "box '123', left '123', holds 123.0, saved 123.0",
    'typed ۴۵': "box '45', left '45', holds 45.0, saved 45.0",
    'typed 92233720368547758070': "box '92233720368547758070', "
        "left '92233720368547758070', holds 92233720368547760000.0, "
        'saved 92233720368547760000.0',
    'pasted 1,234': "box '1,234', left '1,234', holds null, saved null",
    'pasted -12': "box '-12', left '-12', holds -12.0, saved -12.0",
    'pasted 12345678901234567890': "box '12345678901234567890', "
        "left '12345678901234567890', holds 12345678901234567000.0, "
        'saved 12345678901234567000.0',
  },
};

enum _Place {
  main('in the main section'),
  row('in a row open in its editor');

  const _Place(this.label);

  final String label;
}

class _Record {
  _Record(this.instance, {required this.inRow});

  final FormInstance instance;
  final bool inRow;
  RepeatRowEditSession? session;

  Section get root => instance.formSection;

  RepeatSection get rows => root.element('rows') as RepeatSection;

  RepeatItemInstance? get row => inRow ? rows.elements.single : null;

  FieldInstance<dynamic> get count => (inRow
          ? row!.element('count')
          : (root.element('main') as Section).element('count'))
      as FieldInstance<dynamic>;
}
