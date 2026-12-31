import 'package:datarunmobile/core/code_generator.dart';
import 'package:datarunmobile/core/data_instance/repeat_metadata_normalizer.dart';
import 'package:datarunmobile/core/form/element_template/field_template.entity.dart';
import 'package:datarunmobile/core/form/element_template/get_item_local_string.dart';
import 'package:datarunmobile/core/form/element_template/section_template.entity.dart';
import 'package:datarunmobile/core/form/element_template/template.dart';
import 'package:datarunmobile/core/form/rule/rule.dart';
import 'package:datarunmobile/core/form/rule/rule_action.dart';
import 'package:datarunmobile/core/form/rule/rule_parse_extension.dart';
import 'package:datarunmobile/core/util/place_label.dart';
import 'package:datarunmobile/data/assignment_form_grants.dart';
import 'package:datarunmobile/data/reference_entry_repository.dart';
import 'package:datarunmobile/data/reference_uid.dart';
import 'package:datarunmobile/database/app_database.dart';
import 'package:datarunmobile/database/dao/assignments_dao.dart';
import 'package:datarunmobile/database/extensions/form_template_version.extension.dart';
import 'package:datarunmobile/database/shared/form_template_model.dart';
import 'package:datarunmobile/database/shared/submission_status.dart';
import 'package:datarunmobile/database/shared/value_type.dart';
import 'package:datarunmobile/features/data_instance/application/reference_value_extractor.dart';
import 'package:drift/drift.dart'
    show
        BooleanExpressionOperators,
        Expression,
        HasResultSet,
        Join,
        JoinedSelectStatement,
        OrderingTerm,
        Value,
        existsQuery,
        innerJoin,
        leftOuterJoin;
import 'package:intl/intl.dart';

/// Which place a record and the list entries it uses belong to: the one
/// owner of that question on the phone.
///
/// A record's place is the org unit of its assignment
/// (`data_instances.assignment`, the record's only link to a place; its form
/// data names none). A list entry's place is its `reference_entries`
/// org unit. A record may use only entries of its own place: the upload
/// sends a definition only for those, and the server refuses an entry of
/// another place (E4119).
class RecordPlacement {
  RecordPlacement(this._database);

  static const int _maxLookupIds = 500;

  final AppDatabase _database;

  /// In a query, the row of [orgUnits] (a table or an alias) of each row
  /// of [assignments]: the assignment's place, and that of every record on
  /// it. Left outer: an assignment whose org unit has not arrived stays.
  /// Every query that names a record's or an assignment's place joins it
  /// this way.
  static Join<HasResultSet, dynamic> orgUnitJoin(
    $AssignmentsTable assignments,
    $OrgUnitsTable orgUnits, {
    bool useColumns = true,
  }) =>
      leftOuterJoin(orgUnits, orgUnits.id.equalsExp(assignments.orgUnit),
          useColumns: useColumns);

  /// In a query from [records], the joins that give each record its
  /// assignment and its place ([orgUnitJoin]): a record whose assignment is
  /// not on the phone is left out; one whose org unit has not arrived
  /// stays.
  static List<Join<HasResultSet, dynamic>> recordJoins(
    $DataInstancesTable records,
    $AssignmentsTable assignments,
    $OrgUnitsTable orgUnits,
  ) =>
      [
        innerJoin(assignments, assignments.id.equalsExp(records.assignment)),
        orgUnitJoin(assignments, orgUnits),
      ];

  /// Whether a row of [records] is in the place [orgUnit]: its
  /// assignment's org unit is that place.
  static Expression<bool> recordInPlace(
      AppDatabase db, $DataInstancesTable records, String orgUnit) {
    final assignments = db.assignments;
    return records.assignment.isInQuery(db.selectOnly(assignments)
      ..addColumns([assignments.id])
      ..where(assignments.orgUnit.equals(orgUnit)));
  }

  /// The place of a record made on [assignmentUid]: the org unit of that
  /// assignment. Throws [RecordPlaceUnavailable] when the record has no
  /// assignment or its assignment is not on the phone.
  Future<String> orgUnitOf(String? assignmentUid) async {
    if (assignmentUid == null) {
      throw const RecordPlaceUnavailable('A record without an assignment');
    }
    final orgUnit = (await orgUnitsOf({assignmentUid}))[assignmentUid];
    if (orgUnit == null) {
      throw RecordPlaceUnavailable(
        'Assignment $assignmentUid is not available locally',
      );
    }
    return orgUnit;
  }

  /// The place of each of [assignmentUids] that is on the phone, by
  /// assignment; an assignment not on the phone is left out.
  Future<Map<String, String>> orgUnitsOf(Set<String> assignmentUids) async {
    final orgUnits = <String, String>{};
    final ids = assignmentUids.toList(growable: false);
    for (var start = 0; start < ids.length; start += _maxLookupIds) {
      final end = start + _maxLookupIds;
      final chunk = ids.sublist(start, end > ids.length ? ids.length : end);
      final assignments = _database.assignments;
      final rows = await (_database.selectOnly(assignments)
            ..addColumns([assignments.id, assignments.orgUnit])
            ..where(assignments.id.isIn(chunk)))
          .get();
      for (final row in rows) {
        orgUnits[row.read(assignments.id)!] = row.read(assignments.orgUnit)!;
      }
    }
    return orgUnits;
  }

  /// Dates [at] as the send that first carried the definition of each list
  /// entry an upload of [records] may define, unless an earlier send dated
  /// it ([ReferenceEntry.definitionSentDate]). The send calls it in the
  /// transaction that marks the records uploading, with their date, before
  /// the request goes out (`DataInstancesDao.prepareUpload`): a request
  /// that reaches the server unanswered, or is cut off, leaves its entries
  /// dated.
  ///
  /// An upload defines an entry its record uses only in the record's own
  /// place (`ReferenceUploadPayloadBuilder`). Here "uses" reads as the list
  /// sync's keep rule reads it ([_textValues], of a uid's form), so every
  /// entry an upload defines is dated. Dated as well, and so held as the
  /// server's when a record changes place: an entry of the place whose uid
  /// a field other than a list field holds (a uid is 11 random characters),
  /// and the entries of a record whose upload cannot be built, which is
  /// not sent.
  Future<void> dateDefinitionsSent(Iterable<DataInstance> records,
      {required DateTime at}) async {
    final places = await orgUnitsOf({
      for (final record in records)
        if (record.assignment != null) record.assignment!,
    });
    final usedByPlace = <String, Set<String>>{};
    for (final record in records) {
      final place = places[record.assignment];
      if (place == null) continue;
      usedByPlace
          .putIfAbsent(place, () => {})
          .addAll(_textValues(record.formData).where(ReferenceUid.isValid));
    }
    final entries = _database.referenceEntries;
    for (final MapEntry(key: place, value: uids) in usedByPlace.entries) {
      final list = uids.toList(growable: false);
      for (var start = 0; start < list.length; start += _maxLookupIds) {
        final end = start + _maxLookupIds;
        final chunk =
            list.sublist(start, end > list.length ? list.length : end);
        await (_database.update(entries)
              ..where((row) =>
                  row.uid.isIn(chunk) &
                  row.orgUnitUid.equals(place) &
                  row.definitionSentDate.isNull()))
            .write(ReferenceEntriesCompanion(definitionSentDate: Value(at)));
      }
    }
  }

  /// The form [formId] as a person reads it, its label in the app's
  /// language, or its name; null when it is not on the phone. A place
  /// picker names it under «اختر المكان».
  Future<String?> formLabelOf(String formId) async {
    final form = await (_database.select(_database.formTemplates)
          ..where((row) => row.id.equals(formId)))
        .getSingleOrNull();
    return form == null
        ? null
        : getItemLocalString(form.label, defaultString: form.name);
  }

  /// The place of a record on [assignmentId] as the person reads it: its
  /// code, its name and its parents, whatever its level. Null when the
  /// assignment is not on the phone.
  Future<PlaceLine?> placeLineOf({required String assignmentId}) async {
    final assignment = await (_database.select(_database.assignments)
          ..where((row) => row.id.equals(assignmentId)))
        .getSingleOrNull();
    if (assignment == null) return null;
    final orgUnit = await (_database.select(_database.orgUnits)
          ..where((row) => row.id.equals(assignment.orgUnit)))
        .getSingleOrNull();
    return PlaceLine(
      assignment: assignmentId,
      orgUnit: assignment.orgUnit,
      name: orgUnit?.name ?? assignment.orgUnit,
      code: orgUnit?.code,
      parents: orgUnit == null ? const [] : await _parentNames(orgUnit),
    );
  }

