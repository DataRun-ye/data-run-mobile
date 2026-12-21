import 'package:datarunmobile/database/app_database.dart';
import 'package:datarunmobile/datasource/readers/row_reader.dart';
import 'package:drift/drift.dart' show Value;

/// `GET formTemplates?paged=false`, list `formTemplates`: the forms the
/// user may fill.
///
/// Read: `uid` and `name` (required; the name is the label's fallback),
/// `label` (the form's name on every screen: its text values) and
/// `description` (the form chooser's subtitle).
///
/// Not read: `versionUid` (no feature reads it: the household lists' sync
/// asks each form's newest stored version, the one its new records use;
/// since schema 11 the phone stores none), `versionNumber` (no reader:
/// the screens show the stored version's own number; its column, still
/// required, is stored 0), `deleted`, `deletedAt` (a listed form is stored
/// enabled, as before; the server sends no `disabled`), `code`,
/// `displayName`, translations and dates.
abstract final class FormTemplatesReader {
  static FormTemplatesCompanion read(RowReader row) =>
      FormTemplatesCompanion.insert(
        id: row.text('uid'),
        versionNumber: 0,
        name: row.text('name'),
        label: row.column('label', row.labels),
        description: row.column('description', row.optionalText),
        disabled: const Value(false),
      );
}
