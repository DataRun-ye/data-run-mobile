import 'package:datarunmobile/app/di/injection.dart';
import 'package:datarunmobile/core/form/builder/form_element_builder.dart';
import 'package:datarunmobile/core/form/builder/form_element_control_builder.dart';
import 'package:datarunmobile/core/form/element_template/scan_settings.dart';
import 'package:datarunmobile/core/form/ui/factories/hint_provider.dart';
import 'package:datarunmobile/core/form/ui/factories/hint_provider_impl.dart';
import 'package:datarunmobile/database/app_database.dart';
import 'package:datarunmobile/features/form_submission/application/element/form_element.dart';
import 'package:datarunmobile/features/form_submission/application/element/form_instance.dart';
import 'package:datarunmobile/features/form_submission/application/element/form_metadata.dart';
import 'package:datarunmobile/features/form_submission/application/field_context_registry.dart';
import 'package:datarunmobile/features/form_submission/presentation/field/q_text_type_field.widget.dart';
import 'package:datarunmobile/features/scanned_code/application/entered_code.dart';
import 'package:datarunmobile/features/scanned_code/presentation/scanned_code_field.dart';
import 'package:datarunmobile/generated/l10n.dart';
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:reactive_forms/reactive_forms.dart';
import 'package:scanned_code/scanned_code.dart';

import '../../dev/support/form_template_fixture.dart';
import '../../support/app_theme.dart';
import 'support/itn_labels.dart';

