import 'package:datarunmobile/app/di/injection.dart';
import 'package:datarunmobile/core/main_constants.dart';
import 'package:datarunmobile/core/util/contrast.dart';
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
import 'package:datarunmobile/features/form_submission/application/form_scope.dart';
import 'package:datarunmobile/features/form_submission/application/repeat_row_edit_session.dart';
import 'package:datarunmobile/features/form_submission/presentation/form_submission_screen.widget.dart';
import 'package:datarunmobile/features/form_submission/presentation/widgets/hidden_content_save_guard.dart';
import 'package:datarunmobile/generated/l10n.dart';
import 'package:drift/drift.dart'
    show ApplyInterceptor, QueryExecutor, QueryInterceptor, Value;
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart' show RenderParagraph;
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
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
  late FormTemplateRepository repository;
  late ({FormInstance instance, Section root}) graph;
  late _RecordReads reads;

  final dialog = find.byKey(const ValueKey('hidden-content-save'));
  final keepEditing = find.byKey(const ValueKey('hidden-content-keep-editing'));
  final deleteAndSave =
      find.byKey(const ValueKey('hidden-content-delete-and-save'));
  final leaveUnsaved = find.byKey(const ValueKey('hidden-content-leave'));

  setUp(() async {
    await appLocator.reset();
    reads = _RecordReads();
    db = AppDatabase(
        executor: NativeDatabase.memory().interceptWith(reads),
        userId: 'guard-test');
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
    repository = FormTemplateRepository.inMemory(formTemplateModel: form);
    graph = _build(repository, stored);
  });

  tearDown(() async {
    await closeFormScope('rec00000001');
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

  /// A stand-in screen whose button calls [saveFormAskingFirst], the
  /// function the form screen's save calls; the form screen itself, its
  /// back and its save button, is driven in the group 'the form screen'.
  Future<List<HiddenContentAnswer>> pumpHost(WidgetTester tester,
      {Size screen = const Size(360, 640),
      double textScale = 1,
      Locale locale = const Locale('ar'),
      Brightness brightness = Brightness.light}) async {
    final results = <HiddenContentAnswer>[];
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

  Future<void> settle(WidgetTester tester) async {
    for (var i = 0; i < 4; i++) {
      await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 20)));
      await tester.pumpAndSettle();
    }
  }

  Future<void> tapSave(WidgetTester tester) async {
    await tester.tap(find.text('Save the form'));
    await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 20)));
    await tester.pumpAndSettle();
  }

  testWidgets(
      'nothing hidden: no question, the save goes, the record read once '
      'for the question and the save', (tester) async {
    final results = await pumpHost(tester);
    reads.records = 0;
    await tapSave(tester);
    expect(dialog, findsNothing);
    expect(results, [HiddenContentAnswer.save]);
    expect(reads.records, 1);
    expect(((await storedData(tester))['rows'] as List), hasLength(3));
  });

  testWidgets(
      'the row editor\'s save, nothing hidden: the record read once for the '
      'question and the save', (tester) async {
    final rows = graph.root.element('rows') as RepeatSection;
    final row = rows.elements.first;
    graph.instance.materializeRepeatItem(row);
    final session = RepeatRowEditSession(
        formInstance: graph.instance, parent: rows, item: row, isNew: false);
    (row.element('count') as FieldInstance<int>).updateValue(9);
    final saved = <bool>[];
    await tester.pumpWidget(MaterialApp(
      home: Builder(
        builder: (context) => FilledButton(
          onPressed: () async =>
              saved.add(await saveRowAskingFirst(context, session)),
          child: const Text('Save the row'),
        ),
      ),
    ));
    reads.records = 0;
    await tester.tap(find.text('Save the row'));
    await settle(tester);
    expect(saved, [true]);
    expect(reads.records, 1);
    expect(((await storedData(tester))['rows'] as List).first['count'], 9);
  });

  testWidgets(
      'a row changed apart from its editor (the scan screen\'s count), '
      'nothing hidden: no question, the row saved, the record read once '
      'for the question and the save', (tester) async {
    final rows = graph.root.element('rows') as RepeatSection;
    final row = rows.elements.first;
    (row.element('count') as FieldInstance<int>).updateValue(9);
    final saved = <bool>[];
    await tester.pumpWidget(MaterialApp(
      localizationsDelegates: const [
        S.delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
      ],
      home: Builder(
        builder: (context) => FilledButton(
          onPressed: () async => saved.add(
              await saveRowChangeAskingFirst(context, graph.instance, row)),
          child: const Text('Save the row'),
        ),
      ),
    ));
    reads.records = 0;
    await tester.tap(find.text('Save the row'));
    await settle(tester);
    expect(dialog, findsNothing);
    expect(saved, [true]);
    expect(reads.records, 1);
    expect(((await storedData(tester))['rows'] as List).first['count'], 9);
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
      expect(results, [HiddenContentAnswer.keepEditing]);
      expect(((await storedData(tester))['rows'] as List), hasLength(3),
          reason: 'nothing written');

      await tapSave(tester);
      await tester.ensureVisible(deleteAndSave);
      expect(isOnScreen(tester, deleteAndSave, screen), isTrue);
      await tester.tap(deleteAndSave);
      await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 20)));
      await tester.pumpAndSettle();
      expect(results,
          [HiddenContentAnswer.keepEditing, HiddenContentAnswer.save]);
      final saved = await storedData(tester);
      expect(saved.containsKey('rows'), isFalse, reason: 'what shows is saved');
      expect(saved['main'], {'status': 'NOT_STARTED'});
    });
  }

  group('the form screen', () {
    final screen = find.byType(FormSubmissionScreen);

    /// The form screen as the form flow opens it, over a page it returns
    /// to: its objects in the record's scope, its back and save button
    /// its own.
    Future<void> openForm(WidgetTester tester,
        {Size size = const Size(360, 640),
        double textScale = 1,
        Locale locale = const Locale('ar'),
        Brightness brightness = Brightness.light}) async {
      // A draft on a place whose grant adds records of the form: editable.
      await tester.runAsync(() async {
        await storeTestAssignment(db, assignment: 'a-1', orgUnit: 'ou-1');
        await grantTestForm(db, 'form-guard', ['a-1']);
        await (db.update(db.dataInstances)
              ..where((r) => r.id.equals('rec00000001')))
            .write(const DataInstancesCompanion(assignment: Value('a-1')));
      });
      await tester.runAsync(() => openFormScope('rec00000001', (getIt) async {
            getIt
              ..registerSingleton<FormTemplateRepository>(repository)
              ..registerSingleton<FormInstance>(graph.instance)
              ..registerSingleton<FieldContextRegistry>(
                  graph.instance.fieldKeysRegistery);
          }));
      tester.view.devicePixelRatio = 3;
      tester.view.physicalSize = size * 3;
      addTearDown(tester.view.reset);
      tester.platformDispatcher.textScaleFactorTestValue = textScale;
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      await tester.pumpWidget(ProviderScope(
        child: MaterialApp(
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
                  onPressed: () => Navigator.of(context).push(
                    MaterialPageRoute<void>(
                      builder: (_) => FormSubmissionScreen(
                        submissionId: 'rec00000001',
                        formId: 'form-guard',
                        versionId: testVersionId('form-guard', 1),
                      ),
                    ),
                  ),
                  child: const Text('Records'),
                ),
              ),
            ),
          ),
        ),
      ));
      await S.load(locale);
      await tester.tap(find.text('Records'));
      await settle(tester);
      expect(screen, findsOneWidget);
    }

    /// The status changed to one that hides the 3 stored rows: an edit.
    void editHidingTheRows() {
      hideTheRows();
      graph.instance.form.markAsDirty();
    }

    Future<void> back(WidgetTester tester) async {
      await tester.binding.handlePopRoute();
      await settle(tester);
    }

    for (final brightness in Brightness.values) {
      testWidgets(
          'a repeat table\'s "+" paints its icon whole, in its button\'s own '
          'colour, not at the table\'s 54 % (${brightness.name})',
          (tester) async {
        await openForm(tester, brightness: brightness);
        final cs = appTheme(brightness: brightness).colorScheme;
        final add = find.descendant(
            of: find.byType(ElevatedButton), matching: find.byIcon(Icons.add));
        expect(add, findsOneWidget);
        final icon = tester
            .widget<RichText>(
                find.descendant(of: add, matching: find.byType(RichText)))
            .text
            .style!
            .color!;
        expect(icon.a, 1.0, reason: 'drawn whole');
        expect(icon, cs.onPrimary, reason: 'its button\'s "on" colour');
        expect(contrastRatio(icon, cs.primary), greaterThanOrEqualTo(4.5));
      });
    }

    testWidgets(
        'opens on the form\'s fields: no tab bar, and no «الرئيسية» tab, '
        'which showed only a placeholder', (tester) async {
      await openForm(tester);

      expect(find.byType(NavigationBar), findsNothing);
      expect(find.byType(Placeholder), findsNothing);
      expect(find.text('Visit status'), findsOneWidget,
          reason: 'the form\'s first field shows at once');
      expect(find.byType(FloatingActionButton), findsOneWidget,
          reason: 'the save button floats over the form');
    });

    testWidgets(
        'back with an edit that hides stored rows: the question offers '
        '«اخرج دون حفظ», which leaves and keeps the record as stored; '
        '«متابعة التعديل» stays', (tester) async {
      await openForm(tester);
      editHidingTheRows();

      await back(tester);
      expect(dialog, findsOneWidget);
      final s = S.current;
      expect(leaveUnsaved, findsOneWidget);
      expect(find.text(s.hiddenDropKeepHow), findsOneWidget,
          reason: 'it says how to keep the data');
      expect(find.text(s.hiddenDropLeaveNote), findsOneWidget,
          reason: 'it says what leaving keeps and loses');
      expect(
          tester.widget<FilledButton>(find.ancestor(
              of: find.text(s.hiddenDropKeepEditing),
              matching: find.byType(FilledButton))),
          isA<FilledButton>().having((b) => b.autofocus, 'default', isTrue),
          reason: 'the one primary answer, the default');

      await tester.tap(keepEditing);
      await settle(tester);
      expect(dialog, findsNothing);
      expect(screen, findsOneWidget, reason: '«متابعة التعديل» stays');

      await back(tester);
      expect(dialog, findsOneWidget, reason: 'every back asks again');
      await tester.tap(leaveUnsaved);
      await settle(tester);
      expect(dialog, findsNothing);
      expect(screen, findsNothing, reason: 'the form is left');
      final stored = await storedData(tester);
      expect(stored['rows'] as List, hasLength(3), reason: 'nothing written');
      expect(stored['main'], {'status': 'DONE'});
    });

    for (final (way, leave) in [
      ('the save button', false),
      ('back', true),
    ]) {
      testWidgets(
          'when the question cannot be computed, $way says so and offers to '
          'leave without saving: never a dead button, nothing written',
          (tester) async {
        graph.instance.dispose();
        graph = _build(repository, {
          'main': {'status': 'DONE'},
          'rows': [
            for (var i = 0; i < 3; i++) {'_id': 'row$i', 'count': i + 1},
          ],
        }, checkFails: true);
        await openForm(tester);
        editHidingTheRows();
        if (leave) {
          await back(tester);
        } else {
          await tester.tap(find.byType(FloatingActionButton));
          await settle(tester);
        }
        final failed =
            find.byKey(const ValueKey('hidden-content-check-failed'));
        expect(failed, findsOneWidget);
        expect(find.text(S.current.hiddenCheckFailedTitle), findsOneWidget);
        expect(find.text(S.current.hiddenCheckFailedBody), findsOneWidget);
        await tester.tap(keepEditing);
        await settle(tester);
        expect(screen, findsOneWidget, reason: '«متابعة التعديل» stays');
        if (leave) {
          await back(tester);
        } else {
          await tester.tap(find.byType(FloatingActionButton));
          await settle(tester);
        }
        await tester.tap(leaveUnsaved);
        await settle(tester);
        expect(screen, findsNothing, reason: 'the form is left');
        expect((await storedData(tester))['rows'] as List, hasLength(3),
            reason: 'nothing written');
      });
    }

    testWidgets('the save button asks with two answers: no leaving from a save',
        (tester) async {
      await openForm(tester);
      editHidingTheRows();

      await tester.tap(find.byType(FloatingActionButton));
      await settle(tester);
      expect(dialog, findsOneWidget);
      expect(find.text(S.current.hiddenDropKeepHow), findsOneWidget);
      expect(leaveUnsaved, findsNothing);
      expect(find.text(S.current.hiddenDropLeaveNote), findsNothing);
      await tester.tap(keepEditing);
      await settle(tester);
      expect(screen, findsOneWidget);
      expect((await storedData(tester))['rows'] as List, hasLength(3));
    });

    for (final (size, scale, locale, brightness) in [
      (const Size(360, 640), 1.0, const Locale('ar'), Brightness.light),
      (const Size(360, 640), 2.0, const Locale('ar'), Brightness.dark),
      (const Size(360, 640), 1.3, const Locale('en'), Brightness.light),
      (const Size(1280, 800), 1.3, const Locale('ar'), Brightness.dark),
    ]) {
      testWidgets(
          'back\'s question fits ${size.width.toInt()} dp at text $scale, '
          '${locale.languageCode}, ${brightness.name}: its three answers '
          'on screen, «متابعة التعديل» first', (tester) async {
        await openForm(tester,
            size: size,
            textScale: scale,
            locale: locale,
            brightness: brightness);
        editHidingTheRows();
        await back(tester);
        expect(tester.takeException(), isNull, reason: 'no overflow');
        for (final answer in [keepEditing, deleteAndSave, leaveUnsaved]) {
          expect(isOnScreen(tester, answer, size), isTrue);
        }
        // Stacked, the default reads first; in a row, it is at the end.
        final keep = tester.getRect(keepEditing);
        final leave = tester.getRect(leaveUnsaved);
        if ((keep.top - leave.top).abs() > 1) {
          expect(keep.top, lessThan(leave.top));
        }
        await tester.tap(keepEditing);
        await settle(tester);
      });
    }
  });

  for (final brightness in Brightness.values) {
    testWidgets(
        'back\'s question, and the one that says the check failed, read '
        '4.5:1 or more, every text and answer as painted, in every seed of '
        'the app\'s ${brightness.name} theme', (tester) async {
      hideTheRows();
      final hidden =
          (await tester.runAsync(graph.instance.hiddenStoredContent))!;
      for (final (seed, shown) in [
        for (final seed in ColorSeed.values) ...[
          (seed, HiddenContentSaveDialog(hidden: hidden, leaving: true)),
          (seed, const HiddenContentCheckFailedDialog(leaving: true)),
        ],
      ]) {
        await tester.pumpWidget(MaterialApp(
          locale: const Locale('ar'),
          theme: appTheme(brightness: brightness, seed: seed),
          localizationsDelegates: const [
            S.delegate,
            GlobalMaterialLocalizations.delegate,
            GlobalCupertinoLocalizations.delegate,
            GlobalWidgetsLocalizations.delegate,
          ],
          supportedLocales: S.delegate.supportedLocales,
          home: Scaffold(body: shown),
        ));
        await tester.pumpAndSettle();
        final texts = find.descendant(
            of: find.byWidget(shown), matching: find.byType(RichText));
        expect(texts, findsWidgets);
        for (final element in texts.evaluate()) {
          final paragraph = element.renderObject! as RenderParagraph;
          final color = paragraph.text.style!.color!;
          expect(contrastRatio(color, _paintedBehind(element)),
              greaterThanOrEqualTo(4.5),
              reason: '${seed.name}: ${paragraph.text.toPlainText()}');
        }
      }
    });
  }

  test(
      'a record of 2,000 stored rows: what a save would delete is told at '
      'once, when the repeat shows (every row walked) and when it hides '
      'them', () async {
    final rows = [
      for (var i = 0; i < 2000; i++) {'_id': 'row$i', 'count': i},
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

    final shown = Stopwatch()..start();
    expect(await graph.instance.hiddenStoredContent(), isEmpty);
    shown.stop();
    hideTheRows();
    final hidden = Stopwatch()..start();
    final content = await graph.instance.hiddenStoredContent();
    hidden.stop();
    // ignore: avoid_print
    print('hidden content of 2,000 rows: shown ${shown.elapsedMilliseconds} '
        'ms, hidden ${hidden.elapsedMilliseconds} ms');
    expect(content.single.rows, 2000);
    expect(shown.elapsed, lessThan(const Duration(seconds: 2)));
    expect(hidden.elapsed, lessThan(const Duration(seconds: 2)));
  });
}

