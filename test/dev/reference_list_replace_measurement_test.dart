import 'dart:convert';
import 'dart:io';

import 'package:datarunmobile/core/http/http_client.dart';
import 'package:datarunmobile/core/logging/new_app_logging.dart';
import 'package:datarunmobile/database/app_database.dart';
import 'package:datarunmobile/data/reference_entry_repository.dart';
import 'package:datarunmobile/datasource/remote_data_sources/reference_entry_datasource.dart';
import 'package:dio/dio.dart';
import 'package:datarunmobile/database/shared/submission_status.dart';
import 'package:drift/drift.dart' show Value, Variable;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';

/// Times a household list sync on a large synthetic account: many villages
/// with hundreds of names each, already on the phone, a server list that
/// drops a tenth of them and adds a few, and many records on the phone, most
/// already sent. The server answers at once, so the time is the phone's own
/// work: mapping, writing, and finding the entries unsent records use.
///
/// All names and ids are invented.
void main() {
  late bool loggingWasEnabled;

  setUpAll(() {
    loggingWasEnabled = logger.isLogEnabled;
    logger.isLogEnabled = false;
  });

  tearDownAll(() {
    logger.isLogEnabled = loggingWasEnabled;
  });

  for (final account in const [
    _Account(villages: 100, namesPerVillage: 300, records: 1000),
    _Account(villages: 300, namesPerVillage: 400, records: 3000),
  ]) {
    test(
        'household list sync for ${account.villages} villages x '
        '${account.namesPerVillage} names, ${account.records} records',
        () async {
      final directory =
          await Directory.systemTemp.createTemp('reference-replace-');
      addTearDown(() => directory.delete(recursive: true));
      final database = AppDatabase(
        executor: NativeDatabase(File('${directory.path}/account.sqlite')),
        userId: 'measurement',
      );
      addTearDown(database.close);

      await _seed(database, account);
      final client = _ServerLists(account);
      final datasource = ReferenceEntryDatasource(
        database,
        client,
        anyFormOpen: () => false,
        repository: _Scopes(database, client.scopes),
      );

      final first = Stopwatch()..start();
      await datasource.syncWithRemote();
      first.stop();

      // A second sync with nothing changed on the server: the usual case.
      final second = Stopwatch()..start();
      await datasource.syncWithRemote();
      second.stop();

      final lookup = Stopwatch()..start();
      final usedByUnsent = await ReferenceEntryRepository(database)
          .findUidsUsedByUnsentRecords();
      lookup.stop();

      final entries = await _count(database, 'reference_entries');
      final metrics = {
        'villages': account.villages,
        'namesPerVillage': account.namesPerVillage,
        'largestVillage': account.namesPerVillage * 3,
        'localEntriesBefore': account.localEntries,
        'serverEntries': client.serverEntries,
        'entriesAfter': entries,
        'records': account.records,
        'unsentRecords': account.unsentRecords,
        'firstSyncMs': first.elapsedMilliseconds,
        'unchangedSyncMs': second.elapsedMilliseconds,
        'unsentLookupMs': lookup.elapsedMilliseconds,
        'valuesInUnsentRecords': usedByUnsent.length,
      };
      // ignore: avoid_print
      print('referenceReplaceProfile ${jsonEncode(metrics)}');

      expect(entries, greaterThanOrEqualTo(client.serverEntries));
    }, timeout: const Timeout(Duration(minutes: 5)));
  }
}

class _Account {
  const _Account({
    required this.villages,
    required this.namesPerVillage,
    required this.records,
  });

  final int villages;
  final int namesPerVillage;

  /// Records on the phone; one in five is not yet sent.
  final int records;

  int get unsentRecords => records ~/ 5;

  /// Village 0 is three times larger, so its list spans several pages.
  int namesIn(int village) =>
      village == 0 ? namesPerVillage * 3 : namesPerVillage;

  int get localEntries =>
      List.generate(villages, namesIn).fold(0, (sum, n) => sum + n);
}

String _uid(int village, int index) =>
    'h${village.toString().padLeft(4, '0')}${index.toString().padLeft(6, '0')}';

/// Whether the server still lists entry [index]: it drops one in ten.
bool _serverKeeps(int index) => index % 10 != 3;

