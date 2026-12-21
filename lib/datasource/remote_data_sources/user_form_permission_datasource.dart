import 'package:datarunmobile/database/app_database.dart';
import 'package:datarunmobile/datasource/base_datasource.dart';
import 'package:datarunmobile/datasource/metadata_datasource.dart';
import 'package:drift/drift.dart';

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
  UserFormPermission fromApiJson(Map<String, dynamic> data,
      {ValueSerializer? serializer}) {
    return UserFormPermission.fromJson({
      ...data,
    }, serializer: serializer);
  }

  @override
  $UserFormPermissionsTable get table => db.userFormPermissions;
}
