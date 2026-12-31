import 'package:datarunmobile/app/di/injection.dart';
import 'package:datarunmobile/core/form/builder/form_element_builder.dart';
import 'package:datarunmobile/core/form/builder/form_element_control_builder.dart';
import 'package:datarunmobile/core/form/element_template/scan_settings.dart';
import 'package:datarunmobile/core/form/ui/factories/hint_provider.dart';
import 'package:datarunmobile/core/form/ui/factories/hint_provider_impl.dart';
import 'package:datarunmobile/data/form_template_repository.dart';
import 'package:datarunmobile/database/app_database.dart';
import 'package:datarunmobile/database/shared/submission_status.dart';
import 'package:datarunmobile/features/form_submission/application/element/form_element.dart';
import 'package:datarunmobile/features/form_submission/application/element/form_instance.dart';
import 'package:datarunmobile/features/form_submission/application/element/form_metadata.dart';
import 'package:datarunmobile/features/form_submission/application/field_context_registry.dart';
import 'package:datarunmobile/features/form_submission/application/form_scope.dart';
import 'package:datarunmobile/features/form_submission/application/repeat_row_edit_session.dart';
import 'package:datarunmobile/features/form_submission/application/submission_edit_access.dart';
import 'package:datarunmobile/features/form_submission/application/submission_list.provider.dart';
import 'package:datarunmobile/features/form_submission/presentation/form_submission_screen.widget.dart';
import 'package:datarunmobile/features/scanned_code/application/entered_code.dart';
import 'package:datarunmobile/features/scanned_code/application/scanned_rows.dart';
import 'package:datarunmobile/features/scanned_code/application/sent_codes.dart';
import 'package:datarunmobile/generated/l10n.dart';
import 'package:drift/drift.dart' show Value;
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:reactive_forms/reactive_forms.dart';
import 'package:scanned_code/scanned_code.dart';

import '../../support/app_theme.dart';
import '../../support/records_harness.dart';
import '../scanned_code/support/receipt_form.dart' show baleWith, sscc;

