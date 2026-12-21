import 'package:datarunmobile/core/form/element_template/template.dart';
import 'package:datarunmobile/database/app_database.dart';
import 'package:datarunmobile/database/shared/form_option.dart';
import 'package:datarunmobile/database/shared/form_permission.dart';
import 'package:datarunmobile/database/shared/option_set.entity.dart';
import 'package:datarunmobile/database/shared/translations.dart';
import 'package:drift/drift.dart';

class CustomSerializer extends ValueSerializer {
  @override
  T fromJson<T>(dynamic json) {
    if (json == null) {
      return null as T;
    }

    final typeList = <T>[];

    if (typeList is List<List<String>?>) {
      return json.map<String>((e) => e as String).toList() as T;
    }

    if (typeList is List<List<Translation>?>) {
      return (json as List<dynamic>?)
          ?.map<Translation>((e) => Translation.fromJson(e))
          .toList() as T;
    } else if (typeList is List<List<FormOption>?>) {
      return (json as List<dynamic>?)
          ?.map<FormOption>((e) => FormOption.fromJson(e))
          .toList() as T;
    } else if (typeList is List<List<DOptionSet>?>) {
      return (json as List<dynamic>?)
          ?.map<DOptionSet>((e) => DOptionSet.fromJson(e))
          .toList() as T;
    } else if (typeList is List<List<FormPermission>?>) {
      // A name this app does not know is left out, never thrown.
      return (json as List<dynamic>?)
          ?.map((e) => FormPermission.getType(e is String ? e : null))
          .nonNulls
          .toList() as T;
    } else if (typeList is List<List<Template>?>) {
      return (json as List<dynamic>?)
          ?.map<Template>((e) => Template.fromJsonFactory(e))
          .toList() as T;
    } else if (typeList is List<List<User>?>) {
      return (json as List<dynamic>?)
          ?.map<User>((e) => User.fromJson(e, serializer: CustomSerializer()))
          .toList() as T;
    }

    return driftRuntimeOptions.defaultSerializer.fromJson<T>(json);
  }

  // @override
  // dynamic toJson<T>(T value) {
  //   return driftRuntimeOptions.defaultSerializer.toJson(value);
  // }

  @override
  dynamic toJson<T>(T value) {
    if (value is List<Translation>) {
      return value.map((e) => e.toJson()).toList();
    } else if (value is List<FormOption>) {
      return value.map((e) => e.toJson()).toList();
    } else if (value is List<DOptionSet>) {
      return value.map((e) => e.toJson()).toList();
    } else if (value is List<Template>) {
      return value.map((e) => Template.toJsonFactory(e)).toList();
    } else if (value is List<String>) {
      return value.map((e) => e).toList();
    } else if (value is List<FormOption>) {
      return value.map((e) => e.toJson()).toList();
    } else if (value is List<User>) {
      return value.map((e) => e.toJson()).toList();
    }
    // Handle other types
    return driftRuntimeOptions.defaultSerializer.toJson(value);
  }
}
