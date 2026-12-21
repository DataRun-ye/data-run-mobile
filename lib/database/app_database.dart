import 'package:datarunmobile/core/form/element_template/template.dart';
import 'package:datarunmobile/core/logging/new_app_logging.dart';
import 'package:datarunmobile/database/converters/converters.dart';
import 'package:datarunmobile/database/dao/dao.dart';
import 'package:datarunmobile/database/shared/submission_status.dart';
import 'package:datarunmobile/database/shared/sync_error.dart';
import 'package:datarunmobile/database/tables/tables.dart';
import 'package:drift/drift.dart';

part 'app_database.g.dart';

@DriftDatabase(tables: [
  OrgUnits,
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
  int get schemaVersion => 11;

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
          // Schema 2 added form_template_versions.options, which schema 11
          // drops: there is nothing left to add.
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
          if (from < 10) {
            await _addColumnIfMissing(m, referenceEntries,
                referenceEntries.definitionSentDate as GeneratedColumn);
            await _dateDefinitionsSentBefore10();
          }
          if (from < 11) {
            await _dropUnusedStorage11(m);
            await _giveFreedPagesBack();
          }
        },
      );

  /// Once, after schema 11's rebuilds and drops, which leave 7 to 23 % of a
  /// file's pages free (review C2, six real databases): VACUUM writes the
  /// file again without them. Measured on the laptop at the size of the
  /// owner's largest database (4.3 MB): 27 to 29 ms; at four times it: 100
  /// ms. It needs room for a copy of the file and no open transaction
  /// (onUpgrade runs outside one); a phone short of space keeps its file
  /// as it is, the upgrade done. VACUUM is all or nothing, and runs again
  /// with the step.
  Future<void> _giveFreedPagesBack() async {
    try {
      await customStatement('VACUUM;');
    } catch (error) {
      logWarning('Schema 11: the freed pages stay in the file: $error');
    }
  }

  /// The tables nothing read that schema 11 drops (C2): those of the
  /// resources the app no longer syncs, with the resources' sync summaries,
  /// and the users table, which nothing wrote.
  static const droppedTables11 = [
    'ou_levels',
    'user_form_permissions',
    'projects',
    'users',
  ];
  static const droppedResources11 = ['ouLevels', 'formPermissions', 'projects'];

  /// Schema 11: what the app stored and nothing read goes (C2). Every part
  /// can run again: a table is rebuilt only while it has a column its
  /// declaration dropped, and a dropped table is dropped if it exists.
  Future<void> _dropUnusedStorage11(Migrator m) async {
    // The activities' project, and its foreign key to projects; their
    // translations, written [] and read by nothing, as the places', the
    // option sets' and the options'. The option sets' name (written ''),
    // code, label and display name (with their two indexes) and the
    // options' display name: the sets keep their id and deletion only.
    await _rebuildWithoutDroppedColumns(m, activities);
    await _rebuildWithoutDroppedColumns(m, orgUnits);
    await _rebuildWithoutDroppedColumns(m, dataOptionSets);
    await _rebuildWithoutDroppedColumns(m, dataOptions);
    // The assignments' instance date, sync state, status (and its index),
    // completed date and client update time: the server sends none of
    // them, or the phone wrote a constant, and nothing reads them.
    await _rebuildWithoutDroppedColumns(m, assignments);
    // A version's own options: not read since schema 11 (03, "The
    // Consumer Contract").
    await _rebuildWithoutDroppedColumns(m, formTemplateVersions);
    // The forms' version uid and number: the household lists' sync reads
    // each form's newest stored version instead (since c5c7f3e8), and the
    // screens show a stored version's own number; the number was written
    // 0.
    await _rebuildWithoutDroppedColumns(m, formTemplates);
    for (final table in droppedTables11) {
      await m.deleteTable(table);
    }
    await customStatement(
      'DELETE FROM sync_summaries WHERE entity IN '
      '(${droppedResources11.map((_) => '?').join(', ')});',
      droppedResources11,
    );
  }

  /// Schema 10's best effort for the entries stored before it, which no
  /// send dated: an entry added on this phone that a record dated by a send
  /// (`last_sync_date`, written before its request) holds, read as the list
  /// sync's keep rule reads a record's use, takes the earliest such date; a
  /// send may have carried its definition by then. An entry whose sending
  /// record was deleted, or edited away from it, before this step cannot be
  /// known, and stays null. An entry already dated keeps its date, so the
  /// step can run again.
  ///
  /// It reads every sent record's data; it runs only when an entry to date
  /// exists. A phone that comes from 6.1.2 has none (6.1.2 marked no entry
  /// added on the phone), and so reads no record.
  Future<void> _dateDefinitionsSentBefore10() async {
    final toDate = await customSelect('''
      SELECT 1 FROM reference_entries
      WHERE added_on_phone = 1 AND definition_sent_date IS NULL
      LIMIT 1;
    ''').get();
    if (toDate.isEmpty) return;
    await customStatement('''
    WITH sent(uid, at) AS (
      SELECT value.value, min(record.last_sync_date)
      FROM data_instances AS record, json_tree(record.form_data) AS value
      WHERE record.last_sync_date IS NOT NULL
        AND json_valid(record.form_data)
        AND value.type = 'text' AND length(value.value) = 11
      GROUP BY value.value)
    UPDATE reference_entries
    SET definition_sent_date =
      (SELECT at FROM sent WHERE sent.uid = reference_entries.uid)
    WHERE added_on_phone = 1
      AND definition_sent_date IS NULL
      AND uid IN (SELECT uid FROM sent);
  ''');
  }

  /// Rebuilds [table] as this schema declares it when the stored table has a
  /// column the declaration no longer has (SQLite cannot drop a column a
  /// foreign key names, nor change a constraint): drift's alterTable makes
  /// the declared table, copies every row's kept columns into it, drops the
  /// old one, renames the new one, and makes the old table's indexes again,
  /// in one transaction. An index on a dropped column is dropped first. A
  /// table already as declared is left as it is, so the step can run again.
  Future<void> _rebuildWithoutDroppedColumns(
    Migrator m,
    TableInfo<Table, dynamic> table,
  ) async {
    final name = table.actualTableName;
    final declared = {for (final column in table.$columns) column.name};
    final stored = await _columnNamesOf(name);
    final dropped = stored.difference(declared);
    if (dropped.isEmpty) return;
    final indexes = await customSelect(
      "SELECT name FROM pragma_index_list(?) WHERE origin = 'c';",
      variables: [Variable.withString(name)],
    ).get();
    for (final index in indexes) {
      final indexName = index.read<String>('name');
      final columns = await customSelect(
        'SELECT name FROM pragma_index_info(?);',
        variables: [Variable.withString(indexName)],
      ).map((row) => row.readNullable<String>('name')).get();
      if (columns.any(dropped.contains)) {
        await customStatement('DROP INDEX IF EXISTS "$indexName";');
      }
    }
    // drift has marked TableMigration experimental since alterTable came
    // (2.x); the migration tests pin what it does here, row for row.
    // ignore: experimental_member_use
    await m.alterTable(TableMigration(table));
  }

  Future<Set<String>> _columnNamesOf(String table) async => {
        for (final row in await customSelect(
          'SELECT name FROM pragma_table_info(?);',
          variables: [Variable.withString(table)],
        ).get())
          row.read<String>('name'),
      };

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
