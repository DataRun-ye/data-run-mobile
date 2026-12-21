import 'package:datarunmobile/commons/custom_widgets/place_label.dart';
import 'package:datarunmobile/core/util/place_label.dart';
import 'package:datarunmobile/database/shared/form_template_model.dart';
import 'package:datarunmobile/database/shared/submission_summary.dart';
import 'package:datarunmobile/features/data_instance/presentation/cell_widgets/edit_action_icon_cell.dart';
import 'package:datarunmobile/features/data_instance/presentation/cell_widgets/table_widgets.dart';
import 'package:flutter/material.dart';

class PaginatedTableSource extends DataTableSource {
  PaginatedTableSource({
    required FormTemplateModel templateModel,
    this.disabledCellColor,
    this.onEdit,
    this.assignmentId,
    this.showOrgUnit = false,
    this.onFailedSyncClicked,
    this.onSelectedItem,
  }) : _templateModel = templateModel;

  List<SubmissionSummary> _data = [];

  /// The form's latest version, whose fields are the cells; a new one (a
  /// sync run stored it) takes its place, and the rows are built again.
  FormTemplateModel get templateModel => _templateModel;
  FormTemplateModel _templateModel;
  set templateModel(FormTemplateModel model) {
    _templateModel = model;
    notifyListeners();
  }

  final String? assignmentId;

  /// A cell names each record's place: the records shown span places.
  bool showOrgUnit;
  final Function(SubmissionSummary submission)? onEdit;
  final Function(SubmissionSummary submission)? onFailedSyncClicked;
  final Function(String submission)? onSelectedItem;
  final WidgetStateProperty<Color?>? disabledCellColor;

  Set<String> _selectedItems = {};

  int get _selectedCount => _selectedItems.length;
  int _totalRowCount = 0;
  int _offset = 0;

  /// A helper to update your backing data and notify the table
  void update({
    required List<SubmissionSummary> pageData,
    required int total,
    required int offset,
  }) {
    _data = pageData;
    _totalRowCount = total;
    _offset = offset;
    notifyListeners();
  }

  /// A helper to update backing data and notify the table
  void updateSelectedItems({required Iterable<String> ids}) {
    _selectedItems = ids.toSet();
    notifyListeners();
  }

  /// Called by PaginatedDataTable to know how many rows exist
  @override
  int get rowCount => _totalRowCount;

  /// We know exactly how many: no “approximate”
  @override
  bool get isRowCountApproximate => false;

  @override
  int get selectedRowCount => _selectedCount;

  @override
  DataRow? getRow(int index) {
    final local = index - _offset;
    if (local < 0 || local >= _data.length) {
      return null;
    }
    final item = _data[local];
    return DataRow.byIndex(
      color:
          item.deleted && disabledCellColor != null ? disabledCellColor : null,
      index: item.id.hashCode,
      selected: _selectedItems.contains(item.id),
      onSelectChanged: (selected) => onSelectedItem?.call(item.id),
      cells: [
        _getStatusCell(item),
        _getEditCell(item),
        if (showOrgUnit) _getOrgUnitCell(item),
        ..._getFieldsCells(item),
        ..._getDateCells(item),
      ],
    );
  }

  DataCell _getStatusCell(SubmissionSummary d) {
    return DataCell(StatusCell(
        syncStatus: d.syncStatus,
        deleted: d.deleted,
        onTap: d.syncStatus.isSyncFailed || d.syncStatus.isRefused
            ? () => onFailedSyncClicked?.call(d)
            : null));
  }

  DataCell _getEditCell(SubmissionSummary d) {
    return DataCell(EditActionIconCell(
      onPressed: () => onEdit?.call(d),
      submissionId: d.id,
    ));
  }

  /// The record's place on one line: its name, then its code, the name
  /// cut first; the whole on long-press, in that order.
  DataCell _getOrgUnitCell(SubmissionSummary d) {
    final name = d.orgUnitName;
    return DataCell(Tooltip(
      message:
          name == null ? '' : placeShownOf(name: name, code: d.orgUnitCode),
      child: name == null
          ? const SizedBox.shrink()
          : PlaceLabel(
              name: name,
              code: d.orgUnitCode,
              layout: PlaceLabelLayout.oneLine),
    ));
  }

  List<DataCell> _getFieldsCells(SubmissionSummary d) {
    return templateModel.fields
        .where((f) => f.showInSummary)
        .map((f) => DataCell(Center(
              child: SubmissionTableCell(
                fieldValue: d.formData.get(f.path!),
              ),
            )))
        .toList();
  }

  List<DataCell> _getDateCells(SubmissionSummary d) {
    return [
      DataCell(DateCell(date: d.createdDate?.toLocal())),
      DataCell(DateCell(date: d.lastModifiedDate?.toLocal())),
    ];
  }
}