  /// Whether a new record of [formId] on [assignmentId] is asked for its
  /// place before it is made, as when it is about to be made in a place the
  /// person did not mean. All of these hold:
  /// - the form's latest version has a list field;
  /// - the place has no entry from the server on the phone;
  /// - this phone holds no record of the form in the place, in any state,
  ///   on any of its assignments: a place that holds one is a place the
  ///   person works in;
  /// - the person has another place for the form ([otherPlaces]): with
  ///   none, the question has no other answer.
  /// Whether the place was just picked from a sheet naming it is the
  /// caller's to tell.
  Future<bool> newRecordNeedsPlaceCheck({
    required String assignmentId,
    required String formId,
  }) async {
    final latest = await (_database.select(_database.formTemplateVersions)
          ..where((row) => row.template.equals(formId))
          ..orderBy([(row) => OrderingTerm.desc(row.versionNumber)])
          ..limit(1))
        .getSingleOrNull();
    if (latest == null ||
        !latest.fields.any((field) => field.type == ValueType.Reference)) {
      return false;
    }
    final orgUnit = (await orgUnitsOf({assignmentId}))[assignmentId];
    if (orgUnit == null) return false;
    if (await ReferenceEntryRepository(_database).hasServerEntries(orgUnit)) {
      return false;
    }
    final records = _database.dataInstances;
    final held = await (_database.selectOnly(records)
          ..addColumns([records.id])
          ..where(records.formTemplate.equals(formId) &
              recordInPlace(_database, records, orgUnit))
          ..limit(1))
        .getSingleOrNull();
    if (held != null) return false;
    return (await otherPlaces(assignmentId: assignmentId, formId: formId))
        .isNotEmpty;
  }

  /// The [otherTargets] in another place than [assignmentId]'s: where a
  /// record of [formId] could be made instead, another team's assignment
  /// of the same place left out.
  Future<List<AddTarget>> otherPlaces({
    required String assignmentId,
    required String formId,
  }) async {
    final orgUnit = (await orgUnitsOf({assignmentId}))[assignmentId];
    return [
      for (final target
          in await otherTargets(assignmentId: assignmentId, formId: formId))
        if (target.orgUnit != orgUnit) target,
    ];
  }

  /// The assignments besides [assignmentId] on which a record of [formId]
  /// can be made: [readAddTargets] in that assignment's activity, less
  /// itself, in the list's order. Empty when the assignment is not on the
  /// phone.
  Future<List<AddTarget>> otherTargets({
    required String assignmentId,
    required String formId,
  }) async {
    final assignment = await (_database.select(_database.assignments)
          ..where((row) => row.id.equals(assignmentId)))
        .getSingleOrNull();
    if (assignment == null) return const [];
    return [
      for (final target in await readAddTargets(_database,
          activityId: assignment.activity, formId: formId))
        if (target.assignment != assignmentId) target,
    ];
  }

  /// The assignments a record of [formId] on [assignmentId] may move to, or
  /// split rows to: [otherPlaces], so the place changes (another team's
  /// assignment of the same place is none: a move or a split is not a change
  /// of team), whose grant holds the add permission. The server serves a
  /// place's list only with it (its list endpoint, 6.5.12), and a record
  /// that changes place needs the new place's list; an edit-only grant never
  /// gets one.
  Future<List<AddTarget>> placementTargets({
    required String assignmentId,
    required String formId,
  }) async =>
      [
        for (final target
            in await otherPlaces(assignmentId: assignmentId, formId: formId))
          if (target.addPermission) target,
      ];

  /// Whether [record] may change place (move or split) on the phone: it
  /// never left the phone, so the server cannot hold it. A send writes the
  /// record's `lastSyncDate` when it marks it uploading, before the request
  /// goes out (app 6.0.0 on, 6.1.2 included), so a record without that date
  /// was never in a request. A record with it may be on the server whatever
  /// its state says: an answer can be lost, and a stop of the app cuts a
  /// send off; only the server's own answer could tell, and none came.
  ///
  /// So: a draft or a final record, never sent, not deleted, not one the
  /// server answered it holds (`isToUpdate`, also set by an older app's
  /// download). A record sent once goes to the supervisor instead, even one
  /// refused on its first send.
  static bool canChangePlace(DataInstance record) =>
      record.lastSyncDate == null &&
      !record.isToUpdate &&
      !record.deleted &&
      const {
        InstanceSyncStatus.draft,
        InstanceSyncStatus.finalized,
      }.contains(record.syncState);

  /// What moving the record [recordId] to [toAssignment] does, or what
  /// blocks it ([PlacementPlan.blocks]); writes nothing.
  Future<PlacementPlan> planMove({
    required String recordId,
    required String toAssignment,
  }) async {
    final source = await _readSource(recordId);
    if (source is _Blocked) return source.plan;
    final record = (source as _Source).record;
    final target =
        await _checkTarget(record, toAssignment, fromOrgUnit: source.orgUnit);
    if (target != null) return target;
    final toOrgUnit = (await orgUnitsOf({toAssignment}))[toAssignment]!;
    return _planEntries(
      recordId: recordId,
      uids: {for (final o in source.occurrences) o.uid},
      fromOrgUnit: source.orgUnit,
      toOrgUnit: toOrgUnit,
    );
  }

  /// Moves the record [recordId] to [toAssignment], in one transaction that
  /// checks again what [planMove] checks: its assignment changes, and the
  /// entries added on this phone that only it uses go with it to the new
  /// place. Its data and its state stay as they were, less an older app's
  /// [legacyPlaceKeys]. Throws
  /// [PlacementBlocked] when something blocks it; nothing is written then.
  Future<PlacementPlan> move({
    required String recordId,
    required String toAssignment,
    Set<String> fromList = const {},
  }) =>
      _database.transaction(() async {
        final plan =
            await planMove(recordId: recordId, toAssignment: toAssignment);
        if (!plan.allowed) throw PlacementBlocked(plan.blocks);
        final replaced = _listChoices(plan, fromList);
        final now = Value(DateTime.now().toUtc());
        final record = (await _database.dataInstancesDao.getById(recordId))!;
        final data = _withoutLegacyPlace(
            _replacingEntries(record.formData, replaced));
        await _database.dataInstancesDao.writeRecord(
          recordId,
          data: identical(data, record.formData) ? null : data,
          alongside: DataInstancesCompanion(
            assignment: Value(toAssignment),
            lastModifiedDate: now,
            updatedAtClient: now,
          ),
        );
        await _moveEntries(plan, replaced);
        return plan;
      });

  /// The list entry each of [fromList] gives way to, by the added entry's
  /// uid: only [plan]'s matches, read again in the change's transaction.
  /// Throws [PlacementBlocked] when one is no longer a match.
  static Map<String, String> _listChoices(
      PlacementPlan plan, Set<String> fromList) {
    final matched = {
      for (final match in plan.listMatches)
        match.added.uid: match.listed.uid,
    };
    if (!matched.keys.toSet().containsAll(fromList)) {
      throw const PlacementBlocked(
          [PlacementBlock(PlacementBlockKind.listChanged)]);
    }
    return {for (final uid in fromList) uid: matched[uid]!};
  }

  /// [data] with each text value that is a key of [replaced] (an added
  /// entry's uid) the list entry's uid, at any depth: a list value is read
  /// as the keep rule reads it ([ReferenceEntryRepository
  /// .findRecordsUsing]).
  static Map<String, dynamic>? _replacingEntries(
      Map<String, dynamic>? data, Map<String, String> replaced) {
    if (data == null || replaced.isEmpty) return data;
    Object? walk(Object? value) => switch (value) {
          String() => replaced[value] ?? value,
          List() => [for (final item in value) walk(item)],
          Map() => {
              for (final MapEntry(:key, :value) in value.entries)
                '$key': walk(value),
            },
          _ => value,
        };
    return walk(data) as Map<String, dynamic>;
  }

