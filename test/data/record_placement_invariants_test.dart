import 'dart:convert';
import 'dart:math';

import 'package:datarunmobile/core/data_instance/repeat_metadata_normalizer.dart';
import 'package:datarunmobile/core/auth/session_operation_tracker.dart';
import 'package:datarunmobile/data/record_placement.dart';
import 'package:datarunmobile/data/reference_entry_repository.dart';
import 'package:datarunmobile/database/app_database.dart';
import 'package:datarunmobile/database/extensions/form_template_version.extension.dart';
import 'package:datarunmobile/database/shared/submission_status.dart';
import 'package:datarunmobile/features/data_instance/application/reference_upload_payload_builder.dart';
import 'package:datarunmobile/features/data_instance/application/reference_value_extractor.dart';
import 'package:datarunmobile/features/data_instance/application/submission_table_service.dart';
import 'package:datarunmobile/features/data_instance/application/submission_upload_service.dart';
import 'package:drift/drift.dart' show BooleanExpressionOperators, Value;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/placement_forms.dart';
import '../support/records_harness.dart';

/// What a move or a split of a record never breaks, over random records of
/// every form shape: a list form with a repeat and a nested repeat, a form
/// without a list field, a form without a repeat. Every place, name and
/// value is invented.
void main() {
  const scenarios = 160;

  for (var seed = 0; seed < scenarios; seed++) {
    // Every fourth run is a practice session's database: the same code on
    // another file.
    final user = seed % 4 == 3 ? 'field-user__practice' : 'field-user';
    test('scenario $seed ($user)', () => _scenario(seed, user));
  }

  test('the scenarios reach every outcome, on every form shape', () {
    // ignore: avoid_print
    print('placement outcomes: $_outcomes');
    for (final outcome in [
      'move to another place',
      'move in the same place',
      'move blocked',
      'split to another place',
      'split blocked',
      'form $listForm',
      'form $stockForm',
      'form $singleForm',
    ]) {
      expect(_outcomes[outcome] ?? 0, greaterThanOrEqualTo(5), reason: outcome);
    }
    // A record whose form version is gone is record_move_test's.
    for (final kind in PlacementBlockKind.values
        .where((kind) => kind != PlacementBlockKind.unreadable)) {
      expect(_outcomes['blocked: ${kind.name}'] ?? 0, greaterThan(0),
          reason: kind.name);
    }
  });

  test('the records table and the summary hear every move and split',
      () async {
    final db = AppDatabase(executor: NativeDatabase.memory(), userId: 'u');
    addTearDown(db.close);
    await _storePlaces(db);
    await _insert(db, 'rec00000001', 'a-a', listForm, {
      'visits': {
        'rows': [
          {'entry': 'pA000000001', 'count': 1},
          {'entry': 'pA000000002', 'count': 2},
        ],
      },
    });
    final service = SubmissionTableService(
      database: db,
      uploadService: SubmissionUploadService(
        database: db,
        apiClient: UnusedHttpClient(),
        operationTracker: SessionOperationTracker(),
      ),
    );
    var heard = 0;
    final listening = service.watchRecordChanges().listen((_) => heard++);
    addTearDown(listening.cancel);
    final placement = RecordPlacement(db);

    await placement.move(recordId: 'rec00000001', toAssignment: 'a-a2');
    await pumpEventQueue();
    expect(heard, 1);
    final row = (await placement.splitRepeatsOf('rec00000001'))
        .single
        .rows
        .first;
    await placement.split(
      recordId: 'rec00000001',
      repeatPath: listRows,
      rowKeys: {row.key},
      toAssignment: 'a-b',
    );
    await pumpEventQueue();
    expect(heard, 2, reason: 'one transaction, one refresh');
  });
}

const _forms = [listForm, stockForm, singleForm];

/// How often each outcome came up over the scenarios.
final _outcomes = <String, int>{};

void _count(String outcome) =>
    _outcomes.update(outcome, (n) => n + 1, ifAbsent: () => 1);

