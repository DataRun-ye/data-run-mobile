import 'package:datarunmobile/database/shared/submission_status.dart';
import 'package:datarunmobile/database/shared/submissions_filter.dart';
import 'package:datarunmobile/features/form_summary/application/form_summary.dart';
import 'package:equatable/equatable.dart';
import 'package:fast_immutable_collections/fast_immutable_collections.dart';

/// What a person chose on a form's summary: how its rows are grouped and
/// sorted, which records it keeps, and a search over its rows. One value,
/// compared whole: the rows are built again only when it changes.
class SummaryChoices with EquatableMixin {
  const SummaryChoices({
    required this.groupBy,
    this.sortColumn = SummaryColumn.group,
    this.ascending = true,
    this.states = const ISetConst({}),
    this.band,
    this.keyValues = const IMapConst({}),
    this.search = '',
  });

  /// Grouped by village, sorted by the group, every record, no search.
  static final defaults = SummaryChoices(groupBy: SummaryKey.village.id);

  /// The id of the key the rows are grouped by.
  final String groupBy;
  final SummaryColumn sortColumn;
  final bool ascending;

  /// The states kept; none chosen keeps every state.
  final ISet<InstanceSyncStatus> states;

  /// The entry days kept; null keeps any day.
  final DateFilterBand? band;

  /// A group key's value a record must hold, by the key's id.
  final IMap<String, String> keyValues;

  /// The search over the rows' labels and codes.
  final String search;

  SummaryChoices copyWith({
    String? groupBy,
    SummaryColumn? sortColumn,
    bool? ascending,
    ISet<InstanceSyncStatus>? states,
    DateFilterBand? Function()? band,
    IMap<String, String>? keyValues,
    String? search,
  }) =>
      SummaryChoices(
        groupBy: groupBy ?? this.groupBy,
        sortColumn: sortColumn ?? this.sortColumn,
        ascending: ascending ?? this.ascending,
        states: states ?? this.states,
        band: band != null ? band() : this.band,
        keyValues: keyValues ?? this.keyValues,
        search: search ?? this.search,
      );

  @override
  List<Object?> get props =>
      [groupBy, sortColumn, ascending, states, band, keyValues, search];
}