  /// The plan's added entries go to the new place, but those [replaced]
  /// by the new place's list, which are deleted: nothing else uses them
  /// ([PlacementBlockKind.sharedEntries]).
  Future<void> _moveEntries(PlacementPlan plan,
      [Map<String, String> replaced = const {}]) async {
    if (!plan.placeChanges || plan.movingEntries.isEmpty) return;
    final going = plan.movingEntries.difference(replaced.keys.toSet());
    if (going.isNotEmpty) {
      await (_database.update(_database.referenceEntries)
            ..where((row) =>
                row.uid.isIn(going) &
                row.addedOnPhone.equals(true) &
                row.orgUnitUid.equals(plan.fromOrgUnit)))
          .write(ReferenceEntriesCompanion(orgUnitUid: Value(plan.toOrgUnit)));
    }
    if (replaced.isNotEmpty) {
      await (_database.delete(_database.referenceEntries)
            ..where((row) =>
                row.uid.isIn(replaced.keys) &
                row.addedOnPhone.equals(true) &
                row.orgUnitUid.equals(plan.fromOrgUnit)))
          .go();
    }
  }

  /// The record, its form version and place, and the list entries it uses;
  /// or why it cannot change place.
  Future<Object> _readSource(String recordId) async {
    final record = await _database.dataInstancesDao.getById(recordId);
    if (record == null || !canChangePlace(record)) {
      return _Blocked(const [PlacementBlock(PlacementBlockKind.notAllowed)]);
    }
    final version = await (_database.select(_database.formTemplateVersions)
          ..where((row) => row.id.equals(record.templateVersion)))
        .getSingleOrNull();
    final orgUnit = (await orgUnitsOf({
      if (record.assignment != null) record.assignment!,
    }))[record.assignment];
    if (version == null || orgUnit == null) {
      return _Blocked(const [PlacementBlock(PlacementBlockKind.unreadable)]);
    }
    final template = version.toTemplateModel();
    try {
      return _Source(
        record: record,
        template: template,
        orgUnit: orgUnit,
        occurrences: const ReferenceValueExtractor()
            .extract(template: template, formData: record.formData),
      );
    } on FormatException {
      return _Blocked(const [PlacementBlock(PlacementBlockKind.unreadable)]);
    }
  }

  /// Why the record [recordId] cannot change place at all, before any
  /// target or row is chosen: it left the phone, or it cannot be read.
  /// Empty when it can.
  Future<List<PlacementBlock>> blocksOf(String recordId) async {
    final source = await _readSource(recordId);
    return source is _Blocked ? source.plan.blocks : const [];
  }

  /// The repeats the record [recordId] can be split by: each repeat not
  /// inside another, in the form's order, with its rows (nested rows go with
  /// their row). Empty when the record cannot change place or holds no
  /// rows.
  Future<List<SplitRepeat>> splitRepeatsOf(String recordId) async {
    final source = await _readSource(recordId);
    if (source is! _Source) return const [];
    final data = source.record.formData ?? const {};
    final names = <String, String>{
      for (final entry in await ReferenceEntryRepository(_database).findByUids(
          {for (final o in source.occurrences.take(_maxLookupIds)) o.uid}))
        entry.uid: entry.displayName,
    };
    final choices = await _choiceLabels(source.template);
    final repeats = <SplitRepeat>[];
    for (final (path, section) in _topRepeats(source.template.elementTree)) {
      final rows = _rowsAt(data, path);
      if (rows == null || rows.isEmpty) continue;
      repeats.add(SplitRepeat(
        path: path,
        label: getItemLocalString(section.label.unlock,
            defaultString: section.name ?? path),
        rows: [
          for (final (position, row) in rows.indexed)
            SplitRow(
              key: _rowKey(row, position),
              index: position + 1,
              text: _rowText(row, section, names, choices),
              innerRows: _countRows(row),
            ),
        ],
      ));
    }
    return repeats;
  }

  /// The rows of the repeat [repeatPath] of the record [recordId] that hold
  /// no entry the list of the record's place gave (nor one not on the
  /// phone), by row key: the rows added on this phone, which could go to
  /// [toAssignment]'s place when the whole record cannot
  /// ([PlacementBlockKind.placeListEntries]); with no [toAssignment] yet,
  /// to any place. An entry already in the new place, or added on this
  /// phone in the old one and never sent, does not hold a row back. Empty
  /// when the record cannot change place. Writes nothing; the move of the
  /// rows checks again what else blocks.
  Future<Set<String>> rowsWithoutListPicks({
    required String recordId,
    required String repeatPath,
    String? toAssignment,
  }) async {
    final source = await _readSource(recordId);
    if (source is! _Source) return const {};
    final toOrgUnit = toAssignment == null
        ? null
        : (await orgUnitsOf({toAssignment}))[toAssignment];
    final rows = _rowsAt(source.record.formData ?? const {}, repeatPath);
    if ((toAssignment != null && toOrgUnit == null) || rows == null) {
      return const {};
    }
    final uids = {for (final o in source.occurrences) o.uid};
    final entries = <String, ReferenceEntry>{};
    final list = uids.toList(growable: false);
    for (var start = 0; start < list.length; start += _maxLookupIds) {
      final end = start + _maxLookupIds;
      for (final entry in await ReferenceEntryRepository(_database).findByUids(
          list.sublist(start, end > list.length ? list.length : end).toSet())) {
        entries[entry.uid] = entry;
      }
    }
    bool movable(String uid) {
      final entry = entries[uid];
      if (entry == null) return false;
      return (toOrgUnit != null && entry.orgUnitUid == toOrgUnit) ||
          (entry.addedOnPhone == true &&
              entry.definitionSentDate == null &&
              entry.orgUnitUid == source.orgUnit);
    }

    // The entries a row uses: its values, at any depth, that are entries
    // the record uses.
    Iterable<String> used(Object? value) sync* {
      switch (value) {
        case String() when uids.contains(value):
          yield value;
        case List():
          for (final item in value) {
            yield* used(item);
          }
        case Map():
          for (final item in value.values) {
            yield* used(item);
          }
        default:
          break;
      }
    }

    return {
      for (final (position, row) in rows.indexed)
        if (row is Map && used(row).every(movable)) _rowKey(row, position),
    };
  }

  /// What splitting the rows [rowKeys] of the repeat [repeatPath] off the
  /// record [recordId], into a new record on [toAssignment], does, or what
  /// blocks it; writes nothing.
  Future<PlacementPlan> planSplit({
    required String recordId,
    required String repeatPath,
    required Set<String> rowKeys,
    required String toAssignment,
  }) async =>
      (await _splitParts(
        recordId: recordId,
        repeatPath: repeatPath,
        rowKeys: rowKeys,
        toAssignment: toAssignment,
      ))
          .plan;

  /// Splits the rows [rowKeys] of the repeat [repeatPath] off the record
  /// [recordId] into a new record on [toAssignment], in one transaction that
  /// checks again what [planSplit] checks. Returns the new record's id.
  ///
  /// - The new record (a new uid, the original's form version, a draft,
  ///   the original's creation and start times) holds the rows, nested
  ///   rows included, with their metadata made anew by
  ///   [RepeatMetadataNormalizer] (`_id`, `_index`, `_parentId`,
  ///   `_submissionUid`). Outside the rows it takes the original's values
  ///   that describe the occasion and leaves the others empty
  ///   ([splitCopies]; [PlacementPlan.leftEmpty] names them). Other
  ///   repeats start empty.
  /// - The original keeps every other row, as they were but numbered again
  ///   from 1 (`_index`), and becomes a draft, as any change to a record's
  ///   data makes it. It may keep none of this repeat's while another
  ///   repeat keeps its rows; with none left at all, the whole record moves
  ///   instead ([PlacementBlockKind.rowsChoice]).
  /// - The entries added on this phone that only the rows use go to the
  ///   new place.
  ///
  /// Throws [PlacementBlocked] when something blocks it; nothing is written
  /// then.
  Future<String> split({
    required String recordId,
    required String repeatPath,
    required Set<String> rowKeys,
    required String toAssignment,
    Set<String> fromList = const {},
  }) =>
      _database.transaction(() async {
        final parts = await _splitParts(
          recordId: recordId,
          repeatPath: repeatPath,
          rowKeys: rowKeys,
          toAssignment: toAssignment,
        );
        if (!parts.plan.allowed) throw PlacementBlocked(parts.plan.blocks);
        final replaced = _listChoices(parts.plan, fromList);
        var newId = CodeGenerator.generateUid();
        while (await _database.dataInstancesDao.getById(newId) != null) {
          newId = CodeGenerator.generateUid();
        }
        final record = parts.source!.record;
        final now = DateTime.now().toUtc();
        await _database.dataInstancesDao.insertRecord(
              DataInstancesCompanion.insert(
                id: newId,
                formTemplate: record.formTemplate,
                templateVersion: record.templateVersion,
                assignment: Value(toAssignment),
                syncState: InstanceSyncStatus.draft,
                isToUpdate: false,
                // Its rows were collected when the original was, not now:
                // the summary's entry day and the server's event start read
                // these.
                startEntryTime: Value(record.startEntryTime),
                createdDate: Value(record.createdDate ?? now),
                lastModifiedDate: Value(now),
                updatedAtClient: Value(now),
                formData: Value(RepeatMetadataNormalizer.normalizeFormData(
                  _replacingEntries(parts.newData, replaced)!,
                  submissionUid: newId,
                )),
              ),
            );
        await _database.dataInstancesDao.writeRecord(
          recordId,
          data: parts.remaining,
          alongside: DataInstancesCompanion(
            syncState: const Value(InstanceSyncStatus.draft),
            lastModifiedDate: Value(now),
            updatedAtClient: Value(now),
          ),
        );
        await _moveEntries(parts.plan, replaced);
        return newId;
      });

