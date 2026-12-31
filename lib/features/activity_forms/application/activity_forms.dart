import 'package:datarunmobile/core/form/element_template/get_item_local_string.dart';
import 'package:datarunmobile/core/util/team_label.dart';
import 'package:datarunmobile/data/record_placement.dart';
import 'package:datarunmobile/database/app_database.dart';
import 'package:datarunmobile/database/shared/submission_status.dart';
import 'package:drift/drift.dart';

/// A form's records on this phone, as the home counts them.
class FormRecordCounts {
  const FormRecordCounts({this.notSent = 0, this.today = 0});

  /// Not yet held by the server: draft, final, failed or being sent
  /// (a refused record is apart), as the summary counts them.
  final int notSent;

  /// Made on this phone today, by the phone's clock.
  final int today;
}

/// The records this phone holds, by activity and then by form: those the
/// summary reads (their assignment and form version are on the phone, and
/// they are not deleted). One statement, no record's data read.
Future<Map<String, Map<String, FormRecordCounts>>> readRecordCounts(
  AppDatabase db, {
  DateTime? now,
}) async {
  final records = db.dataInstances;
  final assignments = db.assignments;
  final versions = db.formTemplateVersions;
  final rows = await (db.selectOnly(records).join([
    innerJoin(assignments, assignments.id.equalsExp(records.assignment),
        useColumns: false),
    innerJoin(versions, versions.id.equalsExp(records.templateVersion),
        useColumns: false),
  ])
        ..addColumns([
          assignments.activity,
          records.formTemplate,
          records.syncState,
          records.createdDate,
        ])
        ..where(records.deleted.equals(false)))
      .get();
  final today = _dayOf(now ?? DateTime.now());
  final states = InstanceSyncStatus.values.asNameMap();
  final counts = <String, Map<String, (int, int)>>{};
  for (final row in rows) {
    final byForm =
        counts.putIfAbsent(row.read(assignments.activity)!, () => {});
    final (notSent, made) = byForm[row.read(records.formTemplate)!] ?? (0, 0);
    // A state this app does not know has not been sent.
    final state =
        states[row.read(records.syncState)] ?? InstanceSyncStatus.draft;
    final created = row.read(records.createdDate);
    byForm[row.read(records.formTemplate)!] = (
      notSent + (_notSent(state) ? 1 : 0),
      made + (created != null && _dayOf(created) == today ? 1 : 0),
    );
  }
  return {
    for (final MapEntry(key: activity, value: byForm) in counts.entries)
      activity: {
        for (final MapEntry(key: form, value: (notSent, made))
            in byForm.entries)
          form: FormRecordCounts(notSent: notSent, today: made),
      },
  };
}

/// The records of an activity not yet held by the server, all forms.
int notSentIn(Map<String, FormRecordCounts>? byForm) =>
    byForm?.values.fold<int>(0, (total, form) => total + form.notSent) ?? 0;

bool _notSent(InstanceSyncStatus state) =>
    state != InstanceSyncStatus.synced && state != InstanceSyncStatus.refused;

DateTime _dayOf(DateTime time) {
  final local = time.toLocal();
  return DateTime(local.year, local.month, local.day);
}

/// A form of an activity as the home shows it.
class ActivityFormCard {
  const ActivityFormCard({
    required this.formId,
    required this.label,
    this.counts = const FormRecordCounts(),
    this.canAdd = false,
  });

  final String formId;

  /// The form's label; null when the form is granted but not on the phone.
  final String? label;

  bool get onPhone => label != null;

  final FormRecordCounts counts;

  /// A new record of it can be made somewhere: the add rule
  /// ([selectAddTargets]) offers it on at least one assignment.
  final bool canAdd;
}

