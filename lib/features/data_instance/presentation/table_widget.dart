import 'dart:async';
import 'dart:math' as math;

import 'package:datarunmobile/database/shared/form_template_model.dart';
import 'package:datarunmobile/database/shared/submission_summary.dart';
import 'package:datarunmobile/app/di/injection.dart';
import 'package:datarunmobile/app/stacked/app.router.dart';
import 'package:datarunmobile/commons/custom_widgets/lazy_table.dart';
import 'package:datarunmobile/commons/custom_widgets/reload_when_shown.dart';
import 'package:datarunmobile/commons/custom_widgets/table_heading.dart';
import 'package:datarunmobile/commons/custom_widgets/table_pager.dart';
import 'package:datarunmobile/core/sync_manager/sync_manager.dart';
import 'package:datarunmobile/features/data_instance/application/submission_table_service.dart';
import 'package:datarunmobile/features/data_instance/application/table.providers.dart';
import 'package:datarunmobile/features/data_instance/application/table_controller.provider.dart';
import 'package:datarunmobile/features/data_instance/presentation/cell_widgets/submission_table_cell.dart';
import 'package:datarunmobile/features/data_instance/presentation/paginated_table_source.dart';
import 'package:datarunmobile/features/data_instance/presentation/submission_failure_dialog.dart';
import 'package:datarunmobile/features/data_instance/presentation/submission_sync_failure_message.dart';
import 'package:datarunmobile/features/data_instance/presentation/table_columns_build_extension.dart';
import 'package:datarunmobile/features/form/application/form_provider.dart';
import 'package:datarunmobile/features/form_submission/application/submission_list.provider.dart';
import 'package:datarunmobile/generated/l10n.dart';
import 'package:fast_immutable_collections/fast_immutable_collections.dart';
import 'package:flutter/foundation.dart' show setEquals;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:stacked_services/stacked_services.dart';

/// A form's records, a page at a time, in a table that builds only the
/// cells in view ([LazyTable]): each row a record, ticked to act on the
/// records chosen, its state, its edit or view, its place while the
/// records span places, the form's summary fields and its dates. The
/// app's pager ([TablePagerView]) under it pages it.
class PaginatedItemsTable extends ConsumerStatefulWidget {
  const PaginatedItemsTable({
    super.key,
    required this.templateModel,
    this.assignmentId,
    this.recordIds,
    this.showOrgUnit = false,
    this.onPlaces,
    this.header,
    this.actions,
    this.disabledCellColor,
  });

  final FormTemplateModel templateModel;
  final String? assignmentId;

  /// Only these records, when given: the records behind a summary row.
  final ISet<String>? recordIds;

  /// A column names each record's place until the first page is read;
  /// then whenever the records shown span places, as each load finds.
  final bool showOrgUnit;

  /// The places of the records shown, after each load.
  final void Function(Set<String> places)? onPlaces;
  final Widget? header;

  /// What the header offers under the count of the selected records,
  /// while some are.
  final List<Widget>? actions;
  final WidgetStateProperty<Color?>? disabledCellColor;

  @override
  ConsumerState<PaginatedItemsTable> createState() =>
      _PaginatedItemsTableState();
}

