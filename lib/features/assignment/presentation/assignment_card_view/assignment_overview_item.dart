import 'package:datarunmobile/database/shared/assignment_model.dart';
import 'package:datarunmobile/commons/custom_widgets/copy_to_clipboard.dart';
import 'package:datarunmobile/commons/custom_widgets/highlighted_by_value_label.dart';
import 'package:datarunmobile/commons/custom_widgets/highlighted_label_with_icon.dart';
import 'package:datarunmobile/features/assignment/application/assignment_filter.provider.dart';
import 'package:datarunmobile/features/assignment_detail/presentation/assignment_detail_page.dart';
import 'package:datarunmobile/features/sync_badges/sync_status_badges_view.dart';
import 'package:datarunmobile/generated/l10n.dart';
import 'package:datarunmobile/data/record_placement.dart' show teamLabelOf;
import 'package:flutter/material.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';

class AssignmentOverviewItem extends ConsumerWidget {
  const AssignmentOverviewItem({
    super.key,
    required this.activityId,
    required this.assignment,
    required this.onViewDetails,
  });

  final String activityId;
  final AssignmentModel assignment;
  final void Function(AssignmentModel assignment) onViewDetails;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final searchQuery =
        ref.watch(filterQueryProvider.select((value) => value.searchQuery));
    return Card(
      margin: const EdgeInsets.all(16.0),
      elevation: 3,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // CardHeaderRow(),
            // const SizedBox(height: 8),
            _buildEntityInfo(assignment, searchQuery, context),
            const SizedBox(height: 4),
            _buildTeamInfo(assignment, context),
            const SizedBox(height: 8),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                // Many states wrap onto a second line rather than push
                // the details button off a narrow card.
                Flexible(
                  child: AssignmentSyncStatusBadges(
                    activityId: activityId,
                    assignmentId: assignment.id,
                  ),
                ),
                _buildActionButtons(context, assignment),
              ],
            ),
            const SizedBox(height: 8),
            const Divider(height: 5.0),
            const SizedBox(height: 4),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Tooltip(
                  message: S.of(context).openNewForm,
                  child: IconButton(
                    visualDensity: VisualDensity.standard,
                    onPressed: assignment.addableFormCount > 0
                        ? () async {
                            await showFormSelectionBottomSheet(
                                context, assignment.id);
                          }
                        : null,
                    // enableFeedback: true,
                    icon: const Icon(Icons.document_scanner),
                    // label: Text(S.of(context).openNewForm),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Theme.of(context).colorScheme.primary,
                      foregroundColor: Theme.of(context).colorScheme.onPrimary,
                      shadowColor: Theme.of(context).colorScheme.shadow,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(7),
                      ),
                      padding: const EdgeInsets.symmetric(
                          horizontal: 12.0, vertical: 10.0),
                    ),
                  ),
                ),
                Flexible(
                  child: CardHeaderRow(
                    assignment: assignment,
                    showIcon: false,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildEntityInfo(
      AssignmentModel assignment, String searchQuery, BuildContext context) {
    return CopyToClipboard(
      value: assignment.orgUnit.code,
      children: [
        const Icon(Icons.location_on),
        const SizedBox(width: 4),
        HighlightedByValueLabel(
            '${assignment.orgUnit.code ?? ''}: ${assignment.orgUnit.name}',
            searchQuery,
            style: TextStyle(color: Theme.of(context).colorScheme.onSurface)),
      ],
    );
  }

  /// A supervisor also sees his teams' assignments: the team tells them apart.
  Widget _buildTeamInfo(AssignmentModel assignment, BuildContext context) {
    return Row(
      children: [
        const Icon(Icons.group, size: 18),
        const SizedBox(width: 4),
        Flexible(
          child: Text(
            teamLabelOf(assignment.team.code),
            overflow: TextOverflow.ellipsis,
          ),
        ),
      ],
    );
  }

  Widget _buildActionButtons(BuildContext context, AssignmentModel assignment) {
    return OverflowBar(
      spacing: 8,
      overflowSpacing: 8,
      overflowAlignment: OverflowBarAlignment.start,
      children: [
        TextButton.icon(
          onPressed: () => onViewDetails.call(assignment),
          icon: const Icon(Icons.info_outline),
          label: Text(S.of(context).viewDetails),
        ),
      ],
    );
  }
}

class CardHeaderRow extends ConsumerWidget {
  const CardHeaderRow({
    required this.assignment,
    this.showIcon = true,
  });

  final AssignmentModel assignment;
  final bool showIcon;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final searchQuery =
        ref.watch(filterQueryProvider.select((value) => value.searchQuery));
    final available = assignment.availableFormCount;
    final granted = assignment.formCount;

    return HighlightedLabelWithIcon(
      showIcon ? Icons.document_scanner : null,
      available == granted
          ? '(${S.of(context).form(available)})'
          : '($available/${S.of(context).form(granted)})',
      searchQuery,
    );
  }
}
