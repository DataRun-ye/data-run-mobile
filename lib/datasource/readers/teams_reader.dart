import 'package:datarunmobile/database/app_database.dart';
import 'package:datarunmobile/datasource/readers/read_log.dart';
import 'package:datarunmobile/datasource/readers/row_reader.dart';
import 'package:drift/drift.dart' show Value;

/// `GET teams?paged=false`, list `teams`: the user's own teams, each with
/// the teams it manages.
///
/// Read, per team: `uid` and `activity.uid` (required); `code` (the team's
/// name on every screen); `disabled` and `activity.disabled` (either
/// disables the team; absent, neither does; with neither true and one
/// unreadable, the team stays as stored); `managedTeams` (`[]`: the team
/// manages none; null or no key keeps its stored ones and is reported).
/// Per managed team: `id` (the server's internal id, which a Team field
/// saves; required), `uid` (what assignments name) and `code`.
///
/// Not read: the members (`users`, with their contact details), `name`,
/// `description`, `formPermissions`, `properties`, the translations and
/// labels, the dates, the activity's other fields, and everything else.
abstract final class TeamsReader {
  static const route = 'teams';

  static TeamsCompanion read(RowReader row) {
    final activity = row.object('activity');
    final own = row.optionalFlag('disabled');
    final ofActivity = activity?.optionalFlag('disabled');
    return TeamsCompanion.insert(
      id: row.text('uid'),
      code: row.column('code', row.optionalText),
      activity: row.nestedUid('activity'),
      // Either flag disables the team; with neither true and one of them
      // unreadable, it stays as stored.
      disabled: own == true || ofActivity == true
          ? const Value(true)
          : row.isUnreadable('disabled') ||
                  (activity?.isUnreadable('disabled') ?? false)
              ? const Value.absent()
              : const Value(false),
    );
  }

  /// The managed teams of [teams], the answer's items. A managed team, or
  /// a team, that cannot be read leaves its team's stored managed teams in
  /// place.
  static ChildRows<ManagedTeam> managedTeams(
      List<Map<String, dynamic>> teams, ReadLog log) {
    final managed = ChildRows<ManagedTeam>((team) => team.managedBy);
    for (final json in teams) {
      final team = RowReader(route, json, log);
      final String managedBy;
      final String activity;
      try {
        managedBy = team.text('uid');
        activity = team.nestedUid('activity');
      } on SkippedRow {
        // The team itself is skipped and reported by the main read, which
        // keeps its stored managed teams (ChildRows.keepChildrenOfSkipped).
        continue;
      }
      // The server's managed teams are EAGER: a team that manages none is
      // sent with `[]`, which replaces its stored ones with none. Null, no
      // key, or something else is a broken answer: they stay as stored.
      final items = json['managedTeams'];
      if (items is! List) {
        log.skippedRow('$route.managedTeams',
            id: managedBy, reason: 'managedTeams is ${describeValue(items)}');
        managed.keepChildrenOf(managedBy);
        continue;
      }
      for (final item in items) {
        if (item is! Map) {
          log.skippedRow('$route.managedTeams',
              id: managedBy, reason: '${describeValue(item)}, not an object');
          managed.keepChildrenOf(managedBy);
          continue;
        }
        final row = RowReader('$route.managedTeams', item, log);
        try {
          managed.rows.add(ManagedTeam(
            id: row.text('id'),
            uid: row.optionalText('uid'),
            code: row.optionalText('code'),
            managedBy: managedBy,
            activity: activity,
          ));
        } on SkippedRow catch (skipped) {
          log.skippedRow('$route.managedTeams',
              id: row.id ?? managedBy, reason: skipped.reason);
          managed.keepChildrenOf(managedBy);
        }
      }
    }
    return managed;
  }
}
