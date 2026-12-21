import 'dart:convert';
import 'dart:io';

import 'package:datarunmobile/database/app_database.dart';
import 'package:drift/drift.dart' show Value, Variable;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  for (final sourceVersion in [3, 4, 5, 6]) {
    test('schema $sourceVersion migrates to 11 without losing cached work',
        () async {
      final database = _openProductionDatabase(sourceVersion: sourceVersion);
      addTearDown(database.close);

      final version = await database
          .customSelect('PRAGMA user_version;')
          .map((row) => row.read<int>('user_version'))
          .getSingle();

      expect(version, 11);

      final actualTables = await _tableNames(database);
      for (final table in database.allTables) {
        expect(actualTables, contains(table.actualTableName));

        final actualColumns =
            await _columnNames(database, table.actualTableName);
        expect(
          actualColumns,
          containsAll(table.$columns.map((column) => column.name)),
          reason: 'Missing schema-5 column in ${table.actualTableName}',
        );
      }

      final submission = await (database.select(database.dataInstances)
            ..where((row) => row.id.equals('submission-1')))
          .getSingle();
      expect(submission.formData, {
        'repeat': [
          {'value': 'preserved'}
        ],
      });
      expect(submission.finishedEntryTime, isNull);

      final summary = await (database.select(database.syncSummaries)
            ..where((row) => row.entity.equals('forms')))
          .getSingle();
      expect(summary.lastSuccessfulSync, isNull);

      expect(actualTables, isNot(contains('data_values')));
      expect(actualTables, isNot(contains('repeat_instances')));
      expect(actualTables, isNot(contains('data_elements')));
      expect(actualTables, contains('metadata_submissions'));
      expect(actualTables, contains('reference_entries'));
      expect(
        await _columnNames(database, 'reference_entries'),
        {
          'uid',
          'org_unit_uid',
          'display_name',
          'added_on_phone',
          'definition_sent_date',
        },
      );
      expect(
        await _indexColumns(
          database,
          'reference_entry_scope_name_idx',
        ),
        ['org_unit_uid', 'display_name'],
      );
      expect(
        await database
            .customSelect('SELECT count(*) AS count FROM metadata_submissions;')
            .map((row) => row.read<int>('count'))
            .getSingle(),
        1,
      );
      expect(actualTables, isNot(contains('assignment_manifests')));
      expect(actualTables, isNot(contains('party_sets')));
      expect(actualTables, isNot(contains('parties')));
      await _expectManagedTeamKeptWithoutUid(database);
    });
  }

  test('schema 7, as this branch creates it, migrates to 11', () async {
    final schema =
        File('test/fixtures/database/schema_v7.sql').readAsStringSync();
    final database = AppDatabase(
      executor: NativeDatabase.memory(setup: (rawDatabase) {
        rawDatabase.execute(schema);
        rawDatabase.execute(_schema7Rows);
        rawDatabase.execute('PRAGMA user_version = 7;');
      }),
      userId: 'migration-test-user',
    );
    addTearDown(database.close);

    await _expectCurrentSchemaAsNewInstall(database);
    await _expectManagedTeamKeptWithoutUid(database);
  });

  // drift writes user_version = 8 after the step, in a separate statement.
  // A start killed between the two leaves the uid column at version 7; so
  // does a downgrade to 6.1.2, which sets user_version back to 7 and keeps
  // the column. The next start runs the step again.
  test('schema 7 with the uid column already added migrates to 11', () async {
    final schema =
        File('test/fixtures/database/schema_v7.sql').readAsStringSync();
    final database = AppDatabase(
      executor: NativeDatabase.memory(setup: (rawDatabase) {
        rawDatabase.execute(schema);
        rawDatabase.execute(_schema7Rows);
        rawDatabase.execute('ALTER TABLE managed_teams ADD COLUMN uid TEXT;');
        rawDatabase.execute("UPDATE managed_teams SET uid = 'Tm573000001';");
        rawDatabase.execute('PRAGMA user_version = 7;');
      }),
      userId: 'migration-test-user',
    );
    addTearDown(database.close);

    await _expectCurrentSchemaAsNewInstall(database);
    final managed = await database.select(database.managedTeams).getSingle();
    expect(managed.id, '01JFZ573000000000000000000');
    expect(managed.uid, 'Tm573000001', reason: 'a stored uid is kept');
  });

  test('the schema-8 step runs twice on one database file', () async {
    final directory = Directory.systemTemp.createTempSync('schema8_rerun_');
    addTearDown(() => directory.deleteSync(recursive: true));
    final file = File('${directory.path}/app.sqlite');
    final schema =
        File('test/fixtures/database/schema_v7.sql').readAsStringSync();

    final first = AppDatabase(
      executor: NativeDatabase(file, setup: (rawDatabase) {
        rawDatabase.execute(schema);
        rawDatabase.execute(_schema7Rows);
        rawDatabase.execute('PRAGMA user_version = 7;');
      }),
      userId: 'migration-test-user',
    );
    await _expectCurrentSchemaAsNewInstall(first);
    // As the team sync stores it.
    await first
        .customStatement("UPDATE managed_teams SET uid = 'Tm573000001';");
    await first.close();

    // Back at version 7 with the column kept, as a kill or a downgrade
    // leaves it; this open runs the step a second time.
    final second = AppDatabase(
      executor: NativeDatabase(file, setup: (rawDatabase) {
        rawDatabase.execute('PRAGMA user_version = 7;');
      }),
      userId: 'migration-test-user',
    );
    addTearDown(second.close);

    await _expectCurrentSchemaAsNewInstall(second);
    final managed = await second.select(second.managedTeams).getSingle();
    expect(managed.code, '573');
    expect(managed.uid, 'Tm573000001', reason: 'a stored uid is kept');
  });

  // drift writes the new user_version after the whole upgrade, in a separate
  // statement. A start killed before it, or a downgrade that sets
  // user_version back, leaves every step's change at the old version; the
  // next start runs every step from that version again.
  for (final sourceVersion in [3, 4, 5, 6, 7, 8, 9, 10]) {
    test(
        'the upgrade from schema $sourceVersion runs twice on one database '
        'file',
        () => _expectUpgradeRunsTwice(sourceVersion, setBackTo: sourceVersion));
  }

  // No schema 1 or 2 database is kept; the upgraded schema-3 file set back
  // to 1 runs the schema-2 and schema-3 steps again too.
  test('every upgrade step runs twice on one database file',
      () => _expectUpgradeRunsTwice(3, setBackTo: 1));

  test("schema 8 migrates to 11: a stored entry counts as the server's",
      () async {
    final database = AppDatabase(
      executor: NativeDatabase.memory(setup: _schema8Setup()),
      userId: 'migration-test-user',
    );
    addTearDown(database.close);

    await _expectCurrentSchemaAsNewInstall(database);
    final entry = await database.select(database.referenceEntries).getSingle();
    expect(entry.uid, 'stored00001');
    expect(entry.displayName, 'Stored Entry');
    expect(entry.addedOnPhone, isNull,
        reason: 'stored before 6.1.3: unknown, treated as the server list');
    expect(entry.definitionSentDate, isNull);
  });

  // drift writes user_version = 9 after the step, in a separate statement.
  // A start killed between the two, or a downgrade that sets user_version
  // back to 8, leaves the column at version 8 with its markers.
  test('schema 8 with the marker column already added migrates to 11',
      () async {
    final database = AppDatabase(
      executor: NativeDatabase.memory(setup: (rawDatabase) {
        _schema8Setup()(rawDatabase);
        rawDatabase.execute('ALTER TABLE reference_entries '
            'ADD COLUMN added_on_phone INTEGER NULL '
            'CHECK ("added_on_phone" IN (0, 1));');
        rawDatabase.execute('UPDATE reference_entries SET added_on_phone = 1 '
            "WHERE uid = 'stored00001';");
        rawDatabase.execute('PRAGMA user_version = 8;');
      }),
      userId: 'migration-test-user',
    );
    addTearDown(database.close);

    await _expectCurrentSchemaAsNewInstall(database);
    final entry = await database.select(database.referenceEntries).getSingle();
    expect(entry.addedOnPhone, isTrue, reason: 'a stored marker is kept');
  });

  test('the schema-9 step runs twice on one database file', () async {
    final directory = Directory.systemTemp.createTempSync('schema9_rerun_');
    addTearDown(() => directory.deleteSync(recursive: true));
    final file = File('${directory.path}/app.sqlite');

    final first = AppDatabase(
      executor: NativeDatabase(file, setup: _schema8Setup()),
      userId: 'migration-test-user',
    );
    await _expectCurrentSchemaAsNewInstall(first);
    // As the list field stores an entry added on the phone.
    await first.into(first.referenceEntries).insert(
          ReferenceEntriesCompanion.insert(
            uid: 'added000001',
            orgUnitUid: 'village0001',
            displayName: 'Added Entry',
            addedOnPhone: const Value(true),
          ),
        );
    await first.close();

    final second = AppDatabase(
      executor: NativeDatabase(file, setup: (rawDatabase) {
        rawDatabase.execute('PRAGMA user_version = 8;');
      }),
      userId: 'migration-test-user',
    );
    addTearDown(second.close);

    await _expectCurrentSchemaAsNewInstall(second);
    final markers = {
      for (final entry in await second.select(second.referenceEntries).get())
        entry.uid: entry.addedOnPhone,
    };
    expect(markers, {'stored00001': null, 'added000001': true});
  });

  test(
      'schema 9 migrates to 11: an entry added on this phone that a record '
      'a send dated holds takes the earliest such date; every other entry '
      'stays without one', () async {
    final database = AppDatabase(
      executor: NativeDatabase.memory(setup: _schema9Setup()),
      userId: 'migration-test-user',
    );
    addTearDown(database.close);

    await _expectCurrentSchemaAsNewInstall(database);
    expect(await _definitionSentDates(database), {
      'stored00001': null, // the server's: it never moves
      'added000001': DateTime.utc(2026, 12, 2, 8), // the earlier of two
      'added000002': null, // only a record never sent holds it
      'added000003': null, // nothing holds it
      'added000004': DateTime.utc(2026, 12, 4, 8), // a deleted record's row
    });
    final markers = {
      for (final entry
          in await database.select(database.referenceEntries).get())
        entry.uid: entry.addedOnPhone,
    };
    expect(markers, {
      'stored00001': null,
      'added000001': true,
      'added000002': true,
      'added000003': true,
      'added000004': true,
    }, reason: 'the markers are kept as they were');
  });

  // drift writes user_version = 10 after the step, in a separate statement.
  // A start killed between the two, or a downgrade that sets user_version
  // back to 9, leaves the column at version 9 with the dates sends wrote.
  test(
      'schema 9 with the date column already added keeps a stored date and '
      'dates only the entries without one', () async {
    final database = AppDatabase(
      executor: NativeDatabase.memory(setup: (rawDatabase) {
        _schema9Setup()(rawDatabase);
        rawDatabase.execute('ALTER TABLE reference_entries '
            'ADD COLUMN definition_sent_date TEXT NULL;');
        rawDatabase.execute('UPDATE reference_entries '
            "SET definition_sent_date = '2026-11-30T08:00:00.000Z' "
            "WHERE uid = 'added000001';");
        rawDatabase.execute('PRAGMA user_version = 9;');
      }),
      userId: 'migration-test-user',
    );
    addTearDown(database.close);

    await _expectCurrentSchemaAsNewInstall(database);
    expect(await _definitionSentDates(database), {
      'stored00001': null,
      'added000001': DateTime.utc(2026, 11, 30, 8),
      'added000002': null,
      'added000003': null,
      'added000004': DateTime.utc(2026, 12, 4, 8),
    });
  });

  test('the schema-10 step runs twice on one database file', () async {
    final directory = Directory.systemTemp.createTempSync('schema10_rerun_');
    addTearDown(() => directory.deleteSync(recursive: true));
    final file = File('${directory.path}/app.sqlite');

    final first = AppDatabase(
      executor: NativeDatabase(file, setup: _schema9Setup()),
      userId: 'migration-test-user',
    );
    await _expectCurrentSchemaAsNewInstall(first);
    // As a send dates the entry its upload defines.
    await (first.update(first.referenceEntries)
          ..where((row) => row.uid.equals('added000002')))
        .write(ReferenceEntriesCompanion(
            definitionSentDate: Value(DateTime.utc(2026, 12, 5, 8))));
    final dated = await _definitionSentDates(first);
    await first.close();

    final second = AppDatabase(
      executor: NativeDatabase(file, setup: (rawDatabase) {
        rawDatabase.execute('PRAGMA user_version = 9;');
      }),
      userId: 'migration-test-user',
    );
    addTearDown(second.close);

    await _expectCurrentSchemaAsNewInstall(second);
    expect(await _definitionSentDates(second), dated);
    expect(dated, {
      'stored00001': null,
      'added000001': DateTime.utc(2026, 12, 2, 8),
      'added000002': DateTime.utc(2026, 12, 5, 8),
      'added000003': null,
      'added000004': DateTime.utc(2026, 12, 4, 8),
    });
  });

  // Every value the stored rows hold in a column the current schema keeps
  // survives the upgrade, row for row, from every database the app may
  // find: each schema's own, and the one app 6.1.2 wrote.
  // Each upgrade also runs a second time on the upgraded file, set back to
  // its old version, as a start killed before drift writes the new version
  // leaves it.
  for (final sourceVersion in [3, 4, 5, 6, 7, 8, 9, 10]) {
    test(
        'the upgrade from schema $sourceVersion keeps every value of the '
        'columns it keeps, run once or twice',
        () => _expectUpgradeKeepsValues(_setupFor(sourceVersion),
            setBackTo: sourceVersion));
  }

  test(
      "the upgrade of app 6.1.2's database keeps every value of the columns "
      'it keeps, run once or twice', () {
    final dump = File('test/fixtures/database/app_6.1.2_schema_v7.sql')
        .readAsStringSync();
    return _expectUpgradeKeepsValues((rawDatabase) {
      rawDatabase.execute(dump);
      rawDatabase.execute('PRAGMA user_version = 7;');
    }, setBackTo: 7);
  });

  // Schema 11's rebuilds and drops free pages the file keeps (review C2:
  // 7 to 23 % of six real databases); the upgrade gives them back once.
  for (final sourceVersion in [3, 7, 10]) {
    test(
        'the upgrade from schema $sourceVersion to 11 leaves no free page in '
        'the file', () async {
      final directory = Directory.systemTemp.createTempSync('upgrade_vacuum_');
      addTearDown(() => directory.deleteSync(recursive: true));
      final database = AppDatabase(
        executor: NativeDatabase(File('${directory.path}/app.sqlite'),
            setup: _setupFor(sourceVersion)),
        userId: 'migration-test-user',
      );
      addTearDown(database.close);

      await _expectCurrentSchemaAsNewInstall(database);
      expect(
        await database
            .customSelect('PRAGMA freelist_count;')
            .map((row) => row.read<int>('freelist_count'))
            .getSingle(),
        0,
      );
    });
  }

  test('schema 3 upgrade preserves populated unowned party tables', () async {
    final database = _openProductionDatabase(
      sourceVersion: 3,
      additionalSetup: '''
        CREATE TABLE party_sets (
          id TEXT NOT NULL PRIMARY KEY,
          name TEXT NOT NULL
        );
        INSERT INTO party_sets (id, name)
        VALUES ('legacy-party-set', 'Preserved');
      ''',
    );
    addTearDown(database.close);

    final version = await database
        .customSelect('PRAGMA user_version;')
        .map((row) => row.read<int>('user_version'))
        .getSingle();
    final partySet = await database.customSelect(
      'SELECT id, name FROM party_sets WHERE id = ?',
      variables: [const Variable('legacy-party-set')],
    ).getSingle();

    expect(version, 11);
    expect(partySet.read<String>('name'), 'Preserved');
  });
}

