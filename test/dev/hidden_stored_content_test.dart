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
import 'package:drift/drift.dart' show Value;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:reactive_forms/reactive_forms.dart';

import '../support/records_harness.dart';

/// What a save would delete from a record as stored because a rule now
/// hides it: a save keeps only what shows, which is the form's meaning;
/// the form asks first. Every name and value is invented.
void main() {
  late AppDatabase db;
  late FormTemplateModel form;

  setUp(() async {
    await appLocator.reset();
    db = AppDatabase(executor: NativeDatabase.memory(), userId: 'hidden-test');
    appLocator.registerSingleton<AppDatabase>(db);
    // A status; a refusal reason shown when refused; a repeat of rows
    // shown when in progress or done; in each row a count, and a note
    // shown when the count is 0.
    form = await storeTestForm(db, 'form-hidden',
        label: 'Visit',
        sections: [
          testSection('main'),
          testSection('rows', repeatable: true, order: 2, label: 'Rows')
            ..['rules'] = [
              {
                'field': 'rows',
                'expression':
                    "#{status} == 'IN_PROGRESS' || #{status} == 'DONE'",
                'action': 'Show',
              },
            ],
        ],
        fields: [
          testField('sta01', 'status', 'Progress', 'main', 'Status'),
          testField('why01', 'reason', 'Text', 'main', 'Reason')
            ..['rules'] = [
              {
                'field': 'reason',
                'expression': "#{status} == 'REFUSED'",
                'action': 'Show',
              },
            ],
          testField('cnt01', 'count', 'Integer', 'rows', 'Count'),
          testField('not01', 'note', 'Text', 'rows', 'Note')
            ..['rules'] = [
              {'field': 'note', 'expression': '#{count} == 0', 'action': 'Show'},
            ],
        ]);
  });

  tearDown(() async {
    await db.close();
    await appLocator.reset();
  });

  Map<String, dynamic> data(String status,
          {String? reason, List<(int, String?)> rows = const []}) =>
      {
        'main': {'status': status, if (reason != null) 'reason': reason},
        'rows': [
          for (final (i, (count, note)) in rows.indexed)
            {
              '_id': 'row$i',
              'count': count,
              if (note != null) 'note': note,
            },
        ],
      };

  Future<({FormInstance instance, Section root})> open(
      Map<String, dynamic> stored) async {
    await db.into(db.dataInstances).insertOnConflictUpdate(
        DataInstancesCompanion.insert(
          id: 'rec00000001',
          formTemplate: 'form-hidden',
          templateVersion: testVersionId('form-hidden', 1),
          syncState: InstanceSyncStatus.draft,
          isToUpdate: false,
          formData: Value(stored),
        ));
    return _build(
        FormTemplateRepository.inMemory(formTemplateModel: form), stored);
  }

  FieldInstance<T> field<T>(Section root, String path) {
    FormElementInstance<dynamic> element = root;
    for (final name in path.split('.')) {
      element = element is RepeatSection
          ? element.elements[int.parse(name)]
          : (element as Section).element(name);
    }
    return element as FieldInstance<T>;
  }

  test(
      'a repeat a changed status hides: its stored rows, by label, and the '
      'field whose value hid it', () async {
    final graph = await open(
        data('DONE', rows: [(1, null), (2, null), (3, null)]));
    expect(await graph.instance.hiddenStoredContent(), isEmpty);

    field<String>(graph.root, 'main.status')
        .updateValue('NOT_STARTED', emitEvent: false);

    final hidden = await graph.instance.hiddenStoredContent();
    expect([for (final h in hidden) (h.label, h.isRepeat, h.rows, h.hiddenBy.join(', '))],
        [
          ('Rows', true, 3, 'Status'),
        ]);
  });

  test(
      'a field a changed status hides, holding a stored value; one hidden '
      'that holds none, or that nothing stored, is not listed', () async {
    final graph =
        await open(data('REFUSED', reason: 'Nobody at home'));
    field<String>(graph.root, 'main.status')
        .updateValue('NOT_STARTED', emitEvent: false);

    expect(
        [
          for (final h in await graph.instance.hiddenStoredContent())
            (h.label, h.isRepeat, h.rows, h.hiddenBy.join(', ')),
        ],
        [
          ('Reason', false, 0, 'Status'),
        ],
        reason: 'the repeat is hidden too, but no row was stored');

    final empty = await open(data('REFUSED', reason: '  '));
    field<String>(empty.root, 'main.status')
        .updateValue('NOT_STARTED', emitEvent: false);
    expect(await empty.instance.hiddenStoredContent(), isEmpty);
  });

  test(
      'a field in rows that a row\'s own value hides: listed once, with the '
      'rows it is stored in', () async {
    final graph = await open(data('IN_PROGRESS',
        rows: [(0, 'Closed'), (0, 'Away'), (0, null), (5, null)]));
    expect(await graph.instance.hiddenStoredContent(), isEmpty);

    for (final row in [0, 1, 2]) {
      field<int>(graph.root, 'rows.$row.count').updateValue(4, emitEvent: false);
    }

    expect(
        [
          for (final h in await graph.instance.hiddenStoredContent())
            (h.label, h.isRepeat, h.rows, h.hiddenBy.join(', ')),
        ],
        [
          ('Note', false, 2, 'Count'),
        ]);
  });

  test(
      'the save deletes exactly what was listed, a value already hidden '
      'when the form opened included, and then nothing is listed', () async {
    final graph = await open(data('DONE',
        reason: 'Stale', rows: [(0, 'Closed'), (2, null)]));
    expect((await graph.instance.hiddenStoredContent()).map((h) => h.label),
        ['Reason'], reason: 'stored while hidden: the next save deletes it');
    field<String>(graph.root, 'main.status')
        .updateValue('NOT_STARTED', emitEvent: false);
    expect((await graph.instance.hiddenStoredContent()).map((h) => h.label),
        ['Reason', 'Rows']);

    await graph.instance.saveFormData();

    final saved = (await (db.select(db.dataInstances)
              ..where((r) => r.id.equals('rec00000001')))
            .getSingle())
        .formData!;
    expect(saved.containsKey('rows'), isFalse);
    expect((saved['main'] as Map).containsKey('reason'), isFalse);
    expect(await graph.instance.hiddenStoredContent(), isEmpty);
    graph.instance.dispose();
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
