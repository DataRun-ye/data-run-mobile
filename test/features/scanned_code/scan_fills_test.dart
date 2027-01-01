import 'package:datarunmobile/core/form/builder/form_element_builder.dart';
import 'package:datarunmobile/core/form/builder/form_element_control_builder.dart';
import 'package:datarunmobile/core/form/element_template/scan_settings.dart';
import 'package:datarunmobile/data/form_template_repository.dart';
import 'package:datarunmobile/features/form_submission/application/element/form_element.dart';
import 'package:datarunmobile/features/scanned_code/application/label_count_validator.dart';
import 'package:datarunmobile/features/scanned_code/application/scan_fill_targets.dart';
import 'package:datarunmobile/features/scanned_code/application/scan_fills.dart';
import 'package:datarunmobile/generated/l10n.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:reactive_forms/reactive_forms.dart';
import 'package:scanned_code/scanned_code.dart';

import '../../dev/support/form_template_fixture.dart';

/// What an accepted code fills beside its field (scan-flow design 1.4):
/// the count and how it was entered, in the field's row, or in the record
/// when it does not repeat. Every code and value here is invented.
void main() {
  setUpAll(() => S.load(const Locale('ar')));

  final reader = ScannedCodeReader();
  NormalizedCode code(String stored) =>
      (reader.readStored(stored) as CodeRead).code;
  final bale = code(
      '(00)069733253918768274(02)06973325391877(10)YE522545(11)251200(37)50');
  final net = code('(01)06973325391877(10)YE522545(21)A1');
  final typedBale = code('(00)069733253918768274');

  FieldInstance<String> codeField(SectionElement<dynamic> scope, String name) =>
      scope.element(name) as FieldInstance<String>;

  RepeatItemInstance row(Section root) =>
      (root.element('bales') as RepeatSection).elements.single;

  /// A receipt: a code outside the rows, with a whole-number count and a
  /// Text entry method; and rows of bales, each with a code, a decimal
  /// count, and a SelectOne entry method in a plain group inside the row,
  /// over a nested repeat of notes.
  ({Section root, FormTemplateRepository form}) build({
    Map<String, Object?>? rowFills,
    List<String> entryCodes = const ['SCANNED', 'TYPED'],
    bool deletedTyped = false,
    String netsType = 'IntegerPositive',
    List<Map<String, Object?>> moreFields = const [],
  }) {
    final repository = formRepositoryFromJson({
      'uid': 'receipt-v1',
      'name': 'Receipt',
      'versionUid': 'receipt-v1',
      'versionNumber': 1,
      'fields': [
        {
          'id': 'code-field',
          'name': 'waybill_code',
          'type': 'ScannedCode',
          'scan': {
            'fills': {'count': 'waybill_count', 'entryMethod': 'waybill_how'},
          },
        },
        {
          'id': 'count-field',
          'name': 'waybill_count',
          'type': 'IntegerZeroOrPositive',
        },
        {'id': 'how-field', 'name': 'waybill_how', 'type': 'Text'},
        {
          'id': 'bale-code-field',
          'name': 'bale_code',
          'type': 'ScannedCode',
          'path': 'bales.bale_code',
          'parent': 'bales-section',
          'scan': {
            'fills': rowFills ??
                {'count': 'bale_nets', 'entryMethod': 'bale_how'},
          },
        },
        {
          'id': 'bale-nets-field',
          'name': 'bale_nets',
          'type': netsType,
          'path': 'bales.bale_nets',
          'parent': 'bales-section',
        },
        {
          'id': 'bale-how-field',
          'name': 'bale_how',
          'type': 'SelectOne',
          'optionSet': 'os-entry',
          'path': 'bales.details.bale_how',
          'parent': 'details-section',
        },
        {
          'id': 'note-count-field',
          'name': 'note_count',
          'type': 'Integer',
          'path': 'bales.notes.note_count',
          'parent': 'notes-section',
        },
        ...moreFields,
      ],
      'sections': [
        {
          'id': 'bales-section',
          'name': 'bales',
          'path': 'bales',
          'repeatable': true,
        },
        {
          'id': 'details-section',
          'name': 'details',
          'path': 'bales.details',
          'parent': 'bales-section',
        },
        {
          'id': 'notes-section',
          'name': 'notes',
          'path': 'bales.notes',
          'parent': 'bales-section',
          'repeatable': true,
        },
      ],
      'optionMap': {
        'os-entry': [
          for (final (order, code) in entryCodes.indexed)
            {
              'id': 'opt-$code',
              'optionSet': 'os-entry',
              'code': code,
              'name': code,
              'label': {'ar': code == 'SCANNED' ? 'ممسوح' : 'مكتوب'},
              'order': order,
              if (deletedTyped && code == 'TYPED')
                'deletedAt': '2026-12-01T00:00:00Z',
            },
        ],
      },
    });
    final value = <String, Object?>{
      'bales': [
        {
          '_id': 'row-1',
          'notes': [
            {'_id': 'note-1'},
          ],
        },
      ],
    };
    final group = FormGroup(
        FormElementControlBuilder.formDataControls(repository, value));
    final root = Section(
      template: repository.rootSection,
      form: group,
      elements: FormElementBuilder.buildFormElements(group, repository,
          initialFormValue: value),
    )..bindControlReferences();
    return (root: root, form: repository);
  }

  FillTargets targetsOf(
          FormTemplateRepository form, FieldInstance<String> field) =>
      ScanFillTargets.resolve(form, field.template) as FillTargets;

  List<String> refusalOf(Map<String, Object?> fills,
      {List<String> entryCodes = const ['SCANNED', 'TYPED'],
      bool deletedTyped = false,
      String netsType = 'IntegerPositive'}) {
    final (:root, :form) = build(
        rowFills: fills,
        entryCodes: entryCodes,
        deletedTyped: deletedTyped,
        netsType: netsType);
    final field = row(root).element('bale_code') as FieldInstance<String>;
    return switch (ScanFillTargets.resolve(form, field.template)) {
      FillsRefused(:final problems) => problems,
      final targets => throw StateError('not refused: $targets'),
    };
  }


  test('a bale outside the rows fills a whole-number count and a Text field',
      () {
    final (:root, :form) = build();
    final field = codeField(root, 'waybill_code');

    writeScanFills(field, targetsOf(form, field), bale, EntryMethod.scanned);

    expect(root.element('waybill_count').value, 50);
    expect(root.element('waybill_count'), isA<FieldInstance<int>>());
    expect(root.element('waybill_how').value, 'SCANNED');
  });

  test(
      'a net in a row fills 1 into its count, and the code into a '
      'SelectOne in a group inside the row', () {
    final (:root, :form) = build();
    final bales = row(root);
    final field = codeField(bales, 'bale_code');

    writeScanFills(field, targetsOf(form, field), net, EntryMethod.scanned);

    expect(bales.element('bale_nets').value, 1);
    expect(bales.element('bale_nets'), isA<FieldInstance<int>>());
    expect(bales.element('details.bale_how').value, 'SCANNED');
    expect(root.element('waybill_count').value, isNull,
        reason: 'a fill writes beside the scanned field only');
  });

  test('a typed bale fills the count it was given, and TYPED', () {
    final (:root, :form) = build();
    final bales = row(root);
    final field = codeField(bales, 'bale_code');

    writeScanFills(field, targetsOf(form, field), typedBale, EntryMethod.typed,
        count: 46);

    expect(bales.element('bale_nets').value, 46);
    expect(bales.element('details.bale_how').value, 'TYPED');
  });

  test('a bale without a count leaves the count as it was', () {
    final (:root, :form) = build();
    final field = codeField(root, 'waybill_code');
    (root.element('waybill_count') as FieldInstance<int>).updateValue(12);

    writeScanFills(field, targetsOf(form, field), typedBale, EntryMethod.typed);

    expect(root.element('waybill_count').value, 12);
    expect(root.element('waybill_how').value, 'TYPED');
  });

  test('settings that fill nothing write nothing', () {
    final (:root, :form) = build(rowFills: {});
    final bales = row(root);
    final field = codeField(bales, 'bale_code');

    writeScanFills(field, targetsOf(form, field), bale, EntryMethod.scanned);

    expect(bales.element('bale_nets').value, isNull);
    expect(bales.element('details.bale_how').value, isNull);
  });

  group('fills a publish check refuses make the field refuse to scan', () {
    test('a name that is no field', () {
      expect(refusalOf({'count': 'nets'}),
          ['fills.count names `nets`, which is no field of this form']);
    });

    test('a field outside the row, or in a repeat nested in it', () {
      expect(refusalOf({'count': 'waybill_count'}), [
        'fills.count names `waybill_count`, which is outside any repeated '
            'section: a fill writes beside the scanned field, in the rows '
            'of `bales`',
      ]);
      expect(refusalOf({'count': 'note_count'}), [
        'fills.count names `note_count`, which is in the rows of '
            '`bales.notes`: a fill writes beside the scanned field, in the '
            'rows of `bales`',
      ]);
    });

    test('a count that is no number field', () {
      expect(refusalOf({'count': 'bale_how'}).single,
          startsWith('fills.count names `bale_how`, whose type is SelectOne'));
    });

    test('a count in a number field that can be negative or a fraction', () {
      for (final type in ['Number', 'Integer']) {
        expect(refusalOf({'count': 'bale_nets'}, netsType: type), [
          'fills.count names `bale_nets`, whose type is $type: count needs a '
              'number field that can hold a count (IntegerPositive, '
              'IntegerZeroOrPositive)',
        ]);
      }
    });

    test('an entry method that is a number, or a SelectOne without both codes',
        () {
      expect(refusalOf({'entryMethod': 'bale_nets'}).single,
          startsWith('fills.entryMethod names `bale_nets`, whose type is '
              'IntegerPositive'));
      expect(refusalOf({'entryMethod': 'bale_how'}, entryCodes: ['SCANNED']),
          ['fills.entryMethod names `bale_how`, whose option set `os-entry` '
              'has no option coded TYPED']);
      expect(
          refusalOf({'entryMethod': 'bale_how'}, deletedTyped: true),
          ['fills.entryMethod names `bale_how`, whose option set `os-entry` '
              'has no option coded TYPED'],
          reason: 'a deleted option is not in use');
    });

    test('other options beside SCANNED and TYPED may stay', () {
      final (:root, :form) = build(
          rowFills: {'entryMethod': 'bale_how'},
          entryCodes: ['SCANNED', 'TYPED', 'OTHER']);
      final field = codeField(row(root), 'bale_code');
      expect(ScanFillTargets.resolve(form, field.template), isA<FillTargets>());
    });
  });

  test(
      'the count field a typed bale\'s count goes to: the one the fills '
      'name; none when they name none, or are refused', () {
    for (final (fills, count) in [
      (<String, Object?>{'count': 'bale_nets'}, 'bale-nets-field'),
      (<String, Object?>{'entryMethod': 'bale_how'}, null),
      (<String, Object?>{'count': 'nets'}, null),
    ]) {
      final (:root, :form) = build(rowFills: fills);
      final field = row(root).element('bale_code') as FieldInstance<String>;
      expect(ScanFillTargets.resolve(form, field.template).countField?.id,
          count,
          reason: '$fills');
    }
  });

  test(
      'two fields of one name: a fill names the first, as the server\'s '
      'publish check reads it', () {
    final (:root, :form) = build(moreFields: [
      {
        'id': 'other-nets-field',
        'name': 'bale_nets',
        'type': 'Integer',
        'path': 'bales.notes.bale_nets',
        'parent': 'notes-section',
      },
    ]);
    final field = row(root).element('bale_code') as FieldInstance<String>;
    expect(targetsOf(form, field).countId, 'bale-nets-field');
  });

  test('a count field finds the code field that fills it, in its own scope',
      () {
    final (:root, :form) = build();
    final bales = row(root);
    FieldInstance<String>? counting(SectionElement<dynamic> scope, String name) =>
        codeFieldCounting(scope.element(name) as FieldInstance<dynamic>, form);

    expect(counting(bales, 'bale_nets'), same(bales.element('bale_code')));
    expect(counting(root, 'waybill_count'), same(root.element('waybill_code')));
    expect(counting(root, 'waybill_how'), isNull);
  });

  test('a label gives its count: (37) for a bale, 1 for a net, none typed', () {
    expect(labelCountOf(bale), 50);
    expect(labelCountOf(net), 1);
    expect(labelCountOf(typedBale), isNull);
  });
}
