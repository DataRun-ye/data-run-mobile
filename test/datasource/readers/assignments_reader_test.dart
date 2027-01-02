import 'package:datarunmobile/app/di/injection.dart';
import 'package:datarunmobile/core/sync/model/sync_progress_event.dart';
import 'package:datarunmobile/database/app_database.dart';
import 'package:datarunmobile/datasource/remote_data_sources/assignment_datasource.dart';
import 'package:drift/drift.dart' show driftRuntimeOptions;
import 'package:flutter_test/flutter_test.dart';

import 'route_contract.dart';
import 'route_harness.dart';

/// `GET assignments?paged=false` (AssignmentsReader), with its grants'
/// answer as the server sends it.
void main() {
  Future<List<String>> enabled(AppDatabase database) async => [
        for (final row in await (database.select(database.assignments)
              ..where((row) => row.disabled.equals(false)))
            .get())
          row.id,
      ];

  routeContract(
    sample: 'assignments',
    listKey: 'assignments',
    resource: AssignmentDatasource.new,
    answers: (answer) => {
      'assignments?': answer,
      'assignments/forms': sampleAnswer('assignmentForms'),
    },
    storedIds: enabled,
    // The server's FlowStatus, a value this app does not know; and a
    // `status` (the key today's reader read) of a case its enum lacks.
    unknownEnumField: 'progressStatus',
    unknownEnumValue: 'PAUSED',
    optionalField: 'code',
    badRowField: 'orgUnit',
  );

  routeContract(
    sample: 'assignments',
    listKey: 'assignments',
    resource: AssignmentDatasource.new,
    answers: (answer) => {
      'assignments?': answer,
      'assignments/forms': sampleAnswer('assignmentForms'),
    },
    storedIds: enabled,
    unknownEnumField: 'status',
    unknownEnumValue: 'EXPIRED',
    optionalField: 'lastModifiedDate',
    badRowField: 'team',
    badRowValue: {'id': '01JF00000000000000000TM012'},
  );

  group('assignments: an answer none of whose rows can be read', () {
    driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
    late AppDatabase database;

    setUp(() => database = memoryDatabase('assignments-unreadable'));

    tearDown(() async {
      await database.close();
      await appLocator.reset();
    });

    Future<List<String>> grants() async => [
          for (final grant
              in await database.select(database.assignmentForms).get())
            '${grant.assignment}/${grant.form} ${grant.canAddSubmissions}',
        ]..sort();

    test(
        'fails the resource and changes nothing: the stored rows stay '
        'enabled, their grants as stored, a new one absent', () async {
      await syncResource(database, AssignmentDatasource.new, {
        'assignments?': sampleAnswer('assignments'),
        'assignments/forms': sampleAnswer('assignmentForms'),
      });
      final before = await grants();
      // Every team as a lazy proxy's shape (no uid), and a new assignment.
      final answer = sampleAnswer('assignments');
      final rows = itemsOf(answer, 'assignments');
      rows.add(Map.of(rows.first)..['uid'] = 'Asg0000003c');
      for (final row in rows) {
        row['team'] = {'id': '01JF00000000000000000TM012'};
      }
      final changedGrants = sampleAnswer('assignmentForms');
      for (final record in itemsOf(changedGrants, 'assignments')) {
        for (final grant in (record['accessibleForms'] as List)
            .cast<Map<String, dynamic>>()) {
          grant['canAddSubmissions'] = false;
        }
      }

      final outcome = await syncResource(database, AssignmentDatasource.new, {
        'assignments?': answer,
        'assignments/forms': changedGrants,
      });

      expect(outcome.state, SyncProgressState.FAILED);
      expect(await enabled(database), ['Asg0000001a', 'Asg0000002b']);
      expect(await grants(), before);
      expect(outcome.log.skippedRows, 3);
    });
  });
}