void _countBlocks(PlacementPlan plan) {
  for (final block in plan.blocks) {
    _count('blocked: ${block.kind.name}');
  }
}

/// Places A (two assignments: teams 1 and 2) and B, both granted every
/// form; V granted view only. A's list from the server, and entries added
/// on this phone in A.
Future<void> _storePlaces(AppDatabase db) async {
  await storeListForm(db);
  await storeStockForm(db);
  await storeSingleForm(db);
  for (final (assignment, place, team, add) in [
    ('a-a', 'ou-a', 'team-1', true),
    ('a-a2', 'ou-a', 'team-2', true),
    ('a-b', 'ou-b', 'team-1', true),
    ('a-v', 'ou-v', 'team-1', false),
  ]) {
    await storeTestAssignment(db,
        assignment: assignment, orgUnit: place, team: team);
    for (final form in _forms) {
      await grantForm(db, assignment, form, add: add);
    }
  }
  for (var i = 1; i <= 4; i++) {
    await storeEntry(db, 'sA00000000$i', 'ou-a');
    await storeEntry(db, 'pA00000000$i', 'ou-a', addedOnPhone: true);
  }
}

Future<void> _insert(AppDatabase db, String id, String assignment,
    String form, Map<String, dynamic> data,
    {InstanceSyncStatus state = InstanceSyncStatus.draft}) {
  final sent = state == InstanceSyncStatus.synced;
  // Only a send writes these states, and it dates the record first.
  final leftThePhone = state != InstanceSyncStatus.draft &&
      state != InstanceSyncStatus.finalized;
  return db.into(db.dataInstances).insert(DataInstancesCompanion.insert(
        id: id,
        formTemplate: form,
        templateVersion: testVersionId(form, 1),
        assignment: Value(assignment),
        syncState: state,
        isToUpdate: sent,
        lastSyncDate: Value(leftThePhone ? DateTime.utc(2026, 5, 2) : null),
        formData: Value(
            RepeatMetadataNormalizer.normalizeFormData(data, submissionUid: id)),
      ));
}

/// A record of [form] using entries drawn from [pool], none twice in one
/// field: zero to four rows, each with zero to three nested rows.
Map<String, dynamic> _randomData(Random random, String form, List<String> pool) {
  final left = [...pool]..shuffle(random);
  String? pick() => left.isEmpty || random.nextInt(4) == 0
      ? null
      : left.removeLast();
  switch (form) {
    case listForm:
      return {
        'main': {'workDay': '2026-05-0${1 + random.nextInt(9)}', 'owner': pick()},
        'visits': {
          'rows': [
            for (var r = random.nextInt(5); r > 0; r--)
              {
                'entry': pick(),
                'count': random.nextInt(9),
                'members': [
                  for (var m = random.nextInt(4); m > 0; m--)
                    {'member': pick(), 'age': random.nextInt(90)},
                ],
              },
          ],
        },
      };
    case stockForm:
      return {
        'invoice': {
          'voucher': 'V${random.nextInt(999)}',
          'lines': [
            for (var r = 1 + random.nextInt(4); r > 0; r--)
              {'item': 'Item ${random.nextInt(50)}', 'quantity': 1 + r},
          ],
        },
      };
    default:
      return {
        'main': {'entry': pick(), 'note': 'Note ${random.nextInt(99)}'},
      };
  }
}

typedef _Snapshot = ({
  Map<String, DataInstance> records,
  Map<String, ReferenceEntry> entries,
});

Future<_Snapshot> _snapshot(AppDatabase db) async => (
      records: {
        for (final r in await db.select(db.dataInstances).get()) r.id: r,
      },
      entries: {
        for (final e in await db.select(db.referenceEntries).get()) e.uid: e,
      },
    );

