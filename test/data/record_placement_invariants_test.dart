import 'dart:convert';
import 'dart:math';

import 'package:datarunmobile/core/auth/session_operation_tracker.dart';
import 'package:datarunmobile/core/data_instance/repeat_metadata_normalizer.dart';
import 'package:datarunmobile/core/exception/failure_snapshot.dart';
import 'package:datarunmobile/core/sync/sync_summary_model.dart';
import 'package:datarunmobile/data/record_placement.dart';
import 'package:datarunmobile/data/reference_entry_repository.dart';
import 'package:datarunmobile/database/app_database.dart';
import 'package:datarunmobile/database/extensions/form_template_version.extension.dart';
import 'package:datarunmobile/database/shared/submission_status.dart';
import 'package:datarunmobile/features/data_instance/application/reference_upload_payload_builder.dart';
import 'package:datarunmobile/features/data_instance/application/reference_value_extractor.dart';
import 'package:datarunmobile/features/data_instance/application/submission_table_service.dart';
import 'package:datarunmobile/features/data_instance/application/submission_upload_service.dart';
import 'package:drift/drift.dart' show Value;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/placement_forms.dart';
import '../support/records_harness.dart';

/// What a move or a split never breaks, over random records of every form
/// shape (a list form with a repeat and a nested repeat, a form without a
/// list field, a form without a repeat) and random histories against a
/// simulated server: sends it received with their answer, received with the
/// answer lost, never received, cut off by a stop of the app, refused on a
/// first send, and records 6.1.2 left; list syncs that list the entries the
/// server created from those sends; the route a send leaves behind (a sent
/// record edited away from its entries added on this phone, or deleted
/// after a lost answer or a cut-off send, and a record never sent that
/// picks one of them); then two to five steps of moves, splits, sends, list
/// syncs and that route. Every place, name and value is invented.
void main() {
  const scenarios = 240;

  // One property over fixed seeds, its reach checked over its own run, as
  // QuickCheck's checkCoverage does. A check that read what other tests
  // left would see only some of them wherever a run takes part of a file.
  // Slow: 240 histories, each on a database of its own (about 20 s).
  test(
      'over $scenarios random histories every invariant holds, and every '
      'risky path is reached a least number of times', () async {
    _paths.clear();
    for (var seed = 0; seed < scenarios; seed++) {
      try {
        await _scenario(seed);
      } on TestFailure catch (failure) {
        fail('scenario $seed: ${failure.message}');
      } catch (error, stack) {
        Error.throwWithStackTrace(StateError('scenario $seed: $error'), stack);
      }
    }
    final sorted = _paths.entries.toList()
      ..sort((a, b) => a.key.compareTo(b.key));
    // ignore: avoid_print
    print('placement paths: ${Map.fromEntries(sorted)}');
    for (final MapEntry(key: path, value: least) in _least.entries) {
      expect(_paths[path] ?? 0, greaterThanOrEqualTo(least), reason: path);
    }
    // A record whose form version is gone, and a list that changes between
    // the choice and the change, are record_move_test's; rows whose showing
    // a new record cannot carry, record_split_rows_visibility_test's.
    for (final kind in PlacementBlockKind.values.where((kind) =>
        kind != PlacementBlockKind.unreadable &&
        kind != PlacementBlockKind.listChanged &&
        kind != PlacementBlockKind.rowsVisibility)) {
      expect(_paths['blocked: ${kind.name}'] ?? 0, greaterThanOrEqualTo(3),
          reason: kind.name);
    }
  }, tags: 'slow', timeout: const Timeout(Duration(minutes: 3)));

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

    await placement.move(recordId: 'rec00000001', toAssignment: 'a-b');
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
      toAssignment: 'a-a',
    );
    await pumpEventQueue();
    expect(heard, 2, reason: 'one transaction, one refresh');
  });
}

