import 'package:collection/collection.dart';
import 'package:datarunmobile/core/data_instance/form_data_aggregator.dart';
import 'package:datarunmobile/core/util/date_helper.dart';
import 'package:datarunmobile/core/util/search_folding.dart';
import 'package:datarunmobile/core/util/string_extension.dart';
import 'package:datarunmobile/database/shared/assignment_status.dart';
import 'package:datarunmobile/database/shared/submission_status.dart';
import 'package:datarunmobile/database/shared/value_type.dart';
import 'package:datarunmobile/features/form_summary/application/summary_labels.dart';
import 'package:datarunmobile/features/form_summary/application/summary_layout.dart';
import 'package:datarunmobile/features/form_summary/application/summary_pass.dart';
import 'package:equatable/equatable.dart';
import 'package:fast_immutable_collections/fast_immutable_collections.dart';
import 'package:intl/intl.dart';

/// What groups a summary's records into rows.
enum SummaryKeyKind {
  /// The org unit (the place) of the record's assignment.
  orgUnit,

  /// The team of the record's assignment.
  team,

  /// The day the record was made on the phone.
  entryDay,

  /// The value of a field of the form (a [SummaryKeyField]).
  field,
}

/// One way to group a summary's records; the form's own fields give all but
/// the place, team and entry day.
class SummaryKey with EquatableMixin {
  const SummaryKey._(this.kind, [this.field]);

  factory SummaryKey.of(SummaryKeyField field) =>
      SummaryKey._(SummaryKeyKind.field, field);

  static const orgUnit = SummaryKey._(SummaryKeyKind.orgUnit);
  static const team = SummaryKey._(SummaryKeyKind.team);
  static const entryDay = SummaryKey._(SummaryKeyKind.entryDay);

  final SummaryKeyKind kind;
  final SummaryKeyField? field;

  String get id => field?.path ?? kind.name;

  /// A field's label; the screen names the place, team and entry day.
  String get label => field?.label ?? kind.name;

  @override
  List<Object?> get props => [kind, field?.path];
}

/// The value of a group key that a row stands for.
class GroupValue {
  const GroupValue({
    required this.id,
    required this.label,
    this.order = 0,
    this.code,
    String? sortText,
  }) : sortText = sortText ?? label;

  /// Records that hold no value for the key.
  static const none = GroupValue(id: '', label: '');

  /// The value as records keep it; empty when they hold none.
  final String id;
  final String label;

  /// The value's place among its key's values (an option's order), then
  /// [sortText].
  final int order;
  final String sortText;

  /// The value's code, when it has one apart from its label: a place's,
  /// an option's, a place's. A search finds the value by it.
  final String? code;

  bool get isNone => id.isEmpty;

  static int compare(GroupValue a, GroupValue b) {
    if (a.isNone != b.isNone) return a.isNone ? 1 : -1;
    final byOrder = a.order.compareTo(b.order);
    return byOrder != 0 ? byOrder : a.sortText.compareTo(b.sortText);
  }
}

/// Draft, final, failed or being sent: not yet held by the server. A
/// refused record is apart.
bool isNotSent(InstanceSyncStatus state) =>
    state != InstanceSyncStatus.synced && state != InstanceSyncStatus.refused;

/// Which records a summary keeps. Every state by default: drafts count.
class SummaryFilter with EquatableMixin {
  const SummaryFilter({
    this.states = const ISetConst({}),
    this.entered,
    this.keyValues = const {},
  });

  /// The states a record must be in, any combination; none chosen keeps
  /// every state.
  final ISet<InstanceSyncStatus> states;

  /// Records made on the phone from the first instant to the second, both
  /// included, as the records table's date band keeps them.
  final (DateTime, DateTime)? entered;

  /// A group key's value a record must hold, by the key's id.
  final Map<String, String> keyValues;

  bool keepsState(InstanceSyncStatus state) =>
      states.isEmpty || states.contains(state);

  SummaryFilter copyWith({
    ISet<InstanceSyncStatus>? states,
    (DateTime, DateTime)? Function()? entered,
    Map<String, String>? keyValues,
  }) =>
      SummaryFilter(
        states: states ?? this.states,
        entered: entered != null ? entered() : this.entered,
        keyValues: keyValues ?? this.keyValues,
      );