  Future<_SplitParts> _splitParts({
    required String recordId,
    required String repeatPath,
    required Set<String> rowKeys,
    required String toAssignment,
  }) async {
    final source = await _readSource(recordId);
    if (source is _Blocked) return _SplitParts(source.plan);
    source as _Source;
    final record = source.record;
    final target =
        await _checkTarget(record, toAssignment, fromOrgUnit: source.orgUnit);
    if (target != null) return _SplitParts(target);

    final repeat = _topRepeats(source.template.elementTree)
        .where((repeat) => repeat.$1 == repeatPath)
        .firstOrNull;
    final data = record.formData ?? const <String, dynamic>{};
    final rows = repeat == null ? null : _rowsAt(data, repeatPath);
    final chosen = <Map<dynamic, dynamic>>[];
    final kept = <dynamic>[];
    for (final (position, row) in (rows ?? const []).indexed) {
      if (row is Map && rowKeys.contains(_rowKey(row, position))) {
        chosen.add(row);
      } else {
        kept.add(row);
      }
    }
    // The original keeps a row: of this repeat, or of another repeat not
    // inside one, which keeps its own when every row of this one goes.
    // A record left with no row at all is the whole record's move.
    final othersKeepRows = kept.isEmpty &&
        _topRepeats(source.template.elementTree).any((other) =>
            other.$1 != repeatPath &&
            (_rowsAt(data, other.$1)?.isNotEmpty ?? false));
    if (repeat == null || chosen.isEmpty || (kept.isEmpty && !othersKeepRows)) {
      return _SplitParts(PlacementPlan(
        fromOrgUnit: source.orgUnit,
        toOrgUnit: source.orgUnit,
        blocks: const [PlacementBlock(PlacementBlockKind.rowsChoice)],
      ));
    }

    // The kept rows close the gap the taken ones leave: numbered from 1
    // in their order, as the form engine numbers them on its next save.
    final remaining = _withRows(data, repeatPath, [
      for (final (position, row) in kept.indexed)
        row is Map && row.containsKey(RepeatMetadataNormalizer.indexKey)
            ? {
                for (final MapEntry(:key, :value) in row.entries)
                  '$key': value,
                RepeatMetadataNormalizer.indexKey: position + 1,
              }
            : row,
    ]);
    // What the rows read outside themselves goes with them, whatever its
    // type, or the new record would hide them, and its first save drop
    // them; what the engine resolves where no copy can follow blocks.
    final read = _readOutsideRows(source.template, repeatPath);
    if (read.uncarried.isNotEmpty) {
      return _SplitParts(PlacementPlan(
        fromOrgUnit: source.orgUnit,
        toOrgUnit: source.orgUnit,
        blocks: [
          PlacementBlock(PlacementBlockKind.rowsVisibility,
              names: read.uncarried),
        ],
      ));
    }
    final leftEmpty = <String>[];
    final newData = _copyForNew(
      data,
      source.template.elementTree,
      path: '',
      splitPath: repeatPath,
      rows: [for (final row in chosen) _withoutRowMetadata(row)],
      keep: read.fields,
      hiddenThere: _hiddenInNew(source.template, data, keep: read.fields),
      leftEmpty: leftEmpty,
    );
    final List<ReferenceValueOccurrence> moving;
    try {
      moving = const ReferenceValueExtractor().extract(
          template: source.template, formData: _withRows({}, repeatPath, chosen));
    } on FormatException {
      return _SplitParts(PlacementPlan(
        fromOrgUnit: source.orgUnit,
        toOrgUnit: source.orgUnit,
        blocks: const [PlacementBlock(PlacementBlockKind.unreadable)],
      ));
    }
    final toOrgUnit = (await orgUnitsOf({toAssignment}))[toAssignment]!;
    final plan = await _planEntries(
      recordId: recordId,
      uids: {for (final o in moving) o.uid},
      fromOrgUnit: source.orgUnit,
      toOrgUnit: toOrgUnit,
      usedByRest: _textValues(remaining),
    );
    return _SplitParts(plan.withLeftEmpty(leftEmpty),
        source: source, remaining: remaining, newData: newData);
  }

  /// Each repeat not inside another, with its path of names from the root,
  /// as the record's data nests it.
  static List<(String, SectionTemplate)> _topRepeats(
      Iterable<Template> elements,
      [String parent = '']) {
    final repeats = <(String, SectionTemplate)>[];
    for (final element in elements) {
      final name = element.name;
      if (element is! SectionTemplate || name == null || name.isEmpty) {
        continue;
      }
      final path = parent.isEmpty ? name : '$parent.$name';
      if (element.repeatable) {
        repeats.add((path, element));
      } else {
        repeats.addAll(_topRepeats(element.children, path));
      }
    }
    return repeats;
  }

  static List<dynamic>? _rowsAt(Map<dynamic, dynamic> data, String path) {
    Object? value = data;
    for (final name in path.split('.')) {
      if (value is! Map) return null;
      value = value[name];
    }
    return value is List ? value : null;
  }

  /// A copy of [data] whose list at [path] is [rows], every map on the way
  /// copied, others shared.
  static Map<String, dynamic> _withRows(
      Map<dynamic, dynamic> data, String path, List<dynamic> rows) {
    final names = path.split('.');
    Map<String, dynamic> copyAt(Map<dynamic, dynamic> map, int depth) {
      final copy = {
        for (final MapEntry(:key, :value) in map.entries) '$key': value,
      };
      final name = names[depth];
      copy[name] = depth == names.length - 1
          ? rows
          : copyAt(copy[name] is Map ? copy[name] as Map : const {}, depth + 1);
      return copy;
    }

    return copyAt(data, 0);
  }

  /// Whether a split's new record takes a value of [type] from the
  /// original, outside the rows it takes (the owner's decision of
  /// 2026-12-21): what describes the occasion, a date or time, a choice
  /// from an option set, a yes or no, is copied; each part's own counts
  /// and identifiers (numbers, texts, list entries, team and place
  /// pickers, coordinates, files, and any other type) are left empty. The
  /// new record is a draft: a required field left empty is filled before it
  /// can be made final. Every type is named, so a new one cannot pass
  /// unclassified.
  static bool splitCopies(ValueType type) => switch (type) {
        ValueType.Date ||
        ValueType.DateTime ||
        ValueType.Time ||
        ValueType.SelectOne ||
        ValueType.SelectMulti ||
        ValueType.Boolean ||
        ValueType.TrueOnly ||
        ValueType.YesNo =>
          true,
        ValueType.Progress ||
        ValueType.Section ||
        ValueType.RepeatableSection ||
        ValueType.Attribute ||
        ValueType.Text ||
        ValueType.LongText ||
        ValueType.Letter ||
        ValueType.PhoneNumber ||
        ValueType.Email ||
        ValueType.Number ||
        ValueType.UnitInterval ||
        ValueType.Percentage ||
        ValueType.Integer ||
        ValueType.IntegerPositive ||
        ValueType.IntegerNegative ||
        ValueType.IntegerZeroOrPositive ||
        ValueType.TrackerAssociate ||
        ValueType.Username ||
        ValueType.Coordinate ||
        ValueType.OrganisationUnit ||
        ValueType.Team ||
        ValueType.Reference ||
        ValueType.Age ||
        ValueType.FullName ||
        ValueType.URL ||
        ValueType.FileResource ||
        ValueType.Image ||
        ValueType.GeoJson ||
        ValueType.Calculated ||
        ValueType.ScannedCode ||
        ValueType.Unknown =>
          false,
      };

