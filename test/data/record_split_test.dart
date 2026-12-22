import 'package:datarunmobile/data/record_placement.dart';
import 'package:datarunmobile/database/app_database.dart';
import 'package:datarunmobile/database/shared/submission_status.dart';
import 'package:datarunmobile/database/shared/value_type.dart';
import 'package:datarunmobile/features/data_instance/application/reference_upload_payload_builder.dart';
import 'package:datarunmobile/features/data_instance/presentation/record_place_actions.dart';
import 'package:datarunmobile/generated/l10n.dart';
import 'package:drift/drift.dart' show Value;
import 'package:drift/native.dart';
import 'package:flutter/widgets.dart' show Locale;
import 'package:flutter_test/flutter_test.dart';

import '../support/placement_forms.dart';
import '../support/records_harness.dart';

/// Splitting rows of a record the server does not hold yet into a new
/// record on another assignment. Every place, name and value is invented.
void main() {
  /// When the record's rows were collected: days before the split.
  final collectedFrom = DateTime.utc(2026, 5, 1, 7, 30);
  late AppDatabase db;
  late RecordPlacement placement;

  setUp(() async {
    db = AppDatabase(executor: NativeDatabase.memory(), userId: 'split-test');
    placement = RecordPlacement(db);
    await storeListForm(db);
    for (final (assignment, place) in [
      ('a-east', 'ou-east'),
      ('a-north', 'ou-north'),
    ]) {
      await storeTestAssignment(db, assignment: assignment, orgUnit: place);
      await grantForm(db, assignment, listForm);
    }
    await storeEntry(db, 'sEast000001', 'ou-east', name: 'Listed One');
    await storeEntry(db, 'sEast000009', 'ou-east', name: 'Listed Owner');
    for (final uid in ['pEast000001', 'pEast000002', 'pEast000003']) {
      await storeEntry(db, uid, 'ou-east', addedOnPhone: true);
    }
  });

  tearDown(() => db.close());

  Map<String, dynamic> row(String id, int index, String entry, int count,
          {List<Map<String, dynamic>> members = const []}) =>
      {
        '_id': id,
        '_index': index,
        '_parentId': 'rec00000001',
        '_submissionUid': 'rec00000001',
        'entry': entry,
        'count': count,
        'members': members,
      };

  Map<String, dynamic> member(String id, int index, String parent,
          String? entry, int age) =>
      {
        '_id': id,
        '_index': index,
        '_parentId': parent,
        '_submissionUid': 'rec00000001',
        'member': entry,
        'age': age,
      };

  /// Rows A (an added entry, two members, one with an added entry), B (a
  /// pick from the list) and C (an added entry); a list pick outside the
  /// repeat.
  Future<void> store({InstanceSyncStatus state = InstanceSyncStatus.finalized,
          List<Map<String, dynamic>>? rows}) =>
      db.into(db.dataInstances).insert(DataInstancesCompanion.insert(
            id: 'rec00000001',
            formTemplate: listForm,
            templateVersion: testVersionId(listForm, 1),
            assignment: const Value('a-east'),
            syncState: state,
            isToUpdate: state == InstanceSyncStatus.synced,
            startEntryTime: Value(collectedFrom),
            createdDate: Value(collectedFrom),
            formData: Value({
              '_username': 'invented-user',
              'main': {'workDay': '2026-05-01', 'owner': 'sEast000009'},
              'visits': {
                'rows': rows ??
                    [
                      row('rowA', 1, 'pEast000001', 1, members: [
                        member('memA1', 1, 'rowA', 'pEast000002', 30),
                        member('memA2', 2, 'rowA', null, 5),
                      ]),
                      row('rowB', 2, 'sEast000001', 2),
                      row('rowC', 3, 'pEast000003', 3),
                    ],
              },
            }),
          ));

  Future<DataInstance> stored(String id) =>
      (db.select(db.dataInstances)..where((r) => r.id.equals(id))).getSingle();

  Future<String> placeOf(String uid) async =>
      (await (db.select(db.referenceEntries)..where((r) => r.uid.equals(uid)))
              .getSingle())
          .orgUnitUid;

  test('the record\'s repeats and rows, each by its values', () async {
    await store();
    final repeats = await placement.splitRepeatsOf('rec00000001');
    expect(repeats, hasLength(1));
    expect(repeats.single.path, listRows);
    expect(repeats.single.label, 'Rows');
    expect([for (final r in repeats.single.rows) r.key],
        ['rowA', 'rowB', 'rowC']);
    // The list entry first, by its name; the other values by their label.
    expect([for (final r in repeats.single.rows) r.text], [
      'Name of pEast000001 · Count: 1',
      'Listed One · Count: 2',
      'Name of pEast000003 · Count: 3',
    ]);
    expect([for (final r in repeats.single.rows) r.innerRows], [2, 0, 0]);
  });

  test(
      'a row names a choice by its label, a multiple choice by its labels, '
      'a yes/no in words, as the form shows them, never their codes',
      () async {
    await S.load(const Locale('en'));
    await storeTestOptionSet(
        db, 'os-kind', {'k1': 'Resident', 'k2': 'Visitor'});
    await storeTestOptionSet(
        db, 'os-part', {'pa': 'Part A', 'pb': 'Part B', 'pc': 'Part C'});
    await storeTestForm(db, 'form-choice',
        label: 'Choices',
        sections: [
          testSection('visits'),
          testSection('visits.rows', repeatable: true, label: 'Rows'),
        ],
        fields: [
          testField('knd01', 'kind', 'SelectOne', 'visits.rows', 'Kind',
              optionSet: 'os-kind'),
          testField('prt01', 'parts', 'SelectMulti', 'visits.rows', 'Parts',
              optionSet: 'os-part'),
          testField('prs01', 'present', 'YesNo', 'visits.rows', 'Present'),
        ]);
    await grantForm(db, 'a-east', 'form-choice');
    await db.into(db.dataInstances).insert(DataInstancesCompanion.insert(
          id: 'rec00000002',
          formTemplate: 'form-choice',
          templateVersion: testVersionId('form-choice', 1),
          assignment: const Value('a-east'),
          syncState: InstanceSyncStatus.draft,
          isToUpdate: false,
          formData: const Value({
            'visits': {
              'rows': [
                {
                  '_id': 'rowA',
                  'kind': 'k2',
                  'parts': ['pa', 'pc'],
                  'present': true,
                },
                {'_id': 'rowB', 'kind': 'gone', 'present': false},
              ],
            },
          }),
        ));

    final rows = (await placement.splitRepeatsOf('rec00000002')).single.rows;

    expect([for (final r in rows) r.text], [
      'Kind: Visitor · Parts: Part A, Part C · Present: Yes',
      // A code no option of its set holds shows as it is.
      'Kind: gone · Present: No',
    ]);
  });

  test(
      'rows A and C go to a new record in the other place, nested rows and '
      'added entries with them; metadata is made anew; the rest stays',
      () async {
    await store();
    final newId = await placement.split(
      recordId: 'rec00000001',
      repeatPath: listRows,
      rowKeys: {'rowA', 'rowC'},
      toAssignment: 'a-north',
    );

    final made = await stored(newId);
    expect(newId, hasLength(11));
    expect(made.assignment, 'a-north');
    expect(made.templateVersion, testVersionId(listForm, 1));
    expect(made.syncState, InstanceSyncStatus.draft);
    expect(made.isToUpdate, isFalse);
    final data = made.formData!;
    expect(data['_username'], 'invented-user');
    expect(data['main'], {'workDay': '2026-05-01'},
        reason: 'values outside the repeat copied, but the list pick');
    final rows = (data['visits'] as Map)['rows'] as List;
    expect(rows, hasLength(2));
    final a = rows[0] as Map, c = rows[1] as Map;
    expect([a['entry'], a['count'], c['entry'], c['count']],
        ['pEast000001', 1, 'pEast000003', 3]);
    for (final (i, r) in [a, c].indexed) {
      expect(r['_id'], isA<String>());
      expect((r['_id'] as String).length, 26);
      expect(r['_id'], isNot(anyOf('rowA', 'rowC')));
      expect(r['_index'], i + 1);
      expect(r['_parentId'], newId);
      expect(r['_submissionUid'], newId);
    }
    final members = a['members'] as List;
    expect([for (final m in members) (m as Map)['member']],
        ['pEast000002', null]);
    expect([for (final m in members) (m as Map)['age']], [30, 5]);
    for (final (i, m) in members.indexed) {
      m as Map;
      expect((m['_id'] as String).length, 26);
      expect(m['_id'], isNot(anyOf('memA1', 'memA2')));
      expect(m['_parentId'], a['_id']);
      expect(m['_submissionUid'], newId);
      expect(m['_index'], i + 1);
    }

    final original = await stored('rec00000001');
    expect(original.assignment, 'a-east');
    expect(original.syncState, InstanceSyncStatus.draft,
        reason: 'its data changed, as any edit makes it a draft');
    expect(original.formData!['main'],
        {'workDay': '2026-05-01', 'owner': 'sEast000009'});
    expect(((original.formData!['visits'] as Map)['rows'] as List),
        [row('rowB', 1, 'sEast000001', 2)],
        reason: 'as it was, numbered again from 1');

    for (final uid in ['pEast000001', 'pEast000002', 'pEast000003']) {
      expect(await placeOf(uid), 'ou-north', reason: uid);
    }
    expect(await placeOf('sEast000001'), 'ou-east');
    expect(await placeOf('sEast000009'), 'ou-east');
  });

  test(
      'the new record keeps the original\'s creation and start times: its '
      'rows were collected then, not at the split', () async {
    await store();
    final newId = await placement.split(
      recordId: 'rec00000001',
      repeatPath: listRows,
      rowKeys: {'rowA'},
      toAssignment: 'a-north',
    );
    final made = await stored(newId);
    final original = await stored('rec00000001');
    expect(made.startEntryTime, collectedFrom);
    expect(made.createdDate, collectedFrom);
    expect(original.startEntryTime, collectedFrom);
    expect(original.createdDate, collectedFrom);
    expect(made.lastModifiedDate!.isAfter(collectedFrom), isTrue,
        reason: 'it was changed now');
    expect(made.finishedEntryTime, isNull, reason: 'a draft');
  });

  test(
      'after the split, each upload carries the definitions of its own '
      'place, none of the other', () async {
    await store();
    final newId = await placement.split(
      recordId: 'rec00000001',
      repeatPath: listRows,
      rowKeys: {'rowA', 'rowC'},
      toAssignment: 'a-north',
    );
    final built = await ReferenceUploadPayloadBuilder(db)
        .build([await stored(newId), await stored('rec00000001')]);
    expect(built.failures, isEmpty);
    expect(
        {
          for (final d in built.payloads[newId]!['referenceDefinitions'] as List)
            (d as Map)['uid'],
        },
        {'pEast000001', 'pEast000002', 'pEast000003'});
    expect(
        {
          for (final d in built.payloads['rec00000001']!['referenceDefinitions']
              as List)
            (d as Map)['uid'],
        },
        {'sEast000001', 'sEast000009'},
        reason: 'its own place\'s entries only, none that moved');
  });

  test(
      'an older app\'s place and team keys stay in the original, whose place '
      'they name, and never reach the new record', () async {
    await store();
    final original = await stored('rec00000001');
    await (db.update(db.dataInstances)
          ..where((r) => r.id.equals('rec00000001')))
        .write(DataInstancesCompanion(
            formData: Value({...original.formData!, ...legacyPlaceKeys})));

    final newId = await placement.split(
      recordId: 'rec00000001',
      repeatPath: listRows,
      rowKeys: {'rowA'},
      toAssignment: 'a-north',
    );

    final made = (await stored(newId)).formData!;
    for (final key in legacyPlaceKeys.keys) {
      expect(made.containsKey(key), isFalse, reason: key);
    }
    expect(made['_username'], 'invented-user');
    final kept = (await stored('rec00000001')).formData!;
    for (final MapEntry(:key, :value) in legacyPlaceKeys.entries) {
      expect(kept[key], value, reason: key);
    }
  });

  test(
      'the rows the original keeps are numbered again from 1, in their '
      'order; their ids, values and nested rows stay', () async {
    await store(rows: [
      row('rowA', 1, 'pEast000001', 1, members: [
        member('memA1', 1, 'rowA', 'pEast000002', 30),
        member('memA2', 2, 'rowA', null, 5),
      ]),
      row('rowB', 2, 'pEast000003', 2),
      row('rowC', 3, 'sEast000001', 3),
    ]);
    await placement.split(
      recordId: 'rec00000001',
      repeatPath: listRows,
      rowKeys: {'rowB'},
      toAssignment: 'a-north',
    );
    final rows = ((await stored('rec00000001')).formData!['visits']
        as Map)['rows'] as List;
    expect([for (final r in rows) (r as Map)['_id']], ['rowA', 'rowC']);
    expect([for (final r in rows) (r as Map)['_index']], [1, 2]);
    expect(rows.first, {
      ...row('rowA', 1, 'pEast000001', 1, members: [
        member('memA1', 1, 'rowA', 'pEast000002', 30),
        member('memA2', 2, 'rowA', null, 5),
      ]),
    });
    expect(rows.last, row('rowC', 2, 'sEast000001', 3));
  });

  test(
      'rows split to a place whose list holds an added entry\'s name: from the '
      'list, the new record points at it, nested rows too, and the added '
      'entry is gone; the original keeps its own', () async {
    await storeEntry(db, 'sNorth00001', 'ou-north',
        name: 'Name of pEast000002');
    await store();
    final plan = await placement.planSplit(
      recordId: 'rec00000001',
      repeatPath: listRows,
      rowKeys: {'rowA'},
      toAssignment: 'a-north',
    );
    expect([for (final m in plan.listMatches) (m.added.uid, m.listed.uid)],
        [('pEast000002', 'sNorth00001')]);

    final newId = await placement.split(
      recordId: 'rec00000001',
      repeatPath: listRows,
      rowKeys: {'rowA'},
      toAssignment: 'a-north',
      fromList: {'pEast000002'},
    );
    final made = (await stored(newId)).formData!;
    final a = ((made['visits'] as Map)['rows'] as List).single as Map;
    expect(a['entry'], 'pEast000001', reason: 'kept new: no match');
    expect([for (final m in a['members'] as List) (m as Map)['member']],
        ['sNorth00001', null]);
    expect(await placeOf('pEast000001'), 'ou-north');
    expect(
        await (db.select(db.referenceEntries)
              ..where((e) => e.uid.equals('pEast000002')))
            .getSingleOrNull(),
        isNull);
  });

  test(
      'what a split copies outside the rows is decided by type: every value '
      'type of the form engine is classified, copied or left empty', () {
    const copied = {
      ValueType.Date,
      ValueType.DateTime,
      ValueType.Time,
      ValueType.SelectOne,
      ValueType.SelectMulti,
      ValueType.Boolean,
      ValueType.TrueOnly,
      ValueType.YesNo,
    };
    const leftEmpty = {
      ValueType.Progress,
      ValueType.Section,
      ValueType.RepeatableSection,
      ValueType.Attribute,
      ValueType.Text,
      ValueType.LongText,
      ValueType.Letter,
      ValueType.PhoneNumber,
      ValueType.Email,
      ValueType.Number,
      ValueType.UnitInterval,
      ValueType.Percentage,
      ValueType.Integer,
      ValueType.IntegerPositive,
      ValueType.IntegerNegative,
      ValueType.IntegerZeroOrPositive,
      ValueType.TrackerAssociate,
      ValueType.Username,
      ValueType.Coordinate,
      ValueType.OrganisationUnit,
      ValueType.Team,
      ValueType.Reference,
      ValueType.Age,
      ValueType.FullName,
      ValueType.URL,
      ValueType.FileResource,
      ValueType.Image,
      ValueType.GeoJson,
      ValueType.Calculated,
      ValueType.ScannedCode,
      ValueType.Unknown,
    };
    // A new type fails here until it is classified.
    expect({...copied, ...leftEmpty}, ValueType.values.toSet());
    for (final type in ValueType.values) {
      expect(RecordPlacement.splitCopies(type), copied.contains(type),
          reason: type.name);
    }
  });

  test(
      'a split\'s new record takes the occasion (dates, times, choices, yes '
      'or no) and leaves each part\'s counts and identifiers empty; the plan '
      'names those left empty', () async {
    await storeTestOptionSet(db, 'shifts', {'am': 'Morning', 'pm': 'Evening'});
    await storeTestForm(db, 'form-kinds',
        sections: [
          testSection('main'),
          testSection('main.rows', repeatable: true, label: 'Rows'),
          testSection('main.others', repeatable: true, label: 'Others'),
        ],
        fields: [
          testField('f01', 'day', 'Date', 'main', 'Day'),
          testField('f02', 'at', 'Time', 'main', 'At'),
          testField('f03', 'shift', 'SelectOne', 'main', 'Shift',
              optionSet: 'shifts'),
          testField('f04', 'done', 'YesNo', 'main', 'Done'),
          testField('f05', 'checked', 'Boolean', 'main', 'Checked'),
          testField('f06', 'total', 'IntegerZeroOrPositive', 'main', 'Total'),
          testField('f07', 'voucher', 'Text', 'main', 'Voucher'),
          testField('f08', 'where', 'Coordinate', 'main', 'Where'),
          testField('f09', 'team', 'Team', 'main', 'Team'),
          testField('f10', 'unit', 'OrganisationUnit', 'main', 'Unit'),
          testField('f11', 'note', 'LongText', 'main', 'Note'),
          testField('f12', 'qty', 'Integer', 'main.rows', 'Quantity'),
          testField('f13', 'other', 'Text', 'main.others', 'Other'),
        ]);
    await grantForm(db, 'a-east', 'form-kinds');
    await grantForm(db, 'a-north', 'form-kinds');
    final occasion = {
      'day': '2026-05-01',
      'at': '08:30',
      'shift': 'am',
      'done': 'yes',
      'checked': true,
    };
    await db.into(db.dataInstances).insert(DataInstancesCompanion.insert(
          id: 'rec00000002',
          formTemplate: 'form-kinds',
          templateVersion: testVersionId('form-kinds', 1),
          assignment: const Value('a-east'),
          syncState: InstanceSyncStatus.draft,
          isToUpdate: false,
          formData: Value({
            '_username': 'invented-user',
            '_serialNumber': 'SN-17',
            'main': {
              ...occasion,
              'total': 12,
              'voucher': 'V-0042',
              'where': '15.3,44.2',
              'team': 'team-7',
              'unit': 'ou-east',
              'note': '',
              'rows': [
                {'_id': 'r1', '_index': 1, 'qty': 5},
                {'_id': 'r2', '_index': 2, 'qty': 7},
              ],
              'others': [
                {'_id': 'o1', '_index': 1, 'other': 'stays'},
              ],
            },
          }),
        ));
    final plan = await placement.planSplit(
      recordId: 'rec00000002',
      repeatPath: 'main.rows',
      rowKeys: {'r2'},
      toAssignment: 'a-north',
    );
    expect(plan.leftEmpty,
        ['Total', 'Voucher', 'Where', 'Team', 'Unit'],
        reason: 'the values it held, left empty, in the form\'s order; an '
            'empty note is no loss');

    final newId = await placement.split(
      recordId: 'rec00000002',
      repeatPath: 'main.rows',
      rowKeys: {'r2'},
      toAssignment: 'a-north',
    );
    final made = (await stored(newId)).formData!;
    final main = made['main'] as Map;
    expect({
      for (final key in occasion.keys) key: main[key],
    }, occasion);
    for (final key in ['total', 'voucher', 'where', 'team', 'unit', 'note']) {
      expect(main.containsKey(key), isFalse, reason: key);
    }
    expect([for (final r in main['rows'] as List) (r as Map)['qty']], [7]);
    expect(main['others'], isEmpty, reason: 'other repeats stay behind');
    expect(made['_username'], 'invented-user');
    expect(made.containsKey('_serialNumber'), isFalse,
        reason: 'the original\'s identifier');
    final original = (await stored('rec00000002')).formData!;
    expect((original['main'] as Map)['voucher'], 'V-0042');
    expect(original['_serialNumber'], 'SN-17');
  });

  test('a row with a pick from the place\'s list blocks, named', () async {
    await store();
    final plan = await placement.planSplit(
      recordId: 'rec00000001',
      repeatPath: listRows,
      rowKeys: {'rowB'},
      toAssignment: 'a-north',
    );
    expect(plan.blocks.single.kind, PlacementBlockKind.placeListEntries);
    expect(plan.blocks.single.names, ['Listed One']);
    await expectLater(
        placement.split(
            recordId: 'rec00000001',
            repeatPath: listRows,
            rowKeys: {'rowB'},
            toAssignment: 'a-north'),
        throwsA(isA<PlacementBlocked>()));
    expect(await db.select(db.dataInstances).get(), hasLength(1),
        reason: 'no record made');
  });

  test(
      'a row whose entry added on this phone a send carried blocks, named, '
      'as a pick from the place\'s list does', () async {
    await store();
    await dateDefinitionSent(db, 'pEast000003');
    final plan = await placement.planSplit(
      recordId: 'rec00000001',
      repeatPath: listRows,
      rowKeys: {'rowC'},
      toAssignment: 'a-north',
    );
    expect(plan.movingEntries, isEmpty);
    expect(plan.blocks.single.kind, PlacementBlockKind.placeListEntries);
    expect(plan.blocks.single.names, ['Name of pEast000003']);
    await expectLater(
        placement.split(
            recordId: 'rec00000001',
            repeatPath: listRows,
            rowKeys: {'rowC'},
            toAssignment: 'a-north'),
        throwsA(isA<PlacementBlocked>()));
    expect(await db.select(db.dataInstances).get(), hasLength(1),
        reason: 'no record made');
    expect(await placeOf('pEast000003'), 'ou-east');
  });

  test(
      'an added entry that a row staying behind uses too blocks; the block '
      'offers to take those rows along, or to remove it from one', () async {
    await S.load(const Locale('en'));
    await store(rows: [
      row('rowA', 1, 'pEast000001', 1),
      row('rowB', 2, 'sEast000001', 2, members: [
        member('memB1', 1, 'rowB', 'pEast000001', 40),
      ]),
    ]);
    final plan = await placement.planSplit(
      recordId: 'rec00000001',
      repeatPath: listRows,
      rowKeys: {'rowA'},
      toAssignment: 'a-north',
    );
    expect(plan.blocks.single.kind, PlacementBlockKind.sharedEntries);
    expect(plan.blocks.single.names, ['Name of pEast000001']);
    final text = placementBlockText(plan.blocks.single);
    expect(text, contains('a row staying in this record'));
    expect(text, contains('take the rows that use it along'));
    expect(text, contains('remove it from one of them'));
  });

  test(
      'an added entry another record uses blocks a split as it blocks a '
      'move: taking rows along cannot help, so the block does not offer it',
      () async {
    await S.load(const Locale('en'));
    await store(rows: [
      row('rowA', 1, 'pEast000001', 1),
      row('rowB', 2, 'sEast000001', 2),
    ]);
    await db.into(db.dataInstances).insert(DataInstancesCompanion.insert(
          id: 'rec00000002',
          formTemplate: listForm,
          templateVersion: testVersionId(listForm, 1),
          assignment: const Value('a-east'),
          syncState: InstanceSyncStatus.draft,
          isToUpdate: false,
          formData: const Value({
            'visits': {
              'rows': [
                {'_id': 'other1', 'entry': 'pEast000001', 'count': 1},
              ],
            },
          }),
        ));
    final plan = await placement.planSplit(
      recordId: 'rec00000001',
      repeatPath: listRows,
      rowKeys: {'rowA'},
      toAssignment: 'a-north',
    );
    expect(plan.blocks.single.kind, PlacementBlockKind.sharedEntries);
    final text = placementBlockText(plan.blocks.single);
    expect(text, contains('another record uses too'));
    expect(text, isNot(contains('along')));
  });

  test(
      'the rows that can go to another place, before one is chosen: those '
      'holding no pick from the place\'s list, no entry whose definition a '
      'send carried and none missing from the phone; with the place, also '
      'those whose entries are there', () async {
    await store();
    Future<Set<String>> movable({String? to}) =>
        placement.rowsWithoutListPicks(
            recordId: 'rec00000001', repeatPath: listRows, toAssignment: to);
    expect(await movable(), {'rowA', 'rowC'},
        reason: 'rowB holds a pick from East\'s list');
    expect(await movable(to: 'a-north'), {'rowA', 'rowC'});

    await dateDefinitionSent(db, 'pEast000003');
    expect(await movable(), {'rowA'},
        reason: 'a send carried the definition rowC uses');
    // An entry of the place chosen goes nowhere: it holds no row back.
    await (db.update(db.referenceEntries)
          ..where((e) => e.uid.equals('pEast000003')))
        .write(const ReferenceEntriesCompanion(orgUnitUid: Value('ou-north')));
    expect(await movable(), {'rowA'});
    expect(await movable(to: 'a-north'), {'rowA', 'rowC'});
  });

  test('some rows, never none nor all', () async {
    await store();
    for (final keys in [<String>{}, {'rowA', 'rowB', 'rowC'}, {'nothing'}]) {
      final plan = await placement.planSplit(
        recordId: 'rec00000001',
        repeatPath: listRows,
        rowKeys: keys,
        toAssignment: 'a-north',
      );
      expect(plan.blocks.single.kind, PlacementBlockKind.rowsChoice,
          reason: '$keys');
    }
  });

  test('a record the server holds cannot be split', () async {
    await store(state: InstanceSyncStatus.synced);
    final plan = await placement.planSplit(
      recordId: 'rec00000001',
      repeatPath: listRows,
      rowKeys: {'rowA'},
      toAssignment: 'a-north',
    );
    expect(plan.blocks.single.kind, PlacementBlockKind.notAllowed);
    expect(await placement.splitRepeatsOf('rec00000001'), isEmpty);
  });

  group('a record of two repeats', () {
    /// Two rows of Rows and [notes] notes, the status done, a day and a
    /// remark outside both.
    Future<void> storeTwo({int notes = 3}) async {
      await storeTwoRepeatsForm(db);
      for (final assignment in ['a-east', 'a-north']) {
        await grantForm(db, assignment, twoRepeatsForm);
      }
      await db.into(db.dataInstances).insert(DataInstancesCompanion.insert(
            id: 'rec00000002',
            formTemplate: twoRepeatsForm,
            templateVersion: testVersionId(twoRepeatsForm, 1),
            assignment: const Value('a-east'),
            syncState: InstanceSyncStatus.finalized,
            isToUpdate: false,
            formData: Value({
              'main': {
                'workDay': '2026-05-01',
                'status': 'DONE',
                'remark': 'Seen twice',
              },
              'visit': {
                'rows': [
                  for (var i = 1; i <= 2; i++)
                    {'_id': 'r$i', '_index': i, 'count': i},
                ],
                'notes': [
                  for (var i = 1; i <= notes; i++)
                    {'_id': 'n$i', '_index': i, 'note': 'Note $i'},
                ],
              },
            }),
          ));
    }

    test(
        'every row of one repeat may go while the other keeps its rows: a '
        'new record holds them, the original keeps the other\'s', () async {
      await storeTwo();
      final plan = await placement.planSplit(
        recordId: 'rec00000002',
        repeatPath: twoRows,
        rowKeys: {'r1', 'r2'},
        toAssignment: 'a-north',
      );
      expect(plan.allowed, isTrue, reason: '${plan.blocks}');

      final newId = await placement.split(
        recordId: 'rec00000002',
        repeatPath: twoRows,
        rowKeys: {'r1', 'r2'},
        toAssignment: 'a-north',
      );
      final made = await stored(newId);
      final kept = await stored('rec00000002');
      expect(made.assignment, 'a-north');
      expect(made.syncState, InstanceSyncStatus.draft);
      final madeVisit = made.formData!['visit'] as Map;
      expect([for (final r in madeVisit['rows'] as List) (r as Map)['count']],
          [1, 2]);
      expect(madeVisit['notes'], isEmpty, reason: 'the notes stay');
      // The copied values: the day, an occasion, by its type; the status
      // the rows are shown by, whatever its type; the remark, a text,
      // left empty and named.
      final main = made.formData!['main'] as Map;
      expect(main['workDay'], '2026-05-01');
      expect(main['status'], 'DONE');
      expect(main.containsKey('remark'), isFalse);
      expect(plan.leftEmpty, ['Remark']);

      expect(kept.assignment, 'a-east');
      expect(kept.syncState, InstanceSyncStatus.draft);
      final keptVisit = kept.formData!['visit'] as Map;
      expect(keptVisit['rows'], isEmpty);
      expect([for (final n in keptVisit['notes'] as List) (n as Map)['_id']],
          ['n1', 'n2', 'n3']);
      expect((kept.formData!['main'] as Map)['remark'], 'Seen twice');
    });

    test(
        'every row of the only repeat that holds rows is still the whole '
        'record: a split of them all, or of none, is refused', () async {
      await storeTwo(notes: 0);
      for (final keys in [
        {'r1', 'r2'},
        <String>{},
      ]) {
        final plan = await placement.planSplit(
          recordId: 'rec00000002',
          repeatPath: twoRows,
          rowKeys: keys,
          toAssignment: 'a-north',
        );
        expect(plan.blocks.single.kind, PlacementBlockKind.rowsChoice,
            reason: '$keys');
      }
    });
  });
}
