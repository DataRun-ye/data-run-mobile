import 'package:datarunmobile/app/di/injection.dart';
import 'package:datarunmobile/core/form/builder/form_element_builder.dart';
import 'package:datarunmobile/core/form/builder/form_element_control_builder.dart';
import 'package:datarunmobile/database/app_database.dart';
import 'package:datarunmobile/features/form_submission/application/element/form_element.dart';
import 'package:datarunmobile/features/form_submission/application/element/form_instance.dart';
import 'package:datarunmobile/features/form_submission/application/element/form_metadata.dart';
import 'package:datarunmobile/features/form_submission/application/field_context_registry.dart';
import 'package:datarunmobile/features/scanned_code/application/row_codes.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:reactive_forms/reactive_forms.dart';
import 'package:scanned_code/scanned_code.dart';

import '../../dev/support/form_template_fixture.dart';
import 'support/itn_labels.dart';

/// The codes the rows of a repeat hold at its scanned-code field, which the
/// record keeps (scan-flow design 2.5): a label already in the record is
/// found by its instance code, a bale's number or a net's product and
/// serial, with the row that holds it, as rows are added, removed, put back
/// or changed, never by reading the rows again. The codes of a field the
/// record judges by R6 are made as it opens; any other's once asked for.
/// Every code here is invented.
void main() {
  const otherBale = '(00)069733253918768281';
  const typedBale = '(00)069733253918768274';

  late AppDatabase database;
  late FormInstance instance;
  late RepeatSection rows;

  /// The values the codes were read from, one per read.
  late List<String> reads;
  String? countedIdentity(String value) {
    reads.add(value);
    return switch (ScannedCodeReader().readStored(value)) {
      CodeRead(:final code) => code.identity,
      _ => null,
    };
  }

  RowCodes codes() => instance.rowCodes(rows, 'code-field');

  NormalizedCode code(String value) =>
      (ScannedCodeReader().readStored(value) as CodeRead).code;

  /// A record of rows holding [codes]; [judged], its code field has scan
  /// settings, which R6 judges.
  void build(List<String?> codes, {bool judged = true}) {
    final repository = formRepositoryFromJson({
      'uid': 'receipt-v1',
      'name': 'Receipt',
      'versionUid': 'receipt-v1',
      'versionNumber': 1,
      'fields': [
        {
          'id': 'code-field',
          'name': 'code',
          'type': 'ScannedCode',
          'path': 'items.code',
          'parent': 'items-section',
          if (judged)
            'scan': {
              'fills': {'count': 'count'},
            },
        },
        {
          'id': 'count-field',
          'name': 'count',
          'type': 'IntegerPositive',
          'path': 'items.count',
          'parent': 'items-section',
        },
      ],
      'sections': [
        {
          'id': 'items-section',
          'name': 'items',
          'path': 'items',
          'repeatable': true,
        },
      ],
    });
    final value = <String, Object?>{
      'items': [
        for (final (index, code) in codes.indexed)
          {'_id': 'row-$index', 'code': code, 'count': 1},
      ],
    };
    final form = FormGroup(
        FormElementControlBuilder.formDataControls(repository, value));
    final root = Section(
      template: repository.rootSection,
      form: form,
      elements: FormElementBuilder.buildFormElements(form, repository,
          initialFormValue: value),
    )
      ..bindControlReferences()
      ..resolveDependencies()
      ..evaluate(emitEvent: false);
    rows = root.element('items') as RepeatSection;
    instance = FormInstance(
      submissionId: 'submission-1',
      entryStarted: DateTime.utc(2026, 12, 29),
      enabled: true,
      form: form,
      rootSection: root,
      formFlatTemplate: repository,
      formMetadata:
          const FormMetadata(formId: 'receipt', versionUid: 'receipt-v1'),
      fieldKeysRegistery: FieldContextRegistry(),
    );
  }

  setUp(() async {
    reads = [];
    FormInstance.debugIdentityOf = countedIdentity;
    await appLocator.reset();
    database =
        AppDatabase(executor: NativeDatabase.memory(), userId: 'row-codes');
    appLocator.registerSingleton<AppDatabase>(database);
  });

  tearDown(() async {
    FormInstance.debugIdentityOf = null;
    instance.dispose();
    await database.close();
    await appLocator.reset();
  });

  FieldInstance<String> codeField(RepeatItemInstance row) =>
      row.element('code') as FieldInstance<String>;

  test(
      'a label in a row is found with its row\'s number, by its instance '
      'code: a bale typed as its number alone is the bale scanned whole', () {
    build([baleCode, netCode]);

    expect(codes().rowHolding(code(baleCode)), 1);
    expect(codes().rowHolding(code(typedBale)), 1);
    expect(codes().rowHolding(code(netCode)), 2);
    expect(codes().rowHolding(code(otherBale)), isNull);
  });

  test(
      'the rows are read once, as the record opens; a check reads none of '
      'them', () {
    build([baleCode, netCode, null]);
    expect(reads, [baleCode, netCode]);

    final found = codes();
    expect(reads, [baleCode, netCode]);
    for (var i = 0; i < 50; i++) {
      found.rowHolding(code(otherBale));
      found.rowHolding(code(netCode));
    }
    expect(identical(codes(), found), isTrue);
    expect(reads, hasLength(2), reason: 'no check reads a row');
  });

  test(
      'a row added with a code is found at once, reading only its own code; '
      'removed, it is found no more', () {
    build([baleCode]);
    codes();
    reads.clear();

    final added =
        instance.appendRow(rows, values: {'code-field': otherBale, 'count-field': 1});

    expect(codes().rowHolding(code(otherBale)), 2);
    expect(reads, [otherBale]);

    instance.removeRepeatedItems([added], rows);
    expect(codes().rowHolding(code(otherBale)), isNull);
    expect(codes().rowHolding(code(baleCode)), 1);
  });

  test(
      'a field the record does not judge: its codes are made once asked '
      'for, reading the rows then', () {
    build([baleCode, netCode], judged: false);
    expect(reads, isEmpty);

    expect(codes().rowHolding(code(netCode)), 2);
    expect(reads, [baleCode, netCode]);
  });

  test(
      'a row whose add fails, its code read by codes first asked for during '
      'the add, is dropped from them with it: they count the drop, and '
      'follow its field no more', () {
    // Codes made on first ask: a field the record does not judge.
    build([baleCode], judged: false);
    addTearDown(() => FormInstance.debugAppendRowStep = null);
    late RowCodes asked;
    late FieldInstance<String> deadCode;
    late int changesWhileIn;
    FormInstance.debugAppendRowStep = (at) {
      if (at != AppendRowStep.valueGiven) return;
      deadCode = codeField(rows.elements.last);
      // Made now, the codes read every row there: the new one with them.
      asked = codes();
      changesWhileIn = asked.changes;
      throw StateError('injected');
    };

    expect(
        () => instance.appendRow(rows,
            values: {'code-field': otherBale, 'count-field': 1}),
        throwsStateError);
    FormInstance.debugAppendRowStep = null;

    expect(reads, [baleCode, otherBale],
        reason: 'the codes read the new row while it was in');
    expect(rows.elements, hasLength(1));
    expect(asked.changes, greaterThan(changesWhileIn),
        reason: 'a view made of the codes while the row was in is stale');
    expect(deadCode.valueListener, isNull);
    final changes = asked.changes;
    reads.clear();
    deadCode.updateValue(typedBale);
    expect(reads, isEmpty, reason: 'the row taken back is read no more');
    expect(asked.changes, changes);
    expect(asked.rowHolding(code(baleCode)), 1);
  });

  test('a row put back after its removal is found again, at its place', () {
    build([baleCode, netCode]);
    codes();
    final first = rows.elements.first;
    final value = first.retainedValue;
    instance.removeRepeatedItems([first], rows);
    expect(codes().rowHolding(code(baleCode)), isNull);
    expect(codes().rowHolding(code(netCode)), 1,
        reason: 'a row\'s number is its place now');

    instance.restoreRemovedRow(rows, 0, value);

    expect(codes().rowHolding(code(baleCode)), 1);
    expect(codes().rowHolding(code(netCode)), 2);
  });

  test(
      'a row\'s code changed, in its editor or by a fill, is found under the '
      'new code and no more under the old', () {
    build([baleCode, netCode]);
    codes();
    final first = rows.elements.first;

    // As the row editor changes it: the row's controls made, the control
    // given the value.
    instance.materializeRepeatItem(first);
    final control = codeField(first).elementControl;
    control.updateValue(otherBale);
    codeField(first).handleControlValueChanged(otherBale);
    expect(codes().rowHolding(code(otherBale)), 1);
    expect(codes().rowHolding(code(baleCode)), isNull);
    instance.dematerializeRepeatItem(first);

    codeField(rows.elements.last).updateValue(baleCode);
    expect(codes().rowHolding(code(baleCode)), 2);
    expect(codes().rowHolding(code(netCode)), isNull);

    codeField(rows.elements.last).updateValue(null);
    expect(codes().rowHolding(code(baleCode)), isNull);
  });

  test(
      'a row whose edit was discarded holds its code as before the edit, '
      'and is found under it', () {
    build([baleCode]);
    codes();
    final row = rows.elements.single;
    final before = row.retainedValue;
    codeField(row).updateValue(otherBale);
    expect(codes().rowHolding(code(otherBale)), 1);

    instance.restoreRepeatedItem(row, rows, before,
        dirty: false, touched: false);

    expect(codes().rowHolding(code(baleCode)), 1);
    expect(codes().rowHolding(code(otherBale)), isNull);
  });

  test('a row\'s own code is no duplicate of itself', () {
    build([baleCode, netCode]);

    expect(codes().rowHolding(code(baleCode), except: rows.elements.first),
        isNull);
    expect(codes().rowHolding(code(netCode), except: rows.elements.first), 2);
  });

  test(
      'two rows holding one label (data from before the check): the first '
      'is named, and the other once the first is gone', () {
    build([netCode, baleCode, netCode]);

    expect(codes().rowHolding(code(netCode)), 1);
    instance.removeRepeatedItems([rows.elements.first], rows);
    expect(codes().rowHolding(code(netCode)), 2);
  });

  test(
      'a value that is no code, a raw scan an app up to 6.1.x stored, is in '
      'no row\'s codes', () {
    build([baleNumberStrip, baleCode]);

    expect(codes().rowHolding(code(typedBale)), 2);
  });
}
