import 'package:datarunmobile/app/di/injection.dart';
import 'package:datarunmobile/core/sync/model/sync_progress_event.dart';
import 'package:datarunmobile/datasource/remote_data_sources/project_datasource.dart';
import 'package:flutter_test/flutter_test.dart';

import 'route_contract.dart';
import 'route_harness.dart';

/// `GET projects?paged=false` (ProjectsReader): no feature reads it; its
/// reader reads the uid.
void main() {
  routeContract(
    sample: 'projects',
    listKey: 'projects',
    resource: ProjectDatasource.new,
    answers: (answer) => {'projects': answer},
    storedIds: (database) async => [
      for (final row in await database.select(database.projects).get()) row.id
    ],
    unknownEnumField: 'status',
    unknownEnumValue: 'ARCHIVED',
    optionalField: 'code',
    badRowField: 'uid',
    badRowValue: '',
  );

  test('fields no feature reads, in another type, no longer skip a row',
      () async {
    final database = memoryDatabase('projects-unread');
    addTearDown(() async {
      await database.close();
      await appLocator.reset();
    });
    final projects = sampleAnswer('projects');
    itemsOf(projects, 'projects').first['name'] = {'en': 'Malaria'};

    final projectsOutcome = await syncResource(
        database, ProjectDatasource.new, {'projects': projects});

    expect(projectsOutcome.log.skippedRows, 0);
    expect(projectsOutcome.state, SyncProgressState.SUCCEEDED);
    expect(await database.select(database.projects).get(), hasLength(2));
  });
}
