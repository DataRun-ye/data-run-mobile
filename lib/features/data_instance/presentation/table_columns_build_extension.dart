import 'package:datarunmobile/commons/custom_widgets/lazy_table.dart';
import 'package:datarunmobile/commons/custom_widgets/table_heading.dart';
import 'package:datarunmobile/core/form/element_template/get_item_local_string.dart';
import 'package:datarunmobile/database/shared/form_template_model.dart';
import 'package:datarunmobile/features/data_instance/application/models.dart';
import 'package:datarunmobile/generated/l10n.dart';
import 'package:flutter/material.dart';

/// A column of the records table before its width: its header, the
/// header's text on a long-press, its share of the table's room
/// ([lazyTableWidthsFilling]), whether it holds numbers, and the header's
/// words when it is words ([TableHeaderLabel]), whose room the table
/// measures ([TableHeadings]); null for an icon's.
typedef RecordsColumn = ({
  Widget label,
  String tooltip,
  LazyTableShare share,
  bool numeric,
  String? words,
});

/// A column's share of the room left by the fixed ones, as DataTable2's
/// sizes gave it: small two thirds of a medium one.
const _small = 0.67;
const _medium = 1.0;

/// The records table's columns, in the order of its cells
/// ([PaginatedTableSource.cellOf]).
mixin TableColumnsBuildExtension {
  List<RecordsColumn> buildColumns(
      FormTemplateModel templateModel, TableAppearance appAppearance,
      {bool showOrgUnit = false}) {
    return [
      _getStatusColumn(appAppearance),
      _getEditColumn(appAppearance),
      if (showOrgUnit)
        (
          tooltip: S.current.place,
          label: TableHeaderLabel(label: S.current.place),
          share: (fixed: null, weight: _medium),
          numeric: false,
          words: S.current.place,
        ),
      ..._getDynamicFormFields(templateModel, appAppearance),
      ..._getDatesColumn(appAppearance),
    ];
  }

  List<RecordsColumn> _getDynamicFormFields(
      FormTemplateModel templateModel, TableAppearance appAppearance) {
    return templateModel.fields.where((f) => f.showInSummary).map((f) {
      final label = getItemLocalString(f.label.unlock, defaultString: f.name);
      return (
        tooltip: label,
        label: TableHeaderLabel(label: label),
        share: (
          fixed: null,
          weight: appAppearance.compact ? _small : _medium,
        ),
        numeric: f.type?.isNumeric == true,
        words: label,
      );
    }).toList();
  }

  /// The state's narrow column of icons, headed by an icon: its word was
  /// cut at every text size. Its name is its semantic label for a screen
  /// reader, and its tooltip on a long press.
  RecordsColumn _getStatusColumn(TableAppearance appAppearance) {
    return (
      tooltip: S.current.status,
      label: Center(
          child:
              Icon(Icons.cloud_sync_outlined, semanticLabel: S.current.status)),
      share: (
        fixed:
            appAppearance.compact || appAppearance.fixedActionColumns ? 35 : 50,
        weight: _small,
      ),
      numeric: false,
      words: null,
    );
  }

  /// The edit or view action's narrow column of icons, headed as the
  /// state's.
  RecordsColumn _getEditColumn(TableAppearance appAppearance) {
    return (
      tooltip: S.current.editView,
      label: Center(
          child: Icon(Icons.edit_outlined, semanticLabel: S.current.editView)),
      share: (
        fixed:
            appAppearance.compact || appAppearance.fixedActionColumns ? 50 : 70,
        weight: _small,
      ),
      numeric: false,
      words: null,
    );
  }

  List<RecordsColumn> _getDatesColumn(TableAppearance appAppearance) {
    final weight = appAppearance.compact ? _medium : _small;
    return [
      (
        tooltip: S.current.created,
        label: TableHeaderLabel(label: S.current.created),
        share: (fixed: null, weight: weight),
        numeric: false,
        words: S.current.created,
      ),
      (
        tooltip: S.current.modified,
        label: TableHeaderLabel(label: S.current.modified),
        share: (fixed: null, weight: weight),
        numeric: false,
        words: S.current.modified,
      ),
    ];
  }
}
