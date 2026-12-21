import 'package:datarunmobile/app/di/injection.dart';
import 'package:datarunmobile/core/sync/model/sync_progress_event.dart';
import 'package:datarunmobile/database/app_database.dart';
import 'package:datarunmobile/datasource/remote_data_sources/ou_level_datasource.dart';
import 'package:datarunmobile/datasource/remote_data_sources/project_datasource.dart';
import 'package:flutter_test/flutter_test.dart';

import 'route_contract.dart';
import 'route_harness.dart';

/// `GET projects?paged=false` (ProjectsReader) and `GET ouLevels?paged=false`
/// (OuLevelsReader): no feature reads either; each reader reads the uid.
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

  routeContract(
    sample: 'ouLevels',
    listKey: 'ouLevels',
    resource: OuLevelDatasource.new,
    answers: (answer) => {'ouLevels': answer},
    storedIds: (database) async => [
      for (final row in await database.select(database.ouLevels).get()) row.id
    ],
    unknownEnumField: 'kind',
    unknownEnumValue: 'HAMLET',
    optionalField: 'code',
    badRowField: 'uid',
    badRowValue: 3,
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
    final levels = sampleAnswer('ouLevels');
    itemsOf(levels, 'ouLevels').first['level'] = 'first';

    final projectsOutcome = await syncResource(
        database, ProjectDatasource.new, {'projects': projects});
    final levelsOutcome = await syncResource(
        database, OuLevelDatasource.new, {'ouLevels': levels});

    expect(projectsOutcome.log.skippedRows, 0);
    expect(levelsOutcome.log.skippedRows, 0);
    expect(levelsOutcome.state, SyncProgressState.SUCCEEDED);
    expect(await database.select(database.projects).get(), hasLength(2));
    expect(await database.select(database.ouLevels).get(), hasLength(2));
  });
}