/// A scanned-code field in a record (scan-flow design 1.6): a tap opens
/// the camera and «كتابة الرمز» typed entry; an accepted code is stored
/// normalized and fills the count and how it was entered, and the count
/// field says what the label carries. Every value here is invented.
void main() {
  setUpAll(() => S.load(const Locale('ar')));

  final reader = ScannedCodeReader();
  NormalizedCode code(String stored) =>
      (reader.readStored(stored) as CodeRead).code;

  final field = find.descendant(
      of: find.byType(ScannedCodeField), matching: find.byType(InputDecorator));

  late AppDatabase database;
  late FormInstance instance;
  late Section root;

  void buildForm(
      {Map<String, Object?> fills = const {
        'count': 'nets',
        'entryMethod': 'how',
      },
      Map<String, Object?> value = const {}}) {
    final repository = formRepositoryFromJson({
      'uid': 'receipt-v1',
      'name': 'Receipt',
      'versionUid': 'receipt-v1',
      'versionNumber': 1,
      'fields': [
        {
          'id': 'code-field',
          'name': 'code',
          'label': {'ar': 'الملصق'},
          'type': 'ScannedCode',
          'scan': {'fills': fills},
        },
        {
          'id': 'nets-field',
          'name': 'nets',
          'label': {'ar': 'العدد'},
          'type': 'IntegerPositive',
        },
        {'id': 'how-field', 'name': 'how', 'type': 'Text'},
      ],
      'sections': <Object?>[],
    });
    final form = FormGroup(
        FormElementControlBuilder.formDataControls(repository, value));
    root = Section(
      template: repository.rootSection,
      form: form,
      elements: FormElementBuilder.buildFormElements(form, repository,
          initialFormValue: value),
    )
      ..bindControlReferences()
      ..resolveDependencies()
      ..evaluate(emitEvent: false);
    instance = FormInstance(
      submissionId: 'submission-1',
      entryStarted: DateTime.utc(2026, 12, 29),
      enabled: true,
      form: form,
      rootSection: root,
      formFlatTemplate: repository,
      formMetadata:
          const FormMetadata(formId: 'receipt', versionUid: 'receipt-v1'),
      fieldKeysRegistery: FieldContextRegistry(),
    );
    appLocator.registerSingleton<FormInstance>(instance);
  }

  setUp(() async {
    await appLocator.reset();
    database = AppDatabase(
        executor: NativeDatabase.memory(), userId: 'scanned-field-test');
    appLocator
      ..registerSingleton<AppDatabase>(database)
      ..registerSingleton<HintProvider>(const HintProviderImpl());
  });

  tearDown(() async {
    instance.dispose();
    await database.close();
    await appLocator.reset();
  });

  var opened = 0;
  CodeLevel? typingFrom;
  Future<void> pumpField(WidgetTester tester, NormalizedCode? scanned,
      {EnteredCode? typed}) async {
    opened = 0;
    typingFrom = null;
    await tester.pumpWidget(ProviderScope(
      child: MaterialApp(
        locale: const Locale('ar'),
        theme: appTheme(),
        localizationsDelegates: const [
          S.delegate,
          GlobalMaterialLocalizations.delegate,
          GlobalWidgetsLocalizations.delegate,
          GlobalCupertinoLocalizations.delegate,
        ],
        supportedLocales: S.delegate.supportedLocales,
        home: Scaffold(
          body: ReactiveForm(
            formGroup: instance.form,
            child: Column(children: [
              ScannedCodeField(
                element: root.element('code') as FieldInstance<String>,
                openScanner: (_, __, {duplicateRow, countField}) async {
                  opened++;
                  return scanned == null
                      ? null
                      : EnteredCode(scanned, EntryMethod.scanned);
                },
                openTypedEntry: (_, __, level, {duplicateRow, countField}) async {
                  typingFrom = level;
                  return typed;
                },
              ),
              QTextTypeField<int>(
                  element: root.element('nets') as FieldInstance<int>),
            ]),
          ),
        ),
      ),
    ));
    await tester.pumpAndSettle();
  }

  testWidgets('empty, it asks for a tap to scan the label', (tester) async {
    buildForm();
    await pumpField(tester, null);

    expect(find.text('اضغط لمسح الملصق'), findsOneWidget);
    expect(find.byIcon(Icons.qr_code_scanner), findsOneWidget);
    expect(find.widgetWithText(TextButton, 'كتابة الرمز'), findsOneWidget);
  });

  testWidgets(
      '«كتابة الرمز» under it: a typed bale stores (00) alone, and fills the '
      'count typed and TYPED', (tester) async {
    buildForm();
    final typed = code('(00)069733253918768274');
    await pumpField(tester, null,
        typed: EnteredCode(typed, EntryMethod.typed, count: 46));

    await tester.tap(find.widgetWithText(TextButton, 'كتابة الرمز'));
    await tester.pumpAndSettle();

    expect(opened, 0, reason: 'the camera stays closed');
    expect(typingFrom, isNull, reason: 'an empty field starts on a bale');
    expect(root.element('code').value, '(00)069733253918768274');
    expect(root.element('nets').value, 46);
    expect(root.element('how').value, 'TYPED');
    expect(find.textContaining('الملصق:'), findsNothing,
        reason: 'a typed bale carries no count of its own');
    expect(find.byIcon(Icons.keyboard), findsNWidgets(2),
        reason: 'the field\'s icon, and «كتابة الرمز»\'s');
    expect(find.text('مكتوب'), findsOneWidget);
  });

  testWidgets('typed entry starts on the level the field holds',
      (tester) async {
    buildForm();
    await pumpField(tester, code(netCode));
    await tester.tap(field);
    await tester.pumpAndSettle();

    await tester.tap(find.widgetWithText(TextButton, 'كتابة الرمز'));
    await tester.pumpAndSettle();

    expect(typingFrom, CodeLevel.tradeItem);
    expect(root.element('code').value, netCode,
        reason: 'closed without a code, nothing changes');
  });

  testWidgets(
      'a scanned bale stores its normalized code, and fills its count and '
      'SCANNED', (tester) async {
    buildForm();
    await pumpField(tester, code(baleCode));

    await tester.tap(field);
    await tester.pumpAndSettle();

    expect(opened, 1);
    expect(root.element('code').value, baleCode);
    expect(root.element('nets').value, 50);
    expect(root.element('how').value, 'SCANNED');
    expect(find.text('من الملصق: 50'), findsOneWidget);
    expect(find.text('وحدة شحن \u2066…\u20608274\u2069'), findsOneWidget,
        reason: 'line 1: the level and the tail');
    expect(
        find.text('العدد: \u206650\u2069 · تشغيلة \u2066YE522545\u2069 · '
            'إنتاج \u206612/2025\u2069'),
        findsOneWidget,
        reason: 'line 2: what the label says');
    expect(find.byIcon(Icons.qr_code_scanner), findsOneWidget);
  });

  testWidgets(
      'the count changed by hand: «على الملصق: 50», in the tertiary colour',
      (tester) async {
    buildForm();
    await pumpField(tester, code(baleCode));
    await tester.tap(field);
    await tester.pumpAndSettle();

    await tester.enterText(find.byType(TextField), '46');
    await tester.pumpAndSettle();

    expect(root.element('nets').value, 46);
    expect(find.text('من الملصق: 50'), findsNothing);
    final helper = tester.widget<Text>(find.text('على الملصق: 50'));
    final theme = appTheme();
    expect(
      helper.style?.color ??
          DefaultTextStyle.of(tester.element(find.text('على الملصق: 50')))
              .style
              .color,
      theme.colorScheme.tertiary,
    );
  });

  testWidgets('a net fills 1 and shows no label count', (tester) async {
    buildForm();
    await pumpField(tester, code(netCode));
    await tester.tap(field);
    await tester.pumpAndSettle();

    expect(root.element('code').value, netCode);
    expect(root.element('nets').value, 1);
    expect(find.textContaining('الملصق:'), findsNothing);
  });

  testWidgets('closing the camera without a label changes nothing',
      (tester) async {
    buildForm();
    await pumpField(tester, null);
    await tester.tap(field);
    await tester.pumpAndSettle();

    expect(opened, 1);
    expect(root.element('code').value, isNull);
    expect(root.element('nets').value, isNull);
  });

  testWidgets(
      'fills naming no field of the form: the field says it cannot scan, '
      'and a tap opens nothing', (tester) async {
    buildForm(fills: const {'count': 'bales'});
    await pumpField(tester, code(baleCode));

    expect(
      find.text('لا يعمل المسح في هذا الحقل: إعداداته في الاستمارة غير صحيحة. أبلغ مشرفك.'),
      findsOneWidget,
    );
    await tester.tap(field, warnIfMissed: false);
    await tester.pumpAndSettle();
    expect(opened, 0);
    expect(root.element('code').value, isNull);
  });

  testWidgets(
      'fills naming no field of the form, and a raw scan an app up to 6.1.x '
      'stored: the field says its settings are wrong and to tell the '
      'supervisor, and the record can be made final: the person cannot mend '
      'it, and the upload judges it', (tester) async {
    buildForm(
        fills: const {'count': 'bales'},
        value: const {'code': baleNumberStrip, 'nets': 50});
    await pumpField(tester, code(baleCode));

    expect(
      find.text('لا يعمل المسح في هذا الحقل: إعداداته في الاستمارة غير صحيحة. أبلغ مشرفك.'),
      findsOneWidget,
    );
    expect(find.textContaining('غير مقبول'), findsNothing);
    expect(root.element('code').hasErrors, isFalse);
    expect(root.hasErrors, isFalse);
    expect(instance.form.valid, isTrue);
    expect(root.element('code').value, baleNumberStrip,
        reason: 'the stored value is kept as stored');
  });

  testWidgets(
      'a raw scan an app up to 6.1.x stored: the field says so on opening, '
      'the record cannot be made final, and a scan mends it', (tester) async {
    buildForm(value: const {'code': baleNumberStrip});
    await pumpField(tester, code(baleCode));

    expect(
      find.text('رمز هذا الملصق غير مقبول. امسح الملصق من جديد، أو اكتب الرمز.'),
      findsOneWidget,
      reason: 'shown at once, not only once the field is touched',
    );
    expect(instance.form.valid, isFalse);
    expect(root.element('code').value, baleNumberStrip,
        reason: 'the stored value is kept as stored');

    await tester.tap(field);
    await tester.pumpAndSettle();

    expect(root.element('code').value, baleCode);
    expect(find.textContaining('غير مقبول'), findsNothing);
    expect(instance.form.valid, isTrue);
  });
}