  @override
  List<Object?> get props => [states, entered, keyValues];
}

/// One row of a summary: the records of one group, added up.
class SummaryRow {
  const SummaryRow({
    required this.group,
    this.recordIds = const [],
    this.assignments = const {},
    this.records = 0,
    this.notSent = 0,
    this.refused = 0,
    this.states = const {},
    this.unreadable = 0,
    this.lacksColumns = 0,
    this.rows = const {},
    this.values = const {},
  });

  final GroupValue group;

  /// The records behind the row: what its drill-down opens.
  final List<String> recordIds;

  /// The assignments the records belong to.
  final Set<String> assignments;
  final int records;
  final int notSent;
  final int refused;

  /// The records in each state; a state without records is not there.
  final Map<InstanceSyncStatus, int> states;
  final int unreadable;

  /// Records on a version without one of the columns.
  final int lacksColumns;

  /// Each counted repeat's rows, by the section's path.
  final Map<String, int> rows;

  /// Each column's total, by the field's path: a sum, a range or yes rows.
  final Map<String, Object?> values;

  /// A place of the form's with no record the filters keep.
  bool get isEmpty => records == 0;
}

/// The rows of a summary and its totals row.
class FormSummary {
  const FormSummary({required this.rows, required this.totals});

  final List<SummaryRow> rows;

  /// The same rules over every record the filters keep.
  final SummaryRow totals;

  /// The groups that hold records.
  int get groupCount => rows.where((row) => !row.isEmpty).length;
}

/// A value of a group key, with its number of records.
class KeyValueCount {
  const KeyValueCount(this.value, this.records);

  final GroupValue value;
  final int records;

  String get id => value.id;
  String get label => value.label;
}

/// A column of the summary a row can be sorted by.
class SummaryColumn with EquatableMixin {
  const SummaryColumn._(this.kind, [this.path, this.choice]);

  /// A repeat's rows.
  factory SummaryColumn.rows(String path) => SummaryColumn._('rows', path);

  /// A marked field's total; for a number split by a choice, the total of
  /// one [choice].
  factory SummaryColumn.value(String path, {String? choice}) =>
      SummaryColumn._('value', path, choice);

  static const group = SummaryColumn._('group');
  static const records = SummaryColumn._('records');
  static const notSent = SummaryColumn._('notSent');
  static const refused = SummaryColumn._('refused');

  final String kind;
  final String? path;
  final String? choice;

  static const _kinds = {
    'group',
    'records',
    'notSent',
    'refused',
    'rows',
    'value',
  };

  /// The column as kept in the preferences.
  Map<String, String?> toJson() =>
      {'kind': kind, 'path': path, 'choice': choice};

  /// A column kept by [toJson]; null for anything else.
  static SummaryColumn? fromJson(Object? json) {
    if (json is! Map) return null;
    final kind = json['kind'];
    final path = json['path'];
    final choice = json['choice'];
    if (kind is! String || !_kinds.contains(kind)) return null;
    if (path is! String?) return null;
    if (choice is! String?) return null;
    return SummaryColumn._(kind, path, choice);
  }

  @override
  List<Object?> get props => [kind, path, choice];
}

/// A form's records in one activity, read once, from which every grouping
/// and filter is built in memory.
class SummarySource {
  SummarySource({
    required this.layout,
    required this.facts,
    required this.labels,
  });

  final SummaryLayout layout;
  final List<RecordFacts> facts;
  final SummaryLabels labels;

  /// The ways to group: the place; the team when the records span teams;
  /// the entry day; then each marked field outside repeats that can group,
  /// in form order.
  late final List<SummaryKey> keys = [
    SummaryKey.orgUnit,
    if (facts.map((r) => labels.places[r.assignment]?.team).toSet().length > 1)
      SummaryKey.team,
    SummaryKey.entryDay,
    for (final field in layout.keys) SummaryKey.of(field),
  ];

