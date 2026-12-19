import 'package:datarunmobile/core/util/search_folding.dart';
import 'package:datarunmobile/database/app_database.dart';
import 'package:datarunmobile/database/shared/submission_status.dart';
import 'package:datarunmobile/database/shared/value_type.dart';
import 'package:datarunmobile/data/reference_uid.dart';
import 'package:drift/drift.dart';

class ReferenceEntryRepository {
  ReferenceEntryRepository(this._database);

  static const int maxSearchResults = 100;
  static const int maxLookupUids = 500;

  final AppDatabase _database;

  /// One scope per org unit whose assignment can add submissions to a form
  /// whose current version has a Reference field.
  ///
  /// Each distinct form version is decoded once. A user in many teams has
  /// thousands of assignment-form rows over a handful of versions, and
  /// decoding the version for every row took over a minute on a tablet.
  Future<List<ReferenceCatalogScope>> findSyncScopes() async {
    final assignments = _database.assignments;
    final assignmentForms = _database.assignmentForms;
    final formTemplates = _database.formTemplates;
    final query = _database.selectOnly(assignmentForms).join([
      innerJoin(
        assignments,
        assignments.id.equalsExp(assignmentForms.assignment),
        useColumns: false,
      ),
      innerJoin(
        formTemplates,
        formTemplates.id.equalsExp(assignmentForms.form),
        useColumns: false,
      ),
    ])
      ..addColumns([
        assignments.id,
        assignments.orgUnit,
        formTemplates.versionUid,
      ])
      ..where(
        assignmentForms.canAddSubmissions.equals(true) &
            (assignments.disabled.isNull() |
                assignments.disabled.equals(false)),
      );

    final rows = await query.get();
    final versionIds = {
      for (final row in rows) row.read(formTemplates.versionUid),
    }.whereType<String>().toSet();
    if (versionIds.isEmpty) {
      return const [];
    }
    final versions = await (_database.select(_database.formTemplateVersions)
          ..where((version) => version.id.isIn(versionIds)))
        .get();
    final referenceVersions = {
      for (final version in versions)
        if (version.fields.any((field) => field.type == ValueType.Reference))
          version.id,
    };

    final scopesByOrgUnit = <String, ReferenceCatalogScope>{};
    for (final row in rows) {
      if (!referenceVersions.contains(row.read(formTemplates.versionUid))) {
        continue;
      }
      final orgUnit = row.read(assignments.orgUnit)!;
      scopesByOrgUnit.putIfAbsent(
        orgUnit,
        () => ReferenceCatalogScope(
          assignmentUid: row.read(assignments.id)!,
          orgUnitUid: orgUnit,
        ),
      );
    }
    return scopesByOrgUnit.values.toList(growable: false);
  }

  /// Makes the phone's list for [orgUnitUid] the server's whole list for it,
  /// [entries]: names are updated, new entries added, and entries the server
  /// no longer lists are dropped, except those in [keepUids] (see
  /// [findUidsUsedByUnsentRecords]). An empty [entries] means the village has
  /// none. All or nothing; returns how many entries were dropped.
  ///
  /// [mayDrop] is asked last, inside the transaction, just before entries are
  /// dropped; when it says no, the list is refreshed and nothing is dropped.
  /// The phone has one database connection, and nothing outside a
  /// transaction reads or writes until it ends, so the answer still holds
  /// when the entries go.
  Future<int> replaceScope({
    required String orgUnitUid,
    required List<ReferenceEntry> entries,
    required Set<String> keepUids,
    bool Function()? mayDrop,
  }) async {
    for (final entry in entries) {
      if (!ReferenceUid.isValid(entry.uid)) {
        throw FormatException('Invalid Reference UID: ${entry.uid}');
      }
      if (entry.orgUnitUid != orgUnitUid) {
        throw ReferenceEntryScopeConflict(
          uid: entry.uid,
          expectedOrgUnitUid: orgUnitUid,
          actualOrgUnitUid: entry.orgUnitUid,
        );
      }
    }

    return _database.transaction(() async {
      final listed = entries.map((entry) => entry.uid).toSet();
      final uid = _database.referenceEntries.uid;
      final onPhone = (await (_database.selectOnly(_database.referenceEntries)
                ..addColumns([uid])
                ..where(
                    _database.referenceEntries.orgUnitUid.equals(orgUnitUid)))
              .map((row) => row.read(uid)!)
              .get())
          .toSet();

      // An entry new to this village must not be another village's.
      for (final chunk in _chunks(listed.difference(onPhone))) {
        final existing = await (_database.select(_database.referenceEntries)
              ..where((row) => row.uid.isIn(chunk)))
            .get();
        for (final entry in existing) {
          throw ReferenceEntryScopeConflict(
            uid: entry.uid,
            expectedOrgUnitUid: orgUnitUid,
            actualOrgUnitUid: entry.orgUnitUid,
          );
        }
      }

      await _database.batch(
        (batch) => batch.insertAllOnConflictUpdate(
          _database.referenceEntries,
          entries,
        ),
      );

      final dropped = onPhone
          .where((uid) => !listed.contains(uid) && !keepUids.contains(uid))
          .toSet();
      if (dropped.isEmpty || !(mayDrop?.call() ?? true)) return 0;
      for (final chunk in _chunks(dropped)) {
        await (_database.delete(_database.referenceEntries)
              ..where((row) => row.uid.isIn(chunk)))
            .go();
      }
      return dropped.length;
    });
  }

