import 'package:datarunmobile/database/app_database.dart';
import 'package:datarunmobile/database/shared/form_template_model.dart';

import 'records_harness.dart';

/// Forms shaped as real form definitions are: their nesting, where their
/// rules sit, and their types, read from the forms the phone stores. Every
/// label, name, code and value is generic; no real content is copied.
///
/// Form-engine tests build on these, not on shapes invented for the test:
/// twice a test form differed from the real ones, and hid a fault (the
/// split's hidden rows, the save question's section).

/// A Show rule reading [expression], as the server emits one.
Map<String, dynamic> showWhen(String field, String expression) => {
      'field': field,
      'expression': expression,
      'action': 'Show',
    };

Map<String, dynamic> _mandatory(Map<String, dynamic> field) =>
    field..['mandatory'] = true;

/// The status form: a mandatory Progress status whose answer shows one
/// section per outcome; the section shown for in progress and done holds a
/// choice and the repeat of units, which has no rule of its own. The
/// structure of the household form `Tcf3Ks9ZRpB` v32.
const statusForm = 'form-status';

/// The section that holds the repeat, and the repeat, as the record's data
/// nests them.
const statusDetails = 'place_information';
const statusUnits = 'place_information.units';

///
/// [moreSections] and [moreFields] add to it, for a variant.
Future<FormTemplateModel> storeStatusForm(AppDatabase db,
        {int version = 1,
        List<Map<String, dynamic>> moreSections = const [],
        List<Map<String, dynamic>> moreFields = const []}) =>
    storeTestForm(db, statusForm,
        version: version,
        label: 'Status form',
        sections: [
          testSection('main', order: 0, label: 'Main'),
          testSection('completion_details',
              order: 3, label: 'Completion details')
            ..['rules'] = [
              showWhen('completion_details', "#{status} == 'DONE'"),
            ],
          testSection('reassigned_details',
              order: 6, label: 'Reassignment details')
            ..['rules'] = [
              showWhen('reassigned_details', "#{status} == 'REASSIGNED'"),
            ],
          testSection('cancelled_details',
              order: 9, label: 'Cancellation details')
            ..['rules'] = [
              showWhen('cancelled_details', "#{status} == 'CANCELLED'"),
            ],
          testSection(statusDetails, order: 16, label: 'Place information')
            ..['rules'] = [
              showWhen(statusDetails,
                  "#{status} == 'IN_PROGRESS' || #{status} == 'DONE'"),
            ],
          testSection(statusUnits, repeatable: true, order: 18, label: 'Units'),
          ...moreSections,
        ],
        fields: [
          _mandatory(testField(
              'fldDay00001', 'workday', 'SelectOne', 'main', 'Work day',
              optionSet: 'osDays00001')),
          _mandatory(
              testField('fldSta00001', 'status', 'Progress', 'main', 'Status')),
          _mandatory(testField('fldCmp00001', 'completion', 'SelectOne',
              'completion_details', 'Completion',
              optionSet: 'osCmp000001')),
          testField('fldPct00001', 'percentage', 'IntegerZeroOrPositive',
              'completion_details', 'Percentage')
            ..['rules'] = [
              showWhen('percentage', "#{completion} == 'PARTIAL'"),
            ],
          testField('fldTnm00001', 'other_team_name', 'Text',
              'reassigned_details', 'Other team name'),
          _mandatory(testField('fldTno00001', 'other_team_number', 'Text',
              'reassigned_details', 'Other team number')),
          _mandatory(testField('fldRsn00001', 'reason', 'SelectOne',
              'cancelled_details', 'Reason',
              optionSet: 'osRsn000001')),
          _mandatory(testField('fldOth00001', 'other_reason', 'Text',
              'cancelled_details', 'Other reason'))
            ..['rules'] = [
              showWhen('other_reason',
                  "#{status} == 'CANCELLED' && #{reason} == 'OTHER'"),
            ],
          _mandatory(testField('fldKnd00001', 'kind', 'SelectOne',
              statusDetails, 'Kind of place',
              optionSet: 'osKnd000001')),
          _mandatory(testField('fldSer00001', 'serial', 'IntegerPositive',
              statusUnits, 'Serial')),
          _mandatory(testField(
              'fldUnt00001', 'unit', 'Reference', statusUnits, 'Unit')),
          _mandatory(testField('fldPpl00001', 'people', 'IntegerPositive',
              statusUnits, 'People')),
          _mandatory(testField('fldChl00001', 'children',
              'IntegerZeroOrPositive', statusUnits, 'Children')),
          _mandatory(testField(
              'fldItm00001', 'items', 'IntegerPositive', statusUnits, 'Items')),
          ...moreFields,
        ]);

