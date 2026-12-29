import 'dart:convert';

import 'package:datarunmobile/core/code_generator.dart';
import 'package:datarunmobile/core/data_instance/form_data_util.dart';
import 'package:datarunmobile/core/util/place_label.dart';
import 'package:datarunmobile/core/data_instance/repeat_metadata_normalizer.dart';
import 'package:datarunmobile/core/exception/failure_snapshot.dart';
import 'package:datarunmobile/core/exception/final_refusal.dart';
import 'package:datarunmobile/core/sync/sync_summary_model.dart';
import 'package:datarunmobile/core/util/string_extension.dart';
import 'package:datarunmobile/data/record_placement.dart';
import 'package:datarunmobile/database/app_database.dart';
import 'package:datarunmobile/database/dao/data_submissions_dao_expression_extension.dart';
import 'package:datarunmobile/database/shared/d_identifiable_model.dart';
import 'package:datarunmobile/database/shared/submission_status.dart';
import 'package:datarunmobile/database/shared/submission_summary.dart';
import 'package:datarunmobile/database/shared/submission_sync_status_model.dart';
import 'package:datarunmobile/database/shared/submissions_filter.dart';
import 'package:datarunmobile/database/tables/data_submissions.table.dart';
import 'package:drift/drift.dart';
import 'package:fast_immutable_collections/fast_immutable_collections.dart';

part 'data_submissions_dao.g.dart';