  /// Every text value of length 11 (a Reference UID's length) in the records
  /// on the phone not yet sent ([InstanceSyncStatus.notYetSent]), at any
  /// depth: the entries those records may use, including households added on
  /// the phone, which a list sync must keep until the record is sent. One
  /// pass over those records in SQLite; it reads no form, so a value that is
  /// not a Reference only keeps an entry that would match it anyway.
  Future<Set<String>> findUidsUsedByUnsentRecords() async {
    final states = InstanceSyncStatus.notYetSent;
    final rows = await _database.customSelect(
      'SELECT DISTINCT value.value AS uid '
      'FROM data_instances AS record, json_tree(record.form_data) AS value '
      'WHERE record.sync_state IN (${List.filled(states.length, '?').join(', ')}) '
      'AND json_valid(record.form_data) '
      "AND value.type = 'text' AND length(value.value) = 11",
      variables: [for (final state in states) Variable.withString(state.name)],
      readsFrom: {_database.dataInstances},
    ).get();
    return {for (final row in rows) row.read<String>('uid')};
  }

  Iterable<Set<String>> _chunks(Set<String> values) sync* {
    final list = values.toList(growable: false);
    for (var start = 0; start < list.length; start += maxLookupUids) {
      final end = start + maxLookupUids;
      yield list.sublist(start, end > list.length ? list.length : end).toSet();
    }
  }

  /// Names in [orgUnitUid] containing every word of [query], compared with
  /// [SearchFolding] so spelling variants match.
  ///
  /// Matching runs in Dart over the org unit's entries: one village holds a few
  /// hundred names, which avoids a stored search column and its migration.
  Future<List<ReferenceEntry>> search({
    required String orgUnitUid,
    String query = '',
    int limit = 50,
  }) async {
    final terms = SearchFolding.queryTerms(query);
    final boundedLimit = limit < 1
        ? 1
        : limit > maxSearchResults
            ? maxSearchResults
            : limit;
    final select = _database.select(_database.referenceEntries)
      ..where((row) => row.orgUnitUid.equals(orgUnitUid))
      ..orderBy([
        (row) => OrderingTerm.asc(row.displayName),
        (row) => OrderingTerm.asc(row.uid),
      ]);
    if (terms.isEmpty) {
      return (select..limit(boundedLimit)).get();
    }
    final entries = await select.get();
    return entries
        .where((entry) =>
            SearchFolding.matches(SearchFolding.fold(entry.displayName), terms))
        .take(boundedLimit)
        .toList(growable: false);
  }

  /// An entry in [orgUnitUid] whose name is [displayName] once both are
  /// folded with [SearchFolding] (spelling variants, diacritics and spaces
  /// ignored), or null. Used to offer an existing household before adding a
  /// near-identical one to the shared list.
  Future<ReferenceEntry?> findSameName({
    required String orgUnitUid,
    required String displayName,
  }) async {
    final folded = SearchFolding.fold(displayName);
    if (folded.isEmpty) return null;
    final entries = await (_database.select(_database.referenceEntries)
          ..where((row) => row.orgUnitUid.equals(orgUnitUid))
          ..orderBy([(row) => OrderingTerm.asc(row.uid)]))
        .get();
    for (final entry in entries) {
      if (SearchFolding.fold(entry.displayName) == folded) return entry;
    }
    return null;
  }

  Future<ReferenceEntry?> findInScope({
    required String uid,
    required String orgUnitUid,
  }) {
    return (_database.select(_database.referenceEntries)
          ..where(
            (row) => row.uid.equals(uid) & row.orgUnitUid.equals(orgUnitUid),
          ))
        .getSingleOrNull();
  }

  Future<void> insertLocal(ReferenceEntry entry) async {
    if (!ReferenceUid.isValid(entry.uid)) {
      throw FormatException('Invalid Reference UID: ${entry.uid}');
    }
    if (entry.displayName.trim().isEmpty) {
      throw const FormatException('Reference display name cannot be empty');
    }

    await _database.transaction(() async {
      final existing = await (_database.select(_database.referenceEntries)
            ..where((row) => row.uid.equals(entry.uid)))
          .getSingleOrNull();
      if (existing != null) {
        throw ReferenceEntryUidCollision(entry.uid);
      }
      await _database.into(_database.referenceEntries).insert(entry);
    });
  }

  Future<List<ReferenceEntry>> findByUids(Set<String> uids) {
    if (uids.isEmpty) {
      return Future.value(const []);
    }
    if (uids.length > maxLookupUids) {
      throw ArgumentError.value(
        uids.length,
        'uids',
        'A Reference lookup cannot exceed $maxLookupUids UIDs',
      );
    }
    return (_database.select(_database.referenceEntries)
          ..where((row) => row.uid.isIn(uids)))
        .get();
  }
}

class ReferenceCatalogScope {
  const ReferenceCatalogScope({
    required this.assignmentUid,
    required this.orgUnitUid,
  });

  final String assignmentUid;
  final String orgUnitUid;
}

class ReferenceEntryScopeConflict implements Exception {
  const ReferenceEntryScopeConflict({
    required this.uid,
    required this.expectedOrgUnitUid,
    required this.actualOrgUnitUid,
  });

  final String uid;
  final String expectedOrgUnitUid;
  final String actualOrgUnitUid;

  @override
  String toString() =>
      'Reference $uid belongs to $actualOrgUnitUid, not $expectedOrgUnitUid';
}

class ReferenceEntryUidCollision implements Exception {
  const ReferenceEntryUidCollision(this.uid);

  final String uid;
}