/// A status form record's data: [status], the completion when done, and
/// [units] rows in the place information when in progress or done.
Map<String, dynamic> statusRecord(String status, {int units = 0}) => {
      'main': <String, dynamic>{'workday': 'day1', 'status': status},
      if (status == 'DONE') 'completion_details': {'completion': 'FULL'},
      if (status == 'IN_PROGRESS' || status == 'DONE')
        statusDetails: {
          'kind': 'kind1',
          'units': [
            for (var i = 1; i <= units; i++)
              {
                '_id': 'unit$i',
                'serial': i,
                'unit': 'pUnit${'$i'.padLeft(6, '0')}',
                'people': 4,
                'children': 1,
                'items': 2,
              },
          ],
        },
    };

/// The row status form: a report type that shows one of two repeats at the
/// root (the rule on the repeat itself); in the rows of the first, a row
/// status that shows the row's work fields when done, or a reason when not,
/// and an other reason when the reason is other. The structure of the
/// spraying form `woOl5yAmi8C` v9.
const rowStatusForm = 'form-row-status';
const rowStatusRows = 'rows';

Future<FormTemplateModel> storeRowStatusForm(AppDatabase db,
        {int version = 1}) =>
    storeTestForm(db, rowStatusForm,
        version: version,
        label: 'Row status form',
        sections: [
          testSection('main', order: 100, label: 'Main'),
          testSection(rowStatusRows,
              repeatable: true, order: 200, label: 'Rows')
            ..['rules'] = [
              showWhen(rowStatusRows, "#{report_type} == 'details'"),
            ],
          testSection('summary', repeatable: true, order: 300, label: 'Summary')
            ..['rules'] = [
              showWhen('summary', "#{report_type} == 'summary'"),
            ],
        ],
        fields: [
          _mandatory(testField(
              'fldDat00001', 'work_date', 'DateTime', 'main', 'Work date')),
          _mandatory(testField(
              'fldTyp00001', 'report_type', 'SelectOne', 'main', 'Report type',
              optionSet: 'osTyp000001')),
          _mandatory(testField('fldNum00001', 'number', 'IntegerZeroOrPositive',
              rowStatusRows, 'Number')),
          _mandatory(testField(
              'fldKnd00002', 'kind', 'SelectOne', rowStatusRows, 'Kind',
              optionSet: 'osKnd000002')),
          _mandatory(testField('fldRst00001', 'row_status', 'SelectOne',
              rowStatusRows, 'Row status',
              optionSet: 'osRst000001')),
          _mandatory(testField(
              'fldWhy00001', 'reason', 'SelectOne', rowStatusRows, 'Reason',
              optionSet: 'osWhy000001'))
            ..['rules'] = [
              showWhen('reason', "#{row_status} == 'not_done'"),
            ],
          _mandatory(testField(
              'fldOth00002', 'other_reason', 'Text', rowStatusRows, 'Other'))
            ..['rules'] = [
              showWhen('other_reason', "#{reason} == 'other'"),
            ],
          for (final (id, name, type, label) in [
            ('fldPpl00002', 'people', 'IntegerPositive', 'People'),
            ('fldWal00001', 'wall', 'SelectOne', 'Wall'),
            ('fldRms00001', 'rooms', 'IntegerZeroOrPositive', 'Rooms'),
            (
              'fldDne00001',
              'rooms_done',
              'IntegerZeroOrPositive',
              'Rooms done'
            ),
          ])
            _mandatory(testField(id, name, type, rowStatusRows, label,
                optionSet: type == 'SelectOne' ? 'osWal000001' : null))
              ..['rules'] = [
                showWhen(name, "#{row_status} == 'done'"),
              ],
          _mandatory(testField('fldNot00001', 'comments', 'LongText',
              rowStatusRows, 'Comments')),
          _mandatory(testField('fldSmc00001', 'total', 'IntegerZeroOrPositive',
              'summary', 'Total')),
        ]);
