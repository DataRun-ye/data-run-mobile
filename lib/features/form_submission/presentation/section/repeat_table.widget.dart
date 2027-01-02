import 'dart:math' as math;

import 'package:datarunmobile/commons/custom_widgets/lazy_table.dart';
import 'package:datarunmobile/commons/custom_widgets/table_heading.dart';
import 'package:datarunmobile/commons/custom_widgets/table_pager.dart';
import 'package:datarunmobile/core/form/element_template/field_template.entity.dart';
import 'package:datarunmobile/core/form/element_template/get_item_local_string.dart';
import 'package:datarunmobile/core/common/confirmation_service.dart';
import 'package:datarunmobile/app/di/injection.dart';
import 'package:datarunmobile/database/shared/value_type.dart';
import 'package:datarunmobile/features/form_submission/application/element/form_element.dart';
import 'package:datarunmobile/features/form_submission/application/element/form_instance.dart';
import 'package:datarunmobile/features/form_submission/presentation/section/repeat_row_editor.dart';
import 'package:datarunmobile/features/form_submission/presentation/section/repeat_table_rows_source.dart';
import 'package:datarunmobile/features/form_submission/presentation/section/repeat_row_edit_result.dart';
import 'package:datarunmobile/features/scanned_code/application/scanned_rows.dart';
import 'package:datarunmobile/features/scanned_code/presentation/continuous_scan_screen.dart';
import 'package:datarunmobile/features/scanned_code/presentation/scan_totals.dart';
import 'package:datarunmobile/features/scanned_code/presentation/scan_words.dart';
import 'package:datarunmobile/generated/l10n.dart';
import 'package:flutter/material.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';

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

/// A repeat's rows, a page at a time, in a table that builds only the
/// cells in view ([LazyTable]), its height a page's: each row ticked to
/// delete the rows chosen, its edit and delete, its number and its values.
/// The app's pager ([TablePagerView]) under it pages it.
class RepeatTableState extends ConsumerState<RepeatTable> {
  late final RepeatTableDataSource _dataSource;
  late final RepeatSection _repeatInstance;

  /// The index of the page's first row.
  int _firstRow = 0;

  /// The rows a page, as the pager last set them: the table's height
  /// follows them.
  int _rowsPerPage = _rowsPerPageChoices.first;

  static const _rowsPerPageChoices = [5, 10, 25, 50];

  /// The rows a continuous scan adds here (scan-flow design 2.2); null
  /// when the repeat holds no scanned-code field set for scanning.
  ScannedRows? _scan;

  /// Whether the scan adds every row the repeat can hold
  /// ([ScannedRows.addsEveryRow]): the table then offers no «إضافة صف».
  late final bool _scanAddsEveryRow;

  /// What the headings' room measured, kept while the text size and the
  /// language hold.
  TableHeadings? _headings;

  /// The id of the repeat's scan field, a scanned-code field with scan
  /// settings, whose codes name the rows: its column is the table's first,
  /// and stays in view as the table scrolls sideways while each other
  /// column fits whole beside it. Null when the repeat has none.
  String? _identityFieldId;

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
    if (items.isEmpty) {
      return;
    }

