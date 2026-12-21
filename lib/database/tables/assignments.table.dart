import 'package:datarunmobile/database/tables/tables.dart';
import 'package:drift/drift.dart';

class Assignments extends Table with BaseTableMixin {
  @ReferenceName("activityAssignments")
  TextColumn get activity => text().references(Activities, #id)();

  @ReferenceName("teamAssignments")
  TextColumn get team => text().references(Teams, #id)();

  @ReferenceName("ouAssignments")
  TextColumn get orgUnit => text().references(OrgUnits, #id)();

  BoolColumn get disabled => boolean().nullable()();
}
