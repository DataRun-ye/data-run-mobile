import 'package:data_table_2/data_table_2.dart';
import 'package:datarunmobile/commons/custom_widgets/async_value.widget.dart';
import 'package:datarunmobile/commons/custom_widgets/lazy_table.dart';
import 'package:datarunmobile/commons/custom_widgets/table_heading.dart';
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
const double _margin = 12;
const double _columnSpacing = 12;

/// The add button's column, as narrow as its button.
const double _addColumnWidth = 64;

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

  /// The search and filters of the rows shown.
  AssignmentFilterQuery? _shownQuery;

  /// What the headings' room measured, kept while the text size and the
  /// language hold.
  TableHeadings? _headings;

  @override
  void initState() {
    super.initState();
    // A new search or filter starts the table again from the first page.
    // The list read again (after a sync run) keeps the page, or the last
    // one when it has fewer rows now.
    ref.listenManual<AsyncValue<List<AssignmentModel>>>(
      filterAssignmentsProvider(widget.activityId),
      (_, next) {
        final assignments = next.value;
        if (assignments == null) return;
        final query = ref.read(filterQueryProvider);
        final newQuery = _shownQuery != null && query != _shownQuery;
        _shownQuery = query;
        _rows.show(assignments, query.searchQuery);
        if (!_paginator.isAttached) return;
        final firstRow = _paginator.currentRowIndex;
        if (newQuery) {
          if (firstRow != 0) _paginator.goToFirstPage();
        } else if (firstRow >= assignments.length && firstRow > 0) {
          _paginator.goToPageWithRow(assignments.isEmpty
              ? 0
              : (assignments.length - 1) ~/ _rowsPerPage * _rowsPerPage);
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
      valueBuilder: (_) => LayoutBuilder(builder: _table),
    );
  }

  Widget _table(BuildContext context, BoxConstraints constraints) {
    final s = S.of(context);
    // Each heading's room, measured: no column is narrower than its
    // heading's words need, the place's giving up what the others take
    // ([TableHeadings]); the heading row grows for their lines.
    final headings = _headings = TableHeadings.of(context, kept: _headings);
    final words = [s.synced, s.place, s.team];
    // The columns' shares, as DataTable2's sizes gave them (M, L, S).
    final widths = lazyTableWidthsFilling(
      room: constraints.maxWidth,
      minWidth: _smallPhoneWidth,
      horizontalMargin: _margin,
      shares: const [
        (fixed: _addColumnWidth, weight: 1),
        (fixed: null, weight: 1),
        (fixed: null, weight: 1.2),
        (fixed: null, weight: 0.67),
      ],
      least: [0, for (final w in words) headings.widthOf(w) + _columnSpacing],
    );
    // DataTable2 adds the margins to the first and the last column itself.
    final syncedWidth = widths[1];
    final teamWidth = widths[3] - _margin;
    // Columns whose headings need more than the screen together scroll
    // sideways: DataTable2 would else squeeze the place's below its word.
    final needed = widths.fold(0.0, (sum, width) => sum + width);
    return PaginatedDataTable2(
      controller: _paginator,
      source: _rows,
      columns: [
        // The add button's column, as narrow as its button: headed by the
        // button's sign, its words «إضافة سجل» on a long press and to a
        // screen reader, as each button carries them. Words in 64 dp are
        // cut at a large text size.
        DataColumn2(
          label: Tooltip(
            message: s.openNewForm,
            excludeFromSemantics: true,
            child: Icon(Icons.document_scanner, semanticLabel: s.openNewForm),
          ),
          fixedWidth: _addColumnWidth,
        ),
        DataColumn2(
            label: TableHeaderLabel(label: s.synced, centered: false),
            fixedWidth: syncedWidth),
        // What the others leave.
        DataColumn2(
            label: TableHeaderLabel(label: s.place, centered: false),
            size: ColumnSize.L),
        DataColumn2(
            label: TableHeaderLabel(label: s.team, centered: false),
            fixedWidth: teamWidth),
      ],
      headingRowHeight: headings.rowHeight([
        for (final (index, words) in words.indexed)
          (
            words,
            widths[index + 1] -
                LazyTable.paddingOf(index + 1,
                        columnCount: widths.length,
                        selectable: false,
                        horizontalMargin: _margin,
                        columnSpacing: _columnSpacing)
                    .horizontal,
          ),
      ], least: 56),
      rowsPerPage: _rowsPerPage,
      availableRowsPerPage: const [10, 20, 50],
      onRowsPerPageChanged: (rows) {
        if (rows != null) setState(() => _rowsPerPage = rows);
      },
      // The table fits the screen down to a small phone (320 dp wide), so
      // every column, the team included, shows without scrolling sideways;
      // on such a phone at the largest text, it scrolls.
      minWidth:
          needed > constraints.maxWidth + 0.5 ? needed : _smallPhoneWidth,
      columnSpacing: _columnSpacing,
      horizontalMargin: _margin,
      // Room for a village name over three lines, and a team code over
      // two.
      dataRowHeight: 64,
      isVerticalScrollBarVisible: true,
      isHorizontalScrollBarVisible: true,
      showCheckboxColumn: false,
      wrapInCard: false,
      renderEmptyRowsInTheEnd: false,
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
      // Its words, as the cards' and the assignment page's button.
      tooltip: S.of(context).openNewForm,
      onPressed: assignment.addableFormCount > 0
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
