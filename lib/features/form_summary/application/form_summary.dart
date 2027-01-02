import 'package:collection/collection.dart';
import 'package:datarunmobile/core/data_instance/form_data_aggregator.dart';
import 'package:datarunmobile/core/util/date_helper.dart';
import 'package:datarunmobile/core/util/search_folding.dart';
import 'package:datarunmobile/core/util/string_extension.dart';
import 'package:datarunmobile/core/util/team_label.dart';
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
    this.placeName,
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

  /// A place's name, when the value is a place (a record's, or an org unit
  /// field's): a screen shows it, then the [code] after it (`PlaceLabel`).
  /// [label] stays the plain text a share writes.
  final String? placeName;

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
    this.keyValues = const {},
  });

  /// The states a record must be in, any combination; none chosen keeps
  /// every state.
  final ISet<InstanceSyncStatus> states;

  /// A group key's value a record must hold, by the key's id.
  final Map<String, String> keyValues;

  bool keepsState(InstanceSyncStatus state) =>
      states.isEmpty || states.contains(state);

  SummaryFilter copyWith({
    ISet<InstanceSyncStatus>? states,
    Map<String, String>? keyValues,
  }) =>
      SummaryFilter(
        states: states ?? this.states,
        keyValues: keyValues ?? this.keyValues,
      );

  @override
  List<Object?> get props => [states, keyValues];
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

  /// Each column's total, by the field's path: a sum, a range or yes rows;
  /// for a sum that would mean nothing, its [HeldBack] marker, or a split's
  /// [SplitSumsHeldBack].
  final Map<String, Object?> values;

  /// A place of the form's with no record the filters keep.
  bool get isEmpty => records == 0;
}

/// A level-1 group of a summary: its line and, with a level 2, its lines.
class SummaryGroup {
  const SummaryGroup(this.line, [this.lines = const []]);

  /// The group's line. With a level 2 it is the group's header line: its
  /// values are the subtotals, each computed from the group's records
  /// (under a search, its kept lines' records), never by adding the
  /// numbers its lines show.
  final SummaryRow line;

  /// The level-2 lines, one per value of level 2's key among the group's
  /// records, in that key's order. None with one key, and none for a
  /// form's empty place.
  final List<SummaryRow> lines;
}

/// The groups of a summary and its totals line.
class FormSummary {
  FormSummary({required this.groups, required this.totals});

  /// The level-1 groups, in their key's order.
  final List<SummaryGroup> groups;

  /// The level-1 groups' lines: with one key, every line but the totals.
  late final List<SummaryRow> rows = [for (final group in groups) group.line];

  /// The same rules over every record the filters keep; under a search,
  /// over the kept lines' records.
  final SummaryRow totals;

  /// The level-1 groups that hold records.
  int get groupCount => rows.where((row) => !row.isEmpty).length;

  /// What the held-back notice names: for each field, by its path, the
  /// numbers held back across it in some line, by their paths. A number
  /// held back by the fail safe is not here: its notice names the form's
  /// setting (`SummaryLayout.failSafe`).
  ///
  /// Read from the totals line alone: its records hold every line's, so
  /// any line whose records mix a field's values has its mix there too.
  late final Map<String, Set<String>> heldBack = () {
    final held = <String, Set<String>>{};
    void add(String number, HeldBack marker) {
      for (final field in marker.fields) {
        held.putIfAbsent(field, () => {}).add(number);
      }
    }

    for (final MapEntry(key: number, :value) in totals.values.entries) {
      switch (value) {
        case HeldBack():
          add(number, value);
        case SplitSumsHeldBack():
          value.heldBack.values.forEach((marker) => add(number, marker));
      }
    }
    return held;
  }();
}

/// A sum held back: a line's records hold more than one value of each of
/// [fields], fields the number is declared not added across, so its sum
/// would mean nothing. The line shows that, not a sum.
class HeldBack with EquatableMixin {
  const HeldBack(this.fields) : failsSafe = false;

  const HeldBack._failSafe()
      : fields = const {},
        failsSafe = true;

  /// Held back in every line: the number declares what the summary cannot
  /// apply (`SummaryValueField.failsSafe`).
  static const failSafe = HeldBack._failSafe();

  /// The fields whose values the line's records mix, by their paths.
  final Set<String> fields;

  final bool failsSafe;

  @override
  List<Object?> get props => [fields, failsSafe];
}

/// The sums of a split number in one line, where some options are held
/// back: those options' records mix values of a field the number is not
/// added across. [sums] holds the options added up, [heldBack] the others.
class SplitSumsHeldBack extends SplitSums {
  const SplitSumsHeldBack({
    required super.sums,
    super.optionSet,
    required this.heldBack,
  });