    final confirmedItems = List<RepeatItemInstance>.of(items);
    if (await _confirmDelete(confirmedItems.length)) {
      _delete(confirmedItems);
    }
  }

  /// The table's confirm of a delete of [count] rows: true once confirmed.
  /// The row editor's «حذف الصف» asks it while the editor is still open.
  Future<bool> _confirmDelete(int count) async {
    if (!mounted) {
      return false;
    }
    return askToConfirm(
      context: context,
      title: S.of(context).confirm,
      body: S.of(context).confirmDeleteItemsSelected(count),
      confirmLabel: S.of(context).delete,
    );
  }

  void _delete(List<RepeatItemInstance> items) {
    if (!mounted) {
      return;
    }
    final formInstance = appLocator<FormInstance>();
    formInstance.removeRepeatedItems(items, _repeatInstance);
    _dataSource.replaceItems(_repeatInstance.elements);
    _moveToLastAvailablePage();
    _repeatInstance.elementControl.markAsTouched();
  }

  /// The first row of the last page.
  int get _lastPageStart {
    final rowCount = _dataSource.rowCount;
    return rowCount == 0 ? 0 : ((rowCount - 1) ~/ _rowsPerPage) * _rowsPerPage;
  }

  void _moveToLastAvailablePage() {
    if (!mounted || _firstRow <= _lastPageStart) return;
    setState(() => _firstRow = _lastPageStart);
  }

  /// Shows the page that starts at [firstRow].
  void _goTo(int firstRow) {
    if (firstRow != _firstRow) setState(() => _firstRow = firstRow);
  }

  /// Shows the page that holds [item], if the table still lists it.
  void _showPageOf(RepeatItemInstance item) {
    if (!mounted) return;
    final index =
        _repeatInstance.elements.indexWhere((row) => identical(row, item));
    if (index < 0) return;
    _goTo(index ~/ _rowsPerPage * _rowsPerPage);
  }

  @override
  void initState() {
    super.initState();
    _repeatInstance = widget.repeatInstance;
    _dataSource = RepeatTableDataSource(
      elements: widget.repeatInstance.elements,
      referenceAssignmentUid:
          appLocator<FormInstance>().formMetadata.assignmentId,
      form: appLocator<FormInstance>().formFlatTemplate,
      // The record's codes at each scanned-code column follow every change
      // to them: the column is gathered again only then.
      codeChanges: (fieldId) => appLocator<FormInstance>()
          .rowCodes(widget.repeatInstance, fieldId)
          .changes,
      onEdit: onEdit,
      onDelete: onDelete,
      onSelectionChanged: () {
        if (mounted) {
          setState(() {});
        }
      },
      editable: widget.repeatInstance.elementControl.enabled,
    );
    // The rows, their ticks and the names their spoken values look up, as
    // they change.
    _dataSource.addListener(_rebuild);
    _scan = ScannedRows.of(appLocator<FormInstance>(), _repeatInstance);
    final templates = appLocator<FormInstance>().formFlatTemplate;
    _scanAddsEveryRow =
        ScannedRows.addsEveryRow(templates, _repeatInstance.template);
    _identityFieldId =
        ScannedRows.codeFieldOf(templates, _repeatInstance.template)?.id;
  }

  void _rebuild() {
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    _scan?.dispose();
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
    // Each heading's room, measured: its column is never narrower, and the
    // heading row grows for the lines they take ([TableHeadings]); a row
    // holds a line of the text size.
    final headings = _headings = TableHeadings.of(context, kept: _headings);
    final dataStyle =
        DataTableTheme.of(context).dataTextStyle ?? theme.textTheme.bodyMedium!;
    final dataLine =
        scaler.scale(dataStyle.fontSize ?? 14) * (dataStyle.height ?? 1.43);
    final dataRowHeight = math
        .max(kMinInteractiveDimension, (dataLine + 12).ceilToDouble())
        .toDouble();
    const horizontalMargin = 16.0;
    const columnSpacing = 12.0;
    final direction = Directionality.of(context);
    double widthOf(String text, TextStyle style) {
      final painter = TextPainter(
        text: TextSpan(text: text, style: style),
        textDirection: direction,
        textScaler: scaler,
        maxLines: 1,
      )..layout();
      final width = painter.width;
      painter.dispose();
      return width;
    }

    // The row's number and the two buttons take what their heading and
    // content need; a value's column 96 dp, wider with the text and for its
    // heading, and wider still when the screen has room. A narrow phone
    // scrolls the table sideways.
    final digits = '0' * math.max(3, '${_dataSource.rowCount}'.length);
    final numberWidth =
        math.max(headings.widthOf('#'), widthOf(digits, dataStyle)) +
            columnSpacing;
    double buttonWidth(String heading) =>
        math.max(kMinInteractiveDimension, headings.widthOf(heading)) +
        columnSpacing;
    // A scanned code's column takes what its heading and its widest cell
    // need, the cell's icon included: the tail that tells its rows apart
    // is never cut (scan-flow design 1.7). Its cells' words are gathered
    // again only when the rows or their codes change, the same set
    // meanwhile, and measured again only then.
    final codeTexts = {
      for (final field in tableColumns)
        if (field.type == ValueType.ScannedCode)
          field.id: _dataSource.codeCellTextsOf(field.id),
    };
    final widestCodes = useMemoized(
        () => {
              for (final MapEntry(:key, :value) in codeTexts.entries)
                key: value.fold(
                    0.0,
                    (widest, text) =>
                        math.max(widest, widthOf(text, dataStyle))),
            },
        [
          for (final MapEntry(:key, :value) in codeTexts.entries) ...[
            key,
            value,
          ],
          scaler,
          dataStyle,
          direction,
        ]);
    final iconWidth = IconTheme.of(context).size ?? 24;
    // The page's rows; the table's row n is the page's. A page with fewer
    // rows keeps its height as empty space, not as blank rows with
    // checkboxes that read as rows to fill.
    final first = _firstRow;
    final rows =
        math.max(0, math.min(_rowsPerPage, _dataSource.rowCount - first));
    final selectable = _dataSource.editable && rows > 0;

    Widget table(double room) {
      // A heading wraps no wider than the room its column has on the
      // screen, so that it shows whole when scrolled to: column [index] of
      // [count] ([_buildColumns]), none pinned beside it (the scan field's
      // column stays only when every other fits beside it).
      final count = tableColumns.length + (_dataSource.editable ? 2 : 0) + 1;
      double capOf(int index) => TableHeadings.capIn(room,
          beside: columnSpacing +
              lazyTableEdgeOf(index,
                  count: count,
                  horizontalMargin: horizontalMargin,
                  selectable: selectable));
      // A scanned code's column is the first when it names the rows, and
      // the last when it is the last value.
      final lastValue = tableColumns
          .where((field) => field.id != _identityFieldId)
          .lastOrNull;
      // Whole pixels: a fraction lost in the layout would cut the tail.
      double codeWidth(FieldTemplate field) =>
          math
              .max(
                  headings.widthOf(_headingOf(field),
                      cap: capOf(field.id == _identityFieldId
                          ? 0
                          : field == lastValue
                              ? count - 1
                              : 1)),
                  iconWidth + 4 + (widestCodes[field.id] ?? 0))
              .ceilToDouble() +
          columnSpacing;
      final columns = _buildColumns(tableColumns, context,
          editMode: _dataSource.editable,
          numberWidth: numberWidth,
          buttonWidth: buttonWidth,
          codeWidth: codeWidth);
      assert(columns.length == count);
      final codeFirst =
          tableColumns.any((field) => field.id == _identityFieldId);
      final fixedWidth = columns.fold<double>(
          0, (sum, column) => sum + (column.share.fixed ?? 0));
      // The checkbox column and the table's margins, as DataTable2 counted
      // them.
      const checkboxAndMargins =
          2 * horizontalMargin + Checkbox.width + horizontalMargin;
      final sharedColumns =
          columns.where((column) => column.share.fixed == null).length;
      final minWidth =
          checkboxAndMargins + fixedWidth + sharedColumns * 96 * textScale + 1;
      final widths = lazyTableWidthsFilling(
        room: room,
        minWidth: minWidth,
        shares: [for (final column in columns) column.share],
        least: [
          for (final (index, column) in columns.indexed)
            column.share.fixed == null
                ? headings.widthOf(column.words, cap: capOf(index)) +
                    columnSpacing
                : 0,
        ],
        // No column wider than the room it scrolls in, so that its heading
        // shows whole there.
        most: [
          for (final (index, column) in columns.indexed)
            column.share.fixed == null ? capOf(index) + columnSpacing : null,
        ],
        horizontalMargin: horizontalMargin,
        selectable: selectable,
      );
      final headingRowHeight = headings.rowHeight([
        for (final (index, column) in columns.indexed)
          (
            column.words,
            widths[index] -
                LazyTable.paddingOf(index,
                        columnCount: columns.length,
                        selectable: selectable,
                        horizontalMargin: horizontalMargin,
                        columnSpacing: columnSpacing)
                    .horizontal,
          ),
      ], least: 56);
      // The scan field's codes stay at the table's start edge as it
      // scrolls sideways, as a summary's labels do: each row's name in
      // view whatever column shows beside it. Only while each column that
      // scrolls beside them fits there whole, as laid out at this text
      // size: past that (a narrow phone at a large text) a column could
      // never be read whole, and the whole table scrolls instead, the code
      // column still first.
      final codeAndCheckbox =
          (selectable ? LazyTable.selectionWidth(horizontalMargin) : 0) +
              widths.first;
      final widestBeside = widths.skip(1).fold<double>(0, math.max);
      final pinned =
          codeFirst && room - codeAndCheckbox >= widestBeside ? 1 : 0;
      final lazyTable = LazyTable(
        columns: [
          for (final (index, column) in columns.indexed)
            LazyTableColumn(
              width: widths[index],
              label: TableHeaderLabel(label: column.words, centered: false),
              tooltip: column.tooltip ? column.words : null,
              numeric: column.numeric,
            ),
        ],
        rowCount: rows,
        headingRowHeight: headingRowHeight,
        rowHeight: dataRowHeight,
        horizontalMargin: horizontalMargin,
        columnSpacing: columnSpacing,
        // As the PaginatedDataTable2 it replaces: a divider under the
        // header and each row, no frame.
        showBottomBorder: true,
        decoration: const BoxDecoration(),
        selection: selectable
            ? LazyTableSelection(
                isSelected: (row) => _dataSource.isSelected(first + row),
                onChanged: (row, selected) =>
                    _dataSource.setSelected(first + row, selected),
                onChangedAll: (selected) =>
                    _dataSource.setSelectedRange(first, _rowsPerPage, selected),
              )
            : null,
        pinnedColumnCount: pinned,
        pinnedColumnsColor:
            pinned > 0 ? theme.colorScheme.surfaceContainer : null,
        cornerColor: pinned > 0
            ? theme.colorScheme.primaryContainer.withValues(alpha: 0.7)
            : null,
        cellBuilder: (_, row, column) =>
            _dataSource.cellOf(first + row, columns[column].cell),
        rowSemanticsLabel: (row) => _dataSource.spokenLabelOf(first + row),
        rowSemanticsActions: (row) => _dataSource.actionsOf(first + row),
      );
      // A page's rows show whole: the headings, the rows a page and the
      // bottom border.
      return SizedBox(
        height: headingRowHeight + _rowsPerPage * dataRowHeight + 2,
        child: lazyTable,
      );
    }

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
              label: Text(s.deleteCount(selected)),
            ),
          if (_scan case final scan?)
            FilledButton.icon(
              key: const ValueKey('repeat-scan'),
              onPressed: _dataSource.editable
                  ? () async {
                      await ContinuousScanScreen.open(context, scan);
                      _dataSource.replaceItems(_repeatInstance.elements);
                    }
                  : null,
              icon: const Icon(Icons.qr_code_scanner),
              label: Text(s.scanRows),
            ),
          if (!_scanAddsEveryRow)
            ElevatedButton.icon(
              key: const ValueKey('repeat-add'),
              onPressed: _dataSource.editable
                  ? () async {
                      final formWasDirty = formInstance.form.dirty;
                      final formWasTouched = formInstance.form.touched;
                      final repeatItem =
                          formInstance.appendRow(_repeatInstance);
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
              label: Text(s.addRow),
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
              if (_scan case final scan? when _dataSource.rowCount > 0)
                Padding(
                  padding: const EdgeInsetsDirectional.fromSTEB(16, 0, 16, 8),
                  child: _ScanTotals(scan: scan),
                ),
              LayoutBuilder(
                  builder: (context, constraints) =>
                      table(constraints.maxWidth)),
              TablePagerView(
                first: _firstRow,
                perPage: _rowsPerPage,
                total: _dataSource.rowCount,
                choices: _rowsPerPageChoices,
                onFirst: () => _goTo(0),
                onPrevious: () => _goTo(math.max(0, _firstRow - _rowsPerPage)),
                onNext: () => _goTo(_firstRow + _rowsPerPage),
                onLast: () => _goTo(_lastPageStart),
                // The rows shown stay in view: the page, at the new size,
                // that holds the first row shown.
                onRowsPerPage: (size) => setState(() {
                  _rowsPerPage = size;
                  _firstRow = _firstRow ~/ size * size;
                }),
              ),
            ],
          ),
        ),
      ),
    );
  }

  List<_RepeatColumn> _buildColumns(
    List<FieldTemplate> tableColumns,
    BuildContext context, {
    bool editMode = true,
    required double numberWidth,
    required double Function(String heading) buttonWidth,
    required double Function(FieldTemplate field) codeWidth,
  }) {
    // A row's edit and delete at its start, after its checkbox: on a
    // narrow phone they show without scrolling sideways, whatever the
    // number of values; then its number and its values, in the order
    // [RepeatTableDataSource.cellOf] lays the cells out. In a repeat with a
    // scan field, that field's codes come first, before even the edit:
    // they name the rows ([_identityFieldId]).
    final actions = editMode ? 2 : 0;
    final values = [
      for (final (index, field) in tableColumns.indexed)
        (
          share: (
            fixed:
                field.type == ValueType.ScannedCode ? codeWidth(field) : null,
            weight: 1.0
          ),
          words: _headingOf(field),
          tooltip: true,
          numeric: field.type.isNumeric,
          cell: actions + 1 + index,
        ),
    ];
    final identity =
        tableColumns.indexWhere((field) => field.id == _identityFieldId);
    return [
      if (identity >= 0) values[identity],
      if (editMode)
        (
          share: (fixed: buttonWidth(S.of(context).edit), weight: 1.0),
          words: S.of(context).edit,
          tooltip: false,
          numeric: false,
          cell: 0,
        ),
      if (editMode)
        (
          share: (fixed: buttonWidth(S.of(context).delete), weight: 1.0),
          words: S.of(context).delete,
          tooltip: false,
          numeric: false,
          cell: 1,
        ),
      (
        share: (fixed: numberWidth, weight: 1.0),
        words: '#',
        tooltip: false,
        numeric: false,
        cell: actions,
      ),
      for (final (index, column) in values.indexed)
        if (index != identity) column,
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
      currentItem = formInstance.appendRow(_repeatInstance);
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
  }) =>
      editRepeatRow(
        context,
        formInstance,
        _repeatInstance,
        repeatItem,
        isNew: isNew,
        formWasDirtyBeforeEdit: formWasDirtyBeforeEdit,
        formWasTouchedBeforeEdit: formWasTouchedBeforeEdit,
        onRowsChanged: () => _dataSource.replaceItems(_repeatInstance.elements),
        // The editor's «حذف الصف» asks the table's confirm while the
        // editor is still open, then deletes as the table's delete does.
        confirmDelete: () => _confirmDelete(1),
        onDelete: (row) => _delete([row]),
      );
}

