import 'package:datarunmobile/database/app_database.dart';
import 'package:datarunmobile/datasource/base_datasource.dart';
import 'package:datarunmobile/datasource/metadata_datasource.dart';
import 'package:datarunmobile/datasource/readers/read_log.dart';
import 'package:datarunmobile/datasource/readers/row_reader.dart';
import 'package:datarunmobile/datasource/readers/teams_reader.dart';
import 'package:drift/drift.dart';

class TeamDatasource extends BaseDataSource<$TeamsTable, Team>
    implements MetaDataSource<Team> {
  @override
  String get resourceName => 'teams';

  /// The managed teams, read by [TeamsReader.managedTeams], replaced by
  /// managing team.
  @override
  Future<ChildReplace<ManagedTeam>> readChildren(
          List<Map<String, dynamic>> raw, ReadLog log) async =>
      ChildReplace(
          TeamsReader.managedTeams(raw, log),
          (managed) => replaceChildren(
              db.managedTeams, (team) => team.managedBy, managed));

  @override
  TeamsCompanion readRow(RowReader row) => TeamsReader.read(row);

  @override
  Future<void> disableStale(List<Object> liveIds) async {
    await (db.update(table)
          ..where((t) => t.columnsByName['id']!.isNotIn(liveIds)))
        .write(RawValuesInsertable({
      'disabled': Variable<bool>(true),
    }));
  }

  @override
  $TeamsTable get table => db.teams;
}
