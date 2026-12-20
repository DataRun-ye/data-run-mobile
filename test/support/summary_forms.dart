import 'package:datarunmobile/database/app_database.dart';
import 'package:datarunmobile/database/shared/form_template_model.dart';

import 'records_harness.dart';

/// Three form shapes for the form summary's tests. Every name, label and
/// value is invented.

/// Household-like: a work day and a status on the record, and a repeat of
/// households with counts, a decimal, an age, a yes/no and a name.
const householdForm = 'form-hh';
const householdRows = 'households.rows';

Future<FormTemplateModel> storeHouseholdForm(
  AppDatabase db, {
  int version = 1,
  bool withWeight = true,
}) =>
    storeTestForm(
      db,
      householdForm,
      version: version,
      label: 'Distribution',
      sections: [
        testSection('main'),
        testSection('households', order: 2),
        testSection(householdRows, repeatable: true, label: 'Households'),
      ],
      fields: [
        testField('day01', 'workDay', 'SelectOne', 'main', 'Work day',
            optionSet: 'workDays'),
        testField('sts01', 'status', 'Progress', 'main', 'Status'),
        testField('rem01', 'remarks', 'Text', 'main', 'Remarks',
            showInSummary: false),
        testField('pop01', 'population', 'IntegerZeroOrPositive',
            householdRows, 'Population'),
        testField('net01', 'nets', 'IntegerPositive', householdRows, 'Nets'),
        if (withWeight)
          testField('kg01', 'weight', 'Number', householdRows, 'Weight'),
        testField('age01', 'headAge', 'Age', householdRows, 'Head age'),
        testField('yes01', 'hasNet', 'YesNo', householdRows, 'Has a net'),
        testField('nam01', 'headName', 'Text', householdRows, 'Head name'),
      ],
    );

Map<String, dynamic> household({
  int population = 5,
  int nets = 2,
  num? weight,
  String? headAge,
  bool? hasNet,
  String headName = 'Invented head',
}) =>
    {
      'population': population,
      'nets': nets,
      if (weight != null) 'weight': weight,
      if (headAge != null) 'headAge': headAge,
      if (hasNet != null) 'hasNet': hasNet,
      'headName': headName,
    };

Map<String, dynamic> householdRecord({
  String? workDay,
  String? status,
  required List<Map<String, dynamic>> households,
}) =>
    {
      'main': {
        if (workDay != null) 'workDay': workDay,
        if (status != null) 'status': status,
      },
      'households': {'rows': households},
    };

/// Warehouse-like: a voucher date and receiver on the record, and a repeat
/// of lines, each an item category, a quantity and an expiry date.
const warehouseForm = 'form-wh';
const warehouseLines = 'invoice.lines';

/// [withVoucherNumber] adds a marked voucher number on the voucher, with
/// [voucherNumberProperties]: an identifier that is a number.
Future<FormTemplateModel> storeWarehouseForm(
  AppDatabase db, {
  Map<String, dynamic>? quantityProperties,
  bool withVoucherNumber = false,
  Map<String, dynamic>? voucherNumberProperties,
}) =>
    storeTestForm(
      db,
      warehouseForm,
      label: 'Store voucher',
      sections: [
        testSection('invoice'),
        testSection(warehouseLines, repeatable: true, label: 'Lines'),
      ],
      fields: [
        testField('vdt01', 'voucherDate', 'Date', 'invoice', 'Voucher date'),
        testField('rcv01', 'receivedBy', 'Text', 'invoice', 'Received by'),
        if (withVoucherNumber)
          testField('vno01', 'voucherNumber', 'IntegerPositive', 'invoice',
              'Voucher number',
              properties: voucherNumberProperties),
        testField('cat01', 'category', 'SelectOne', warehouseLines, 'Item',
            optionSet: 'items'),
        testField('qty01', 'quantity', 'IntegerZeroOrPositive', warehouseLines,
            'Quantity',
            properties: quantityProperties),
        testField('exp01', 'expiry', 'Date', warehouseLines, 'Expiry',
            properties: {'allowFutureDates': true}),
      ],
    );

Map<String, dynamic> warehouseRecord({
  String? voucherDate,
  int? voucherNumber,
  String receivedBy = 'Invented keeper',
  required List<Map<String, dynamic>> lines,
}) =>
    {
      'invoice': {
        if (voucherDate != null) 'voucherDate': voucherDate,
        if (voucherNumber != null) 'voucherNumber': voucherNumber,
        'receivedBy': receivedBy,
        'lines': lines,
      },
    };

/// No repeats: a visit day, an outcome, a yes/no and a count, all on the
/// record.
const visitForm = 'form-visit';

Future<FormTemplateModel> storeVisitForm(AppDatabase db) => storeTestForm(
      db,
      visitForm,
      label: 'Visit',
      sections: [testSection('main')],
      fields: [
        testField('vday1', 'visitDay', 'Date', 'main', 'Visit day'),
        testField('out01', 'outcome', 'SelectOne', 'main', 'Outcome',
            optionSet: 'outcomes'),
        testField('rch01', 'reached', 'YesNo', 'main', 'Reached'),
        testField('ppl01', 'people', 'Integer', 'main', 'People'),
      ],
    );

Map<String, dynamic> visitRecord({
  String? visitDay,
  String? outcome,
  bool? reached,
  int? people,
}) =>
    {
      'main': {
        if (visitDay != null) 'visitDay': visitDay,
        if (outcome != null) 'outcome': outcome,
        if (reached != null) 'reached': reached,
        if (people != null) 'people': people,
      },
    };
