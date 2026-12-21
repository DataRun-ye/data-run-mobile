import 'dart:async';
import 'dart:math' as math;

import 'package:datarunmobile/database/shared/form_template_model.dart';
import 'package:data_table_2/data_table_2.dart';
import 'package:datarunmobile/app/di/injection.dart';
import 'package:datarunmobile/app/stacked/app.router.dart';
import 'package:datarunmobile/commons/custom_widgets/reload_when_shown.dart';
import 'package:datarunmobile/core/sync_manager/sync_manager.dart';
import 'package:datarunmobile/features/data_instance/application/submission_table_service.dart';
import 'package:datarunmobile/features/data_instance/application/table.providers.dart';
import 'package:datarunmobile/features/data_instance/application/table_controller.provider.dart';
import 'package:datarunmobile/features/data_instance/presentation/paginated_table_source.dart';
import 'package:datarunmobile/features/data_instance/presentation/submission_failure_dialog.dart';
import 'package:datarunmobile/features/data_instance/presentation/table_columns_build_extension.dart';
import 'package:datarunmobile/features/form/application/form_provider.dart';
import 'package:datarunmobile/generated/l10n.dart';
import 'package:fast_immutable_collections/fast_immutable_collections.dart';
import 'package:flutter/foundation.dart' show setEquals;
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:stacked_services/stacked_services.dart';

/// 3️⃣ Refactored PaginatedItemsTable using PaginatorController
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

  /// What the header offers beside it, and beside the count of the
  /// selected records once some are.
  final List<Widget>? actions;
  final WidgetStateProperty<Color?>? disabledCellColor;

  @override
  ConsumerState<PaginatedItemsTable> createState() =>
      _PaginatedItemsTableState();
}

