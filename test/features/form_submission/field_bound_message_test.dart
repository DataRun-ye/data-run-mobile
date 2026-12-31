import 'package:datarunmobile/app/di/injection.dart';
import 'package:datarunmobile/core/form/builder/form_element_builder.dart';
import 'package:datarunmobile/core/form/builder/form_element_control_builder.dart';
import 'package:datarunmobile/core/form/ui/factories/hint_provider.dart';
import 'package:datarunmobile/core/form/ui/factories/hint_provider_impl.dart';
import 'package:datarunmobile/database/app_database.dart';
import 'package:datarunmobile/features/form_submission/application/configure_form_completion_dialog.dart';
import 'package:datarunmobile/features/form_submission/application/element/form_element.dart';
import 'package:datarunmobile/features/form_submission/application/element/form_element_validator/form_element_validator.dart';
import 'package:datarunmobile/features/form_submission/application/element/form_instance.dart';
import 'package:datarunmobile/features/form_submission/application/element/form_metadata.dart';
import 'package:datarunmobile/features/form_submission/application/field_context_registry.dart';
import 'package:datarunmobile/features/form_submission/application/form_widget_factory.dart';
import 'package:datarunmobile/features/form_submission/presentation/widgets/bottom_sheet.widget.dart';
import 'package:datarunmobile/features/form_submission/presentation/widgets/form_completion_dialog.dart';
import 'package:datarunmobile/generated/l10n.dart';
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/intl.dart';
import 'package:reactive_forms/reactive_forms.dart';

import '../../dev/support/form_template_fixture.dart';

