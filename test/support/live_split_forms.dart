import 'package:datarunmobile/database/app_database.dart';
import 'package:datarunmobile/database/shared/form_template_model.dart';
import 'package:datarunmobile/database/shared/submission_status.dart';

import 'records_harness.dart';

/// The two shapes in which production forms carry `summaryBy` (measured on
/// the latest versions of 9 forms, 2026-12-29): a number inside the repeat
/// `invoice.invoiceDetails`, split by a select-one of the same repeat row.
/// Eight forms split `wh_quantity` by `wh_category`; one splits
/// `wh_quantity` and `consumed_quantity` by `wh_category_hf`. Version 1 of
/// each fixture is an older version without the property; version 2, the
/// latest, carries it.
///
/// The field names are those forms' own; every id, label, option, place,
/// team and value here is invented.

const liveDetails = 'invoice.invoiceDetails';

/// `wh_quantity` by `wh_category`.
const liveItemsForm = 'form-live-items';
const liveQuantity = '$liveDetails.whq01';

/// `wh_quantity` and `consumed_quantity` by `wh_category_hf`.
const liveHealthForm = 'form-live-hf';
const liveHfQuantity = '$liveDetails.hfq01';
const liveHfConsumed = '$liveDetails.hfc01';

/// The places and teams the records sit on: two places of one team, a
/// third of another, so that the records span teams.
Future<void> storeLivePlaces(AppDatabase db) async {
  await storeTestTeam(db, 'team-1', code: '1');
  await storeTestTeam(db, 'team-2', code: '2');
  for (final (assignment, orgUnit, name, code, team) in [
    ('a-north', 'ou-north', 'North', '0412', 'team-1'),
    ('a-south', 'ou-south', 'South', '0413', 'team-1'),
    ('a-west', 'ou-west', 'West', '0420', 'team-2'),
  ]) {
    await storeTestAssignment(db,
        assignment: assignment,
        orgUnit: orgUnit,
        orgUnitName: name,
        orgUnitCode: code,
        team: team);
  }
}

List<Map<String, dynamic>> _liveSections() => [
      testSection('invoice'),
      testSection(liveDetails, repeatable: true, label: 'Items'),
    ];

/// The `wh_quantity` by `wh_category` shape, versions 1 and 2; returns the
/// latest. Its records: one row without a choice, one row of a code the
/// option set lacks, a record without rows, a row without a quantity, and
/// a record on version 1.
Future<FormTemplateModel> storeLiveItemsForm(AppDatabase db) async {
  await storeTestOptionSet(db, 'wh-items', {'nets': 'Nets', 'tags': 'Tags'});
  List<Map<String, dynamic>> fields({required bool split}) => [
        testField('whn01', 'wh_note', 'Text', 'invoice', 'Note',
            showInSummary: false),
        testField('whc01', 'wh_category', 'SelectOne', liveDetails, 'Item',
            optionSet: 'wh-items'),
        testField('whq01', 'wh_quantity', 'IntegerZeroOrPositive', liveDetails,
            'Quantity',
            properties: split ? {'summaryBy': 'wh_category'} : null),
      ];
  final latest = await storeTestForm(db, liveItemsForm,
      version: 2,
      label: 'Items voucher',
      sections: _liveSections(),
      fields: fields(split: true));
  await storeTestForm(db, liveItemsForm,
      version: 1, sections: _liveSections(), fields: fields(split: false));

  Future<void> record(String id, String assignment, int day,
          InstanceSyncStatus state, List<Map<String, dynamic>> rows,
          {int version = 2}) =>
      storeTestRecord(db,
          id: id,
          formId: liveItemsForm,
          version: version,
          assignment: assignment,
          state: state,
          createdDate: DateTime.utc(2026, 5, day, 9),
          data: {
            'invoice': {'wh_note': 'Invented note', 'invoiceDetails': rows},
          });
  Map<String, dynamic> row(String? category, int? quantity) => {
        if (category != null) 'wh_category': category,
        if (quantity != null) 'wh_quantity': quantity,
      };
  await record('w1', 'a-north', 1, InstanceSyncStatus.synced,
      [row('nets', 100), row('tags', 20), row('nets', 5)]);
  await record('w2', 'a-north', 2, InstanceSyncStatus.draft,
      [row('tags', 7), row(null, 3)]);
  await record('w3', 'a-south', 1, InstanceSyncStatus.finalized,
      [row('nets', 40), row('misc', 2)]);
  await record('w4', 'a-south', 2, InstanceSyncStatus.synced,
      [row('nets', 11), row('tags', 4)],
      version: 1);
  await record('w5', 'a-west', 3, InstanceSyncStatus.draft, []);
  await record('w6', 'a-west', 3, InstanceSyncStatus.synced,
      [row('tags', 9), row('nets', 1), row('nets', null)]);
  return latest;
}

/// The `wh_quantity` and `consumed_quantity` by `wh_category_hf` shape,
/// versions 1 and 2; returns the latest. Its records: a row without a
/// choice, a row without a consumed quantity, and a record on version 1.
Future<FormTemplateModel> storeLiveHealthForm(AppDatabase db) async {
  await storeTestOptionSet(db, 'hf-items', {'ors': 'ORS', 'zinc': 'Zinc'});
  List<Map<String, dynamic>> fields({required bool split}) => [
        testField('hfk01', 'wh_category_hf', 'SelectOne', liveDetails, 'Item',
            optionSet: 'hf-items'),
        testField('hfq01', 'wh_quantity', 'IntegerZeroOrPositive', liveDetails,
            'Quantity',
            properties: split ? {'summaryBy': 'wh_category_hf'} : null),
        testField('hfc01', 'consumed_quantity', 'IntegerZeroOrPositive',
            liveDetails, 'Consumed',
            properties: split ? {'summaryBy': 'wh_category_hf'} : null),
      ];
  final latest = await storeTestForm(db, liveHealthForm,
      version: 2,
      label: 'Health facility voucher',
      sections: _liveSections(),
      fields: fields(split: true));
  await storeTestForm(db, liveHealthForm,
      version: 1, sections: _liveSections(), fields: fields(split: false));

  Future<void> record(String id, String assignment, int day,
          List<Map<String, dynamic>> rows, {int version = 2}) =>
      storeTestRecord(db,
          id: id,
          formId: liveHealthForm,
          version: version,
          assignment: assignment,
          state: InstanceSyncStatus.synced,
          createdDate: DateTime.utc(2026, 5, day, 9),
          data: {
            'invoice': {'invoiceDetails': rows},
          });
  Map<String, dynamic> row(String? category, int quantity, int? consumed) => {
        if (category != null) 'wh_category_hf': category,
        'wh_quantity': quantity,
        if (consumed != null) 'consumed_quantity': consumed,
      };
  await record('h1', 'a-north', 1,
      [row('ors', 10, 4), row('zinc', 6, 6), row(null, 2, 1)]);
  await record('h2', 'a-south', 2, [row('ors', 3, 3)], version: 1);
  await record('h3', 'a-west', 2, [row('zinc', 5, 0), row('ors', 1, null)]);
  return latest;
}
