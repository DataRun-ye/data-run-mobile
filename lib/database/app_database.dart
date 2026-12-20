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
  int get schemaVersion => 9;

  // Every step can run again. drift writes the new user_version after the
  // whole upgrade, in a separate statement; a start killed before it, or a
  // downgrade that sets user_version back, leaves the steps' changes at the
  // old version, and the next start runs every step from there again.
  // SQLite has no ADD COLUMN IF NOT EXISTS, and drift's CREATE INDEX has no
  // IF NOT EXISTS, so each step checks first; DROP TABLE IF EXISTS needs no
  // check.
  @override
  MigrationStrategy get migration => MigrationStrategy(
        onUpgrade: (Migrator m, int from, int to) async {
          if (from < 2) {
            await _addColumnIfMissing(m, formTemplateVersions,
                formTemplateVersions.options as GeneratedColumn);
          }
          if (from < 3) {
            await _addColumnIfMissing(
                m, dataOptions, dataOptions.deletedAt as GeneratedColumn);
            await _addColumnIfMissing(
                m, dataOptionSets, dataOptionSets.deletedAt as GeneratedColumn);
          }
          if (from < 4) {
            await _addColumnIfMissing(m, syncSummaries,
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
            await _createIfMissing(m, referenceEntries);
            await _createIfMissing(m, referenceEntryScopeNameIdx);
          }
          if (from < 8) {
            await _addColumnIfMissing(m, managedTeams, managedTeams.uid);
          }
          if (from < 9) {
            // Entries stored before keep null: the server's, as far as the
            // phone can tell.
            await _addColumnIfMissing(m, referenceEntries,
                referenceEntries.addedOnPhone as GeneratedColumn);
          }
        },
      );

  Future<void> _addColumnIfMissing(
    Migrator m,
    TableInfo<Table, dynamic> table,
    GeneratedColumn<Object> column,
  ) async {
    if (!await _hasColumn(table, column)) await m.addColumn(table, column);
  }

  /// Creates [entity], a table or an index, unless one of its name exists.
  Future<void> _createIfMissing(
    Migrator m,
    DatabaseSchemaEntity entity,
  ) async {
    if (!await _hasSchemaEntity(entity)) await m.create(entity);
  }

  Future<bool> _hasColumn(
    TableInfo<Table, dynamic> table,
    GeneratedColumn<Object> column,
  ) async {
    final columns =
        await customSelect('PRAGMA table_info("${table.actualTableName}");')
            .get();
    return columns.any((row) => row.read<String>('name') == column.name);
  }

  // Tables and indexes share one namespace in SQLite.
  Future<bool> _hasSchemaEntity(DatabaseSchemaEntity entity) async {
    final rows = await customSelect(
      'SELECT 1 FROM sqlite_master WHERE name = ?;',
      variables: [Variable.withString(entity.entityName)],
    ).get();
    return rows.isNotEmpty;
  }
}