/// Upgrades a database at [sourceVersion] to 11 and stores what the syncs
/// store, sets user_version back to [setBackTo] with every change kept, and
/// opens it again: it opens at 11, every table as a new install creates it,
/// every row kept.
Future<void> _expectUpgradeRunsTwice(
  int sourceVersion, {
  required int setBackTo,
}) async {
  final directory = Directory.systemTemp.createTempSync('upgrade_rerun_');
  addTearDown(() => directory.deleteSync(recursive: true));
  final file = File('${directory.path}/app.sqlite');

  final first = AppDatabase(
    executor: NativeDatabase(
      file,
      setup: _setupFor(sourceVersion),
    ),
    userId: 'migration-test-user',
  );
  await _expectCurrentSchemaAsNewInstall(first);
  // As the team sync and the household list sync store them.
  await first.customStatement("UPDATE managed_teams SET uid = 'Tm573000001';");
  await first.into(first.referenceEntries).insert(
        ReferenceEntriesCompanion.insert(
          uid: 'house000001',
          orgUnitUid: 'village0001',
          displayName: 'Household 1',
        ),
      );
  await first.close();

  // Back at the old version with every change kept; this open runs the
  // steps from that version a second time.
  final second = AppDatabase(
    executor: NativeDatabase(file, setup: (rawDatabase) {
      rawDatabase.execute('PRAGMA user_version = $setBackTo;');
    }),
    userId: 'migration-test-user',
  );
  addTearDown(second.close);

  await _expectCurrentSchemaAsNewInstall(second);
  expect(
    await _indexColumns(second, 'reference_entry_scope_name_idx'),
    ['org_unit_uid', 'display_name'],
  );
  final managed = await second.select(second.managedTeams).getSingle();
  expect(managed.id, '01JFZ573000000000000000000');
  expect(managed.code, '573');
  expect(managed.uid, 'Tm573000001', reason: 'a stored uid is kept');
  final entry = await (second.select(second.referenceEntries)
        ..where((row) => row.uid.equals('house000001')))
      .getSingle();
  expect(entry.displayName, 'Household 1', reason: 'a stored entry is kept');
  if (sourceVersion < 7) {
    final submission = await (second.select(second.dataInstances)
          ..where((row) => row.id.equals('submission-1')))
        .getSingle();
    expect(submission.formData, {
      'repeat': [
        {'value': 'preserved'}
      ],
    });
  }
}