  /// Each held-back option's marker, by the option's code.
  final Map<String, HeldBack> heldBack;

  @override
  List<Object?> get props => [...super.props, heldBack];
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
  /// order; rows without a choice last. The records of the form, all of
  /// them: a filter never changes the columns. None when the number's
  /// choice is one of the view's [keys]: the number then has one column,
  /// held back above that key's level. Read from the records once a
  /// source: the screen asks on each build.
  List<GroupValue> splitChoices(
    String path, {
    Iterable<SummaryKey> keys = const [],
  }) {
    if (_unsplit(keys).containsKey(path)) return const [];
    return _splitChoices[path] ??= _readSplitChoices(path);
  }

  /// [splitChoices] by the number's path, as read from the records.
  final _splitChoices = <String, List<GroupValue>>{};

  List<GroupValue> _readSplitChoices(String path) {
    final column = layout.values.firstWhereOrNull((v) => v.path == path);
    if (column?.splitBy == null) return const [];
    final choices = <String>{
      for (final record in facts)
        if (_sumOf(record.values[path]) case final SplitSums split)
          ...split.sums.keys
        else if (_sumOf(record.values[path]) is num)
          '',
    };
    return List<GroupValue>.unmodifiable(<GroupValue>[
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
    ]..sort(GroupValue.compare));
  }

  /// The records of [line] behind its split column of [path]'s [option]
  /// ([splitChoices]): those that hold the number in that option, in the
  /// line's order. For the no-option column (''), those that hold it in
  /// none: no choice, or a version without the split. A record of the line
  /// that holds no value of the number is behind none of its split cells.
  List<String> splitRecordIds(SummaryRow line, String path, String option) => [
        for (final id in line.recordIds)
          if (switch (_sumOf(_factsById[id]?.values[path])) {
            final SplitSums split => split.sums.containsKey(option),
            num() => option.isEmpty,
            _ => false,
          })
            id,
      ];

  late final Map<String, RecordFacts> _factsById = {
    for (final record in facts) record.id: record,
  };

  /// A record's sum of a number, without the values of the fields it is
  /// not added across.
  static Object? _sumOf(Object? value) =>
      value is NotAddedAcrossSum ? value.sum : value;

  /// The numbers outside every repeat split by a choice that is one of
  /// [keys]: each number's path, with its choice's path. Such a number has
  /// one column, never added across the choice's options.
  Map<String, String> _unsplit(Iterable<SummaryKey> keys) {
    final keyed = {for (final key in keys) key.field?.path};
    return {
      for (final column in layout.values)
        if (column.splitField case final choice?
            when keyed.contains(choice.path))
          column.path: choice.path,
    };
  }