/// The least number of times each path must be reached: the test cannot
/// pass without them. The seeds are fixed, so the counts are too.
const _least = {
  // The server's side.
  'send: received': 10,
  'send: answer lost, received': 5,
  'send: answer lost, not received': 5,
  'send: cut off, received': 5,
  'send: cut off, not received': 5,
  'send: refused on its first send': 5,
  'send: a record 6.1.2 left, refused E4127': 5,
  'list sync: lists an entry added on this phone': 10,
  'blocked: a record that left the phone': 20,
  // The route a send leaves: an entry its definition left with.
  'route: a sent record edited away from its entry': 10,
  'route: a sent record the phone does not know held, deleted': 10,
  'route: a record never sent picks the entry, and its move is blocked': 10,
  'route: a record never sent picks the entry, and its split is blocked': 10,
  // The phone's side, by form shape.
  'form $listForm: move to another place': 10,
  'form $listForm: move blocked': 10,
  'form $listForm: split to another place': 5,
  'form $listForm: split blocked': 5,
  'form $stockForm: move to another place': 5,
  'form $stockForm: split to another place': 5,
  'form $singleForm: move to another place': 5,
  'form $singleForm: move blocked': 5,
  // The risky shapes and sequences.
  'list form: a move carries entries of rows and nested rows': 5,
  'list form: a split carries nested rows and their entries': 3,
  'move, then a split of the same record': 3,
  'split, then the new record moves back': 3,
  'a list sync between two changes': 10,
};

const _forms = [listForm, listForm, stockForm, singleForm];

/// How often each path came up over the scenarios of one run.
final _paths = <String, int>{};

void _count(String path) =>
    _paths.update(path, (n) => n + 1, ifAbsent: () => 1);

void _countBlocks(PlacementPlan plan) {
  for (final block in plan.blocks) {
    _count('blocked: ${block.kind.name}');
  }
}

/// Places A (two assignments: teams 1 and 2) and B, both granted every
/// form to add; V granted view only; E granted edit only. A's and B's lists
/// from the server, and entries added on this phone in A.
Future<void> _storePlaces(AppDatabase db) async {
  await storeListForm(db);
  await storeStockForm(db);
  await storeSingleForm(db);
  for (final (assignment, place, team, add, edit) in [
    ('a-a', 'ou-a', 'team-1', true, false),
    ('a-a2', 'ou-a', 'team-2', true, false),
    ('a-b', 'ou-b', 'team-1', true, false),
    ('a-v', 'ou-v', 'team-1', false, false),
    ('a-e', 'ou-e', 'team-1', false, true),
  ]) {
    await storeTestAssignment(db,
        assignment: assignment, orgUnit: place, team: team);
    for (final form in {..._forms}) {
      await grantForm(db, assignment, form, add: add, edit: edit);
    }
  }
  for (var i = 1; i <= 4; i++) {
    await storeEntry(db, 'sA00000000$i', 'ou-a');
    await storeEntry(db, 'pA00000000$i', 'ou-a', addedOnPhone: true);
  }
  for (var i = 1; i <= 2; i++) {
    await storeEntry(db, 'sB00000000$i', 'ou-b');
  }
}

const _places = {'a-a': 'ou-a', 'a-a2': 'ou-a', 'a-b': 'ou-b'};

Future<void> _insert(AppDatabase db, String id, String assignment,
    String form, Map<String, dynamic> data,
    {InstanceSyncStatus state = InstanceSyncStatus.draft}) {
  return db.into(db.dataInstances).insert(DataInstancesCompanion.insert(
        id: id,
        formTemplate: form,
        templateVersion: testVersionId(form, 1),
        assignment: Value(assignment),
        syncState: state,
        isToUpdate: false,
        formData: Value(
            RepeatMetadataNormalizer.normalizeFormData(data, submissionUid: id)),
      ));
}

