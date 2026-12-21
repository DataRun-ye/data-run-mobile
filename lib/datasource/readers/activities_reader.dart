import 'package:datarunmobile/database/app_database.dart';
import 'package:datarunmobile/datasource/readers/row_reader.dart';

/// `GET activities?paged=false`, list `activities`: the activities of the
/// user's assignments.
///
/// Read: `uid` and `name` (the home's title and switcher, the list's
/// search; required; the name is the label's fallback), `label` (the
/// activity's name in the person's language, as a form's: its text values;
/// absent, none; another shape is left out, reported, and the stored one
/// stays) and `disabled` (the home hides a disabled activity; absent, it is
/// not; unreadable, it stays as stored).
///
/// Not read: `project` (no feature reads it; since schema 11 the phone
/// stores no project), `code`, `startDate`, `endDate`, `validFrom`,
/// `validTo`, `description`, `properties`, translations and dates.
abstract final class ActivitiesReader {
  static ActivitiesCompanion read(RowReader row) => ActivitiesCompanion.insert(
        id: row.text('uid'),
        name: row.text('name'),
        label: row.column('label', row.labels),
        disabled:
            row.column('disabled', (key) => row.optionalFlag(key) ?? false),
      );
}
