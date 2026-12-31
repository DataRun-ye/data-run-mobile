import 'package:collection/collection.dart';
import 'package:datarunmobile/app/di/injection.dart';
import 'package:datarunmobile/core/form/element_template/get_item_local_string.dart';
import 'package:datarunmobile/database/app_database.dart';
import 'package:datarunmobile/data/record_placement.dart' show teamLabelOf;
import 'package:drift/drift.dart';
import 'package:injectable/injectable.dart';

@injectable
class DisplayValueLookup {
  AppDatabase get db => appLocator<AppDatabase>();

  Future<String?> getOrgUnitById(String orgUnitUid) async {
    final List<OrgUnit> orgUnit = await db.managers.orgUnits
        .filter((f) => f.id.isIn(orgUnitUid.split(',')))
        .get();
    return orgUnit.isNotEmpty
        ? orgUnit
            .map((ou) => getItemLocalString(ou.label, defaultString: ou.name))
            .join(', ')
        : null;
  }

  /// A Team field holds one of the managed teams, which are kept apart from
  /// the user's own teams.
  Future<String?> getTeamById(String teamUid) async {
    final own = await db.managers.teams
        .filter((f) => f.id(teamUid))
        .map((t) => t.code)
        .get();
    final managed = own.isNotEmpty
        ? own
        : await db.managers.managedTeams
            .filter((f) => f.id(teamUid))
            .map((t) => t.code)
            .get();
    if (managed.isEmpty) return null;
    return teamLabelOf(managed.first);
  }

  /// The labels of a select field's [values], each value once in the order
  /// given, looked up only in the field's own [optionSet]: a code is unique
  /// within its option set, and another set may use it for another option.
  ///
  /// A value matches an option's code first, then its name, then its id. A
  /// value no option of the set matches shows as it is.
  Future<String> getOptionLabels(
    Iterable<String> values, {
    required String? optionSet,
  }) async {
    final distinct = values.where((v) => v.isNotEmpty).toSet();
    if (distinct.isEmpty) return '';
    final List<DataOption> options = optionSet == null
        ? const []
        : await db.managers.dataOptions
            .filter((f) =>
                f.optionSet.id(optionSet) &
                (f.code.isIn(distinct) |
                    f.name.isIn(distinct) |
                    f.id.isIn(distinct)))
            .get();

    String labelOf(String value) {
      final option = options.firstWhereOrNull((o) => o.code == value) ??
          options.firstWhereOrNull((o) => o.name == value) ??
          options.firstWhereOrNull((o) => o.id == value);
      return option == null
          ? value
          : getItemLocalString(option.label, defaultString: option.name);
    }

    return distinct.map(labelOf).toSet().join(', ');
  }
}
