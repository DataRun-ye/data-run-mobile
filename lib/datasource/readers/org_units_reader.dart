import 'package:datarunmobile/database/app_database.dart';
import 'package:datarunmobile/datasource/readers/row_reader.dart';
import 'package:drift/drift.dart' show Value;

/// `GET orgUnits?paged=false`, list `orgUnits`: the places of the user's
/// assignments and their ancestors.
///
/// Read: `uid`, `name`, `path` and `level` (required: the place's name,
/// and its parents' names on the form's place bar, in level order); `code`
/// (the list's order and every place label); `label` (the summary's place
/// names; its text values); `parent.uid` (the picker's parent name; a
/// parent without its uid is left out and reported, never its internal
/// `id`).
///
/// Not read: `ancestors`, `displayName`, translations, `properties`, the
/// dates, and the collections the server writes empty.
abstract final class OrgUnitsReader {
  static OrgUnitsCompanion read(RowReader row) => OrgUnitsCompanion.insert(
        id: row.text('uid'),
        name: row.text('name'),
        code: row.column('code', row.optionalText),
        label: row.column('label', row.labels),
        path: row.text('path'),
        level: row.integer('level'),
        parent: row.column('parent', row.optionalNestedUid),
        translations: const Value([]),
      );
}
