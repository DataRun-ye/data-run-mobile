import 'package:datarunmobile/core/form/element_template/get_item_local_string.dart';
import 'package:datarunmobile/database/app_database.dart';
import 'package:datarunmobile/database/shared/value_type.dart';
import 'package:datarunmobile/features/form_summary/application/summary_layout.dart';
import 'package:datarunmobile/features/form_summary/application/summary_pass.dart';
import 'package:drift/drift.dart';
import 'package:intl/intl.dart';

/// Where an assignment puts its records: a village and a team.
class SummaryPlace {
  const SummaryPlace({
    required this.orgUnit,
    required this.orgUnitLabel,
    required this.team,
    required this.teamLabel,
    this.orgUnitCode,
  });

  final String orgUnit;
  final String? orgUnitCode;

  /// The village's code and name, as the assignment list shows them.
  final String orgUnitLabel;
  final String team;
  final String teamLabel;
}

/// One option of a choice: its label and its place in its option set.
class SummaryOption {
  const SummaryOption({required this.label, required this.order});

  final String label;
  final int order;
}

/// The names the summary shows for its groups, read once per summary.
class SummaryLabels {
  const SummaryLabels({
    this.places = const {},
    this.ownVillages = const {},
    this.options = const {},
    this.teams = const {},
    this.orgUnits = const {},
  });

  /// Each assignment of the activity, by its id.
  final Map<String, SummaryPlace> places;

  /// The villages the user's own team holds in the activity, by org unit:
  /// the only villages shown when they hold no record. This phone holds no
  /// other team's records, so another team's village would read as empty.
  final Map<String, SummaryPlace> ownVillages;

  /// The options of each choice's option set, by the value a record keeps
  /// (an option's code, name or id).
  final Map<String, Map<String, SummaryOption>> options;

  /// A team's name, by its id, for a Team field.
  final Map<String, String> teams;

  /// A place's name, by its id, for an org unit field.
  final Map<String, String> orgUnits;
}

String teamLabelOf(String? code) => '${Intl.message('team')} ${code ?? ''}'.trim();

/// Reads the names of the activity's villages and teams, and of the values
/// the [facts] hold for the [layout]'s group fields.
Future<SummaryLabels> readSummaryLabels(
  AppDatabase db, {
  required String activityId,
  required SummaryLayout layout,
  required List<RecordFacts> facts,
}) async {
  final ownTeams = await (db.select(db.teams)
        ..where((t) => t.activity.equals(activityId)))
      .get();
  final allTeams = await db.select(db.teams).get();
  final managedTeams = await db.select(db.managedTeams).get();
  final teamCodes = {
    for (final team in managedTeams)
      if (team.uid != null) team.uid!: team.code,
    for (final team in allTeams) team.id: team.code,
  };

  final assignments = db.assignments;
  final orgUnits = db.orgUnits;
  final rows = await (db.select(assignments).join([
    leftOuterJoin(orgUnits, orgUnits.id.equalsExp(assignments.orgUnit)),
  ])
        ..where(assignments.activity.equals(activityId)))
      .get();

  final places = <String, SummaryPlace>{};
  final ownVillages = <String, SummaryPlace>{};
  final ownTeamIds = {for (final team in ownTeams) team.id};
  for (final row in rows) {
    final assignment = row.readTable(assignments);
    final orgUnit = row.readTableOrNull(orgUnits);
    final name = orgUnit == null
        ? assignment.orgUnit
        : getItemLocalString(orgUnit.label, defaultString: orgUnit.name);
    final code = orgUnit?.code;
    final place = SummaryPlace(
      orgUnit: assignment.orgUnit,
      orgUnitCode: code,
      orgUnitLabel: code == null || code.isEmpty ? name : '$code $name',
      team: assignment.team,
      teamLabel: teamLabelOf(teamCodes[assignment.team]),
    );
    places[assignment.id] = place;
    if (ownTeamIds.contains(assignment.team) && assignment.disabled != true) {
      ownVillages.putIfAbsent(place.orgUnit, () => place);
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
  if (placeIds.isNotEmpty) {
    for (final place in await (db.select(db.orgUnits)
          ..where((o) => o.id.isIn(placeIds)))
        .get()) {
      placeNames[place.id] =
          getItemLocalString(place.label, defaultString: place.name);
    }
  }

  return SummaryLabels(
    places: places,
    ownVillages: ownVillages,
    options: options,
    teams: teamNames,
    orgUnits: placeNames,
  );
}