AppDatabase _openProductionDatabase({
  required int sourceVersion,
  String? additionalSetup,
}) {
  return AppDatabase(
    executor: NativeDatabase.memory(
      setup: _productionSetup(sourceVersion, additionalSetup: additionalSetup),
    ),
    userId: 'migration-test-user',
  );
}

/// Writes the observed production schema 3, moved forward to [sourceVersion]
/// as that version's app left it, with synthetic rows.
DatabaseSetup _productionSetup(
  int sourceVersion, {
  String? additionalSetup,
}) {
  assert(sourceVersion >= 3 && sourceVersion <= 6);
  final schema =
      File('test/fixtures/database/schema_v3.sql').readAsStringSync();
  return (rawDatabase) {
    rawDatabase.execute(schema);
    if (sourceVersion >= 4) {
      rawDatabase.execute(
        'ALTER TABLE sync_summaries '
        'ADD COLUMN last_successful_sync TEXT NULL;',
      );
    }
    if (additionalSetup != null) {
      rawDatabase.execute(additionalSetup);
    }
    rawDatabase.execute(_syntheticProductionRows);
    if (sourceVersion >= 5) {
      rawDatabase.execute('DROP TABLE data_values;');
      rawDatabase.execute('DROP TABLE repeat_instances;');
    }
    if (sourceVersion >= 6) {
      rawDatabase.execute('DROP TABLE data_elements;');
    }
    rawDatabase.execute('PRAGMA user_version = $sourceVersion;');
  };
}

