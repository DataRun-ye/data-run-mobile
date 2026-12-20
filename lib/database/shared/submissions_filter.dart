import 'package:datarunmobile/database/shared/submission_status.dart';
import 'package:equatable/equatable.dart';
import 'package:fast_immutable_collections/fast_immutable_collections.dart';

enum DateFilterBand {
  today,
  lastThreeDays,
  thisWeek,
  thisMonth,
  lastThreeMonths,
  thisYear
}

class SubmissionsFilter with EquatableMixin {
  /// current sort column
  final String formId;
  final String? assignmentId;

  //
  final String? searchTerm;
  final Set<InstanceSyncStatus> syncStates;
  final bool includeDeleted;
  final DateFilterBand? dateFilterBand;

  /// Only these records, when given: the records behind a summary row.
  final ISet<String>? recordIds;

  /// With [recordIds], also the records made from this instant on: those
  /// added from the table of the given records.
  final DateTime? addedSince;

  const SubmissionsFilter({
    required this.formId,
    this.assignmentId,
    this.searchTerm,
    this.includeDeleted = false,
    this.dateFilterBand,
    this.syncStates = const {},
    this.recordIds,
    this.addedSince,
  });

  SubmissionsFilter toggleDateBand(DateFilterBand? band) {
    return SubmissionsFilter(
      formId: formId,
      assignmentId: assignmentId,
      searchTerm: searchTerm,
      syncStates: syncStates,
      dateFilterBand: band,
      includeDeleted: includeDeleted,
      recordIds: recordIds,
      addedSince: addedSince,
    );
  }

  int get filterCount {
    final filters = [
      syncStates.isNotEmpty ? 1 : 0,
      dateFilterBand != null ? 1 : 0,
      includeDeleted ? 1 : 0,
    ];
    return filters.where((f) => f != 0).length;
  }

  SubmissionsFilter copyWith({
    String? formId,
    String? assignmentId,
    String? searchTerm,
    Set<InstanceSyncStatus>? syncStates,
    DateFilterBand? dateFilterBand,
    bool? includeDeleted,
    DateTime? addedSince,
  }) {
    return SubmissionsFilter(
      formId: formId ?? this.formId,
      assignmentId: assignmentId ?? this.assignmentId,
      searchTerm: searchTerm ?? this.searchTerm,
      syncStates: syncStates ?? this.syncStates,
      includeDeleted: includeDeleted ?? this.includeDeleted,
      dateFilterBand: dateFilterBand ?? this.dateFilterBand,
      recordIds: recordIds,
      addedSince: addedSince ?? this.addedSince,
    );
  }

  @override
  List<Object?> get props => [
        formId,
        assignmentId,
        searchTerm,
        syncStates,
        dateFilterBand,
        includeDeleted,
        recordIds,
        addedSince,
      ];
}