Future<void> _scenario(int seed, String user) async {
  final random = Random(seed);
  final db = AppDatabase(executor: NativeDatabase.memory(), userId: user);
  addTearDown(db.close);
  final placement = RecordPlacement(db);
  await _storePlaces(db);

  final pool = [
    for (var i = 1; i <= 4; i++) ...['sA00000000$i', 'pA00000000$i'],
    if (random.nextInt(5) == 0) 'gone0000001',
  ];
  const states = [
    InstanceSyncStatus.draft,
    InstanceSyncStatus.finalized,
    InstanceSyncStatus.syncFailed,
    InstanceSyncStatus.synced,
    InstanceSyncStatus.uploading,
    InstanceSyncStatus.refused,
  ];
  final count = 1 + random.nextInt(4);
  for (var i = 0; i < count; i++) {
    final form = _forms[random.nextInt(_forms.length)];
    await _insert(db, 'rec0000000$i', random.nextBool() ? 'a-a' : 'a-a2', form,
        _randomData(random, form, pool),
        state: i == 0
            ? states[random.nextInt(2)]
            : states[random.nextInt(states.length)]);
  }

  await _listSyncKeeps(db);
  await _expectEntriesInTheirRecordsPlace(db, placement);
  final before = await _snapshot(db);

  final recordId = 'rec0000000${random.nextInt(count)}';
  final record = before.records[recordId]!;
  _count('form ${record.formTemplate}');
  final target = ['a-b', 'a-b', 'a-a2', 'a-a', 'a-v'][random.nextInt(5)];
  final repeats = await placement.splitRepeatsOf(recordId);
  final splitting = repeats.isNotEmpty && random.nextBool();

  if (!splitting) {
    final plan =
        await placement.planMove(recordId: recordId, toAssignment: target);
    _count(!plan.allowed
        ? 'move blocked'
        : plan.placeChanges
            ? 'move to another place'
            : 'move in the same place');
    _countBlocks(plan);
    if (!plan.allowed) {
      await expectLater(
          placement.move(recordId: recordId, toAssignment: target),
          throwsA(isA<PlacementBlocked>()));
      _expectUnchanged(before, await _snapshot(db));
    } else {
      await placement.move(recordId: recordId, toAssignment: target);
      final after = await _snapshot(db);
      expect(after.records.keys, before.records.keys);
      for (final id in before.records.keys) {
        final was = before.records[id]!, now = after.records[id]!;
        expect(jsonEncode(now.formData), jsonEncode(was.formData),
            reason: 'no row or value lost or changed');
        expect(now.syncState, was.syncState);
        expect(now.assignment, id == recordId ? target : was.assignment);
      }
      _expectOnlyMovingEntriesMoved(before, after, plan);
    }
  } else {
    final repeat = repeats[random.nextInt(repeats.length)];
    final keys = {
      for (final row in repeat.rows)
        if (random.nextInt(3) == 0) row.key,
    };
    final plan = await placement.planSplit(
        recordId: recordId,
        repeatPath: repeat.path,
        rowKeys: keys,
        toAssignment: target);
    _count(!plan.allowed
        ? 'split blocked'
        : plan.placeChanges
            ? 'split to another place'
            : 'split in the same place');
    _countBlocks(plan);
    if (!plan.allowed) {
      await expectLater(
          placement.split(
              recordId: recordId,
              repeatPath: repeat.path,
              rowKeys: keys,
              toAssignment: target),
          throwsA(isA<PlacementBlocked>()));
      _expectUnchanged(before, await _snapshot(db));
    } else {
      final newId = await placement.split(
          recordId: recordId,
          repeatPath: repeat.path,
          rowKeys: keys,
          toAssignment: target);
      final after = await _snapshot(db);
      expect(after.records.keys.toSet(), {...before.records.keys, newId});
      for (final id in before.records.keys.where((id) => id != recordId)) {
        expect(jsonEncode(after.records[id]!.formData),
            jsonEncode(before.records[id]!.formData));
      }
      _expectRowsKept(
        was: record.formData!,
        original: after.records[recordId]!.formData!,
        made: after.records[newId]!.formData!,
        path: repeat.path,
        keys: keys,
      );
      _expectMetadataConsistent(after.records[newId]!);
      expect(after.records[newId]!.assignment, target);
      expect(after.records[newId]!.syncState, InstanceSyncStatus.draft);
      _expectOnlyMovingEntriesMoved(before, after, plan);
    }
  }

  await _expectEntriesInTheirRecordsPlace(db, placement);
  await _expectUploadDefinesItsPlace(db, placement);
  await _listSyncKeeps(db);
  await _expectEntriesInTheirRecordsPlace(db, placement);
}

