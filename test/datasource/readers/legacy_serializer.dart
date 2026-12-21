import 'package:datarunmobile/core/form/element_template/template.dart';
import 'package:drift/drift.dart';

/// The serializer the legacy readers handed drift's generated fromJson and
/// toJson (`lib/database/converters/custom_serializer.dart`, which the app
/// never installed, removed after review C2). Copied, not imported, like
/// the readers themselves, with the branches of the columns the tables
/// still have: a list of texts and a list of form elements (no column
/// holds a version's own options or option sets since schema 11).
class LegacySerializer extends ValueSerializer {
  @override
  T fromJson<T>(dynamic json) {
    if (json == null) {
      return null as T;
    }
    final typeList = <T>[];
    if (typeList is List<List<String>?>) {
      return json.map<String>((e) => e as String).toList() as T;
    }
    if (typeList is List<List<Template>?>) {
      return (json as List<dynamic>?)
          ?.map<Template>((e) => Template.fromJsonFactory(e))
          .toList() as T;
    }
    return driftRuntimeOptions.defaultSerializer.fromJson<T>(json);
  }

  @override
  dynamic toJson<T>(T value) {
    if (value is List<Template>) {
      return value.map(Template.toJsonFactory).toList();
    } else if (value is List<String>) {
      return value.toList();
    }
    return driftRuntimeOptions.defaultSerializer.toJson(value);
  }
}