/// A record open only to view is never written, whatever asks
/// (FormInstance.enabled): a sent record its team may not edit, or one
/// whose form its team no longer has, as canEditSubmission judges it. The
/// record refuses each of its writes, and the form screen leaves it as
/// stored, whatever errors it shows. Every code and value is invented.
void main() {
  setUpAll(() => S.load(const Locale('ar')));

  const recordId = 'rec00000001';
  const formId = 'form-view';
  final bale1 = baleWith(sscc(1));
  final bale2 = baleWith(sscc(2));

  late AppDatabase db;
  late FormTemplateRepository repository;
  late FormInstance instance;

  setUp(() async {
    await appLocator.reset();
    db = AppDatabase(executor: NativeDatabase.memory(), userId: 'view-only');
    appLocator
      ..registerSingleton<AppDatabase>(db)
      ..registerSingleton<HintProvider>(const HintProviderImpl());
  });

  tearDown(() async {
    await closeFormScope(recordId);
    instance.dispose();
    await db.close();
    await appLocator.reset();
  });

  /// A receipt holding [codes], one row each, the scan filling each row's
  /// count, and each row's pallet mandatory: given, but in the first row
  /// when [firstPallet] is false. Stored as [state] (a sent record when
  /// synced) in a place whose team has the form, [granted], without the
  /// right to edit a sent record unless [teamMayEdit]; then opened as the
  /// form flow opens it, [FormInstance.enabled] as canEditSubmission says.
  /// [neverSaved], a draft that holds no data yet.
  Future<void> store({
    List<String> codes = const [],
    bool firstPallet = true,
    InstanceSyncStatus state = InstanceSyncStatus.synced,
    bool granted = true,
    bool teamMayEdit = false,
    bool neverSaved = false,
  }) async {
    final data = <String, dynamic>{
      'main': {'note': 'day 3'},
      'rows': [
        for (final (i, code) in codes.indexed)
          {
            '_id': 'row$i',
            'code': code,
            if (i > 0 || firstPallet) 'pallet': 'p$i',
          },
      ],
    };
    final form = await storeTestForm(db, formId, label: 'Receipt', sections: [
      testSection('main', label: 'Receipt'),
      testSection('rows', repeatable: true, order: 2, label: 'Bales'),
    ], fields: [
      testField('note01', 'note', 'Text', 'main', 'Note'),
      testField('code01', 'code', 'ScannedCode', 'rows', 'Code')
        ..['scan'] = {
          'accepts': ['LOGISTIC_UNIT'],
          'fills': {'count': 'count'},
        },
      testField('count1', 'count', 'IntegerPositive', 'rows', 'Count'),
      testField('pall01', 'pallet', 'Text', 'rows', 'Pallet')
        ..['mandatory'] = true,
    ]);
    repository = FormTemplateRepository.inMemory(formTemplateModel: form);
    await storeTestAssignment(db, assignment: 'a-1', orgUnit: 'ou-1');
    if (granted) {
      await grantTestForm(db, formId, ['a-1'], canEditSubmissions: teamMayEdit);
    }
    await db.into(db.dataInstances).insert(DataInstancesCompanion.insert(
          id: recordId,
          formTemplate: formId,
          templateVersion: testVersionId(formId, 1),
          syncState: state,
          isToUpdate: state == InstanceSyncStatus.synced,
          assignment: const Value('a-1'),
          formData: neverSaved ? const Value.absent() : Value(data),
          lastModifiedDate: Value(DateTime.utc(2026, 12, 20, 9)),
          updatedAtClient: Value(DateTime.utc(2026, 12, 20, 9)),
        ));
    final opened = neverSaved ? <String, dynamic>{} : data;
    final sent = SentCodes.of(repository, opened);
    final group = FormGroup(FormElementControlBuilder.formDataControls(
        repository, opened,
        sent: sent));
    final root = Section(
      template: repository.rootSection,
      form: group,
      elements: FormElementBuilder.buildFormElements(group, repository,
          initialFormValue: opened, sent: sent),
    )
      ..bindControlReferences()
      ..resolveDependencies()
      ..evaluate(emitEvent: false);
    instance = FormInstance(
      submissionId: recordId,
      entryStarted: DateTime(2026),
      enabled: await canEditSubmission(db, submissionId: recordId),
      neverSaved: neverSaved,
      sentCodes: sent,
      form: group,
      rootSection: root,
      formFlatTemplate: repository,
      formMetadata: FormMetadata(
        formId: formId,
        versionUid: testVersionId(formId, 1),
        submission: recordId,
      ),
      fieldKeysRegistery: FieldContextRegistry(),
    );
    await openFormScope(recordId, (getIt) async {
      getIt
        ..registerSingleton<FormTemplateRepository>(repository)
        ..registerSingleton<FormInstance>(instance)
        ..registerSingleton<FieldContextRegistry>(instance.fieldKeysRegistery);
    });
  }

  /// The record as stored, every column; null once it is gone.
  Future<Map<String, dynamic>?> storedRecord() async =>
      (await (db.select(db.dataInstances)..where((r) => r.id.equals(recordId)))
              .getSingleOrNull())
          ?.toJson();

  RepeatSection rows() => instance.formSection.element('rows') as RepeatSection;

  group('the record refuses each of its writes', () {
    /// Each way the record is written, as the screens call it.
    final writers = <({
      String name,
      Future<void> Function() write,
    })>[
      (
        name: 'the form screen\'s save (its button, and back)',
        write: () => instance.saveFormData(),
      ),
      (
        name: 'a row\'s save (the row editor, the scan screen)',
        write: () => instance.saveFormData(within: rows().elements.first),
      ),
      (
        name: 'the row editor\'s session',
        write: () {
          final row = rows().elements.first;
          // As the row editor opens a row: its controls made first.
          instance.materializeRepeatItem(row);
          return RepeatRowEditSession(
                  formInstance: instance,
                  parent: rows(),
                  item: row,
                  isNew: false)
              .save();
        },
      ),
      (
        name: 'the completion sheet\'s «بيانات نهائية»',
        write: () => instance.markSubmissionAsFinal(),
      ),
    ];
    for (final writer in writers) {
      test(
          '${writer.name}: a sent record its team may not edit is refused, '
          'nothing written', () async {
        await store(codes: [bale1, bale1]);
        expect(instance.enabled, isFalse, reason: 'open only to view');
        final before = await storedRecord();

        await expectLater(writer.write(), throwsStateError);

        expect(await storedRecord(), before);
      });
    }

    test(
        'the scan screen\'s rows: a row added, deleted, put back or counted '
        'is saved by none; each refusal is reported', () async {
      await store(codes: [bale1, bale2]);
      final before = await storedRecord();
      final scan = ScannedRows.of(instance, rows())!;
      addTearDown(scan.dispose);
      final refused = <Object>[];
      scan.onSaveError = (error, _) => refused.add(error);

      final added = scan.add(EnteredCode(
          (ScannedCodeReader().readStored(baleWith(sscc(3))) as CodeRead).code,
          EntryMethod.scanned));
      scan.putBack(scan.remove(added));
      await scan.setCount(rows().elements.first, 40);
      await scan.saved;

      expect(refused, [
        for (var i = 0; i < 4; i++) isA<StateError>(),
      ]);
      expect(await storedRecord(), before);
    });

    test(
        'back on a draft never saved, its form no longer granted: kept, as '
        'a record open only to view is', () async {
      await store(
          state: InstanceSyncStatus.draft, granted: false, neverSaved: true);
      expect(instance.enabled, isFalse, reason: 'open only to view');
      final before = await storedRecord();

      expect(await instance.discardIfNothingEntered(), isFalse);

      expect(await storedRecord(), before);
    });
  });

  group('the form screen leaves a record open only to view as stored', () {
    /// Frames, the database's futures running between them, until [done]
    /// holds; not within 500 frames, the test fails, saying [what].
    Future<void> pumpUntil(
        WidgetTester tester, bool Function() done, String what) async {
      for (var frame = 0; !done(); frame++) {
        if (frame >= 500) fail('$what: not within 500 frames');
        await tester.runAsync(
            () => Future<void>.delayed(const Duration(milliseconds: 2)));
        await tester.pump(const Duration(milliseconds: 16));
      }
    }

    /// The records screen's button, then the form screen opened over it.
    /// [listSaysEditable]: the records list read the record as one to
    /// edit, as it does for a draft, and still holds that answer.
    Future<void> openForm(WidgetTester tester,
        {bool listSaysEditable = false}) async {
      tester.view.devicePixelRatio = 3;
      tester.view.physicalSize = const Size(360, 640) * 3;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(ProviderScope(
        overrides: [
          if (listSaysEditable)
            submissionEditStatusProvider(submissionId: recordId)
                .overrideWith((ref) async => true),
        ],
        child: MaterialApp(
          locale: const Locale('ar'),
          theme: appTheme(),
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
                        submissionId: recordId,
                        formId: formId,
                        versionId: testVersionId(formId, 1),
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
      await tester.tap(find.text('Records'));
      await pumpUntil(
          tester,
          () => find.byType(FloatingActionButton).evaluate().isNotEmpty,
          'the form');
      await tester.pumpAndSettle();
    }

    final screen = find.byType(FormSubmissionScreen);
    final sheet = find.byType(BottomSheet);
    final button = find.byType(FloatingActionButton);

    /// What the form screen's button says on a long press, its tooltip,
    /// and to a screen reader, its node's tooltip: [words].
    void buttonSays(WidgetTester tester, String words) {
      final semantics = tester.ensureSemantics();
      expect(find.descendant(of: button, matching: find.byTooltip(words)),
          findsOneWidget);
      expect(tester.getSemantics(button),
          isSemantics(tooltip: words, isButton: true));
      semantics.dispose();
    }

    final cases = <({
      String name,
      List<String> codes,
      bool firstPallet,
      bool listSaysEditable,
      Future<void> Function(WidgetTester tester) leave,
    })>[
      (
        name: 'one bale in two rows (R6), back',
        codes: [bale1, bale1],
        firstPallet: true,
        listSaysEditable: false,
        leave: (tester) => tester.binding.handlePopRoute(),
      ),
      (
        name: 'a row\'s mandatory pallet empty, as an older app could send '
            'it, back',
        codes: [bale1, bale2],
        firstPallet: false,
        listSaysEditable: false,
        leave: (tester) => tester.binding.handlePopRoute(),
      ),
      (
        name: 'one bale in two rows, the records list still reading it as a '
            'draft it read before it was sent, the button',
        codes: [bale1, bale1],
        firstPallet: true,
        listSaysEditable: true,
        leave: (tester) => tester.tap(find.byType(FloatingActionButton)),
      ),
    ];
    for (final c in cases) {
      testWidgets(
          '${c.name}: the screen closes at once, no sheet, the record as '
          'stored', (tester) async {
        await tester
            .runAsync(() => store(codes: c.codes, firstPallet: c.firstPallet));
        final before = await tester.runAsync(storedRecord);
        await openForm(tester, listSaysEditable: c.listSaysEditable);
        expect(instance.formSection.hasErrors, isTrue,
            reason: 'errors that a save would have been asked for');
        expect(
            find.descendant(
                of: find.byType(FloatingActionButton),
                matching: find.byIcon(Icons.arrow_back)),
            findsOneWidget,
            reason: 'its button leaves');
        buttonSays(tester, 'رجوع');

        await c.leave(tester);
        await pumpUntil(
            tester,
            () => screen.evaluate().isEmpty || sheet.evaluate().isNotEmpty,
            'the screen closed, or a sheet');
        await tester.pumpAndSettle();

        expect(sheet, findsNothing);
        expect(screen, findsNothing);
        expect(await tester.runAsync(storedRecord), before);
      });
    }

    testWidgets(
        'the other side: a sent record its team may edit is open to change; '
        'its button saves, «حفظ وتحقق», and back with an edit saves it and '
        'shows the sheet', (tester) async {
      await tester
          .runAsync(() => store(codes: [bale1, bale2], teamMayEdit: true));
      expect(instance.enabled, isTrue, reason: 'open to change');
      await openForm(tester);
      expect(find.descendant(of: button, matching: find.byIcon(Icons.save)),
          findsOneWidget);
      buttonSays(tester, 'حفظ وتحقق');

      await tester.enterText(find.widgetWithText(TextField, 'Note'), 'day 4');
      await tester.pumpAndSettle();
      await tester.binding.handlePopRoute();
      await pumpUntil(
          tester, () => sheet.evaluate().isNotEmpty, 'the completion sheet');
      await tester.pumpAndSettle();

      expect(screen, findsOneWidget);
      expect(
          ((await tester.runAsync(storedRecord))!['formData'] as Map)['main'],
          {'note': 'day 4'});
    });
  });
}
