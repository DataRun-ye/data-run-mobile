import 'dart:collection';

import 'package:datarunmobile/core/data_instance/repeat_metadata_normalizer.dart';
import 'package:datarunmobile/core/form/element_template/template.dart';
import 'package:datarunmobile/core/form/template_util/element_tree_service.dart';

/// One row of a repeating section in a record's data, as the phone reads
/// it: a subset of the server's `NormalizedRow`, not the same shape. It has
/// no `idOrigin`, `storedId` or `unmapped`, and it reads differently:
/// - ids: a row's id is its `_id`, else an older app's `_uid` or
///   `repeatUid`, a blank one being none, and none is made. The server
///   reads `_id` alone, derives an id for a row without one, and derives
///   another for a row whose id an earlier row already has.
/// - a JSON null is a field's value here; the server drops it.
/// - a field one row stores at two paths (a field placed in two sections)
///   keeps the last value the walk meets; the server keeps the pinned
///   version's, else the first.
/// - keys are walked in stored order; the server sorts them, so the rows
///   of sibling repeats can come in another order.
/// - a list at a repeat's path that holds a non-object: its objects are
///   rows and the other items are skipped, though a row's [position]
///   counts them; the server reads no row from such a list and keeps it
///   unmapped.
/// - paths are read with one version's sections and fields; the server
///   also resolves a path that only the form's other versions define.
class RecordRow {
  RecordRow._(this.id, this.parent, this.sectionId, this.sectionPath,
      this.position, this.values);

  /// The row's id as stored (`_id`, else an older app's `_uid` or
  /// `repeatUid`), or null when the row holds none: reading never makes one.
  final String? id;

  /// The row it is nested in, or null when its section is outside every
  /// row.
  final RecordRow? parent;

  /// The id of its repeating section, as the form version names it: a
  /// section's id is its name, which two sections under different parents
  /// may share. [sectionPath] tells them apart.
  final String sectionId;

  /// The data path of its repeating section: where its list is stored,
  /// the keys from the record's root joined by dots. Unique among the
  /// version's sections.
  final String sectionPath;

  /// Its 1-based position among the items of its list, as stored. It is not
  /// the row's stored `_index`.
  final int position;

  /// Its own values as stored, by field id: those of the fields read with
  /// ([RecordRows.of]) that sit in its section or in a plain section inside
  /// it, each the row holds, null included. A nested row's values are on
  /// the nested row.
  final Map<String, Object?> values;
}

/// Reads the rows of a record's data.
abstract final class RecordRows {
  /// The rows of [data], read with the form version's [sections] (all of
  /// them: a repeat inside a repeat no section names is not found) and the
  /// [fields] whose values the rows hold: depth first, each list in stored
  /// order, a row before the rows nested in it.
  ///
  /// A list at a repeating section's data path holds that section's rows,
  /// one per map in it; any other item is no row. A path is matched as the
  /// phone reads a field everywhere: the element's path with its id
  /// replaced by its name ([ElementTreeService.getNamePath]). Values
  /// outside every row are on no row.
  static List<RecordRow> of(
    Map<String, dynamic>? data, {
    required Iterable<Template> fields,
    required Iterable<Template> sections,
  }) {
    if (data == null) return const [];
    final repeats = <String, Template>{
      for (final section in sections)
        if (section.repeatable)
          if (ElementTreeService.getNamePath(section) case final path?)
            path: section,
    };
    final fieldsAt = <String, List<Template>>{};
    for (final field in fields) {
      final path = ElementTreeService.getNamePath(field);
      if (path != null) fieldsAt.putIfAbsent(path, () => []).add(field);
    }

    final rows = <RecordRow>[];
    void walk(Map<dynamic, dynamic> container, String? at, RecordRow? row,
        Map<String, Object?>? values) {
      container.forEach((key, value) {
        if (key is! String) return;
        final path = at == null ? key : '$at.$key';
        if (values != null) {
          for (final field in fieldsAt[path] ?? const <Template>[]) {
            values[field.id] = value;
          }
        }
        final repeat = repeats[path];
        if (repeat != null && value is List) {
          for (var index = 0; index < value.length; index++) {
            final item = value[index];
            if (item is! Map) continue;
            final own = <String, Object?>{};
            final nested = RecordRow._(
              RepeatMetadataNormalizer.readRepeatRowId(item),
              row,
              repeat.id,
              path,
              index + 1,
              UnmodifiableMapView(own),
            );
            rows.add(nested);
            walk(item, path, nested, own);
          }
        } else if (value is Map) {
          walk(value, path, row, values);
        }
      });
    }

    walk(data, null, null, null);
    return List.unmodifiable(rows);
  }
}
