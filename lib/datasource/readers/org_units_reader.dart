import 'package:datarunmobile/database/app_database.dart';
import 'package:datarunmobile/datasource/readers/row_reader.dart';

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
  static OrgUnit read(RowReader row) => OrgUnit(
        id: row.text('uid'),
        name: row.text('name'),
        code: row.optionalText('code'),
        label: row.labels('label'),
        path: row.text('path'),
        level: row.integer('level'),
        parent: row.optionalNestedUid('parent'),
        translations: const [],
      );
}
