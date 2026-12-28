import 'package:datarunmobile/app/di/injection.dart';
import 'package:datarunmobile/core/data_instance/repeat_metadata_normalizer.dart';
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

/// What the add of a row does, the row table's add and its save-and-add
/// alike: the row it makes, what the form graph and the record hold after.
///
/// The case form is a stored form's structure (`YLcsWJlB7uy` v4: a repeat
/// of patients, each with a choice whose answer shows a repeat of
/// investigations); the reference form is a household list's (a repeat of
/// rows, each picking an entry). Every value is invented.
void main() {
  const recordId = 'rec00000001';
  late AppDatabase db;
  late Map<String, dynamic> caseForm;

  setUp(() async {
    await appLocator.reset();
    db = AppDatabase(executor: NativeDatabase.memory(), userId: 'test-user');
    appLocator.registerSingleton<AppDatabase>(db);
    caseForm = await readJsonMap('test/fixtures/live_forms/YLcsWJlB7uy-v4.json');
  });

  tearDown(() async {
    await db.close();
    await appLocator.reset();
  });

  /// The case form, with [defaults] as the `defaultValue` of the fields
  /// they name.
  FormTemplateRepository caseRepository(
      {Map<String, Object?> defaults = const {}}) {
    final json = Map<String, dynamic>.from(caseForm);
    json['fields'] = [
      for (final field
          in (caseForm['fields'] as List).cast<Map<String, dynamic>>())
        {
          ...field,
          if (defaults.containsKey(field['name']))
            'defaultValue': defaults[field['name']],
        },
    ];
    return formRepositoryFromJson(json);
  }

  Map<String, Object?> patient(String id, String name) => {
        '_id': id,
        '_index': 1,
        '_parentId': recordId,
        '_submissionUid': recordId,
        'PatientName': name,
        'is_test_preformed': 'no',
        'investigations': <Object?>[],
      };

  final onePatient = <String, Object?>{
    'main': {'visitdate': '2026-05-01'},
    'patients': [patient('01K0PATIENT00000000000000', 'Patient A')],
  };

  Future<void> storeRecord(Map<String, Object?> data) =>
      db.into(db.dataInstances).insert(DataInstancesCompanion.insert(
            id: recordId,
            formTemplate: 'YLcsWJlB7uy',
            templateVersion: 'version-1',
            syncState: InstanceSyncStatus.draft,
            isToUpdate: false,
            formData: Value(data),
          ));

  Future<Map<String, dynamic>> stored() async => (await (db
              .select(db.dataInstances)
            ..where((r) => r.id.equals(recordId)))
          .getSingle())
      .formData!;

  test(
      'the add puts a new row last, at a dormant control of its own, and '
      'leaves the rows already there as they were', () {
    final graph = _open(caseRepository(), onePatient);
    final patients = graph.root.element('patients') as RepeatSection;
    final before = patients.elements.single;

    final added = graph.instance.onAddRepeatedItem(patients);

    expect(patients.elements, [same(before), same(added)]);
    expect(added.parentSection, same(patients));
    expect(before.uid, '01K0PATIENT00000000000000');
    final controls = patients.elementControl.controls;
    expect(controls, hasLength(2));
    expect(controls.last, isA<FormControl<Map<String, Object?>>>());
    expect(controls.last.value, isEmpty);
    expect(added.element('PatientName').mountedControl, isNull);
    graph.instance.dispose();
  });

  test(
      'the new row has no id until its value is first read; then one ULID, '
      'which it keeps', () {
    final graph = _open(caseRepository(), onePatient);
    final patients = graph.root.element('patients') as RepeatSection;

    final added = graph.instance.onAddRepeatedItem(patients);

    expect(added.uid, isNull);
    final first = (graph.root.value['patients'] as List).last as Map;
    expect(added.uid, hasLength(26));
    expect(first[RepeatMetadataNormalizer.idKey], added.uid);
    final id = added.uid;
    graph.root.value;
    expect(added.uid, id);
    graph.instance.dispose();
  });

  test(
      'the new row holds each field\'s default: none, or the field\'s '
      'defaultValue', () {
    for (final (defaults, performed) in [
      (const <String, Object?>{}, null),
      (const {'is_test_preformed': 'yes'}, 'yes'),
    ]) {
      final graph = _open(caseRepository(defaults: defaults), onePatient);
      final patients = graph.root.element('patients') as RepeatSection;

      final added = graph.instance.onAddRepeatedItem(patients);
      final value = Map.of(added.value)..remove(RepeatMetadataNormalizer.idKey);

      expect(value, {
        'serialNumber': null,
        'PatientId': null,
        'PatientName': null,
        'is_test_preformed': performed,
        if (performed == 'yes') 'investigations': <Object?>[],
      }, reason: '$defaults');
      graph.instance.dispose();
    }
  });

  test(
      'the rules are evaluated over the new row: its repeat of '
      'investigations shows only when its default says the test was '
      'performed', () {
    for (final (defaults, shown) in [
      (const <String, Object?>{}, false),
      (const {'is_test_preformed': 'yes'}, true),
    ]) {
      final graph = _open(caseRepository(defaults: defaults), onePatient);
      final patients = graph.root.element('patients') as RepeatSection;

      final added = graph.instance.onAddRepeatedItem(patients);

      expect(added.element('investigations').visible, shown,
          reason: '$defaults');
      final performed =
          added.element('is_test_preformed') as FieldInstance<String>;
      performed.updateValue(shown ? 'no' : 'yes', emitEvent: false);
      expect(added.element('investigations').visible, !shown,
          reason: 'its rule follows the row\'s values after the add');
      graph.instance.dispose();
    }
  });

  test('the add makes the form dirty, not touched', () {
    final graph = _open(caseRepository(), onePatient);
    final patients = graph.root.element('patients') as RepeatSection;
    expect(graph.instance.form.dirty, isFalse);

    graph.instance.onAddRepeatedItem(patients);

    expect(graph.instance.form.dirty, isTrue);
    expect(patients.elementControl.dirty, isTrue);
    expect(graph.instance.form.touched, isFalse);
    graph.instance.dispose();
  });

  test('the repeat tells its listeners once, with the new row last',
      () async {
    final graph = _open(caseRepository(), onePatient);
    final patients = graph.root.element('patients') as RepeatSection;
    final events = <List<RepeatItemInstance>>[];
    final subscription = patients.collectionChanges.skip(1).listen(events.add);

    final added = graph.instance.onAddRepeatedItem(patients);
    await Future<void>.delayed(Duration.zero);

    expect(events, hasLength(1));
    expect(events.single.last, same(added));
    await subscription.cancel();
    graph.instance.dispose();
  });

  test(
      'saved, the new row is stored last with its metadata: its id, its '
      'number, the record as its parent', () async {
    await storeRecord(onePatient);
    final graph = _open(caseRepository(), onePatient);
    final patients = graph.root.element('patients') as RepeatSection;

    final added = graph.instance.onAddRepeatedItem(patients);
    (added.element('PatientName') as FieldInstance<String>)
        .updateValue('Patient B', emitEvent: false);
    await graph.instance.saveFormData();

    final rows = (await stored())['patients'] as List;
    expect(rows, hasLength(2));
    expect(rows.first[RepeatMetadataNormalizer.idKey],
        '01K0PATIENT00000000000000');
    expect(rows.last, containsPair('PatientName', 'Patient B'));
    expect(rows.last[RepeatMetadataNormalizer.idKey], added.uid);
    expect(rows.last[RepeatMetadataNormalizer.indexKey], 2);
    expect(rows.last[RepeatMetadataNormalizer.parentIdKey], recordId);
    expect(rows.last[RepeatMetadataNormalizer.submissionUidKey], recordId);
    graph.instance.dispose();
  });

  test(
      'a row added inside a row, open as the row editor opens it, is stored '
      'with that row as its parent', () async {
    final data = <String, Object?>{
      'patients': [
        {
          ...patient('01K0PATIENT00000000000000', 'Patient A'),
          'is_test_preformed': 'yes',
        },
      ],
    };
    await storeRecord(data);
    final graph = _open(caseRepository(), data);
    final patients = graph.root.element('patients') as RepeatSection;
    graph.instance.materializeRepeatItem(patients.elements.single);
    final investigations =
        patients.elements.single.element('investigations') as RepeatSection;

    final added = graph.instance.onAddRepeatedItem(investigations);
    await graph.instance.saveFormData();

    final row = (((await stored())['patients'] as List).single
        as Map)['investigations'] as List;
    expect(row.single[RepeatMetadataNormalizer.idKey], added.uid);
    expect(row.single[RepeatMetadataNormalizer.indexKey], 1);
    expect(row.single[RepeatMetadataNormalizer.parentIdKey],
        '01K0PATIENT00000000000000');
    graph.instance.dispose();
  });

  test(
      'a new row\'s entry takes part in the record\'s duplicate check: the '
      'same entry as a row already there marks both', () {
    final graph = _open(_listRepository(), {
      'rows': [
        {'_id': '01K0ROW0000000000000000000', 'entry': 'pEast000001'},
      ],
    });
    final rows = graph.root.element('rows') as RepeatSection;
    final first = rows.elements.single.element('entry') as ReferenceFieldInstance;

    final added = graph.instance.onAddRepeatedItem(rows);
    final entry = added.element('entry') as ReferenceFieldInstance;
    expect(entry.hasDuplicateValue, isFalse);
    entry.updateValue('pEast000001', emitEvent: false);

    expect(entry.hasDuplicateValue, isTrue);
    expect(first.hasDuplicateValue, isTrue);
    graph.instance.dispose();
  });
}

FormTemplateRepository _listRepository() => formRepositoryFromJson({
      'uid': 'list-form-v1',
      'name': 'List form',
      'versionUid': 'list-form-v1',
      'versionNumber': 1,
      'fields': [
        {'id': 'fldEnt00001', 'name': 'entry', 'parent': 'rows', 'type': 'Reference'},
        {'id': 'fldNot00001', 'name': 'note', 'parent': 'rows', 'type': 'Text'},
      ],
      'sections': [
        {'id': 'rows', 'name': 'rows', 'repeatable': true},
      ],
      'options': <Object?>[],
    });

({FormInstance instance, Section root}) _open(
  FormTemplateRepository repository,
  Map<String, Object?> initialValue,
) {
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
    entryStarted: DateTime.utc(2026, 5, 1),
    enabled: true,
    form: form,
    rootSection: root,
    formFlatTemplate: repository,
    formMetadata: const FormMetadata(formId: 'form-id', versionUid: 'version-1'),
    fieldKeysRegistery: FieldContextRegistry(),
  );
  return (instance: instance, root: root);
}