/// Writes schema 7 as this branch creates it, with synthetic rows.
DatabaseSetup _schema7Setup() {
  final schema =
      File('test/fixtures/database/schema_v7.sql').readAsStringSync();
  return (rawDatabase) {
    rawDatabase.execute(schema);
    rawDatabase.execute(_schema7Rows);
    rawDatabase.execute('PRAGMA user_version = 7;');
  };
}

/// Writes schema 8 as this branch creates it, with synthetic rows and one
/// stored list entry.
DatabaseSetup _schema8Setup() {
  final schema =
      File('test/fixtures/database/schema_v8.sql').readAsStringSync();
  return (rawDatabase) {
    rawDatabase.execute(schema);
    rawDatabase.execute(_schema7Rows);
    rawDatabase.execute('INSERT INTO reference_entries '
        '(uid, org_unit_uid, display_name) '
        "VALUES ('stored00001', 'village0001', 'Stored Entry');");
    rawDatabase.execute('PRAGMA user_version = 8;');
  };
}

/// Writes schema 9 as this branch creates it, with synthetic rows: list
/// entries, one of the server's and four added on this phone, and records,
/// sent (dated) or not, that hold them, in rows and nested rows.
DatabaseSetup _schema9Setup() {
  final schema =
      File('test/fixtures/database/schema_v9.sql').readAsStringSync();
  return (rawDatabase) {
    rawDatabase.execute(schema);
    rawDatabase.execute(_schema7Rows);
    rawDatabase.execute(_schema9Rows);
    rawDatabase.execute('PRAGMA user_version = 9;');
  };
}

