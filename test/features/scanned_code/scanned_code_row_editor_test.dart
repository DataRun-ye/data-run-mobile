import 'package:datarunmobile/app/di/injection.dart';
import 'package:datarunmobile/core/form/builder/form_element_builder.dart';
import 'package:datarunmobile/core/form/builder/form_element_control_builder.dart';
import 'package:datarunmobile/core/form/ui/factories/hint_provider.dart';
import 'package:datarunmobile/core/form/ui/factories/hint_provider_impl.dart';
import 'package:datarunmobile/database/app_database.dart';
import 'package:datarunmobile/features/form_submission/application/element/form_element.dart';
import 'package:datarunmobile/features/form_submission/application/element/form_instance.dart';
import 'package:datarunmobile/features/form_submission/application/element/form_metadata.dart';
import 'package:datarunmobile/features/form_submission/application/field_context_registry.dart';
import 'package:datarunmobile/features/form_submission/application/repeat_row_edit_session.dart';
import 'package:datarunmobile/features/form_submission/presentation/section/edit_row_screen.dart';
import 'package:datarunmobile/features/form_submission/presentation/widgets/form_metadata_inherit_widget.dart';
import 'package:datarunmobile/features/scanned_code/presentation/scanned_code_field.dart';
import 'package:datarunmobile/features/scanned_code/presentation/typed_entry_dialog.dart';
import 'package:datarunmobile/generated/l10n.dart';
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:reactive_forms/reactive_forms.dart';

import '../../dev/support/form_template_fixture.dart';
import '../../support/app_theme.dart';
import 'support/fake_scanner_platform.dart';
import 'support/itn_labels.dart';

