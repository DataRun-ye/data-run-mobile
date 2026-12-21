import 'package:datarunmobile/app/di/injection.dart';
import 'package:datarunmobile/core/sync/model/sync_progress_event.dart';
import 'package:datarunmobile/database/app_database.dart';
import 'package:datarunmobile/datasource/remote_data_sources/assignment_datasource.dart';
import 'package:drift/drift.dart' show driftRuntimeOptions;
import 'package:flutter_test/flutter_test.dart';

import 'route_harness.dart';

/// `GET assignments/forms?paged=false&referenceVersion=2`
/// (AssignmentFormsReader): the grants every add and edit decision reads.
void main() {
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
  late AppDatabase database;

  setUp(() => database = memoryDatabase('grants-contract'));

  tearDown(() async {
    await database.close();
    await appLocator.reset();
  });

  Future<SyncOutcome> sync(Map<String, dynamic> grants) =>
      syncResource(database, AssignmentDatasource.new, {
        'assignments?': sampleAnswer('assignments'),
        'assignments/forms': grants,
      });

  /// Each stored grant as `assignment/form add edit`.
  Future<List<String>> stored() async => [
        for (final grant
            in await database.select(database.assignmentForms).get())
          '${grant.assignment}/${grant.form} '
              '${grant.canAddSubmissions} ${grant.canEditSubmissions}',
      ]..sort();

  const all = [
    'Asg0000001a/Frm0000001a true true',
    'Asg0000002b/Frm0000001a false true',
    'Asg0000002b/Frm0000002b true false',
  ];

  List<Map<String, dynamic>> records(Map<String, dynamic> answer) =>
      itemsOf(answer, 'assignments');

  List<Map<String, dynamic>> grantsOf(Map<String, dynamic> record) =>
      (record['accessibleForms'] as List).cast<Map<String, dynamic>>();

  test('the sample\'s grants are stored', () async {
    final outcome = await sync(sampleAnswer('assignmentForms'));

    expect(outcome.state, SyncProgressState.SUCCEEDED);
    expect(await stored(), all);
  });

  test('an unknown key is ignored', () async {
    final answer = sampleAnswer('assignmentForms');
    answer['aWrapperKeyAddedLater'] = 1;
    for (final record in records(answer)) {
      record['aKeyAddedLater'] = {'any': 1};
      for (final grant in grantsOf(record)) {
        grant['canApproveSubmissions'] = true;
      }
    }

    final outcome = await sync(answer);

    expect(outcome.state, SyncProgressState.SUCCEEDED);
    expect(await stored(), all);
    expect(outcome.log.isEmpty, isTrue, reason: outcome.log.summary());
  });

  test(
      'an unknown progressStatus, and a record\'s place, team and activity '
      'in another shape, are not read', () async {
    final answer = sampleAnswer('assignmentForms');
    records(answer).first
      ..['progressStatus'] = 'PAUSED'
      ..['activity'] = {'uid': 'Act0000001a'}
      ..['orgUnit'] = null
      ..['team'] = 12;

    final outcome = await sync(answer);

    expect(outcome.state, SyncProgressState.SUCCEEDED);
    expect(await stored(), all);
    expect(outcome.log.isEmpty, isTrue, reason: outcome.log.summary());
  });

  test('a missing optional field is tolerated: a missing flag grants nothing',
      () async {
    final answer = sampleAnswer('assignmentForms');
    final record = records(answer).first..remove('code');
    grantsOf(record).first
      ..remove('canDeleteSubmissions')
      ..remove('canEditSubmissions');

    final outcome = await sync(answer);

    expect(outcome.state, SyncProgressState.SUCCEEDED);
    expect(await stored(), [
      'Asg0000001a/Frm0000001a true false',
      ...all.skip(1),
    ]);
  });

  for (final (what, breakGrant) in [
    ('without its form', (Map<String, dynamic> grant) => grant.remove('form')),
    (
      'whose canAddSubmissions is no boolean',
      (Map<String, dynamic> grant) => grant['canAddSubmissions'] = 'yes',
    ),
  ]) {
    test(
        'a grant $what is skipped and reported; its assignment\'s stored '
        'grants stay, the others are replaced', () async {
      await sync(sampleAnswer('assignmentForms'));
      final answer = sampleAnswer('assignmentForms');
      final second = records(answer)[1];
      breakGrant(grantsOf(second).first);
      grantsOf(second)[1]['canAddSubmissions'] = false;
      grantsOf(records(answer).first).first['canEditSubmissions'] = false;

      final outcome = await sync(answer);

      expect(outcome.state, SyncProgressState.SUCCEEDED);
      expect(await stored(), [
        'Asg0000001a/Frm0000001a true false',
        'Asg0000002b/Frm0000001a false true',
        'Asg0000002b/Frm0000002b false false',
      ]);
      expect(outcome.log.skippedRows, 1);
    });
  }

  test(
      'an assignment the reader skips keeps its stored grants, the '
      'answer\'s for it not stored; the others are replaced', () async {
    await sync(sampleAnswer('assignmentForms'));
    final assignments = sampleAnswer('assignments');
    // A team without its uid (a lazy proxy's shape): the row is skipped.
    itemsOf(assignments, 'assignments').first['team'] = {
      'id': '01JF00000000000000000TM012',
    };
    final answer = sampleAnswer('assignmentForms');
    grantsOf(records(answer).first).first['canAddSubmissions'] = false;
    grantsOf(records(answer)[1]).first['canAddSubmissions'] = true;

    final outcome = await syncResource(database, AssignmentDatasource.new, {
      'assignments?': assignments,
      'assignments/forms': answer,
    });

    expect(outcome.state, SyncProgressState.SUCCEEDED);
    expect(await stored(), [
      'Asg0000001a/Frm0000001a true true',
      'Asg0000002b/Frm0000001a true true',
      'Asg0000002b/Frm0000002b true false',
    ]);
    expect(outcome.log.skippedRows, 1);
  });

  test(
      'no grant read, every one broken: the grants\' step fails, every '
      'stored grant kept', () async {
    await sync(sampleAnswer('assignmentForms'));
    final answer = sampleAnswer('assignmentForms');
    for (final record in records(answer)) {
      for (final grant in grantsOf(record)) {
        grant.remove('form');
      }
    }

    final outcome = await sync(answer);

    expect(outcome.state, SyncProgressState.PARTIAL_ERROR);
    expect(await stored(), all);
    expect(outcome.log.skippedRows, 3);
  });

  test('a record that is no object keeps every stored grant', () async {
    await sync(sampleAnswer('assignmentForms'));
    final answer = sampleAnswer('assignmentForms');
    (answer['assignments'] as List)
      ..removeAt(1)
      ..add('not an object');

    final outcome = await sync(answer);

    expect(outcome.state, SyncProgressState.SUCCEEDED);
    expect(await stored(), all);
    expect(outcome.log.skippedRows, 1);
  });

  test('an answer without its list keeps every stored grant', () async {
    await sync(sampleAnswer('assignmentForms'));

    final outcome =
        await sync(sampleAnswer('assignmentForms')..remove('assignments'));

    expect(outcome.state, SyncProgressState.PARTIAL_ERROR);
    expect(await stored(), all);
  });
}
