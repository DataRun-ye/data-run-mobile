import 'dart:math' as math;

import 'package:data_table_2/data_table_2.dart';
import 'package:datarunmobile/commons/custom_widgets/table_pager.dart';
import 'package:datarunmobile/core/form/element_template/field_template.entity.dart';
import 'package:datarunmobile/core/form/element_template/get_item_local_string.dart';
import 'package:datarunmobile/core/common/confirmation_service.dart';
import 'package:datarunmobile/app/di/injection.dart';
import 'package:datarunmobile/commons/errors_management/d_exception_reporter.dart';
import 'package:datarunmobile/features/form_submission/application/element/form_element.dart';
import 'package:datarunmobile/features/form_submission/application/element/form_instance.dart';
import 'package:datarunmobile/features/form_submission/application/repeat_row_edit_session.dart';
import 'package:datarunmobile/features/form_submission/presentation/section/edit_row_screen.dart';
import 'package:datarunmobile/features/form_submission/presentation/section/repeat_table_rows_source.dart';
import 'package:datarunmobile/features/form_submission/presentation/section/repeat_row_edit_result.dart';
import 'package:datarunmobile/features/form_submission/presentation/section/repeat_row_edit_session_scope.dart';
import 'package:datarunmobile/features/form_submission/presentation/widgets/form_metadata_inherit_widget.dart';
import 'package:datarunmobile/features/form_submission/presentation/widgets/hidden_content_save_guard.dart';
import 'package:datarunmobile/generated/l10n.dart';
import 'package:flutter/material.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:reactive_forms/reactive_forms.dart';

class RepeatTable extends StatefulHookConsumerWidget {
  const RepeatTable({
    super.key,
    required this.repeatInstance,
    // this.onEdit,
    // this.onDelete,
    // this.onAdd,
  });

  final RepeatSection repeatInstance;

  // final void Function(int index)? onEdit;
  // final void Function(int index)? onDelete;
  // final void Function()? onAdd;

  @override
  RepeatTableState createState() => RepeatTableState();
}

class RepeatTableState extends ConsumerState<RepeatTable> {
  late final RepeatTableDataSource _dataSource;
  late final RepeatSection _repeatInstance;

  /// The table's page, which the app's pager ([TablePager]) moves.
  final _paginator = PaginatorController();

  /// The rows a page, as the pager last set them: the table's height
  /// follows them.
  int _rowsPerPage = _rowsPerPageChoices.first;

  static const _rowsPerPageChoices = [5, 10, 25, 50];

  Future<void> onEdit(RepeatItemInstance itemInstance) async {
    final formInstance = appLocator<FormInstance>();

    await _showEditPanel(
      context,
      formInstance,
      itemInstance,
      isNew: false,
    );
  }

  Future<void> onDelete(RepeatItemInstance item) {
    return _confirmAndDelete([item]);
  }

  Future<void> _confirmAndDelete(List<RepeatItemInstance> items) async {
    if (items.isEmpty || !mounted) {
      return;
    }

    final confirmedItems = List<RepeatItemInstance>.of(items);
    await withConfirmation(
      context: context,
      title: S.of(context).confirm,
      body: S.of(context).confirmDeleteItemsSelected(confirmedItems.length),
      confirmLabel: S.of(context).delete,
      onConfirmed: () {
        final formInstance = appLocator<FormInstance>();
        formInstance.removeRepeatedItems(confirmedItems, _repeatInstance);
        _dataSource.replaceItems(_repeatInstance.elements);
        _moveToLastAvailablePage();
        _repeatInstance.elementControl.markAsTouched();
      },
    );
  }

  void _moveToLastAvailablePage() {
    if (!_paginator.isAttached) return;
    final rowCount = _dataSource.rowCount;
    final lastPageStart =
        rowCount == 0 ? 0 : ((rowCount - 1) ~/ _rowsPerPage) * _rowsPerPage;
    if (_paginator.currentRowIndex <= lastPageStart) {
      return;
    }
    _paginator.goToRow(lastPageStart);
  }