class _PaginatedItemsTableState extends ConsumerState<PaginatedItemsTable>
    with TableColumnsBuildExtension, ReloadWhenShown {
  late final PaginatorController _paginator;
  late final PaginatedTableSource _source;

  /// The places of the records shown, from the last load; null before.
  Set<String>? _places;

  bool get _showOrgUnit =>
      _places == null ? widget.showOrgUnit : _places!.length > 1;
  StreamSubscription<void>? _recordChanges;
  StreamSubscription<void>? _configuration;

  // Track the last‐seen values
  int? _lastFirstRow;
  int? _lastPageSize;
  int _loadGeneration = 0;

  @override
  void initState() {
    super.initState();
    // logDebug('1.**********************        initState');
    _paginator = PaginatorController();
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
      ),
      onSelectedItem: ref
          .read(tableControllerProvider(
            formId: widget.templateModel.id,
            assignmentId: widget.assignmentId,
          ).notifier)
          .toggleSelection,
    );

    // Only call our handler when real page/size changes occur
    _paginator.addListener(_maybeLoadPage);

    // Reset to row 0 on filter‐change
    ref.listenManual(
        dataInstanceFilterProvider(
            formId: widget.templateModel.id,
            assignmentId: widget.assignmentId,
            recordIds: widget.recordIds), (_, __) async {
      if (!_paginator.isAttached) return;
      if (_paginator.currentRowIndex == 0) {
        await _reloadCurrentPage(force: true);
      } else {
        _paginator.goToFirstPage();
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

  void _maybeLoadPage() {
    if (!_paginator.isAttached) return;
    final firstRow = _paginator.currentRowIndex;
    final pageSize = _paginator.rowsPerPage;

    // If neither value changed, bail out
    if (firstRow == _lastFirstRow && pageSize == _lastPageSize) return;

    _reloadCurrentPage();
  }

  Future<void> _reloadCurrentPage({
    bool force = false,
    int? firstRowOverride,
    int? pageSizeOverride,
  }) async {
    if (!_paginator.isAttached &&
        (firstRowOverride == null || pageSizeOverride == null)) {
      return;
    }
    final firstRow = firstRowOverride ?? _paginator.currentRowIndex;
    final pageSize = pageSizeOverride ?? _paginator.rowsPerPage;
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
    if (firstRow > lastFirstRow && _paginator.isAttached) {
      _paginator.goToRow(lastFirstRow);
      return;
    }

    _source.update(
      pageData: result.items.toList(),
      total: total,
      offset: pageIndex * pageSize,
    );

    ref
        .read(tableControllerProvider(
          formId: widget.templateModel.id,
          assignmentId: widget.assignmentId,
        ).notifier)
        .retainOnly(result.items.map((e) => e.id));
  }

  @override
  void dispose() {
    // logDebug('4.**********************        dispose');
    _loadGeneration++;
    _recordChanges?.cancel();
    _configuration?.cancel();
    _paginator.removeListener(_maybeLoadPage);
    _paginator.dispose();
    _source.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final tableAppearance = ref.watch(tableAppearanceControllerProvider);
    final cs = Theme.of(context).colorScheme;
    final columns = buildColumns(widget.templateModel, ref, tableAppearance,
        showOrgUnit: _showOrgUnit);
    final compact = tableAppearance.compact;
    // The columns widen with the text, so a header's word fits its column
    // at a large text size, as the values do.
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
    // The headers wrap on two lines at a large text size: the heading row
    // grows for them.
    final headingStyle = DataTableTheme.of(context).headingTextStyle ??
        Theme.of(context).textTheme.titleSmall!;
    final headingLine =
        MediaQuery.textScalerOf(context).scale(headingStyle.fontSize ?? 14) *
            (headingStyle.height ?? 1.43);
    final table = PaginatedDataTable2(
      dragStartBehavior: DragStartBehavior.down,
      // The header is the table's own ([_Header]): the package's names the
      // selected rows «عنصر», this app's word for list entries.
      controller: _paginator,
      source: _source,
      columns: columns,
      rowsPerPage: 10,
      availableRowsPerPage: _rowsPerPageChoices,
      // The table's own pager scrolled sideways at a large text size, its
      // rows-per-page choice off screen: the table's pager is the app's
      // ([_Pager]).
      hidePaginator: true,
      headingRowHeight: math.max(56, (2 * headingLine + 8).ceilToDouble()),
      onRowsPerPageChanged: (newSize) {
        if (newSize != null) {
          setState(() {
            _lastPageSize = newSize;
            _lastFirstRow = 0;
          });
          _reloadCurrentPage(
            force: true,
            firstRowOverride: 0,
            pageSizeOverride: newSize,
          );
        }
      },
      fixedTopRows: 1,
      fixedLeftColumns:
          ref.watch(tableAppearanceControllerProvider).fixedActionColumns
              ? 3
              : 0,
      fixedCornerColor: cs.primaryContainer.withValues(alpha: 0.7),
      fixedColumnsColor: cs.surfaceContainer,
      showCheckboxColumn: true,
      // The package paints its checkboxes in a bare ThemeData of its own,
      // Material's purple baseline: they take the app's.
      headingCheckboxTheme: Theme.of(context).checkboxTheme,
      datarowCheckboxTheme: Theme.of(context).checkboxTheme,
      minWidth: minTableWidth,
      columnSpacing: compact ? 8 : 12,
      horizontalMargin: compact ? 8 : 16,
      dataRowHeight: compact ? 40 : 55,
      wrapInCard: false,
      renderEmptyRowsInTheEnd: false,
    );
    return Column(
      children: [
        if (header != null || widget.actions != null)
          _Header(
            selected: selected,
            margin: compact ? 8 : 16,
            actions: widget.actions ?? const [],
            child: header,
          ),
        Expanded(child: table),
        _Pager(controller: _paginator, choices: _rowsPerPageChoices),
      ],
    );
  }

  static const _rowsPerPageChoices = [10, 20, 30, 60];
}

/// The table's pager, the summary's pattern: «1 إلى 10 من إجمالي 24», the
/// rows a page (a choice named by its tooltip), and the previous and next
/// pages. The text takes what the buttons leave, on two lines at most; it
/// keeps clear of the screen's docked "+" at the start.
class _Pager extends StatelessWidget {
  const _Pager({required this.controller, required this.choices});

  final PaginatorController controller;
  final List<int> choices;

  /// The docked "+" (56 dp and its margin) at the footer's start.
  static const _addRoom = 72.0;

  @override
  Widget build(BuildContext context) => ListenableBuilder(
        listenable: controller,
        builder: (context, _) {
          if (!controller.isAttached) return const SizedBox.shrink();
          final localizations = MaterialLocalizations.of(context);
          final total = controller.rowCount;
          final first = controller.currentRowIndex;
          final perPage = controller.rowsPerPage;
          final last = math.min(first + perPage, total);
          final style = Theme.of(context).textTheme.bodySmall;
          return Padding(
            key: const ValueKey('records-pager'),
            padding: const EdgeInsetsDirectional.only(start: _addRoom, end: 4),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                Flexible(
                  child: Text(
                    localizations.pageRowsInfoTitle(
                        total == 0 ? 0 : first + 1, last, total, false),
                    style: style,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    textAlign: TextAlign.end,
                  ),
                ),
                // Apart from the count, so «4» and «10» never read as one.
                const SizedBox(width: 16),
                PopupMenuButton<int>(
                  tooltip: localizations.rowsPerPageTitle,
                  initialValue: perPage,
                  onSelected: controller.setRowsPerPage,
                  itemBuilder: (context) => [
                    for (final choice in choices)
                      PopupMenuItem(value: choice, child: Text('$choice')),
                  ],
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(
                        minHeight: kMinInteractiveDimension),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text('$perPage', style: style),
                        const Icon(Icons.arrow_drop_down),
                      ],
                    ),
                  ),
                ),
                IconButton(
                  tooltip: localizations.previousPageTooltip,
                  icon: const Icon(Icons.chevron_left),
                  onPressed: first > 0 ? controller.goToPreviousPage : null,
                ),
                IconButton(
                  tooltip: localizations.nextPageTooltip,
                  icon: const Icon(Icons.chevron_right),
                  onPressed: last < total ? controller.goToNextPage : null,
                ),
              ],
            ),
          );
        },
      );
}

