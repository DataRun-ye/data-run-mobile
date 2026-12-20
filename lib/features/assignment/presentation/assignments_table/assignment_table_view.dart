import 'package:data_table_2/data_table_2.dart';
import 'package:datarunmobile/commons/custom_widgets/async_value.widget.dart';
import 'package:datarunmobile/database/shared/assignment_model.dart';
import 'package:datarunmobile/features/assignment/application/assignment_filter.provider.dart';
import 'package:datarunmobile/features/assignment/presentation/assignments_table/org_unit_display.dart';
import 'package:datarunmobile/features/assignment/presentation/assignments_table/team_display.dart';
import 'package:datarunmobile/features/assignment_detail/presentation/assignment_detail_page.dart';
import 'package:datarunmobile/features/sync_badges/sync_status_badges_view.dart';
import 'package:datarunmobile/generated/l10n.dart';
import 'package:flutter/material.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';

const double _smallPhoneWidth = 320;

/// The activity's assignments as a table, one page of rows at a time: an
/// activity can hold thousands of assignments, and only the page shown is
/// built.
class AssignmentTableView extends ConsumerStatefulWidget {
  const AssignmentTableView({
    super.key,
    required this.activityId,
    required this.onViewDetails,
  });

  final String activityId;
  final void Function(AssignmentModel) onViewDetails;

  @override
  ConsumerState<AssignmentTableView> createState() =>
      _AssignmentTableViewState();
}

class _AssignmentTableViewState extends ConsumerState<AssignmentTableView> {
  final _paginator = PaginatorController();
  late final _rows = _AssignmentRows(
    activityId: widget.activityId,
    onViewDetails: (assignment) => widget.onViewDetails(assignment),
  );
  int _rowsPerPage = 20;

  @override
  void initState() {
    super.initState();
    // The rows change when the list or its search does; the table then
    // starts again from the first page.
    ref.listenManual<AsyncValue<List<AssignmentModel>>>(
      filterAssignmentsProvider(widget.activityId),
      (_, next) {
        final assignments = next.value;
        if (assignments == null) return;
        _rows.show(assignments, ref.read(filterQueryProvider).searchQuery);
        if (_paginator.isAttached && _paginator.currentRowIndex != 0) {
          _paginator.goToFirstPage();
        }
      },
      fireImmediately: true,
    );
  }

  @override
  void dispose() {
    _paginator.dispose();
    _rows.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AsyncValueWidget(
      value: ref.watch(filterAssignmentsProvider(widget.activityId)),
      valueBuilder: (_) => PaginatedDataTable2(
        controller: _paginator,
        source: _rows,
        columns: [
          DataColumn2(label: Text(S.current.openNewForm), fixedWidth: 64),
          DataColumn2(label: Text(S.current.synced), size: ColumnSize.M),
          DataColumn2(label: Text(S.current.entity), size: ColumnSize.L),
          DataColumn2(label: Text(S.current.team), size: ColumnSize.S),
        ],
        rowsPerPage: _rowsPerPage,
        availableRowsPerPage: const [10, 20, 50],
        onRowsPerPageChanged: (rows) {
          if (rows != null) setState(() => _rowsPerPage = rows);
        },
        // The table fits the screen down to a small phone (320 dp wide), so
        // every column, the team included, shows without scrolling sideways.
        minWidth: _smallPhoneWidth,
        columnSpacing: 12,
        horizontalMargin: 12,
        // Room for a village name over three lines, and a team code over
        // two.
        dataRowHeight: 64,
        isVerticalScrollBarVisible: true,
        isHorizontalScrollBarVisible: true,
        showCheckboxColumn: false,
        wrapInCard: false,
        renderEmptyRowsInTheEnd: false,
      ),
    );
  }
}

/// The rows of the assignment table; the table asks only for the page it
/// shows.
class _AssignmentRows extends DataTableSource {
  _AssignmentRows({required this.activityId, required this.onViewDetails});

  final String activityId;
  final void Function(AssignmentModel) onViewDetails;

  List<AssignmentModel> _assignments = const [];
  String _searchQuery = '';

  void show(List<AssignmentModel> assignments, String searchQuery) {
    _assignments = assignments;
    _searchQuery = searchQuery;
    notifyListeners();
  }

  @override
  int get rowCount => _assignments.length;

  @override
  bool get isRowCountApproximate => false;

  @override
  int get selectedRowCount => 0;

  @override
  DataRow? getRow(int index) {
    if (index >= _assignments.length) return null;
    final assignment = _assignments[index];
    return DataRow2.byIndex(
      index: index,
      cells: [
        DataCell(_OpenFormButton(assignment: assignment)),
        DataCell(AssignmentSyncStatusBadges(
            activityId: activityId, assignmentId: assignment.id)),
        DataCell(OrgUnitDisplay(
            orgUnit: assignment.orgUnit, highlightText: _searchQuery)),
        DataCell(TeamDisplay(team: assignment.team, size: 20)),
      ],
      onSelectChanged: (_) => onViewDetails(assignment),
    );
  }
}

class _OpenFormButton extends StatelessWidget {
  const _OpenFormButton({required this.assignment});

  final AssignmentModel assignment;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return IconButton(
      visualDensity: VisualDensity.comfortable,
      onPressed: assignment.availableFormCount > 0
          ? () => showFormSelectionBottomSheet(context, assignment.id)
          : null,
      icon: const Icon(Icons.document_scanner),
      style: ElevatedButton.styleFrom(
        backgroundColor: cs.primary,
        foregroundColor: cs.onPrimary,
        shadowColor: cs.shadow,
        padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 12.0),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(8.0),
        ),
      ),
    );
  }
}