/// A database at [sourceVersion] as that version's app left it, with
/// synthetic rows.
DatabaseSetup _setupFor(int sourceVersion) => switch (sourceVersion) {
      7 => _schema7Setup(),
      8 => _schema8Setup(),
      9 => _schema9Setup(),
      10 => _schema10Setup(),
      _ => _productionSetup(sourceVersion),
    };

/// Writes schema 10 as this branch creates it, with synthetic rows: schema
/// 7's, and a row in every table, every column of it holding a value.
DatabaseSetup _schema10Setup() {
  final schema =
      File('test/fixtures/database/schema_v10.sql').readAsStringSync();
  return (rawDatabase) {
    rawDatabase.execute(schema);
    rawDatabase.execute(_schema7Rows);
    rawDatabase.execute(_schema10Rows);
    rawDatabase.execute('PRAGMA user_version = 10;');
  };
}

/// Opens the database [setup] writes, which upgrades it, and expects every
/// value its rows held, in every column of a table the current schema still
/// has, the column kept too, to be there after the upgrade, row for row
/// (but the sync summaries of the resources schema 11 no longer syncs);
/// then sets it back to [setBackTo] with every change kept and opens it
/// again, which runs the steps again: the same values.
Future<void> _expectUpgradeKeepsValues(
  DatabaseSetup setup, {
  required int setBackTo,
}) async {
  final created =
      AppDatabase(executor: NativeDatabase.memory(), userId: 'created');
  addTearDown(created.close);
  final kept = {
    for (final table in created.allTables)
      table.actualTableName: {
        for (final column in table.$columns) column.name,
      },
  };

  final directory = Directory.systemTemp.createTempSync('upgrade_values_');
  addTearDown(() => directory.deleteSync(recursive: true));
  final file = File('${directory.path}/app.sqlite');
  final before = <String, List<String>>{};
  final first = AppDatabase(
    executor: NativeDatabase(file, setup: (rawDatabase) {
      setup(rawDatabase);
      for (final MapEntry(key: table, value: columns) in kept.entries) {
        final stored = {
          for (final row in rawDatabase.select('PRAGMA table_info("$table");'))
            row['name'] as String,
        }.intersection(columns);
        if (stored.isEmpty) continue;
        // The sync summaries of the resources no longer synced go.
        final rows = rawDatabase.select(
            'SELECT ${stored.map((name) => '"$name"').join(', ')} '
            'FROM "$table"'
            '${table == 'sync_summaries' ? " WHERE entity NOT IN "
                "(${_resourcesDroppedIn11.map((name) => "'$name'").join(', ')})" : ''};');
        before[table] = _sortedRows(rows.map(Map<String, Object?>.of));
      }
    }),
    userId: 'migration-test-user',
  );
  await _expectCurrentSchemaAsNewInstall(first);
  expect(before, isNotEmpty);
  await _expectValues(first, before);
  await first.close();

  final second = AppDatabase(
    executor: NativeDatabase(file, setup: (rawDatabase) {
      rawDatabase.execute('PRAGMA user_version = $setBackTo;');
    }),
    userId: 'migration-test-user',
  );
  addTearDown(second.close);
  await _expectCurrentSchemaAsNewInstall(second);
  await _expectValues(second, before);
}

/// Every row of [before] (by table, each row's values by column, as JSON)
/// is in [database], with those values.
Future<void> _expectValues(
  AppDatabase database,
  Map<String, List<String>> before,
) async {
  for (final MapEntry(key: table, value: rows) in before.entries) {
    final columns = (jsonDecode(rows.isEmpty ? '{}' : rows.first) as Map)
        .keys
        .cast<String>();
    final after = rows.isEmpty
        ? const <String>[]
        : _sortedRows((await database
                .customSelect(
                    'SELECT ${columns.map((name) => '"$name"').join(', ')} '
                    'FROM "$table";')
                .get())
            .map((row) => row.data));
    expect(after, rows, reason: '$table keeps its rows and their values');
  }
}

/// [rows] as JSON texts, each with its columns in name order, sorted.
List<String> _sortedRows(Iterable<Map<String, Object?>> rows) => [
      for (final row in rows)
        jsonEncode({
          for (final name in row.keys.toList()..sort()) name: row[name],
        }),
    ]..sort();

/// Each list entry's [ReferenceEntry.definitionSentDate], by uid, in UTC.
Future<Map<String, DateTime?>> _definitionSentDates(
        AppDatabase database) async =>
    {
      for (final entry
          in await database.select(database.referenceEntries).get())
        entry.uid: entry.definitionSentDate?.toUtc(),
    };

Future<Set<String>> _tableNames(AppDatabase database) async {
  final rows = await database.customSelect('''
    SELECT name
    FROM sqlite_schema
    WHERE type = 'table' AND name NOT LIKE 'sqlite_%';
  ''').get();
  return rows.map((row) => row.read<String>('name')).toSet();
}

Future<Set<String>> _columnNames(
  AppDatabase database,
  String tableName,
) async {
  final rows = await database
      .customSelect('PRAGMA table_info("${tableName.replaceAll('"', '""')}");')
      .get();
  return rows.map((row) => row.read<String>('name')).toSet();
}