Future<void> _seed(AppDatabase database, _Account account) async {
  await database.batch((batch) {
    for (var village = 0; village < account.villages; village++) {
      batch.insertAll(database.referenceEntries, [
        for (var index = 0; index < account.namesIn(village); index++)
          ReferenceEntriesCompanion.insert(
            uid: _uid(village, index),
            orgUnitUid: 'village-$village',
            displayName: 'Household $village $index',
          ),
      ]);
    }
  });

  // Each record lists ten households of one village in a repeat, as the
  // distribution form does; some of them are entries the server drops.
  await database.batch((batch) {
    batch.insertAll(database.dataInstances, [
      for (var record = 0; record < account.records; record++)
        DataInstancesCompanion.insert(
          id: 'rec${record.toString().padLeft(8, '0')}',
          formTemplate: 'form-1',
          templateVersion: 'version-1',
          assignment: Value('assignment-${record % account.villages}'),
          formData: Value({
            'main': {'visit': 'first'},
            'households': [
              for (var row = 0; row < 10; row++)
                {
                  '_id': 'row-$record-$row',
                  'household':
                      _uid(record % account.villages, (record * 7 + row) % 300),
                  'nets': row % 4,
                }
            ],
          }),
          syncState: record % 5 == 0
              ? const [
                  InstanceSyncStatus.draft,
                  InstanceSyncStatus.finalized,
                  InstanceSyncStatus.syncFailed,
                  InstanceSyncStatus.uploading,
                ][(record ~/ 5) % 4]
              : InstanceSyncStatus.synced,
          isToUpdate: record % 5 != 0,
        ),
    ]);
  });
}

Future<int> _count(AppDatabase database, String table) => database
    .customSelect('SELECT count(*) AS n FROM $table',
        variables: const <Variable<Object>>[])
    .map((row) => row.read<int>('n'))
    .getSingle();

class _Scopes extends ReferenceEntryRepository {
  _Scopes(super.database, this.scopes);

  final List<ReferenceCatalogScope> scopes;

  @override
  Future<List<ReferenceCatalogScope>> findSyncScopes() async => scopes;
}

/// Each village's list as the server holds it after the review: a tenth of
/// the phone's entries gone, one in twenty renamed, and a few new ones.
class _ServerLists extends HttpClient<dynamic> {
  _ServerLists(this.account)
      : scopes = List.generate(
          account.villages,
          (village) => ReferenceCatalogScope(
            assignmentUid: 'assignment-$village',
            orgUnitUid: 'village-$village',
          ),
        );

  final _Account account;
  final List<ReferenceCatalogScope> scopes;

  late final Map<int, List<Map<String, Object>>> _lists = {
    for (var village = 0; village < account.villages; village++)
      village: [
        for (var index = 0; index < account.namesIn(village); index++)
          if (_serverKeeps(index))
            {
              'uid': _uid(village, index),
              'name': index % 20 == 0
                  ? 'Household $village $index (reviewed)'
                  : 'Household $village $index',
              'orgUnitUid': 'village-$village',
            },
        for (var index = 0; index < 5; index++)
          {
            'uid': _uid(village, 900000 + index),
            'name': 'New household $village $index',
            'orgUnitUid': 'village-$village',
          },
      ],
  };

  int get serverEntries =>
      _lists.values.fold(0, (sum, list) => sum + list.length);

  @override
  Future<Response<dynamic>> request({
    required String resourceName,
    String? path,
    required String method,
    Object? data,
    Map<String, dynamic>? headers,
  }) async {
    final village = int.parse(
      RegExp(r'assignments/assignment-(\d+)/')
          .firstMatch(resourceName)!
          .group(1)!,
    );
    final page = int.parse(
        RegExp(r'[?&]page=(\d+)').firstMatch(resourceName)!.group(1)!);
    const size = ReferenceEntryDatasource.pageSize;
    final list = _lists[village]!;
    final totalPages = (list.length + size - 1) ~/ size;
    final start = page * size;
    final end = start + size > list.length ? list.length : start + size;
    return Response<dynamic>(
      data: {
        'paged': true,
        'page': page,
        'totalPages': totalPages,
        'totalElements': list.length,
        'size': size,
        'referenceEntries': list.sublist(start, end),
      },
      statusCode: 200,
      requestOptions: RequestOptions(path: resourceName),
    );
  }
}
