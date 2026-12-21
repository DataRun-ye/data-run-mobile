import 'package:datarunmobile/app/di/injection.dart';
import 'package:datarunmobile/core/form/builder/form_element_builder.dart';
import 'package:datarunmobile/core/form/builder/form_element_control_builder.dart';
import 'package:datarunmobile/data/form_template_repository.dart';
import 'package:datarunmobile/database/app_database.dart';
import 'package:datarunmobile/database/shared/form_template_model.dart';
import 'package:datarunmobile/database/shared/submission_status.dart';
import 'package:datarunmobile/features/form_submission/application/element/form_element.dart';
import 'package:datarunmobile/features/form_submission/application/element/form_instance.dart';
import 'package:datarunmobile/features/form_submission/application/element/form_metadata.dart';
import 'package:datarunmobile/features/form_submission/application/field_context_registry.dart';
import 'package:datarunmobile/features/form_submission/presentation/widgets/hidden_content_save_guard.dart';
import 'package:datarunmobile/generated/l10n.dart';
import 'package:drift/drift.dart' show Value;
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:reactive_forms/reactive_forms.dart';

import '../../support/app_theme.dart';
import '../../support/records_harness.dart';

/// The form screen's save asks first when it would delete content the
/// record holds that a rule now hides: «متابعة التعديل» (the default)
/// writes nothing, «احذفها واحفظ» saves what shows. Every name and value is
/// invented.
void main() {
  late AppDatabase db;
  late FormTemplateModel form;
  late ({FormInstance instance, Section root}) graph;

  final dialog = find.byKey(const ValueKey('hidden-content-save'));
  final keepEditing = find.byKey(const ValueKey('hidden-content-keep-editing'));
  final deleteAndSave =
      find.byKey(const ValueKey('hidden-content-delete-and-save'));

  setUp(() async {
    await appLocator.reset();
    db = AppDatabase(executor: NativeDatabase.memory(), userId: 'guard-test');
    appLocator.registerSingleton<AppDatabase>(db);
    form = await storeTestForm(db, 'form-guard',
        label: 'Visit',
        sections: [
          testSection('main', label: 'Visit'),
          testSection('rows', repeatable: true, order: 2, label: 'Members')
            ..['rules'] = [
              {
                'field': 'rows',
                'expression': "#{status} == 'DONE'",
                'action': 'Show',
              },
            ],
        ],
        fields: [
          testField('sta01', 'status', 'Progress', 'main', 'Visit status'),
          testField('cnt01', 'count', 'Integer', 'rows', 'Count'),
        ]);
    final stored = <String, dynamic>{
      'main': {'status': 'DONE'},
      'rows': [
        for (var i = 0; i < 3; i++) {'_id': 'row$i', 'count': i + 1},
      ],
    };
    await db.into(db.dataInstances).insert(DataInstancesCompanion.insert(
          id: 'rec00000001',
          formTemplate: 'form-guard',
          templateVersion: testVersionId('form-guard', 1),
          syncState: InstanceSyncStatus.draft,
          isToUpdate: false,
          formData: Value(stored),
        ));
    graph = _build(
        FormTemplateRepository.inMemory(formTemplateModel: form), stored);
  });

  tearDown(() async {
    graph.instance.dispose();
    await db.close();
    await appLocator.reset();
  });

  void hideTheRows() =>
      ((graph.root.element('main') as Section).element('status')
              as FieldInstance<String>)
          .updateValue('NOT_STARTED', emitEvent: false);

  Future<Map<String, dynamic>> storedData(WidgetTester tester) async =>
      (await tester.runAsync(() async => (await (db.select(db.dataInstances)
                    ..where((r) => r.id.equals('rec00000001')))
                  .getSingle())
              .formData!))!;

  /// A screen whose save button saves as the form screen's does.
  Future<List<bool>> pumpHost(WidgetTester tester,
      {Size screen = const Size(360, 640),
      double textScale = 1,
      Locale locale = const Locale('ar'),
      Brightness brightness = Brightness.light}) async {
    final results = <bool>[];
    tester.view.devicePixelRatio = 3;
    tester.view.physicalSize = screen * 3;
    addTearDown(tester.view.reset);
    tester.platformDispatcher.textScaleFactorTestValue = textScale;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    await tester.pumpWidget(MaterialApp(
      locale: locale,
      theme: appTheme(brightness: brightness),
      localizationsDelegates: const [
        S.delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
      ],
      supportedLocales: S.delegate.supportedLocales,
      home: Builder(
        builder: (context) => Scaffold(
          body: Center(
            child: FilledButton(
              onPressed: () async =>
                  results.add(await saveFormAskingFirst(context, graph.instance)),
              child: const Text('Save the form'),
            ),
          ),
        ),
      ),
    ));
    await tester.pumpAndSettle();
    await S.load(locale);
    return results;
  }

  Future<void> tapSave(WidgetTester tester) async {
    await tester.tap(find.text('Save the form'));
    await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 20)));
    await tester.pumpAndSettle();
  }

  testWidgets('nothing hidden: no question, the save goes', (tester) async {
    final results = await pumpHost(tester);
    await tapSave(tester);
    expect(dialog, findsNothing);
    expect(results, [true]);
    expect(((await storedData(tester))['rows'] as List), hasLength(3));
  });

  for (final (screen, scale, locale, brightness) in [
    (const Size(360, 640), 1.0, const Locale('ar'), Brightness.light),
    (const Size(360, 640), 2.0, const Locale('ar'), Brightness.dark),
    (const Size(1280, 800), 1.3, const Locale('en'), Brightness.dark),
  ]) {
    testWidgets(
        'a status that hides the stored rows: the question names them, '
        '«متابعة التعديل» writes nothing, «احذفها واحفظ» saves what shows '
        '(${screen.width.toInt()}, text $scale, ${locale.languageCode}, '
        '${brightness.name})', (tester) async {
      final results = await pumpHost(tester,
          screen: screen,
          textScale: scale,
          locale: locale,
          brightness: brightness);
      hideTheRows();

      await tapSave(tester);
      expect(dialog, findsOneWidget);
      expect(tester.takeException(), isNull, reason: 'no overflow');
      final s = S.current;
      expect(find.text(s.hiddenDropTitle), findsOneWidget);
      final line = 'Members (${s.hiddenDropRows(3)})${s.listSeparator}'
          '${s.hiddenDropBecause('Visit status')}';
      await tester.scrollUntilVisible(find.text(line), 50,
          scrollable: find.descendant(
              of: dialog, matching: find.byType(Scrollable)));
      expect(find.text(line), findsOneWidget);
      expect(tester.widget(find.ancestor(
              of: find.text(s.hiddenDropKeepEditing),
              matching: find.byType(FilledButton))),
          isA<FilledButton>().having((b) => b.autofocus, 'default', isTrue));

      await tester.ensureVisible(keepEditing);
      expect(isOnScreen(tester, keepEditing, screen), isTrue);
      await tester.tap(keepEditing);
      await tester.pumpAndSettle();
      expect(dialog, findsNothing);
      expect(results, [false]);
      expect(((await storedData(tester))['rows'] as List), hasLength(3),
          reason: 'nothing written');

      await tapSave(tester);
      await tester.ensureVisible(deleteAndSave);
      expect(isOnScreen(tester, deleteAndSave, screen), isTrue);
      await tester.tap(deleteAndSave);
      await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 20)));
      await tester.pumpAndSettle();
      expect(results, [false, true]);
      final saved = await storedData(tester);
      expect(saved.containsKey('rows'), isFalse, reason: 'what shows is saved');
      expect(saved['main'], {'status': 'NOT_STARTED'});
    });
  }

  test(
      'a record of 600 stored rows: what a save would delete is told at '
      'once', () async {
    final rows = [
      for (var i = 0; i < 600; i++) {'_id': 'row$i', 'count': i},
    ];
    final big = <String, dynamic>{
      'main': {'status': 'DONE'},
      'rows': rows,
    };
    await (db.update(db.dataInstances)
          ..where((r) => r.id.equals('rec00000001')))
        .write(DataInstancesCompanion(formData: Value(big)));
    graph.instance.dispose();
    graph = _build(
        FormTemplateRepository.inMemory(formTemplateModel: form), big);
    hideTheRows();

    final watch = Stopwatch()..start();
    final hidden = await graph.instance.hiddenStoredContent();
    watch.stop();
    // ignore: avoid_print
    print('hidden content of 600 rows: ${watch.elapsedMilliseconds} ms');
    expect(hidden.single.rows, 600);
    expect(watch.elapsed, lessThan(const Duration(seconds: 2)));
  });
}

({FormInstance instance, Section root}) _build(
    FormTemplateRepository repository, Map<String, Object?> initialValue) {
  final form = FormGroup(
    FormElementControlBuilder.formDataControls(repository, initialValue),
  );
  final root = Section(
    template: repository.rootSection,
    form: form,
    elements: FormElementBuilder.buildFormElements(
      form,
      repository,
      initialFormValue: initialValue,
    ),
  )
    ..bindControlReferences()
    ..resolveDependencies()
    ..evaluate(emitEvent: false);
  final instance = FormInstance(
    submissionId: 'rec00000001',
    entryStarted: DateTime(2026),
    enabled: true,
    initialValue: initialValue,
    form: form,
    rootSection: root,
    formFlatTemplate: repository,
    formMetadata: FormMetadata(
      formId: repository.template.id,
      versionUid: repository.template.versionUid,
      submission: 'rec00000001',
    ),
    fieldKeysRegistery: FieldContextRegistry(),
  );
  return (instance: instance, root: root);
}
