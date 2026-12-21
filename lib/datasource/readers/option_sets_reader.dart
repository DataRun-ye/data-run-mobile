import 'package:datarunmobile/database/app_database.dart';
import 'package:datarunmobile/datasource/readers/read_log.dart';
import 'package:datarunmobile/datasource/readers/row_reader.dart';
import 'package:drift/drift.dart' show Value;

/// `GET optionSets?paged=false`, list `optionSets`: the choices of every
/// select field, each set with its `options` in their order.
///
/// Read, per set: `uid` (required), `deletedAt` (a deleted set's options
/// are not offered) and `options` (a set without any, as an empty list,
/// null or no list, keeps its stored options and is reported: the server's
/// sets always have one or more). Per option: `id` (the server's internal
/// id, the stored option's key; a version's own options carry the uid
/// instead, so they never match it: 03, "The Consumer Contract"), `code`
/// (what a record saves) and `name` (the label's fallback), all required;
/// `label` (its text values); its place in the list (the order); and the
/// set's `deletedAt`, as before.
///
/// Not read: the set's `name` (no feature reads it; its column, still
/// required, is stored empty), `code`, `label`, `deleted`, `properties`;
/// the option's `uid`, `displayName`; translations and dates.
abstract final class OptionSetsReader {
  static const route = 'optionSets';

  static DataOptionSetsCompanion read(RowReader row) =>
      DataOptionSetsCompanion.insert(
        id: row.text('uid'),
        deletedAt: row.column('deletedAt', row.optionalTime),
        name: '',
        translations: const Value([]),
      );

  /// The options of [sets], the answer's items. An option, or a set, that
  /// cannot be read leaves its set's stored options in place, as does a
  /// set sent with no options.
  static ChildRows<DataOption> options(
      List<Map<String, dynamic>> sets, ReadLog log) {
    final options = ChildRows<DataOption>((option) => option.optionSet);
    for (final json in sets) {
      final set = RowReader(route, json, log);
      final String optionSet;
      try {
        optionSet = set.text('uid');
      } on SkippedRow {
        // The set itself is skipped and reported by the main read, which
        // keeps its stored options (ChildRows.keepChildrenOfSkipped).
        continue;
      }
      // Reported once, by the set's own read.
      final deletedAt = json['deletedAt'] is String
          ? DateTime.tryParse(json['deletedAt'] as String)
          : null;
      // A set always has options on the server (`OptionSet.options`,
      // @Size(min = 1)): none sent, as an empty list, null or no list, is a
      // broken answer, never a set emptied, so its stored options stay.
      // They leave only when the set's options are replaced, or with the
      // set (a deleted set's options are not offered).
      final items = json['options'];
      if (items is! List || items.isEmpty) {
        log.skippedRow('$route.options',
            id: optionSet,
            reason: items is List
                ? 'options is empty'
                : 'options is ${describeValue(items)}');
        options.keepChildrenOf(optionSet);
        continue;
      }
      for (var index = 0; index < items.length; index++) {
        final item = items[index];
        if (item is! Map) {
          log.skippedRow('$route.options',
              id: optionSet, reason: '${describeValue(item)}, not an object');
          options.keepChildrenOf(optionSet);
          continue;
        }
        final row = RowReader('$route.options', item, log);
        try {
          options.rows.add(DataOption(
            id: row.text('id'),
            code: row.text('code'),
            name: row.text('name'),
            label: row.labels('label'),
            optionSet: optionSet,
            order: index + 1,
            deletedAt: deletedAt ?? row.optionalTime('deletedAt'),
            translations: const [],
          ));
        } on SkippedRow catch (skipped) {
          log.skippedRow('$route.options',
              id: row.id ?? optionSet, reason: skipped.reason);
          options.keepChildrenOf(optionSet);
        }
      }
    }
    return options;
  }
}
