import 'package:datarunmobile/app/di/injection.dart';
import 'package:datarunmobile/core/sync/model/sync_progress_event.dart';
import 'package:datarunmobile/database/app_database.dart';
import 'package:datarunmobile/datasource/remote_data_sources/option_set_datasource.dart';
import 'package:drift/drift.dart' show driftRuntimeOptions;
import 'package:flutter_test/flutter_test.dart';

import 'route_contract.dart';
import 'route_harness.dart';

/// `GET optionSets?paged=false` (OptionSetsReader), with the options.
void main() {
  Future<List<String>> all(AppDatabase database) async => [
        for (final row in await database.select(database.dataOptionSets).get())
          row.id,
      ];

  routeContract(
    sample: 'optionSets',
    listKey: 'optionSets',
    resource: OptionSetDatasource.new,
    answers: (answer) => {'optionSets': answer},
    storedIds: all,
    // No enum is read: a value type the server may add.
    unknownEnumField: 'valueType',
    unknownEnumValue: 'COLOUR',
    optionalField: 'code',
    badRowField: 'uid',
    badRowValue: 7,
  );

  group('optionSets: the options', () {
    driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
    late AppDatabase database;

    setUp(() => database = memoryDatabase('option-sets-reader'));

    tearDown(() async {
      await database.close();
      await appLocator.reset();
    });

    Future<SyncOutcome> sync(Map<String, dynamic> answer) =>
        syncResource(database, OptionSetDatasource.new, {'optionSets': answer});

    /// Each stored option as `set order code name deleted`.
    Future<List<String>> options() async => [
          for (final row in await database.select(database.dataOptions).get())
            '${row.optionSet} ${row.order} ${row.code} ${row.name} '
                '${row.deletedAt != null}',
        ]..sort();

    List<Map<String, dynamic>> optionsOf(Map<String, dynamic> set) =>
        (set['options'] as List).cast<Map<String, dynamic>>();

    test('the options keep their order, and a deleted set\'s its deletion',
        () async {
      await sync(sampleAnswer('optionSets'));

      expect(await options(), [
        'OSet000001a 1 yes Yes false',
        'OSet000001a 2 no No false',
        'OSet000002b 1 refused Refused true',
      ]);
    });

    test(
        'an option without its code is skipped and reported; its set\'s '
        'stored options stay, the others are replaced', () async {
      await sync(sampleAnswer('optionSets'));
      final answer = sampleAnswer('optionSets');
      final sets = itemsOf(answer, 'optionSets');
      optionsOf(sets.first).first.remove('code');
      optionsOf(sets[1]).first['name'] = 'Refused to answer';

      final outcome = await sync(answer);

      expect(outcome.state, SyncProgressState.SUCCEEDED);
      expect(outcome.log.skippedRows, 1);
      expect(await options(), [
        'OSet000001a 1 yes Yes false',
        'OSet000001a 2 no No false',
        'OSet000002b 1 refused Refused to answer true',
      ]);
    });

    // A set always has options on the server (OptionSet.options is
    // @Size(min = 1), EAGER): none sent is a broken answer (a collection
    // made LAZY writes null), never a set emptied.
    for (final (what, reason, change) in [
      ('empty', 'options is empty', (Map<String, dynamic> set) {
        set['options'] = <Object?>[];
      }),
      ('null', 'options is missing', (Map<String, dynamic> set) {
        set['options'] = null;
      }),
      ('absent', 'options is missing', (Map<String, dynamic> set) {
        set.remove('options');
      }),
    ]) {
      test(
          'every set\'s options $what: the options\' step fails, every '
          'stored option kept', () async {
        await sync(sampleAnswer('optionSets'));
        final answer = sampleAnswer('optionSets');
        itemsOf(answer, 'optionSets').forEach(change);

        final outcome = await sync(answer);

        expect(outcome.state, SyncProgressState.PARTIAL_ERROR);
        expect(await options(), [
          'OSet000001a 1 yes Yes false',
          'OSet000001a 2 no No false',
          'OSet000002b 1 refused Refused true',
        ]);
        expect(outcome.log.skippedRows, 2);
      });

      test(
          'a set whose options are $what keeps its stored options, '
          'reported; the others are replaced', () async {
        await sync(sampleAnswer('optionSets'));
        final answer = sampleAnswer('optionSets');
        final sets = itemsOf(answer, 'optionSets');
        change(sets.first);
        optionsOf(sets[1]).first['name'] = 'Refused to answer';

        final outcome = await sync(answer);

        expect(outcome.state, SyncProgressState.SUCCEEDED);
        expect(await options(), [
          'OSet000001a 1 yes Yes false',
          'OSet000001a 2 no No false',
          'OSet000002b 1 refused Refused to answer true',
        ]);
        expect(outcome.log.skippedRows, 1);
        expect(outcome.log.summary(),
            contains('optionSets.options OSet000001a: skipped, $reason'));
      });
    }
  });
}
