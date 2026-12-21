import 'package:datarunmobile/commons/custom_widgets/day_band_label.dart';
import 'package:datarunmobile/commons/custom_widgets/status_badge.dart';
import 'package:datarunmobile/database/shared/submission_status.dart';
import 'package:datarunmobile/features/data_instance/application/table.providers.dart';
import 'package:datarunmobile/commons/custom_widgets/filter_button.dart';
import 'package:datarunmobile/generated/l10n.dart';
import 'package:fast_immutable_collections/fast_immutable_collections.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

class FilterBar extends ConsumerWidget {
  FilterBar({
    super.key,
    required this.formId,
    this.assignmentId,
    this.recordIds,
  });

  final String formId;
  final String? assignmentId;
  final ISet<String>? recordIds;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final filter = ref.watch(
        dataInstanceFilterProvider(
            formId: formId, assignmentId: assignmentId, recordIds: recordIds));
    final List<Widget> filterChips = [];

    // Each state kept, by its icon and its word, in the display order; its
    // ✕ lets it go. (A lazy map built none before: the footer never showed
    // the states kept.)
    for (final status in InstanceSyncStatus.displayOrder) {
      if (!filter.syncStates.contains(status)) continue;
      filterChips.add(Chip(
        label: StatusBadge(state: status, showWord: true, tooltip: false),
        deleteIcon: const Icon(Icons.close),
        onDeleted: () {
          ref
              .read(dataInstanceFilterProvider(
                      formId: formId,
                      assignmentId: assignmentId,
                      recordIds: recordIds)
                  .notifier)
              .toggleSyncStatus(status);
        },
      ));
    }

    // Date Range Chip
    if (filter.dateFilterBand != null) {
      filterChips.add(Chip(
        label: Text(dayBandLabel(filter.dateFilterBand)),
        deleteIcon: const Icon(Icons.close),
        onDeleted: () {
          ref
              .read(dataInstanceFilterProvider(
                        formId: formId,
                        assignmentId: assignmentId,
                        recordIds: recordIds)
                  .notifier)
              .toggleDateBand(null);
        },
      ));
    }

    if (filter.includeDeleted) {
      filterChips.add(Chip(
        label: Text(S.of(context).includeDeleted),
        deleteIcon: const Icon(Icons.close),
        onDeleted: () {
          ref
              .read(dataInstanceFilterProvider(
                        formId: formId,
                        assignmentId: assignmentId,
                        recordIds: recordIds)
                  .notifier)
              .toggleIncludeDeleted(false);
        },
      ));
    }

    return Wrap(
      spacing: 8,
      children: [
        ...filterChips,
        // The app's one filter button: its drawer holds the filters.
        FilterButton(
          count: filter.filterCount,
          tooltip: S.of(context).filters,
          onPressed: () => Scaffold.of(context).openEndDrawer(),
        ),
      ],
    );
  }
}