  /// The new record's data: [data]'s field values outside any repeat that
  /// [splitCopies] by type, unless the new record would hide them
  /// ([hiddenThere], [_hiddenInNew]), or whose path is in [keep] (what the
  /// rows read, [_readOutsideRows]), the record's own keys at its top but
  /// those of its identity and place ([_ownKeys]); the repeat at
  /// [splitPath] holding [rows]; other repeats empty. A value no field of
  /// the form names is left out. The labels of the fields that held a value
  /// and are left empty go to [leftEmpty], in the form's order.
  static Map<String, dynamic> _copyForNew(
    Map<dynamic, dynamic> data,
    Iterable<Template> elements, {
    required String path,
    required String splitPath,
    required List<Map<String, dynamic>> rows,
    required Set<String> keep,
    required Set<String> hiddenThere,
    required List<String> leftEmpty,
  }) {
    final copy = <String, dynamic>{};
    if (path.isEmpty) {
      for (final MapEntry(:key, :value) in data.entries) {
        final name = '$key';
        if (name.startsWith('_') && !_ownKeys.contains(name)) {
          copy[name] = value;
        }
      }
    }
    for (final element in elements) {
      final name = element.name;
      if (name == null || !data.containsKey(name)) continue;
      final value = data[name];
      final elementPath = path.isEmpty ? name : '$path.$name';
      if (element is SectionTemplate && element.repeatable) {
        copy[name] = elementPath == splitPath ? rows : <dynamic>[];
      } else if (element is SectionTemplate) {
        if (value is Map) {
          copy[name] = _copyForNew(value, element.children,
              path: elementPath,
              splitPath: splitPath,
              rows: rows,
              keep: keep,
              hiddenThere: hiddenThere,
              leftEmpty: leftEmpty);
        }
      } else if (element is FieldTemplate) {
        if (keep.contains(elementPath) ||
            (splitCopies(element.type) && !hiddenThere.contains(elementPath))) {
          copy[name] = value;
        } else if (value != null && '$value'.trim().isNotEmpty) {
          leftEmpty.add(getItemLocalString(element.label.unlock,
              defaultString: name));
        }
      }
    }
    if (path.isEmpty && _rowsAt(copy, splitPath) == null) {
      return _withRows(copy, splitPath, rows);
    }
    return copy;
  }

  /// The fields outside every repeat that [splitCopies] by type, holding a
  /// value in [data], that a split's new record would hide: a Show or Hide
  /// rule of theirs, or of a section holding them, reads what the new
  /// record does not hold as the original does (a field left empty that
  /// held a value, one of these, an element in a repeat, whose rows differ,
  /// or a section). Copied,
  /// such a value would be stored hidden, unseen, and the new record's
  /// first save would ask about it; it is left empty instead, and named.
  /// What the rows read ([keep]) is copied whatever its type, and so is
  /// what it reads.
  static Set<String> _hiddenInNew(
      FormTemplateModel template, Map<dynamic, dynamic> data,
      {required Set<String> keep}) {
    final form = _FormIndex(template.elementTree);
    bool holds(Object? value) => value != null && '$value'.trim().isNotEmpty;
    bool copied(_FormNode node) =>
        keep.contains(node.path) ||
        splitCopies((node.element as FieldTemplate).type);
    final candidates = [
      for (final node in form.inOrder)
        if (node.element is FieldTemplate &&
            !node.inRepeat &&
            !keep.contains(node.path) &&
            splitCopies((node.element as FieldTemplate).type) &&
            holds(_valueAt(data, node.path)))
          node,
    ];
    final hidden = <String>{};
    // What the new record holds otherwise than the original. A field
    // outside every repeat is the same one however the engine finds it.
    bool differs(_FormNode target) {
      if (target.inRepeat || target.element is! FieldTemplate) return true;
      if (hidden.contains(target.path)) return true;
      return !copied(target) && holds(_valueAt(data, target.path));
    }

    for (var changed = true; changed;) {
      changed = false;
      for (final node in candidates) {
        if (hidden.contains(node.path)) continue;
        final readsChanged = [node, ...node.ancestors].any((reader) => reader
            .element.visibilityDependencies
            .map((name) => form.resolve(reader, name))
            .any((resolved) => resolved != null && differs(resolved.$1)));
        if (readsChanged) changed = hidden.add(node.path);
      }
    }
    return hidden;
  }

  /// The value at [path], names from the root, in [data].
  static Object? _valueAt(Map<dynamic, dynamic> data, String path) {
    Object? value = data;
    for (final name in path.split('.')) {
      if (value is! Map) return null;
      value = value[name];
    }
    return value;
  }

  /// What the rows of the repeat at [repeatPath] read outside themselves,
  /// as the form engine reads it: the names the rules of the repeat, of the
  /// sections holding it and of every element in its rows use to show or
  /// hide them (Show, Hide), to assign a value, or to calculate one
  /// ([Template.visibilityDependencies], [Template.calculationDependencies],
  /// the engine's own reading of `#{name}`), each resolved as the engine
  /// resolves it ([_FormIndex.resolve]); and, for each field so read, what
  /// it reads in turn.
  ///
  /// [fields] are the paths of the fields outside every repeat so read: a
  /// split's new record takes their values, whatever their type, so its
  /// rows show, and compute, as in the original. A name read in the same
  /// row moves with it; a name no element of the form holds is skipped by
  /// the engine in both records alike. [uncarried] names, by label, what is
  /// read where a copy cannot follow: an element in another repeat, or one
  /// the engine finds only by searching the whole form, whose answer then
  /// depends on the rows that exist; or a section. A split of these rows is
  /// refused ([PlacementBlockKind.rowsVisibility]).
  static ({Set<String> fields, List<String> uncarried}) _readOutsideRows(
      FormTemplateModel template, String repeatPath) {
    final form = _FormIndex(template.elementTree);
    final repeat = form.byPath[repeatPath]!;
    final fields = <String>{};
    final uncarried = <String>{};
    final pending = [
      repeat,
      ...repeat.ancestors,
      ...form.inOrder.where((node) => node.path.startsWith('$repeatPath.')),
    ];
    final done = <_FormNode>{};
    while (pending.isNotEmpty) {
      final node = pending.removeLast();
      if (!done.add(node)) continue;
      for (final name in _namesRead(node.element)) {
        final resolved = form.resolve(node, name);
        if (resolved == null) continue;
        final (target, searched) = resolved;
        final inRows = target.path.startsWith('$repeatPath.');
        if (inRows && !searched) continue;
        if (inRows ||
            target.inRepeat ||
            target.element is! FieldTemplate) {
          uncarried.add(getItemLocalString(target.element.label.unlock,
              defaultString: target.element.name ?? target.path));
        } else if (fields.add(target.path)) {
          pending
            ..add(target)
            ..addAll(target.ancestors);
        }
      }
    }
    return (fields: fields, uncarried: uncarried.toList());
  }

  /// The names [element]'s rules and calculation read, as the form engine
  /// reads them: to show or hide it, to assign it a value, or to calculate
  /// its value.
  static Set<String> _namesRead(Template element) => {
        ...element.visibilityDependencies,
        for (final rule in element.rules?.unlockView ?? const <Rule>[])
          if (rule.ruleAction.action == RuleActionType.Assign)
            ...rule.ruleAction.dependencies,
        ...element.calculationDependencies,
      };

  /// Keys an older app wrote into a record's data to name the place and
  /// team it was made in. Nothing reads them: not the server (6.5.12 reads
  /// only the rows' structure keys and `_status`; the place is the
  /// upload's `assignment`), not this app (its form save keeps them as they
  /// are). A record that changes place drops them, a moved one and a split's
  /// new one alike, so that none names a place it is not in; the original
  /// of a split keeps its place, and them.
  static const legacyPlaceKeys = {
    '_orgUnit',
    '_orgUnitName',
    '_orgUnitCode',
    '_assignment',
    '_team',
    '_teamCode',
    '_teamOld',
  };

