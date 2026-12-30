import 'dart:convert';
import 'dart:isolate';

import 'package:datarunmobile/core/data_instance/form_data_aggregator.dart';
import 'package:datarunmobile/core/data_instance/form_data_util.dart';
import 'package:datarunmobile/core/data_instance/record_rows.dart';
import 'package:datarunmobile/core/form/element_template/template.dart';
import 'package:datarunmobile/core/form/template_util/element_tree_service.dart';
import 'package:datarunmobile/core/util/date_helper.dart';
import 'package:datarunmobile/core/util/string_extension.dart';
import 'package:datarunmobile/database/converters/template_list.converter.dart';
import 'package:datarunmobile/database/shared/submission_status.dart';
import 'package:datarunmobile/database/shared/value_type.dart';
import 'package:datarunmobile/features/form_submission/presentation/field/custom_reactive_widget/age/age_value.dart';
import 'package:datarunmobile/features/form_summary/application/summary_layout.dart';
import 'package:equatable/equatable.dart';

/// One stored record as the summary reads it, before anything is decoded.
class StoredRecord {
  const StoredRecord({
    required this.id,
    required this.assignment,
    required this.versionId,
    required this.state,
    this.createdDate,
    this.formData,
  });

  final String id;
  final String assignment;
  final String versionId;
  final InstanceSyncStatus state;

  /// When the record was made on the phone.
  final DateTime? createdDate;

  /// The record's values as stored: one JSON text.
  final String? formData;
}

/// One stored form version: its fields and sections as JSON text.
class StoredVersion {
  const StoredVersion({this.fields, this.sections});

  final String? fields;
  final String? sections;
}

/// What the summary pass reads: the layout from the form's latest version,
/// each version its records use, and the records.
class SummaryPassInput {
  const SummaryPassInput({
    required this.layout,
    required this.versions,
    required this.records,
  });

  final SummaryLayout layout;
  final Map<String, StoredVersion> versions;
  final List<StoredRecord> records;
}

/// One record as the summary counts it.
class RecordFacts {
  const RecordFacts({
    required this.id,
    required this.assignment,
    required this.state,
    this.createdDate,
    this.unreadable = false,
    this.lacksColumns = false,
    this.values = const {},
    this.rows = const {},
    this.keys = const {},
  });

  final String id;
  final String assignment;
  final InstanceSyncStatus state;
  final DateTime? createdDate;

  /// The record could not be read: it counts as a record and adds nothing.
  final bool unreadable;

  /// The record's version holds no field at the path of one of the
  /// summary's columns, or lacks a field one of them is declared not added
  /// across, or holds it as another type (the record is not counted for
  /// that number), so the record adds nothing there.
  final bool lacksColumns;

  /// The record's value of each summary column, by the field's path: a sum
  /// ([num], or [SplitSums] for a number split by a choice), with the
  /// record's values of the fields it is not added across for a number that
  /// declares them ([NotAddedAcrossSum]); an age or date range
  /// ([ValueRange]) or yes rows ([TrueOfRows]).
  final Map<String, Object?> values;

  /// The number of rows of each counted repeat, by the section's path.
  final Map<String, int> rows;

  /// The record's value of each field that can group records, by the
  /// field's path, as stored.
  final Map<String, Object?> keys;
}

/// A record's sum of a number declared not added across fields, with the
/// record's value of each of them.
class NotAddedAcrossSum with EquatableMixin {
  const NotAddedAcrossSum(this.sum, this.across);

  /// The record's sum: a [num], or a [SplitSums].
  final Object sum;

  /// The record's value of each field the number is not added across, by
  /// the field's path, as [acrossValueOf] compares it.
  final Map<String, String> across;

  @override
  List<Object?> get props => [sum, across];
}

/// A field's value as two records' values of it are compared: a choice by
/// its option code, a date or a date-time by its day on the phone, as
/// grouping names it; empty when the record holds none, one more value.
String acrossValueOf(ValueType type, Object? raw) {
  final text = raw?.toString() ?? '';
  if (text.isEmpty) return '';
  if (type != ValueType.Date && type != ValueType.DateTime) return text;
  final date = DateTime.tryParse(text) ?? text.toDate();
  return date == null ? text : DateHelper.uiDateFormat().format(date.toLocal());
}