  /// The choices a split column's records hold, in their option set's
  /// order; rows without a choice last.
  List<GroupValue> splitChoices(String path) {
    final column = layout.values.firstWhereOrNull((v) => v.path == path);
    if (column?.splitBy == null) return const [];
    final choices = <String>{
      for (final record in facts)
        if (record.values[path] case final SplitSums split)
          ...split.sums.keys
        else if (record.values[path] is num)
          '',
    };
    return [
      for (final choice in choices)
        choice.isEmpty
            ? GroupValue.none
            : GroupValue(
                id: choice,
                label: labels.options[column!.splitOptionSet]?[choice]?.label ??
                    choice,
                order: labels.options[column.splitOptionSet]?[choice]?.order ??
                    _unknownOrder,
              ),
    ]..sort(GroupValue.compare);
  }

  SummaryKey? keyOf(String id) =>
      keys.firstWhereOrNull((key) => key.id == id) ??
      (id == SummaryKey.team.id ? SummaryKey.team : null);

  /// The values [key] takes among the records, in order, with how many
  /// records hold each.
  List<KeyValueCount> valuesOf(SummaryKey key) {
    final counts = <String, (GroupValue, int)>{};
    for (final record in facts) {
      final value = valueOf(key, record);
      final current = counts[value.id];
      counts[value.id] = (value, (current?.$2 ?? 0) + 1);
    }
    return [
      for (final (value, records)
          in counts.values.sorted((a, b) => GroupValue.compare(a.$1, b.$1)))
        KeyValueCount(value, records),
    ];
  }

  /// The rows of [groupBy] over the records [filter] keeps, and their
  /// totals. A [search] keeps the rows whose label or code holds every
  /// word of it, folded as the app's searches fold names; the totals are
  /// then those rows' only.
  FormSummary build({
    required SummaryKey groupBy,
    SummaryFilter filter = const SummaryFilter(),
    String search = '',
  }) {
    final kept = facts.where((record) => _keeps(filter, record)).toList();
    final groups = <String, (GroupValue, List<RecordFacts>)>{};
    for (final record in kept) {
      final value = valueOf(groupBy, record);
      groups.putIfAbsent(value.id, () => (value, [])).$2.add(record);
    }
    final rows = [
      for (final (value, records) in groups.values) _rowOf(value, records),
    ];
    // The form's places (where a new record of it can be made) without a
    // kept record, as empty rows; only the place a filter names, and none
    // under a filter on a team (an empty place names no team).
    final place = filter.keyValues[SummaryKey.orgUnit.id];
    if (groupBy.kind == SummaryKeyKind.orgUnit &&
        !filter.keyValues.containsKey(SummaryKey.team.id)) {
      for (final own in labels.formPlaces.values) {
        if (groups.containsKey(own.orgUnit)) continue;
        if (place != null && own.orgUnit != place) continue;
        rows.add(SummaryRow(group: _orgUnitValue(own)));
      }
    }
    final terms = SearchFolding.queryTerms(search);
    if (terms.isNotEmpty) {
      rows.removeWhere((row) => !SearchFolding.matches(
          SearchFolding.fold('${row.group.label} ${row.group.code ?? ''}'),
          terms));
    }
    rows.sort((a, b) => GroupValue.compare(a.group, b.group));
    return FormSummary(
      rows: rows,
      totals: _rowOf(
        const GroupValue(id: '*', label: ''),
        terms.isEmpty
            ? kept
            : [
                for (final row in rows)
                  if (groups[row.group.id] case (_, final records)) ...records,
              ],
      ),
    );
  }

  bool _keeps(SummaryFilter filter, RecordFacts record) {
    if (!filter.keepsState(record.state)) return false;
    final entered = filter.entered;
    if (entered != null) {
      final created = record.createdDate;
      if (created == null ||
          created.isBefore(entered.$1) ||
          created.isAfter(entered.$2)) {
        return false;
      }
    }
    for (final MapEntry(key: keyId, value: valueId)
        in filter.keyValues.entries) {
      final key = keyOf(keyId);
      if (key != null && valueOf(key, record).id != valueId) return false;
    }
    return true;
  }

