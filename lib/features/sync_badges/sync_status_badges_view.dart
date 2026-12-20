import 'package:datarunmobile/app/di/injection.dart';
import 'package:datarunmobile/database/app_database.dart';
import 'package:datarunmobile/database/shared/submission_sync_status_model.dart';
import 'package:datarunmobile/database/shared/submission_status.dart';
import 'package:datarunmobile/features/form_submission/presentation/widgets/status_icon.dart';
import 'package:fast_immutable_collections/fast_immutable_collections.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

typedef _SyncBadgeScope = ({
  String? formId,
  String? assignmentId,
  String? submissionId,
});

final _syncStatusBadgesProvider = StreamProvider.autoDispose
    .family<List<SubmissionSyncStatusModel>, _SyncBadgeScope>((ref, scope) {
  return appLocator<AppDatabase>()
      .dataInstancesDao
      .selectStatusByLevel(
        formId: scope.formId,
        assignmentId: scope.assignmentId,
        submissionId: scope.submissionId,
      )
      .watch();
});

/// The state counts of every assignment of an activity, by assignment, in
/// the display order: one watched statement for the whole list, however
/// many rows it shows.
final assignmentStatusCountsProvider = StreamProvider.autoDispose
    .family<Map<String, IList<SubmissionSyncStatusModel>>, String>(
        (ref, activityId) {
  return appLocator<AppDatabase>()
      .dataInstancesDao
      .selectStatusByAssignment(activityId)
      .watch()
      .map((rows) {
    final byAssignment = <String, List<SubmissionSyncStatusModel>>{};
    for (final row in rows) {
      byAssignment.putIfAbsent(row.assignment, () => []).add(
          SubmissionSyncStatusModel(syncState: row.state, count: row.count));
    }
    return {
      for (final MapEntry(key: assignment, value: counts)
          in byAssignment.entries)
        assignment: inDisplayOrder(counts),
    };
  });
});

/// [counts] in [InstanceSyncStatus.displayOrder], those of zero left out.
IList<SubmissionSyncStatusModel> inDisplayOrder(
        Iterable<SubmissionSyncStatusModel> counts) =>
    counts.where((item) => item.count > 0).toIList().sort((a, b) =>
        InstanceSyncStatus.displayOrder
            .indexOf(a.syncState)
            .compareTo(InstanceSyncStatus.displayOrder.indexOf(b.syncState)));

/// The states of the records of a form, an assignment or one record, read
/// by their own watched statement.
class SyncStatusBadgesView extends ConsumerWidget {
  const SyncStatusBadgesView({
    super.key,
    this.formId,
    this.assignmentId,
    this.submissionId,
    this.showCount = true,
  });

  final String? formId;
  final String? assignmentId;
  final String? submissionId;
  final bool showCount;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final badges = ref.watch(_syncStatusBadgesProvider((
      formId: formId,
      assignmentId: assignmentId,
      submissionId: submissionId,
    )));

    return badges.when(
      loading: () => const _BadgesLoading(),
      error: (_, __) => const SizedBox.shrink(),
      data: (items) => SyncStatusBadges(
        counts: inDisplayOrder(items),
        submissionId: submissionId,
        showCount: showCount,
      ),
    );
  }
}

/// The states of an assignment's records, from the one statement that
/// counts them for every assignment of its activity.
class AssignmentSyncStatusBadges extends ConsumerWidget {
  const AssignmentSyncStatusBadges({
    super.key,
    required this.activityId,
    required this.assignmentId,
  });

  final String activityId;
  final String assignmentId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // Rebuilt only when this assignment's counts change.
    final counts = ref.watch(assignmentStatusCountsProvider(activityId).select(
        (counts) => counts.whenData((byAssignment) =>
            byAssignment[assignmentId] ??
            const IListConst<SubmissionSyncStatusModel>([]))));

    return counts.when(
      loading: () => const _BadgesLoading(),
      error: (_, __) => const SizedBox.shrink(),
      data: (items) => SyncStatusBadges(counts: items),
    );
  }
}

class _BadgesLoading extends StatelessWidget {
  const _BadgesLoading();

  @override
  Widget build(BuildContext context) => const SizedBox.square(
        key: ValueKey('sync-status-badges-loading'),
        dimension: 24,
        child: CircularProgressIndicator(strokeWidth: 2),
      );
}

/// Each state's icon with its count, in the order given.
class SyncStatusBadges extends StatelessWidget {
  const SyncStatusBadges({
    super.key,
    required this.counts,
    this.submissionId,
    this.showCount = true,
  });

  final IList<SubmissionSyncStatusModel> counts;
  final String? submissionId;
  final bool showCount;

  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: 2,
      runSpacing: 2,
      children: [
        for (final item in counts)
          if (item.count > 0)
            _SyncStatusBadge(
              submissionId: submissionId,
              syncStatus: item.syncState,
              count: item.count,
              showCount: showCount,
            ),
      ],
    );
  }
}

class _SyncStatusBadge extends StatelessWidget {
  const _SyncStatusBadge({
    required this.syncStatus,
    required this.count,
    this.submissionId,
    this.showCount = true,
  });

  final String? submissionId;
  final InstanceSyncStatus syncStatus;
  final bool showCount;
  final int count;

  @override
  Widget build(BuildContext context) {
    final child = showCount
        ? Column(children: [
            StatusIcon(
                key: ValueKey('${submissionId}_${syncStatus.name}'),
                syncState: syncStatus),
            const SizedBox(width: 4),
            Text('$count', style: Theme.of(context).textTheme.bodyMedium)
          ])
        : StatusIcon(syncState: syncStatus);
    return Padding(
        padding: const EdgeInsets.only(left: 8.0, right: 2.0), child: child);
  }
}
