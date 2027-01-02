import 'package:datarunmobile/database/shared/submission_status.dart';
import 'package:datarunmobile/features/form_summary/application/form_summary.dart';
import 'package:equatable/equatable.dart';
import 'package:fast_immutable_collections/fast_immutable_collections.dart';

/// What a person chose on a form's summary: how its rows are grouped and
/// sorted, which records it keeps, and a search over its rows. One value,
/// compared whole: the rows are built again only when it changes.
class SummaryChoices with EquatableMixin {
  const SummaryChoices({
    required this.groupBy,
    this.thenBy,
    this.sortColumn = SummaryColumn.group,
    this.ascending = true,
    this.states = const ISetConst({}),
    this.keyValues = const IMapConst({}),
    this.search = '',
  });

  /// Grouped by place, sorted by the group, every record, no search.
  static final defaults = SummaryChoices(groupBy: SummaryKey.orgUnit.id);

  /// The id of the level-1 key: the key the rows are grouped by.
  final String groupBy;

  /// The id of the level-2 key, each level-1 group's lines; null for none.
  /// Set or removed with [withThenBy], apart from [groupBy].
  final String? thenBy;
  final SummaryColumn sortColumn;
  final bool ascending;

  /// The states kept; none chosen keeps every state.
  final ISet<InstanceSyncStatus> states;

  /// A group key's value a record must hold, by the key's id.
  final IMap<String, String> keyValues;

  /// The search over the rows' labels and codes.
  final String search;

  SummaryChoices copyWith({
    String? groupBy,
    SummaryColumn? sortColumn,
    bool? ascending,
    ISet<InstanceSyncStatus>? states,
    IMap<String, String>? keyValues,
    String? search,
  }) =>
      SummaryChoices(
        groupBy: groupBy ?? this.groupBy,
        thenBy: thenBy,
        sortColumn: sortColumn ?? this.sortColumn,
        ascending: ascending ?? this.ascending,
        states: states ?? this.states,
        keyValues: keyValues ?? this.keyValues,
        search: search ?? this.search,
      );

  /// These choices with [keyId] as the level-2 key, or with none when
  /// null.
  SummaryChoices withThenBy(String? keyId) => SummaryChoices(
        groupBy: groupBy,
        thenBy: keyId,
        sortColumn: sortColumn,
        ascending: ascending,
        states: states,
        keyValues: keyValues,
        search: search,
      );

  /// The keys these choices name, among [source]'s. Level 1 falls back to
  /// the first key when the form no longer offers the kept one, as the
  /// summary has done since 6.1.0. Level 2 is none when the form no longer
  /// offers it or it is level 1's key: one key then groups the summary.
  ({SummaryKey groupBy, SummaryKey? thenBy}) keysIn(SummarySource source) {
    final level1 = source.keyOf(groupBy) ?? source.keys.first;
    final level2 = switch (thenBy) {
      final id? => source.keyOf(id),
      null => null,
    };
    return (groupBy: level1, thenBy: level2 == level1 ? null : level2);
  }

  @override
  List<Object?> get props =>
      [groupBy, thenBy, sortColumn, ascending, states, keyValues, search];
}