/// A field that refuses a value says the bound it holds the value to:
/// «يجب أن تكون القيمة أكبر من أو تساوي 1.», never the validator's data
/// («… {min: 1, actual: 0}.»). Every value here is invented.
void main() {
  late AppDatabase db;
  late FormInstance instance;
  late Section root;
  late String? language;

  // Arabic, the app's default, is the file's language: what a test that
  // sets none reads in. The language S and every label read in is the
  // process's (Intl.defaultLocale), which S.load and the app's
  // localizations both set: each test puts back the one it found, so a
  // test in English never leaves the next one in English.
  setUpAll(() => S.load(const Locale('ar')));

  setUp(() async {
    language = Intl.defaultLocale;
    await appLocator.reset();
    db = AppDatabase(
      executor: NativeDatabase.memory(),
      userId: 'bound-message-test',
    );
    appLocator
      ..registerSingleton<AppDatabase>(db)
      ..registerSingleton<HintProvider>(const HintProviderImpl());
    final repository = formRepositoryFromJson({
      'uid': 'bound-form-v1',
      'name': 'Bounds',
      'versionUid': 'bound-form-v1',
      'versionNumber': 1,
      'fields': [
        {
          'id': 'children-field',
          'name': 'children',
          'label': {'en': 'Children', 'ar': 'الأطفال'},
          'type': 'IntegerPositive',
        },
        {
          'id': 'shortfall-field',
          'name': 'shortfall',
          'label': {'en': 'Shortfall', 'ar': 'العجز'},
          'type': 'IntegerNegative',
        },
      ],
      'sections': <Object?>[],
      'options': <Object?>[],
    });
    final group = FormGroup(
        FormElementControlBuilder.formDataControls(repository, const {}));
    root = Section(
      template: repository.rootSection,
      form: group,
      elements: FormElementBuilder.buildFormElements(
        group,
        repository,
        initialFormValue: const {},
      ),
    )
      ..bindControlReferences()
      ..resolveDependencies()
      ..evaluate(emitEvent: false);
    instance = FormInstance(
      submissionId: 'rec00000001',
      entryStarted: DateTime.utc(2026, 12, 30),
      enabled: true,
      form: group,
      rootSection: root,
      formFlatTemplate: repository,
      formMetadata: const FormMetadata(
        formId: 'bound-form',
        versionUid: 'bound-form-v1',
        assignmentId: 'a-1',
      ),
      fieldKeysRegistery: FieldContextRegistry(),
    );
    appLocator.registerSingleton<FormInstance>(instance);
  });

  tearDown(() async {
    instance.dispose();
    await db.close();
    await appLocator.reset();
    Intl.defaultLocale = language;
  });

  Future<void> pumpLocalized(
      WidgetTester tester, Locale locale, Widget child) async {
    await tester.pumpWidget(MaterialApp(
      locale: locale,
      localizationsDelegates: const [
        S.delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      supportedLocales: S.delegate.supportedLocales,
      home: Scaffold(body: child),
    ));
    await tester.pumpAndSettle();
  }

  /// Types [typed] into the form's field [name], as the form screen shows
  /// it, leaves the field, and returns the error the field shows.
  Future<String?> typeInto(
      WidgetTester tester, Locale locale, String name, String typed) async {
    final field = root.element(name) as FieldInstance<dynamic>;
    await pumpLocalized(tester, locale, FieldFactory.fromType(field));
    await tester.enterText(find.byType(TextField), typed);
    instance.form.control(field.elementPath!).markAsTouched();
    await tester.pumpAndSettle();
    return tester
        .widget<InputDecorator>(find.byType(InputDecorator))
        .decoration
        .errorText;
  }

  void expectNoValidatorData(String? shown) {
    expect(shown, isNot(contains('{')), reason: 'shown: $shown');
    expect(shown, isNot(contains('actual')), reason: 'shown: $shown');
  }

  for (final (locale, atLeastOne, atMostMinusOne, atMostThree) in [
    (
      const Locale('ar'),
      'يجب أن تكون القيمة أكبر من أو تساوي 1.',
      'يجب أن تكون القيمة أقل من أو تساوي -1.',
      'الحد الأقصى للطول المسموح به هو 3.',
    ),
    (
      const Locale('en'),
      'The value must be greater than or equal to 1.',
      'The value must be less than or equal to -1.',
      'The maximum allowed length is 3.',
    ),
  ]) {
    final language = locale.languageCode;

    testWidgets(
        'a positive whole-number field given 0 says the value must be at '
        'least 1 ($language)', (tester) async {
      final shown = await typeInto(tester, locale, 'children', '0');

      expectNoValidatorData(shown);
      expect(shown, atLeastOne);
    });

    testWidgets(
        'a negative whole-number field given 5 says the value must be at '
        'most -1 ($language)', (tester) async {
      final shown = await typeInto(tester, locale, 'shortfall', '5');

      expectNoValidatorData(shown);
      expect(shown, atMostMinusOne);
    });

    // The completion sheet, opened as the form screen opens it on saving,
    // lists each field to check with the same messages, given that field's
    // error.
    testWidgets(
        'the completion sheet lists a positive whole-number field given 0 '
        'with the value it must be at least ($language)', (tester) async {
      final field = root.element('children') as FieldInstance<dynamic>;
      await pumpLocalized(
        tester,
        locale,
        Column(children: [
          FieldFactory.fromType(field),
          Builder(
            builder: (context) => TextButton(
              onPressed: () {
                final sheet = const ConfigureFormCompletionDialog()(
                    instance.formSection);
                showModalBottomSheet<FormBottomDialogActionType>(
                  context: context,
                  isScrollControlled: true,
                  builder: (_) =>
                      QBottomSheetDialog(completionDialogModel: sheet),
                );
              },
              child: const Text('Save'),
            ),
          ),
        ]),
      );
      await tester.enterText(find.byType(TextField), '0');
      await tester.pumpAndSettle();
      await tester.tap(find.text('Save'));
      await tester.pumpAndSettle();

      final issue = find.ancestor(
          of: find.descendant(
              of: find.byType(QBottomSheetDialog),
              matching: find.text('${field.label}: ')),
          matching: find.byType(ListTile));
      expect(issue, findsOneWidget);
      final lines = tester
          .widgetList<Text>(
              find.descendant(of: issue, matching: find.byType(Text)))
          .map((text) => text.data)
          .toList();
      final shown = lines.last;

      expectNoValidatorData(shown);
      expect(lines, ['${field.label}: ', atLeastOne]);
    });

    // No form field reaches maxLength today: its one use (Percentage) holds
    // a number, which maxLength does not measure, and the form shows no
    // input for a Percentage. A text field with the form's messages does.
    testWidgets(
        'a text field over its length says the longest it may be '
        '($language)', (tester) async {
      final control = FormControl<String>(
        validators: [Validators.maxLength(3)],
      );
      addTearDown(control.dispose);
      await pumpLocalized(
        tester,
        locale,
        ReactiveTextField<String>(
          formControl: control,
          validationMessages: validationMessages(),
        ),
      );
      await tester.enterText(find.byType(TextField), 'abcd');
      control.markAsTouched();
      await tester.pumpAndSettle();
      final shown = tester
          .widget<InputDecorator>(find.byType(InputDecorator))
          .decoration
          .errorText;

      expectNoValidatorData(shown);
      expect(shown, atMostThree);
    });
  }

  test('a bound given as it is, not in a map, is shown as it is', () async {
    await S.load(const Locale('en'));
    final messages = validationMessages();

    expect(
        messages['min']!(1), 'The value must be greater than or equal to 1.');
    expect(messages['max']!(-1), 'The value must be less than or equal to -1.');
    expect(messages['maxLength']!(3), 'The maximum allowed length is 3.');
  });

  // Follows the test above, in English, on purpose: it sets no language,
  // so it reads in the file's.
  test(
      'the test after one in English reads its messages and labels in '
      'Arabic, the file\'s language', () {
    expect(validationMessages()['min']!(1),
        'يجب أن تكون القيمة أكبر من أو تساوي 1.');
    expect(root.element('children').label, 'الأطفال');
  });
}
