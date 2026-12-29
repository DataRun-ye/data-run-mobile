import 'package:datarunmobile/database/app_database.dart';
import 'package:datarunmobile/database/shared/form_template_model.dart';
import 'package:datarunmobile/database/shared/submission_status.dart';

import 'records_harness.dart';

/// Movement-like, the summary grouping design's warehouse ledger: each
/// record is one movement at a warehouse, on the record its work day, its
/// kind (opening, IN, OUT or closing), when it was moved, the quantity
/// moved and, in a section of its own, a stock count; and a repeat of
/// lines, each an item and its quantity.
///
/// Every name, label, option and value is invented.
const movementForm = 'form-move';

const movementDay = 'main.wday1';
const movementKind = 'main.trx01';
const movementAt = 'main.mat01';
const movementQuantity = 'main.qty01';
const movementCount = 'main.counts.stk01';
const movementLines = 'main.lines';
const movementItem = '$movementLines.itm01';
const movementLineQuantity = '$movementLines.lqt01';

/// The option sets the form's choices name: work days, movement kinds and
/// items.
Future<void> storeMovementOptions(AppDatabase db) async {
  await storeTestOptionSet(
      db, 'days', {for (var d = 1; d <= 6; d++) 'd$d': 'Day $d'});
  await storeTestOptionSet(db, 'movements', {
    'opening': 'Opening',
    'IN': 'In',
    'OUT': 'Out',
    'closing': 'Closing',
  });
  await storeTestOptionSet(db, 'items', {'nets': 'Nets', 'tags': 'Tags'});
}

/// [version] of the movement form. Each `...Properties` is that number's
/// `properties` map. [fields] replaces a field by its id, or adds one, and
/// [without] leaves fields out by id: for older versions and for
/// declarations that name what a form lacks. [sections] adds sections.
Future<FormTemplateModel> storeMovementForm(
  AppDatabase db, {
  int version = 1,
  Map<String, dynamic>? quantityProperties,
  Map<String, dynamic>? countProperties,
  Map<String, dynamic>? lineProperties,
  Map<String, Map<String, dynamic>> fields = const {},
  Set<String> without = const {},
  List<Map<String, dynamic>> sections = const [],
}) {
  final all = <String, Map<String, dynamic>>{
    'wday1': testField('wday1', 'workday', 'SelectOne', 'main', 'Work day',
        optionSet: 'days'),
    'trx01': testField('trx01', 'transaction', 'SelectOne', 'main', 'Kind',
        optionSet: 'movements'),
    'mat01': testField('mat01', 'movedAt', 'DateTime', 'main', 'Moved at',
        showInSummary: false),
    'qty01': testField('qty01', 'quantity', 'Integer', 'main', 'Quantity',
        properties: quantityProperties),
    'stk01': testField('stk01', 'stock', 'Integer', 'main.counts', 'Count',
        properties: countProperties),
    'itm01': testField('itm01', 'item', 'SelectOne', movementLines, 'Item',
        optionSet: 'items'),
    'lqt01': testField(
        'lqt01', 'lineQuantity', 'Integer', movementLines, 'Line quantity',
        properties: lineProperties),
    ...fields,
  }..removeWhere((id, _) => without.contains(id));
  return storeTestForm(db, movementForm,
      version: version,
      label: 'Movements',
      sections: [
        testSection('main'),
        testSection('main.counts', order: 2),
        testSection(movementLines, repeatable: true, order: 3, label: 'Lines'),
        ...sections,
      ],
      fields: all.values.toList());
}

/// One movement's values as the form keeps them.
Map<String, dynamic> movementRecord({
  String? day,
  String? kind,
  String? movedAt,
  num? quantity,
  num? count,
  List<Map<String, dynamic>> lines = const [],
  Map<String, dynamic> extra = const {},
}) =>
    {
      'main': {
        if (day != null) 'workday': day,
        if (kind != null) 'transaction': kind,
        if (movedAt != null) 'movedAt': movedAt,
        if (quantity != null) 'quantity': quantity,
        if (count != null) 'counts': {'stock': count},
        if (lines.isNotEmpty) 'lines': lines,
        ...extra,
      },
    };

/// Stores one movement of [version] at [assignment].
Future<void> storeMovement(
  AppDatabase db,
  String id, {
  required String assignment,
  int version = 1,
  InstanceSyncStatus state = InstanceSyncStatus.synced,
  DateTime? createdDate,
  String? day,
  String? kind,
  String? movedAt,
  num? quantity,
  num? count,
  List<Map<String, dynamic>> lines = const [],
  Map<String, dynamic> extra = const {},
}) =>
    storeTestRecord(db,
        id: id,
        formId: movementForm,
        assignment: assignment,
        version: version,
        state: state,
        createdDate: createdDate,
        data: movementRecord(
            day: day,
            kind: kind,
            movedAt: movedAt,
            quantity: quantity,
            count: count,
            lines: lines,
            extra: extra));