/// A record of [form] using entries drawn from [pool], none twice in one
/// field: one to four rows, each with zero to two nested rows.
Map<String, dynamic> _randomData(
    Random random, String form, List<String> pool) {
  final left = [...pool]..shuffle(random);
  String? pick() =>
      left.isEmpty || random.nextInt(5) == 0 ? null : left.removeLast();
  switch (form) {
    case listForm:
      return {
        'main': {
          'workDay': '2026-05-0${1 + random.nextInt(9)}',
          'owner': random.nextInt(3) == 0 ? pick() : null,
        },
        'visits': {
          'rows': [
            for (var r = 1 + random.nextInt(4); r > 0; r--)
              {
                'entry': pick(),
                'count': random.nextInt(9),
                'members': [
                  for (var m = random.nextInt(3); m > 0; m--)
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

/// What the server holds: its entries' places, and each record it
/// received with its assignment then.
class _Server {
  final entries = <String, String>{
    for (var i = 1; i <= 4; i++) 'sA00000000$i': 'ou-a',
    for (var i = 1; i <= 2; i++) 'sB00000000$i': 'ou-b',
  };
  final records = <String, String>{};
}

/// How a send ends.
enum _Send {
  received('send: received'),
  lostReceived('send: answer lost, received'),
  lostNotReceived('send: answer lost, not received'),
  cutReceived('send: cut off, received'),
  cutNotReceived('send: cut off, not received'),
  refusedFirst('send: refused on its first send');

  const _Send(this.path);
  final String path;

  bool get reaches =>
      this == received || this == lostReceived || this == cutReceived;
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

/// One scenario: what the phone and the server hold after a random
/// history, then two to five random steps, the invariants checked after
/// each.
Future<void> _scenario(int seed) async {
  final db = AppDatabase(executor: NativeDatabase.memory(), userId: 'u$seed');
  try {
    await _scenarioOn(db, seed);
  } finally {
    await db.close();
  }
}

Future<void> _scenarioOn(AppDatabase db, int seed) async {
  final random = Random(seed);
  final placement = RecordPlacement(db);
  final server = _Server();
  await _storePlaces(db);

  // Entries added on this phone: A's shared four, and each record's own.
  final added = {for (var i = 1; i <= 4; i++) 'pA00000000$i'};
  final shared = [
    ...added,
    for (var i = 1; i <= 4; i++) 'sA00000000$i',
    if (random.nextInt(6) == 0) 'gone0000001',
  ];
  final count = 1 + random.nextInt(4);
  for (var i = 0; i < count; i++) {
    final form = _forms[random.nextInt(_forms.length)];
    // Half the records use only entries added for them on this phone.
    final List<String> pool;
    if (random.nextBool()) {
      pool = [
        for (var n = 0; n < 6; n++)
          'pR${i}x${'${seed * 10 + n}'.padLeft(7, '0')}',
      ];
      for (final uid in pool) {
        await storeEntry(db, uid, 'ou-a', addedOnPhone: true);
      }
      added.addAll(pool);
    } else {
      pool = shared;
    }
    await _insert(db, 'rec0000000$i', random.nextBool() ? 'a-a' : 'a-a2',
        form, _randomData(random, form, pool),
        state: random.nextBool()
            ? InstanceSyncStatus.finalized
            : InstanceSyncStatus.draft);
  }

  // The history: some records were sent, each with its own end, and some
  // are rows 6.1.2 left (refused E4127 then, isToUpdate cleared).
  for (var i = 0; i < count; i++) {
    final id = 'rec0000000$i';
    final roll = random.nextInt(10);
    if (roll < 3) {
      await _send(db, server, id,
          _Send.values[random.nextInt(_Send.values.length)]);
    } else if (roll == 3) {
      await _leftBy612(db, server, id);
    }
  }
  if (random.nextBool()) await _listSync(db, server);
  var picks = 0;
  String nextPick() => 'pick${'${picks++}'.padLeft(7, '0')}';
  if (random.nextInt(3) != 0) {
    await _leaveAndPick(db, placement, random, nextPick());
  }
  await _expectInvariants(db, placement, server, added);

  var lastStep = '';
  String? moved, splitFrom, splitInto;
  final steps = 2 + random.nextInt(4);
  for (var step = 0; step < steps; step++) {
    // Half the time a change is followed by a list sync, and that sync by
    // another change.
    final roll = lastStep == 'changed' && random.nextBool()
        ? 0
        : lastStep == 'synced after a change'
            ? 9
            : random.nextInt(10);
    if (roll < 3) {
      await _listSync(db, server);
      if (lastStep == 'changed') lastStep = 'synced after a change';
    } else if (roll < 4) {
      final records = await db.select(db.dataInstances).get();
      final id = records[random.nextInt(records.length)].id;
      await _send(
          db, server, id, _Send.values[random.nextInt(_Send.values.length)]);
    } else if (roll < 5) {
      await _leaveAndPick(db, placement, random, nextPick());
    } else {
      final records = await db.select(db.dataInstances).get();
      var record = records[random.nextInt(records.length)];
      // Records start in A: B is where most changes can go; A's two
      // assignments are the way back, and a change within A is refused.
      const targets = ['a-b', 'a-b', 'a-b', 'a-a', 'a-a2', 'a-v', 'a-e'];
      var target = targets[random.nextInt(targets.length)];
      var splitting = random.nextBool();
      // Sequences: a moved record split next, a split's new record moved
      // back to where it came from.
      if (moved != null && random.nextInt(4) != 0) {
        record = records.firstWhere((r) => r.id == moved);
        splitting = true;
        target = record.assignment == 'a-b' ? 'a-a' : 'a-b';
      } else if (splitInto != null && random.nextInt(4) != 0) {
        record = records.firstWhere((r) => r.id == splitInto);
        splitting = false;
        target = splitFrom!;
      }
      final changed = await _change(db, placement, random, record, target,
          splitting: splitting);
      if (changed.allowed) {
        if (lastStep == 'synced after a change') {
          _count('a list sync between two changes');
        }
        if (!splitting && record.id == splitInto && target == splitFrom) {
          _count('split, then the new record moves back');
        }
        if (changed.newId != null && record.id == moved) {
          _count('move, then a split of the same record');
        }
        lastStep = 'changed';
        if (changed.newId != null) {
          splitFrom = record.assignment;
          splitInto = changed.newId;
          moved = null;
        } else {
          moved = record.id;
          splitInto = null;
        }
      }
    }
    await _expectInvariants(db, placement, server, added);
  }
  if (random.nextBool()) {
    await _listSync(db, server);
    await _expectInvariants(db, placement, server, added);
  }
}

String _outcome(PlacementPlan plan) => !plan.allowed
    ? 'blocked'
    : plan.placeChanges
        ? 'to another place'
        : 'in the same place';

/// A move or a split of [record] to [target], its plan checked against
/// what it writes, or that it writes nothing when blocked. A split when
/// [splitting] and the record has rows to split.
Future<({bool allowed, String? newId})> _change(
    AppDatabase db,
    RecordPlacement placement,
    Random random,
    DataInstance record,
    String target,
    {required bool splitting}) async {
  final before = await _snapshot(db);
  final form = record.formTemplate;
  final repeats = splitting
      ? await placement.splitRepeatsOf(record.id)
      : const <SplitRepeat>[];
  if (record.lastSyncDate != null) {
    _count('blocked: a record that left the phone');
  }

  if (repeats.isEmpty) {
    final plan =
        await placement.planMove(recordId: record.id, toAssignment: target);
    _count('form $form: move ${_outcome(plan)}');
    _countBlocks(plan);
    if (!plan.allowed) {
      await expectLater(
          placement.move(recordId: record.id, toAssignment: target),
          throwsA(isA<PlacementBlocked>()));
      _expectUnchanged(before, await _snapshot(db));
      return (allowed: false, newId: null);
    }
    await placement.move(recordId: record.id, toAssignment: target);
    final after = await _snapshot(db);
    expect(after.records.keys, before.records.keys);
    for (final id in before.records.keys) {
      final was = before.records[id]!, now = after.records[id]!;
      expect(jsonEncode(now.formData), jsonEncode(was.formData),
          reason: 'no row or value lost or changed');
      expect(now.syncState, was.syncState);
      expect(now.assignment, id == record.id ? target : was.assignment);
    }
    _expectOnlyMovingEntriesMoved(before, after, plan);
    if (form == listForm && plan.placeChanges) {
      final moving = plan.movingEntries;
      final rows = (record.formData!['visits'] as Map)['rows'] as List;
      final inRows = rows.any((r) => moving.contains((r as Map)['entry']));
      final inNested = rows.any((r) => ((r as Map)['members'] as List)
          .any((m) => moving.contains((m as Map)['member'])));
      if (inRows && inNested) {
        _count('list form: a move carries entries of rows and nested rows');
      }
    }
    return (allowed: true, newId: null);
  }

  final repeat = repeats[random.nextInt(repeats.length)];
  final keys = {
    for (final row in repeat.rows)
      if (random.nextInt(3) == 0) row.key,
  };
  final plan = await placement.planSplit(
      recordId: record.id,
      repeatPath: repeat.path,
      rowKeys: keys,
      toAssignment: target);
  _count('form $form: split ${_outcome(plan)}');
  _countBlocks(plan);
  if (!plan.allowed) {
    await expectLater(
        placement.split(
            recordId: record.id,
            repeatPath: repeat.path,
            rowKeys: keys,
            toAssignment: target),
        throwsA(isA<PlacementBlocked>()));
    _expectUnchanged(before, await _snapshot(db));
    return (allowed: false, newId: null);
  }
  final newId = await placement.split(
      recordId: record.id,
      repeatPath: repeat.path,
      rowKeys: keys,
      toAssignment: target);
  final after = await _snapshot(db);
  expect(after.records.keys.toSet(), {...before.records.keys, newId});
  for (final id in before.records.keys.where((id) => id != record.id)) {
    expect(jsonEncode(after.records[id]!.formData),
        jsonEncode(before.records[id]!.formData));
  }
  _expectRowsKept(
    was: record.formData!,
    original: after.records[record.id]!.formData!,
    made: after.records[newId]!.formData!,
    path: repeat.path,
    keys: keys,
  );
  _expectMetadataConsistent(after.records[newId]!);
  expect(after.records[newId]!.assignment, target);
  expect(after.records[newId]!.syncState, InstanceSyncStatus.draft);
  expect(after.records[newId]!.lastSyncDate, isNull);
  _expectOnlyMovingEntriesMoved(before, after, plan);
  if (form == listForm &&
      plan.placeChanges &&
      plan.movingEntries.isNotEmpty &&
      repeat.rows.any((r) => keys.contains(r.key) && r.innerRows > 0)) {
    _count('list form: a split carries nested rows and their entries');
  }
  return (allowed: true, newId: newId);
}

/// Sends [id], made final first if it is a draft, through the phone's own
/// marks, ending as [end]; the server receives it when the end says so,
/// unless it refuses it. Nothing when it is not ready to send.
Future<void> _send(
    AppDatabase db, _Server server, String id, _Send end) async {
  final dao = db.dataInstancesDao;
  if ((await dao.getById(id))?.syncState == InstanceSyncStatus.draft) {
    await dao.markFinal(id);
  }
  final prepared = await dao.prepareUpload([id]);
  if (prepared.isEmpty) return;
  _count(end.path);
  final built = await ReferenceUploadPayloadBuilder(db).build(prepared);
  final payload = built.payloads[id];
  await _expectDefinitionsDated(db, payload);
  final refusal = payload == null
      ? 'not built'
      : end.reaches
          ? await _receive(db, server, prepared.single, payload)
          : null;
  switch (end) {
    case _Send.received:
      await dao.applyUploadResult(
          prepared,
          ImportSummaryModel(
              created: [if (refusal == null) id],
              updated: const [],
              failed: {if (refusal != null) id: refusal}));
    case _Send.lostReceived || _Send.lostNotReceived:
      await dao.markUploadFailed(
          prepared, FailureSnapshot.fromError(Exception('connection reset')));
    case _Send.cutReceived || _Send.cutNotReceived:
      await dao.requeueInterruptedUploads();
    case _Send.refusedFirst:
      await dao.applyUploadResult(
          prepared,
          ImportSummaryModel(created: const [], updated: const [], failed: {
            id: 'E4122: You may not submit this form for this assignment',
          }));
  }
}

/// Every entry [payload] defines was dated before its request went out.
Future<void> _expectDefinitionsDated(
    AppDatabase db, Map<String, dynamic>? payload) async {
  for (final d in (payload?['referenceDefinitions'] as List?) ?? const []) {
    final uid = (d as Map)['uid'] as String;
    final entry = await (db.select(db.referenceEntries)
          ..where((e) => e.uid.equals(uid)))
        .getSingle();
    expect(entry.definitionSentDate, isNotNull,
        reason: 'a request defines $uid, never dated');
  }
}

/// The route a send leaves behind. A record a send dated, which uses
/// entries added on this phone that a send dated, stops using them: edited
/// away from them, or, when the phone does not know the server holds it (a
/// lost answer, a cut-off send), deleted for good. A record never sent,
/// [pickId], made in its place, then picks one of them (the person picks
/// it from the place's list). Its move to the other place, or a split of
/// the row holding it, is blocked by that entry, as a pick from the old
/// place's list, and writes nothing. Nothing when no sent record uses such
/// an entry.
Future<void> _leaveAndPick(AppDatabase db, RecordPlacement placement,
    Random random, String pickId) async {
  final entries = {
    for (final e in await db.select(db.referenceEntries).get()) e.uid: e,
  };
  final senders = <(DataInstance, List<String>)>[];
  for (final record in await db.select(db.dataInstances).get()) {
    if (record.lastSyncDate == null ||
        record.deleted ||
        record.syncState == InstanceSyncStatus.uploading) {
      continue;
    }
    final carried = [
      for (final uid in await _usedEntries(db, record))
        if (entries[uid]?.addedOnPhone == true &&
            entries[uid]?.definitionSentDate != null)
          uid,
    ];
    if (carried.isNotEmpty) senders.add((record, carried));
  }
  if (senders.isEmpty) return;
  final (sender, carried) = senders[random.nextInt(senders.length)];
  final dao = db.dataInstancesDao;
  if (!sender.isToUpdate && random.nextBool()) {
    expect(await recordsTableOf(db).deleteLocalOnly([sender.id]),
        LocalSubmissionDeletionResult.deleted);
    expect(await dao.getById(sender.id), isNull, reason: 'deleted for good');
    _count('route: a sent record the phone does not know held, deleted');
  } else {
    Object? without(Object? value) => switch (value) {
          String() when carried.contains(value) => null,
          List() => [for (final item in value) without(item)],
          Map() => {
              for (final MapEntry(:key, :value) in value.entries)
                '$key': without(value),
            },
          _ => value,
        };
    await dao.updateData(sender.id,
        data: without(sender.formData) as Map<String, dynamic>);
    _count('route: a sent record edited away from its entry');
  }

  final picked = carried[random.nextInt(carried.length)];
  final form = sender.formTemplate;
  final splitting = form == listForm && random.nextBool();
  await _insert(
      db,
      pickId,
      sender.assignment!,
      form,
      form == listForm
          ? {
              'visits': {
                'rows': [
                  {'entry': picked, 'count': 1, 'members': <Object>[]},
                  if (splitting)
                    {'entry': null, 'count': 2, 'members': <Object>[]},
                ],
              },
            }
          : {
              'main': {'entry': picked, 'note': 'Picked'},
            },
      state: random.nextBool()
          ? InstanceSyncStatus.finalized
          : InstanceSyncStatus.draft);

  final target = _places[sender.assignment] == 'ou-a' ? 'a-b' : 'a-a';
  final before = await _snapshot(db);
  final PlacementPlan plan;
  final Future<Object> attempt;
  if (splitting) {
    final row = (await placement.splitRepeatsOf(pickId)).single.rows.first;
    plan = await placement.planSplit(
        recordId: pickId,
        repeatPath: listRows,
        rowKeys: {row.key},
        toAssignment: target);
    attempt = placement.split(
        recordId: pickId,
        repeatPath: listRows,
        rowKeys: {row.key},
        toAssignment: target);
  } else {
    plan = await placement.planMove(recordId: pickId, toAssignment: target);
    attempt = placement.move(recordId: pickId, toAssignment: target);
  }
  expect(plan.allowed, isFalse,
      reason: '$picked, which a send carried, would go to $target');
  expect(plan.movingEntries, isNot(contains(picked)));
  expect(
      [
        for (final block in plan.blocks)
          if (block.kind == PlacementBlockKind.placeListEntries) block.names,
      ],
      [
        ['Name of $picked'],
      ]);
  await expectLater(attempt, throwsA(isA<PlacementBlocked>()));
  _expectUnchanged(before, await _snapshot(db));
  _count(splitting
      ? 'route: a record never sent picks the entry, and its split is blocked'
      : 'route: a record never sent picks the entry, and its move is blocked');
}

/// A record as 6.1.2 left it after the server refused its change E4127:
/// syncFailed, isToUpdate cleared, its send dated; the server holds it.
Future<void> _leftBy612(AppDatabase db, _Server server, String id) async {
  final dao = db.dataInstancesDao;
  if ((await dao.getById(id))?.syncState == InstanceSyncStatus.draft) {
    await dao.markFinal(id);
  }
  final prepared = await dao.prepareUpload([id]);
  if (prepared.isEmpty) return;
  final built = await ReferenceUploadPayloadBuilder(db).build(prepared);
  final payload = built.payloads[id];
  if (payload == null ||
      await _receive(db, server, prepared.single, payload) != null) {
    await dao.requeueInterruptedUploads();
    return;
  }
  _count('send: a record 6.1.2 left, refused E4127');
  await (db.update(db.dataInstances)..where((r) => r.id.equals(id)))
      .write(DataInstancesCompanion(
    syncState: const Value(InstanceSyncStatus.syncFailed),
    lastSyncMessage: Value(FailureSnapshot.fromServerResponse(
            'E4127: This record was already received.')
        .encode()),
  ));
}

/// The server's reading of [record]'s upload: null when it saves it (and
/// the entries it defines, in the record's place), else its refusal. It
/// never meets an entry it holds in another place than the record's
/// (E4119), nor a record it holds on another assignment: that is what the
/// phone's rules prevent.
Future<String?> _receive(AppDatabase db, _Server server, DataInstance record,
    Map<String, dynamic> payload) async {
  final assignment = payload['assignment'] as String;
  final place = _places[assignment];
  expect(place, isNotNull, reason: 'sent from a place granted to add');
  final defined = {
    for (final d in (payload['referenceDefinitions'] as List?) ?? const [])
      (d as Map)['uid'] as String,
  };
  for (final uid in await _usedEntries(db, record)) {
    final held = server.entries[uid];
    expect(held == null || held == place, isTrue,
        reason: 'E4119: ${record.id} sends $uid of $held from $place');
    if (held == null && !defined.contains(uid)) return 'E4120: $uid unknown';
  }
  final stored = server.records[record.id];
  expect(stored == null || stored == assignment, isTrue,
      reason: 'a record the server holds changed place: ${record.id}');
  for (final uid in defined) {
    server.entries.putIfAbsent(uid, () => place!);
  }
  server.records[record.id] = assignment;
  return null;
}

Future<Set<String>> _usedEntries(AppDatabase db, DataInstance record) async {
  final version = await (db.select(db.formTemplateVersions)
        ..where((v) => v.id.equals(record.templateVersion)))
      .getSingle();
  return {
    for (final o in const ReferenceValueExtractor().extract(
        template: version.toTemplateModel(), formData: record.formData))
      o.uid,
  };
}

/// A list sync of A and B, the server listing its own entries and those
/// its received sends created, each in its place: it keeps every entry a
/// record not yet sent uses, and leaves every entry the server holds where
/// the server holds it.
Future<void> _listSync(AppDatabase db, _Server server) async {
  final repository = ReferenceEntryRepository(db);
  final usedBefore = await repository.findUidsUsedByUnsentRecords();
  final onPhoneBefore = {
    for (final e in await db.select(db.referenceEntries).get()) e.uid: e,
  };
  const places = {'ou-a', 'ou-b'};
  final droppable = await repository.findUidsByScope(places);
  for (final uids in droppable.values) {
    uids.removeAll(usedBefore);
  }
  for (final place in places) {
    final listed = [
      for (final MapEntry(key: uid, value: at) in server.entries.entries)
        if (at == place)
          ReferenceEntry(
              uid: uid, orgUnitUid: place, displayName: 'Name of $uid'),
    ];
    if (listed.any((e) => onPhoneBefore[e.uid]?.addedOnPhone == true)) {
      _count('list sync: lists an entry added on this phone');
    }
    await repository.replaceScope(
        orgUnitUid: place, entries: listed, droppable: droppable[place]!);
  }
  final onPhone = {
    for (final e in await db.select(db.referenceEntries).get()) e.uid: e,
  };
  expect(onPhone.keys,
      containsAll(usedBefore.intersection(onPhoneBefore.keys.toSet())),
      reason: 'the keep rule');
  for (final MapEntry(key: uid, value: place) in server.entries.entries) {
    final copy = onPhone[uid];
    if (copy == null) continue;
    expect(copy.orgUnitUid, place,
        reason: 'after a list sync, $uid is where the server holds it');
    expect(copy.addedOnPhone, isNull,
        reason: 'listed by the server, $uid is no longer marked');
  }
}

/// After every step:
/// - each record the server holds is, on the phone, on the assignment the
///   server received it on, and cannot change place;
/// - every entry added on this phone that a record not yet sent uses is on
///   the phone, in that record's place;
/// - each upload defines every added entry its record uses, all in its own
///   place, none of another.
Future<void> _expectInvariants(AppDatabase db, RecordPlacement placement,
    _Server server, Set<String> added) async {
  final records = {
    for (final r in await db.select(db.dataInstances).get()) r.id: r,
  };
  for (final MapEntry(key: id, value: assignment) in server.records.entries) {
    // Deleted on the phone after a lost answer or a cut-off send, which
    // the phone cannot tell from a send the server never saw.
    final record = records[id];
    if (record == null) continue;
    expect(record.assignment, assignment,
        reason: 'the server holds $id on $assignment');
    expect(record.lastSyncDate, isNotNull);
    expect(RecordPlacement.canChangePlace(record), isFalse, reason: id);
  }
  final entries = {
    for (final e in await db.select(db.referenceEntries).get()) e.uid: e,
  };
  // An entry the server holds never leaves, on the phone, the place the
  // server holds it in, list sync or not; and one added on this phone that
  // it holds came with a send, which dated it first.
  for (final MapEntry(key: uid, value: place) in server.entries.entries) {
    final copy = entries[uid];
    if (copy == null) continue;
    expect(copy.orgUnitUid, place,
        reason: 'the server holds $uid in $place (E4119 elsewhere)');
    if (copy.addedOnPhone == true) {
      expect(copy.definitionSentDate, isNotNull,
          reason: 'the server holds $uid, never dated');
    }
  }
  for (final record in records.values) {
    if (record.syncState == InstanceSyncStatus.synced) continue;
    final place = await placement.orgUnitOf(record.assignment);
    for (final uid in await _usedEntries(db, record)) {
      if (!added.contains(uid)) continue;
      expect(entries[uid], isNotNull, reason: '$uid orphaned');
      expect(entries[uid]!.orgUnitUid, place,
          reason: '$uid of ${record.id} out of its place');
    }
  }
  final built = await ReferenceUploadPayloadBuilder(db)
      .build(records.values.toList());
  for (final record in records.values) {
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
    if (record.syncState == InstanceSyncStatus.synced) continue;
    for (final uid in await _usedEntries(db, record)) {
      if (entries[uid]?.addedOnPhone == true) {
        expect(defined, contains(uid),
            reason: 'an added entry of ${record.id} without its definition');
      }
    }
  }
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
    expect(now.definitionSentDate, was.definitionSentDate);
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
      RepeatMetadataNormalizer.readRepeatRowId(
              rows[i] as Map<dynamic, dynamic>) ??
          '#$i');
  // The kept rows as they were, numbered again from 1.
  final kept = [
    for (var i = 0; i < rows.length; i++)
      if (!taken(i)) rows[i] as Map<dynamic, dynamic>,
  ];
  expect(
      jsonEncode(rowsAt(original)),
      jsonEncode([
        for (final (position, row) in kept.indexed)
          {
            for (final MapEntry(:key, :value) in row.entries) '$key': value,
            if (row.containsKey('_index')) '_index': position + 1,
          },
      ]));
  expect(
      jsonEncode(_withoutMetadata(rowsAt(made))),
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