  /// A record's value of a number split in the pass by its record's
  /// [choice] (a [SplitSums] of one option), as a sum not added across
  /// that choice.
  static Object? _withoutSplit(Object? value, String choice) {
    NotAddedAcrossSum unsplit(SplitSums split, Map<String, String> across) =>
        NotAddedAcrossSum(split.sums.values.single,
            {choice: split.sums.keys.single, ...across});
    return switch (value) {
      NotAddedAcrossSum(sum: final SplitSums split, :final across) =>
        unsplit(split, across),
      final SplitSums split => unsplit(split, const {}),
      _ => value,
    };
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

  /// The level-1 groups of [groupBy] over the records [filter] keeps, each
  /// with its level-2 lines of [thenBy] when it is set and is not
  /// [groupBy], and their totals.
  ///
  /// A [search] keeps the lines whose label or code holds every word of
  /// it, folded as the app's searches fold names, or whose header line's
  /// does; a header line and the totals are then its kept lines' only.
  FormSummary build({
    required SummaryKey groupBy,
    SummaryKey? thenBy,
    SummaryFilter filter = const SummaryFilter(),
    String search = '',
  }) {
    final level2 = thenBy == groupBy ? null : thenBy;
    final kept = facts.where((record) => _keeps(filter, record)).toList();
    final unsplit = _unsplit([groupBy, if (level2 != null) level2]);
    final grouped = <String, (GroupValue, List<RecordFacts>)>{};
    for (final record in kept) {
      final value = valueOf(groupBy, record);
      grouped.putIfAbsent(value.id, () => (value, [])).$2.add(record);
    }
    final terms = SearchFolding.queryTerms(search);
    bool matches(GroupValue value) =>
        terms.isEmpty ||
        SearchFolding.matches(
            SearchFolding.fold('${value.label} ${value.code ?? ''}'), terms);

    final groups = <SummaryGroup>[];
    final shown = <RecordFacts>[];
    for (final (value, records) in grouped.values) {
      if (level2 == null) {
        if (!matches(value)) continue;
        groups.add(SummaryGroup(_rowOf(value, records, unsplit)));
        shown.addAll(records);
        continue;
      }
      final byLine = <String, (GroupValue, List<RecordFacts>)>{};
      for (final record in records) {
        final line = valueOf(level2, record);
        byLine.putIfAbsent(line.id, () => (line, [])).$2.add(record);
      }
      final header = matches(value);
      final lines = [
        for (final (line, lineRecords) in byLine.values)
          if (header || matches(line)) (line, lineRecords),
      ]..sort((a, b) => GroupValue.compare(a.$1, b.$1));
      if (lines.isEmpty) continue;
      final groupRecords = header
          ? records
          : [for (final (_, lineRecords) in lines) ...lineRecords];
      groups.add(SummaryGroup(_rowOf(value, groupRecords, unsplit), [
        for (final (line, lineRecords) in lines)
          _rowOf(line, lineRecords, unsplit),
      ]));
      shown.addAll(groupRecords);
    }
    // The form's places (where a new record of it can be made) without a
    // kept record, as empty groups; only the place a filter names, and none
    // under a filter on a team (an empty place names no team).
    final place = filter.keyValues[SummaryKey.orgUnit.id];
    if (groupBy.kind == SummaryKeyKind.orgUnit &&
        !filter.keyValues.containsKey(SummaryKey.team.id)) {
      for (final own in labels.formPlaces.values) {
        if (grouped.containsKey(own.orgUnit)) continue;
        if (place != null && own.orgUnit != place) continue;
        final value = _orgUnitValue(own);
        if (matches(value)) groups.add(SummaryGroup(SummaryRow(group: value)));
      }
    }
    groups.sort((a, b) => GroupValue.compare(a.line.group, b.line.group));
    return FormSummary(
      groups: groups,
      totals: _rowOf(const GroupValue(id: '*', label: ''),
          terms.isEmpty ? kept : shown, unsplit),
    );
  }

  bool _keeps(SummaryFilter filter, RecordFacts record) {
    if (!filter.keepsState(record.state)) return false;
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
        return _teamValue(place.team, place.teamCode);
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
        placeName: place.orgUnitName,
        sortText: '${place.orgUnitCode ?? ''} ${place.orgUnitLabel}',
      );

  static const _unknownOrder = 1 << 30;

  /// A team, named by its code ([teamLabelOf]), in its place among the
  /// teams by code ([_teamOrder]).
  GroupValue _teamValue(String id, String? code) => GroupValue(
        id: id,
        label: teamLabelOf(code),
        order: _teamOrder[code?.trim() ?? '']!,
      );

  /// Each team code the summary's labels hold (the records' assignments'
  /// teams, a Team field's teams), by its place among them in natural
  /// order ([compareTeamCodes]: 7, 8, 10, 70): what a team's value sorts
  /// by, as an option's sorts by its place in its option set.
  late final Map<String, int> _teamOrder = {
    for (final (order, code) in {
      for (final place in labels.places.values) place.teamCode?.trim() ?? '',
      for (final code in labels.teamCodes.values) code.trim(),
    }.sorted(compareTeamCodes).indexed)
      code: order,
  };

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
        return labels.teamCodes.containsKey(text)
            ? _teamValue(text, labels.teamCodes[text])
            : GroupValue(id: text, label: text, order: _unknownOrder);
      case ValueType.OrganisationUnit:
        return GroupValue(
            id: text,
            label: labels.orgUnits[text] ?? text,
            code: labels.orgUnitCodes[text],
            placeName: labels.orgUnits[text] ?? text);
      default:
        return GroupValue(id: text, label: text);
    }
  }

  /// The line of [group] over [records]. A number of [unsplit] is added
  /// up as one column, not added across its choice.
  SummaryRow _rowOf(
    GroupValue group,
    List<RecordFacts> records, [
    Map<String, String> unsplit = const {},
  ]) {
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
            [
              for (final record in records)
                if (unsplit[column.path] case final choice?)
                  _withoutSplit(record.values[column.path], choice)
                else
                  record.values[column.path],
            ],
            failsSafe: column.failsSafe,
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
///
/// A sum is held back ([HeldBack]) where it would mean nothing: in every
/// line when the number [failsSafe]; where the records' values of a field
/// the number is not added across differ ([NotAddedAcrossSum]), the line,
/// or for a split each option apart ([SplitSumsHeldBack]).
Object? combineValues(
  SummaryValueKind kind,
  Iterable<Object?> values, {
  bool failsSafe = false,
}) {
  switch (kind) {
    case SummaryValueKind.sum:
      if (failsSafe) {
        return values.any((v) => v != null) ? HeldBack.failSafe : null;
      }
      final declared = values.whereType<NotAddedAcrossSum>().toList();
      if (declared.isNotEmpty) return _combineNotAddedAcross(declared);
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

/// The sum of [records]' values of a number not added across fields, held
/// back where their values of one of those fields differ; a split's each
/// option apart, its records compared among themselves.
Object _combineNotAddedAcross(List<NotAddedAcrossSum> records) {
  Set<String> mixed(Iterable<NotAddedAcrossSum> records) {
    final first = records.first.across;
    return {
      for (final MapEntry(key: field, :value) in first.entries)
        if (records.any((r) => r.across[field] != value)) field,
    };
  }

  final splits = records.map((r) => r.sum).whereType<SplitSums>();
  if (splits.isEmpty) {
    final fields = mixed(records);
    return fields.isEmpty
        ? FormDataAggregator.exactSum(records.map((r) => r.sum as num))
        : HeldBack(fields);
  }
  // Each option apart. A record on a version without the split adds its
  // plain sum to no option, as a split alone does.
  final byOption = <String, List<(num, NotAddedAcrossSum)>>{};
  for (final record in records) {
    switch (record.sum) {
      case SplitSums(:final sums):
        for (final MapEntry(key: option, value: sum) in sums.entries) {
          byOption.putIfAbsent(option, () => []).add((sum, record));
        }
      case final num sum:
        byOption.putIfAbsent('', () => []).add((sum, record));
    }
  }
  final sums = <String, num>{};
  final heldBack = <String, HeldBack>{};
  for (final MapEntry(key: option, value: parts) in byOption.entries) {
    final fields = mixed(parts.map((p) => p.$2));
    if (fields.isEmpty) {
      sums[option] = FormDataAggregator.exactSum(parts.map((p) => p.$1));
    } else {
      heldBack[option] = HeldBack(fields);
    }
  }
  final optionSet = splits.first.optionSet;
  return heldBack.isEmpty
      ? SplitSums(sums: sums, optionSet: optionSet)
      : SplitSumsHeldBack(sums: sums, optionSet: optionSet, heldBack: heldBack);
}

/// [rows] sorted by [column]. The places with records come first, then the
/// form's empty places, each part sorted the same way: at 2,000 places the
/// few with records would otherwise hide among pages of empty ones. A row
/// with no value in the column comes last of its part either way, a
/// held-back value too; equal rows keep the group order.
List<SummaryRow> sortSummaryRows(
  List<SummaryRow> rows,
  SummaryColumn column, {
  required bool ascending,
}) =>
    rows.sorted(_rowOrder(column, ascending: ascending));

/// [groups] sorted by [column] as [sortSummaryRows] sorts their lines: the
/// level-1 groups only, by their (header) lines; each group's level-2
/// lines keep their key's order.
List<SummaryGroup> sortSummaryGroups(
  List<SummaryGroup> groups,
  SummaryColumn column, {
  required bool ascending,
}) {
  final order = _rowOrder(column, ascending: ascending);
  return groups.sorted((a, b) => order(a.line, b.line));
}

/// Page [page] of [groups], [perPage] level-1 groups a page, and the number
/// of pages: a page holds whole groups, so a header line is always on the
/// page with its lines. A page past the last is the last.
({List<SummaryGroup> groups, int page, int pages}) summaryPage(
  List<SummaryGroup> groups, {
  required int page,
  required int perPage,
}) {
  final pages = groups.isEmpty ? 1 : (groups.length + perPage - 1) ~/ perPage;
  final shown = page.clamp(0, pages - 1);
  final first = shown * perPage;
  return (
    groups: groups.sublist(first, (first + perPage).clamp(0, groups.length)),
    page: shown,
    pages: pages,
  );
}

/// The order [sortSummaryRows] sorts lines in.
int Function(SummaryRow, SummaryRow) _rowOrder(
  SummaryColumn column, {
  required bool ascending,
}) {
  final sign = ascending ? 1 : -1;
  int byGroup(SummaryRow a, SummaryRow b) =>
      GroupValue.compare(a.group, b.group);
  int Function(SummaryRow, SummaryRow) withRecordsFirst(
          int Function(SummaryRow, SummaryRow) by) =>
      (a, b) => a.isEmpty != b.isEmpty ? (a.isEmpty ? 1 : -1) : by(a, b);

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