  /// The value of [key] that [record] holds.
  GroupValue valueOf(SummaryKey key, RecordFacts record) {
    switch (key.kind) {
      case SummaryKeyKind.orgUnit:
        final place = labels.places[record.assignment];
        return place == null
            ? GroupValue(id: record.assignment, label: record.assignment)
            : _orgUnitValue(place);
      case SummaryKeyKind.team:
        final place = labels.places[record.assignment];
        if (place == null) return GroupValue.none;
        return GroupValue(id: place.team, label: place.teamLabel);
      case SummaryKeyKind.entryDay:
        final created = record.createdDate;
        if (created == null) return GroupValue.none;
        final day = DateHelper.uiDateFormat().format(created.toLocal());
        return GroupValue(id: day, label: day);
      case SummaryKeyKind.field:
        return _fieldValue(key.field!, record.keys[key.field!.path]);
    }
  }

  GroupValue _orgUnitValue(SummaryOrgUnit place) => GroupValue(
        id: place.orgUnit,
        label: place.orgUnitLabel,
        code: place.orgUnitCode,
        sortText: '${place.orgUnitCode ?? ''} ${place.orgUnitLabel}',
      );

  static const _unknownOrder = 1 << 30;

  GroupValue _fieldValue(SummaryKeyField field, Object? raw) {
    final text = raw?.toString() ?? '';
    if (text.isEmpty) return GroupValue.none;
    switch (field.type) {
      case ValueType.SelectOne:
        final option = labels.options[field.optionSet]?[text];
        return GroupValue(
          id: text,
          label: option?.label ?? text,
          order: option?.order ?? _unknownOrder,
          code: option?.code,
        );
      case ValueType.Progress:
        final status = AssignmentStatus.getType(text);
        return GroupValue(
          id: text,
          label:
              status == null ? text : Intl.message(status.name.toLowerCase()),
          order: status?.index ?? _unknownOrder,
        );
      case ValueType.YesNo:
      case ValueType.Boolean:
      case ValueType.TrueOnly:
        final yes = text.toBoolean();
        return GroupValue(
          id: '$yes',
          label: Intl.message(yes ? 'yes' : 'no'),
          order: yes ? 0 : 1,
        );
      case ValueType.Date:
      case ValueType.DateTime:
        final date = DateTime.tryParse(text) ?? text.toDate();
        if (date == null) return GroupValue(id: text, label: text);
        final day = DateHelper.uiDateFormat().format(date.toLocal());
        return GroupValue(id: day, label: day);
      case ValueType.Team:
        return GroupValue(id: text, label: labels.teams[text] ?? text);
      case ValueType.OrganisationUnit:
        return GroupValue(
            id: text,
            label: labels.orgUnits[text] ?? text,
            code: labels.orgUnitCodes[text]);
      default:
        return GroupValue(id: text, label: text);
    }
  }

  SummaryRow _rowOf(GroupValue group, List<RecordFacts> records) {
    // A repeat's rows, counted over the records whose version has it: a
    // count, so 0 when there are none, as the records are.
    final rows = <String, int>{
      for (final repeat in layout.repeats)
        repeat.path: records
            .where((r) => r.rows.containsKey(repeat.path))
            .fold<int>(0, (total, r) => total + r.rows[repeat.path]!),
    };
    return SummaryRow(
      group: group,
      recordIds: [for (final record in records) record.id],
      assignments: {for (final record in records) record.assignment},
      records: records.length,
      notSent: records.where((r) => isNotSent(r.state)).length,
      refused:
          records.where((r) => r.state == InstanceSyncStatus.refused).length,
      states: _statesOf(records),
      unreadable: records.where((r) => r.unreadable).length,
      lacksColumns: records.where((r) => r.lacksColumns).length,
      rows: rows,
      values: {
        for (final column in layout.values)
          column.path: combineValues(
            column.kind,
            [for (final record in records) record.values[column.path]],
          ),
      },
    );
  }
}

/// How many of [records] are in each state.
Map<InstanceSyncStatus, int> _statesOf(List<RecordFacts> records) {
  final states = <InstanceSyncStatus, int>{};
  for (final record in records) {
    states[record.state] = (states[record.state] ?? 0) + 1;
  }
  return states;
}

