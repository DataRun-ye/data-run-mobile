import 'dart:convert';

import 'package:datarunmobile/core/exception/failure_snapshot.dart';
import 'package:datarunmobile/core/sync/sync_summary_model.dart';
import 'package:datarunmobile/data/record_placement.dart';
import 'package:datarunmobile/data/reference_entry_repository.dart';
import 'package:datarunmobile/database/app_database.dart';
import 'package:datarunmobile/database/shared/submission_status.dart';
import 'package:datarunmobile/features/data_instance/application/reference_upload_payload_builder.dart';
import 'package:datarunmobile/features/data_instance/application/submission_table_service.dart';
import 'package:datarunmobile/features/data_instance/presentation/record_place_actions.dart';
import 'package:datarunmobile/generated/l10n.dart';
import 'package:drift/drift.dart' show Value;
import 'package:drift/native.dart';
import 'package:flutter/widgets.dart' show Locale;
import 'package:flutter_test/flutter_test.dart';

import '../support/placement_forms.dart';
import '../support/records_harness.dart';

/// Moving a record the server does not hold yet to another place: its
/// assignment changes, and the entries added on this phone that only it
/// uses go with it. Every place, team, name and value is invented.
void main() {
  late AppDatabase db;
  late RecordPlacement placement;

  setUp(() async {
    db = AppDatabase(executor: NativeDatabase.memory(), userId: 'move-test');
    placement = RecordPlacement(db);
    await storeListForm(db);
    for (final (assignment, place, team, add, disabled) in [
      ('a-east', 'ou-east', 'team-7', true, false),
      ('a-north', 'ou-north', 'team-7', true, false),
      ('a-west', 'ou-west', 'team-7', false, false),
      ('a-south', 'ou-south', 'team-7', true, true),
    ]) {
      await storeTestAssignment(db,
          assignment: assignment,
          orgUnit: place,
          team: team,
          disabled: disabled);
      await grantForm(db, assignment, listForm, add: add);
    }
    await storeEntry(db, 'sEast000001', 'ou-east');
    await storeEntry(db, 'pEast000001', 'ou-east', addedOnPhone: true);
    await storeEntry(db, 'pEast000002', 'ou-east', addedOnPhone: true);
  });

  tearDown(() => db.close());

  Future<void> record(String id, List<String> entries,
      {String assignment = 'a-east',
      InstanceSyncStatus state = InstanceSyncStatus.draft,
      bool isToUpdate = false,
      bool deleted = false,
      DateTime? lastSyncDate}) async {
    await db.into(db.dataInstances).insert(DataInstancesCompanion.insert(
          id: id,
          formTemplate: listForm,
          templateVersion: testVersionId(listForm, 1),
          assignment: Value(assignment),
          syncState: state,
          isToUpdate: isToUpdate,
          deleted: Value(deleted),
          lastSyncDate: Value(lastSyncDate),
          formData: Value({
            'main': {'workDay': '2026-05-01'},
            'visits': {
              'rows': [
                for (final (i, entry) in entries.indexed)
                  {'_id': 'row$i', '_index': i + 1, 'entry': entry, 'count': i},
              ],
            },
          }),
        ));
  }

  Future<DataInstance> stored(String id) =>
      (db.select(db.dataInstances)..where((r) => r.id.equals(id))).getSingle();

  Future<ReferenceEntry> entry(String uid) =>
      (db.select(db.referenceEntries)..where((r) => r.uid.equals(uid)))
          .getSingle();

  test(
      'a record moves to another place with the entries added on this phone '
      'that only it uses; its data and state stay', () async {
    await record('rec00000001', ['pEast000001'],
        state: InstanceSyncStatus.finalized);
    final before = await stored('rec00000001');

    final plan =
        await placement.move(recordId: 'rec00000001', toAssignment: 'a-north');

    expect(plan.movingEntries, {'pEast000001'});
    final after = await stored('rec00000001');
    expect(after.assignment, 'a-north');
    expect(after.formData, before.formData);
    expect(after.syncState, InstanceSyncStatus.finalized);
    expect(after.isToUpdate, isFalse);
    expect((await entry('pEast000001')).orgUnitUid, 'ou-north');
    expect((await entry('pEast000001')).addedOnPhone, isTrue,
        reason: 'still not confirmed by the server');
    expect((await entry('pEast000002')).orgUnitUid, 'ou-east',
        reason: 'an entry the record does not use stays');
  });

  test(
      'an older app\'s place and team keys in the record\'s data go: they '
      'would name the old place; nothing reads them', () async {
    await record('rec00000001', ['pEast000001']);
    final data = {
      ...(await stored('rec00000001')).formData!,
      ...legacyPlaceKeys,
      '_activity': 'activity-1',
      '_username': 'invented-user',
    };
    await (db.update(db.dataInstances)
          ..where((r) => r.id.equals('rec00000001')))
        .write(DataInstancesCompanion(formData: Value(data)));

    await placement.move(recordId: 'rec00000001', toAssignment: 'a-north');

    final after = (await stored('rec00000001')).formData!;
    for (final key in legacyPlaceKeys.keys) {
      expect(after.containsKey(key), isFalse, reason: key);
    }
    expect(after, {
      for (final MapEntry(:key, :value) in data.entries)
        if (!legacyPlaceKeys.containsKey(key)) key: value,
    });
  });

  test('a pick from the old place\'s list blocks the move, named', () async {
    await record('rec00000001', ['pEast000001', 'sEast000001']);

    final plan = await placement.planMove(
        recordId: 'rec00000001', toAssignment: 'a-north');
    expect(plan.allowed, isFalse);
    expect(plan.blocks.single.kind, PlacementBlockKind.placeListEntries);
    expect(plan.blocks.single.names, ['Name of sEast000001']);

    await expectLater(
        placement.move(recordId: 'rec00000001', toAssignment: 'a-north'),
        throwsA(isA<PlacementBlocked>()));
    expect((await stored('rec00000001')).assignment, 'a-east');
    expect((await entry('pEast000001')).orgUnitUid, 'ou-east',
        reason: 'nothing written when blocked');
  });

  test(
      'an entry not on the phone blocks the move as a list entry, counted, '
      'never named by its id', () async {
    await record('rec00000001', ['gone0000001', 'gone0000002', 'sEast000001']);
    final plan = await placement.planMove(
        recordId: 'rec00000001', toAssignment: 'a-north');
    expect(plan.blocks.single.kind, PlacementBlockKind.placeListEntries);
    expect(plan.blocks.single.names, ['Name of sEast000001']);
    expect(plan.blocks.single.notOnPhone, 2);
  });

  test(
      'an entry added on this phone that another record uses, sent or not, '
      'blocks the move; the block says only what a move can do: remove it '
      'from one of them (the other record\'s move is blocked alike)',
      () async {
    await S.load(const Locale('en'));
    await record('rec00000001', ['pEast000001']);
    await record('rec00000002', ['pEast000001']);
    var plan = await placement.planMove(
        recordId: 'rec00000001', toAssignment: 'a-north');
    expect(plan.blocks.single.kind, PlacementBlockKind.sharedEntries);
    expect(plan.blocks.single.names, ['Name of pEast000001']);
    final text = placementBlockText(plan.blocks.single);
    expect(text, contains('remove it from one of them'));
    expect(text, isNot(contains('along')),
        reason: 'moving the other record first is blocked by this one');
    expect(
        (await placement.planMove(
                recordId: 'rec00000002', toAssignment: 'a-north'))
            .blocks
            .single
            .kind,
        PlacementBlockKind.sharedEntries);

    await record('rec00000003', ['pEast000002']);
    await record('sent0000001', ['pEast000002'],
        state: InstanceSyncStatus.synced, isToUpdate: true);
    plan = await placement.planMove(
        recordId: 'rec00000003', toAssignment: 'a-north');
    expect(plan.blocks.single.kind, PlacementBlockKind.sharedEntries);
  });

  test('only a record that never left the phone may move', () async {
    // A send marks a record uploading, with its date, before the request
    // goes out: a record with that date may be on the server whatever its
    // state says, as when the answer was lost or the app stopped the send.
    final sentOnce = DateTime.utc(2026, 5, 2);
    final cases = {
      'draft000001': (InstanceSyncStatus.draft, false, false, null, true),
      'final000001': (InstanceSyncStatus.finalized, false, false, null, true),
      'lostAnswer1':
          (InstanceSyncStatus.syncFailed, false, false, sentOnce, false),
      'cutOffSend1':
          (InstanceSyncStatus.finalized, false, false, sentOnce, false),
      'editedAfter':
          (InstanceSyncStatus.draft, false, false, sentOnce, false),
      'failedHeld1':
          (InstanceSyncStatus.syncFailed, true, false, sentOnce, false),
      'sending0001':
          (InstanceSyncStatus.uploading, false, false, sentOnce, false),
      'sent0000001': (InstanceSyncStatus.synced, true, false, sentOnce, false),
      'refused0001':
          (InstanceSyncStatus.refused, false, false, sentOnce, false),
      'deleted0001': (InstanceSyncStatus.draft, false, true, null, false),
      // States only a send writes, never without its date: refused alike.
      'failedNoDay': (InstanceSyncStatus.syncFailed, false, false, null, false),
    };
    for (final MapEntry(key: id, value: (state, held, deleted, date, _))
        in cases.entries) {
      await record(id, const [],
          state: state,
          isToUpdate: held,
          deleted: deleted,
          lastSyncDate: date);
    }
    for (final MapEntry(key: id, value: (_, _, _, _, allowed))
        in cases.entries) {
      expect(RecordPlacement.canChangePlace(await stored(id)), allowed,
          reason: id);
      final plan =
          await placement.planMove(recordId: id, toAssignment: 'a-north');
      expect(plan.allowed, allowed, reason: id);
      if (!allowed) {
        expect(plan.blocks.single.kind, PlacementBlockKind.notAllowed,
            reason: id);
      }
    }
  });

  test(
      'a send whose answer was lost, or that a stop of the app cut off, '
      'leaves the record unable to move: the server may hold it', () async {
    await record('lost0000001', ['pEast000001'],
        state: InstanceSyncStatus.finalized);
    await record('cutOff00001', ['pEast000002'],
        state: InstanceSyncStatus.finalized);
    expect(
        (await placement.planMove(
                recordId: 'lost0000001', toAssignment: 'a-north'))
            .allowed,
        isTrue,
        reason: 'never sent yet');

    final dao = db.dataInstancesDao;
    final prepared = await dao.prepareUpload(['lost0000001', 'cutOff00001']);
    await dao.markUploadFailed(
        [for (final r in prepared) if (r.id == 'lost0000001') r],
        FailureSnapshot.fromError(Exception('connection reset')));
    await dao.requeueInterruptedUploads();

    for (final id in ['lost0000001', 'cutOff00001']) {
      final after = await stored(id);
      expect(after.isToUpdate, isFalse, reason: 'no answer said received');
      expect(RecordPlacement.canChangePlace(after), isFalse, reason: id);
      await expectLater(
          placement.move(recordId: id, toAssignment: 'a-north'),
          throwsA(isA<PlacementBlocked>()),
          reason: id);
      expect((await stored(id)).assignment, 'a-east');
    }
    expect((await stored('lost0000001')).syncState,
        InstanceSyncStatus.syncFailed);
    expect((await stored('cutOff00001')).syncState,
        InstanceSyncStatus.finalized);
    expect((await entry('pEast000001')).orgUnitUid, 'ou-east');
    expect((await entry('pEast000002')).orgUnitUid, 'ou-east');
  });

  test(
      'only to an assignment the add rules offer the form on, never its own',
      () async {
    await record('rec00000001', const []);
    for (final target in ['a-west', 'a-south', 'a-east', 'a-gone']) {
      final plan = await placement.planMove(
          recordId: 'rec00000001', toAssignment: target);
      expect(plan.blocks.single.kind, PlacementBlockKind.notOffered,
          reason: target);
    }
  });

  test(
      'never to a place whose grant only edits: the server serves a place\'s '
      'list only with the add permission', () async {
    await storeTestAssignment(db,
        assignment: 'a-edits', orgUnit: 'ou-edits', team: 'team-7');
    await grantForm(db, 'a-edits', listForm, add: false, edit: true);
    await record('rec00000001', const []);
    await record('rec00000002', ['pEast000001', 'pEast000002']);

    final move = await placement.planMove(
        recordId: 'rec00000001', toAssignment: 'a-edits');
    expect(move.blocks.single.kind, PlacementBlockKind.notOffered);
    final split = await placement.planSplit(
        recordId: 'rec00000002',
        repeatPath: listRows,
        rowKeys: {'row0'},
        toAssignment: 'a-edits');
    expect(split.blocks.single.kind, PlacementBlockKind.notOffered);
    expect(
        (await placement.planMove(
                recordId: 'rec00000001', toAssignment: 'a-north'))
            .allowed,
        isTrue,
        reason: 'an add grant still takes it');
  });

  test('a record whose form version is not on the phone cannot move',
      () async {
    await db.into(db.dataInstances).insert(DataInstancesCompanion.insert(
          id: 'rec00000001',
          formTemplate: listForm,
          templateVersion: 'missing-version',
          assignment: const Value('a-east'),
          syncState: InstanceSyncStatus.draft,
          isToUpdate: false,
        ));
    final plan = await placement.planMove(
        recordId: 'rec00000001', toAssignment: 'a-north');
    expect(plan.blocks.single.kind, PlacementBlockKind.unreadable);
  });

  test(
      'two teams, one place: the other team\'s assignment there is no target: '
      'a move or a split changes the place, never only the team', () async {
    await storeTestAssignment(db,
        assignment: 'a-east-9', orgUnit: 'ou-east', team: 'team-9');
    await grantForm(db, 'a-east-9', listForm);
    await record('rec00000001', ['pEast000001', 'pEast000002']);

    expect(
        [
          for (final t in await placement.placementTargets(
              assignmentId: 'a-east', formId: listForm))
            t.assignment,
        ],
        ['a-north']);
    final move = await placement.planMove(
        recordId: 'rec00000001', toAssignment: 'a-east-9');
    expect(move.blocks.single.kind, PlacementBlockKind.notOffered);
    final split = await placement.planSplit(
        recordId: 'rec00000001',
        repeatPath: listRows,
        rowKeys: {'row0'},
        toAssignment: 'a-east-9');
    expect(split.blocks.single.kind, PlacementBlockKind.notOffered);
    expect((await stored('rec00000001')).assignment, 'a-east');
  });

  test('a send prepared between the check and the move wins: nothing moves',
      () async {
    await record('rec00000001', ['pEast000001'],
        state: InstanceSyncStatus.finalized);
    expect(
        (await placement.planMove(
                recordId: 'rec00000001', toAssignment: 'a-north'))
            .allowed,
        isTrue);
    await db.dataInstancesDao.prepareUpload(['rec00000001']);

    await expectLater(
        placement.move(recordId: 'rec00000001', toAssignment: 'a-north'),
        throwsA(isA<PlacementBlocked>()));
    expect((await stored('rec00000001')).assignment, 'a-east');
    expect((await entry('pEast000001')).orgUnitUid, 'ou-east');
  });

  group('an entry the server may hold, and a moved record', () {
    /// The list sync of East, the server listing [uids] there.
    Future<void> eastListSync(List<String> uids) =>
        ReferenceEntryRepository(db).replaceScope(
          orgUnitUid: 'ou-east',
          entries: [
            for (final uid in uids)
              ReferenceEntry(
                  uid: uid, orgUnitUid: 'ou-east', displayName: 'Name of $uid'),
          ],
          droppable: const {},
        );

    Future<Map<String, dynamic>> payloadOf(String id) async =>
        (await ReferenceUploadPayloadBuilder(db).build([await stored(id)]))
            .payloads[id]!;

    test(
        'its own send carried it: the record cannot move (B1); another '
        'record carried it and still uses it: shared, the move blocks',
        () async {
      await record('rec00000001', ['pEast000001'],
          state: InstanceSyncStatus.syncFailed,
          lastSyncDate: DateTime.utc(2026, 5, 2));
      expect(
          (await placement.planMove(
                  recordId: 'rec00000001', toAssignment: 'a-north'))
              .blocks
              .single
              .kind,
          PlacementBlockKind.notAllowed);

      await record('sent0000001', ['pEast000002'],
          state: InstanceSyncStatus.synced,
          isToUpdate: true,
          lastSyncDate: DateTime.utc(2026, 5, 2));
      await record('rec00000002', ['pEast000002']);
      expect(
          (await placement.planMove(
                  recordId: 'rec00000002', toAssignment: 'a-north'))
              .blocks
              .single
              .kind,
          PlacementBlockKind.sharedEntries);
    });

    for (final (route, leaveIt) in <(String, Future<void> Function())>[
      (
        'edited away after its send was received',
        () async {
          await record('sent0000001', ['pEast000001'],
              state: InstanceSyncStatus.finalized);
          final dao = db.dataInstancesDao;
          await dao.applyUploadResult(
              await dao.prepareUpload(['sent0000001']),
              ImportSummaryModel(
                  created: const ['sent0000001'],
                  updated: const [],
                  failed: const {}));
          expect((await stored('sent0000001')).isToUpdate, isTrue);
          await dao.updateData('sent0000001', data: {
            'visits': {'rows': <Object>[]},
          });
        }
      ),
      (
        'deleted after its send\'s answer was lost',
        () async {
          await record('sent0000001', ['pEast000001'],
              state: InstanceSyncStatus.finalized);
          final dao = db.dataInstancesDao;
          await dao.markUploadFailed(await dao.prepareUpload(['sent0000001']),
              FailureSnapshot.fromError(Exception('connection reset')));
          // Not held as far as the phone knows: deleted for good.
          expect(await recordsTableOf(db).deleteLocalOnly(['sent0000001']),
              LocalSubmissionDeletionResult.deleted);
          expect(await dao.getById('sent0000001'), isNull);
        }
      ),
    ]) {
      test(
          'an entry another record\'s send carried ($route) stays where the '
          'send left it: a record never sent that picks it cannot take it '
          'to another place, and is told why and what to do', () async {
        await S.load(const Locale('en'));
        await leaveIt();
        await record('rec00000001', ['pEast000001'],
            state: InstanceSyncStatus.finalized);

        final plan = await placement.planMove(
            recordId: 'rec00000001', toAssignment: 'a-north');
        expect(plan.allowed, isFalse,
            reason: 'the server may hold it in East: in North, the record '
                'would be refused E4119 at every send');
        expect(plan.movingEntries, isEmpty);
        final block = plan.blocks.single;
        expect(block.kind, PlacementBlockKind.placeListEntries);
        expect(block.names, ['Name of pEast000001']);
        expect(placementBlockText(block),
            S.current.placementListEntries('Name of pEast000001'));
        await expectLater(
            placement.move(recordId: 'rec00000001', toAssignment: 'a-north'),
            throwsA(isA<PlacementBlocked>().having((b) => b.blocks.single.kind,
                'kind', PlacementBlockKind.placeListEntries)));
        expect((await stored('rec00000001')).assignment, 'a-east');
        expect((await entry('pEast000001')).orgUnitUid, 'ou-east');
        expect((await entry('pEast000001')).addedOnPhone, isTrue);

        // The list sync lists it where the other send created it, where the
        // record still is: its send defines it there, as the server holds it.
        await eastListSync(['sEast000001', 'pEast000001']);
        expect((await entry('pEast000001')).orgUnitUid, 'ou-east');
        expect((await entry('pEast000001')).addedOnPhone, isNull);
        expect((await stored('rec00000001')).assignment, 'a-east');
        expect((await payloadOf('rec00000001'))['referenceDefinitions'], [
          {'uid': 'pEast000001', 'name': 'Name of pEast000001'},
        ]);
      });
    }

    test(
        'an entry already in the target place neither blocks nor moves; one '
        'of the old place\'s list still blocks', () async {
      await storeEntry(db, 'sNorth00001', 'ou-north');
      await storeEntry(db, 'pNorth00001', 'ou-north', addedOnPhone: true);
      await record('rec00000001', ['sNorth00001', 'pNorth00001', 'pEast000001']);

      var plan = await placement.planMove(
          recordId: 'rec00000001', toAssignment: 'a-north');
      expect(plan.allowed, isTrue);
      expect(plan.movingEntries, {'pEast000001'});

      await record('rec00000002', ['sNorth00001', 'sEast000001']);
      plan = await placement.planMove(
          recordId: 'rec00000002', toAssignment: 'a-north');
      expect(plan.blocks.single.kind, PlacementBlockKind.placeListEntries);
      expect(plan.blocks.single.names, ['Name of sEast000001']);
    });
  });

  group('moved entries against the new place\'s list', () {
    /// North's list holds «Name of pEast000001» under another uid, as the
    /// same household entered on the server; and a phone-added entry of
    /// North with East's second name, which is no list entry.
    setUp(() async {
      await storeEntry(db, 'sNorth00001', 'ou-north',
          name: 'name of  PEAST000001');
      await storeEntry(db, 'pNorth00002', 'ou-north',
          name: 'Name of pEast000002', addedOnPhone: true);
    });

    Future<void> nested(String id, String row, String member) =>
        db.into(db.dataInstances).insert(DataInstancesCompanion.insert(
              id: id,
              formTemplate: listForm,
              templateVersion: testVersionId(listForm, 1),
              assignment: const Value('a-east'),
              syncState: InstanceSyncStatus.finalized,
              isToUpdate: false,
              formData: Value({
                'visits': {
                  'rows': [
                    {
                      '_id': 'row0',
                      'entry': row,
                      'members': [
                        {'_id': 'mem0', 'member': member, 'age': 30},
                      ],
                    },
                  ],
                },
              }),
            ));

    test(
        'a moving entry whose name the new place\'s list holds is a match, '
        'by the add flow\'s own name rule; an entry added on the phone '
        'there is no list', () async {
      await record('rec00000001', ['pEast000001', 'pEast000002']);
      final plan = await placement.planMove(
          recordId: 'rec00000001', toAssignment: 'a-north');
      expect(plan.allowed, isTrue);
      expect(plan.movingEntries, {'pEast000001', 'pEast000002'});
      expect([
        for (final m in plan.listMatches) (m.added.uid, m.listed.uid),
      ], [
        ('pEast000001', 'sNorth00001'),
      ]);
    });

    test(
        'an added entry whose definition a send carried is no match: it '
        'blocks, by its name, as the old place\'s list does', () async {
      await dateDefinitionSent(db, 'pEast000001');
      await record('rec00000001', ['pEast000001', 'pEast000002']);
      final plan = await placement.planMove(
          recordId: 'rec00000001', toAssignment: 'a-north');
      expect(plan.listMatches, isEmpty);
      expect(plan.movingEntries, {'pEast000002'});
      expect(plan.blocks.single.kind, PlacementBlockKind.placeListEntries);
      expect(plan.blocks.single.names, ['Name of pEast000001']);
    });

    test('no match: none listed; a place without a list: none', () async {
      await record('rec00000001', ['pEast000002']);
      expect(
          (await placement.planMove(
                  recordId: 'rec00000001', toAssignment: 'a-north'))
              .listMatches,
          isEmpty);
      await (db.delete(db.referenceEntries)
            ..where((e) => e.uid.equals('sNorth00001')))
          .go();
      await record('rec00000002', ['pEast000001']);
      expect(
          (await placement.planMove(
                  recordId: 'rec00000002', toAssignment: 'a-north'))
              .listMatches,
          isEmpty);
    });

    test(
        'from the list: the record points at the list\'s entry, in rows and '
        'nested rows alike, and the entry added on the phone is gone',
        () async {
      await nested('rec00000001', 'pEast000001', 'pEast000001');
      await placement.move(
          recordId: 'rec00000001',
          toAssignment: 'a-north',
          fromList: {'pEast000001'});
      final data = (await stored('rec00000001')).formData!;
      final row = ((data['visits'] as Map)['rows'] as List).single as Map;
      expect(row['entry'], 'sNorth00001');
      expect(((row['members'] as List).single as Map)['member'], 'sNorth00001');
      expect(jsonEncode(data), isNot(contains('pEast000001')));
      expect(
          await (db.select(db.referenceEntries)
                ..where((e) => e.uid.equals('pEast000001')))
              .getSingleOrNull(),
          isNull);
      expect((await entry('sNorth00001')).addedOnPhone, isNull);
    });

    test(
        'mixed: one from the list, one kept new; the upload defines the new '
        'one and sends the list\'s uid for the other', () async {
      await storeEntry(db, 'sNorth00003', 'ou-north',
          name: 'Name of pEast000003');
      await storeEntry(db, 'pEast000003', 'ou-east', addedOnPhone: true);
      await record('rec00000001', ['pEast000001', 'pEast000003']);
      final plan = await placement.planMove(
          recordId: 'rec00000001', toAssignment: 'a-north');
      expect(plan.listMatches.map((m) => m.added.uid).toSet(),
          {'pEast000001', 'pEast000003'});

      await placement.move(
          recordId: 'rec00000001',
          toAssignment: 'a-north',
          fromList: {'pEast000001'});

      expect((await entry('pEast000003')).orgUnitUid, 'ou-north');
      expect((await entry('pEast000003')).addedOnPhone, isTrue);
      final payload = (await ReferenceUploadPayloadBuilder(db)
              .build([await stored('rec00000001')]))
          .payloads['rec00000001']!;
      final rows = ((payload['formData'] as Map)['visits'] as Map)['rows'];
      expect([for (final r in rows as List) (r as Map)['entry']],
          ['sNorth00001', 'pEast000003']);
      final defined = {
        for (final d in payload['referenceDefinitions'] as List)
          (d as Map)['uid'],
      };
      expect(defined, contains('pEast000003'));
      expect(defined, isNot(contains('pEast000001')));
    });

    test(
        'a choice the list no longer holds, at the move, blocks it and '
        'writes nothing', () async {
      await record('rec00000001', ['pEast000001']);
      await (db.delete(db.referenceEntries)
            ..where((e) => e.uid.equals('sNorth00001')))
          .go();
      await expectLater(
          placement.move(
              recordId: 'rec00000001',
              toAssignment: 'a-north',
              fromList: {'pEast000001'}),
          throwsA(isA<PlacementBlocked>().having((b) => b.blocks.single.kind,
              'kind', PlacementBlockKind.listChanged)));
      expect((await stored('rec00000001')).assignment, 'a-east');
      expect((await entry('pEast000001')).orgUnitUid, 'ou-east');
    });
  });

  test(
      'after the move the upload carries the moved entries\' definitions, '
      'in the new place', () async {
    await record('rec00000001', ['pEast000001'],
        state: InstanceSyncStatus.finalized);
    await placement.move(recordId: 'rec00000001', toAssignment: 'a-north');

    final built = await ReferenceUploadPayloadBuilder(db)
        .build([await stored('rec00000001')]);
    final payload = built.payloads['rec00000001']!;
    expect(payload['assignment'], 'a-north');
    expect(payload['referenceDefinitions'], [
      {'uid': 'pEast000001', 'name': 'Name of pEast000001'},
    ]);
  });
}