/// Each column's name, type, nullability and key, as SQLite reports it.
Future<Set<String>> _columnShapes(
  AppDatabase database,
  String tableName,
) async {
  final rows = await database
      .customSelect('PRAGMA table_info("${tableName.replaceAll('"', '""')}");')
      .get();
  return {
    for (final row in rows)
      [
        row.read<String>('name'),
        row.read<String>('type'),
        row.read<int>('notnull'),
        row.read<int>('pk'),
      ].join(' '),
  };
}

/// The database opens at version 11, every table as a new install creates it,
/// and holds nothing schema 11 drops.
Future<void> _expectCurrentSchemaAsNewInstall(AppDatabase database) async {
  final created =
      AppDatabase(executor: NativeDatabase.memory(), userId: 'created');
  addTearDown(created.close);

  final version = await database
      .customSelect('PRAGMA user_version;')
      .map((row) => row.read<int>('user_version'))
      .getSingle();
  expect(version, 11);
  final tables = await _tableNames(database);
  for (final dropped in _droppedIn11) {
    expect(tables, isNot(contains(dropped)), reason: 'schema 11 drops it');
  }
  expect(
    await database
        .customSelect('SELECT entity FROM sync_summaries;')
        .map((row) => row.read<String>('entity'))
        .get(),
    isNot(anyOf(_resourcesDroppedIn11.map(contains).toList())),
    reason: 'the sync summaries of the resources no longer synced go',
  );
  for (final MapEntry(key: table, value: columns)
      in _columnsDroppedIn11.entries) {
    final stored = await _columnNames(database, table);
    for (final column in columns) {
      expect(stored, isNot(contains(column)),
          reason: 'schema 11 drops $table.$column');
    }
  }
  for (final table in database.allTables) {
    expect(
      await _columnShapes(database, table.actualTableName),
      await _columnShapes(created, table.actualTableName),
      reason: '${table.actualTableName} as a new install creates it',
    );
    expect(
      await _indexShapes(database, table.actualTableName),
      await _indexShapes(created, table.actualTableName),
      reason: "${table.actualTableName}'s indexes as a new install's",
    );
    expect(
      await _foreignKeys(database, table.actualTableName),
      await _foreignKeys(created, table.actualTableName),
      reason: "${table.actualTableName}'s foreign keys as a new install's",
    );
  }
}

/// Each foreign key of [tableName]: its column, the table and column it
/// names, and its actions.
Future<Set<String>> _foreignKeys(AppDatabase database, String tableName) async {
  final keys = await database
      .customSelect(
          'PRAGMA foreign_key_list("${tableName.replaceAll('"', '""')}");')
      .get();
  return {
    for (final key in keys)
      [
        key.read<String>('from'),
        key.read<String>('table'),
        key.readNullable<String>('to'),
        key.read<String>('on_update'),
        key.read<String>('on_delete'),
      ].join(' '),
  };
}

/// Each index [tableName] has, by its name, its columns and whether it is
/// unique; those SQLite makes for a table's own constraints included.
Future<Set<String>> _indexShapes(
  AppDatabase database,
  String tableName,
) async {
  final indexes = await database
      .customSelect('PRAGMA index_list("${tableName.replaceAll('"', '""')}");')
      .get();
  return {
    for (final index in indexes)
      [
        // SQLite numbers its own indexes in creation order; their columns
        // name them.
        if (index.read<String>('origin') == 'c') index.read<String>('name'),
        index.read<int>('unique'),
        ...await _indexColumns(database, index.read<String>('name')),
      ].join(' '),
  };
}

/// A managed team stored before schema 8 keeps its row; its uid stays empty
/// until the next team sync replaces the managed teams.
Future<void> _expectManagedTeamKeptWithoutUid(AppDatabase database) async {
  final shapes = await _columnShapes(database, 'managed_teams');
  expect(shapes, contains('uid TEXT 0 0'));

  final managed = await database.select(database.managedTeams).getSingle();
  expect(managed.id, '01JFZ573000000000000000000');
  expect(managed.code, '573');
  expect(managed.activity, 'activity-1');
  expect(managed.managedBy, 'team-1');
  expect(managed.uid, isNull);
}

Future<List<String>> _indexColumns(
  AppDatabase database,
  String indexName,
) async {
  final rows = await database
      .customSelect('PRAGMA index_info("${indexName.replaceAll('"', '""')}");')
      .get();
  return rows.map((row) => row.read<String>('name')).toList();
}

/// The tables schema 11 drops, and the resources whose sync summaries go
/// with them: the app no longer syncs or reads them (C2). Written out, not
/// read from AppDatabase, so a name left out there fails here.
const _droppedIn11 = {
  'ou_levels',
  'user_form_permissions',
  'projects',
  'users',
};
const _resourcesDroppedIn11 = {'ouLevels', 'formPermissions', 'projects'};

/// The columns schema 11 drops, by table: nothing reads them (C2). Their
/// tables are rebuilt without them.
const _columnsDroppedIn11 = {
  'activities': {'project', 'translations'},
  'org_units': {'translations'},
  'data_option_sets': {
    'translations',
    'name',
    'code',
    'label',
    'display_name',
  },
  'data_options': {'translations', 'display_name'},
  'assignments': {
    'instance_date',
    'sync_state',
    'status',
    'completed_date',
    'updated_at_client',
  },
  'form_templates': {'version_uid', 'version_number'},
  'form_template_versions': {'options'},
};

