import 'package:datarunmobile/commons/custom_widgets/looked_up_texts.dart';
import 'package:datarunmobile/commons/custom_widgets/place_label.dart';
import 'package:datarunmobile/commons/custom_widgets/status_badge.dart';
import 'package:datarunmobile/core/data_instance/field_value.dart';
import 'package:datarunmobile/core/form/element_template/get_item_local_string.dart';
import 'package:datarunmobile/core/form/element_template/template.dart';
import 'package:datarunmobile/core/util/place_label.dart';
import 'package:datarunmobile/database/shared/form_template_model.dart';
import 'package:datarunmobile/database/shared/submission_summary.dart';
import 'package:datarunmobile/features/data_instance/presentation/cell_widgets/edit_action_icon_cell.dart';
import 'package:datarunmobile/features/data_instance/presentation/cell_widgets/table_widgets.dart';
import 'package:datarunmobile/generated/l10n.dart';
import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart';
import 'package:intl/intl.dart';

/// The page of records the records table shows, read by the table's own
/// load, and what each row's cells hold: the state, the edit or view
/// action, the place while the records span places, the form's summary
/// fields, then the created and modified dates.
class PaginatedTableSource extends ChangeNotifier {
  PaginatedTableSource({
    required FormTemplateModel templateModel,
    this.disabledCellColor,
    this.onEdit,
    this.assignmentId,
    bool showOrgUnit = false,
    this.onFailedSyncClicked,
    this.onSelectedItem,
  })  : _templateModel = templateModel,
        _showOrgUnit = showOrgUnit {
    // A label or a name read: the rows' spoken labels are made again.
    _lookups.addListener(() {
      _labels.clear();
      notifyListeners();
    });
  }

  List<SubmissionSummary> _data = [];

  /// The form's latest version, whose fields are the cells; a new one (a
  /// sync run stored it) takes its place, and the rows are built again.
  FormTemplateModel get templateModel => _templateModel;
  FormTemplateModel _templateModel;
  set templateModel(FormTemplateModel model) {
    _templateModel = model;
    _fields = _summaryFieldsOf(model);
    _labels.clear();
    notifyListeners();
  }

  final String? assignmentId;

  /// A cell names each record's place: the records shown span places.
  bool get showOrgUnit => _showOrgUnit;
  bool _showOrgUnit;
  set showOrgUnit(bool show) {
    _showOrgUnit = show;
    _labels.clear();
  }

  final Function(SubmissionSummary submission)? onEdit;
  final Function(SubmissionSummary submission)? onFailedSyncClicked;
  final Function(String submission)? onSelectedItem;

  /// A deleted record's row colour.
  final WidgetStateProperty<Color?>? disabledCellColor;

  /// The labels and names the rows' spoken values look up.
  final _lookups = LookedUpTexts();

  /// Each record's spoken label, by its id, as last made.
  final _labels = <String, String>{};

