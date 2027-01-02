import 'package:datarunmobile/app/di/injection.dart';
import 'package:datarunmobile/core/form/builder/form_element_builder.dart';
import 'package:datarunmobile/core/form/builder/form_element_control_builder.dart';
import 'package:datarunmobile/data/form_template_repository.dart';
import 'package:datarunmobile/database/app_database.dart';
import 'package:datarunmobile/database/shared/submission_status.dart';
import 'package:datarunmobile/features/form_submission/application/element/form_element.dart';
import 'package:datarunmobile/features/form_submission/application/element/form_instance.dart';
import 'package:datarunmobile/features/form_submission/application/element/form_metadata.dart';
import 'package:datarunmobile/features/form_submission/application/field_context_registry.dart';
import 'package:drift/drift.dart' show Value;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:reactive_forms/reactive_forms.dart';

import 'support/form_template_fixture.dart';

/// D3: opening a new form inserts its draft at once. Backing out with nothing
/// entered must leave no empty draft, and nothing the person entered may ever
/// be lost.
void main() {
  late AppDatabase db;
  late FormTemplateRepository repository;

  setUp(() async {
    await appLocator.reset();
    db = AppDatabase(executor: NativeDatabase.memory(), userId: 'test-user');
    appLocator.registerSingleton<AppDatabase>(db);
    repository = formRepositoryFromJson(await readJsonMap(
      'test/fixtures/live_forms/KcsA3KETRbY-v24.json',
    ));
  });

  tearDown(() async {
    await db.close();
    await appLocator.reset();
  });

  Future<void> insert(
    String id, {
    Map<String, dynamic>? formData,
    InstanceSyncStatus state = InstanceSyncStatus.draft,
    bool isToUpdate = false,
  }) =>
      db.into(db.dataInstances).insert(DataInstancesCompanion.insert(
            id: id,
            formTemplate: repository.template.id,
            templateVersion: repository.template.versionUid,
            syncState: state,
            isToUpdate: isToUpdate,
            formData: Value.absentIfNull(formData),
          ));

  Future<bool> stored(String id) async =>
      await db.dataInstancesDao.getById(id) != null;

  group('a new record, as the form opens it', () {
    late FormInstance form;

    setUp(() async {
      await insert('new-record');
      form = _openForm(repository, 'new-record', neverSaved: true);
    });

    tearDown(() => form.dispose());

    test('left with nothing entered, leaves no draft behind', () async {
      expect(await form.discardIfNothingEntered(), isTrue);
      expect(await stored('new-record'), isFalse);
    });

    test('with a value entered, is kept', () async {
      final name = (form.formSection.element('mcase') as Section)
          .element('name') as FieldInstance<String>;
      // Set without marking the form dirty: the value alone keeps it.
      name.updateValue('Someone', emitEvent: false);
      expect(form.form.dirty, isFalse);

      expect(await form.discardIfNothingEntered(), isFalse);
      expect(await stored('new-record'), isTrue);
    });

    test('touched by the person, is kept, even with its value as it was',
        () async {
      form.form.markAsDirty();

      expect(await form.discardIfNothingEntered(), isFalse);
      expect(await stored('new-record'), isTrue);
    });

    test('saved once, is kept, even with nothing entered', () async {
      await form.saveFormData();

      expect(await form.discardIfNothingEntered(), isFalse);
      expect(await stored('new-record'), isTrue);
    });
  });

  test('a record opened with its saved data is never discarded', () async {
    await insert('saved-record', formData: const {});
    final form = _openForm(repository, 'saved-record', neverSaved: false);
    addTearDown(form.dispose);

    expect(await form.discardIfNothingEntered(), isFalse);
    expect(await stored('saved-record'), isTrue);
  });

  test('only a draft never saved and never sent is deleted', () async {
    await insert('empty-draft');
    await insert('saved-empty', formData: const {});
    await insert('final-empty', state: InstanceSyncStatus.finalized);
    await insert('held-by-server', isToUpdate: true);

    for (final id in [
      'empty-draft',
      'saved-empty',
      'final-empty',
      'held-by-server',
    ]) {
      await db.dataInstancesDao.deleteNeverSavedDraft(id);
    }

    expect(await stored('empty-draft'), isFalse);
    expect(await stored('saved-empty'), isTrue);
    expect(await stored('final-empty'), isTrue);
    expect(await stored('held-by-server'), isTrue);
  });
}

/// The form as the bootstrapper builds it for [submissionId].
FormInstance _openForm(
  FormTemplateRepository repository,
  String submissionId, {
  required bool neverSaved,
}) {
  const initialValue = <String, Object?>{};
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
  return FormInstance(
    submissionId: submissionId,
    entryStarted: DateTime(2026),
    enabled: true,
    neverSaved: neverSaved,
    form: form,
    rootSection: root,
    formFlatTemplate: repository,
    formMetadata: FormMetadata(
      formId: repository.template.id,
      versionUid: repository.template.versionUid,
      submission: submissionId,
    ),
    fieldKeysRegistery: FieldContextRegistry(),
  );
}
