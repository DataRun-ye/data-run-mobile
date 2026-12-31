import 'package:datarunmobile/app/di/injection.dart';
import 'package:datarunmobile/core/data_instance/repeat_metadata_normalizer.dart';
import 'package:datarunmobile/core/form/builder/form_element_builder.dart';
import 'package:datarunmobile/core/form/builder/form_element_control_builder.dart';
import 'package:datarunmobile/data/form_template_repository.dart';
import 'package:datarunmobile/data/reference_uid.dart';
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

    final added = graph.instance.appendRow(patients);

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

    final added = graph.instance.appendRow(patients);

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

      final added = graph.instance.appendRow(patients);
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

      final added = graph.instance.appendRow(patients);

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

    graph.instance.appendRow(patients);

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

    final added = graph.instance.appendRow(patients);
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

    final added = graph.instance.appendRow(patients);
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

    final added = graph.instance.appendRow(investigations);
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

    final added = graph.instance.appendRow(rows);
    final entry = added.element('entry') as ReferenceFieldInstance;
    expect(entry.hasDuplicateValue, isFalse);
    entry.updateValue('pEast000001', emitEvent: false);

    expect(entry.hasDuplicateValue, isTrue);
    expect(first.hasDuplicateValue, isTrue);
    graph.instance.dispose();
  });

  group('values given to the add', () {
    test(
        'fill the row\'s fields by field id, its own and a plain section\'s, '
        'as stored and as an entry gives them', () async {
      final data = <String, Object?>{'rows': <Object?>[]};
      await storeRecord(data);
      final graph = _open(_listRepository(), data);
      final rows = graph.root.element('rows') as RepeatSection;

      final added = graph.instance.appendRow(rows, values: {
        'fldCod00001': '0106291234567897',
        'fldQty00001': 3,
        'fldNot00001': 'Invented note',
      });
      expect(added.uid, isNull, reason: 'made when its value is first read');
      await graph.instance.saveFormData(within: added);

      final row = ((await stored())['rows'] as List).single as Map;
      expect(row, containsPair('code', '0106291234567897'));
      expect(row, containsPair('quantity', 3));
      expect(row['details'], {'note': 'Invented note'});
      expect(row[RepeatMetadataNormalizer.idKey], added.uid);
      expect(graph.instance.form.dirty, isTrue);
      graph.instance.dispose();
    });

    test('replace the fields\' defaults, and the row\'s rules follow them',
        () {
      final graph = _open(
          caseRepository(defaults: {'is_test_preformed': 'yes'}), onePatient);
      final patients = graph.root.element('patients') as RepeatSection;

      final added = graph.instance
          .appendRow(patients, values: {'GQbku0J0BTA': 'no'});

      expect(added.value['is_test_preformed'], 'no');
      expect(added.element('investigations').visible, isFalse);
      graph.instance.dispose();
    });

    test(
        'an entry given takes part in the record\'s duplicate check, as one '
        'picked does', () {
      final graph = _open(_listRepository(), {
        'rows': [
          {'_id': '01K0ROW0000000000000000000', 'entry': 'pEast000001'},
        ],
      });
      final rows = graph.root.element('rows') as RepeatSection;
      final first =
          rows.elements.single.element('entry') as ReferenceFieldInstance;

      final added =
          graph.instance.appendRow(rows, values: {'fldEnt00001': 'pEast000001'});

      expect((added.element('entry') as ReferenceFieldInstance).hasDuplicateValue,
          isTrue);
      expect(first.hasDuplicateValue, isTrue);
      graph.instance.dispose();
    });

    test(
        'naming no field of the row, or a nested repeat\'s field, adds no row '
        'and changes nothing', () {
      final graph = _open(_listRepository(), {'rows': <Object?>[]});
      final rows = graph.root.element('rows') as RepeatSection;

      for (final values in [
        {'fldVst00001': 'a nested row\'s'},
        {'fldCod00001': '0106291234567897', 'fldUnknown1': 'x'},
        {'code': 'a name, not an id'},
      ]) {
        expect(() => graph.instance.appendRow(rows, values: values),
            throwsArgumentError,
            reason: '$values');
      }
      expect(rows.elements, isEmpty);
      expect(rows.elementControl.controls, isEmpty);
      expect(graph.instance.form.dirty, isFalse);
      graph.instance.dispose();
    });

    test(
        'a value its field cannot hold, alone or among values that fit, adds '
        'no row and changes nothing', () {
      final graph = _open(_listRepository(), {'rows': <Object?>[]});
      final rows = graph.root.element('rows') as RepeatSection;

      for (final values in [
        {'fldCod00001': 12},
        {'fldCod00001': '0106291234567897', 'fldQty00001': 'three'},
        {'fldQty00001': 3, 'fldNot00001': true},
      ]) {
        expect(() => graph.instance.appendRow(rows, values: values),
            throwsArgumentError,
            reason: '$values');
      }
      expect(rows.elements, isEmpty);
      expect(rows.elementControl.controls, isEmpty);
      expect(graph.instance.form.dirty, isFalse);
      graph.instance.dispose();
    });

    test(
        'a whole number for a decimal field is given as that decimal, as a '
        'scan\'s count is; a decimal for a whole-number field fits no field',
        () async {
      final data = <String, Object?>{'rows': <Object?>[]};
      await storeRecord(data);
      final graph = _open(_listRepository(), data);
      final rows = graph.root.element('rows') as RepeatSection;

      final added = graph.instance.appendRow(rows, values: {'fldWgt00001': 3});
      expect(added.value['weight'], isA<double>());
      expect(added.value['weight'], 3.0);
      await graph.instance.saveFormData(within: added);
      final row = ((await stored())['rows'] as List).single as Map;
      expect(row['weight'], isA<double>());
      expect(row['weight'], 3.0);

      expect(
          () => graph.instance.appendRow(rows, values: {'fldQty00001': 3.0}),
          throwsArgumentError);
      expect(rows.elements, hasLength(1));
      graph.instance.dispose();
    });

    group('a failure once the row has joined its repeat', () {
      tearDown(() => FormInstance.debugAppendRowStep = null);

      final oneRow = <String, Object?>{
        'rows': [
          {
            '_id': '01K0ROW0000000000000000000',
            'entry': 'pEast000001',
            'code': '0106291234567897',
            'quantity': 2,
          },
        ],
      };

      /// What the add may change: the repeat's rows and its controls, the
      /// same ones; the repeat's and the record's values; the record's
      /// dirtiness.
      ({
        List<RepeatItemInstance> rows,
        List<AbstractControl<Object?>> controls,
        Object? repeatValue,
        Object? recordValue,
        bool dirty,
      }) stateOf(({FormInstance instance, Section root}) graph) {
        final rows = graph.root.element('rows') as RepeatSection;
        return (
          rows: rows.elements,
          controls: [...rows.elementControl.controls],
          repeatValue: rows.elementControl.value,
          recordValue: graph.root.value,
          dirty: graph.instance.form.dirty,
        );
      }

      void expectAsBefore(
          ({FormInstance instance, Section root}) graph,
          ({
            List<RepeatItemInstance> rows,
            List<AbstractControl<Object?>> controls,
            Object? repeatValue,
            Object? recordValue,
            bool dirty,
          }) before,
          String reason) {
        final after = stateOf(graph);
        expect(after.rows, [for (final row in before.rows) same(row)],
            reason: '$reason: the rows');
        expect(after.controls,
            [for (final control in before.controls) same(control)],
            reason: '$reason: the controls');
        expect(after.repeatValue, before.repeatValue,
            reason: '$reason: the repeat\'s value');
        expect(after.recordValue, before.recordValue,
            reason: '$reason: the record\'s value');
        expect(after.dirty, before.dirty, reason: '$reason: dirty');
      }

      for (final step in AppendRowStep.values) {
        test(
            'at ${step.name}: the add throws what failed, and takes the row '
            'back: the rows, their controls, the record\'s value and its '
            'dirtiness as before; the repeat\'s listeners hear it gone',
            () async {
          final graph = _open(_listRepository(), oneRow);
          final rows = graph.root.element('rows') as RepeatSection;
          final heard = <List<RepeatItemInstance>>[];
          final subscription = rows.collectionChanges.listen(heard.add);
          final before = stateOf(graph);
          FormInstance.debugAppendRowStep = (at) {
            if (at == step) throw _Injected(at);
          };

          expect(
              () => graph.instance.appendRow(rows,
                  values: {'fldQty00001': 3, 'fldNot00001': 'Invented note'}),
              throwsA(isA<_Injected>()));
          FormInstance.debugAppendRowStep = null;
          await Future<void>.delayed(Duration.zero);

          expectAsBefore(graph, before, step.name);
          expect(heard.last, [for (final row in before.rows) same(row)],
              reason: 'the last the listeners heard');
          await subscription.cancel();
          graph.instance.dispose();
        });
      }

      for (final step in AppendRowStep.values) {
        test(
            'at ${step.name}: a field outside the row that the row\'s rules '
            'read keeps none of the row\'s fields as its dependents', () {
          final graph = _open(_ruledRepository(), {
            'main': {'expected': 1},
            'rows': [
              {'_id': '01K0ROW0000000000000000000', 'quantity': 2},
            ],
          });
          final rows = graph.root.element('rows') as RepeatSection;
          final expected = graph.root.element('main.expected');
          final before = Set.of(expected.dependents);
          Set<FormElementInstance<dynamic>>? during;
          FormInstance.debugAppendRowStep = (at) {
            if (at == step) {
              during = Set.of(expected.dependents);
              throw _Injected(at);
            }
          };

          expect(
              () => graph.instance
                  .appendRow(rows, values: {'fldQty00001': 0}),
              throwsA(isA<_Injected>()));
          FormInstance.debugAppendRowStep = null;

          if (step.index >= AppendRowStep.resolved.index) {
            expect(during!.length, greaterThan(before.length),
                reason: 'the row\'s fields were its dependents');
          }
          expect(expected.dependents, hasLength(before.length));
          expect(expected.dependents, everyElement(isIn(before)));
          graph.instance.dispose();
        });
      }

      test(
          'an entry given to the row is no longer counted: the row already '
          'there holding it shows no duplicate', () {
        final graph = _open(_listRepository(), oneRow);
        final rows = graph.root.element('rows') as RepeatSection;
        final first =
            rows.elements.single.element('entry') as ReferenceFieldInstance;
        expect(first.hasDuplicateValue, isFalse);
        bool? during;
        FormInstance.debugAppendRowStep = (at) {
          if (at == AppendRowStep.valueGiven) {
            during = first.hasDuplicateValue;
            throw _Injected(at);
          }
        };

        expect(
            () => graph.instance
                .appendRow(rows, values: {'fldEnt00001': 'pEast000001'}),
            throwsA(isA<_Injected>()));
        FormInstance.debugAppendRowStep = null;

        expect(during, isTrue, reason: 'counted while the row was in');
        expect(first.hasDuplicateValue, isFalse);
        expect(first.errors,
            isNot(contains(ReferenceValidationMessage.duplicate)));
        graph.instance.dispose();
      });

      test(
          'the repeat\'s events closed under it, as when its record closes: '
          'the add throws, and the row it had put in the repeat goes',
          () async {
        final graph = _open(_listRepository(), oneRow);
        final rows = graph.root.element('rows') as RepeatSection;
        final subscription = rows.collectionChanges.listen((_) {});
        await subscription.cancel();
        rows.closeCollectionEvents();
        final before = stateOf(graph);

        expect(() => graph.instance.appendRow(rows, values: {'fldQty00001': 3}),
            throwsStateError);

        expectAsBefore(graph, before, 'events closed');
        graph.instance.dispose();
      });
    });

    test('fill a read-only field too: filling it is the caller\'s job', () {
      final graph = _open(_listRepository(), {'rows': <Object?>[]});
      final rows = graph.root.element('rows') as RepeatSection;

      final added =
          graph.instance.appendRow(rows, values: {'fldHow00001': 'scan'});

      expect(
          (added.element('entry_method') as FieldInstance)
              .elementState
              .readOnly,
          isTrue);
      expect(added.value['entry_method'], 'scan');
      graph.instance.dispose();
    });
  });

  group('a removed row put back', () {
    Map<String, Object?> listRow(String id, String code) =>
        {'_id': id, 'code': code, 'quantity': 1};
    final threeRows = <String, Object?>{
      'rows': [
        listRow('01K0ROWA000000000000000000', '(00)106141410000000019'),
        listRow('01K0ROWB000000000000000000', '(00)106141410000000026'),
        listRow('01K0ROWC000000000000000000', '(00)106141410000000033'),
      ],
    };

    test(
        'comes back at its place, with its id and its values, at a dormant '
        'control of its own, and the form is dirty', () {
      final graph = _open(_listRepository(), threeRows);
      final rows = graph.root.element('rows') as RepeatSection;
      final [first, second, third] = rows.elements;
      final value = second.retainedValue;
      graph.instance.removeRepeatedItems([second], rows);
      graph.instance.form.markAsPristine();

      final back = graph.instance.restoreRemovedRow(rows, 1, value);

      expect(rows.elements, [same(first), same(back), same(third)]);
      expect(back.parentSection, same(rows));
      expect(back.uid, '01K0ROWB000000000000000000');
      expect(back.value['code'], '(00)106141410000000026');
      expect(back.value['quantity'], 1);
      final controls = rows.elementControl.controls;
      expect(controls, hasLength(3));
      expect(controls[1], isA<FormControl<Map<String, Object?>>>());
      expect(controls[1].value, containsPair('code', '(00)106141410000000026'));
      expect(graph.instance.form.dirty, isTrue);
      graph.instance.dispose();
    });

    test('saved, the record holds it again at its place', () async {
      await storeRecord(threeRows);
      final graph = _open(_listRepository(), threeRows);
      final rows = graph.root.element('rows') as RepeatSection;
      final second = rows.elements[1];
      final value = second.retainedValue;
      graph.instance.removeRepeatedItems([second], rows);
      await graph.instance.saveFormData(within: second);
      expect((await stored())['rows'] as List, hasLength(2));

      final back = graph.instance.restoreRemovedRow(rows, 1, value);
      await graph.instance.saveFormData(within: back);

      final stored_ = (await stored())['rows'] as List;
      expect([for (final row in stored_) row[RepeatMetadataNormalizer.idKey]], [
        '01K0ROWA000000000000000000',
        '01K0ROWB000000000000000000',
        '01K0ROWC000000000000000000',
      ]);
      expect(stored_[1], containsPair('code', '(00)106141410000000026'));
      graph.instance.dispose();
    });

    test('its rules are evaluated over it, as over a row added', () {
      final data = <String, Object?>{
        'patients': [
          {
            ...patient('01K0PATIENT00000000000000', 'Patient A'),
            'is_test_preformed': 'yes',
          },
        ],
      };
      final graph = _open(caseRepository(), data);
      final patients = graph.root.element('patients') as RepeatSection;
      final row = patients.elements.single;
      final value = row.retainedValue;
      graph.instance.removeRepeatedItems([row], patients);

      final back = graph.instance.restoreRemovedRow(patients, 0, value);

      expect(back.element('investigations').visible, isTrue);
      final performed =
          back.element('is_test_preformed') as FieldInstance<String>;
      performed.updateValue('no', emitEvent: false);
      expect(back.element('investigations').visible, isFalse,
          reason: 'its rule follows the row\'s values after it is back');
      graph.instance.dispose();
    });

    test('a place outside the rows puts back nothing', () {
      final graph = _open(_listRepository(), threeRows);
      final rows = graph.root.element('rows') as RepeatSection;
      final second = rows.elements[1];
      final value = second.retainedValue;
      graph.instance.removeRepeatedItems([second], rows);

      for (final index in [-1, 3]) {
        expect(() => graph.instance.restoreRemovedRow(rows, index, value),
            throwsRangeError,
            reason: '$index');
      }
      expect(rows.elements, hasLength(2));
      expect(rows.elementControl.controls, hasLength(2));
      graph.instance.dispose();
    });
  });
}

