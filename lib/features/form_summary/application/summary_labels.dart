import 'package:datarunmobile/core/form/element_template/get_item_local_string.dart';
import 'package:datarunmobile/core/util/place_label.dart';
import 'package:datarunmobile/data/record_placement.dart';
import 'package:datarunmobile/database/app_database.dart';
import 'package:datarunmobile/database/shared/value_type.dart';
import 'package:datarunmobile/features/form_summary/application/summary_layout.dart';
import 'package:datarunmobile/features/form_summary/application/summary_pass.dart';
import 'package:drift/drift.dart';

/// An org unit (a place: a village, a warehouse, a district...) as the
/// summary names and orders it.
class SummaryOrgUnit {
  const SummaryOrgUnit({
    required this.orgUnit,
    required this.orgUnitLabel,
    required this.orgUnitName,
    this.orgUnitCode,
  });

  final String orgUnit;
  final String? orgUnitCode;

  /// The place's code and name in plain text ([placeLabelOf]): what the
  /// rows are sorted and searched by, and what a share writes.
  final String orgUnitLabel;

  /// The place's name as a row shows it, before its code (`PlaceLabel`):
  /// its id when it has none on the phone.
  final String orgUnitName;
}

/// Where an assignment puts its records: a place and a team.
class SummaryPlace extends SummaryOrgUnit {
  const SummaryPlace({
    required super.orgUnit,
    required super.orgUnitLabel,
    required super.orgUnitName,
    required this.team,
    this.teamCode,
    super.orgUnitCode,
  });

  final String team;

  /// The team's code, as the server sends it: what the team's rows are
  /// sorted by; a screen names the team by it (`teamLabelOf`). Null when
  /// the phone holds none.
  final String? teamCode;
}

/// One option of a choice: its label and its place in its option set.
class SummaryOption {
  const SummaryOption({required this.label, required this.order, this.code});

  final String label;
  final int order;
  final String? code;
}

/// The names the summary shows for its groups, read once per summary.
class SummaryLabels {
  const SummaryLabels({
    this.places = const {},
    this.formPlaces = const {},
    this.options = const {},
    this.teamCodes = const {},
    this.orgUnits = const {},
    this.orgUnitCodes = const {},
  });

  /// Each assignment that holds one of the summary's records, by its id.
  final Map<String, SummaryPlace> places;

  /// The places where a new record of the summary's form can be made
  /// ([readFormPlaces]), by org unit: the only places shown when they hold
  /// no record. A place where the form cannot be made is no part of its
  /// work, so it would read as empty for no reason.
  final Map<String, SummaryOrgUnit> formPlaces;

  /// The options of each choice's option set, by the value a record keeps
  /// (an option's code, name or id).
  final Map<String, Map<String, SummaryOption>> options;

  /// A team's code, by its id, for a Team field: '' when it has none; no
  /// entry for a team not on the phone.
  final Map<String, String> teamCodes;

  /// A place's name, by its id, for an org unit field.
  final Map<String, String> orgUnits;

  /// A place's code, by its id, for an org unit field.
  final Map<String, String> orgUnitCodes;
}

