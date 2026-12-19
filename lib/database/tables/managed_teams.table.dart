import 'package:datarunmobile/database/tables/tables.dart';
import 'package:drift/drift.dart';

/// A team one of the user's own teams manages.
///
/// [id] is the server's internal id: what a Team field saves. Assignments
/// refer to the team by its [uid] (since schema 8; a row stored earlier has
/// none until the next team sync replaces the managed teams).
@TableIndex(name: 'managed_team_cod_idx', columns: {#code})
class ManagedTeams extends Table with BaseTableMixin {
  TextColumn get code => text().nullable()();

  @ReferenceName("activityManagedTeams")
  TextColumn get activity => text().references(Activities, #id)();

  @ReferenceName("managedTeams")
  TextColumn get managedBy => text().references(Teams, #id)();

  TextColumn get uid => text().nullable()();
}
