import 'package:datarunmobile/core/form/element_template/template.dart';
import 'package:datarunmobile/database/converters/converters.dart';
import 'package:datarunmobile/database/dao/dao.dart';
import 'package:datarunmobile/database/shared/assignment_status.dart';
import 'package:datarunmobile/database/shared/form_option.dart';
import 'package:datarunmobile/database/shared/form_permission.dart';
import 'package:datarunmobile/database/shared/submission_status.dart';
import 'package:datarunmobile/database/shared/sync_error.dart';
import 'package:datarunmobile/database/shared/translations.dart';
import 'package:datarunmobile/database/tables/tables.dart';
import 'package:drift/drift.dart';

part 'app_database.g.dart';

@DriftDatabase(tables: [
  Users,
  OrgUnits,
  OuLevels,
  Projects,
  Activities,
  Teams,
  ManagedTeams,
  Assignments,
  AssignmentForms,
  FormTemplates,
  FormTemplateVersions,
  DataOptionSets,
  DataOptions,
  DataInstances,
  FormTemplateVersions,
  UserFormPermissions,
  SyncSummaries,
  ReferenceEntries,
], daos: [
  AssignmentsDao,
  FormTemplateVersionsDao,
  DataInstancesDao,
  SyncSummariesDao,
])
class AppDatabase extends _$AppDatabase {
  AppDatabase({required QueryExecutor executor, required this.userId})
      : super(executor);

  final String userId;

  @override
  int get schemaVersion => 8;

  @override
  MigrationStrategy get migration => MigrationStrategy(
        onUpgrade: (Migrator m, int from, int to) async {
          if (from < 2) {
            await m.addColumn(formTemplateVersions,
                formTemplateVersions.options as GeneratedColumn);
          }
          if (from < 3) {
            await m.addColumn(
                dataOptions, dataOptions.deletedAt as GeneratedColumn);
            await m.addColumn(
                dataOptionSets, dataOptionSets.deletedAt as GeneratedColumn);
          }
          if (from < 4) {
            await m.addColumn(syncSummaries,
                syncSummaries.lastSuccessfulSync as GeneratedColumn);
          }
          if (from < 5) {
            await m.deleteTable('data_values');
            await m.deleteTable('repeat_instances');
          }
          if (from < 6) {
            await m.deleteTable('data_elements');
          }
          if (from < 7) {
            await m.createTable(referenceEntries);
            await m.createIndex(referenceEntryScopeNameIdx);
          }
          // SQLite has no ADD COLUMN IF NOT EXISTS, and drift writes the new
          // user_version after this step, in a separate statement. A start
          // killed between the two, or a downgrade that sets user_version
          // back to 7, leaves the column; the step then runs again.
          if (from < 8 && !await _hasColumn(managedTeams, managedTeams.uid)) {
            await m.addColumn(managedTeams, managedTeams.uid);
          }
        },
      );

  Future<bool> _hasColumn(
    TableInfo<Table, dynamic> table,
    GeneratedColumn<Object> column,
  ) async {
    final columns =
        await customSelect('PRAGMA table_info("${table.actualTableName}");')
            .get();
    return columns.any((row) => row.read<String>('name') == column.name);
  }
}
