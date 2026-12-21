import 'package:datarunmobile/database/app_database.dart';
import 'package:datarunmobile/datasource/base_datasource.dart';
import 'package:datarunmobile/datasource/metadata_datasource.dart';
import 'package:datarunmobile/datasource/readers/form_permissions_reader.dart';
import 'package:datarunmobile/datasource/readers/row_reader.dart';

class UserFormAccessesDatasource
    extends BaseDataSource<$UserFormPermissionsTable, UserFormPermission>
    implements MetaDataSource<UserFormPermission> {
  @override
  String get resourceName => 'formPermissions';

  String get resourcePath => resourceName;

  /// A row's key is its team and form; nothing disables rows here.
  @override
  String? idOf(Map<String, dynamic> json) {
    final team = json['team'];
    final form = json['form'];
    return team is String && form is String ? '$team/$form' : null;
  }

  @override
  UserFormPermission readRow(RowReader row) => FormPermissionsReader.read(row);

  @override
  $UserFormPermissionsTable get table => db.userFormPermissions;
}