void _expectUnchanged(_Snapshot before, _Snapshot after) {
  expect(after.records.keys, before.records.keys);
  for (final id in before.records.keys) {
    expect(jsonEncode(after.records[id]!.formData),
        jsonEncode(before.records[id]!.formData));
    expect(after.records[id]!.assignment, before.records[id]!.assignment);
    expect(after.records[id]!.syncState, before.records[id]!.syncState);
  }
  expect(after.entries, before.entries, reason: 'nothing written');
}

/// The entries keep their count, names and markers; only those the plan
/// moves change place, to the new one.
void _expectOnlyMovingEntriesMoved(
    _Snapshot before, _Snapshot after, PlacementPlan plan) {
  expect(after.entries.keys.toSet(), before.entries.keys.toSet(),
      reason: 'no entry made or lost');
  for (final MapEntry(key: uid, value: was) in before.entries.entries) {
    final now = after.entries[uid]!;
    expect(now.displayName, was.displayName);
    expect(now.addedOnPhone, was.addedOnPhone);
    expect(now.orgUnitUid,
        plan.movingEntries.contains(uid) && plan.placeChanges
            ? plan.toOrgUnit
            : was.orgUnitUid,
        reason: uid);
  }
}

/// No row or value lost: the original keeps the rows not taken, as they
/// were but numbered again from 1; the new record holds the taken ones,
/// in order, their values as they were.
void _expectRowsKept({
  required Map<String, dynamic> was,
  required Map<String, dynamic> original,
  required Map<String, dynamic> made,
  required String path,
  required Set<String> keys,
}) {
  List<dynamic> rowsAt(Map<String, dynamic> data) {
    Object? value = data;
    for (final name in path.split('.')) {
      value = (value as Map)[name];
    }
    return value as List;
  }

  final rows = rowsAt(was);
  bool taken(int i) => keys.contains(
      RepeatMetadataNormalizer.readRepeatRowId(rows[i] as Map<dynamic, dynamic>) ??
      '#$i');
  // The kept rows as they were, numbered again from 1.
  final kept = [
    for (var i = 0; i < rows.length; i++)
      if (!taken(i)) rows[i] as Map<dynamic, dynamic>,
  ];
  expect(jsonEncode(rowsAt(original)), jsonEncode([
    for (final (position, row) in kept.indexed)
      {
        for (final MapEntry(:key, :value) in row.entries) '$key': value,
        if (row.containsKey('_index')) '_index': position + 1,
      },
  ]));
  expect(jsonEncode(_withoutMetadata(rowsAt(made))),
      jsonEncode(_withoutMetadata(
          [for (var i = 0; i < rows.length; i++) if (taken(i)) rows[i]])));
}

Object? _withoutMetadata(Object? value) => switch (value) {
      List() => [for (final item in value) _withoutMetadata(item)],
      Map() => {
          for (final MapEntry(:key, :value) in value.entries)
            if (!'$key'.startsWith('_')) '$key': _withoutMetadata(value),
        },
      _ => value,
    };

/// Every row of the new record names it, its parent row and its place
/// among its siblings, with a new id.
void _expectMetadataConsistent(DataInstance record) {
  final ids = <String>{};
  void walk(Object? value, String parent) {
    if (value is Map) {
      for (final child in value.values) {
        walk(child, parent);
      }
    } else if (value is List) {
      var index = 0;
      for (final row in value.whereType<Map<dynamic, dynamic>>()) {
        index++;
        final id = row['_id'] as String;
        expect(id.length, 26);
        expect(ids.add(id), isTrue, reason: 'ids are unique');
        expect(row['_index'], index);
        expect(row['_parentId'], parent);
        expect(row['_submissionUid'], record.id);
        for (final MapEntry(:key, value: child) in row.entries) {
          if (!'$key'.startsWith('_')) walk(child, id);
        }
      }
    }
  }

  walk(record.formData, record.id);
}