/// Runs [summaryPass] on another isolate, so the decoding of every record
/// does not hold the screen.
Future<List<RecordFacts>> runSummaryPass(SummaryPassInput input) =>
    Isolate.run(() => summaryPass(input));

/// Reads each record once, each version once, and only the summary's
/// fields. A record that cannot be read is counted as unreadable; nothing
/// here throws.
List<RecordFacts> summaryPass(SummaryPassInput input) {
  final versions = <String, _VersionFields?>{};
  return [
    for (final record in input.records)
      _factsOf(
        record,
        versions.putIfAbsent(record.versionId,
            () => _VersionFields.read(input.versions[record.versionId], input.layout)),
        input.layout,
      ),
  ];
}

RecordFacts _factsOf(
  StoredRecord record,
  _VersionFields? version,
  SummaryLayout layout,
) {
  RecordFacts unreadable() => RecordFacts(
        id: record.id,
        assignment: record.assignment,
        state: record.state,
        createdDate: record.createdDate,
        unreadable: true,
      );

  if (version == null) return unreadable();
  try {
    final decoded =
        record.formData == null ? const {} : jsonDecode(record.formData!);
    if (decoded is! Map) return unreadable();
    final data = Map<String, dynamic>.from(decoded);
    List<RecordRow>? read;
    List<RecordRow> rowsOf() => read ??= RecordRows.of(data,
        fields: version.rowFields, sections: version.allSections);

    var lacksColumns = false;
    final values = <String, Object?>{};
    for (final column in layout.values) {
      final field = version.fields[column.path];
      if (field == null) {
        lacksColumns = true;
        continue;
      }
      // The latest declarations apply to a record whose version holds
      // each field they name at the same path, with the same type; any
      // other record is not counted for the number.
      final across = <String, String>{};
      for (final named in column.notAddedAcross) {
        final own = version.fields[named.path];
        if (own == null || own.type != named.type) break;
        across[named.path] = acrossValueOf(named.type, _raw(data, own));
      }
      final choice = switch (column.splitField) {
        final split? => version.fields[split.path],
        null => null,
      };
      if (across.length < column.notAddedAcross.length ||
          (column.splitField != null &&
              choice?.type != column.splitField!.type)) {
        lacksColumns = true;
        continue;
      }
      var value = _valueOf(column.kind, data, field, record.createdDate,
          splitBy: version.splits[column.path],
          inRepeat: column.inRepeat,
          rows: rowsOf);
      if (value == null) continue;
      // A number outside every repeat adds to the option its record holds:
      // the record-level split, done here only.
      if (choice != null && value is num) {
        value = SplitSums(
          sums: {acrossValueOf(choice.type!, _raw(data, choice)): value},
          optionSet: choice.optionSet,
        );
      }
      values[column.path] =
          across.isEmpty ? value : NotAddedAcrossSum(value, across);
    }

    final keys = <String, Object?>{};
    for (final key in layout.keys) {
      final field = version.fields[key.path];
      if (field == null) continue;
      keys[key.path] = _raw(data, field);
    }

    final rows = <String, int>{};
    for (final repeat in layout.repeats) {
      final section = version.sections[repeat.path];
      if (section == null) continue;
      final at = ElementTreeService.getNamePath(section);
      rows[repeat.path] = rowsOf().where((row) => row.sectionPath == at).length;
    }

    return RecordFacts(
      id: record.id,
      assignment: record.assignment,
      state: record.state,
      createdDate: record.createdDate,
      lacksColumns: lacksColumns,
      values: values,
      rows: rows,
      keys: keys,
    );
  } catch (_) {
    return unreadable();
  }
}

