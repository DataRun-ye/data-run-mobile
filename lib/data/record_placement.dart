import 'package:datarunmobile/data/assignment_form_grants.dart';
import 'package:datarunmobile/data/reference_entry_repository.dart';
import 'package:datarunmobile/database/app_database.dart';
import 'package:datarunmobile/database/extensions/form_template_version.extension.dart';
import 'package:datarunmobile/database/shared/form_template_model.dart';
import 'package:datarunmobile/database/shared/submission_status.dart';
import 'package:datarunmobile/database/shared/value_type.dart';
import 'package:datarunmobile/features/data_instance/application/reference_value_extractor.dart';
import 'package:drift/drift.dart'
    show BooleanExpressionOperators, OrderingTerm, Value;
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
  /// The place of a record on [assignmentId] as the person reads it: its
  /// name, its code and its parents, whatever its level. Null when the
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
  /// place before it is made: its form's latest version has a list field
  /// and the place has no entry from the server on the phone, as when the
  /// record is about to be made in a place the person did not mean.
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
    return !await ReferenceEntryRepository(_database)
        .hasServerEntries(orgUnit);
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

  /// Whether [record] may change place (move or split) on the phone: the
  /// server does not hold it yet. A draft, a final record, or one whose send
  /// failed and was never received; never one being sent, sent, refused
  /// (E4127 among them says the server has it), deleted, or one the server
  /// answered it holds (`isToUpdate`).
  static bool canChangePlace(DataInstance record) =>
      !record.isToUpdate &&
      !record.deleted &&
      const {
        InstanceSyncStatus.draft,
        InstanceSyncStatus.finalized,
        InstanceSyncStatus.syncFailed,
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
  /// place. Its data and its state stay as they were. Throws
  /// [PlacementBlocked] when something blocks it; nothing is written then.
  Future<PlacementPlan> move({
    required String recordId,
    required String toAssignment,
  }) =>
      _database.transaction(() async {
        final plan =
            await planMove(recordId: recordId, toAssignment: toAssignment);
        if (!plan.allowed) throw PlacementBlocked(plan.blocks);
        final now = Value(DateTime.now().toUtc());
        await (_database.update(_database.dataInstances)
              ..where((row) => row.id.equals(recordId)))
            .write(DataInstancesCompanion(
          assignment: Value(toAssignment),
          lastModifiedDate: now,
          updatedAtClient: now,
        ));
        await _moveEntries(plan);
        return plan;
      });

  Future<void> _moveEntries(PlacementPlan plan) async {
    if (!plan.placeChanges || plan.movingEntries.isEmpty) return;
    await (_database.update(_database.referenceEntries)
          ..where((row) =>
              row.uid.isIn(plan.movingEntries) &
              row.addedOnPhone.equals(true) &
              row.orgUnitUid.equals(plan.fromOrgUnit)))
        .write(ReferenceEntriesCompanion(orgUnitUid: Value(plan.toOrgUnit)));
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

  /// Null when [toAssignment] is one the add rules offer the record's form
  /// on, besides its own; else the plan that says it is not.
  Future<PlacementPlan?> _checkTarget(DataInstance record, String toAssignment,
      {required String fromOrgUnit}) async {
    final offered = await otherTargets(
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
  /// place nothing moves and nothing blocks. Otherwise an entry added on this
  /// phone in the old place goes with it, unless another record on the phone
  /// uses it, or [usedByRest] (what stays behind of a split record) holds
  /// it: an entry is in one place. Any other entry (from the old place's
  /// list, or not on the phone) cannot go to another place.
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
    final shared = <String>[];
    for (final uid in list) {
      final entry = entries[uid];
      final name = entry?.displayName ?? uid;
      if (entry == null ||
          entry.addedOnPhone != true ||
          entry.orgUnitUid != fromOrgUnit) {
        fromList.add(name);
      } else if (usedByRest.contains(uid) ||
          (usedBy[uid] ?? const {}).any((record) => record != recordId)) {
        shared.add(name);
      } else {
        moving.add(uid);
      }
    }
    return PlacementPlan(
      fromOrgUnit: fromOrgUnit,
      toOrgUnit: toOrgUnit,
      movingEntries: moving,
      blocks: [
        if (fromList.isNotEmpty)
          PlacementBlock(PlacementBlockKind.placeListEntries, names: fromList),
        if (shared.isNotEmpty)
          PlacementBlock(PlacementBlockKind.sharedEntries, names: shared),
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
  /// The server holds it, or it is being sent, refused or deleted
  /// ([RecordPlacement.canChangePlace]).
  notAllowed,

  /// Its form version, its place or its data cannot be read on the phone.
  unreadable,

  /// The add rules do not offer its form on that assignment.
  notOffered,

  /// It holds entries of its place's list (or not on the phone), which are
  /// that place's and cannot go to another.
  placeListEntries,

  /// It holds entries added on this phone that another record, or what
  /// stays of a split record, uses too: an entry is in one place.
  sharedEntries,

  /// A split takes some rows, never none nor all.
  rowsChoice,
}

class PlacementBlock {
  const PlacementBlock(this.kind, {this.names = const []});

  final PlacementBlockKind kind;

  /// The entries that block it, by name, for [PlacementBlockKind
  /// .placeListEntries] and [PlacementBlockKind.sharedEntries].
  final List<String> names;
}

/// What a move or a split does, or what blocks it.
class PlacementPlan {
  const PlacementPlan({
    required this.fromOrgUnit,
    required this.toOrgUnit,
    this.blocks = const [],
    this.movingEntries = const {},
  });

  final String fromOrgUnit;
  final String toOrgUnit;
  final List<PlacementBlock> blocks;

  /// The entries added on this phone that go to the new place.
  final Set<String> movingEntries;

  bool get allowed => blocks.isEmpty;

  bool get placeChanges => fromOrgUnit != toOrgUnit;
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

  /// The place's name and, when it has one, its code: «الاسم (الكود)».
  String get nameAndCode =>
      code == null || code!.isEmpty ? name : '$name ($code)';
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
    required this.team,
    required this.teamLabel,
    this.orgUnitCode,
  });

  final String assignment;
  final String orgUnit;
  final String? orgUnitCode;

  /// The place's code and name.
  final String orgUnitLabel;
  final String team;
  final String teamLabel;
}

/// The assignments of [activityId] on which a new record of [formId] can
/// be made, by the assignment list's own rule: an assignment the list
/// shows (its own statement, [AssignmentsDao.allAssignments]: enabled, in
/// the activity), granted the form with a grant that can add a record
/// ([grantAllowsAdding], as the server decides), whose form is stored on
/// the phone (the list's form sheet offers only those). In the list's
/// order.
///
/// No other rule: this is the list's access, not a path around it.
Future<List<AddTarget>> readAddTargets(
  AppDatabase db, {
  required String activityId,
  required String formId,
}) async {
  final stored = await (db.selectOnly(db.formTemplates)
        ..addColumns([db.formTemplates.id])
        ..where(db.formTemplates.id.equals(formId)))
      .getSingleOrNull();
  if (stored == null) return const [];
  final grants = db.assignmentForms;
  final granted = {
    ...await (db.selectOnly(grants)
          ..addColumns([grants.assignment])
          ..where(grants.form.equals(formId) & grantAllowsAddingWhere(grants)))
        .map((row) => row.read(grants.assignment)!)
        .get(),
  };
  if (granted.isEmpty) return const [];
  final listed =
      await db.assignmentsDao.allAssignments(activityId: activityId);
  return [
    for (final assignment in listed)
      if (granted.contains(assignment.id))
        AddTarget(
          assignment: assignment.id,
          orgUnit: assignment.orgUnit.id,
          orgUnitCode: assignment.orgUnit.code,
          orgUnitLabel: [assignment.orgUnit.code, assignment.orgUnit.name]
              .where((part) => part != null && part.isNotEmpty)
              .join(' '),
          team: assignment.team.id,
          teamLabel: teamLabelOf(assignment.team.code),
        ),
  ];
}

/// A team as the app names it: «الفريق» and its code.
String teamLabelOf(String? code) =>
    '${Intl.message('team')} ${code ?? ''}'.trim();
