import 'package:datarunmobile/database/app_database.dart';
import 'package:datarunmobile/datasource/readers/row_reader.dart';

/// `GET formPermissions`, list `formPermissions`: a third copy of the
/// grants, per team and form. No feature reads it (the grants the app
/// decides on are assignments/forms'); the route goes in the next step
/// (C2). Until then its reader reads the row's key, `team` and `form`.
///
/// Not read: `permissions` (whose reader threw on a name this app does not
/// know; stored empty), `validFrom`, `validTo` (never sent), `user`.
abstract final class FormPermissionsReader {
  static UserFormPermission read(RowReader row) => UserFormPermission(
        team: row.text('team'),
        form: row.text('form'),
        permissions: const [],
      );
}