Object? _valueOf(
  SummaryValueKind kind,
  Map<String, dynamic> data,
  Template field,
  DateTime? createdDate, {
  Template? splitBy,
  bool inRepeat = false,
  required List<RecordRow> Function() rows,
}) {
  switch (kind) {
    case SummaryValueKind.sum:
      // The records table's own value: the sum of the record's rows, or
      // of each choice's rows apart when the field is split by a choice.
      final value = (splitBy == null
              ? null
              : FormDataUtil.splitSums(rows(), field, splitBy)) ??
          FormDataUtil.valueOf(data, field);
      return value is num || value is SplitSums ? value : null;
    case SummaryValueKind.yesShare:
      final raw = _raw(data, field);
      bool isYes(Object? v) => v?.toString().toBoolean() == true;
      // Inside a repeat, by the form's layout: its rows; a record without
      // them (an empty draft, a section a rule hid) has none, 0 of 0.
      // Outside, the record is the one row.
      if (inRepeat) {
        final rows = raw is List ? raw : const [];
        return TrueOfRows(trueRows: rows.where(isYes).length, rows: rows.length);
      }
      return TrueOfRows(trueRows: isYes(raw) ? 1 : 0, rows: 1);
    case SummaryValueKind.dateRange:
      final dates = _dates(_raw(data, field));
      if (dates.isEmpty) return null;
      return ValueRange<DateTime>(
        min: dates.reduce((a, b) => a.isBefore(b) ? a : b),
        max: dates.reduce((a, b) => a.isAfter(b) ? a : b),
      );
    case SummaryValueKind.ageRange:
      if (createdDate == null) return null;
      final years = [
        for (final born in _dates(_raw(data, field)))
          AgeValue(dateOfBirth: born).years(createdDate),
      ];
      if (years.isEmpty) return null;
      return ValueRange<num>(
        min: years.reduce((a, b) => a < b ? a : b),
        max: years.reduce((a, b) => a > b ? a : b),
      );
  }
}

Object? _raw(Map<String, dynamic> data, Template field) =>
    FormDataUtil.getRawByPath(data, ElementTreeService.getNamePath(field)!);

List<DateTime> _dates(Object? raw) {
  final dates = <DateTime>[];
  for (final value in raw is List ? raw : [raw]) {
    if (value is! String) continue;
    final date = DateTime.tryParse(value) ?? value.toDate();
    if (date != null) dates.add(date);
  }
  return dates;
}

/// A version's fields at the summary's paths, and its sections at the
/// counted repeats' paths, decoded once for all the version's records.
class _VersionFields {
  const _VersionFields(this.fields, this.sections, this.splits,
      this.rowFields, this.allSections);

  final Map<String, Template> fields;
  final Map<String, Template> sections;

  /// The choice each split column's field names in this version, by the
  /// field's path.
  final Map<String, Template> splits;

  /// The fields the summary reads on rows: each split column's field and
  /// its choice.
  final List<Template> rowFields;

  /// Every section of the version: what a record's rows are read with.
  final List<Template> allSections;

  static _VersionFields? read(StoredVersion? stored, SummaryLayout layout) {
    if (stored == null) return null;
    try {
      const converter = TemplateListConverter();
      final paths = layout.fieldPaths;
      final repeats = {for (final repeat in layout.repeats) repeat.path};
      final all = converter.fromSql(stored.fields);
      final fields = {
        for (final field in all)
          if (paths.contains(field.path)) field.path!: field,
      };
      final splits = <String, Template>{};
      for (final column in layout.values) {
        // A number outside every repeat is split in the pass, by the
        // latest version's choice.
        if (column.splitBy == null || column.splitField != null) continue;
        final field = fields[column.path];
        final splitBy =
            field == null ? null : FormDataUtil.splitByOf(field, all);
        if (splitBy != null) splits[column.path] = splitBy;
      }
      final allSections = converter.fromSql(stored.sections);
      return _VersionFields(
        fields,
        {
          for (final section in allSections)
            if (repeats.contains(section.path)) section.path!: section,
        },
        splits,
        [
          for (final MapEntry(key: path, value: splitBy) in splits.entries) ...[
            fields[path]!,
            splitBy,
          ],
        ],
        allSections,
      );
    } catch (_) {
      return null;
    }
  }
}
