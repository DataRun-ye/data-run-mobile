import 'package:datarunmobile/database/app_database.dart';
import 'package:datarunmobile/datasource/remote_data_sources/assignment_datasource.dart';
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
}
