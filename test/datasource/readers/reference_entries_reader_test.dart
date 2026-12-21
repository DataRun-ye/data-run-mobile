import 'package:datarunmobile/app/di/injection.dart';
import 'package:datarunmobile/core/sync/model/sync_config.dart';
import 'package:datarunmobile/core/sync/model/sync_progress_event.dart';
import 'package:datarunmobile/data/reference_entry_repository.dart';
import 'package:datarunmobile/database/app_database.dart';
import 'package:datarunmobile/datasource/readers/read_log.dart';
import 'package:datarunmobile/datasource/remote_data_sources/reference_entry_datasource.dart';
import 'package:drift/drift.dart' show driftRuntimeOptions;
import 'package:flutter_test/flutter_test.dart';

import 'route_harness.dart';

/// `GET assignments/{uid}/referenceEntries` (ReferenceEntriesReader): one
/// place's household list, on the route's sample.
void main() {
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
  late AppDatabase database;

  setUp(() => database = memoryDatabase('reference-entries-reader'));

  tearDown(() async {
    await database.close();
    await appLocator.reset();
  });

  Future<(SyncProgressState, ReadLog)> sync(Map<String, dynamic> page) async {
    final events = <SyncProgressEvent>[];
    final log = ReadLog();
    try {
      await ReferenceEntryDatasource(
        database,
        AnswerServer({'assignments/Asg0000001a/referenceEntries': page}),
        anyFormOpen: () => false,
        repository: _OnePlace(database),
      ).syncWithRemote(
          options: SyncConfig(readLog: log), progressCallback: events.add);
    } on Object {
      // A failed place fails the sync, after its outcome is recorded.
    }
    return (events.last.syncProgressState, log);
  }

  Future<void> seed(String uid, String name) =>
      database.into(database.referenceEntries).insert(
            ReferenceEntriesCompanion.insert(
              uid: uid,
              orgUnitUid: 'Ou00000001a',
              displayName: name,
            ),
          );

  Future<Map<String, String>> stored() async => {
        for (final entry
            in await database.select(database.referenceEntries).get())
          entry.uid: entry.displayName,
      };

  List<Map<String, dynamic>> entriesOf(Map<String, dynamic> page) =>
      itemsOf(page, 'referenceEntries');

  test('the sample\'s entries are stored', () async {
    final (state, log) = await sync(sampleAnswer('referenceEntries'));

    expect(state, SyncProgressState.SUCCEEDED);
    expect(await stored(),
        {'a2HouseV1aa': 'House One', 'a2HouseV1bb': 'House Two'});
    expect(log.isEmpty, isTrue);
  });

  test('unknown keys are ignored; size and totalElements are not read',
      () async {
    final page = sampleAnswer('referenceEntries')
      ..remove('size')
      ..remove('totalElements')
      ..['nextPage'] = 'https://example.invalid/next';
    entriesOf(page).first['head'] = {'age': 40};

    final (state, log) = await sync(page);

    expect(state, SyncProgressState.SUCCEEDED);
    expect(await stored(), hasLength(2));
    expect(log.isEmpty, isTrue);
  });

  test(
      'an entry without its name is skipped and reported, its stored copy '
      'kept; the list fails nothing', () async {
    await seed('a2HouseV1aa', 'House One, as stored');
    final page = sampleAnswer('referenceEntries');
    entriesOf(page).first.remove('name');
    entriesOf(page)[1]['name'] = 'House Two, renamed';

    final (state, log) = await sync(page);

    expect(state, SyncProgressState.SUCCEEDED);
    expect(await stored(), {
      'a2HouseV1aa': 'House One, as stored',
      'a2HouseV1bb': 'House Two, renamed',
    });
    expect(log.skippedRows, 1);
  });

  test(
      'no entry read, every one broken: the lists fail, every stored entry '
      'kept', () async {
    await seed('a2HouseV1aa', 'House One, as stored');
    final page = sampleAnswer('referenceEntries');
    for (final entry in entriesOf(page)) {
      entry.remove('name');
    }

    final (state, log) = await sync(page);

    expect(state, SyncProgressState.FAILED);
    expect(await stored(), {'a2HouseV1aa': 'House One, as stored'});
    expect(log.skippedRows, 2);
  });

  test('an entry without a uid drops nothing in its place', () async {
    await seed('a2HouseV1zz', 'House the server no longer lists');
    final page = sampleAnswer('referenceEntries');
    entriesOf(page).first.remove('uid');

    final (state, log) = await sync(page);

    expect(state, SyncProgressState.SUCCEEDED);
    expect((await stored()).keys, containsAll(['a2HouseV1zz', 'a2HouseV1bb']));
    expect(log.skippedRows, 1);
  });

  test('a page without its list fails and keeps the place\'s list', () async {
    await seed('a2HouseV1zz', 'House kept');

    final (state, _) = await sync(
        sampleAnswer('referenceEntries')..remove('referenceEntries'));

    expect(state, SyncProgressState.FAILED);
    expect(await stored(), {'a2HouseV1zz': 'House kept'});
  });
}

/// The sample's one place.
class _OnePlace extends ReferenceEntryRepository {
  _OnePlace(super.database);

  @override
  Future<List<ReferenceCatalogScope>> findSyncScopes() async => const [
        ReferenceCatalogScope(
            assignmentUid: 'Asg0000001a', orgUnitUid: 'Ou00000001a'),
      ];
}
