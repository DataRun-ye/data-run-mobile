import 'package:datarunmobile/database/app_database.dart';
import 'package:datarunmobile/database/shared/submission_status.dart';
import 'package:datarunmobile/features/form_summary/application/summary_layout.dart';
import 'package:datarunmobile/features/form_summary/application/summary_pass.dart';
import 'package:drift/drift.dart';

/// Reads what the summary pass needs of one form's records in one activity:
/// the records the records table lists (their assignment and version are
/// stored, and they are not deleted), with their JSON as stored, and each
/// version they use. Nothing is decoded here.
Future<SummaryPassInput> readSummaryInput(
  AppDatabase db, {
  required String activityId,
  required String formId,
  required SummaryLayout layout,
}) async {
  final records = db.dataInstances;
  final assignments = db.assignments;
  final versions = db.formTemplateVersions;
  final forms = db.formTemplates;

  final query = db.selectOnly(records).join([
    innerJoin(assignments, assignments.id.equalsExp(records.assignment),
        useColumns: false),
    innerJoin(versions, versions.id.equalsExp(records.templateVersion),
        useColumns: false),
    innerJoin(forms, forms.id.equalsExp(versions.template), useColumns: false),
  ])
    ..addColumns([
      records.id,
      records.assignment,
      records.templateVersion,
      records.syncState,
      records.createdDate,
      records.formData,
    ])
    ..where(records.formTemplate.equals(formId) &
        records.deleted.equals(false) &
        assignments.activity.equals(activityId));

  final states = InstanceSyncStatus.values.asNameMap();
  final stored = [
    for (final row in await query.get())
      StoredRecord(
        id: row.read(records.id)!,
        assignment: row.read(records.assignment)!,
        versionId: row.read(records.templateVersion)!,
        // A state this app does not know has not been sent.
        state: states[row.read(records.syncState)] ?? InstanceSyncStatus.draft,
        createdDate: row.read(records.createdDate),
        formData: row.read(records.formData),
      ),
  ];

  final versionIds = {for (final record in stored) record.versionId};
  final versionRows = await (db.selectOnly(versions)
        ..addColumns([versions.id, versions.fields, versions.sections])
        ..where(versions.id.isIn(versionIds)))
      .get();

  return SummaryPassInput(
    layout: layout,
    versions: {
      for (final row in versionRows)
        row.read(versions.id)!: StoredVersion(
          fields: row.read(versions.fields),
          sections: row.read(versions.sections),
        ),
    },
    records: stored,
  );
}
