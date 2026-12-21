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
import 'package:datarunmobile/features/form_submission/application/hidden_stored_content.dart';
import 'package:datarunmobile/features/form_submission/application/repeat_row_edit_session.dart';
import 'package:datarunmobile/features/form_submission/presentation/widgets/hidden_content_save_guard.dart';
import 'package:datarunmobile/generated/l10n.dart';
import 'package:drift/drift.dart' show Value;
import 'package:flutter/material.dart';
import 'package:drift/native.dart';
import 'package:collection/collection.dart' show DelegatingList;
import 'package:flutter_test/flutter_test.dart';
import 'package:reactive_forms/reactive_forms.dart';

import '../support/real_form_shapes.dart';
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
    form = await storeTestForm(db, 'form-hidden', label: 'Visit', sections: [
      testSection('main'),
      testSection('rows', repeatable: true, order: 2, label: 'Rows')
        ..['rules'] = [
          {
            'field': 'rows',
            'expression': "#{status} == 'IN_PROGRESS' || #{status} == 'DONE'",
            'action': 'Show',
          },
        ],
    ], fields: [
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
    await db
        .into(db.dataInstances)
        .insertOnConflictUpdate(DataInstancesCompanion.insert(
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
    final graph =
        await open(data('DONE', rows: [(1, null), (2, null), (3, null)]));
    expect(await graph.instance.hiddenStoredContent(), isEmpty);

    field<String>(graph.root, 'main.status')
        .updateValue('NOT_STARTED', emitEvent: false);

    final hidden = await graph.instance.hiddenStoredContent();
    expect([
      for (final h in hidden)
        (h.label, h.isRepeat, h.rows, h.hiddenBy.join(', '))
    ], [
      ('Rows', true, 3, 'Status'),
    ]);
  });

  test(
      'a field a changed status hides is not asked about, whatever it '
      'holds: a save drops it silently, as before the question; only '
      'stored repeat rows are', () async {
    final graph = await open(data('REFUSED', reason: 'Nobody at home'));
    field<String>(graph.root, 'main.status')
        .updateValue('NOT_STARTED', emitEvent: false);

    expect(await graph.instance.hiddenStoredContent(), isEmpty,
        reason: 'the reason is hidden, and the repeat stored no row');
  });

  test(
      'a field in rows that a row\'s own value hides is not asked about '
      'either', () async {
    final graph = await open(data('IN_PROGRESS',
        rows: [(0, 'Closed'), (0, 'Away'), (0, null), (5, null)]));
    for (final row in [0, 1, 2]) {
      field<int>(graph.root, 'rows.$row.count')
          .updateValue(4, emitEvent: false);
    }

    expect(await graph.instance.hiddenStoredContent(), isEmpty);
  });

  test(
      'the save deletes the rows listed and, silently, a hidden field\'s '
      'value, one already hidden when the form opened included; then '
      'nothing is listed', () async {
    final graph = await open(
        data('DONE', reason: 'Stale', rows: [(0, 'Closed'), (2, null)]));
    expect(await graph.instance.hiddenStoredContent(), isEmpty,
        reason: 'the reason, stored while hidden, goes without a question');
    field<String>(graph.root, 'main.status')
        .updateValue('NOT_STARTED', emitEvent: false);
    expect((await graph.instance.hiddenStoredContent()).map((h) => h.label),
        ['Rows']);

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

  test(
      'a repeat stored as something other than a list (old or broken data) '
      'counts no row: the question is told, nothing listed for it, no '
      'error', () async {
    for (final broken in <Object>[
      {
        'row0': {'count': 1}
      },
      'not rows',
      7,
    ]) {
      final graph = await open(data('DONE', rows: [(1, null)]));
      // The record as stored, under the form: as no app writes it.
      await (db.update(db.dataInstances)
            ..where((r) => r.id.equals('rec00000001')))
          .write(DataInstancesCompanion(
              formData: Value({
        'main': {'status': 'DONE'},
        'rows': broken,
      })));
      field<String>(graph.root, 'main.status')
          .updateValue('NOT_STARTED', emitEvent: false);
      expect(await graph.instance.hiddenStoredContent(), isEmpty,
          reason: '$broken');
      graph.instance.dispose();
    }
  });

  group('the row editor\'s save stays inside its row', () {
    late FormTemplateModel visits;

    /// Members (always shown) beside visits (shown when done) and a reason
    /// (shown when refused); a member holds its own repeat of phones.
    Future<({FormInstance instance, Section root})> openVisits(
        Map<String, dynamic> stored) async {
      visits =
          await storeTestForm(db, 'form-rowscope', label: 'Round', sections: [
        testSection('main'),
        testSection('members', repeatable: true, order: 2, label: 'Members'),
        testSection('members.phones',
            repeatable: true, order: 3, label: 'Phones')
          ..['rules'] = [
            {
              'field': 'phones',
              'expression': '#{age} > 10',
              'action': 'Show',
            },
          ],
        testSection('visits', repeatable: true, order: 4, label: 'Visits')
          ..['rules'] = [
            {
              'field': 'visits',
              'expression': "#{status} == 'DONE'",
              'action': 'Show',
            },
          ],
      ], fields: [
        testField('sta01', 'status', 'Progress', 'main', 'Status'),
        testField('why01', 'reason', 'Text', 'main', 'Reason')
          ..['rules'] = [
            {
              'field': 'reason',
              'expression': "#{status} == 'REFUSED'",
              'action': 'Show',
            },
          ],
        testField('age01', 'age', 'Integer', 'members', 'Age'),
        testField('phn01', 'number', 'Text', 'members.phones', 'Number'),
        testField('day01', 'day', 'Text', 'visits', 'Day'),
      ]);
      await db
          .into(db.dataInstances)
          .insertOnConflictUpdate(DataInstancesCompanion.insert(
            id: 'rec00000001',
            formTemplate: 'form-rowscope',
            templateVersion: testVersionId('form-rowscope', 1),
            syncState: InstanceSyncStatus.draft,
            isToUpdate: false,
            formData: Value(stored),
          ));
      return _build(
          FormTemplateRepository.inMemory(formTemplateModel: visits), stored);
    }

    final stored = <String, dynamic>{
      'main': {'status': 'DONE', 'reason': 'kept while hidden'},
      'members': [
        {
          '_id': 'm1',
          'age': 30,
          'phones': [
            {'_id': 'p1', 'number': '700000001'},
          ],
        },
      ],
      'visits': [
        {'_id': 'v1', 'day': 'one'},
        {'_id': 'v2', 'day': 'two'},
      ],
    };

    test(
        'a hidden field and a hidden repeat beside the row: its question '
        'names neither, its save keeps both as stored, the row\'s edit '
        'saved; the form\'s save then asks about the repeat', () async {
      final graph = await openVisits(stored);
      field<String>(graph.root, 'main.status')
          .updateValue('NOT_STARTED', emitEvent: false);
      final members = graph.root.element('members') as RepeatSection;
      final member = members.elements.first;
      graph.instance.materializeRepeatItem(member);
      (member.element('age') as FieldInstance<int>)
          .updateValue(31, emitEvent: false);

      final record = await graph.instance.readStored();
      expect(graph.instance.hiddenContentIn(record, within: member), isEmpty,
          reason: 'nothing hidden inside the row');
      await RepeatRowEditSession(
              formInstance: graph.instance,
              parent: members,
              item: member,
              isNew: false)
          .save(stored: record);
      graph.instance.dematerializeRepeatItem(member);

      final saved = (await graph.instance.readStored())!.formData!;
      expect((saved['members'] as List).first['age'], 31);
      expect(saved['visits'], hasLength(2), reason: 'kept as stored');
      expect((saved['main'] as Map)['reason'], 'kept while hidden');
      expect([
        for (final h in await graph.instance.hiddenStoredContent()) h.label,
      ], [
        'Visits'
      ], reason: 'the form\'s save asks');
      graph.instance.dispose();
    });

    testWidgets(
        'the row editor\'s save (saveRowAskingFirst) with a hidden field and '
        'a hidden repeat beside the row: no question, the row saved, both '
        'kept', (tester) async {
      final graph = (await tester.runAsync(() => openVisits(stored)))!;
      field<String>(graph.root, 'main.status')
          .updateValue('NOT_STARTED', emitEvent: false);
      final members = graph.root.element('members') as RepeatSection;
      final member = members.elements.first;
      graph.instance.materializeRepeatItem(member);
      (member.element('age') as FieldInstance<int>).updateValue(32);
      final session = RepeatRowEditSession(
          formInstance: graph.instance,
          parent: members,
          item: member,
          isNew: false);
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
      await tester.tap(find.text('Save the row'));
      for (var i = 0; i < 4; i++) {
        await tester.runAsync(
            () => Future<void>.delayed(const Duration(milliseconds: 20)));
        await tester.pumpAndSettle();
      }

      expect(find.byKey(const ValueKey('hidden-content-save')), findsNothing);
      expect(saved, [true]);
      final record = (await tester.runAsync(graph.instance.readStored))!;
      expect((record.formData!['members'] as List).first['age'], 32);
      expect(record.formData!['visits'], hasLength(2));
      graph.instance.dematerializeRepeatItem(member);
      graph.instance.dispose();
    });

    test(
        'a repeat inside the row that its own answer hides: the row\'s '
        'question names it with its stored rows', () async {
      final graph = await openVisits(stored);
      final members = graph.root.element('members') as RepeatSection;
      final member = members.elements.first;
      graph.instance.materializeRepeatItem(member);
      (member.element('age') as FieldInstance<int>)
          .updateValue(5, emitEvent: false);

      final record = await graph.instance.readStored();
      expect([
        for (final h in graph.instance.hiddenContentIn(record, within: member))
          (h.label, h.rows),
      ], [
        ('Phones', 1),
      ]);
      graph.instance.dematerializeRepeatItem(member);
      graph.instance.dispose();
    });
  });

  group(
      'on the status form\'s shape (the rule on the section that holds '
      'the repeat)', () {
    late FormTemplateModel status;

    Future<({FormInstance instance, Section root})> openStatus(
        Map<String, dynamic> stored,
        {int version = 1}) async {
      await db
          .into(db.dataInstances)
          .insertOnConflictUpdate(DataInstancesCompanion.insert(
            id: 'rec00000001',
            formTemplate: statusForm,
            templateVersion: testVersionId(statusForm, version),
            syncState: InstanceSyncStatus.draft,
            isToUpdate: false,
            formData: Value(stored),
          ));
      return _build(
          FormTemplateRepository.inMemory(formTemplateModel: status), stored);
    }

    for (final (locale, line) in [
      (
        'en',
        'Place information: Units (30 rows), hidden by the answer to Status',
      ),
      ('ar', 'Place information: Units (30 صفًا)، بسبب إجابة: Status'),
    ]) {
      test(
          'done with 30 units, changed to not started: the question names '
          'the repeat under the hidden section with its rows ($locale)',
          () async {
        await S.load(Locale(locale));
        status = await storeStatusForm(db);
        final graph = await openStatus(statusRecord('DONE', units: 30));
        expect(await graph.instance.hiddenStoredContent(), isEmpty);

        field<String>(graph.root, 'main.status')
            .updateValue('NOT_STARTED', emitEvent: false);

        final lines = [
          for (final h in await graph.instance.hiddenStoredContent())
            HiddenContentSaveDialog.line(h, S.current),
        ];
        expect(lines, [line],
            reason: 'the hidden section without a repeat is not asked about');
        graph.instance.dispose();
      });
    }

    test(
        'the walk reads each stored row a bounded number of times: its '
        'cost grows with the rows, not their square', () async {
      status = await storeStatusForm(db);
      for (final n in [100, 400]) {
        final stored = statusRecord('IN_PROGRESS', units: n);
        final graph = await openStatus(stored);
        final units = _CountingList(
            (stored[statusDetails] as Map)['units'] as List<dynamic>);
        HiddenStoredContent.of(graph.root, {
          ...stored,
          statusDetails: {...stored[statusDetails] as Map, 'units': units},
        });
        expect(units.reads, lessThanOrEqualTo(2 * n), reason: '$n rows');
        graph.instance.dispose();
      }
    });

    test(
        'every repeat under a hidden section is named, one in a section '
        'inside it too; one with no stored row is not', () async {
      await S.load(const Locale('en'));
      status = await storeStatusForm(db, version: 2, moreSections: [
        testSection('$statusDetails.extra', order: 19, label: 'Extra'),
        testSection('$statusDetails.extra.visits',
            repeatable: true, order: 20, label: 'Visits'),
        testSection('$statusDetails.notes',
            repeatable: true, order: 21, label: 'Notes'),
      ], moreFields: [
        testField(
            'fldVst00001', 'day', 'Date', '$statusDetails.extra.visits', 'Day'),
        testField(
            'fldNts00001', 'note', 'Text', '$statusDetails.notes', 'Note'),
      ]);
      final stored = statusRecord('IN_PROGRESS', units: 2);
      (stored[statusDetails] as Map)
        ..['extra'] = {
          'visits': [
            for (var i = 1; i <= 3; i++) {'_id': 'v$i', 'day': '2026-12-0$i'},
          ],
        }
        ..['notes'] = <Object>[];
      final graph = await openStatus(stored, version: 2);
      field<String>(graph.root, 'main.status')
          .updateValue('CANCELLED', emitEvent: false);

      expect([
        for (final h in await graph.instance.hiddenStoredContent())
          HiddenContentSaveDialog.line(h, S.current),
      ], [
        'Place information: Units (2 rows), Visits (3 rows), hidden by the '
            'answer to Status',
      ]);
      graph.instance.dispose();
    });
  });

  group(
      'a section in rows that a rule from outside them hides, holding a '
      'repeat', () {
    // In each visit, a detail section shown when the status is done, and
    // in it a remark and a repeat of items.
    Future<({FormInstance instance, Section root})> openNested(
        List<Map<String, dynamic>> visits) async {
      final model =
          await storeTestForm(db, 'form-nested', label: 'Round', sections: [
        testSection('main'),
        testSection('visits', repeatable: true, order: 2, label: 'Visits'),
        testSection('visits.detail', order: 3, label: 'Detail')
          ..['rules'] = [
            {
              'field': 'detail',
              'expression': "#{status} == 'DONE'",
              'action': 'Show',
            },
          ],
        testSection('visits.detail.items',
            repeatable: true, order: 4, label: 'Items'),
      ], fields: [
        testField('sta01', 'status', 'Progress', 'main', 'Status'),
        testField('whn01', 'when', 'Text', 'visits', 'When'),
        testField('rmk01', 'remark', 'Text', 'visits.detail', 'Remark'),
        testField('nam01', 'name', 'Text', 'visits.detail.items', 'Name'),
      ]);
      final stored = <String, dynamic>{
        'main': {'status': 'DONE'},
        'visits': visits,
      };
      await db
          .into(db.dataInstances)
          .insertOnConflictUpdate(DataInstancesCompanion.insert(
            id: 'rec00000001',
            formTemplate: 'form-nested',
            templateVersion: testVersionId('form-nested', 1),
            syncState: InstanceSyncStatus.draft,
            isToUpdate: false,
            formData: Value(stored),
          ));
      return _build(
          FormTemplateRepository.inMemory(formTemplateModel: model), stored);
    }

    /// A visit whose detail holds a remark, and [items] items.
    Map<String, dynamic> visit(String? id, int items) => {
          if (id != null) '_id': id,
          'when': 'day',
          'detail': {
            'remark': 'seen',
            'items': [
              for (var i = 0; i < items; i++)
                {if (id != null) '_id': '$id-i$i', 'name': 'item $i'},
            ],
          },
        };

    /// Each listed element: its label, its rows and its repeats' rows.
    Future<List<Object>> listed(FormInstance instance) async => [
          for (final h in await instance.hiddenStoredContent())
            [
              h.label,
              h.rows,
              [
                for (final r in h.repeats) [r.label, r.rows]
              ],
            ],
        ];

    for (final order in [
      ['v0', 'v1', 'v2'],
      ['v1', 'v0', 'v2'],
      ['v0', 'v2', 'v1'],
    ]) {
      test(
          'the rows counted are those whose section holds a stored row, not '
          'only a value, whatever their order (${order.join(', ')})', () async {
        final items = {'v0': 0, 'v1': 2, 'v2': 0};
        final graph =
            await openNested([for (final id in order) visit(id, items[id]!)]);
        field<String>(graph.root, 'main.status')
            .updateValue('NOT_STARTED', emitEvent: false);

        expect(await listed(graph.instance), [
          [
            'Detail',
            1,
            [
              ['Items', 2]
            ]
          ],
        ]);
        graph.instance.dispose();
      });
    }

    test(
        'two stored rows sharing an id: the second\'s hidden rows are listed '
        'too, not dropped unasked', () async {
      final graph = await openNested([visit('v1', 1), visit('v1', 2)]);
      field<String>(graph.root, 'main.status')
          .updateValue('NOT_STARTED', emitEvent: false);

      expect(await listed(graph.instance), [
        [
          'Detail',
          2,
          [
            ['Items', 3]
          ]
        ],
      ]);
      graph.instance.dispose();
    });

    test(
        'rows an older app stored without ids: their hidden rows are listed, '
        'before and after a projection gives the rows ids', () async {
      final graph = await openNested([visit(null, 0), visit(null, 2)]);
      field<String>(graph.root, 'main.status')
          .updateValue('NOT_STARTED', emitEvent: false);
      const expected = [
        [
          'Detail',
          1,
          [
            ['Items', 2]
          ]
        ],
      ];
      expect(await listed(graph.instance), expected,
          reason: 'before any projection');

      graph.instance.formSection.value; // a save's projection makes ids
      final visits = graph.root.element('visits') as RepeatSection;
      expect(visits.elements.map((row) => row.uid), everyElement(isNotNull));
      expect(await listed(graph.instance), expected,
          reason: 'after the rows have ids');
      graph.instance.dispose();
    });
  });

  group('on the row status form\'s shape (rules in the rows)', () {
    Map<String, dynamic> row(String? id, String status) => {
          if (id != null) '_id': id,
          'number': 1,
          'kind': 'kind1',
          'row_status': status,
          if (status == 'done') ...{
            'people': 4,
            'wall': 'wall1',
            'rooms': 3,
            'rooms_done': 3,
          },
        };

    Future<({FormInstance instance, Section root})> openRows(
        List<Map<String, dynamic>> rows) async {
      final model = await storeRowStatusForm(db);
      final stored = <String, dynamic>{
        'main': {'work_date': '2026-12-01T08:00:00', 'report_type': 'details'},
        rowStatusRows: rows,
      };
      await db
          .into(db.dataInstances)
          .insertOnConflictUpdate(DataInstancesCompanion.insert(
            id: 'rec00000001',
            formTemplate: rowStatusForm,
            templateVersion: testVersionId(rowStatusForm, 1),
            syncState: InstanceSyncStatus.draft,
            isToUpdate: false,
            formData: Value(stored),
          ));
      return _build(
          FormTemplateRepository.inMemory(formTemplateModel: model), stored);
    }

    /// Adds a row whose status hides its work fields, as the row editor
    /// does.
    void addNotDone(FormInstance instance, RepeatSection rows) {
      final added = instance.onAddRepeatedItem(rows);
      instance.materializeRepeatItem(added);
      (added.element('row_status') as FieldInstance<String>)
          .updateValue('not_done', emitEvent: false);
      instance.dematerializeRepeatItem(added);
    }

    test(
        'a stored row deleted and a new row added whose status hides its '
        'work fields: the new row holds nothing stored, so nothing is '
        'listed, before and after its id is made', () async {
      final graph = await openRows([row('r1', 'done'), row('r2', 'done')]);
      final rows = graph.root.element(rowStatusRows) as RepeatSection;
      graph.instance.removeRepeatedItems([rows.elements.first], rows);
      addNotDone(graph.instance, rows);

      Future<List<(String, int)>> listed() async => [
            for (final h in await graph.instance.hiddenStoredContent())
              (h.label, h.rows),
          ];
      expect(await listed(), isEmpty, reason: 'the new row has no id yet');
      graph.instance.formSection.value; // a save's projection makes its id
      expect(rows.elements.last.uid, isNotNull);
      expect(await listed(), isEmpty, reason: 'its id matches no stored row');

      await graph.instance.saveFormData();
      final saved = (await (db.select(db.dataInstances)
                ..where((r) => r.id.equals('rec00000001')))
              .getSingle())
          .formData!;
      expect((saved[rowStatusRows] as List).first, containsPair('people', 4),
          reason: 'r2 keeps its values');
      graph.instance.dispose();
    });

    test(
        'a row\'s status changed to hide its work fields asks nothing: they '
        'are fields, not rows', () async {
      final graph = await openRows([row(null, 'done'), row(null, 'done')]);
      field<String>(graph.root, '$rowStatusRows.0.row_status')
          .updateValue('not_done', emitEvent: false);

      expect(await graph.instance.hiddenStoredContent(), isEmpty);
      graph.instance.dispose();
    });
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

/// A list that counts the reads of its rows.
class _CountingList extends DelegatingList<dynamic> {
  _CountingList(super.base);

  int reads = 0;

  @override
  dynamic operator [](int index) {
    reads++;
    return super[index];
  }

  @override
  Iterator<dynamic> get iterator => _CountingIterator(super.iterator, this);
}

class _CountingIterator implements Iterator<dynamic> {
  _CountingIterator(this._base, this._list);

  final Iterator<dynamic> _base;
  final _CountingList _list;

  @override
  dynamic get current => _base.current;

  @override
  bool moveNext() {
    final more = _base.moveNext();
    if (more) _list.reads++;
    return more;
  }
}
