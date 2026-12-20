import 'package:datarunmobile/core/form/element_template/get_item_local_string.dart';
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

/// A form of an activity, with how many of its records this phone holds
/// there.
class SummaryFormChoice {
  const SummaryFormChoice({
    required this.formId,
    required this.label,
    required this.records,
  });

  final String formId;
  final String label;
  final int records;
}

/// The forms granted to the activity's assignments, and any form this phone
/// holds records of there, each with the number of records the summary
/// would read; ordered by label.
Future<List<SummaryFormChoice>> readActivityForms(
  AppDatabase db, {
  required String activityId,
}) async {
  final assignments = db.assignments;
  final grants = db.assignmentForms;
  // Each granted form once: an activity of 2,000 assignments holds about
  // 15,000 grants of a handful of forms.
  final granted = await (db.selectOnly(grants, distinct: true).join([
    innerJoin(assignments, assignments.id.equalsExp(grants.assignment),
        useColumns: false),
  ])
        ..addColumns([grants.form])
        ..where(assignments.activity.equals(activityId)))
      .map((row) => row.read(grants.form)!)
      .get();

  final records = db.dataInstances;
  final versions = db.formTemplateVersions;
  final count = records.id.count();
  final counted = await (db.selectOnly(records).join([
    innerJoin(assignments, assignments.id.equalsExp(records.assignment),
        useColumns: false),
    innerJoin(versions, versions.id.equalsExp(records.templateVersion),
        useColumns: false),
  ])
        ..addColumns([records.formTemplate, count])
        ..where(assignments.activity.equals(activityId) &
            records.deleted.equals(false))
        ..groupBy([records.formTemplate]))
      .get();
  final countByForm = {
    for (final row in counted)
      row.read(records.formTemplate)!: row.read(count) ?? 0,
  };

  final formIds = {...granted, ...countByForm.keys};
  final forms = await (db.select(db.formTemplates)
        ..where((f) => f.id.isIn(formIds)))
      .get();
  final choices = [
    for (final form in forms)
      SummaryFormChoice(
        formId: form.id,
        label: getItemLocalString(form.label, defaultString: form.name),
        records: countByForm[form.id] ?? 0,
      ),
  ]..sort((a, b) => a.label.compareTo(b.label));
  return choices;
}