class _PaginatedItemsTableState extends ConsumerState<PaginatedItemsTable>
    with TableColumnsBuildExtension, ReloadWhenShown {
  late final PaginatedTableSource _source;

  /// The page shown: the index of its first record, and the records a
  /// page, as the pager last set them.
  int _firstRow = 0;
  int _rowsPerPage = _rowsPerPageChoices.first;

  /// The places of the records shown, from the last load; null before.
  Set<String>? _places;

  bool get _showOrgUnit =>
      _places == null ? widget.showOrgUnit : _places!.length > 1;
  StreamSubscription<void>? _recordChanges;
  StreamSubscription<void>? _configuration;

  /// What the headings' room measured, kept while the text size and the
  /// language hold.
  TableHeadings? _headings;

  /// The lookups of the page's cells, kept while it shows: a table that
  /// builds only the rows in view would read them again, behind a spinner,
  /// each time a row comes back into view.
  List<ProviderSubscription<Object?>> _pageLookups = const [];

  // The page last read.
  int? _lastFirstRow;
  int? _lastPageSize;
  int _loadGeneration = 0;

  @override
  void initState() {
    super.initState();
    _source = PaginatedTableSource(
      disabledCellColor: widget.disabledCellColor,
      templateModel: widget.templateModel,
      assignmentId: widget.assignmentId,
      showOrgUnit: widget.showOrgUnit,
      onEdit: (item) =>
          appLocator<NavigationService>().navigateToFormFlowBootstrapper(
        formId: item.form.id,
        versionId: item.formVersionId,
        assignmentId: item.assignment,
        submissionId: item.id,
      ),
      onFailedSyncClicked: (item) => showSubmissionFailure(
        context,
        refused: item.syncStatus.isRefused,
        storedFailure: item.lastSyncMessage,
        fieldLabel: (name) => fieldLabelIn(widget.templateModel.fields, name,
            Localizations.localeOf(context).languageCode),
      ),
      onSelectedItem: ref
          .read(tableControllerProvider(
            formId: widget.templateModel.id,
            assignmentId: widget.assignmentId,
          ).notifier)
          .toggleSelection,
    );

    // Back to the first page on a filter's change.
    ref.listenManual(
        dataInstanceFilterProvider(
            formId: widget.templateModel.id,
            assignmentId: widget.assignmentId,
            recordIds: widget.recordIds), (_, __) async {
      if (_firstRow == 0) {
        await _reloadCurrentPage(force: true);
      } else {
        _goTo(0);
      }
    });

    ref.listenManual<ISet<String>>(
        tableControllerProvider(
          formId: widget.templateModel.id,
          assignmentId: widget.assignmentId,
        ), (prev, next) {
      if (prev != next) {
        _source.updateSelectedItems(ids: next);
      }
    });

    // The page shows its records as they are now: it reloads after every
    // write to the stored records, a save that keeps their number included.
    // Under the form it opened, it reloads once when it shows again.
    _recordChanges = appLocator<SubmissionTableService>()
        .watchRecordChanges()
        .listen((_) => reloadWhenShown(() => _reloadCurrentPage(force: true)));
    // What a sync run stored: the form's latest version (its columns and
    // cells, didUpdateWidget) and the places' names, read again once the
    // table shows.
    _configuration = appLocator<SyncManager>()
        .configurationChanged
        .listen((_) => reloadWhenShown(() {
              ref.invalidate(
                  formTemplateProvider(formId: widget.templateModel.id));
              _source.forgetLookups();
              _reloadCurrentPage(force: true);
            }));
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _reloadCurrentPage(force: true);
    });
  }

  @override
  void didUpdateWidget(PaginatedItemsTable oldWidget) {
    super.didUpdateWidget(oldWidget);
    // A new version of the form: its cells follow its columns.
    if (oldWidget.templateModel.versionUid != widget.templateModel.versionUid) {
      _source.templateModel = widget.templateModel;
    }
  }

  /// Shows the page that starts at [firstRow], and reads it.
  void _goTo(int firstRow) {
    if (firstRow == _firstRow) return;
    setState(() => _firstRow = firstRow);
    _reloadCurrentPage();
  }

  /// [size] records a page; the page shown is the one, at the new size,
  /// that holds the first record shown.
  void _setRowsPerPage(int size) {
    setState(() {
      _rowsPerPage = size;
      _firstRow = _firstRow ~/ size * size;
    });
    _reloadCurrentPage();
  }

  Future<void> _reloadCurrentPage({bool force = false}) async {
    final firstRow = _firstRow;
    final pageSize = _rowsPerPage;
    if (!force && firstRow == _lastFirstRow && pageSize == _lastPageSize) {
      return;
    }
    _lastFirstRow = firstRow;
    _lastPageSize = pageSize;
    final loadGeneration = ++_loadGeneration;
    final pageIndex = firstRow ~/ pageSize;

    final filter = ref.read(dataInstanceFilterProvider(
      formId: widget.templateModel.id,
      assignmentId: widget.assignmentId,
      recordIds: widget.recordIds,
    ));
    final service = appLocator<SubmissionTableService>();
    final result = await service.fetchByFilter(
      filter,
      page: pageIndex,
      pageSize: pageSize,
    );
    // What the records shown span, read again with every page: a record
    // moved, or one added since, may sit in another place.
    final places = await service.placesByFilter(filter);
    if (!mounted || loadGeneration != _loadGeneration) return;
    if (!setEquals(places, _places)) {
      setState(() => _places = places);
      _source.showOrgUnit = _showOrgUnit;
      widget.onPlaces?.call(places);
    }

    final total = result.totalCount;
    final lastFirstRow = (total - 1).clamp(0, total) ~/ pageSize * pageSize;
    if (firstRow > lastFirstRow) {
      _goTo(lastFirstRow);
      return;
    }

    _source.update(
      pageData: result.items.toList(),
      total: total,
      offset: pageIndex * pageSize,
    );
    _keepLookupsOf(result.items);

    ref
        .read(tableControllerProvider(
          formId: widget.templateModel.id,
          assignmentId: widget.assignmentId,
        ).notifier)
        .retainOnly(result.items.map((e) => e.id));
  }

  /// Keeps the lookups of [page]'s cells, and lets those of the page before
  /// go: each record's edit or view, and its fields' labels and names
  /// ([submissionCellLookups]).
  void _keepLookupsOf(Iterable<SubmissionSummary> page) {
    final fields = _source.templateModel.fields.where((f) => f.showInSummary);
    final next = [
      for (final record in page) ...[
        ref.listenManual<Object?>(
            submissionEditStatusProvider(submissionId: record.id), (_, __) {}),
        for (final field in fields)
          for (final lookup
              in submissionCellLookups(record.formData.get(field.path!)))
            ref.listenManual<Object?>(lookup, (_, __) {}),
      ],
    ];
    for (final lookup in _pageLookups) {
      lookup.close();
    }
    _pageLookups = next;
  }

  @override
  void dispose() {
    for (final lookup in _pageLookups) {
      lookup.close();
    }
    _loadGeneration++;
    _recordChanges?.cancel();
    _configuration?.cancel();
    _source.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final tableAppearance = ref.watch(tableAppearanceControllerProvider);
    final cs = Theme.of(context).colorScheme;
    final columns = buildColumns(widget.templateModel, tableAppearance,
        showOrgUnit: _showOrgUnit);
    final compact = tableAppearance.compact;
    // The columns widen with the text, as the values do; each heading's
    // own room is measured ([TableHeadings]), and no column is narrower.
    final textScale =
        MediaQuery.textScalerOf(context).scale(1).clamp(1.0, 2.0).toDouble();
    final minTableWidth =
        columns.length * (compact ? 100.0 : 130.0) * textScale;

    final selected = ref
        .watch(tableControllerProvider(
          formId: widget.templateModel.id,
          assignmentId: widget.assignmentId,
        ))
        .length;
    final header = widget.header;
    // Each heading's room, measured: its column is never narrower, and the
    // heading row grows for the lines they take ([TableHeadings]).
    final headings = _headings = TableHeadings.of(context, kept: _headings);
    final horizontalMargin = compact ? 8.0 : 16.0;
    final columnSpacing = compact ? 8.0 : 12.0;
    final pinned = tableAppearance.fixedActionColumns ? 2 : 0;

    Widget table(double room) => ListenableBuilder(
          listenable: _source,
          builder: (context, _) {
            // The page shown: its records as read, and, in place of the
            // first that is not read yet (a page just asked for), a row
            // that says it is loading.
            final total = _source.rowCount;
            final rows = <SubmissionSummary?>[];
            for (var index = _firstRow;
                index < math.min(_firstRow + _rowsPerPage, total);
                index++) {
              final record = _source.recordAt(index);
              if (record != null) {
                rows.add(record);
              } else if (!rows.contains(null)) {
                rows.add(null);
              }
            }
            final selectable = rows.any((record) => record != null);
            List<double> widthsWith(
                    {List<double>? least, List<double?>? most}) =>
                lazyTableWidthsFilling(
                  room: room,
                  minWidth: minTableWidth,
                  shares: [for (final column in columns) column.share],
                  least: least,
                  most: most,
                  horizontalMargin: horizontalMargin,
                  selectable: selectable,
                );
            // What stays at the start edge as the table scrolls: the
            // pinned columns, fixed, as wide as the shares alone make them,
            // and the checkboxes with them.
            final stays = pinned == 0
                ? 0.0
                : (selectable
                        ? LazyTable.selectionWidth(horizontalMargin)
                        : 0.0) +
                    widthsWith()
                        .take(pinned)
                        .fold(0.0, (sum, width) => sum + width);
            // The room a column's words have beside it, so that its heading
            // shows whole when scrolled to: no column is wider than that,
            // and no heading wraps wider.
            double capOf(int index) => TableHeadings.capIn(room,
                beside: stays +
                    columnSpacing +
                    lazyTableEdgeOf(index,
                        count: columns.length,
                        horizontalMargin: horizontalMargin,
                        selectable: selectable));
            final widths = widthsWith(
              least: [
                for (final (index, column) in columns.indexed)
                  switch (column.words) {
                    final words? =>
                      headings.widthOf(words, cap: capOf(index)) +
                          columnSpacing,
                    null => 0,
                  },
              ],
              most: [
                for (final (index, column) in columns.indexed)
                  column.words == null ? null : capOf(index) + columnSpacing,
              ],
            );
            return LazyTable(
              columns: [
                for (final (index, column) in columns.indexed)
                  LazyTableColumn(
                    width: widths[index],
                    label: column.label,
                    tooltip: column.tooltip,
                    numeric: column.numeric,
                  ),
              ],
              rowCount: rows.length,
              headingRowHeight: headings.rowHeight([
                for (final (index, column) in columns.indexed)
                  if (column.words case final words?)
                    (
                      words,
                      widths[index] -
                          LazyTable.paddingOf(index,
                                  columnCount: columns.length,
                                  selectable: selectable,
                                  horizontalMargin: horizontalMargin,
                                  columnSpacing: columnSpacing)
                              .horizontal,
                    ),
              ], least: 56),
              rowHeight: compact ? 40 : 55,
              horizontalMargin: horizontalMargin,
              columnSpacing: columnSpacing,
              pinnedColumnCount: pinned,
              cornerColor: cs.primaryContainer.withValues(alpha: 0.7),
              pinnedColumnsColor: cs.surfaceContainer,
              // As the PaginatedDataTable2 it replaces: a divider under the
              // header and each row, no frame.
              showBottomBorder: true,
              decoration: const BoxDecoration(),
              selection: selectable
                  ? LazyTableSelection(
                      isSelected: (row) =>
                          rows[row] != null && _source.isSelected(rows[row]!),
                      onChanged: (row, _) {
                        if (rows[row] case final record?) {
                          _source.onSelectedItem?.call(record.id);
                        }
                      },
                    )
                  : null,
              rowColor: (row) =>
                  rows[row]?.deleted == true ? widget.disabledCellColor : null,
              cellBuilder: (_, row, column) => switch (rows[row]) {
                final record? => _source.cellOf(record, column),
                // The first column that is not a number's.
                null =>
                  column == columns.indexWhere((column) => !column.numeric)
                      ? const CircularProgressIndicator()
                      : const SizedBox.shrink(),
              },
              rowSemanticsLabel: (row) => switch (rows[row]) {
                final record? => _source.spokenLabelOf(record),
                null => S.of(context).loading,
              },
              rowSemanticsActions: (row) => switch (rows[row]) {
                final record? => _source.actionsOf(record),
                null => const {},
              },
            );
          },
        );
    return LayoutBuilder(
      builder: (context, constraints) => Column(
        children: [
          if (header != null || widget.actions != null)
            _Header(
              selected: selected,
              margin: horizontalMargin,
              actions: widget.actions ?? const [],
              // The table keeps the rest: a header grown past this scrolls.
              maxHeight: constraints.maxHeight * 0.45,
              child: header,
            ),
          Expanded(child: table(constraints.maxWidth)),
          ListenableBuilder(
            listenable: _source,
            builder: (context, _) {
              final total = _source.rowCount;
              return TablePagerView(
                key: const ValueKey('records-pager'),
                first: _firstRow,
                perPage: _rowsPerPage,
                total: total,
                choices: _rowsPerPageChoices,
                startInset: _addRoom,
                onFirst: () => _goTo(0),
                onPrevious: () => _goTo(math.max(0, _firstRow - _rowsPerPage)),
                onNext: () => _goTo(_firstRow + _rowsPerPage),
                onLast: () => _goTo(
                    math.max(0, total - 1) ~/ _rowsPerPage * _rowsPerPage),
                onRowsPerPage: _setRowsPerPage,
              );
            },
          ),
        ],
      ),
    );
  }

  static const _rowsPerPageChoices = [10, 20, 30, 60];

  /// The docked "+" (56 dp and its margin) at the footer's start.
  static const _addRoom = 72.0;
}