  /// [data] without [legacyPlaceKeys] at its top, or [data] itself when it
  /// holds none.
  static Map<String, dynamic>? _withoutLegacyPlace(
          Map<String, dynamic>? data) =>
      data == null || !data.keys.any(legacyPlaceKeys.contains)
          ? data
          : {
              for (final MapEntry(:key, :value) in data.entries)
                if (!legacyPlaceKeys.contains(key)) key: value,
            };

  /// Keys of a record's data that name its own identity (its uid, an older
  /// app's serial number) or place; a new record does not take them from
  /// the one it is split from.
  static const _ownKeys = {
    RepeatMetadataNormalizer.submissionUidKey,
    '_serialNumber',
    ...legacyPlaceKeys,
  };

  static const _rowMetadataKeys = {
    RepeatMetadataNormalizer.idKey,
    RepeatMetadataNormalizer.legacyUidKey,
    RepeatMetadataNormalizer.legacyRepeatUidKey,
    RepeatMetadataNormalizer.indexKey,
    RepeatMetadataNormalizer.parentIdKey,
    RepeatMetadataNormalizer.submissionUidKey,
  };

  /// [row] and its nested rows without their identity, which the new record
  /// makes anew.
  static Map<String, dynamic> _withoutRowMetadata(Map<dynamic, dynamic> row) =>
      {
        for (final MapEntry(:key, :value) in row.entries)
          if (!_rowMetadataKeys.contains(key))
            '$key': value is List
                ? [
                    for (final item in value)
                      item is Map ? _withoutRowMetadata(item) : item,
                  ]
                : value is Map
                    ? _withoutRowMetadata(value)
                    : value,
      };

  static String _rowKey(Object? row, int position) =>
      (row is Map ? RepeatMetadataNormalizer.readRepeatRowId(row) : null) ??
      '#$position';

  static int _countRows(Object? value) => switch (value) {
        List() => value.fold(
            0, (total, item) => total + (item is Map ? 1 : 0) + _countRows(item)),
        Map() => value.values.fold(0, (total, item) => total + _countRows(item)),
        _ => 0,
      };

  /// Every text value in [value], at any depth: what a record's data may
  /// use, read as the list sync's keep rule reads it.
  static Set<String> _textValues(Object? value) => switch (value) {
        String() => {value},
        List() => {for (final item in value) ..._textValues(item)},
        Map() => {for (final item in value.values) ..._textValues(item)},
        _ => const {},
      };

  /// The labels of the options of [template]'s choice fields, by option set
  /// and code, in the person's language, from the option sets stored on
  /// the phone: what a select field shows.
  Future<Map<String, Map<String, String>>> _choiceLabels(
      FormTemplateModel template) async {
    final sets = {
      for (final field in template.fields.whereType<FieldTemplate>())
        if ((field.type == ValueType.SelectOne ||
                field.type == ValueType.SelectMulti) &&
            field.optionSet != null)
          field.optionSet!,
    };
    if (sets.isEmpty) return const {};
    final options = await (_database.select(_database.dataOptions)
          ..where((option) => option.optionSet.isIn(sets)))
        .get();
    final labels = <String, Map<String, String>>{};
    for (final option in options) {
      (labels[option.optionSet] ??= {})[option.code] =
          getItemLocalString(option.label, defaultString: option.name);
    }
    return labels;
  }

  /// A row as a short line: up to three of its own field values, its list
  /// entries first, by name (what tells rows apart), then the others in
  /// the form's order, each after its field's label, as the form shows
  /// them: a choice by its label ([choices]; a code no option holds as it
  /// is), a yes/no in words.
  static String _rowText(
      Map<dynamic, dynamic> row,
      SectionTemplate section,
      Map<String, String> entryNames,
      Map<String, Map<String, String>> choices) {
    final entries = <String>[];
    final others = <String>[];
    for (final field in section.children.whereType<FieldTemplate>()) {
      final value = row[field.name];
      if (value == null || '$value'.trim().isEmpty) continue;
      if (field.type == ValueType.Reference) {
        entries.add(entryNames['$value'] ?? '$value');
        continue;
      }
      final labels = choices[field.optionSet] ?? const {};
      final shown = switch (field.type) {
        ValueType.SelectOne => labels['$value'] ?? '$value',
        ValueType.SelectMulti => [
            for (final code in value is List ? value : [value])
              labels['$code'] ?? '$code',
          ].join(Intl.message(', ', name: 'listSeparator')),
        ValueType.Boolean || ValueType.TrueOnly || ValueType.YesNo =>
          value == true || '$value' == 'true'
              ? Intl.message('Yes', name: 'yes')
              : Intl.message('No', name: 'no'),
        _ => '$value',
      };
      final label = getItemLocalString(field.label.unlock,
          defaultString: field.name ?? '');
      others.add(label.isEmpty ? shown : '$label: $shown');
    }
    return [...entries, ...others].take(3).join(' · ');
  }

  /// Null when [toAssignment] is one of the record's [placementTargets];
  /// else the plan that says it is not.
  Future<PlacementPlan?> _checkTarget(DataInstance record, String toAssignment,
      {required String fromOrgUnit}) async {
    final offered = await placementTargets(
        assignmentId: record.assignment!, formId: record.formTemplate);
    if (offered.any((target) => target.assignment == toAssignment)) {
      return null;
    }
    return PlacementPlan(
      blocks: const [PlacementBlock(PlacementBlockKind.notOffered)],
      fromOrgUnit: fromOrgUnit,
      toOrgUnit: fromOrgUnit,
    );
  }

  /// What happens to the list entries [uids] of the record [recordId] when
  /// it, or part of it, goes from [fromOrgUnit] to [toOrgUnit]. In the same
  /// place nothing moves and nothing blocks. Otherwise:
  /// - an entry already in the new place neither moves nor blocks: the
  ///   record goes where it is (a record a list sync left away from its
  ///   entry, which the server listed in its own place, can follow it);
  /// - an entry added on this phone in the old place, whose definition no
  ///   send carried ([ReferenceEntry.definitionSentDate]), goes with it,
  ///   unless another record on the phone uses it, or [usedByRest] (what
  ///   stays behind of a split record) holds it: an entry is in one place
  ///   (two blocks: another record's, and the staying rows',
  ///   [PlacementBlock.stayingRows], whose remedies differ);
  /// - any other entry cannot go to another place: the old place's list, an
  ///   added one whose definition a send carried (the server may hold it in
  ///   the old place, as if listed there, whatever record carried it: one
  ///   since edited away from it, or deleted), another place's, or one not
  ///   on the phone.
  Future<PlacementPlan> _planEntries({
    required String recordId,
    required Set<String> uids,
    required String fromOrgUnit,
    required String toOrgUnit,
    Set<String> usedByRest = const {},
  }) async {
    if (fromOrgUnit == toOrgUnit || uids.isEmpty) {
      return PlacementPlan(fromOrgUnit: fromOrgUnit, toOrgUnit: toOrgUnit);
    }
    final repository = ReferenceEntryRepository(_database);
    final entries = <String, ReferenceEntry>{};
    final list = uids.toList(growable: false);
    for (var start = 0; start < list.length; start += _maxLookupIds) {
      final end = start + _maxLookupIds;
      for (final entry in await repository.findByUids(
          list.sublist(start, end > list.length ? list.length : end).toSet())) {
        entries[entry.uid] = entry;
      }
    }
    final usedBy = await repository.findRecordsUsing(uids);
    final moving = <String>{};
    final fromList = <String>[];
    var notOnPhone = 0;
    final shared = <String>[];
    final sharedWithRows = <String>[];
    for (final uid in list) {
      final entry = entries[uid];
      if (entry == null) {
        notOnPhone++;
        continue;
      }
      final name = entry.displayName;
      if (entry.orgUnitUid == toOrgUnit) {
        continue;
      } else if (entry.addedOnPhone != true ||
          entry.definitionSentDate != null ||
          entry.orgUnitUid != fromOrgUnit) {
        fromList.add(name);
      } else if ((usedBy[uid] ?? const {})
          .any((record) => record != recordId)) {
        shared.add(name);
      } else if (usedByRest.contains(uid)) {
        sharedWithRows.add(name);
      } else {
        moving.add(uid);
      }
    }
    final matches = <ListMatch>[];
    for (final uid in moving) {
      final added = entries[uid]!;
      final listed = await repository.findSameName(
          orgUnitUid: toOrgUnit,
          displayName: added.displayName,
          serverOnly: true);
      if (listed != null) matches.add(ListMatch(added: added, listed: listed));
    }
    return PlacementPlan(
      fromOrgUnit: fromOrgUnit,
      toOrgUnit: toOrgUnit,
      movingEntries: moving,
      listMatches: matches,
      blocks: [
        if (fromList.isNotEmpty || notOnPhone > 0)
          PlacementBlock(PlacementBlockKind.placeListEntries,
              names: fromList, notOnPhone: notOnPhone),
        if (shared.isNotEmpty)
          PlacementBlock(PlacementBlockKind.sharedEntries, names: shared),
        if (sharedWithRows.isNotEmpty)
          PlacementBlock(PlacementBlockKind.sharedEntries,
              names: sharedWithRows, stayingRows: true),
      ],
    );
  }