/// Reads the names of the places and teams of the [facts]' assignments,
/// and of the values the [facts] hold for the [layout]'s group fields. The
/// form's places are read with [readFormPlaces] unless given: they do not
/// change with the records, and an activity can hold thousands.
Future<SummaryLabels> readSummaryLabels(
  AppDatabase db, {
  required String activityId,
  required String formId,
  required SummaryLayout layout,
  required List<RecordFacts> facts,
  Map<String, SummaryOrgUnit>? formPlaces,
}) async {
  final allTeams = await db.select(db.teams).get();
  final managedTeams = await db.select(db.managedTeams).get();
  final teamCodes = {
    for (final team in managedTeams)
      if (team.uid != null) team.uid!: team.code,
    for (final team in allTeams) team.id: team.code,
  };

  // Only the assignments that hold a record: the places of the others
  // are read once, in [readFormPlaces].
  final assignmentIds = {for (final record in facts) record.assignment};
  final assignments = db.assignments;
  final orgUnits = db.orgUnits;
  final places = <String, SummaryPlace>{};
  if (assignmentIds.isNotEmpty) {
    final rows = await (db.selectOnly(assignments).join([
      RecordPlacement.orgUnitJoin(assignments, orgUnits, useColumns: false),
    ])
          ..addColumns([
            assignments.id,
            assignments.orgUnit,
            assignments.team,
            orgUnits.id,
            orgUnits.code,
            orgUnits.name,
            orgUnits.label,
          ])
          ..where(assignments.id.isIn(assignmentIds)))
        .get();
    for (final row in rows) {
      final unit = _orgUnitOf(row, assignments, orgUnits);
      final team = row.read(assignments.team)!;
      places[row.read(assignments.id)!] = SummaryPlace(
        orgUnit: unit.orgUnit,
        orgUnitCode: unit.orgUnitCode,
        orgUnitLabel: unit.orgUnitLabel,
        orgUnitName: unit.orgUnitName,
        team: team,
        teamCode: teamCodes[team],
      );
    }
  }

  final optionSets = {
    for (final key in layout.keys)
      if (key.optionSet != null) key.optionSet!,
    for (final value in layout.values)
      if (value.splitOptionSet != null) value.splitOptionSet!,
  };
  final options = <String, Map<String, SummaryOption>>{};
  if (optionSets.isNotEmpty) {
    final stored = await (db.select(db.dataOptions)
          ..where((o) => o.optionSet.isIn(optionSets)))
        .get();
    for (final option in stored) {
      final byValue = options.putIfAbsent(option.optionSet, () => {});
      final label = SummaryOption(
        label: getItemLocalString(option.label, defaultString: option.name),
        order: option.order,
        code: option.code,
      );
      // A value matches an option's code first, then its name, then its id,
      // as the records table looks it up.
      byValue.putIfAbsent(option.id, () => label);
      byValue[option.name] = label;
      byValue[option.code] = label;
    }
  }

  final fieldTeamCodes = {
    for (final team in managedTeams) team.id: team.code ?? '',
    for (final team in allTeams) team.id: team.code ?? '',
  };

  final placeIds = <String>{
    for (final key in layout.keys)
      if (key.type == ValueType.OrganisationUnit)
        for (final record in facts)
          if (record.keys[key.path] != null) record.keys[key.path].toString(),
  };
  final placeNames = <String, String>{};
  final placeCodes = <String, String>{};
  if (placeIds.isNotEmpty) {
    for (final place in await (db.select(db.orgUnits)
          ..where((o) => o.id.isIn(placeIds)))
        .get()) {
      // A place without a name is named by its id (the value itself).
      final name = getItemLocalString(place.label, defaultString: place.name);
      if (name.trim().isNotEmpty) placeNames[place.id] = name;
      if (place.code case final code? when code.isNotEmpty) {
        placeCodes[place.id] = code;
      }
    }
  }

  return SummaryLabels(
    places: places,
    formPlaces: formPlaces ??
        await readFormPlaces(db, activityId: activityId, formId: formId),
    options: options,
    teamCodes: fieldTeamCodes,
    orgUnits: placeNames,
    orgUnitCodes: placeCodes,
  );
}

/// The places where a new record of [formId] can be made, by org unit:
/// the placement owner's rule, the one the add picker and the place
/// question read ([selectAddTargets]: the assignments the list shows in
/// the activity, granted the form with a grant that can add a record, the
/// form stored). A supervisor's managed team's place where that rule
/// offers the form is part of the form's work, and is one of them. Each
/// named as the summary names a record's place. One statement, one row
/// per place; an activity's places are read once per summary.
Future<Map<String, SummaryOrgUnit>> readFormPlaces(
  AppDatabase db, {
  required String activityId,
  required String formId,
}) async {
  final assignments = db.assignments;
  final orgUnits = db.orgUnits;
  final rows = await (selectAddTargets(db,
          activityId: activityId,
          formId: formId,
          orgUnits: orgUnits,
          distinct: true)
        ..addColumns([
          assignments.orgUnit,
          orgUnits.id,
          orgUnits.code,
          orgUnits.name,
          orgUnits.label,
        ]))
      .get();
  return {
    for (final row in rows)
      row.read(assignments.orgUnit)!: _orgUnitOf(row, assignments, orgUnits),
  };
}

/// The place of an assignment row read with its org unit's columns. An
/// org unit not on the phone is named by its id.
SummaryOrgUnit _orgUnitOf(
    TypedResult row, $AssignmentsTable assignments, $OrgUnitsTable orgUnits) {
  final orgUnit = row.read(assignments.orgUnit)!;
  final stored = row.read(orgUnits.id) != null;
  final code = row.read(orgUnits.code);
  final name = stored
      ? getItemLocalString(
          row.readWithConverter<Map<String, dynamic>?, String>(orgUnits.label),
          defaultString: row.read(orgUnits.name))
      : null;
  return SummaryOrgUnit(
    orgUnit: orgUnit,
    orgUnitCode: code,
    orgUnitLabel: placeLabelOf(code: code, name: name, id: orgUnit),
    orgUnitName: placeNameOf(name: name, id: orgUnit),
  );
}
