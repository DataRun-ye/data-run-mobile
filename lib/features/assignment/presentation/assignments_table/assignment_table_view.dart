import 'package:datarunmobile/database/shared/assignment_model.dart';
import 'package:data_table_2/data_table_2.dart';
import 'package:datarunmobile/commons/custom_widgets/async_value.widget.dart';
import 'package:datarunmobile/features/assignment/application/assignment_filter.provider.dart';
import 'package:datarunmobile/features/assignment/presentation/assignments_table/org_unit_display.dart';
import 'package:datarunmobile/features/assignment/presentation/assignments_table/team_display.dart';
import 'package:datarunmobile/features/assignment_detail/presentation/assignment_detail_page.dart';
import 'package:datarunmobile/features/sync_badges/sync_status_badges_view.dart';
import 'package:datarunmobile/generated/l10n.dart';
import 'package:flutter/material.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';

const double _smallPhoneWidth = 320;

class AssignmentTableView extends HookConsumerWidget {
  AssignmentTableView({
    super.key,
    required this.activityId,
    required this.onViewDetails,
  });

  final String activityId;
  final void Function(AssignmentModel) onViewDetails;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final assignmentsAsync = ref.watch(filterAssignmentsProvider(activityId));
    final searchQuery = ref.watch(filterQueryProvider).searchQuery;
    return AsyncValueWidget(
      value: assignmentsAsync,
      valueBuilder: (assignments) {
        final assignmentsMap = Map<String, AssignmentModel>.fromIterable(
            assignments,
            key: (assignment) => assignment.id,
            value: (assignment) =>
                assignments.firstWhere((a) => a.id == assignment.id));
        return _buildTable(context, assignmentsMap, searchQuery);
      },
    );
  }

  Widget _buildTable(BuildContext context,
      Map<String, AssignmentModel> assignments, String searchQuery) {
    final cols = <DataColumn>[
      DataColumn2(label: Text(S.current.openNewForm), fixedWidth: 64),
      DataColumn2(label: Text(S.current.synced), size: ColumnSize.M),
      DataColumn2(label: Text(S.current.entity), size: ColumnSize.L),
      DataColumn2(label: Text(S.current.team), size: ColumnSize.S),
    ];

    return DataTable2(
      // The table fits the screen down to a small phone (320 dp wide), so
      // every column, the team included, shows without scrolling sideways.
      minWidth: _smallPhoneWidth,
      columnSpacing: 12,
      horizontalMargin: 12,
      // Room for a village name over three lines, and a team code over two.
      dataRowHeight: 64,
      isVerticalScrollBarVisible: true,
      isHorizontalScrollBarVisible: true,
      showBottomBorder: true,
      showCheckboxColumn: false,
      columns: cols,
      rows: assignments.values
          .map((assignment) => DataRow(
                // color: WidgetStateProperty.resolveWith<Color?>(
                //   (Set<WidgetState> states) {
                //     return statusColor(assignment.status);
                //   },
                // ),
                cells: <DataCell>[
                  DataCell(IconButton(
                      visualDensity: VisualDensity.comfortable,
                      onPressed: assignment.availableForms.isNotEmpty
                          ? () async {
                              await showFormSelectionBottomSheet(
                                  context, assignment.id);
                            }
                          : null,
                      icon: const Icon(Icons.document_scanner),
                      // label: Text(S.of(context).openNewForm),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Theme.of(context).colorScheme.primary,
                        foregroundColor:
                            Theme.of(context).colorScheme.onPrimary,
                        shadowColor: Theme.of(context).colorScheme.shadow,
                        padding: const EdgeInsets.symmetric(
                            horizontal: 16.0, vertical: 12.0),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(8.0),
                        ),
                      ))),
                  DataCell(
                    SyncStatusBadgesView(assignmentId: assignment.id),
                  ),
                  DataCell(OrgUnitDisplay(
                      orgUnit: assignment.orgUnit, highlightText: searchQuery)),
                  DataCell(TeamDisplay(team: assignment.team, size: 20)),
                ],
                onSelectChanged: (_) => onViewDetails(assignment),
              ))
          .toList(),
    );
  }
}