  /// The names of [orgUnit]'s parents on the phone, root first: those its
  /// path names (ids from the root, separated by commas or slashes) and its
  /// parent. A parent not on the phone is left out.
  Future<List<String>> _parentNames(OrgUnit orgUnit) async {
    final ids = [
      for (final id in orgUnit.path.split(RegExp('[,/]')))
        if (id.isNotEmpty && id != orgUnit.id) id,
    ];
    final parent = orgUnit.parent;
    if (parent != null && !ids.contains(parent)) ids.add(parent);
    if (ids.isEmpty) return const [];
    final rows = await (_database.select(_database.orgUnits)
          ..where((row) => row.id.isIn(ids)))
        .get();
    rows.sort((a, b) => a.level != b.level
        ? a.level.compareTo(b.level)
        : ids.indexOf(a.id).compareTo(ids.indexOf(b.id)));
    return [for (final row in rows) row.name];
  }
}

/// Why a record, or part of it, cannot change place.
enum PlacementBlockKind {
  /// It left the phone once, so the server may hold it, or it is deleted
  /// ([RecordPlacement.canChangePlace]).
  notAllowed,

  /// Its form version, its place or its data cannot be read on the phone.
  unreadable,

  /// The add rules do not offer its form on that assignment.
  notOffered,

  /// It holds entries of a list other than the new place's (its own
  /// place's, entries added on this phone whose definition a send carried
  /// there, a third place's, or not on the phone), which cannot go to
  /// another place.
  placeListEntries,

  /// It holds entries added on this phone that another record, or what
  /// stays of a split record ([PlacementBlock.stayingRows]), uses too: an
  /// entry is in one place.
  sharedEntries,

  /// A split takes some rows, never none, and never every row the record
  /// holds: all of one repeat's only while another repeat keeps rows.
  rowsChoice,

  /// An entry the person chose to take from the new place's list is no
  /// longer there (a list sync ran between the choice and the change).
  listChanged,

  /// Whether a split's rows show depends on what a new record cannot take
  /// ([PlacementBlock.names]): an element of another repeat, or one the
  /// form engine finds only by searching the whole form. In the new record
  /// the rows could be hidden, and its first save would drop them.
  rowsVisibility,
}

class PlacementBlock {
  const PlacementBlock(this.kind,
      {this.names = const [], this.notOnPhone = 0, this.stayingRows = false});

  final PlacementBlockKind kind;

  /// The entries that block it, by name, for [PlacementBlockKind
  /// .placeListEntries] and [PlacementBlockKind.sharedEntries]; the
  /// elements, by label, for [PlacementBlockKind.rowsVisibility].
  final List<String> names;

  /// How many of the entries that block it are not on the phone: they have
  /// no name to give, and an id tells the person nothing.
  final int notOnPhone;

  /// For [PlacementBlockKind.sharedEntries] of a split: only rows that stay
  /// in the record use the entries, so taking those rows along clears the
  /// block too. Otherwise another record uses them, whose own move this
  /// record blocks alike: only removing them from one of the two does.
  final bool stayingRows;
}

/// What a move or a split does, or what blocks it.
class PlacementPlan {
  const PlacementPlan({
    required this.fromOrgUnit,
    required this.toOrgUnit,
    this.blocks = const [],
    this.movingEntries = const {},
    this.listMatches = const [],
    this.leftEmpty = const [],
  });

  final String fromOrgUnit;
  final String toOrgUnit;
  final List<PlacementBlock> blocks;

  /// The entries added on this phone that go to the new place.
  final Set<String> movingEntries;

  /// A split's: the labels of the fields outside the rows whose values the
  /// new record leaves empty ([RecordPlacement.splitCopies]), in the
  /// form's order.
  final List<String> leftEmpty;

  /// This plan, the new record leaving [labels] empty.
  PlacementPlan withLeftEmpty(List<String> labels) => PlacementPlan(
        fromOrgUnit: fromOrgUnit,
        toOrgUnit: toOrgUnit,
        blocks: blocks,
        movingEntries: movingEntries,
        listMatches: listMatches,
        leftEmpty: labels,
      );

  /// The [movingEntries] whose name the new place's list (its server
  /// entries on the phone) holds, by the add flow's own name rule
  /// ([ReferenceEntryRepository.findSameName]): each can go as it is, a
  /// new entry there, or give way to the list's ([RecordPlacement.move]'s
  /// and [RecordPlacement.split]'s `fromList`).
  final List<ListMatch> listMatches;

  bool get allowed => blocks.isEmpty;

  bool get placeChanges => fromOrgUnit != toOrgUnit;
}

/// An entry added on this phone that a change of place carries, and the
/// new place's list entry of the same name.
class ListMatch {
  const ListMatch({required this.added, required this.listed});

  final ReferenceEntry added;
  final ReferenceEntry listed;
}

class PlacementBlocked implements Exception {
  const PlacementBlocked(this.blocks);

  final List<PlacementBlock> blocks;

  @override
  String toString() =>
      'Placement blocked: ${blocks.map((b) => b.kind.name).join(', ')}';
}

class _Source {
  const _Source({
    required this.record,
    required this.template,
    required this.orgUnit,
    required this.occurrences,
  });

  final DataInstance record;
  final FormTemplateModel template;
  final String orgUnit;
  final List<ReferenceValueOccurrence> occurrences;
}

/// A repeat a record can be split by, and its rows.
class SplitRepeat {
  const SplitRepeat({
    required this.path,
    required this.label,
    required this.rows,
  });

  /// The repeat's names from the root, as the record's data nests it.
  final String path;
  final String label;
  final List<SplitRow> rows;
}

class SplitRow {
  const SplitRow({
    required this.key,
    required this.index,
    required this.text,
    required this.innerRows,
  });

  /// The row's id (`_id`), or its position when it has none.
  final String key;

  /// Its place in the repeat, from 1.
  final int index;

  /// Up to three of its values.
  final String text;

  /// The nested rows that go with it.
  final int innerRows;
}

/// A form version's elements as the form engine finds them by name.
class _FormIndex {
  _FormIndex(Iterable<Template> roots) {
    _roots = _add(roots, const [], '', inRepeat: false);
  }

  late final List<_FormNode> _roots;

  /// Every element, depth first, in the form's order.
  final List<_FormNode> inOrder = [];

  /// Every named element, by its path of names from the root, as the
  /// record's data nests it.
  final Map<String, _FormNode> byPath = {};

  List<_FormNode> _add(Iterable<Template> elements, List<_FormNode> ancestors,
      String parent,
      {required bool inRepeat}) {
    final nodes = <_FormNode>[];
    for (final element in elements) {
      final name = element.name;
      final path = name == null || name.isEmpty
          ? parent
          : parent.isEmpty
              ? name
              : '$parent.$name';
      final node = _FormNode(element, path, ancestors, inRepeat: inRepeat);
      nodes.add(node);
      inOrder.add(node);
      if (name != null && name.isNotEmpty) byPath.putIfAbsent(path, () => node);
      if (element is SectionTemplate) {
        node.children = _add(element.children, [node, ...ancestors], path,
            inRepeat: inRepeat || element.repeatable);
      }
    }
    return nodes;
  }