  /// Shows the page that holds [item], if the table still lists it.
  void _showPageOf(RepeatItemInstance item) {
    if (!mounted || !_paginator.isAttached) return;
    final index =
        _repeatInstance.elements.indexWhere((row) => identical(row, item));
    if (index < 0) return;
    final pageStart = index ~/ _rowsPerPage * _rowsPerPage;
    if (pageStart != _paginator.currentRowIndex) {
      _paginator.goToRow(pageStart);
    }
  }

  @override
  void initState() {
    super.initState();
    _repeatInstance = widget.repeatInstance;
    _dataSource = RepeatTableDataSource(
      elements: widget.repeatInstance.elements,
      referenceAssignmentUid:
          appLocator<FormInstance>().formMetadata.assignmentId,
      onEdit: onEdit,
      onDelete: onDelete,
      onSelectionChanged: () {
        if (mounted) {
          setState(() {});
        }
      },
      editable: widget.repeatInstance.elementControl.enabled,
    );
  }

  @override
  void dispose() {
    _paginator.dispose();
    _dataSource.dispose();
    super.dispose();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (widget.repeatInstance.hidden) {
      widget.repeatInstance.elementControl.markAsDisabled(emitEvent: false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final formInstance = appLocator<FormInstance>();

    final List<FieldTemplate> tableColumns = useMemoized(() {
      return formInstance.formFlatTemplate
          .getChildrenOfType<FieldTemplate>(_repeatInstance.template.path)
        ..sort((a, b) => a.order.compareTo(b.order));
    }, [_repeatInstance.elementPath]);

    final theme = Theme.of(context);
    final scaler = MediaQuery.textScalerOf(context);
    final textScale = scaler.scale(1).clamp(1.0, 2.0).toDouble();
    // The headers wrap on two lines at a large text size, as the records
    // table's; a row holds a line of the text size.
    final headingStyle = DataTableTheme.of(context).headingTextStyle ??
        theme.textTheme.titleSmall!;
    final headingLine = scaler.scale(headingStyle.fontSize ?? 14) *
        (headingStyle.height ?? 1.43);
    final headingRowHeight =
        math.max(56, (2 * headingLine + 8).ceilToDouble()).toDouble();
    final dataStyle =
        DataTableTheme.of(context).dataTextStyle ?? theme.textTheme.bodyMedium!;
    final dataLine =
        scaler.scale(dataStyle.fontSize ?? 14) * (dataStyle.height ?? 1.43);
    final dataRowHeight = math
        .max(kMinInteractiveDimension, (dataLine + 12).ceilToDouble())
        .toDouble();
    const horizontalMargin = 16.0;
    const columnSpacing = 12.0;
    double widthOf(String text, TextStyle style) => (TextPainter(
          text: TextSpan(text: text, style: style),
          textDirection: Directionality.of(context),
          textScaler: scaler,
          maxLines: 1,
        )..layout())
            .width;
    // The row's number and the two buttons take what their heading and
    // content need; a value's column 96 dp, wider with the text, and wider
    // still when the screen has room. A narrow phone scrolls the table
    // sideways.
    final digits = '0' * math.max(3, '${_dataSource.rowCount}'.length);
    final numberWidth =
        math.max(widthOf('#', headingStyle), widthOf(digits, dataStyle)) +
            columnSpacing;
    double buttonWidth(String heading) =>
        math.max(kMinInteractiveDimension, widthOf(heading, headingStyle)) +
        columnSpacing;
    final columns = _buildColumns(tableColumns, context,
        editMode: _dataSource.editable,
        numberWidth: numberWidth,
        buttonWidth: buttonWidth);
    final fixedWidth = columns.fold<double>(
        0, (sum, column) => sum + ((column as DataColumn2).fixedWidth ?? 0));
    // The checkbox column and the table's margins, as the package counts
    // them.
    const checkboxAndMargins =
        2 * horizontalMargin + Checkbox.width + horizontalMargin;
    final minWidth = checkboxAndMargins +
        fixedWidth +
        tableColumns.length * 96 * textScale +
        1;

    final table = PaginatedDataTable2(
      controller: _paginator,
      // The table's own pager scrolled sideways at a large text size: the
      // app's ([TablePager]) is under it.
      hidePaginator: true,
      wrapInCard: false,
      // A page with fewer rows keeps its height as empty space, not as
      // blank rows with checkboxes that read as rows to fill.
      renderEmptyRowsInTheEnd: false,
      onSelectAll: _dataSource.editable
          ? (selected) => _dataSource.setSelectedRange(
                _paginator.currentRowIndex,
                _rowsPerPage,
                selected ?? false,
              )
          : null,
      rowsPerPage: _rowsPerPage,
      availableRowsPerPage: _rowsPerPageChoices,
      onRowsPerPageChanged: (rows) {
        if (rows != null) setState(() => _rowsPerPage = rows);
      },
      columns: columns,
      source: _dataSource,
      minWidth: minWidth,
      headingRowHeight: headingRowHeight,
      dataRowHeight: dataRowHeight,
      horizontalMargin: horizontalMargin,
      columnSpacing: columnSpacing,
      // The package paints its checkboxes in a bare ThemeData of its own,
      // Material's purple baseline: they take the app's.
      headingCheckboxTheme: theme.checkboxTheme,
      datarowCheckboxTheme: theme.checkboxTheme,
    );

    // The pinned band above names the repeat: the table has no title of
    // its own, only its actions, labelled, at its end.
    final s = S.of(context);
    final selected = _dataSource.selectedRowCount;
    final actions = Padding(
      padding: const EdgeInsetsDirectional.fromSTEB(16, 8, 16, 4),
      child: Wrap(
        alignment: WrapAlignment.end,
        crossAxisAlignment: WrapCrossAlignment.center,
        spacing: 8,
        runSpacing: 4,
        children: [
          if (_dataSource.editable && selected > 0)
            TextButton.icon(
              key: const ValueKey('repeat-delete-selected'),
              style: TextButton.styleFrom(
                  foregroundColor: theme.colorScheme.error),
              onPressed: () => _confirmAndDelete(_dataSource.selectedItems),
              icon: const Icon(Icons.delete_sweep),
              label: Text('${s.delete} ($selected)'),
            ),
          ElevatedButton.icon(
            key: const ValueKey('repeat-add'),
            onPressed: _dataSource.editable
                ? () async {
                    final formWasDirty = formInstance.form.dirty;
                    final formWasTouched = formInstance.form.touched;
                    final repeatItem =
                        formInstance.onAddRepeatedItem(_repeatInstance);
                    _dataSource.replaceItems(_repeatInstance.elements);

                    await _showEditPanel(
                      context,
                      formInstance,
                      repeatItem,
                      isNew: true,
                      formWasDirtyBeforeEdit: formWasDirty,
                      formWasTouchedBeforeEdit: formWasTouched,
                    );
                  }
                : null,
            icon: const Icon(Icons.add),
            label: Text(s.addNew),
          ),
        ],
      ),
    );

    return Opacity(
      opacity: _dataSource.editable ? 1 : 0.5,
      child: Padding(
        padding: const EdgeInsets.all(8.0),
        child: Card(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              actions,
              // A page's rows show whole: the headings, the rows a page and
              // the bottom border.
              SizedBox(
                height: headingRowHeight + _rowsPerPage * dataRowHeight + 2,
                child: table,
              ),
              TablePager(
                controller: _paginator,
                choices: _rowsPerPageChoices,
              ),
            ],
          ),
        ),
      ),
    );
  }

