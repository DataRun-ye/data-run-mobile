import 'package:datarunmobile/app/di/injection.dart';
import 'package:datarunmobile/core/form/builder/form_element_builder.dart';
import 'package:datarunmobile/core/form/builder/form_element_control_builder.dart';
import 'package:datarunmobile/data/form_template_repository.dart';
import 'package:datarunmobile/database/app_database.dart';
import 'package:datarunmobile/database/shared/submission_status.dart';
import 'package:datarunmobile/features/form_submission/application/element/form_element.dart';
import 'package:datarunmobile/features/form_submission/application/element/form_instance.dart';
import 'package:datarunmobile/features/form_submission/application/element/form_metadata.dart';
import 'package:datarunmobile/features/form_submission/application/field_context_registry.dart';
import 'package:drift/drift.dart' show Value;
import 'package:reactive_forms/reactive_forms.dart';

import '../../../dev/support/form_template_fixture.dart';
import 'itn_labels.dart';

/// The receipt form's shape as the accepted configuration proposal gives
/// it (datarun-activity-ops#4, comment 8164714720): a header with the
/// expected count, and a repeat of transactions, each a scanned code, its
/// count and how it was entered. The configuration only: every id, label
/// and value here is invented. [rowFields] adds fields to each row, as
/// `{name: type}`, mandatory; [expectedCount] names the header field
/// the counter reads, `expected_nets` unless [linkExpected] is false;
/// [countFill] names the field the count fills. [partsShownWhen] adds a
/// repeat inside each row, `parts`, of one text field, `part`, shown while
/// the rule's expression holds. [scanSettings] false leaves the barcode
/// without scan settings, as the deployed receipt of version 3 has it;
/// [barcodeShownWhen] shows the barcode while the rule's expression holds;
/// [barcodeMandatory] makes it mandatory, so that every row needs a code.
/// [headerCode] adds a scanned-code field to the header, `seal`, outside
/// the rows; [headerCount], a count beside it, `seal_count`, that its
/// scans fill, as the single-field flow fills one.
FormTemplateRepository receiptForm({
  Map<String, String> rowFields = const {},
  bool linkExpected = true,
  String? countFill = 'count',
  String? partsShownWhen,
  bool scanSettings = true,
  String? barcodeShownWhen,
  bool barcodeMandatory = false,
  bool headerCode = false,
  bool headerCount = false,
}) =>
    formRepositoryFromJson({
      'uid': 'receipt',
      'name': 'Receipt',
      'versionUid': 'receipt-v2',
      'versionNumber': 2,
      'fields': [
        {
          'id': 'workday-field',
          'name': 'workday',
          'type': 'Text',
          'path': 'main.workday',
          'parent': 'main-section',
          'order': 1,
          'label': {'ar': 'اليوم', 'en': 'Day'},
        },
        {
          'id': 'movement-field',
          'name': 'movement',
          'type': 'SelectOne',
          'optionSet': 'os-movement',
          'path': 'main.movement',
          'parent': 'main-section',
          'order': 2,
          'label': {'ar': 'نوع الحركة', 'en': 'Movement'},
        },
        {
          'id': 'waybill-field',
          'name': 'waybill_no',
          'type': 'Text',
          'path': 'main.waybill_no',
          'parent': 'main-section',
          'order': 3,
          'label': {'ar': 'رقم سند التسليم', 'en': 'Waybill'},
        },
        {
          'id': 'expected-field',
          'name': 'expected_nets',
          'type': 'IntegerPositive',
          'path': 'main.expected_nets',
          'parent': 'main-section',
          'order': 4,
          'label': {'ar': 'العدد المتوقع', 'en': 'Expected'},
        },
        if (headerCode)
          {
            'id': 'seal-field',
            'name': 'seal',
            'type': 'ScannedCode',
            'path': 'main.seal',
            'parent': 'main-section',
            'order': 5,
            'label': {'ar': 'الختم', 'en': 'Seal'},
            'scan': {
              'accepts': ['LOGISTIC_UNIT'],
              if (headerCount) 'fills': {'count': 'seal_count'},
            },
          },
        if (headerCount)
          {
            'id': 'seal-count-field',
            'name': 'seal_count',
            'type': 'IntegerPositive',
            'path': 'main.seal_count',
            'parent': 'main-section',
            'order': 6,
            'label': {'ar': 'عدد الختم', 'en': 'Seal count'},
          },
        {
          'id': 'barcode-field',
          'name': 'barcode',
          'type': 'ScannedCode',
          'path': 'transactions.barcode',
          'parent': 'transactions-section',
          'order': 1,
          if (barcodeMandatory) 'mandatory': true,
          'label': {'ar': 'الباركود', 'en': 'Barcode'},
          if (scanSettings)
            'scan': {
              'accepts': ['LOGISTIC_UNIT', 'TRADE_ITEM'],
              'gtins': [itnGtin],
              'levelLabels': {
                'LOGISTIC_UNIT': {'ar': 'بندل', 'en': 'Bale'},
                'TRADE_ITEM': {'ar': 'ناموسية', 'en': 'Net'},
              },
              'fills': {
                if (countFill != null) 'count': countFill,
                'entryMethod': 'entry_method',
              },
              if (linkExpected) 'expectedCount': 'expected_nets',
            },
          if (barcodeShownWhen != null)
            'rules': [
              {
                'field': 'barcode',
                'expression': barcodeShownWhen,
                'action': 'Show',
              },
            ],
        },
        {
          'id': 'count-field',
          'name': 'count',
          'type': 'IntegerPositive',
          'path': 'transactions.count',
          'parent': 'transactions-section',
          'order': 2,
          'mandatory': true,
          'showInSummary': true,
          'label': {'ar': 'العدد', 'en': 'Count'},
        },
        {
          'id': 'method-field',
          'name': 'entry_method',
          'type': 'SelectOne',
          'optionSet': 'os-entry',
          // As data-run-api sends every field: it has no read-only setting
          // (FormDataElementConf.getReadOnlyLegacy).
          'readOnly': false,
          'path': 'transactions.entry_method',
          'parent': 'transactions-section',
          'order': 3,
          'label': {'ar': 'طريقة الإدخال', 'en': 'Entry'},
        },
        for (final (index, MapEntry(key: name, value: type))
            in rowFields.entries.indexed)
          {
            'id': '$name-field',
            'name': name,
            'type': type,
            'path': 'transactions.$name',
            'parent': 'transactions-section',
            'order': 4 + index,
            'mandatory': true,
            'label': {'ar': 'الحقل $name', 'en': 'Field $name'},
          },
        if (partsShownWhen != null)
          {
            'id': 'part-field',
            'name': 'part',
            'type': 'Text',
            'path': 'transactions.parts.part',
            'parent': 'parts-section',
            'order': 1,
            'label': {'ar': 'القطعة', 'en': 'Part'},
          },
      ],
      'sections': [
        {
          'id': 'main-section',
          'name': 'main',
          'path': 'main',
          'order': 1,
          'label': {'ar': 'الاستلام', 'en': 'Receipt'},
        },
        {
          'id': 'transactions-section',
          'name': 'transactions',
          'path': 'transactions',
          'order': 2,
          'repeatable': true,
          'label': {'ar': 'قراءات الباركود', 'en': 'Barcode reads'},
        },
        if (partsShownWhen != null)
          {
            'id': 'parts-section',
            'name': 'parts',
            'path': 'transactions.parts',
            'parent': 'transactions-section',
            'order': 10,
            'repeatable': true,
            'label': {'ar': 'القطع', 'en': 'Parts'},
            'rules': [
              {
                'field': 'parts',
                'expression': partsShownWhen,
                'action': 'Show',
              },
            ],
          },
      ],
      'optionMap': {
        'os-entry': [
          for (final (order, (code, ar)) in const [
            ('SCANNED', 'ممسوح'),
            ('TYPED', 'مكتوب'),
          ].indexed)
            {
              'id': 'opt-$code',
              'optionSet': 'os-entry',
              'code': code,
              'name': code,
              'label': {'ar': ar, 'en': code},
              'order': order,
            },
        ],
        'os-movement': [
          for (final (order, code) in const ['receive', 'return'].indexed)
            {
              'id': 'opt-$code',
              'optionSet': 'os-movement',
              'code': code,
              'name': code,
              'label': {'ar': code, 'en': code},
              'order': order,
            },
        ],
      },
    });