/// No entry orphaned or misplaced: every list value of a record not yet
/// sent that is an entry added on this phone is on the phone, in the
/// record's own place.
Future<void> _expectEntriesInTheirRecordsPlace(
    AppDatabase db, RecordPlacement placement) async {
  final entries = {
    for (final e in await db.select(db.referenceEntries).get()) e.uid: e,
  };
  for (final record in await db.select(db.dataInstances).get()) {
    if (record.syncState == InstanceSyncStatus.synced) continue;
    final version = await (db.select(db.formTemplateVersions)
          ..where((v) => v.id.equals(record.templateVersion)))
        .getSingle();
    final place = await placement.orgUnitOf(record.assignment);
    for (final o in const ReferenceValueExtractor()
        .extract(template: version.toTemplateModel(), formData: record.formData)) {
      final entry = entries[o.uid];
      if (o.uid.startsWith('pA')) {
        expect(entry, isNotNull, reason: '${o.uid} orphaned');
        expect(entry!.orgUnitUid, place,
            reason: '${o.uid} of ${record.id} out of its place');
      }
    }
  }
}

/// The upload of each record ready to send defines every entry added on
/// this phone that it uses, all in its own place.
Future<void> _expectUploadDefinesItsPlace(
    AppDatabase db, RecordPlacement placement) async {
  final records = await db.select(db.dataInstances).get();
  final built = await ReferenceUploadPayloadBuilder(db).build(records);
  final entries = {
    for (final e in await db.select(db.referenceEntries).get()) e.uid: e,
  };
  for (final record in records) {
    final payload = built.payloads[record.id];
    if (payload == null) continue;
    final place = await placement.orgUnitOf(record.assignment);
    final defined = {
      for (final d in (payload['referenceDefinitions'] as List?) ?? const [])
        (d as Map)['uid'] as String,
    };
    for (final uid in defined) {
      expect(entries[uid]!.orgUnitUid, place,
          reason: 'a definition of another place');
    }
    final version = await (db.select(db.formTemplateVersions)
          ..where((v) => v.id.equals(record.templateVersion)))
        .getSingle();
    for (final o in const ReferenceValueExtractor()
        .extract(template: version.toTemplateModel(), formData: record.formData)) {
      if (entries[o.uid]?.addedOnPhone == true &&
          record.syncState != InstanceSyncStatus.synced) {
        expect(defined, contains(o.uid),
            reason: 'an added entry of ${record.id} without its definition');
      }
    }
  }
}

/// A list sync of every place, the server listing only its own entries:
/// it keeps every entry a record not yet sent uses, and drops nothing the
/// records use.
Future<void> _listSyncKeeps(AppDatabase db) async {
  final repository = ReferenceEntryRepository(db);
  final usedBefore = await repository.findUidsUsedByUnsentRecords();
  final onPhoneBefore = {
    for (final e in await db.select(db.referenceEntries).get()) e.uid,
  };
  const places = {'ou-a', 'ou-b', 'ou-v'};
  final droppable = await repository.findUidsByScope(places);
  for (final uids in droppable.values) {
    uids.removeAll(usedBefore);
  }
  for (final place in places) {
    final server = [
      for (final e in await (db.select(db.referenceEntries)
            ..where((e) => e.orgUnitUid.equals(place) & e.addedOnPhone.isNull()))
          .get())
        e,
    ];
    await repository.replaceScope(
        orgUnitUid: place, entries: server, droppable: droppable[place]!);
  }
  final onPhone = {
    for (final e in await db.select(db.referenceEntries).get()) e.uid,
  };
  expect(onPhone, containsAll(usedBefore.intersection(onPhoneBefore)),
      reason: 'the keep rule');
}
