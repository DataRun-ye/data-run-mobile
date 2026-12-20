import 'package:datarunmobile/core/form/element_template/get_item_local_string.dart';
import 'package:datarunmobile/database/app_database.dart';
import 'package:datarunmobile/database/shared/value_type.dart';
import 'package:datarunmobile/features/form_summary/application/summary_layout.dart';
import 'package:datarunmobile/features/form_summary/application/summary_pass.dart';
import 'package:drift/drift.dart';
import 'package:intl/intl.dart';

/// An org unit (a place: a village, a warehouse, a district...) as the
/// summary names and orders it.
class SummaryOrgUnit {
  const SummaryOrgUnit({
    required this.orgUnit,
    required this.orgUnitLabel,
    this.orgUnitCode,
  });

  final String orgUnit;
  final String? orgUnitCode;

  /// The place's code and name, as the assignment list shows them.
  final String orgUnitLabel;
}

/// Where an assignment puts its records: a place and a team.
class SummaryPlace extends SummaryOrgUnit {
  const SummaryPlace({
    required super.orgUnit,
    required super.orgUnitLabel,
    required this.team,
    required this.teamLabel,
    super.orgUnitCode,
  });

  final String team;
  final String teamLabel;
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
    this.ownOrgUnits = const {},
    this.options = const {},
    this.teams = const {},
    this.orgUnits = const {},
    this.orgUnitCodes = const {},
  });

  /// Each assignment that holds one of the summary's records, by its id.
  final Map<String, SummaryPlace> places;

  /// The places the user's own team holds in the activity, by org unit:
  /// the only places shown when they hold no record. This phone holds no
  /// other team's records, so another team's place would read as empty.
  final Map<String, SummaryOrgUnit> ownOrgUnits;

  /// The options of each choice's option set, by the value a record keeps
  /// (an option's code, name or id).
  final Map<String, Map<String, SummaryOption>> options;

  /// A team's name, by its id, for a Team field.
  final Map<String, String> teams;

  /// A place's name, by its id, for an org unit field.
  final Map<String, String> orgUnits;

  /// A place's code, by its id, for an org unit field.
  final Map<String, String> orgUnitCodes;
}

String teamLabelOf(String? code) =>
    '${Intl.message('team')} ${code ?? ''}'.trim();

/// Reads the names of the places and teams of the [facts]' assignments,
/// and of the values the [facts] hold for the [layout]'s group fields. The
/// own team's places are read with [readOwnOrgUnits] unless given: they
/// do not change with the records, and an activity can hold thousands.
Future<SummaryLabels> readSummaryLabels(
  AppDatabase db, {
  required String activityId,
  required SummaryLayout layout,
  required List<RecordFacts> facts,
  Map<String, SummaryOrgUnit>? ownOrgUnits,
}) async {
  final allTeams = await db.select(db.teams).get();
  final managedTeams = await db.select(db.managedTeams).get();
  final teamCodes = {
    for (final team in managedTeams)
      if (team.uid != null) team.uid!: team.code,
    for (final team in allTeams) team.id: team.code,
  };

  // Only the assignments that hold a record: the places of the others
  // are read once, in [readOwnOrgUnits].
  final assignmentIds = {for (final record in facts) record.assignment};
  final assignments = db.assignments;
  final orgUnits = db.orgUnits;
  final places = <String, SummaryPlace>{};
  if (assignmentIds.isNotEmpty) {
    final rows = await (db.selectOnly(assignments).join([
      leftOuterJoin(orgUnits, orgUnits.id.equalsExp(assignments.orgUnit),
          useColumns: false),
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
        team: team,
        teamLabel: teamLabelOf(teamCodes[team]),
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

  final teamNames = {
    for (final team in managedTeams) team.id: teamLabelOf(team.code),
    for (final team in allTeams) team.id: teamLabelOf(team.code),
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
      placeNames[place.id] =
          getItemLocalString(place.label, defaultString: place.name);
      if (place.code case final code? when code.isNotEmpty) {
        placeCodes[place.id] = code;
      }
    }
  }

  return SummaryLabels(
    places: places,
    ownOrgUnits:
        ownOrgUnits ?? await readOwnOrgUnits(db, activityId: activityId),
    options: options,
    teams: teamNames,
    orgUnits: placeNames,
    orgUnitCodes: placeCodes,
  );
}

/// The places the user's own team holds in the activity (the activity's
/// `teams` rows), assignment not disabled, by org unit: one statement, one
/// row per place.
Future<Map<String, SummaryOrgUnit>> readOwnOrgUnits(
  AppDatabase db, {
  required String activityId,
}) async {
  final assignments = db.assignments;
  final orgUnits = db.orgUnits;
  final teams = db.teams;
  final ownTeams = db.selectOnly(teams)
    ..addColumns([teams.id])
    ..where(teams.activity.equals(activityId));
  final rows = await (db.selectOnly(assignments, distinct: true).join([
    leftOuterJoin(orgUnits, orgUnits.id.equalsExp(assignments.orgUnit),
        useColumns: false),
  ])
        ..addColumns([
          assignments.orgUnit,
          orgUnits.id,
          orgUnits.code,
          orgUnits.name,
          orgUnits.label,
        ])
        ..where(assignments.activity.equals(activityId) &
            assignments.team.isInQuery(ownTeams) &
            (assignments.disabled.isNull() |
                assignments.disabled.equals(false))))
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
  final name = stored
      ? getItemLocalString(
          row.readWithConverter<Map<String, dynamic>?, String>(orgUnits.label),
          defaultString: row.read(orgUnits.name))
      : orgUnit;
  final code = row.read(orgUnits.code);
  return SummaryOrgUnit(
    orgUnit: orgUnit,
    orgUnitCode: code,
    orgUnitLabel: code == null || code.isEmpty ? name : '$code $name',
  );
}
