import 'package:datarunmobile/core/form/element_template/template.dart';
import 'package:datarunmobile/core/sync/sync_slices.dart';
import 'package:datarunmobile/database/app_database.dart';
import 'package:datarunmobile/database/shared/form_option.dart';
import 'package:datarunmobile/database/shared/value_type.dart';
import 'package:datarunmobile/datasource/readers/read_log.dart';
import 'package:datarunmobile/datasource/readers/row_reader.dart';

/// `GET formTemplateVersions?paged=false`, list `formTemplateVersions`:
/// every version of the forms the user may fill, which the form engine,
/// the summary and the records table read.
///
/// Read: `uid`, `templateUid` and `versionNumber` (required; the newest
/// number starts new records), `fields` (required) and `sections`, each
/// element through the form engine's own parser (Template.fromJsonFactory,
/// which reads what the engine uses), and `options`.
///
/// A field `type` this app does not know is read as ValueType.Unknown and
/// reported: the form shows the field as unsupported and keeps its value.
///
/// Not read: `releaseNotes`, `dataTemplate`, the dates; per element,
/// `resourceType` and `scannedCodeProperties` (no feature reads them, and
/// their parsers threw), and what else the element parser ignores.
///
/// A version whose element cannot be parsed is skipped and reported, and
/// the stored versions of its form are kept: the phone goes on with the
/// version it has rather than lose the form.
abstract final class FormTemplateVersionsReader {
  static const route = 'formTemplateVersions';
  static const listKey = 'formTemplateVersions';

  /// The versions of [items], the answer's list, read in slices.
  static Future<ChildRows<FormTemplateVersion>> read(
      List<Object?> items, ReadLog log) async {
    final versions =
        ChildRows<FormTemplateVersion>((version) => version.template);
    var sinceYield = 0;
    for (final item in items) {
      if (item is! Map) {
        log.skippedRow(route, reason: '${describeValue(item)}, not an object');
        versions.keepChildrenOf(null);
        continue;
      }
      final row = RowReader(route, item, log);
      try {
        final fields = _elements(row, 'fields', required: true);
        final sections = _elements(row, 'sections');
        _reportUnknownTypes(row);
        versions.rows.add(FormTemplateVersion(
          id: row.text('uid'),
          template: row.text('templateUid'),
          versionNumber: row.integer('versionNumber'),
          fields: fields,
          sections: sections,
          options: _options(row),
        ));
        sinceYield += fields.length + sections.length;
      } on SkippedRow catch (skipped) {
        log.skippedRow(route, id: row.id, reason: skipped.reason);
        final template = item['templateUid'];
        versions.keepChildrenOf(template is String ? template : null);
      }
      if (sinceYield >= syncSliceSize) {
        sinceYield = 0;
        await yieldToScreen();
      }
    }
    return versions;
  }

  static List<Template> _elements(RowReader row, String key,
      {bool required = false}) {
    final value = row.json[key];
    if (value == null && !required) return [];
    if (value is! List) {
      throw SkippedRow(
          value == null ? 'no $key' : '$key is ${describeValue(value)}');
    }
    return [
      for (final element in value)
        if (element is Map)
          _element(element.cast<String, dynamic>(), key)
        else
          throw SkippedRow('$key holds ${describeValue(element)}'),
    ];
  }

  static Template _element(Map<String, dynamic> json, String key) {
    try {
      return Template.fromJsonFactory(json);
    } on Object catch (error) {
      throw SkippedRow("$key '${json['name'] ?? json['id']}': "
          '${error.runtimeType}');
    }
  }

  /// A field whose `type` this app does not know is read as
  /// ValueType.Unknown (the form shows it as unsupported, its value
  /// kept): reported, as an unknown value is.
  static void _reportUnknownTypes(RowReader row) {
    for (final field in row.json['fields'] as List) {
      final type = (field as Map)['type'];
      if (type is String && ValueType.getValueType(type) == null) {
        row.log.droppedValue(route,
            id: row.id,
            field: "fields '${field['name'] ?? field['id']}'.type",
            what: "unknown '$type', shown as unsupported");
      }
    }
  }

  static List<FormOption>? _options(RowReader row) {
    final value = row.json['options'];
    if (value == null) return null;
    if (value is! List) {
      throw SkippedRow('options is ${describeValue(value)}');
    }
    try {
      return [
        for (final option in value)
          FormOption.fromJson((option as Map).cast<String, dynamic>()),
      ];
    } on Object catch (error) {
      throw SkippedRow('an option: ${error.runtimeType}');
    }
  }
}