/// The forms of [activityId] the home shows: each form the add rule grants
/// in the activity ([addGrantWhere]), and each form this phone holds
/// records of there ([counts]), by label; then the forms granted but not
/// on the phone, which cannot open until a sync brings them.
///
/// A granted form stored on the phone is one [selectAddTargets] offers:
/// the rule adds only that the form is stored.
Future<List<ActivityFormCard>> readActivityFormCards(
  AppDatabase db, {
  required String activityId,
  required Map<String, FormRecordCounts> counts,
}) async {
  final assignments = db.assignments;
  final grants = db.assignmentForms;
  final granted = await (db.selectOnly(grants, distinct: true).join([
    innerJoin(assignments, assignments.id.equalsExp(grants.assignment),
        useColumns: false),
  ])
        ..addColumns([grants.form])
        ..where(addGrantWhere(assignments, grants, activityId: activityId)))
      .map((row) => row.read(grants.form)!)
      .get();
  final formIds = {...granted, ...counts.keys};
  final stored = {
    for (final form in await (db.select(db.formTemplates)
          ..where((f) => f.id.isIn(formIds)))
        .get())
      form.id: form,
  };
  final onPhone = [
    for (final id in formIds)
      if (stored[id] case final form?)
        ActivityFormCard(
          formId: id,
          label: getItemLocalString(form.label, defaultString: form.name),
          counts: counts[id] ?? const FormRecordCounts(),
          canAdd: granted.contains(id),
        ),
  ]..sort((a, b) => a.label!.compareTo(b.label!));
  final missing = [
    for (final id in granted)
      if (!stored.containsKey(id)) ActivityFormCard(formId: id, label: null),
  ]..sort((a, b) => a.formId.compareTo(b.formId));
  return [...onPhone, ...missing];
}

/// Places to pick from, in the place picker's one order
/// ([orderForPicking]), and the places among them where a record of the
/// form was made today on this phone: those come first, tagged «اليوم».
typedef PickerTargets = ({List<AddTarget> targets, Set<String> today});

/// Where a new record of [formId] can be made in [activityId]
/// ([readAddTargets]), in the place picker's one order
/// ([orderForPicking]).
Future<PickerTargets> readNewRecordTargets(
  AppDatabase db, {
  required String activityId,
  required String formId,
  DateTime? now,
}) async =>
    orderForPicking(
        db, await readAddTargets(db, activityId: activityId, formId: formId),
        formId: formId, now: now);

/// [targets] in the place picker's one order, wherever a place is picked
/// for a record of [formId] (a new record, a move, a split, another
/// place): the places where a record of the form was made today on this
/// phone first, then the others, each part by the place's label (its
/// code, then its name), then by team code in natural order (7, 8, 10,
/// 70: [compareTeamCodes]), then by team id; with those places, which the
/// picker tags «اليوم».
Future<PickerTargets> orderForPicking(
  AppDatabase db,
  List<AddTarget> targets, {
  required String formId,
  DateTime? now,
}) async {
  if (targets.isEmpty) return (targets: targets, today: const <String>{});
  final records = db.dataInstances;
  final assignments = db.assignments;
  final today = _dayOf(now ?? DateTime.now());
  final places = {for (final target in targets) target.orgUnit};
  // The records of the form made since the day before (a day is the
  // phone's own), each with its assignment's place.
  final rows = await (db.selectOnly(records).join([
    innerJoin(assignments, assignments.id.equalsExp(records.assignment),
        useColumns: false),
  ])
        ..addColumns([assignments.orgUnit, records.createdDate])
        ..where(records.formTemplate.equals(formId) &
            records.deleted.equals(false) &
            records.createdDate
                .isBiggerOrEqualValue(today.subtract(const Duration(days: 1)))))
      .get();
  final workedToday = {
    for (final row in rows)
      if ((row.read(records.createdDate), row.read(assignments.orgUnit))
          case (final created?, final place?)
          when _dayOf(created) == today && places.contains(place))
        place,
  };
  int byLabel(AddTarget a, AddTarget b) {
    final place = a.orgUnitLabel.compareTo(b.orgUnitLabel);
    if (place != 0) return place;
    final team = compareTeamCodes(a.teamCode, b.teamCode);
    return team != 0 ? team : a.team.compareTo(b.team);
  }

  return (
    targets: [
      ...targets.where((t) => workedToday.contains(t.orgUnit)).toList()
        ..sort(byLabel),
      ...targets.where((t) => !workedToday.contains(t.orgUnit)).toList()
        ..sort(byLabel),
    ],
    today: workedToday,
  );
}