/// A receipt as the form screen holds it, stored on the phone.
typedef Receipt = ({
  FormInstance instance,
  RepeatSection transactions,
  FormTemplateRepository form,
});

const receiptId = 'rec00000001';

/// A row of a receipt as stored.
Map<String, Object?> receiptRow(String id, String code, int count,
        {String method = 'SCANNED'}) =>
    {'_id': id, 'barcode': code, 'count': count, 'entry_method': method};

/// Stores a receipt holding [rows], expecting [expected], in [db], and opens
/// it over [form] as the form screen does; registered in the locator, as
/// the form screen's scope holds it.
Future<Receipt> openReceipt(
  AppDatabase db, {
  FormTemplateRepository? form,
  List<Map<String, Object?>> rows = const [],
  int? expected,
}) async {
  final repository = form ?? receiptForm();
  final data = <String, Object?>{
    'main': {
      'workday': 'day 3',
      'movement': 'receive',
      if (expected != null) 'expected_nets': expected,
    },
    'transactions': rows,
  };
  await db.into(db.dataInstances).insert(DataInstancesCompanion.insert(
        id: receiptId,
        formTemplate: 'receipt',
        templateVersion: 'receipt-v2',
        syncState: InstanceSyncStatus.draft,
        isToUpdate: false,
        formData: Value(data),
      ));
  final group =
      FormGroup(FormElementControlBuilder.formDataControls(repository, data));
  final root = Section(
    template: repository.rootSection,
    form: group,
    elements: FormElementBuilder.buildFormElements(group, repository,
        initialFormValue: data),
  )
    ..bindControlReferences()
    ..resolveDependencies()
    ..evaluate(emitEvent: false);
  final instance = FormInstance(
    submissionId: receiptId,
    entryStarted: DateTime.utc(2026, 12, 29),
    enabled: true,
    form: group,
    rootSection: root,
    formFlatTemplate: repository,
    formMetadata:
        const FormMetadata(formId: 'receipt', versionUid: 'receipt-v2'),
    fieldKeysRegistery: FieldContextRegistry(),
  );
  for (final unregister in [
    if (appLocator.isRegistered<FormInstance>())
      () => appLocator.unregister<FormInstance>(),
    if (appLocator.isRegistered<FieldContextRegistry>())
      () => appLocator.unregister<FieldContextRegistry>(),
  ]) {
    unregister();
  }
  appLocator
    ..registerSingleton<FormInstance>(instance)
    ..registerSingleton<FieldContextRegistry>(instance.fieldKeysRegistery);
  return (
    instance: instance,
    transactions: root.element('transactions') as RepeatSection,
    form: repository,
  );
}