/// Adds up the records' [values] of one column by its [kind]: a sum, the
/// smallest and largest of their ranges, or their yes rows out of their
/// rows. Null when no record holds a value.
Object? combineValues(SummaryValueKind kind, Iterable<Object?> values) {
  switch (kind) {
    case SummaryValueKind.sum:
      final splits = values.whereType<SplitSums>().toList();
      if (splits.isNotEmpty) {
        // Each choice apart. A record on a version without the split adds
        // its plain sum to no choice.
        final byChoice = <String, List<num>>{};
        for (final value in values) {
          if (value is SplitSums) {
            for (final MapEntry(key: choice, value: sum)
                in value.sums.entries) {
              byChoice.putIfAbsent(choice, () => []).add(sum);
            }
          } else if (value is num) {
            byChoice.putIfAbsent('', () => []).add(value);
          }
        }
        return SplitSums(
          sums: {
            for (final MapEntry(key: choice, value: sums) in byChoice.entries)
              choice: FormDataAggregator.exactSum(sums),
          },
          optionSet: splits.first.optionSet,
        );
      }
      final nums = values.whereType<num>();
      return nums.isEmpty ? null : FormDataAggregator.exactSum(nums);
    case SummaryValueKind.ageRange:
      final ranges = values.whereType<ValueRange<num>>().toList();
      if (ranges.isEmpty) return null;
      return ValueRange<num>(
        min: ranges.map((r) => r.min).reduce((a, b) => a < b ? a : b),
        max: ranges.map((r) => r.max).reduce((a, b) => a > b ? a : b),
      );
    case SummaryValueKind.dateRange:
      final ranges = values.whereType<ValueRange<DateTime>>().toList();
      if (ranges.isEmpty) return null;
      return ValueRange<DateTime>(
        min: ranges.map((r) => r.min).reduce((a, b) => a.isBefore(b) ? a : b),
        max: ranges.map((r) => r.max).reduce((a, b) => a.isAfter(b) ? a : b),
      );
    case SummaryValueKind.yesShare:
      final shares = values.whereType<TrueOfRows>().toList();
      if (shares.isEmpty) return null;
      return TrueOfRows(
        trueRows: shares.fold(0, (total, s) => total + s.trueRows),
        rows: shares.fold(0, (total, s) => total + s.rows),
      );
  }
}

/// [rows] sorted by [column]. The places with records come first, then the
/// form's empty places, each part sorted the same way: at 2,000 places the
/// few with records would otherwise hide among pages of empty ones. A row
/// with no value in the column comes last of its part either way; equal
/// rows keep the group order.
List<SummaryRow> sortSummaryRows(
  List<SummaryRow> rows,
  SummaryColumn column, {
  required bool ascending,
}) {
  final sign = ascending ? 1 : -1;
  int byGroup(SummaryRow a, SummaryRow b) =>
      GroupValue.compare(a.group, b.group);
  List<SummaryRow> withRecordsFirst(int Function(SummaryRow, SummaryRow) by) =>
      rows.sorted(
          (a, b) => a.isEmpty != b.isEmpty ? (a.isEmpty ? 1 : -1) : by(a, b));

  if (column == SummaryColumn.group) {
    return withRecordsFirst((a, b) {
      if (a.group.isNone != b.group.isNone) return a.group.isNone ? 1 : -1;
      return sign * byGroup(a, b);
    });
  }

  // A count is 0 where there is nothing to count, as it shows; a value
  // with nothing to add up sorts last either way.
  num? valueOf(SummaryRow row) {
    switch (column.kind) {
      case 'records':
        return row.records;
      case 'notSent':
        return row.notSent;
      case 'refused':
        return row.refused;
      case 'rows':
        return row.rows[column.path] ?? 0;
      default:
        if (row.isEmpty) return null;
        final value = row.values[column.path];
        return switch (value) {
          SplitSums() => value.sums[column.choice ?? ''],
          num() =>
            column.choice == null || column.choice!.isEmpty ? value : null,
          ValueRange(min: final num min) => min,
          ValueRange(min: final DateTime min) => min.millisecondsSinceEpoch,
          TrueOfRows() => value.trueRows,
          _ => null,
        };
    }
  }

  return withRecordsFirst((a, b) {
    final va = valueOf(a);
    final vb = valueOf(b);
    if (va == null || vb == null) {
      if (va == null && vb == null) return byGroup(a, b);
      return va == null ? 1 : -1;
    }
    final byValue = sign * va.compareTo(vb);
    return byValue != 0 ? byValue : byGroup(a, b);
  });
}