({FormInstance instance, Section root}) _build(
    FormTemplateRepository repository, Map<String, Object?> initialValue,
    {bool checkFails = false}) {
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
  final instance = (checkFails ? _CheckFails.new : FormInstance.new)(
    submissionId: 'rec00000001',
    entryStarted: DateTime(2026),
    enabled: true,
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

/// The opaque colour painted behind [element]: the nearest Material
/// above it with an opaque colour (a filled button's, else the dialog's).
Color _paintedBehind(Element element) {
  Color? behind;
  element.visitAncestorElements((ancestor) {
    final widget = ancestor.widget;
    if (widget is Material &&
        widget.color != null &&
        widget.color!.a == 1 &&
        widget.type != MaterialType.transparency) {
      behind = widget.color;
      return false;
    }
    return true;
  });
  return behind!;
}

/// Counts the reads of a record's row (`data_instances`).
class _RecordReads extends QueryInterceptor {
  int records = 0;

  @override
  Future<List<Map<String, Object?>>> runSelect(
      QueryExecutor executor, String statement, List<Object?> args) {
    if (statement.contains('"data_instances"') ||
        statement.contains(' data_instances')) {
      records++;
    }
    return executor.runSelect(statement, args);
  }
}

/// A form whose record cannot be read back for the save's question: the
/// question cannot be computed.
class _CheckFails extends FormInstance {
  _CheckFails({
    required super.form,
    required super.formFlatTemplate,
    required super.formMetadata,
    required super.entryStarted,
    required super.fieldKeysRegistery,
    required super.submissionId,
    required super.rootSection,
    required super.enabled,
  });

  @override
  Future<DataInstance?> readStored() =>
      Future.error(StateError('the record cannot be read'));
}
