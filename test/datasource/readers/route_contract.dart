import 'package:datarunmobile/app/di/injection.dart';
import 'package:datarunmobile/core/sync/model/sync_progress_event.dart';
import 'package:datarunmobile/database/app_database.dart';
import 'package:datarunmobile/datasource/abstract_datasource.dart';
import 'package:drift/drift.dart' show driftRuntimeOptions;
import 'package:flutter_test/flutter_test.dart';

import 'route_harness.dart';

/// The contract every route reader keeps (lib/datasource/readers), checked
/// on the route's sample answer: an unknown key, an unknown enum value and
/// a missing optional field are tolerated; a bad row is skipped, its stored
/// copy kept and reported; an answer without its list changes nothing.
///
/// [answers] gives the server's answers for the route's [sample] (the
/// first item of its list [listKey] changed by each test); [storedIds] the
/// ids of the rows a feature would show (enabled, where rows are disabled).
void routeContract({
  required String sample,
  required String listKey,
  required AbstractDatasource<dynamic> Function() resource,
  required Map<String, Object?> Function(Map<String, dynamic> answer) answers,
  required Future<List<String>> Function(AppDatabase database) storedIds,
  required String unknownEnumField,
  required Object unknownEnumValue,
  required String optionalField,
  required String badRowField,
  Object? badRowValue,
}) {
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
  late AppDatabase database;

  setUp(() => database = memoryDatabase('contract-$sample'));

  tearDown(() async {
    await database.close();
    await appLocator.reset();
  });

  Future<SyncOutcome> sync(Map<String, dynamic> answer) =>
      syncResource(database, resource, answers(answer));

  List<String> idsOf(Map<String, dynamic> answer) => [
        for (final item in itemsOf(answer, listKey)) item['uid'] as String,
      ]..sort();

  Future<List<String>> stored() async => (await storedIds(database))..sort();

  group('$sample: the contract', () {
    test('an unknown key is ignored', () async {
      final answer = sampleAnswer(sample);
      answer['aWrapperKeyAddedLater'] = {'any': 1};
      for (final item in itemsOf(answer, listKey)) {
        item['aKeyAddedLater'] = [
          {'nested': true},
        ];
      }

      final outcome = await sync(answer);

      expect(outcome.state, SyncProgressState.SUCCEEDED);
      expect(await stored(), idsOf(answer));
      expect(outcome.log.isEmpty, isTrue, reason: outcome.log.summary());
    });

    test('an unknown $unknownEnumField is tolerated, never thrown', () async {
      final answer = sampleAnswer(sample);
      itemsOf(answer, listKey).first[unknownEnumField] = unknownEnumValue;

      final outcome = await sync(answer);

      expect(outcome.state, SyncProgressState.SUCCEEDED);
      expect(await stored(), idsOf(answer));
      expect(outcome.log.skippedRows, 0, reason: outcome.log.summary());
    });

    test('a missing $optionalField is tolerated', () async {
      final answer = sampleAnswer(sample);
      itemsOf(answer, listKey).first.remove(optionalField);

      final outcome = await sync(answer);

      expect(outcome.state, SyncProgressState.SUCCEEDED);
      expect(await stored(), idsOf(answer));
      expect(outcome.log.isEmpty, isTrue, reason: outcome.log.summary());
    });

    test(
        'a row without a usable $badRowField is skipped and reported, its '
        'stored copy kept', () async {
      await sync(sampleAnswer(sample));
      final answer = sampleAnswer(sample);
      final bad = itemsOf(answer, listKey).first;
      final badId = bad['uid'] as String;
      if (badRowValue == null) {
        bad.remove(badRowField);
      } else {
        bad[badRowField] = badRowValue;
      }

      final outcome = await sync(answer);

      expect(outcome.state, SyncProgressState.SUCCEEDED);
      expect(await stored(), idsOf(sampleAnswer(sample)));
      expect(outcome.log.skippedRows, 1, reason: outcome.log.summary());
      if (badRowField != 'uid') {
        expect(outcome.log.summary(), contains(badId));
      }
    });

    test('an answer without its list fails and changes nothing', () async {
      await sync(sampleAnswer(sample));
      final answer = sampleAnswer(sample)..remove(listKey);

      final outcome = await sync(answer);

      expect(outcome.state, SyncProgressState.FAILED);
      expect(await stored(), idsOf(sampleAnswer(sample)));
    });
  });
}