  /// The element [name] means to [from], as the engine resolves it
  /// (`findElementInParentSection`): among the elements of each section
  /// that holds [from], nearest first, the root last (a repeat's row holds
  /// its repeat's elements); else the first of that name in the whole form,
  /// depth first ([searched]), which the engine finds only in the rows that
  /// exist. Null when no element has that name.
  (_FormNode, bool searched)? resolve(_FormNode from, String name) {
    for (final level in [
      for (final ancestor in from.ancestors) ancestor.children,
      _roots,
    ]) {
      for (final node in level) {
        if (node.element.name == name) return (node, false);
      }
    }
    for (final node in inOrder) {
      if (node.element.name == name) return (node, true);
    }
    return null;
  }
}

class _FormNode {
  _FormNode(this.element, this.path, this.ancestors, {required this.inRepeat});

  final Template element;
  final String path;

  /// The sections that hold it, nearest first.
  final List<_FormNode> ancestors;

  /// It is in a repeat's rows.
  final bool inRepeat;

  List<_FormNode> children = const [];
}

class _SplitParts {
  const _SplitParts(this.plan, {this.source, this.remaining, this.newData});

  final PlacementPlan plan;
  final _Source? source;
  final Map<String, dynamic>? remaining;
  final Map<String, dynamic>? newData;
}

class _Blocked {
  _Blocked(List<PlacementBlock> blocks)
      : plan = PlacementPlan(fromOrgUnit: '', toOrgUnit: '', blocks: blocks);

  final PlacementPlan plan;
}

/// A record's place as the person reads it ([RecordPlacement.placeLineOf]).
class PlaceLine {
  const PlaceLine({
    required this.assignment,
    required this.orgUnit,
    required this.name,
    this.code,
    this.parents = const [],
  });

  final String assignment;
  final String orgUnit;
  final String name;
  final String? code;

  /// The names of the place's parents, root first.
  final List<String> parents;

  /// The place in plain text (a log, an export): its code, when it has
  /// one, then its name, «0412 الاسم» ([placeLabelOf]).
  String get label => placeLabelOf(code: code, name: name, id: orgUnit);

  /// The place's name as a screen shows it, its code after it
  /// (`PlaceLabel`): its id when it has no name on the phone.
  String get displayName => placeNameOf(name: name, id: orgUnit);
}

/// A record's place cannot be told: it has no assignment, or its assignment
/// is not on the phone.
class RecordPlaceUnavailable implements Exception {
  const RecordPlaceUnavailable(this.message);

  final String message;

  @override
  String toString() => message;
}

/// An assignment a new record of a form can be made on: its place and
/// its team, named as the assignment list names them.
class AddTarget {
  const AddTarget({
    required this.assignment,
    required this.orgUnit,
    required this.orgUnitLabel,
    required this.orgUnitName,
    required this.team,
    required this.teamLabel,
    this.orgUnitCode,
    this.parentName,
    this.addPermission = true,
  });

  final String assignment;
  final String orgUnit;
  final String? orgUnitCode;

  /// The grant holds the add permission, not only the edit one: the server
  /// serves the place's list ([RecordPlacement.placementTargets]).
  final bool addPermission;

  /// The place's code and name, in plain text ([placeLabelOf]): what the
  /// targets are sorted and searched by.
  final String orgUnitLabel;

  /// The place's name as a screen shows it, before its code: its id when
  /// it has no name on the phone.
  final String orgUnitName;

  /// The name of the place's nearest parent on the phone: what tells two
  /// places of one name apart.
  final String? parentName;
  final String team;
  final String teamLabel;
}

/// Where a new record of [formId] can be made, in [activityId], as one
/// statement over the assignments, by the assignment list's own rule: an
/// assignment the list shows ([AssignmentsDao.listedWhere]: enabled, in
/// the activity), granted the form with a grant that can add a record
/// ([grantAllowsAddingWhere], as the server decides), the form stored on
/// the phone (the list's form sheet offers only those). Each assignment's
/// place joins [orgUnits] ([RecordPlacement.orgUnitJoin]), and [joins]
/// after it; the columns are the reader's. One row per assignment, read
/// in one pass: [readAddTargets] and the summary's places read this rule
/// and no other.
JoinedSelectStatement<HasResultSet, dynamic> selectAddTargets(
  AppDatabase db, {
  required String activityId,
  required String formId,
  required $OrgUnitsTable orgUnits,
  List<Join<HasResultSet, dynamic>> joins = const [],
  bool distinct = false,
}) {
  final assignments = db.assignments;
  final grants = db.assignmentForms;
  final forms = db.formTemplates;
  return db.selectOnly(assignments, distinct: distinct).join([
    innerJoin(
        grants,
        grants.assignment.equalsExp(assignments.id) &
            grants.form.equals(formId),
        useColumns: false),
    RecordPlacement.orgUnitJoin(assignments, orgUnits, useColumns: false),
    ...joins,
  ])
    ..where(addGrantWhere(assignments, grants, activityId: activityId) &
        existsQuery(db.selectOnly(forms)
          ..addColumns([forms.id])
          ..where(forms.id.equals(formId))));
}

/// The add rule's condition on an assignment and its grant of a form, the
/// form aside: the assignment is listed ([AssignmentsDao.listedWhere]:
/// enabled), in [activityId], and the grant can add a record
/// ([grantAllowsAddingWhere], as the server decides). [selectAddTargets]
/// adds the form, and that the form is stored on the phone.
Expression<bool> addGrantWhere(
  $AssignmentsTable assignments,
  $AssignmentFormsTable grants, {
  required String activityId,
}) =>
    assignments.activity.equals(activityId) &
    AssignmentsDao.listedWhere(assignments) &
    grantAllowsAddingWhere(grants);

/// The assignments of [activityId] on which a new record of [formId] can
/// be made ([selectAddTargets]), in the assignment list's order, each with
/// its place's nearest parent and its team's name.
///
/// No other rule: this is the list's access, not a path around it.
Future<List<AddTarget>> readAddTargets(
  AppDatabase db, {
  required String activityId,
  required String formId,
}) async {
  final assignments = db.assignments;
  final grants = db.assignmentForms;
  final orgUnits = db.orgUnits;
  final parents = db.alias(db.orgUnits, 'parent_unit');
  final teams = db.teams;
  final rows = await (selectAddTargets(db,
          activityId: activityId,
          formId: formId,
          orgUnits: orgUnits,
          joins: [
            leftOuterJoin(parents, parents.id.equalsExp(orgUnits.parent),
                useColumns: false),
            leftOuterJoin(teams, teams.id.equalsExp(assignments.team),
                useColumns: false),
          ])
        ..addColumns([
          assignments.id,
          assignments.orgUnit,
          assignments.team,
          orgUnits.code,
          orgUnits.name,
          parents.name,
          teams.code,
          grants.canAddSubmissions,
        ])
        ..orderBy(AssignmentsDao.listOrder(assignments, orgUnits)))
      .get();
  if (rows.isEmpty) return const [];
  // A supervisor's managed teams name their assignments by uid.
  final managedCodes = {
    for (final team in await db.select(db.managedTeams).get())
      if (team.uid != null) team.uid!: team.code,
  };
  return [
    for (final row in rows)
      if (row.read(assignments.orgUnit) case final orgUnit?)
        AddTarget(
          assignment: row.read(assignments.id)!,
          orgUnit: orgUnit,
          orgUnitCode: row.read(orgUnits.code),
          orgUnitLabel: placeLabelOf(
              code: row.read(orgUnits.code),
              name: row.read(orgUnits.name),
              id: orgUnit),
          orgUnitName: placeNameOf(name: row.read(orgUnits.name), id: orgUnit),
          parentName: row.read(parents.name),
          team: row.read(assignments.team)!,
          teamLabel: teamLabelOf(row.read(teams.code) ??
              managedCodes[row.read(assignments.team)]),
          addPermission: row.read(grants.canAddSubmissions) == true,
        ),
  ];
}

/// A team as the app names it: «الفريق» and its code, isolated (teamWithCode);
/// «الفريق» alone when it has none. Looked up by name, as `team` is, so that
/// it reads the same wherever the messages are loaded.
String teamLabelOf(String? code) {
  final shown = code?.trim() ?? '';
  return shown.isEmpty
      ? Intl.message('team')
      : Intl.message('Team $shown', name: 'teamWithCode', args: [shown]);
}