/// The receipt as stored now.
Future<Map<String, dynamic>> storedReceipt(AppDatabase db) async =>
    (await (db.select(db.dataInstances)..where((r) => r.id.equals(receiptId)))
            .getSingle())
        .formData!;

/// The stored rows of the receipt, without their ids.
Future<List<Map<String, Object?>>> storedRows(AppDatabase db) async => [
      for (final row in ((await storedReceipt(db))['transactions'] as List)
          .cast<Map<dynamic, dynamic>>())
        {
          for (final MapEntry(:key, :value) in row.entries)
            if (!'$key'.startsWith('_')) '$key': value,
        },
    ];

/// The bale's code, with [count] as its `(37)`.
String baleWith(String sscc, {int count = 50}) =>
    '(00)$sscc(02)$itnGtin(10)YE522545(11)251200(37)$count';

/// A net's code, of serial [serial].
String netWith(String serial) =>
    '(01)$itnGtin(10)YE522545(11)251200(21)$serial';

/// SSCCs whose check digit holds: invented, one per [index].
String sscc(int index) {
  final body = '00697332539${index.toString().padLeft(6, '0')}';
  var sum = 0;
  for (var i = 0; i < body.length; i++) {
    final digit = int.parse(body[body.length - 1 - i]);
    sum += i.isEven ? digit * 3 : digit;
  }
  return '$body${(10 - sum % 10) % 10}';
}
