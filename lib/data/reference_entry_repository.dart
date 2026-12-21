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
  /// whose newest stored version has a Reference field: the version the
  /// form's new records use (FormTemplateListService), not the one the
  /// form's row names, which the sync may have skipped (a version it could
  /// not read keeps the form's stored ones).
  ///
  /// Each such version is decoded once. A user in many teams has thousands
  /// of assignment-form rows over a handful of versions, and decoding the
  /// version for every row took over a minute on a tablet.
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
        assignmentForms.form,
      ])
      ..where(
        assignmentForms.canAddSubmissions.equals(true) &
            (assignments.disabled.isNull() |
                assignments.disabled.equals(false)),
      );

    final rows = await query.get();
    final formIds = {
      for (final row in rows) row.read(assignmentForms.form),
    }.whereType<String>().toSet();
    if (formIds.isEmpty) {
      return const [];
    }
    // The newest stored version of each form, found by number without
    // decoding any; then only those decoded.
    final stored = _database.formTemplateVersions;
    final numbered = await (_database.selectOnly(stored)
          ..addColumns([stored.id, stored.template, stored.versionNumber])
          ..where(stored.template.isIn(formIds)))
        .get();
    final newest = <String, ({String id, int number})>{};
    for (final row in numbered) {
      final form = row.read(stored.template)!;
      final number = row.read(stored.versionNumber)!;
      if ((newest[form]?.number ?? -1) < number) {
        newest[form] = (id: row.read(stored.id)!, number: number);
      }
    }
    final versions = await (_database.select(stored)
          ..where((version) =>
              version.id.isIn([for (final v in newest.values) v.id])))
        .get();
    final referenceForms = {
      for (final version in versions)
        if (version.fields.any((field) => field.type == ValueType.Reference))
          version.template,
    };

    final scopesByOrgUnit = <String, ReferenceCatalogScope>{};
    for (final row in rows) {
      if (!referenceForms.contains(row.read(assignmentForms.form))) {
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
  /// [entries], in one transaction: names are updated, new entries added,
  /// and an entry added on the phone that the list includes loses its
  /// [ReferenceEntry.addedOnPhone] marker. An empty [entries] means the
  /// place has none. All or nothing; returns how many entries were dropped.
  ///
  /// An entry the server no longer lists is dropped only when all of these
  /// hold, decided inside the transaction:
  /// - it is in [droppable]: the sync passes the village's entries when it
  ///   began ([findUidsByScope]), less those unsent records used then, so an
  ///   entry added on the phone since then stays;
  /// - no record not yet sent uses it ([findUidsUsedByUnsentRecords]), read
  ///   at that moment, so a record saved while the lists sync keeps its
  ///   entries; read only when there is something to drop;
  /// - [mayDrop], asked last, still allows it; when it says no, the list is
  ///   refreshed and nothing is dropped.
  ///
  /// The phone has one database connection, and nothing outside a
  /// transaction reads or writes until it ends, so all three still hold when
  /// the entries go.
  Future<int> replaceScope({
    required String orgUnitUid,
    required List<ReferenceEntry> entries,
    required Set<String> droppable,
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

      // An entry new to this place must not be another place's, unless the
      // phone added it and the server has not listed it yet: the server
      // holds it here, and the server's place wins. An added entry goes
      // with a record to another place only while no send carried its
      // definition (RecordPlacement, definitionSentDate), so only what
      // schema 10 could not date leads here: an entry moved by a build
      // before it, or one whose sending record was deleted, or edited away
      // from it, before it. A record that uses the entry elsewhere is then
      // refused E4119 until it moves back here, which nothing blocks.
      for (final chunk in _chunks(listed.difference(onPhone))) {
        final existing = await (_database.select(_database.referenceEntries)
              ..where((row) => row.uid.isIn(chunk)))
            .get();
        for (final entry in existing) {
          if (entry.addedOnPhone == true) continue;
          throw ReferenceEntryScopeConflict(
            uid: entry.uid,
            expectedOrgUnitUid: orgUnitUid,
            actualOrgUnitUid: entry.orgUnitUid,
          );
        }
      }

      // The server's list includes these entries: an entry added on the
      // phone among them is confirmed, and its marker cleared.
      await _database.batch(
        (batch) => batch.insertAllOnConflictUpdate(
          _database.referenceEntries,
          [
            for (final entry in entries)
              ReferenceEntriesCompanion.insert(
                uid: entry.uid,
                orgUnitUid: entry.orgUnitUid,
                displayName: entry.displayName,
                addedOnPhone: const Value(null),
              ),
          ],
        ),
      );

      final unlisted = onPhone
          .where((uid) => droppable.contains(uid) && !listed.contains(uid))
          .toSet();
      if (unlisted.isEmpty) return 0;
      final dropped = unlisted.difference(await findUidsUsedByUnsentRecords());
      if (dropped.isEmpty || !(mayDrop?.call() ?? true)) return 0;
      for (final chunk in _chunks(dropped)) {
        await (_database.delete(_database.referenceEntries)
              ..where((row) => row.uid.isIn(chunk)))
            .go();
      }
      return dropped.length;
    });
  }

  /// The entries on the phone in each of [orgUnitUids], by village: taken when
  /// a list sync begins, they are all it may drop (see [replaceScope]).
  ///
  /// One row per village, its uids joined by spaces, which a valid Reference
  /// UID never contains ([ReferenceUid]): a row per entry took over a second
  /// for 120,000 entries on a laptop.
  Future<Map<String, Set<String>>> findUidsByScope(
    Set<String> orgUnitUids,
  ) async {
    final uidsByScope = {
      for (final orgUnitUid in orgUnitUids) orgUnitUid: <String>{},
    };
    for (final chunk in _chunks(orgUnitUids)) {
      final rows = await _database.customSelect(
        "SELECT org_unit_uid AS scope, group_concat(uid, ' ') AS uids "
        'FROM reference_entries '
        'WHERE org_unit_uid IN (${List.filled(chunk.length, '?').join(', ')}) '
        'GROUP BY org_unit_uid',
        variables: [for (final scope in chunk) Variable.withString(scope)],
        readsFrom: {_database.referenceEntries},
      ).get();
      for (final row in rows) {
        uidsByScope[row.read<String>('scope')]!
            .addAll(row.read<String>('uids').split(' '));
      }
    }
    return uidsByScope;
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

  /// The records on the phone, in any state, whose data holds any of
  /// [uids] as a text value at any depth, by uid: the same reading of what a
  /// record uses as [findUidsUsedByUnsentRecords], so a record's move or
  /// split and the list sync's keep rule agree on it.
  Future<Map<String, Set<String>>> findRecordsUsing(Set<String> uids) async {
    final recordsByUid = <String, Set<String>>{};
    for (final chunk in _chunks(uids)) {
      final rows = await _database.customSelect(
        'SELECT DISTINCT record.id AS record, value.value AS uid '
        'FROM data_instances AS record, json_tree(record.form_data) AS value '
        'WHERE json_valid(record.form_data) '
        "AND value.type = 'text' "
        'AND value.value IN (${List.filled(chunk.length, '?').join(', ')})',
        variables: [for (final uid in chunk) Variable.withString(uid)],
        readsFrom: {_database.dataInstances},
      ).get();
      for (final row in rows) {
        recordsByUid
            .putIfAbsent(row.read<String>('uid'), () => {})
            .add(row.read<String>('record'));
      }
    }
    return recordsByUid;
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
  /// ignored), or null. Used to offer an existing entry before adding a
  /// near-identical one to the shared list, and before an entry added on
  /// the phone moves to a place whose list holds it ([serverOnly]: only
  /// the server's entries there).
  Future<ReferenceEntry?> findSameName({
    required String orgUnitUid,
    required String displayName,
    bool serverOnly = false,
  }) async {
    final folded = SearchFolding.fold(displayName);
    if (folded.isEmpty) return null;
    final entries = await (_database.select(_database.referenceEntries)
          ..where((row) => serverOnly
              ? row.orgUnitUid.equals(orgUnitUid) & row.addedOnPhone.isNull()
              : row.orgUnitUid.equals(orgUnitUid))
          ..orderBy([(row) => OrderingTerm.asc(row.uid)]))
        .get();
    for (final entry in entries) {
      if (SearchFolding.fold(entry.displayName) == folded) return entry;
    }
    return null;
  }

  /// Whether [orgUnitUid] has an entry from the server on the phone: one a
  /// list sync stored, or one stored before schema 9. Entries added on this
  /// phone and not yet listed by the server do not count.
  Future<bool> hasServerEntries(String orgUnitUid) async {
    final entries = _database.referenceEntries;
    final row = await (_database.selectOnly(entries)
          ..addColumns([entries.uid])
          ..where(entries.orgUnitUid.equals(orgUnitUid) &
              entries.addedOnPhone.isNull())
          ..limit(1))
        .getSingleOrNull();
    return row != null;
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

  /// Stores [entry], added on this phone, marked [ReferenceEntry.addedOnPhone]
  /// until a list from the server includes it ([replaceScope]).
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
      await _database
          .into(_database.referenceEntries)
          .insert(entry.copyWith(addedOnPhone: const Value(true)));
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