/// A household list's structure: a repeat of rows, each picking an entry,
/// with a scanned code, how it was entered (read-only), a quantity, a
/// weight, a plain section of details and a repeat of visits.
FormTemplateRepository _listRepository() => formRepositoryFromJson({
      'uid': 'list-form-v1',
      'name': 'List form',
      'versionUid': 'list-form-v1',
      'versionNumber': 1,
      'fields': [
        {'id': 'fldEnt00001', 'name': 'entry', 'parent': 'rows', 'type': 'Reference'},
        {'id': 'fldCod00001', 'name': 'code', 'parent': 'rows', 'type': 'ScannedCode'},
        {'id': 'fldHow00001', 'name': 'entry_method', 'parent': 'rows', 'type': 'Text', 'readOnly': true},
        {'id': 'fldQty00001', 'name': 'quantity', 'parent': 'rows', 'type': 'IntegerZeroOrPositive'},
        {'id': 'fldWgt00001', 'name': 'weight', 'parent': 'rows', 'type': 'Number'},
        {'id': 'fldNot00001', 'name': 'note', 'parent': 'details', 'type': 'Text'},
        {'id': 'fldVst00001', 'name': 'visit_note', 'parent': 'visits', 'type': 'Text'},
      ],
      'sections': [
        {'id': 'rows', 'name': 'rows', 'repeatable': true},
        {'id': 'details', 'name': 'details', 'parent': 'rows'},
        {'id': 'visits', 'name': 'visits', 'parent': 'rows', 'repeatable': true},
      ],
      'options': <Object?>[],
    });

/// A list whose rows' quantity shows while a field outside them, the
/// households expected, is above zero.
FormTemplateRepository _ruledRepository() => formRepositoryFromJson({
      'uid': 'ruled-form-v1',
      'name': 'Ruled form',
      'versionUid': 'ruled-form-v1',
      'versionNumber': 1,
      'fields': [
        {'id': 'fldExp00001', 'name': 'expected', 'parent': 'main', 'type': 'Integer'},
        {
          'id': 'fldQty00001',
          'name': 'quantity',
          'parent': 'rows',
          'type': 'IntegerZeroOrPositive',
          'rules': [
            {'field': 'quantity', 'expression': '#{expected} > 0', 'action': 'Show'},
          ],
        },
      ],
      'sections': [
        {'id': 'main', 'name': 'main'},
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

/// A failure a test puts in a step of the add.
class _Injected implements Exception {
  const _Injected(this.step);

  final AppendRowStep step;

  @override
  String toString() => 'injected at ${step.name}';
}
