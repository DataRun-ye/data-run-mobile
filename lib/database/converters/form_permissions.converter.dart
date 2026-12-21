import 'dart:convert';

import 'package:datarunmobile/database/shared/form_permission.dart';
import 'package:drift/drift.dart';

/// Converts a List<FormPermission> to/from a JSON String.
class FormPermissionsConverter
    extends TypeConverter<List<FormPermission>, String> {
  const FormPermissionsConverter();

  /// The stored names this app knows; another is left out, never thrown.
  @override
  List<FormPermission> fromSql(String? fromDb) {
    if (fromDb == null) return [];
    final decoded = jsonDecode(fromDb);
    if (decoded is! List) return [];
    return [
      for (final name in decoded)
        if (FormPermission.getType(name is String ? name : null)
            case final permission?)
          permission,
    ];
  }

  @override
  String toSql(List<FormPermission>? value) {
    value ??= [];
    final listJson = value.map((permission) => permission.name).toList();
    return jsonEncode(listJson);
  }
}