  List<DataColumn> _buildColumns(
    List<FieldTemplate> tableColumns,
    BuildContext context, {
    bool editMode = true,
    required double numberWidth,
    required double Function(String heading) buttonWidth,
  }) {
    // A row's edit and delete at its start, after its checkbox: on a
    // narrow phone they show without scrolling sideways, whatever the
    // number of values ([RepeatTableDataSource.getRow] lays the cells out
    // in this order).
    return [
      if (editMode)
        DataColumn2(
            fixedWidth: buttonWidth(S.of(context).edit),
            label: Text(
              S.of(context).edit,
              softWrap: true,
            )),
      if (editMode)
        DataColumn2(
            fixedWidth: buttonWidth(S.of(context).delete),
            label: Text(
              S.of(context).delete,
              softWrap: true,
            )),
      DataColumn2(label: const Text('#'), fixedWidth: numberWidth),
      ...tableColumns
          .asMap()
          .entries
          .map((e) => DataColumn2(
              label: Text(
                  '${getItemLocalString(e.value.label.unlock, defaultString: e.value.name)}'),
              numeric: e.value.type.isNumeric))
          .toList(),
    ];
  }

  Future<void> _showEditPanel(
    BuildContext context,
    FormInstance formInstance,
    RepeatItemInstance repeatItem, {
    required bool isNew,
    bool? formWasDirtyBeforeEdit,
    bool? formWasTouchedBeforeEdit,
  }) async {
    var currentItem = repeatItem;
    var currentIsNew = isNew;
    var wasDirtyBeforeEdit = formWasDirtyBeforeEdit;
    var wasTouchedBeforeEdit = formWasTouchedBeforeEdit;

    while (context.mounted) {
      final action = await _editRow(
        context,
        formInstance,
        currentItem,
        isNew: currentIsNew,
        formWasDirtyBeforeEdit: wasDirtyBeforeEdit,
        formWasTouchedBeforeEdit: wasTouchedBeforeEdit,
      );
      // A row added and saved shows, on whichever page holds it: else a
      // row added to a full page lands on the next, unseen, and reads as
      // not saved.
      if (currentIsNew &&
          (action == RepeatRowEditResult.saved ||
              action == RepeatRowEditResult.savedAndAddAnother)) {
        _showPageOf(currentItem);
      }
      if (action != RepeatRowEditResult.savedAndAddAnother ||
          !context.mounted) {
        return;
      }

      wasDirtyBeforeEdit = formInstance.form.dirty;
      wasTouchedBeforeEdit = formInstance.form.touched;
      currentItem = formInstance.onAddRepeatedItem(_repeatInstance);
      currentIsNew = true;
      _dataSource.replaceItems(_repeatInstance.elements);
    }
  }