@DriftAccessor(tables: [DataInstances])
class DataInstancesDao extends DatabaseAccessor<AppDatabase>
    with _$DataInstancesDaoMixin {
  DataInstancesDao(AppDatabase db) : super(db);

  /// Reads the records among [ids] that are ready to send and marks them
  /// uploading, in one transaction, so no save lands between the read and
  /// the mark. The mark takes a record only if it is still ready to send, and
  /// only the records it marked are returned to be sent. A save made
  /// meanwhile keeps the state the person gave it; its edit goes with the
  /// next send.
  ///
  /// In the same transaction, before any request, the list entries the
  /// marked records' upload may define take the mark's date, unless an
  /// earlier send dated them (`RecordPlacement.dateDefinitionsSent`): from
  /// then on the server may hold them where the records are.
  Future<List<DataInstance>> prepareUpload(Iterable<String> ids) {
    return transaction(() async {
      final submissions = await (select(dataInstances)
            ..where((f) => f.id.isIn(ids) & _readyToSend(f)))
          .get();

      if (submissions.isEmpty) {
        return const <DataInstance>[];
      }

      final now = DateTime.now().toUtc();
      final marked = await _markUploading(submissions, now);
      final prepared = await _persistRepeatMetadataBeforeUpload(marked);
      await RecordPlacement(attachedDatabase)
          .dateDefinitionsSent(prepared, at: now);
      return prepared;
    });
  }

  static Expression<bool> _readyToSend($DataInstancesTable table) =>
      table.syncState.isIn([
        InstanceSyncStatus.finalized.name,
        InstanceSyncStatus.syncFailed.name,
      ]);

  Future<void> applyUploadResult(
    List<DataInstance> submissions,
    ImportSummaryModel summary,
  ) async {
    final now = DateTime.now().toUtc();
    final updates = <_PerRowUpdate>[];

    for (final submission in submissions) {
      final id = submission.id;
      final failedValue = summary.failed[id];
      final succeeded =
          summary.created.contains(id) || summary.updated.contains(id);

      if (succeeded) {
        updates.add(_PerRowUpdate(
          id: id,
          syncState: InstanceSyncStatus.synced,
          lastSyncMessage: null,
          lastSyncDate: now,
          serverHoldsIt: true,
        ));
      } else {
        final failure = summary.failed.containsKey(id)
            ? FailureSnapshot.fromServerResponse(failedValue)
            : FailureSnapshot.badResponse();
        final finalCode = FinalRefusal.codeOf(failure.serverFailure);
        updates.add(_PerRowUpdate(
          id: id,
          syncState: finalCode != null
              ? InstanceSyncStatus.refused
              : InstanceSyncStatus.syncFailed,
          lastSyncMessage: failure.encode(),
          lastSyncDate: now,
          serverHoldsIt: finalCode == FinalRefusal.alreadyReceived,
        ));
      }
    }

    await _applyRowUpdates(updates);
  }

  Future<void> markUploadFailed(
    List<DataInstance> submissions,
    FailureSnapshot failure,
  ) async {
    final now = DateTime.now().toUtc();
    await _applyRowUpdates(submissions.map((submission) => _PerRowUpdate(
          id: submission.id,
          syncState: InstanceSyncStatus.syncFailed,
          lastSyncMessage: failure.encode(),
          lastSyncDate: now,
          serverHoldsIt: false,
        )));
  }

  /// Marks each record of [failures], by id, failed with its own reason:
  /// records that could not be sent, found before the request.
  Future<void> markEachUploadFailed(Map<String, FailureSnapshot> failures) {
    final now = DateTime.now().toUtc();
    return _applyRowUpdates(failures.entries.map((failure) => _PerRowUpdate(
          id: failure.key,
          syncState: InstanceSyncStatus.syncFailed,
          lastSyncMessage: failure.value.encode(),
          lastSyncDate: now,
          serverHoldsIt: false,
        )));
  }

  /// Writes a send's result. Its outcome (state, reason, time) goes only to a
  /// record still marked uploading, which belongs to this send (the session
  /// sends one upload at a time). A record the person saved while the request
  /// was out keeps the state they gave it, and its edit goes with the next
  /// send.
  ///
  /// That the server holds the record (`isToUpdate`) is recorded when an
  /// answer says so, whatever the person did since, and is never cleared: a
  /// failed send says nothing about an earlier successful one, and the delete
  /// guard relies on it.
  Future<void> _applyRowUpdates(Iterable<_PerRowUpdate> updates) async {
    if (updates.isEmpty) return;

    await transaction(() async {
      for (final updateValue in updates) {
        await (update(dataInstances)
              ..where((table) =>
                  table.id.equals(updateValue.id) &
                  table.syncState.equals(InstanceSyncStatus.uploading.name)))
            .write(DataInstancesCompanion(
          syncState: Value(updateValue.syncState),
          lastSyncMessage: Value(updateValue.lastSyncMessage),
          lastSyncDate: Value(updateValue.lastSyncDate),
        ));
        if (updateValue.serverHoldsIt) {
          await (update(dataInstances)
                ..where((table) => table.id.equals(updateValue.id)))
              .write(const DataInstancesCompanion(isToUpdate: Value(true)));
        }
      }
    });
  }

  Future<List<DataInstance>> _persistRepeatMetadataBeforeUpload(
      List<DataInstance> submissions) async {
    final normalizedSubmissions = <DataInstance>[];
    final changedSubmissions = <DataInstance>[];
    final now = DateTime.now().toUtc();

    for (final submission in submissions) {
      final formData = submission.formData;
      if (formData == null) {
        normalizedSubmissions.add(submission);
        continue;
      }

      final normalizedFormData = RepeatMetadataNormalizer.normalizeFormData(
        formData,
        submissionUid: submission.id,
      );

      if (jsonEncode(normalizedFormData) == jsonEncode(formData)) {
        normalizedSubmissions.add(submission);
        continue;
      }

      final normalizedSubmission = submission.copyWith(
        formData: Value(normalizedFormData),
        lastModifiedDate: Value(now),
        updatedAtClient: Value(now),
      );

      normalizedSubmissions.add(normalizedSubmission);
      changedSubmissions.add(normalizedSubmission);
    }

    if (changedSubmissions.isNotEmpty) {
      await transaction(() async {
        for (final submission in changedSubmissions) {
          await writeRecord(
            submission.id,
            data: submission.formData,
            alongside: DataInstancesCompanion(
              lastModifiedDate: Value(now),
              updatedAtClient: Value(now),
            ),
          );
        }
      });
    }

    return normalizedSubmissions;
  }

  Future<DataInstance?> getById(String id) {
    return (select(dataInstances)..where((tbl) => tbl.id.equals(id)))
        .getSingleOrNull();
  }

  // The record writer: [insertRecord], [writeRecord] and [deleteRecords]
  // are the only statements on the phone that make a record, write its data
  // or delete a record that holds data ([deleteNeverSavedDraft] deletes only
  // a draft that holds none). The other statements here write a record's
  // state, never its data. What a change writes alongside a record's data is
  // written with it, in the same statement.

  /// Makes [record], with its data or without: a new draft, a split's new
  /// record.
  Future<DataInstance> insertRecord(DataInstancesCompanion record) =>
      into(dataInstances).insertReturning(record);

  /// Writes the record [id]: [data], its data whole, unless null, which
  /// leaves the data as stored; and [alongside], the record's other
  /// columns this change writes, in the same statement.
  Future<void> writeRecord(
    String id, {
    Map<String, dynamic>? data,
    DataInstancesCompanion alongside = const DataInstancesCompanion(),
  }) async {
    if (alongside.id.present ||
        alongside.rowid.present ||
        alongside.formData.present) {
      throw ArgumentError.value(
          alongside, 'alongside', 'names the record, or holds its data');
    }
    await (update(dataInstances)..where((t) => t.id.equals(id)))
        .write(alongside.copyWith(formData: Value.absentIfNull(data)));
  }

  /// Deletes the records [ids], their data with them; returns how many it
  /// deleted.
  Future<int> deleteRecords(Iterable<String> ids) =>
      (delete(dataInstances)..where((t) => t.id.isIn(ids))).go();

  /// A new draft of the latest version of [templateId] on the phone (or
  /// [templateVersionId]). The read of the version and the insert are one
  /// transaction: a sync's versions replace, which deletes a version no
  /// record uses, cannot run between them and leave the draft pointing at
  /// a version that is gone.
  Future<DataInstance> createDraft({
    String? assignmentId,
    required String templateId,
    String? templateVersionId,
  }) =>
      transaction(() async {
        final templateModel = await getTemplateByVersionOrLatest(
            templateId: templateId, versionId: templateVersionId);

        final entry = DataInstancesCompanion.insert(
          id: CodeGenerator.generateUid(),
          formTemplate: templateModel.id,
          templateVersion: templateModel.versionUid,
          assignment: Value(assignmentId),
          syncState: InstanceSyncStatus.draft,
          isToUpdate: false,
          startEntryTime: Value(DateTime.now().toUtc()),
          updatedAtClient: Value(DateTime.now().toUtc()),
          createdDate: Value(DateTime.now().toUtc()),
          lastModifiedDate: Value(DateTime.now().toUtc()),
        );

        return insertRecord(entry);
      });

  /// Deletes the record [id] only while it is a draft that holds no form
  /// data (never saved) and that the server never held: a new form left with
  /// nothing entered. A record saved even once, made final or sent is never
  /// touched. Returns whether it was deleted.
  Future<bool> deleteNeverSavedDraft(String id) async {
    final deleted = await (delete(dataInstances)
          ..where((t) =>
              t.id.equals(id) &
              t.formData.isNull() &
              t.syncState.equals(InstanceSyncStatus.draft.name) &
              t.isToUpdate.equals(false)))
        .go();
    return deleted > 0;
  }

  /// The form's save: the record [id]'s [data] whole (none leaves it as
  /// stored), and the record a draft again, dated.
  Future<void> updateData(String id, {Map<String, dynamic>? data}) {
    final now = Value(DateTime.now().toUtc());
    return writeRecord(
      id,
      data: data,
      alongside: DataInstancesCompanion(
          syncState: Value(InstanceSyncStatus.draft),
          lastModifiedDate: now,
          updatedAtClient: now),
    );
  }

  Future<void> markFinal(String id) async {
    final now = Value(DateTime.now().toUtc());
    await (update(dataInstances)..where((t) => t.id.equals(id))).write(
      DataInstancesCompanion(
          syncState: Value(InstanceSyncStatus.finalized),
          finishedEntryTime: now,
          lastModifiedDate: now,
          updatedAtClient: now),
    );
  }

  /// Queues again every submission still marked as uploading, and returns how
  /// many. Call it when a session opens, when no upload can be in flight: such
  /// a row was cut off when the app last stopped (killed, crashed, or
  /// restarted into an update) and would otherwise never be offered for
  /// sending again. Sending it again is safe: the server saves by uid, and
  /// the record keeps the date its send was marked with, so it can no longer
  /// change place (`RecordPlacement.canChangePlace`): the cut-off request
  /// may have reached the server.
  Future<int> requeueInterruptedUploads() {
    return (update(dataInstances)
          ..where((t) => t.syncState.equals(InstanceSyncStatus.uploading.name)))
        .write(const DataInstancesCompanion(
      syncState: Value(InstanceSyncStatus.finalized),
    ));
  }

  /// Marks each of [submissions] uploading if it is still ready to send, and
  /// returns those it marked. The mark's date (`lastSyncDate`, [now]) is
  /// written before the request goes out, and no later write clears it: it
  /// is how the phone knows a record left it
  /// (`RecordPlacement.canChangePlace`).
  Future<List<DataInstance>> _markUploading(
      List<DataInstance> submissions, DateTime now) async {
    final marked = <DataInstance>[];

    for (final submission in submissions) {
      final count = await (update(dataInstances)
            ..where((t) => t.id.equals(submission.id) & _readyToSend(t)))
          .write(DataInstancesCompanion(
        syncState: Value(InstanceSyncStatus.uploading),
        lastSyncMessage: const Value(null),
        lastSyncDate: Value(now),
      ));
      if (count > 0) marked.add(submission);
    }

    return marked;
  }

  /// watch the status of submission belonging to an
  /// item (i.e, the aggregation level) (e.g. Assignment, Form,..)
  /// by passing the item id and the item level
  Selectable<SubmissionSyncStatusModel> selectStatusByLevel({
    String? formId,
    String? assignmentId,
    String? submissionId,
  }) {
    assert(formId != null || assignmentId != null || submissionId != null);

    Expression<bool> byLevel = Constant(true);

    if (formId != null) {
      byLevel = dataInstances.formTemplate.equals(formId);
    }

    if (assignmentId != null) {
      byLevel = byLevel & dataInstances.assignment.equals(assignmentId);
    }

    if (submissionId != null) {
      byLevel = byLevel & dataInstances.id.equals(submissionId);
    }

    final syncState = dataInstances.syncState;
    final count = dataInstances.id.count();

    var query = selectOnly(dataInstances)
      ..addColumns([syncState, count])
      ..where(byLevel & dataInstances.deleted.isNotValue(true));

    if (assignmentId != null) {
      query = query..where(dataInstances.assignment.equals(assignmentId));
    }

    if (submissionId != null) {
      query = query..where(dataInstances.id.equals(submissionId));
    }

    query = query..groupBy([dataInstances.syncState]);

    return query.map((row) {
      final syncState = row.read(dataInstances.syncState)!;
      return SubmissionSyncStatusModel(
          syncState: InstanceSyncStatus.getValue(syncState),
          count: row.read(count)!);
    });
  }

  /// How many records each assignment of [activityId] holds in each state,
  /// deleted ones left out: every badge of the assignment list from one
  /// statement.
  Selectable<({String assignment, InstanceSyncStatus state, int count})>
      selectStatusByAssignment(String activityId) {
    final assignments = attachedDatabase.assignments;
    final count = dataInstances.id.count();
    final query = selectOnly(dataInstances).join([
      innerJoin(assignments, assignments.id.equalsExp(dataInstances.assignment),
          useColumns: false),
    ])
      ..addColumns([dataInstances.assignment, dataInstances.syncState, count])
      ..where(assignments.activity.equals(activityId) &
          dataInstances.deleted.isNotValue(true))
      ..groupBy([dataInstances.assignment, dataInstances.syncState]);
    return query.map((row) => (
          assignment: row.read(dataInstances.assignment)!,
          state: InstanceSyncStatus.getValue(row.read(dataInstances.syncState)),
          count: row.read(count)!,
        ));
  }

  $DataInstancesTable get table => dataInstances;

  // Helper method to calculate the date range based on the enum
  (DateTime, DateTime) getDateRangeFromBand(DateFilterBand band) {
    final now = DateTime.now();
    DateTime startDate;
    DateTime endDate;

    // Set the time of day to midnight for consistent date filtering
    final today = DateTime(now.year, now.month, now.day);

    switch (band) {
      case DateFilterBand.today:
        startDate = today;
        endDate = today.add(const Duration(days: 1));
        break;
      case DateFilterBand.lastThreeDays:
        startDate = today.subtract(const Duration(days: 2));
        endDate = today.add(const Duration(days: 1));
        break;
      case DateFilterBand.thisWeek:
        // Find the start of the week (e.g., Monday)
        final weekday = now.weekday == 0 ? 7 : now.weekday;
        startDate = today.subtract(Duration(days: weekday - 1));
        endDate = startDate.add(const Duration(days: 7));
        break;
      case DateFilterBand.thisMonth:
        startDate = DateTime(now.year, now.month, 1);
        endDate = DateTime(now.year, now.month + 1, 1);
        break;
      case DateFilterBand.lastThreeMonths:
        startDate = DateTime(now.year, now.month - 2, 1);
        endDate = DateTime(now.year, now.month + 1, 1);
        break;
      case DateFilterBand.thisYear:
        startDate = DateTime(now.year, 1, 1);
        endDate = DateTime(now.year + 1, 1, 1);
        break;
      // // case DateFilterBand.allDates:
      // // default:
      //   // No filter, return a wide date range
      //   startDate = DateTime(2000); // A very old date
      //   endDate = DateTime.now().add(const Duration(days: 365));
      //   break;
    }

    return (startDate, endDate);
  }

  Selectable<SubmissionSummary> selectable(
    SubmissionsFilter? filterModel, {
    int page = 0,
    int pageSize = 10,
    bool paged = true,
  }) {
    final a = alias(assignments, 'a');
    final ou = alias(orgUnits, 'ou');
    final f = alias(formTemplates, 'f');
    final fv = alias(formTemplateVersions, 'fv');

    final JoinedSelectStatement<HasResultSet, dynamic> query =
        select(dataInstances).join([
      // The org unit only serves the search; a submission whose org unit has
      // not arrived yet must still be listed and sendable.
      ...RecordPlacement.recordJoins(dataInstances, a, ou),
      innerJoin(fv, fv.id.equalsExp(dataInstances.templateVersion)),
      innerJoin(f, f.id.equalsExp(fv.template)),
    ]);

    if (filterModel != null) {
      query.where(_buildFilter(filterModel));
      if (filterModel.searchTerm.isNotNullOrEmpty) {
        final pattern = '%${filterModel.searchTerm!.toLowerCase()}%';
        query.where(ou.name.like(pattern) | ou.code.like(pattern));
      }
    }

    query.orderBy([
      OrderingTerm(
          expression: db.dataInstances.createdDate, mode: OrderingMode.desc)
    ]);
    if (paged) {
      query.limit(pageSize, offset: page * pageSize);
    }

    return query.map((TypedResult row) {
      final submission = row.readTable(dataInstances);
      final form = row.readTable(f);
      final FormTemplateVersion formVersion = row.readTable(fv);
      final orgUnit = row.readTableOrNull(ou);

      return SubmissionSummary(
          id: submission.id,
          assignment: submission.assignment,
          form: IdentifiableModel(
            id: form.id,
            name: form.name,
            label: form.label,
          ),
          syncStatus: submission.syncState,
          formVersionId: formVersion.id,
          createdDate: submission.createdDate,
          lastModifiedDate: submission.lastModifiedDate,
          lastSyncMessage: submission.lastSyncMessage,
          lastSendAttempt: submission.lastSyncDate,
          deleted: submission.deleted,
          orgUnitLabel: orgUnit == null
              ? null
              : placeLabelOf(
                  code: orgUnit.code, name: orgUnit.name, id: orgUnit.id),
          orgUnitName: orgUnit == null
              ? null
              : placeNameOf(name: orgUnit.name, id: orgUnit.id),
          orgUnitCode: orgUnit?.code,
          formData: FormDataUtil.extractTemplateValue(
                  submission.formData ?? {}, formVersion.fields,
                  sections: formVersion.sections,
                  createdAt: submission.createdDate)
              .lock);
    });
  }

  Expression<bool> _buildFilter(SubmissionsFilter filterModel) {
    Expression<bool> filter =
        dataInstances.formTemplate.equals(filterModel.formId);

    if (filterModel.assignmentId != null) {
      filter =
          filter & dataInstances.assignment.equals(filterModel.assignmentId!);
    }

    if (filterModel.recordIds != null) {
      var given = dataInstances.id.isIn(filterModel.recordIds!);
      if (filterModel.addedSince != null) {
        given = given |
            dataInstances.createdDate
                .isBiggerOrEqualValue(filterModel.addedSince!);
      }
      filter = filter & given;
    }

    if (filterModel.syncStates.isNotEmpty) {
      filter = filter &
          dataInstances.syncState
              .isIn(filterModel.syncStates.map((s) => s.name));
    }

    if (filterModel.dateFilterBand != null) {
      final (startDate, endDate) =
          getDateRangeFromBand(filterModel.dateFilterBand!);

      filter = filter &
          dataInstances.createdDate.isBetweenValues(startDate, endDate);
    }

    if (!filterModel.includeDeleted) {
      filter = filter & dataInstances.deleted.equals(false);
    }

    return filter;
  }

  /// The places (org units) of the records [filterModel] keeps, as the
  /// records table lists them: what tells whether they span places.
  Future<Set<String>> selectPlaces(SubmissionsFilter filterModel) async {
    final a = alias(assignments, 'a');
    final ou = alias(orgUnits, 'ou');
    final f = alias(formTemplates, 'f');
    final fv = alias(formTemplateVersions, 'fv');
    final query = selectOnly(dataInstances, distinct: true).join([
      ...RecordPlacement.recordJoins(dataInstances, a, ou),
      innerJoin(fv, fv.id.equalsExp(dataInstances.templateVersion),
          useColumns: false),
      innerJoin(f, f.id.equalsExp(fv.template), useColumns: false),
    ])
      ..addColumns([a.orgUnit])
      ..where(_buildFilter(filterModel));
    if (filterModel.searchTerm.isNotNullOrEmpty) {
      final pattern = '%${filterModel.searchTerm!.toLowerCase()}%';
      query.where(ou.name.like(pattern) | ou.code.like(pattern));
    }
    return {for (final row in await query.get()) row.read(a.orgUnit)!};
  }

  Selectable<int> countSubmissions(SubmissionsFilter? filterModel) {
    final a = alias(assignments, 'a');
    final ou = alias(orgUnits, 'ou');
    final f = alias(formTemplates, 'f');
    final fv = alias(formTemplateVersions, 'fv');

    JoinedSelectStatement<HasResultSet, dynamic> countQuery =
        select(dataInstances).join([
      // The org unit only serves the search; a submission whose org unit has
      // not arrived yet must still be listed and sendable.
      ...RecordPlacement.recordJoins(dataInstances, a, ou),
      innerJoin(fv, fv.id.equalsExp(dataInstances.templateVersion)),
      innerJoin(f, f.id.equalsExp(fv.template)),
    ]);
    if (filterModel != null) {
      countQuery.where(_buildFilter(filterModel));
      if (filterModel.searchTerm.isNotNullOrEmpty) {
        final pattern = '%${filterModel.searchTerm!.toLowerCase()}%';
        countQuery = countQuery
          ..where(ou.name.like(pattern) | ou.code.like(pattern));
      }
    }

    countQuery = countQuery..addColumns([countAll()]);

    return countQuery.map((row) => row.read(countAll()) ?? 0);
  }
}

// small helper DTO so we don't accidentally carry an `id` Value into the write companion
class _PerRowUpdate {
  final String id;
  final InstanceSyncStatus syncState;
  final String? lastSyncMessage;
  final DateTime? lastSyncDate;

  /// The answer says the server holds the record; false leaves unchanged
  /// what the phone knows.
  final bool serverHoldsIt;

  _PerRowUpdate({
    required this.id,
    required this.syncState,
    required this.lastSyncMessage,
    required this.lastSyncDate,
    required this.serverHoldsIt,
  });
}
