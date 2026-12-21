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
import 'package:datarunmobile/features/data_instance/presentation/record_place_actions.dart';
import 'package:datarunmobile/features/form_submission/application/field_context_registry.dart';
import 'package:datarunmobile/generated/l10n.dart';
import 'package:drift/drift.dart' show Value;
import 'package:drift/native.dart';
import 'package:flutter/widgets.dart' show Locale;
import 'package:flutter_test/flutter_test.dart';
import 'package:reactive_forms/reactive_forms.dart';

import '../support/placement_forms.dart';
import '../support/real_form_shapes.dart';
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
    List<Map<String, dynamic>> sections = const [],
    Map<String, dynamic> Function(Map<String, dynamic> nets)? nets,
  }) async {
    final model = await storeTestForm(db, form,
        label: form,
        sections: [
          testSection('main'),
          testSection(rows, repeatable: true, order: 2, label: 'Rows')
            ..['rules'] = [
              {'field': rows, 'expression': shownWhen, 'action': 'Show'},
            ],
          ...sections,
        ],
        fields: [
          ...mainFields,
          testField('hh001', 'household', 'Reference', rows, 'Household'),
          (nets ?? (field) => field)(testField(
              'net01', 'nets', 'IntegerZeroOrPositive', rows, 'Nets')),
        ]);
    for (final assignment in ['a-east', 'a-north']) {
      await grantForm(db, assignment, form);
    }
    return model;
  }

  Future<void> storeRecord(String form, String rows, Map<String, dynamic> main,
          {InstanceSyncStatus state = InstanceSyncStatus.finalized,
          Map<String, dynamic> more = const {}}) =>
      db.into(db.dataInstances).insert(DataInstancesCompanion.insert(
            id: 'rec00000001',
            formTemplate: form,
            templateVersion: testVersionId(form, 1),
            assignment: const Value('a-east'),
            syncState: state,
            isToUpdate: false,
            formData: Value({
              'main': main,
              ...more,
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
        for (final row in (data[rows] as List? ?? const [])
            .cast<Map<dynamic, dynamic>>())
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
      'what a value the rows read reads in turn goes too, and a field the '
      'rows do not read stays empty, named as such', () async {
    const form = 'form-rows';
    const rows = 'households_information';
    final model = await storeForm(form,
        rows: rows,
        shownWhen: "#{status} == 'DONE'",
        mainFields: [
          // Shown only when the team leader's name is filled: a text, which
          // the type rule leaves empty.
          testField('sta01', 'status', 'Progress', 'main', 'Status')
            ..['rules'] = [
              {
                'field': 'status',
                'expression': "#{leader} != null && #{leader} != ''",
                'action': 'Show',
              },
            ],
          testField('lea01', 'leader', 'Text', 'main', 'Leader'),
          testField('not01', 'note', 'Text', 'main', 'Note'),
        ]);
    await storeRecord(form, rows,
        {'status': 'DONE', 'leader': 'Invented Leader', 'note': 'A note'});

    final plan = await placement.planSplit(
        recordId: 'rec00000001',
        repeatPath: rows,
        rowKeys: {'row3'},
        toAssignment: 'a-north');
    expect(plan.allowed, isTrue);
    expect(plan.leftEmpty, ['Note'], reason: 'status and leader go along');
    final newId = await placement.split(
        recordId: 'rec00000001',
        repeatPath: rows,
        rowKeys: {'row3'},
        toAssignment: 'a-north');
    expect((await stored(newId)).formData!['main'],
        {'status': 'DONE', 'leader': 'Invented Leader'});
    final made = await openAndBack(model, newId, rows);
    expect(made.shown, isTrue);
    expect(made.rows, 1);
  });

  test(
      'a field in the rows shown by a value outside them takes it along: '
      'back keeps its values', () async {
    const form = 'form-rows';
    const rows = 'households_information';
    final model = await storeForm(form,
        rows: rows,
        shownWhen: '#{houses} > 0',
        mainFields: [
          testField('hou01', 'houses', 'Integer', 'main', 'Houses'),
          testField('doz01', 'dozens', 'Integer', 'main', 'Dozens'),
        ],
        nets: (field) => field
          ..['rules'] = [
            {'field': 'nets', 'expression': '#{dozens} > 0', 'action': 'Show'},
          ]);
    await storeRecord(form, rows, {'houses': 3, 'dozens': 2});
    final was = rowValues((await stored('rec00000001')).formData!, rows);

    final newId = await placement.split(
        recordId: 'rec00000001',
        repeatPath: rows,
        rowKeys: {'row1'},
        toAssignment: 'a-north');
    expect((await stored(newId)).formData!['main'],
        {'houses': 3, 'dozens': 2});
    final made = await openAndBack(model, newId, rows);
    expect(rowValues(made.saved, rows), was.sublist(0, 1),
        reason: 'each row keeps its nets');
  });

  test(
      'rows shown by a field of another repeat cannot be split: the engine '
      'finds it only in the rows that exist; the reason names it, and '
      'nothing is written', () async {
    await S.load(const Locale('en'));
    const form = 'form-rows';
    const rows = 'households_information';
    await storeForm(form,
        rows: rows,
        shownWhen: "#{kind} == 'full'",
        mainFields: [
          testField('kin01', 'kind', 'Text', 'plans', 'Plan kind'),
        ],
        sections: [
          testSection('plans', repeatable: true, order: 3, label: 'Plans'),
        ]);
    await storeRecord(form, rows, const {}, more: {
      'plans': [
        {'_id': 'plan1', 'kind': 'full'},
      ],
    });
    final before = await stored('rec00000001');

    final plan = await placement.planSplit(
        recordId: 'rec00000001',
        repeatPath: rows,
        rowKeys: {'row1'},
        toAssignment: 'a-north');
    expect(plan.allowed, isFalse);
    final block = plan.blocks.single;
    expect(block.kind, PlacementBlockKind.rowsVisibility);
    expect(block.names, ['Plan kind']);
    expect(placementBlockText(block),
        S.current.placementRowsVisibility('Plan kind'));
    await expectLater(
        placement.split(
            recordId: 'rec00000001',
            repeatPath: rows,
            rowKeys: {'row1'},
            toAssignment: 'a-north'),
        throwsA(isA<PlacementBlocked>()));
    expect(await db.select(db.dataInstances).get(), hasLength(1));
    expect((await stored('rec00000001')).formData, before.formData);
  });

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

  group('on the status form\'s shape', () {
    test(
        'a choice the type rule copies, shown only by a number the split '
        'leaves empty, is left empty too and named, and so is a choice it '
        'shows in turn: the new record holds nothing it hides, so its first '
        'save asks nothing', () async {
      final model = await storeStatusForm(db, moreFields: [
        testField('fldAbs00001', 'absent', 'IntegerZeroOrPositive', 'main',
            'Absent'),
        testField('fldAbr00001', 'absence_reason', 'SelectOne', 'main',
            'Absence reason',
            optionSet: 'osAbr000001')
          ..['rules'] = [showWhen('absence_reason', '#{absent} > 0')],
        testField('fldAbd00001', 'absence_detail', 'SelectOne', 'main',
            'Absence detail',
            optionSet: 'osAbd000001')
          ..['rules'] = [
            showWhen('absence_detail', "#{absence_reason} == 'travel'"),
          ],
      ]);
      for (final assignment in ['a-east', 'a-north']) {
        await grantForm(db, assignment, statusForm);
      }
      for (var i = 1; i <= 3; i++) {
        await storeEntry(db, 'pUnit${'$i'.padLeft(6, '0')}', 'ou-east',
            addedOnPhone: true);
      }
      final data = statusRecord('IN_PROGRESS', units: 3);
      (data['main'] as Map)
        ..['absent'] = 2
        ..['absence_reason'] = 'travel'
        ..['absence_detail'] = 'far';
      await db.into(db.dataInstances).insert(DataInstancesCompanion.insert(
            id: 'rec00000001',
            formTemplate: statusForm,
            templateVersion: testVersionId(statusForm, 1),
            assignment: const Value('a-east'),
            syncState: InstanceSyncStatus.finalized,
            isToUpdate: false,
            formData: Value(data),
          ));

      final plan = await placement.planSplit(
          recordId: 'rec00000001',
          repeatPath: statusUnits,
          rowKeys: {'unit3'},
          toAssignment: 'a-north');
      expect(plan.allowed, isTrue);
      expect(plan.leftEmpty, ['Absent', 'Absence reason', 'Absence detail']);
      final newId = await placement.split(
          recordId: 'rec00000001',
          repeatPath: statusUnits,
          rowKeys: {'unit3'},
          toAssignment: 'a-north');

      final made = (await stored(newId)).formData!;
      expect(made['main'], {'workday': 'day1', 'status': 'IN_PROGRESS'});
      final graph = _buildFormInstance(
          repository: FormTemplateRepository.inMemory(formTemplateModel: model),
          submissionId: newId,
          initialValue: made);
      expect([
        for (final h in await graph.instance.hiddenStoredContent()) h.label,
      ], isEmpty, reason: 'the person never saw a hidden value to be asked');
      graph.instance.dispose();
      expect(((await stored('rec00000001')).formData!['main'] as Map),
          containsPair('absence_reason', 'travel'),
          reason: 'the original keeps it');
    });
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
