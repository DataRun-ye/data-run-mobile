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

  /// A record of a form whose one field, «count» of [type], is empty or
  /// holds [stored], in the main section or, [inRow], in the one row of the
  /// repeat «rows»; opened from the record as stored.
  Future<_Record> open(String type,
      {required bool inRow, bool mandatory = false, Object? stored}) async {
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
    final count = {if (stored != null) 'count': stored};
    await storeTestRecord(db,
        id: recordId,
        formId: formId,
        assignment: 'a-1',
        data: inRow
            ? {
                'rows': [
                  {'_id': 'row00000001', ...count},
                ],
              }
            : {'main': count});
    final data = (await db.dataInstancesDao.getById(recordId))!.formData!;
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

  /// Composes [text] in the emptied box on an Arabic keyboard, as one
  /// composition: at each key the keyboard sends all it has composed so
  /// far, in its own characters, in place of the box's text, whatever the
  /// box kept of the last; then it ends the composition, and the box keeps
  /// its own text.
  Future<void> compose(WidgetTester tester, String text) async {
    await tester.showKeyboard(find.byType(TextField));
    for (var end = 1; end <= text.length; end++) {
      final composed = text.substring(0, end);
      tester.testTextInput.updateEditingValue(TextEditingValue(
        text: composed,
        selection: TextSelection.collapsed(offset: end),
        composing: TextRange(start: 0, end: end),
      ));
      await tester.pump();
    }
    final shown = box(tester);
    tester.testTextInput.updateEditingValue(TextEditingValue(
      text: shown,
      selection: TextSelection.collapsed(offset: shown.length),
    ));
    await tester.pump();
  }

  /// What the record holds for the field once saved, as the form's save and
  /// the row editor's save keep it; or how the save fails.
  Future<Object?> saved(WidgetTester tester, _Record record) async {
    Object? value;
    await tester.runAsync(() async {
      try {
        if (record.inRow) {
          await record.session!.save();
        } else {
          await record.instance.saveFormData();
        }
      } catch (error) {
        value = 'fails: ${error.runtimeType}';
        return;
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
  /// the emptied box, pasted into it or composed in it, leaves: the box's
  /// text, then once the person leaves the box, what the field holds, and
  /// what its record saves.
  Future<Map<String, String>> entries(
      WidgetTester tester, String type, _Place place) async {
    final entries = type == 'Number' ? _numberEntries : _entries;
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
    for (final (how, text) in entries) {
      await tester.enterText(find.byType(TextField), '');
      await tester.pump();
      await switch (how) {
        _How.typed => typeKeys(tester, text),
        _How.pasted => paste(tester, text),
        _How.composed => compose(tester, text),
      };
      final shown = box(tester);
      FocusManager.instance.primaryFocus?.unfocus();
      await tester.pump();
      table['${how.name} ${_short(text)}'] = "box '${_short(shown)}', "
          "left '${_short(box(tester))}', holds ${control.value}, "
          'saved ${await saved(tester, record)}';
    }
    await hide(tester, record);
    return table;
  }

  /// What each stored decimal shows when its record opens; once the person
  /// visits the box and leaves it; once 1 is typed at its end; once the
  /// person leaves it again; and what the record then saves.
  Future<Map<String, String>> reopened(
      WidgetTester tester, _Place place) async {
    final table = <String, String>{};
    for (final stored in _storedDecimals) {
      late _Record record;
      await tester.runAsync(() async {
        record =
            await open('Number', inRow: place == _Place.row, stored: stored);
      });
      await show(tester, record);
      final control = record.instance.form.control(record.count.elementPath!);
      final opened = "'${box(tester)}' holds ${control.value}";
      await tester.showKeyboard(find.byType(TextField));
      FocusManager.instance.primaryFocus?.unfocus();
      await tester.pump();
      final visited = "'${box(tester)}' holds ${control.value}";
      await typeKeys(tester, '1');
      final typed = "'${box(tester)}' holds ${control.value}";
      FocusManager.instance.primaryFocus?.unfocus();
      await tester.pump();
      table['stored $stored'] = 'opens $opened, visited $visited, '
          "1 typed $typed, left '${box(tester)}', "
          'saved ${await saved(tester, record)}';
      await hide(tester, record);
    }
    return table;
  }

  for (final place in _Place.values) {
    testWidgets(
        'a stored Number, ${place.label}: what its box shows when the record '
        'opens, and once 1 is typed at its end', (tester) async {
      expect(await reopened(tester, place), _reopened);
    });
  }

  for (final place in _Place.values) {
    testWidgets(
        'a stored Number of more digits than the box takes, ${place.label}: '
        'a digit taken away is kept, one typed is not', (tester) async {
      late _Record record;
      await tester.runAsync(() async {
        record = await open('Number',
            inRow: place == _Place.row, stored: 1.2345678901234567e19);
      });
      await show(tester, record);
      final control = record.instance.form.control(record.count.elementPath!);
      final shown = ["opens '${box(tester)}'"];
      await tester.enterText(find.byType(TextField),
          box(tester).substring(0, box(tester).length - 1));
      await tester.pump();
      shown.add("last digit deleted '${box(tester)}'");
      await typeKeys(tester, '9');
      shown.add("9 typed '${box(tester)}'");
      FocusManager.instance.primaryFocus?.unfocus();
      await tester.pump();
      shown.add("left '${box(tester)}' holds ${control.value}");

      expect(shown, [
        "opens '12345678901234567000'",
        "last digit deleted '1234567890123456700'",
        "9 typed '1234567890123456700'",
        "left '1234567890123456800' holds 1234567890123456800.0",
      ]);
      await hide(tester, record);
    });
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
        'a paste a number box would have to change, ${place.label}: the box '
        'keeps what it had; one it keeps adds to it', (tester) async {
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
      final shown = <String>[];
      for (final (type, typed, pastes) in [
        ('IntegerPositive', '5', ['-12', '1.5', '1,234']),
        ('Integer', '-5', ['-1', '1a', '1٬234']),
        ('Number', '1.5', ['.2', '-2', '2,5']),
      ]) {
        late _Record record;
        await tester.runAsync(() async {
          record = await open(type, inRow: place == _Place.row);
        });
        await show(tester, record);
        await typeKeys(tester, typed);
        for (final text in pastes) {
          await paste(tester, text);
          shown.add("$type '$typed' pasted $text: '${box(tester)}'");
        }
        await hide(tester, record);
      }

      expect(shown, [
        "IntegerPositive '5' pasted -12: '5'",
        "IntegerPositive '5' pasted 1.5: '5'",
        "IntegerPositive '5' pasted 1,234: '51234'",
        "Integer '-5' pasted -1: '-5'",
        "Integer '-5' pasted 1a: '-5'",
        "Integer '-5' pasted 1٬234: '-51234'",
        "Number '1.5' pasted .2: '1.5'",
        "Number '1.5' pasted -2: '1.5'",
        "Number '1.5' pasted 2,5: '1.525'",
      ]);
    });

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

    testWidgets(
        'a mandatory Number field, ${place.label}: what it shows when 2٫5 is '
        'typed and the person leaves the box', (tester) async {
      late _Record record;
      await tester.runAsync(() async {
        record =
            await open('Number', mandatory: true, inRow: place == _Place.row);
      });
      await show(tester, record);
      await typeKeys(tester, '2٫5');
      FocusManager.instance.primaryFocus?.unfocus();
      await tester.pump();

      expect(box(tester), '2.5');
      expect(find.text('This field is required.'), findsNothing);
      expect(
          record.instance.form.control(record.count.elementPath!).value, 2.5);
      await hide(tester, record);
    });

    testWidgets(
        'a mandatory Number field, ${place.label}: what it shows when a lone '
        'minus is typed and the person leaves the box', (tester) async {
      late _Record record;
      await tester.runAsync(() async {
        record =
            await open('Number', mandatory: true, inRow: place == _Place.row);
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

/// [text] as the tables write it: a text too long to read as its first
/// character and its length.
String _short(String text) =>
    text.length > 24 ? '${text[0]}×${text.length}' : text;

enum _How { typed, pasted, composed }

/// Each typed: a decimal point, a comma, the Arabic decimal separator, a
/// space, a plus, a letter, a minus in the middle, a leading minus, two
/// minuses, a minus alone, leading zeros, Arabic-Indic and Extended
/// Arabic-Indic digits, the largest whole number then one more digit. Each
/// pasted: a number with a thousands comma, a negative number, a number
/// too large to hold as a whole number, a number with the Arabic thousands
/// separator (٬), a decimal, a minus in the middle, a letter, a number
/// with a space for its thousands, a number with a space before it and a
/// line break after it, as a copied cell may have, and Arabic-Indic
/// digits. Each composed
/// on an Arabic keyboard: Arabic-Indic digits, a leading minus, and a
/// decimal with the keyboard's decimal key, which sends the Arabic decimal
/// separator on some keyboards and a comma on others.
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
  (_How.pasted, '1٬234'),
  (_How.pasted, '1.5'),
  (_How.pasted, '1-2'),
  (_How.pasted, '1a2'),
  (_How.pasted, '1 234'),
  (_How.pasted, ' 12\n'),
  (_How.pasted, '١٢٣'),
  (_How.composed, '١٢٣'),
  (_How.composed, '-٧'),
  (_How.composed, '١٫٢'),
  (_How.composed, '١,٢'),
];

/// Integer and IntegerNegative, the same in each place: the box keeps
/// digits, Arabic ones as 0-9, and a minus only as its first character; any
/// other character typed or composed is dropped. A paste's spaces, line
/// breaks and grouping marks (, and ٬) are dropped; a paste the box would have to change otherwise is
/// refused whole. Once left, it shows what the field holds.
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
  'pasted 1٬234': "box '1234', left '1234', holds 1234, saved 1234",
  'pasted 1.5': "box '', left '', holds null, saved null",
  'pasted 1-2': "box '', left '', holds null, saved null",
  'pasted 1a2': "box '', left '', holds null, saved null",
  'pasted 1 234': "box '1234', left '1234', holds 1234, saved 1234",
  'pasted  12\n': "box '12', left '12', holds 12, saved 12",
  'pasted ١٢٣': "box '123', left '123', holds 123, saved 123",
  'composed ١٢٣': "box '123', left '123', holds 123, saved 123",
  'composed -٧': "box '-7', left '-7', holds -7, saved -7",
  'composed ١٫٢': "box '12', left '12', holds 12, saved 12",
  'composed ١,٢': "box '12', left '12', holds 12, saved 12",
};

/// IntegerPositive and IntegerZeroOrPositive: the box keeps digits only,
/// Arabic ones as 0-9; any other character typed or composed is dropped. A
/// paste's spaces, line breaks and grouping marks (, and ٬) are dropped; a
/// paste the box would have
/// to change otherwise, a negative one too, is refused whole. Once left, it
/// shows what the field holds.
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
  'pasted -12': "box '', left '', holds null, saved null",
  'pasted 12345678901234567890': "box '', left '', holds null, saved null",
  'pasted 1٬234': "box '1234', left '1234', holds 1234, saved 1234",
  'pasted 1.5': "box '', left '', holds null, saved null",
  'pasted 1-2': "box '', left '', holds null, saved null",
  'pasted 1a2': "box '', left '', holds null, saved null",
  'pasted 1 234': "box '1234', left '1234', holds 1234, saved 1234",
  'pasted  12\n': "box '12', left '12', holds 12, saved 12",
  'pasted ١٢٣': "box '123', left '123', holds 123, saved 123",
  'composed ١٢٣': "box '123', left '123', holds 123, saved 123",
  'composed -٧': "box '7', left '7', holds 7, saved 7",
  'composed ١٫٢': "box '12', left '12', holds 12, saved 12",
  'composed ١,٢': "box '12', left '12', holds 12, saved 12",
};

const _unsignedKeyboard = 'TextInputType.number, signed: false, decimal: false';
const _signedKeyboard = 'TextInputType.number, signed: true, decimal: false';

/// Each type's outcome, the same in each place.
const _expected = <String, Map<String, String>>{
  'IntegerPositive': {'keyboard': _unsignedKeyboard, ..._unsigned},
  'IntegerZeroOrPositive': {'keyboard': _unsignedKeyboard, ..._unsigned},
  'Integer': {'keyboard': _signedKeyboard, ..._signed},
  'IntegerNegative': {'keyboard': _signedKeyboard, ..._signed},
  'Number': _number,
};

/// Number (a decimal), the same in each place: the box keeps digits,
/// Arabic ones as 0-9, one decimal point, which the Arabic decimal
/// separator or a typed or composed comma becomes, and a minus only as its
/// first character; in a paste, a space, a line break, a comma or the
/// Arabic thousands separator is dropped, so 1,234.5 holds 1234.5 and 2,5
/// holds 25;
/// any other character typed or composed is dropped, a second point too,
/// and a paste the box would have to change otherwise is refused whole; a
/// digit or a paste that would pass the largest decimal is not taken, nor
/// a 16th digit, counted from the first that is not zero, typed, composed
/// or pasted. Once left, it shows what the field holds, as a stored Number
/// shows: each digit typed, less leading zeros and a trailing point or
/// zeros after the point.
const _number = {
  'keyboard': 'TextInputType.number, signed: true, decimal: true',
  'typed 1.2': "box '1.2', left '1.2', holds 1.2, saved 1.2",
  'typed 1,2': "box '1.2', left '1.2', holds 1.2, saved 1.2",
  'typed 1٫2': "box '1.2', left '1.2', holds 1.2, saved 1.2",
  'typed 1 2': "box '12', left '12', holds 12.0, saved 12.0",
  'typed 1+2': "box '12', left '12', holds 12.0, saved 12.0",
  'typed 1a2': "box '12', left '12', holds 12.0, saved 12.0",
  'typed 12-3': "box '123', left '123', holds 123.0, saved 123.0",
  'typed -7': "box '-7', left '-7', holds -7.0, saved -7.0",
  'typed --7': "box '-7', left '-7', holds -7.0, saved -7.0",
  'typed -': "box '-', left '', holds null, saved null",
  'typed 007': "box '007', left '7', holds 7.0, saved 7.0",
  'typed -0': "box '-0', left '-0', holds -0.0, saved -0.0",
  'typed ١٢٣': "box '123', left '123', holds 123.0, saved 123.0",
  'typed ۴۵': "box '45', left '45', holds 45.0, saved 45.0",
  'typed 92233720368547758070': "box '922337203685477', "
      "left '922337203685477', holds 922337203685477.0, "
      'saved 922337203685477.0',
  'pasted 1,234': "box '1234', left '1234', holds 1234.0, saved 1234.0",
  'pasted -12': "box '-12', left '-12', holds -12.0, saved -12.0",
  'pasted 12345678901234567890': "box '', left '', holds null, saved null",
  'typed ٢٫٥': "box '2.5', left '2.5', holds 2.5, saved 2.5",
  'typed 1.2.3': "box '1.23', left '1.23', holds 1.23, saved 1.23",
  'typed 1.2,3': "box '1.23', left '1.23', holds 1.23, saved 1.23",
  'typed .5': "box '.5', left '0.5', holds 0.5, saved 0.5",
  'typed -.5': "box '-.5', left '-0.5', holds -0.5, saved -0.5",
  'typed .': "box '.', left '', holds null, saved null",
  'typed 1.': "box '1.', left '1', holds 1.0, saved 1.0",
  'typed -1.5': "box '-1.5', left '-1.5', holds -1.5, saved -1.5",
  'typed 1.-5': "box '1.5', left '1.5', holds 1.5, saved 1.5",
  'typed 2.50': "box '2.50', left '2.5', holds 2.5, saved 2.5",
  'pasted 1,234.5': "box '1234.5', left '1234.5', holds 1234.5, "
      'saved 1234.5',
  'pasted ٣٫١٤': "box '3.14', left '3.14', holds 3.14, saved 3.14",
  'typed 9×309': "box '999999999999999', left '999999999999999', "
      'holds 999999999999999.0, saved 999999999999999.0',
  'pasted 1×310': "box '', left '', holds null, saved null",
  'pasted 1٬234': "box '1234', left '1234', holds 1234.0, saved 1234.0",
  'pasted 1.5': "box '1.5', left '1.5', holds 1.5, saved 1.5",
  'pasted 1-2': "box '', left '', holds null, saved null",
  'pasted 1a2': "box '', left '', holds null, saved null",
  'pasted 1 234': "box '1234', left '1234', holds 1234.0, saved 1234.0",
  'pasted  12\n': "box '12', left '12', holds 12.0, saved 12.0",
  'pasted ١٢٣': "box '123', left '123', holds 123.0, saved 123.0",
  'composed ١٢٣': "box '123', left '123', holds 123.0, saved 123.0",
  'composed -٧': "box '-7', left '-7', holds -7.0, saved -7.0",
  'composed ١٫٢': "box '1.2', left '1.2', holds 1.2, saved 1.2",
  'composed ١,٢': "box '1.2', left '1.2', holds 1.2, saved 1.2",
  'pasted 1٬234٫5': "box '1234.5', left '1234.5', holds 1234.5, "
      'saved 1234.5',
  'pasted 2,5': "box '25', left '25', holds 25.0, saved 25.0",
  'pasted 1.2.3': "box '', left '', holds null, saved null",
  'typed 9007199254740993': "box '900719925474099', "
      "left '900719925474099', holds 900719925474099.0, "
      'saved 900719925474099.0',
  'typed 0.10000000000000001': "box '0.100000000000000', left '0.1', "
      'holds 0.1, saved 0.1',
  'typed 0.000000000000000001': "box '0.000000000000000001', "
      "left '0.000000000000000001', holds 1e-18, saved 1e-18",
  'pasted 9007199254740993': "box '', left '', holds null, saved null",
  'composed ١٫٢٫٣': "box '1.23', left '1.23', holds 1.23, saved 1.23",
  'composed ٩٠٠٧١٩٩٢٥٤٧٤٠٩٩٣': "box '900719925474099', "
      "left '900719925474099', holds 900719925474099.0, "
      'saved 900719925474099.0',
};

/// Number's entries: the integer types' ones, then each typed: Arabic
/// digits with the Arabic decimal separator, a second decimal point, a
/// comma after a decimal point, a leading point, a minus and a leading
/// point, a point alone, a trailing point, a negative decimal, a minus
/// after a point, a trailing zero, a number past the largest decimal (309
/// nines); each pasted: a number with a thousands comma and a decimal
/// point, Arabic digits with the Arabic decimal separator, a number past
/// the largest decimal (310 digits), a number with the Arabic thousands
/// and decimal separators, a decimal with a comma for its point, and a
/// second decimal point. Then numbers with more digits than a decimal
/// holds (2^53 + 1, and 0.1 with a 17th digit), typed, pasted and
/// composed; and a decimal of 1 digit after 17 zeros, typed.
final _numberEntries = [
  ..._entries,
  (_How.typed, '٢٫٥'),
  (_How.typed, '1.2.3'),
  (_How.typed, '1.2,3'),
  (_How.typed, '.5'),
  (_How.typed, '-.5'),
  (_How.typed, '.'),
  (_How.typed, '1.'),
  (_How.typed, '-1.5'),
  (_How.typed, '1.-5'),
  (_How.typed, '2.50'),
  (_How.typed, '9' * 309),
  (_How.pasted, '1,234.5'),
  (_How.pasted, '٣٫١٤'),
  (_How.pasted, '1' * 310),
  (_How.pasted, '1٬234٫5'),
  (_How.pasted, '2,5'),
  (_How.pasted, '1.2.3'),
  (_How.typed, '9007199254740993'),
  (_How.typed, '0.10000000000000001'),
  (_How.typed, '0.000000000000000001'),
  (_How.pasted, '9007199254740993'),
  (_How.composed, '١٫٢٫٣'),
  (_How.composed, '٩٠٠٧١٩٩٢٥٤٧٤٠٩٩٣'),
];

/// Decimals as a record stores them (as the app writes them, read back).
const _storedDecimals = [
  2.567,
  5.0,
  0.5,
  -3.25,
  1e-7,
  1e25,
  1.2345678901234567e19,
];

/// A stored Number, the same in each place: its box opens with the value
/// as it is held, written out in full (no exponent, no padding, no trailing
/// .0); what is typed after it adds to that text: after 5, 1 makes 51; a
/// digit typed after 15 is not taken. Once left, it shows what the field
/// holds.
const _reopened = {
  'stored 2.567': "opens '2.567' holds 2.567, visited '2.567' holds 2.567, "
      "1 typed '2.5671' holds 2.5671, left '2.5671', saved 2.5671",
  'stored 5.0': "opens '5' holds 5.0, visited '5' holds 5.0, "
      "1 typed '51' holds 51.0, left '51', saved 51.0",
  'stored 0.5': "opens '0.5' holds 0.5, visited '0.5' holds 0.5, "
      "1 typed '0.51' holds 0.51, left '0.51', saved 0.51",
  'stored -3.25': "opens '-3.25' holds -3.25, visited '-3.25' holds -3.25, "
      "1 typed '-3.251' holds -3.251, left '-3.251', saved -3.251",
  'stored 1e-7': "opens '0.0000001' holds 1e-7, "
      "visited '0.0000001' holds 1e-7, "
      "1 typed '0.00000011' holds 1.1e-7, left '0.00000011', saved 1.1e-7",
  'stored 1e+25': "opens '10000000000000000000000000' holds 1e+25, "
      "visited '10000000000000000000000000' holds 1e+25, "
      "1 typed '10000000000000000000000000' holds 1e+25, "
      "left '10000000000000000000000000', saved 1e+25",
  'stored 12345678901234567000.0': "opens '12345678901234567000' "
      'holds 12345678901234567000.0, '
      "visited '12345678901234567000' holds 12345678901234567000.0, "
      "1 typed '12345678901234567000' holds 12345678901234567000.0, "
      "left '12345678901234567000', saved 12345678901234567000.0",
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