/// The table's header, as the package laid it out: [child] while no record
/// is selected; then how many are, in the app's words («تم اختيار سجل
/// واحد»), on the theme's selected-header shade. [actions] follow either:
/// beside it, or under it above text 1.3, as the heading's badges go
/// under the form's name, so the count is never cut.
class _Header extends StatelessWidget {
  const _Header({
    required this.selected,
    required this.margin,
    required this.actions,
    this.child,
  });

  final int selected;
  final double margin;
  final List<Widget> actions;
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
        constraints: const BoxConstraints(minHeight: 64),
        color: any ? theme.secondaryHeaderColor : null,
        padding: EdgeInsetsDirectional.only(
            start: margin, end: 14, top: 4, bottom: 4),
        child: DefaultTextStyle(
          style: any
              ? theme.textTheme.titleMedium!.copyWith(color: cs.onSurface)
              : theme.textTheme.titleLarge!
                  .copyWith(fontWeight: FontWeight.w400),
          child: _countAndActions(context, any),
        ),
      ),
    );
  }

  /// The count, or [child], and the actions: beside it, or under it
  /// above text 1.3.
  Widget _countAndActions(BuildContext context, bool any) {
    final lead = any
        ? Text(S.of(context).recordsSelected(selected),
            key: const ValueKey('records-selected'),
            maxLines: 2,
            overflow: TextOverflow.ellipsis)
        : child ?? const SizedBox.shrink();
    if (actions.isEmpty) return Row(children: [Expanded(child: lead)]);
    if (MediaQuery.textScalerOf(context).scale(1) > 1.3) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: [
          lead,
          Align(
            alignment: AlignmentDirectional.centerEnd,
            child: Row(mainAxisSize: MainAxisSize.min, children: actions),
          ),
        ],
      );
    }
    return Row(
      children: [
        Expanded(child: lead),
        for (final action in actions)
          Padding(
            padding: const EdgeInsetsDirectional.only(start: 8),
            child: action,
          ),
      ],
    );
  }
}