/// A scanned-code field in a repeat's row editor, as the form shows it: the
/// row's own count and entry fields are the ones a code fills; a raw scan
/// an app up to 6.1.x stored in the row keeps the row from being saved
/// until it is mended; and a code another row holds is refused, scanned or
/// typed (R6), as the scan screen refuses it. Every code here is invented.
void main() {
  setUpAll(() => S.load(const Locale('ar')));
  final platform = useFakeScanner();

  late AppDatabase database;
  late FormInstance instance;
  late RepeatSection bales;

  /// [scanSettings] false: the code field has none, as the deployed
  /// receipt of version 3 has it.
  void build(List<Map<String, Object?>> rows, {bool scanSettings = true}) {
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
          'path': 'bales.code',
          'parent': 'bales-section',
          if (scanSettings)
            'scan': {
              'fills': {'count': 'nets', 'entryMethod': 'how'},
            },
        },
        {
          'id': 'nets-field',
          'name': 'nets',
          'label': {'ar': 'العدد'},
          'type': 'IntegerPositive',
          'path': 'bales.nets',
          'parent': 'bales-section',
        },
        {
          'id': 'how-field',
          'name': 'how',
          'type': 'Text',
          'path': 'bales.how',
          'parent': 'bales-section',
        },
      ],
      'sections': [
        {
          'id': 'bales-section',
          'name': 'bales',
          'path': 'bales',
          'repeatable': true,
        },
      ],
    });
    final value = <String, Object?>{
      'bales': [
        for (final (index, row) in rows.indexed) {'_id': 'row-$index', ...row},
      ],
    };
    final form = FormGroup(
        FormElementControlBuilder.formDataControls(repository, value));
    final root = Section(
      template: repository.rootSection,
      form: form,
      elements: FormElementBuilder.buildFormElements(form, repository,
          initialFormValue: value),
    )
      ..bindControlReferences()
      ..resolveDependencies()
      ..evaluate(emitEvent: false);
    bales = root.element('bales') as RepeatSection;
    instance = FormInstance(
      submissionId: 'submission-1',
      entryStarted: DateTime.utc(2026, 12, 29),
      enabled: true,
      form: form,
      rootSection: root,
      formFlatTemplate: repository,
      formMetadata:
          const FormMetadata(formId: 'receipt', versionUid: 'receipt-v1'),
      fieldKeysRegistery: appLocator<FieldContextRegistry>(),
    );
    appLocator.registerSingleton<FormInstance>(instance);
  }

  setUp(() async {
    await appLocator.reset();
    database = AppDatabase(
        executor: NativeDatabase.memory(), userId: 'scanned-row-test');
    appLocator
      ..registerSingleton<AppDatabase>(database)
      ..registerSingleton<HintProvider>(const HintProviderImpl())
      ..registerSingleton<FieldContextRegistry>(FieldContextRegistry());
  });

  tearDown(() async {
    instance.dispose();
    await database.close();
    await appLocator.reset();
  });

  late RepeatRowEditSession session;

  /// The row editor on [row], the first when null; [isNew] for a row
  /// «إضافة» added.
  Future<void> pumpEditor(WidgetTester tester,
      {RepeatItemInstance? row, bool isNew = false}) async {
    final item = row ?? bales.elements.first;
    // As the repeat table opens a row: its controls made first.
    instance.materializeRepeatItem(item);
    session = RepeatRowEditSession(
      formInstance: instance,
      parent: bales,
      item: item,
      isNew: isNew,
    );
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
        home: FormMetadataWidget(
          formMetadata: instance.formMetadata,
          child: ReactiveForm(
            formGroup: item.elementControl,
            child: EditRowScreen(
              item: item,
              session: session,
              onSave: () async => true,
              onSaveError: (_, __) {},
            ),
          ),
        ),
      ),
    ));
    await tester.pumpAndSettle();
  }

  /// [number] and [count] typed into the typed entry open, then
  /// «استخدام الرمز».
  Future<void> typeInto(WidgetTester tester, String number, String count) async {
    final boxes = find.descendant(
        of: find.byType(TypedEntryDialog), matching: find.byType(TextField));
    await tester.enterText(boxes.at(0), number);
    await tester.enterText(boxes.at(1), count);
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(FilledButton, 'استخدام الرمز'));
    await tester.pumpAndSettle();
  }

  /// Typed entry closed with ✕, what was typed in it not given: ✕ asks
  /// first, and «خروج دون حفظ» closes it.
  Future<void> leaveTypedEntry(WidgetTester tester) async {
    await tester.tap(find.byTooltip('إغلاق'));
    await tester.pumpAndSettle();
    expect(find.text('هل تريد الخروج دون حفظ؟'), findsOneWidget);
    await tester.tap(find.widgetWithText(TextButton, 'خروج دون حفظ'));
    await tester.pumpAndSettle();
    expect(find.byType(TypedEntryDialog), findsNothing);
  }

  /// «كتابة الرمز» under the field, then [number] and [count] typed.
  Future<void> typeBale(WidgetTester tester, String number, String count) async {
    await tester.tap(find.widgetWithText(TextButton, 'كتابة الرمز'));
    await tester.pumpAndSettle();
    await typeInto(tester, number, count);
  }

  /// A tap on the field, and the camera started.
  Future<void> openCamera(WidgetTester tester) async {
    await tester.tap(find.descendant(
        of: find.byType(ScannedCodeField),
        matching: find.byType(InputDecorator)));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    await settleCamera(tester);
  }

  /// A tap on the field, the camera started, and the bale of [baleCode]
  /// shown to it whole.
  Future<void> scanBale(WidgetTester tester) async {
    await openCamera(tester);
    platform().frame([baleNumberStrip, baleContentStrip]);
    await tester.pump();
    await tester.pump();
  }

  /// The row «إضافة» adds under the rows [build] made, as the repeat table
  /// adds it before its editor opens.
  RepeatItemInstance addRow() => instance.appendRow(bales);

  testWidgets(
      'a raw scan stored in the row: the field says scan, type or delete the '
      'row, and the row cannot be saved until the code is typed',
      (tester) async {
    build([
      {'code': baleNumberStrip, 'nets': 50, 'how': 'SCANNED'},
    ]);
    await pumpEditor(tester);

    expect(find.byType(ScannedCodeField), findsOneWidget);
    expect(
      find.text('رمز هذا الملصق غير مقبول. امسحه مرة أخرى، أو اكتب '
          'الرمز، أو احذف الصف.'),
      findsOneWidget,
    );
    expect(session.isValid, isFalse);

    await typeBale(tester, '069733253918768274', '46');

    final row = bales.elements.first;
    expect(row.element('code').value, '(00)069733253918768274');
    expect(row.element('nets').value, 46);
    expect(row.element('how').value, 'TYPED');
    expect(find.textContaining('غير مقبول'), findsNothing);
    expect(session.isValid, isTrue);
    expect(find.byTooltip(S.current.saveAndClose), findsOneWidget,
        reason: 'mended, the row can be saved');
  });

  testWidgets('a code typed in a row fills that row\'s count, not another\'s',
      (tester) async {
    build([
      {'code': baleCode, 'nets': 50, 'how': 'SCANNED'},
      {'code': '(00)069733253918768281', 'nets': 30, 'how': 'TYPED'},
    ]);
    await pumpEditor(tester);

    await typeBale(tester, '069733253918768298', '12');

    expect(bales.elements[0].element('code').value, '(00)069733253918768298');
    expect(bales.elements[0].element('nets').value, 12);
    expect(bales.elements[1].element('code').value, '(00)069733253918768281');
    expect(bales.elements[1].element('nets').value, 30);
  });

  group('a code another row of the record holds is refused (R6)', () {
    testWidgets(
        'a bale already in row 1, scanned into a row «إضافة» added: «مكرر» '
        'with the row, the camera stays open, and the field stays empty',
        (tester) async {
      build([
        {'code': baleCode, 'nets': 50, 'how': 'SCANNED'},
      ]);
      final added = addRow();
      await pumpEditor(tester, row: added, isNew: true);

      await scanBale(tester);

      expect(find.text('مكرر'), findsOneWidget);
      expect(find.text('هذا الملصق مُضاف من قبل في الصف 1.'), findsOneWidget);
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(find.byType(ScannedCodeField), findsOneWidget,
          reason: 'back on the row editor');
      expect(added.element('code').value, isNull);
      expect(added.element('nets').value, isNull);
      expect(added.element('how').value, isNull);
    });

    testWidgets(
        'the same bale typed into that row: «مكرر» under the number, typed '
        'entry stays open, and the field stays empty', (tester) async {
      build([
        {'code': baleCode, 'nets': 50, 'how': 'SCANNED'},
      ]);
      final added = addRow();
      await pumpEditor(tester, row: added, isNew: true);

      await typeBale(tester, '069733253918768274', '50');

      expect(find.text('مكرر: هذا الملصق مُضاف من قبل في الصف 1.'),
          findsOneWidget);
      expect(find.byType(TypedEntryDialog), findsOneWidget,
          reason: 'refused, it stays open');
      await leaveTypedEntry(tester);
      expect(added.element('code').value, isNull);
      expect(added.element('nets').value, isNull);
    });

    testWidgets(
        'an existing row changed to the bale row 2 holds, scanned or typed: '
        '«مكرر» with row 2, and the row keeps its own bale', (tester) async {
      build([
        {'code': '(00)069733253918768281', 'nets': 30, 'how': 'TYPED'},
        {'code': baleCode, 'nets': 50, 'how': 'SCANNED'},
      ]);
      await pumpEditor(tester);
      final row = bales.elements.first;

      await scanBale(tester);
      expect(find.text('هذا الملصق مُضاف من قبل في الصف 2.'), findsOneWidget);
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();

      await typeBale(tester, '069733253918768274', '50');
      expect(find.text('مكرر: هذا الملصق مُضاف من قبل في الصف 2.'),
          findsOneWidget);
      await leaveTypedEntry(tester);

      expect(row.element('code').value, '(00)069733253918768281');
      expect(row.element('nets').value, 30);
      expect(row.element('how').value, 'TYPED');
    });

    testWidgets(
        'a field without scan settings, as a receipt of version 3 has it: a '
        'bale row 1 holds, typed into another row, is taken (received, then '
        'returned)', (tester) async {
      build([
        {'code': baleCode, 'nets': 50, 'how': 'SCANNED'},
      ], scanSettings: false);
      final added = addRow();
      await pumpEditor(tester, row: added, isNew: true);

      await tester.tap(find.widgetWithText(TextButton, 'كتابة الرمز'));
      await tester.pumpAndSettle();
      await tester.enterText(
          find.descendant(
              of: find.byType(TypedEntryDialog),
              matching: find.byType(TextField)),
          '069733253918768274');
      await tester.pumpAndSettle();
      expect(find.textContaining('مكرر'), findsNothing);
      await tester.tap(find.widgetWithText(FilledButton, 'استخدام الرمز'));
      await tester.pumpAndSettle();

      expect(find.byType(TypedEntryDialog), findsNothing);
      expect(added.element('code').value, '(00)069733253918768274');
    });

    testWidgets(
        'a typed bale scanned again in its own row: accepted, the label\'s '
        'code, count and SCANNED in that row', (tester) async {
      build([
        {'code': '(00)069733253918768274', 'nets': 46, 'how': 'TYPED'},
        {'code': '(00)069733253918768281', 'nets': 30, 'how': 'TYPED'},
      ]);
      await pumpEditor(tester);

      await scanBale(tester);
      await tester.pump(const Duration(milliseconds: 300));
      await tester.pumpAndSettle();

      expect(find.text('مكرر'), findsNothing);
      final row = bales.elements.first;
      expect(row.element('code').value, baleCode);
      expect(row.element('nets').value, 50);
      expect(row.element('how').value, 'SCANNED');
    });
  });

  group(
      'a typed bale\'s count of 0, which the row\'s count field refuses: '
      'its message under the count, and the field stays empty', () {
    const atLeastOne = 'يجب أن تكون القيمة أكبر من أو تساوي 1.';

    testWidgets('typed from «كتابة الرمز» under the field', (tester) async {
      build(const []);
      final added = addRow();
      await pumpEditor(tester, row: added, isNew: true);

      await typeBale(tester, '069733253918768274', '0');

      expect(find.text(atLeastOne), findsOneWidget);
      expect(find.byType(TypedEntryDialog), findsOneWidget,
          reason: 'refused, it stays open');
      await leaveTypedEntry(tester);
      expect(added.element('code').value, isNull);
      expect(added.element('nets').value, isNull);
    });

    testWidgets('typed from the camera\'s «كتابة الرمز»', (tester) async {
      build(const []);
      final added = addRow();
      await pumpEditor(tester, row: added, isNew: true);
      await openCamera(tester);
      await tester.tap(find.widgetWithText(OutlinedButton, 'كتابة الرمز'));
      await tester.pumpAndSettle();

      await typeInto(tester, '069733253918768274', '0');

      expect(find.text(atLeastOne), findsOneWidget);
      expect(find.byType(TypedEntryDialog), findsOneWidget,
          reason: 'refused, it stays open');
      await leaveTypedEntry(tester);
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(find.byType(ScannedCodeField), findsOneWidget,
          reason: 'back on the row editor');
      expect(added.element('code').value, isNull);
      expect(added.element('nets').value, isNull);
    });
  });
}
