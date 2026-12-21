import 'package:datarunmobile/app/di/injection.dart';
import 'package:datarunmobile/core/form/builder/form_element_builder.dart';
import 'package:datarunmobile/core/form/builder/form_element_control_builder.dart';
import 'package:datarunmobile/data/form_template_repository.dart';
import 'package:datarunmobile/data/record_placement.dart';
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

import '../support/placement_forms.dart';
import '../support/records_harness.dart';

/// A split's new record shows its rows as the original did: the values the
/// rows' visibility depends on go with them, so opening the new record and
/// leaving it (back saves a form with errors or edits) keeps every row. The
/// save drops what a rule hides, as it should. Every place, name and value
/// is invented; the first form is shaped like the ITN household form
/// (`Tcf3Ks9ZRpB` v30, v32): a mandatory Progress status, and a repeat of
/// households shown only when the status is in progress or done.
void main() {
  late AppDatabase db;
  late RecordPlacement placement;

  setUp(() async {
    await appLocator.reset();
    db = AppDatabase(executor: NativeDatabase.memory(), userId: 'rows-test');
    appLocator.registerSingleton<AppDatabase>(db);
    placement = RecordPlacement(db);
    for (final (assignment, place) in [
      ('a-east', 'ou-east'),
      ('a-north', 'ou-north'),
    ]) {
      await storeTestAssignment(db, assignment: assignment, orgUnit: place);
    }
    for (var i = 1; i <= 3; i++) {
      await storeEntry(db, 'pEast00000$i', 'ou-east', addedOnPhone: true);
    }
  });

  tearDown(() async {
    await db.close();
    await appLocator.reset();
  });

  /// Stores [form] (a `main` section of [mainFields] and a repeat [rows]
  /// shown when [shownWhen] holds) granted on both places.
  Future<FormTemplateModel> storeForm(
    String form, {
    required String rows,
    required String shownWhen,
    required List<Map<String, dynamic>> mainFields,
  }) async {
    final model = await storeTestForm(db, form,
        label: form,
        sections: [
          testSection('main'),
          testSection(rows, repeatable: true, order: 2, label: 'Rows')
            ..['rules'] = [
              {'field': rows, 'expression': shownWhen, 'action': 'Show'},
            ],
        ],
        fields: [
          ...mainFields,
          testField('hh001', 'household', 'Reference', rows, 'Household'),
          testField('net01', 'nets', 'IntegerZeroOrPositive', rows, 'Nets'),
        ]);
    for (final assignment in ['a-east', 'a-north']) {
      await grantForm(db, assignment, form);
    }
    return model;
  }

  Future<void> storeRecord(String form, String rows, Map<String, dynamic> main,
          {InstanceSyncStatus state = InstanceSyncStatus.finalized}) =>
      db.into(db.dataInstances).insert(DataInstancesCompanion.insert(
            id: 'rec00000001',
            formTemplate: form,
            templateVersion: testVersionId(form, 1),
            assignment: const Value('a-east'),
            syncState: state,
            isToUpdate: false,
            formData: Value({
              'main': main,
              rows: [
                for (var i = 1; i <= 3; i++)
                  {
                    '_id': 'row$i',
                    '_index': i,
                    '_parentId': 'rec00000001',
                    '_submissionUid': 'rec00000001',
                    'household': 'pEast00000$i',
                    'nets': i,
                  },
              ],
            }),
          ));

  Future<DataInstance> stored(String id) =>
      (db.select(db.dataInstances)..where((r) => r.id.equals(id))).getSingle();

  /// The record [id] opened in the form engine, as the form screen opens
  /// it, and left by back: with errors or edits, back saves.
  Future<({bool shown, int rows, Map<String, dynamic> saved})> openAndBack(
      FormTemplateModel model, String id, String rows) async {
    final record = await stored(id);
    final graph = _buildFormInstance(
      repository: FormTemplateRepository.inMemory(formTemplateModel: model),
      submissionId: id,
      initialValue: record.formData!,
    );
    final repeat = graph.root.element(rows) as RepeatSection;
    final shown = repeat.visible;
    final count = repeat.elements.length;
    await graph.instance.saveFormData();
    graph.instance.dispose();
    return (shown: shown, rows: count, saved: (await stored(id)).formData!);
  }

  /// The values of [rows]' rows in [data], their metadata left out.
  List<Map<String, dynamic>> rowValues(
          Map<String, dynamic> data, String rows) =>
      [
        for (final row in (data[rows] as List? ?? const []).cast<Map<dynamic, dynamic>>())
          {
            for (final MapEntry(:key, :value) in row.entries)
              if (!'$key'.startsWith('_')) '$key': value,
          },
      ];

  for (final (shape, mainFields, shownWhen, main) in [
    (
      'a mandatory Progress status, the ITN household form\'s shape',
      [
        testField('sta01', 'status', 'Progress', 'main', 'Status')
          ..['mandatory'] = true,
        testField('day01', 'visitDate', 'Date', 'main', 'Visit day'),
      ],
      "#{status} == 'IN_PROGRESS' || #{status} == 'DONE'",
      {'status': 'IN_PROGRESS', 'visitDate': '2026-05-01'},
    ),
    (
      'a number (#{houses} > 0)',
      [testField('hou01', 'houses', 'Integer', 'main', 'Houses')],
      '#{houses} > 0',
      {'houses': 3},
    ),
    (
      'a yes/no',
      [testField('vis01', 'visited', 'YesNo', 'main', 'Visited')],
      '#{visited} == true',
      {'visited': true},
    ),
  ]) {
    test(
        'rows shown by $shape: the split\'s new record shows them, and '
        'opening it and going back keeps every row', () async {
      const form = 'form-rows';
      const rows = 'households_information';
      final model = await storeForm(form,
          rows: rows, shownWhen: shownWhen, mainFields: mainFields);
      await storeRecord(form, rows, main);
      final was = rowValues((await stored('rec00000001')).formData!, rows);

      final newId = await placement.split(
          recordId: 'rec00000001',
          repeatPath: rows,
          rowKeys: {'row2', 'row3'},
          toAssignment: 'a-north');

      final made = await openAndBack(model, newId, rows);
      expect(made.shown, isTrue, reason: 'shown as in the original');
      expect(made.rows, 2);
      expect(rowValues(made.saved, rows), was.sublist(1),
          reason: 'back saved every row the split moved');
      final original = await openAndBack(model, 'rec00000001', rows);
      expect(original.shown, isTrue);
      expect(rowValues(original.saved, rows), was.sublist(0, 1));
    });
  }

  test(
      'a move keeps every value, so its rows stay shown, and opening it and '
      'going back keeps them', () async {
    const form = 'form-rows';
    const rows = 'households_information';
    final model = await storeForm(form,
        rows: rows,
        shownWhen: "#{status} == 'IN_PROGRESS' || #{status} == 'DONE'",
        mainFields: [
          testField('sta01', 'status', 'Progress', 'main', 'Status')
            ..['mandatory'] = true,
        ]);
    await storeRecord(form, rows, {'status': 'DONE'});
    final was = rowValues((await stored('rec00000001')).formData!, rows);

    await placement.move(recordId: 'rec00000001', toAssignment: 'a-north');

    final moved = await openAndBack(model, 'rec00000001', rows);
    expect(moved.shown, isTrue);
    expect(rowValues(moved.saved, rows), was);
  });
}

({FormInstance instance, Section root}) _buildFormInstance({
  required FormTemplateRepository repository,
  required String submissionId,
  required Map<String, Object?> initialValue,
}) {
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
    submissionId: submissionId,
    entryStarted: DateTime(2026),
    enabled: true,
    initialValue: initialValue,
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
  return (instance: instance, root: root);
}