/// The record's totals of [scan]'s rows (scan-flow design S11), kept
/// current with the expected count its header holds.
class _ScanTotals extends StatelessWidget {
  const _ScanTotals({required this.scan});

  final ScannedRows scan;

  @override
  Widget build(BuildContext context) {
    final words = ScanWords(scan.settings,
        Localizations.localeOf(context).languageCode, S.of(context));
    Widget line() => ScanTotalsLine(
        key: const ValueKey('repeat-scan-totals'),
        totals: scan.totals,
        words: words);
    final expected = scan.expectedField?.mountedControl;
    if (expected == null) return line();
    return StreamBuilder<Object?>(
      stream: expected.valueChanges,
      builder: (context, _) => line(),
    );
  }
}

/// A value column's heading: its field's label.
String _headingOf(FieldTemplate field) =>
    '${getItemLocalString(field.label.unlock, defaultString: field.name)}';

/// A column of a repeat's table before its width: its share of the
/// table's room ([lazyTableWidthsFilling]), its heading's words
/// ([TableHeaderLabel]), whether a long press gives them (a field's label,
/// which can be of any length), whether it holds numbers, and the column
/// of [RepeatTableDataSource.cellOf] it shows.
typedef _RepeatColumn = ({
  LazyTableShare share,
  String words,
  bool tooltip,
  bool numeric,
  int cell,
});