/// The table's header, as PaginatedDataTable2 laid it out: [child] while no record
/// is selected; then how many are, in the app's words («تم اختيار سجل
/// واحد»), on the theme's selected-header shade, with [actions] under it.
class _Header extends StatelessWidget {
  const _Header({
    required this.selected,
    required this.margin,
    required this.actions,
    required this.maxHeight,
    this.child,
  });

  final int selected;
  final double margin;
  final List<Widget> actions;

  /// The most it takes of the screen; past it its content scrolls (a large
  /// text on a small phone), never the table's rows off the screen.
  final double maxHeight;
  final Widget? child;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    final any = selected > 0;
    return Semantics(
      container: true,
      child: Container(
        key: const ValueKey('records-header'),
        // The package's 64 dp row, taller when the form's name and its
        // badges take two lines (a large text size).
        constraints:
            BoxConstraints(minHeight: 64, maxHeight: math.max(64, maxHeight)),
        color: any ? theme.secondaryHeaderColor : null,
        padding: EdgeInsetsDirectional.only(
            start: margin, end: 14, top: 4, bottom: 4),
        child: SingleChildScrollView(
          child: DefaultTextStyle(
            style: any
                ? theme.textTheme.titleMedium!.copyWith(color: cs.onSurface)
                : theme.textTheme.titleLarge!
                    .copyWith(fontWeight: FontWeight.w400),
            child: _countAndActions(context, any),
          ),
        ),
      ),
    );
  }

  /// The count, or [child], and the actions under it, at its end, wrapping
  /// onto more lines as the text grows, so none is cut or shrunk.
  Widget _countAndActions(BuildContext context, bool any) {
    final lead = any
        ? Text(S.of(context).recordsSelected(selected),
            key: const ValueKey('records-selected'),
            maxLines: 2,
            overflow: TextOverflow.ellipsis)
        : child ?? const SizedBox.shrink();
    if (actions.isEmpty) return Row(children: [Expanded(child: lead)]);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        lead,
        Wrap(
          alignment: WrapAlignment.end,
          crossAxisAlignment: WrapCrossAlignment.center,
          spacing: 4,
          children: actions,
        ),
      ],
    );
  }
}