const _syntheticProductionRows = '''
INSERT INTO org_units (id, translations, name, path, level)
VALUES ('org-1', '{}', 'Org unit', '/org-1', 1);
INSERT INTO projects (id, translations, name)
VALUES ('project-1', '{}', 'Project');
INSERT INTO activities (id, translations, name, project)
VALUES ('activity-1', '{}', 'Activity', 'project-1');
INSERT INTO teams (id, activity)
VALUES ('team-1', 'activity-1');
INSERT INTO managed_teams (id, code, activity, managed_by)
VALUES ('01JFZ573000000000000000000', '573', 'activity-1', 'team-1');
INSERT INTO assignments (id, activity, team, org_unit, sync_state)
VALUES ('assignment-1', 'activity-1', 'team-1', 'org-1', 'synced');
INSERT INTO form_templates (id, version_uid, version_number, name)
VALUES ('form-1', 'version-1', 1, 'Form');
INSERT INTO assignment_forms (assignment, form, can_add_submissions)
VALUES ('assignment-1', 'form-1', 1);
INSERT INTO form_template_versions
  (id, template, version_number, fields, sections, options)
VALUES ('version-1', 'form-1', 1, '[]', '[]', '[]');
INSERT INTO data_elements (id, translations, name, type)
VALUES ('element-1', '{}', 'Legacy value', 'TEXT');
INSERT INTO data_instances
  (id, deleted, form_template, template_version, assignment,
   start_entry_time, form_data, sync_state, is_to_update)
VALUES
  ('submission-1', 0, 'form-1', 'version-1', 'assignment-1',
   '2026-01-01T00:00:00.000Z',
   '{"repeat":[{"value":"preserved"}]}', 'draft', 0);
INSERT INTO repeat_instances
  (id, submission, template_path, repeat_index)
VALUES ('legacy-repeat-1', 'submission-1', 'repeat', 1);
INSERT INTO data_values
  (id, data_element, data_instance, value)
VALUES ('legacy-value-1', 'element-1', 'submission-1', 'obsolete');
INSERT INTO sync_summaries (entity, success_count, failure_count)
VALUES ('forms', 1, 0);
INSERT INTO metadata_submissions
  (id, resource_type, metadata_schema, serial_number, version, resource_id)
VALUES ('legacy-metadata-1', 'legacy', 'legacy', 1, 1, 'resource-1');
''';

const _schema7Rows = '''
INSERT INTO projects (id, translations, name)
VALUES ('project-1', '{}', 'Project');
INSERT INTO activities (id, translations, name, project)
VALUES ('activity-1', '{}', 'Activity', 'project-1');
INSERT INTO teams (id, activity)
VALUES ('team-1', 'activity-1');
INSERT INTO managed_teams (id, code, activity, managed_by)
VALUES ('01JFZ573000000000000000000', '573', 'activity-1', 'team-1');
''';

const _schema9Rows = '''
INSERT INTO org_units (id, translations, name, path, level)
VALUES ('village0001', '[]', 'Village One', ',village0001', 1);
INSERT INTO assignments (id, activity, team, org_unit, sync_state)
VALUES ('assignment1', 'activity-1', 'team-1', 'village0001', 'synced');
INSERT INTO form_templates (id, version_uid, version_number, name)
VALUES ('form-1', 'version-1', 1, 'Form');
INSERT INTO form_template_versions
  (id, template, version_number, fields, sections, options)
VALUES ('version-1', 'form-1', 1, '[]', '[]', '[]');
INSERT INTO reference_entries (uid, org_unit_uid, display_name, added_on_phone)
VALUES
  ('stored00001', 'village0001', 'Stored Entry', NULL),
  ('added000001', 'village0001', 'Sent Twice', 1),
  ('added000002', 'village0001', 'Never Sent', 1),
  ('added000003', 'village0001', 'Nothing Holds It', 1),
  ('added000004', 'village0001', 'Deleted Record', 1);
INSERT INTO data_instances
  (id, deleted, form_template, template_version, assignment,
   start_entry_time, form_data, sync_state, last_sync_date, is_to_update)
VALUES
  ('sent0000001', 0, 'form-1', 'version-1', 'assignment1',
   '2026-12-01T07:00:00.000Z',
   '{"rows":[{"house":"added000001","members":[{"member":"stored00001"}]}]}',
   'synced', '2026-12-03T08:00:00.000Z', 1),
  ('sent0000002', 0, 'form-1', 'version-1', 'assignment1',
   '2026-12-01T07:00:00.000Z',
   '{"rows":[{"house":"added000001"}]}',
   'syncFailed', '2026-12-02T08:00:00.000Z', 0),
  ('draft000001', 0, 'form-1', 'version-1', 'assignment1',
   '2026-12-01T07:00:00.000Z',
   '{"rows":[{"house":"added000002"}]}',
   'draft', NULL, 0),
  ('deleted0001', 1, 'form-1', 'version-1', 'assignment1',
   '2026-12-01T07:00:00.000Z',
   '{"rows":[{"house":"stored00001","members":[{"member":"added000004"}]}]}',
   'synced', '2026-12-04T08:00:00.000Z', 1);
''';

