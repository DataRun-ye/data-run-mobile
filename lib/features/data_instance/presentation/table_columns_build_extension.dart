import 'package:datarunmobile/core/form/element_template/get_item_local_string.dart';
import 'package:datarunmobile/database/shared/form_template_model.dart';
import 'package:data_table_2/data_table_2.dart';
import 'package:datarunmobile/features/data_instance/application/models.dart';
import 'package:datarunmobile/features/data_instance/presentation/cell_widgets/table_header_label.dart';
import 'package:datarunmobile/generated/l10n.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// A ConsumerStatefulWidget holds the DataTableSource
mixin TableColumnsBuildExtension {
  List<DataColumn> buildColumns(FormTemplateModel templateModel, WidgetRef ref,
      TableAppearance appAppearance,
      {bool showOrgUnit = false}) {
    return [
      _getStatusColumn(ref, appAppearance),
      _getEditColumn(ref, appAppearance),
      if (showOrgUnit)
        DataColumn2(
          tooltip: S.current.place,
          label: TableHeaderLabel(label: S.current.place, maxLines: 2),
          size: ColumnSize.M,
        ),
      ..._getDynamicFormFields(templateModel, ref, appAppearance),
      ..._getDatesColumn(ref, appAppearance),
    ];
  }

  List<DataColumn> _getDynamicFormFields(FormTemplateModel templateModel,
      WidgetRef ref, TableAppearance appAppearance) {
    return templateModel.fields
        .where((f) => f.showInSummary)
        .map(
          (f) => DataColumn2(
              tooltip:
                  getItemLocalString(f.label.unlock, defaultString: f.name),
              label: TableHeaderLabel(
                  label: getItemLocalString(f.label.unlock,
                      defaultString: f.name),
                  maxLines: 2),
              numeric: f.type?.isNumeric == true,
              size: appAppearance.compact ? ColumnSize.S : ColumnSize.M),
        )
        .toList();
  }

  /// The state's narrow column of icons, headed by an icon named by its
  /// tooltip: its word was cut at every text size.
  DataColumn _getStatusColumn(WidgetRef ref, TableAppearance appAppearance) {
    return DataColumn2(
      tooltip: S.current.status,
      label: Center(
          child: Icon(Icons.cloud_sync_outlined,
              semanticLabel: S.current.status)),
      // onSort: (i, asc) =>
      //     ref.read(tablePaginationProvider.notifier).sort('syncStatus', i, asc),
      size: ColumnSize.S,
      fixedWidth: appAppearance.compact || appAppearance.fixedActionColumns ? 35 : 50,
    );
  }

  /// The edit or view action's narrow column of icons, headed as the
  /// state's.
  DataColumn _getEditColumn(WidgetRef ref, TableAppearance appAppearance) {
    return DataColumn2(
      tooltip: S.current.editView,
      label: Center(
          child: Icon(Icons.edit_outlined, semanticLabel: S.current.editView)),
      size: ColumnSize.S,
      fixedWidth: appAppearance.compact || appAppearance.fixedActionColumns ? 50 : 70,
    );
  }

  List<DataColumn> _getDatesColumn(
      WidgetRef ref, TableAppearance appAppearance) {
    return [
      DataColumn2(
        tooltip: S.current.created,
        label: TableHeaderLabel(label: S.current.created, maxLines: 2),
        // onSort: (i, asc) => ref
        //     .read(tablePaginationProvider.notifier)
        //     .sort('createdDate', i, asc),
        size: appAppearance.compact ? ColumnSize.M : ColumnSize.S,
      ),
      DataColumn2(
        tooltip: S.current.modified,
        label: TableHeaderLabel(label: S.current.modified, maxLines: 2),
        // onSort: (i, asc) => ref
        //     .read(tablePaginationProvider.notifier)
        //     .sort('lastModifiedDate', i, asc),
        size: appAppearance.compact ? ColumnSize.M : ColumnSize.S,
      ),
    ];
  }
}
