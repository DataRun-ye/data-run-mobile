import 'package:datarunmobile/core/form/builder/form_element_builder.dart';
import 'package:datarunmobile/core/form/builder/form_element_control_builder.dart';
import 'package:datarunmobile/core/form/element_iterator/form_element_iterator.dart';
import 'package:datarunmobile/features/form_submission/application/element/form_element.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:reactive_forms/reactive_forms.dart';

import '../../dev/support/form_template_fixture.dart';

/// Where a scan records how its code was entered is read-only (the
/// scanned-code spec's D4): the field a scanned-code field's
/// `scan.fills.entryMethod` names, when its fills are taken; no other. The
/// form decides it as it builds its fields, before any screen shows them.
/// Every name and value here is invented.
void main() {
  /// A record with a scanned code of its own, `seal`, and its Text
  /// `seal_how`; a SelectOne of the entry codes, `waybill_how`, that no
  /// fill names; and rows of bales, each with a code, `code`, its count
  /// `nets`, its SelectOne `how`, a SelectOne of the same codes `kind`, a
  /// Text `note`, and a second code, `tag`, with its Text `tag_how`. Each
  /// code field's `scan` as given, none when null; [howRules] are `how`'s
  /// rules. One row, holding [row].
  Section build({
    Map<String, Object?>? codeScan,
    Map<String, Object?>? tagScan,
    Map<String, Object?>? sealScan,
    List<Map<String, Object?>> howRules = const [],
    Map<String, Object?> row = const {},
  }) {
    Map<String, Object?> inRow(String name, String type,
            {String? optionSet, Map<String, Object?>? scan}) =>
        {
          'id': '$name-field',
          'name': name,
          'type': type,
          'path': 'bales.$name',
          'parent': 'bales-section',
          if (optionSet != null) 'optionSet': optionSet,
          if (scan != null) 'scan': scan,
          // As data-run-api sends every field.
          'readOnly': false,
        };
    final repository = formRepositoryFromJson({
      'uid': 'receipt-v1',
      'name': 'Receipt',
      'versionUid': 'receipt-v1',
      'versionNumber': 1,
      'fields': [
        {
          'id': 'seal-field',
          'name': 'seal',
          'type': 'ScannedCode',
          if (sealScan != null) 'scan': sealScan,
        },
        {'id': 'seal-how-field', 'name': 'seal_how', 'type': 'Text'},
        {
          'id': 'waybill-how-field',
          'name': 'waybill_how',
          'type': 'SelectOne',
          'optionSet': 'os-entry',
        },
        inRow('code', 'ScannedCode', scan: codeScan),
        inRow('nets', 'IntegerPositive'),
        {
          ...inRow('how', 'SelectOne', optionSet: 'os-entry'),
          'rules': howRules,
        },
        inRow('kind', 'SelectOne', optionSet: 'os-entry'),
        inRow('note', 'Text'),
        inRow('tag', 'ScannedCode', scan: tagScan),
        inRow('tag_how', 'Text'),
      ],
      'sections': [
        {
          'id': 'bales-section',
          'name': 'bales',
          'path': 'bales',
          'repeatable': true,
        },
      ],
      'optionMap': {
        'os-entry': [
          for (final (order, (code, label)) in const [
            ('SCANNED', 'ممسوح'),
            ('TYPED', 'مكتوب'),
          ].indexed)
            {
              'id': 'opt-$code',
              'optionSet': 'os-entry',
              'code': code,
              'name': code,
              'label': {'ar': label},
              'order': order,
            },
        ],
      },
    });
    final value = <String, Object?>{
      'bales': [
        {'_id': 'row-1', ...row},
      ],
    };
    final group = FormGroup(
        FormElementControlBuilder.formDataControls(repository, value));
    return Section(
      template: repository.rootSection,
      form: group,
      elements: FormElementBuilder.buildFormElements(group, repository,
          initialFormValue: value),
    )
      ..bindControlReferences()
      ..resolveDependencies()
      ..evaluate(emitEvent: false);
  }

  /// The names of the fields of [root], its row's included, the form built
  /// read-only.
  Set<String> readOnlyIn(Section root) => {
        for (final field
            in getFormElementIterator<FieldInstance<dynamic>>(root))
          if (field.elementState.readOnly) field.name!,
      };

  RepeatItemInstance rowOf(Section root) =>
      (root.element('bales') as RepeatSection).elements.single;

  group('which field the form makes read-only', () {
    for (final (what, codeScan, tagScan, sealScan, readOnly) in [
      (
        'fills naming the count and the entry method: the entry method, '
            'not the count, nor another field of its option set',
        {
          'fills': {'count': 'nets', 'entryMethod': 'how'},
        },
        null,
        null,
        {'how'},
      ),
      (
        'fills naming the count only: none',
        {
          'fills': {'count': 'nets'},
        },
        null,
        null,
        <String>{},
      ),
      (
        'scan settings without fills: none',
        {
          'accepts': ['LOGISTIC_UNIT'],
        },
        null,
        null,
        <String>{},
      ),
      (
        'no scan settings, as the receipt of version 3 has none: none',
        null,
        null,
        null,
        <String>{},
      ),
      (
        'fills refused, their count naming no field: none, the entry method '
            'they name included',
        {
          'fills': {'count': 'bale_count', 'entryMethod': 'how'},
        },
        null,
        null,
        <String>{},
      ),
      (
        'fills refused, their entry method a number field: none',
        {
          'fills': {'entryMethod': 'nets'},
        },
        null,
        null,
        <String>{},
      ),
      (
        'fills refused, their entry method outside the row: none',
        {
          'fills': {'entryMethod': 'seal_how'},
        },
        null,
        null,
        <String>{},
      ),
      (
        'two code fields in the row, each with its entry method: both',
        {
          'fills': {'count': 'nets', 'entryMethod': 'how'},
        },
        {
          'fills': {'entryMethod': 'tag_how'},
        },
        null,
        {'how', 'tag_how'},
      ),
      (
        'a code field outside the rows, its entry method in the record: '
            'that one, the rows\' not',
        null,
        null,
        {
          'fills': {'entryMethod': 'seal_how'},
        },
        {'seal_how'},
      ),
    ]) {
      test(what, () {
        final root =
            build(codeScan: codeScan, tagScan: tagScan, sealScan: sealScan);

        expect(readOnlyIn(root), readOnly);
        root.dispose();
      });
    }
  });

  group('a rule on the read-only entry method', () {
    final fills = {
      'fills': {'count': 'nets', 'entryMethod': 'how'},
    };

    test(
        'that hides it and shows it again: read-only throughout; hidden, the '
        'row holds no value for it; shown, its value again', () {
      final root = build(codeScan: fills, row: {
        'how': 'TYPED'
      }, howRules: [
        {'expression': "#{note} != 'hide'", 'action': 'Show'},
      ]);
      final row = rowOf(root);
      final how = row.element('how') as FieldInstance<String>;
      final note = row.element('note') as FieldInstance<String>;

      note.updateValue('hide');
      expect(how.hidden, isTrue);
      expect(how.elementState.readOnly, isTrue);
      expect(row.value.containsKey('how'), isFalse);

      note.updateValue('show');
      expect(how.hidden, isFalse);
      expect(how.elementState.readOnly, isTrue);
      expect(row.value['how'], 'TYPED');
      root.dispose();
    });

    test(
        'that assigns it: the value assigned, read-only still; read-only '
        'holds the person back, not the form\'s rules', () {
      final root = build(codeScan: fills, row: {
        'how': 'TYPED'
      }, howRules: [
        {
          'expression': "#{note} == 'go'",
          'action': 'Assign',
          'message': null,
          'assignedValue': 'SCANNED',
        },
      ]);
      final row = rowOf(root);
      final how = row.element('how') as FieldInstance<String>;

      (row.element('note') as FieldInstance<String>).updateValue('go');

      expect(how.value, 'SCANNED');
      expect(how.elementState.readOnly, isTrue);
      root.dispose();
    });
  });
}