/// One row or more in every table of schema 10 but the managed teams
/// (schema 7's row is there), every column holding a value: those the
/// current schema keeps must come through an upgrade as they were.
const _schema10Rows = '''
INSERT INTO users VALUES ('user0000001', '2026-12-01T00:00:00.000Z',
  '2026-11-01T00:00:00.000Z', 'user1', 'First', 'Last', '700000000',
  'user1@example.org', 'ar', 1, 'image.png', '["ROLE_USER"]', 3, 4, 5,
  '["activity001"]', '["team0000001"]', '["team0000002"]', '["group000001"]',
  '["form0000001"]');
INSERT INTO org_units VALUES
  ('region00001', '2026-12-01T00:00:00.000Z', '2026-11-01T00:00:00.000Z',
   'Region One', '{"ar":"منطقة","en":"Region One"}',
   '[{"property":"NAME","locale":"ar","value":"منطقة"}]', 'Region One', 'R1',
   ',region00001', 1, 'region00001'),
  ('village0001', '2026-12-01T00:00:00.000Z', '2026-11-01T00:00:00.000Z',
   'Village One', '{"ar":"مكان"}', '[]', 'Village One', 'V1',
   ',region00001,village0001', 2, 'region00001');
INSERT INTO ou_levels VALUES ('level000001', '2026-12-01T00:00:00.000Z',
  '2026-11-01T00:00:00.000Z', 'Level One', '{"en":"Level One"}', '[]',
  'Level One', 'L1', 1, 2);
INSERT INTO projects VALUES ('project0001', '2026-12-01T00:00:00.000Z',
  '2026-11-01T00:00:00.000Z', 'Project', '{"en":"Project"}', '[]', 'Project',
  'P1', 0);
INSERT INTO activities VALUES ('activity001', '2026-12-01T00:00:00.000Z',
  '2026-11-01T00:00:00.000Z', 'Activity', '{"en":"Activity"}', '[]',
  'Activity', 'A1', 'project0001', 0, '2026-12-01T00:00:00.000Z',
  '2026-12-31T00:00:00.000Z', 'An activity');
INSERT INTO teams VALUES ('team0000001', '2026-12-01T00:00:00.000Z',
  '2026-11-01T00:00:00.000Z', 'T1', 0, 'activity001');
INSERT INTO assignments VALUES ('assignment1', '2026-12-01T00:00:00.000Z',
  '2026-11-01T00:00:00.000Z', 'activity001', 'team0000001', 'village0001',
  '2026-12-02T00:00:00.000Z', 'synced', 'PLANNED', '2026-12-03T00:00:00.000Z',
  '2026-12-04T00:00:00.000Z', 0);
INSERT INTO form_templates VALUES ('form0000001', 'version0002', 2, 'Form',
  '{"en":"Form"}', 'A form', 0);
INSERT INTO assignment_forms VALUES ('assignment1', 'form0000001', 1, 1, 1, 0);
INSERT INTO form_template_versions VALUES
  ('version0001', 'form0000001', 1,
   '[{"id":"visit","name":"visit","type":"Text","path":"visit"}]', '[]',
   '[]'),
  ('version0002', 'form0000001', 2,
   '[{"id":"visit","name":"visit","type":"SelectOne","path":"visit","optionSet":"optionSet01"}]',
   '[]', '[]');
INSERT INTO data_option_sets VALUES ('optionSet01', '2026-12-01T00:00:00.000Z',
  '2026-11-01T00:00:00.000Z', 'Answers', '{"en":"Answers"}', '[]', 'Answers',
  'ANSWERS', '2026-12-05T00:00:00.000Z');
INSERT INTO data_options VALUES
  ('option00001', '2026-12-01T00:00:00.000Z', '2026-11-01T00:00:00.000Z',
   'Yes', '{"ar":"نعم","en":"Yes"}', '[]', 'Yes', 'yes', 'optionSet01', 1,
   '2026-12-05T00:00:00.000Z'),
  ('option00002', '2026-12-01T00:00:00.000Z', '2026-11-01T00:00:00.000Z',
   'No', '{"ar":"لا","en":"No"}', '[]', 'No', 'no', 'optionSet01', 2,
   '2026-12-05T00:00:00.000Z');
INSERT INTO data_instances VALUES ('record00001', '2026-12-06T00:00:00.000Z',
  '2026-12-05T00:00:00.000Z', 0, '2026-12-07T00:00:00.000Z', 'form0000001',
  'version0002', 'assignment1', '2026-12-05T00:00:00.000Z',
  '2026-12-05T01:00:00.000Z', '{"visit":"yes"}', '2026-12-05T02:00:00.000Z',
  'synced', '2026-12-05T03:00:00.000Z', 'sent', 1);
INSERT INTO user_form_permissions VALUES ('team0000001', 'form0000001',
  '2026-12-01T00:00:00.000Z', '2026-12-31T00:00:00.000Z', '["ADD_SUBMISSIONS"]');
INSERT INTO sync_summaries VALUES
  ('projects', '2026-12-08T00:00:00.000Z', 1, 0, '[]', '2026-12-08T00:00:00.000Z'),
  ('ouLevels', '2026-12-08T00:00:00.000Z', 1, 0, '[]', '2026-12-08T00:00:00.000Z'),
  ('formPermissions', '2026-12-08T00:00:00.000Z', 1, 0, '[]',
   '2026-12-08T00:00:00.000Z'),
  ('referenceEntries', '2026-12-08T00:00:00.000Z', 6, 0, '[]',
   '2026-12-08T00:00:00.000Z');
INSERT INTO reference_entries VALUES ('house000010', 'village0001',
  'Household 10', 1, '2026-12-05T03:00:00.000Z');
''';