  Set<String> _selectedItems = {};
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
    _labels.clear();
    notifyListeners();
  }

  /// A helper to update backing data and notify the table
  void updateSelectedItems({required Iterable<String> ids}) {
    _selectedItems = ids.toSet();
    notifyListeners();
  }

  /// The options' labels and the names are read again: a sync run stored
  /// them.
  void forgetLookups() {
    _lookups.forget();
    _labels.clear();
    notifyListeners();
  }

  /// The records that the filter finds, on every page.
  int get rowCount => _totalRowCount;

  /// The record at [index] of all the filter finds, when the page read
  /// holds it.
  SubmissionSummary? recordAt(int index) {
    final local = index - _offset;
    return local < 0 || local >= _data.length ? null : _data[local];
  }

  bool isSelected(SubmissionSummary record) =>
      _selectedItems.contains(record.id);

  /// The fields shown, one column each.
  late List<Template> _fields = _summaryFieldsOf(_templateModel);

  static List<Template> _summaryFieldsOf(FormTemplateModel model) =>
      model.fields.where((f) => f.showInSummary).toList();

  /// The columns before the fields: the state, the action, the place.
  int get _leading => showOrgUnit ? 3 : 2;

  /// [d]'s cell in [column], in the order of the table's columns.
  Widget cellOf(SubmissionSummary d, int column) {
    final fields = _fields;
    return switch (column) {
      0 => _statusCell(d),
      1 => EditActionIconCell(
          onPressed: () => onEdit?.call(d),
          submissionId: d.id,
        ),
      2 when showOrgUnit => _orgUnitCell(d),
      final c when c - _leading < fields.length => Center(
          child: SubmissionTableCell(
            fieldValue: d.formData.get(fields[c - _leading].path!),
          ),
        ),
      final c when c - _leading == fields.length =>
        DateCell(date: d.createdDate?.toLocal()),
      _ => DateCell(date: d.lastModifiedDate?.toLocal()),
    };
  }

  Widget _statusCell(SubmissionSummary d) => StatusCell(
      syncStatus: d.syncStatus,
      deleted: d.deleted,
      onTap: _failed(d) ? () => onFailedSyncClicked?.call(d) : null);

  bool _failed(SubmissionSummary d) =>
      d.syncStatus.isSyncFailed || d.syncStatus.isRefused;

  /// The record's place on one line: its name, then its code, the name
  /// cut first; the whole on long-press, in that order.
  Widget _orgUnitCell(SubmissionSummary d) {
    final name = d.orgUnitName;
    return Tooltip(
      message:
          name == null ? '' : placeShownOf(name: name, code: d.orgUnitCode),
      child: name == null
          ? const SizedBox.shrink()
          : PlaceLabel(
              name: name,
              code: d.orgUnitCode,
              layout: PlaceLabelLayout.oneLine),
    );
  }

  /// [d]'s row as a screen reader says it, one node a row: each column's
  /// header and what its cell shows, those with nothing left out; the
  /// action is the node's ([actionsOf]). A value that takes a lookup (an
  /// option's label, a team's name) joins once it is read.
  String spokenLabelOf(SubmissionSummary d) =>
      _labels[d.id] ??= _spokenLabelOf(d);

  String _spokenLabelOf(SubmissionSummary d) {
    final s = S.current;
    // As the date cells show them ([DateCell]), in the language of now.
    final format =
        _dateFormats[Intl.getCurrentLocale()] ??= DateFormat.yMMMMd().add_jm();
    String date(DateTime? date) =>
        date == null ? '' : format.format(date.toLocal());
    final name = d.orgUnitName;
    return [
      (s.status, d.deleted ? '' : recordStateWord(d.syncStatus)),
      if (showOrgUnit)
        (
          s.place,
          name == null ? '' : placeSpokenOf(name: name, code: d.orgUnitCode),
        ),
      for (final field in _fields)
        (
          getItemLocalString(field.label.unlock, defaultString: field.name),
          _spokenValue(d.formData.get(field.path!)),
        ),
      (s.created, date(d.createdDate)),
      (s.modified, date(d.lastModifiedDate)),
    ]
        .where((column) => column.$2.isNotEmpty)
        .map((column) => '${column.$1}: ${column.$2}')
        .join(', ');
  }

  static final _dateFormats = <String, DateFormat>{};

  String _spokenValue(FieldValue? value) =>
      submissionCellText(value) ??
      _lookups.textOf(
          submissionCellLookupKey(value!), () => submissionCellLookup(value)) ??
      '';

  /// What [d]'s row offers a screen reader besides its tap (a tick): its
  /// record opened, and why it was not sent, where it was not.
  Map<CustomSemanticsAction, VoidCallback> actionsOf(SubmissionSummary d) => {
        CustomSemanticsAction(label: S.current.editView): () => onEdit?.call(d),
        if (_failed(d) && !d.deleted)
          CustomSemanticsAction(label: S.current.syncDetails): () =>
              onFailedSyncClicked?.call(d),
      };

  @override
  void dispose() {
    _lookups.dispose();
    super.dispose();
  }
}
