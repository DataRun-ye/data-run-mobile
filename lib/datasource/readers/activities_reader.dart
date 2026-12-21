import 'package:datarunmobile/database/app_database.dart';
import 'package:datarunmobile/datasource/readers/row_reader.dart';
import 'package:drift/drift.dart' show Value;

/// `GET activities?paged=false`, list `activities`: the activities of the
/// user's assignments.
///
/// Read: `uid` and `name` (the home's title and switcher, the list's
/// search; required) and `disabled` (the home hides a disabled activity;
/// absent, it is not; unreadable, it stays as stored).
///
/// Not read: `project` (no feature reads it; its column, still required,
/// is stored empty, so the project's internal id the old fallback stored
/// when its uid was missing can no longer be stored), `code`, `label`,
/// `startDate`, `endDate`, `validFrom`, `validTo`, `description`,
/// `properties`, translations and dates.
abstract final class ActivitiesReader {
  static ActivitiesCompanion read(RowReader row) => ActivitiesCompanion.insert(
        id: row.text('uid'),
        name: row.text('name'),
        disabled:
            row.column('disabled', (key) => row.optionalFlag(key) ?? false),
        project: '',
        translations: const Value([]),
      );
}
