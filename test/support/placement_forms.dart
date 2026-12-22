import 'package:datarunmobile/database/app_database.dart';
import 'package:datarunmobile/database/shared/form_template_model.dart';
import 'package:drift/drift.dart' show Value;

import 'records_harness.dart';

/// Form shapes and places for the tests of a record's place: where it is
/// made, moved and split. Every place, team, name and value is invented.

/// A list form: a day and a list entry outside any repeat, a repeat of
/// list entries with counts, and a nested repeat with an entry of its own.
const listForm = 'form-list';
const listRows = 'visits.rows';
const listMembers = 'visits.rows.members';

Future<FormTemplateModel> storeListForm(AppDatabase db, {int version = 1}) =>
    storeTestForm(db, listForm,
        version: version,
        label: 'Visits',
        sections: [
          testSection('main'),
          testSection('visits', order: 2),
          testSection(listRows, repeatable: true, label: 'Rows'),
          testSection(listMembers, repeatable: true, label: 'Members'),
        ],
        fields: [
          testField('day01', 'workDay', 'Date', 'main', 'Work day'),
          testField('own01', 'owner', 'Reference', 'main', 'Owner'),
          testField('ent01', 'entry', 'Reference', listRows, 'Entry'),
          testField('cnt01', 'count', 'IntegerZeroOrPositive', listRows,
              'Count'),
          testField('mem01', 'member', 'Reference', listMembers, 'Member'),
          testField('age01', 'age', 'IntegerZeroOrPositive', listMembers,
              'Age'),
        ]);

/// A form with no list field: a voucher and a repeat of lines.
const stockForm = 'form-stock';
const stockLines = 'invoice.lines';

Future<FormTemplateModel> storeStockForm(AppDatabase db) =>
    storeTestForm(db, stockForm,
        label: 'Stock',
        sections: [
          testSection('invoice'),
          testSection(stockLines, repeatable: true, label: 'Lines'),
        ],
        fields: [
          testField('vch01', 'voucher', 'Text', 'invoice', 'Voucher'),
          testField('itm01', 'item', 'Text', stockLines, 'Item'),
          testField('qty01', 'quantity', 'IntegerPositive', stockLines,
              'Quantity'),
        ]);

/// A form of two repeats side by side, as a visit's rows and its notes:
/// the rows shown when the status is done (a rule outside them), a day and
/// a remark outside both.
const twoRepeatsForm = 'form-two';
const twoRows = 'visit.rows';
const twoNotes = 'visit.notes';

Future<FormTemplateModel> storeTwoRepeatsForm(AppDatabase db) =>
    storeTestForm(db, twoRepeatsForm,
        label: 'Rounds',
        sections: [
          testSection('main'),
          testSection('visit', order: 2),
          testSection(twoRows, repeatable: true, label: 'Rows')
            ..['rules'] = [
              {
                'field': 'rows',
                'expression': "#{status} == 'DONE'",
                'action': 'Show',
              },
            ],
          testSection(twoNotes, repeatable: true, label: 'Notes'),
        ],
        fields: [
          testField('day01', 'workDay', 'Date', 'main', 'Work day'),
          testField('sts01', 'status', 'Progress', 'main', 'Status'),
          testField('rmk01', 'remark', 'Text', 'main', 'Remark'),
          testField('cnt01', 'count', 'IntegerZeroOrPositive', twoRows,
              'Count'),
          testField('nte01', 'note', 'Text', twoNotes, 'Note'),
        ]);

/// A form with one list field and no repeat.
const singleForm = 'form-single';

Future<FormTemplateModel> storeSingleForm(AppDatabase db) =>
    storeTestForm(db, singleForm,
        label: 'Single',
        sections: [testSection('main')],
        fields: [
          testField('one01', 'entry', 'Reference', 'main', 'Entry'),
          testField('not01', 'note', 'Text', 'main', 'Note'),
        ]);

/// A place at [level] under [parents], root first, each stored as the org
/// unit sync stores it: the path of ids from the root, comma separated.
Future<void> storeTestPlace(
  AppDatabase db,
  String id, {
  required String name,
  String? code,
  int level = 1,
  List<String> parents = const [],
}) =>
    db.into(db.orgUnits).insertOnConflictUpdate(OrgUnitsCompanion.insert(
          id: id,
          name: name,
          code: Value(code),
          path: ',${[...parents, id].join(',')}',
          level: level,
          parent: Value(parents.isEmpty ? null : parents.last),
        ));

/// Grants [form] on [assignment]: add by default.
Future<void> grantForm(AppDatabase db, String assignment, String form,
        {bool add = true, bool edit = false}) =>
    db.into(db.assignmentForms).insert(AssignmentFormsCompanion.insert(
          assignment: assignment,
          form: form,
          canAddSubmissions: Value(add),
          canEditSubmissions: Value(edit),
        ));

/// A list entry of [place]: the server's unless [addedOnPhone].
Future<void> storeEntry(AppDatabase db, String uid, String place,
        {String? name, bool addedOnPhone = false}) =>
    db.into(db.referenceEntries).insert(ReferenceEntriesCompanion.insert(
          uid: uid,
          orgUnitUid: place,
          displayName: name ?? 'Name of $uid',
          addedOnPhone: Value(addedOnPhone ? true : null),
        ));

/// Dates [uid] as a send that carried its definition dates it
/// (`RecordPlacement.dateDefinitionsSent`).
Future<void> dateDefinitionSent(AppDatabase db, String uid) =>
    (db.update(db.referenceEntries)..where((e) => e.uid.equals(uid))).write(
        ReferenceEntriesCompanion(
            definitionSentDate: Value(DateTime.utc(2026, 5, 2, 9))));

/// The place and team an older app wrote into a record's data, of the
/// record's place at that time.
const legacyPlaceKeys = <String, String>{
  '_orgUnit': 'ou-east',
  '_orgUnitName': 'East Bank',
  '_orgUnitCode': '0415',
  '_assignment': 'a-east',
  '_team': 'team-7',
  '_teamCode': '7',
  '_teamOld': 'team-7-old',
};