  Future<RepeatRowEditResult?> _editRow(
    BuildContext context,
    FormInstance formInstance,
    RepeatItemInstance repeatItem, {
    required bool isNew,
    bool? formWasDirtyBeforeEdit,
    bool? formWasTouchedBeforeEdit,
  }) async {
    final enclosingSession = RepeatRowEditSessionScope.maybeOf(context);
    formInstance.materializeRepeatItem(repeatItem);
    final session = RepeatRowEditSession(
      formInstance: formInstance,
      parent: _repeatInstance,
      item: repeatItem,
      isNew: isNew,
      formWasDirtyBeforeEdit: formWasDirtyBeforeEdit,
      formWasTouchedBeforeEdit: formWasTouchedBeforeEdit,
    );
    RepeatRowEditResult? action;
    final navigator = Navigator.of(context);
    final route = MaterialPageRoute<RepeatRowEditResult>(
      builder: (_) => FormMetadataWidget(
        formMetadata: formInstance.formMetadata,
        child: ReactiveForm(
          formGroup: repeatItem.elementControl,
          child: Builder(builder: (context) {
            final title =
                '${S.of(context).editItem}: ${_repeatInstance.template.itemTitle ?? _repeatInstance.label}';

            return EditRowScreen(
              title: title,
              item: repeatItem,
              session: session,
              onSave: () async {
                // A save of the record deletes what a rule hides; asked
                // first. A row of a row saves with its row, later.
                if (!await saveRowAskingFirst(context, session,
                    enclosingSession: enclosingSession)) {
                  return false;
                }
                _dataSource.replaceItems(_repeatInstance.elements);
                return true;
              },
              onSaveError: (error, stackTrace) {
                DExceptionReporter.instance.report(
                  error,
                  stackTrace: stackTrace,
                  showToUser: true,
                );
              },
            );
          }),
        ),
      ),
    );
    try {
      action = await navigator.push(route);
      await route.completed;
    } finally {
      if (action == RepeatRowEditResult.discarded) {
        session.discard();
      } else {
        formInstance.dematerializeRepeatItem(repeatItem);
      }
      _dataSource.replaceItems(_repeatInstance.elements);
    }
    return action;
  }
}
