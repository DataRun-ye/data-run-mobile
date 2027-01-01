import 'package:datarunmobile/data/form_template_repository.dart';
import 'package:datarunmobile/features/scanned_code/application/scanned_rows.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../dev/support/form_template_fixture.dart';
import 'support/receipt_form.dart';

/// Whether the continuous scan adds every row a repeat can hold, so that
/// the record's table offers no «إضافة صف» beside «مسح الباركود»
/// (scan-flow design 2.2): only where every row needs a code, that is
/// where the repeat's scan field is mandatory and no rule can hide it. A
/// row without a code is valid otherwise, and only the row editor adds it.
void main() {
  /// A repeat, `bales`, whose code sits in a group inside each row,
  /// `label`, shown while [groupShownWhen] holds; the code mandatory.
  FormTemplateRepository groupedCode({String? groupShownWhen}) =>
      formRepositoryFromJson({
        'uid': 'grouped',
        'name': 'Grouped',
        'versionUid': 'grouped-v1',
        'versionNumber': 1,
        'fields': [
          {
            'id': 'code-field',
            'name': 'code',
            'type': 'ScannedCode',
            'path': 'bales.label.code',
            'parent': 'label-section',
            'order': 1,
            'mandatory': true,
            'scan': {
              'accepts': ['LOGISTIC_UNIT'],
            },
          },
          {
            'id': 'note-field',
            'name': 'note',
            'type': 'Text',
            'path': 'bales.note',
            'parent': 'bales-section',
            'order': 2,
          },
        ],
        'sections': [
          {
            'id': 'bales-section',
            'name': 'bales',
            'path': 'bales',
            'order': 1,
            'repeatable': true,
          },
          {
            'id': 'label-section',
            'name': 'label',
            'path': 'bales.label',
            'parent': 'bales-section',
            'order': 1,
            if (groupShownWhen != null)
              'rules': [
                {
                  'field': 'label',
                  'expression': groupShownWhen,
                  'action': 'Show',
                },
              ],
          },
        ],
      });

  for (final (what, form, repeatId, expected) in [
    (
      'a mandatory scan field: every row needs a code',
      receiptForm(barcodeMandatory: true),
      'transactions-section',
      true,
    ),
    (
      'an optional scan field, as the accepted receipt proposal has it',
      receiptForm(),
      'transactions-section',
      false,
    ),
    (
      'a mandatory scanned-code field without scan settings: no scan field',
      receiptForm(barcodeMandatory: true, scanSettings: false),
      'transactions-section',
      false,
    ),
    (
      'a mandatory scan field whose fills the form gets wrong: no scan',
      receiptForm(barcodeMandatory: true, countFill: 'no_such_field'),
      'transactions-section',
      false,
    ),
    (
      'a mandatory scan field a rule shows: hidden, a row needs no code',
      receiptForm(barcodeMandatory: true, barcodeShownWhen: '#{count} > 1'),
      'transactions-section',
      false,
    ),
    (
      'a repeat inside the row, with no scan field of its own',
      receiptForm(barcodeMandatory: true, partsShownWhen: '#{count} > 1'),
      'parts-section',
      false,
    ),
    (
      'a mandatory scan field in a group inside the row',
      groupedCode(),
      'bales-section',
      true,
    ),
    (
      'a mandatory scan field in a group a rule shows',
      groupedCode(groupShownWhen: '#{note} == "x"'),
      'bales-section',
      false,
    ),
  ]) {
    test('$what: ${expected ? 'adds every row' : 'the row editor adds too'}',
        () {
      final repeat = form.rootsFlatLookupMap()[repeatId]!;
      expect(ScannedRows.addsEveryRow(form, repeat), expected);
    });
  }
}
