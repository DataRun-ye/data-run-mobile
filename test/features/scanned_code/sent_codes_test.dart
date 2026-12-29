import 'package:datarunmobile/app/di/injection.dart';
import 'package:datarunmobile/core/exception/failure_snapshot.dart';
import 'package:datarunmobile/core/form/builder/form_element_builder.dart';
import 'package:datarunmobile/core/form/builder/form_element_control_builder.dart';
import 'package:datarunmobile/data/form_template_repository.dart';
import 'package:datarunmobile/database/app_database.dart';
import 'package:datarunmobile/database/shared/submission_status.dart';
import 'package:datarunmobile/features/form_submission/application/element/form_element.dart';
import 'package:datarunmobile/features/form_submission/application/element/form_instance.dart';
import 'package:datarunmobile/features/form_submission/application/element/form_metadata.dart';
import 'package:datarunmobile/features/form_submission/application/field_context_registry.dart';
import 'package:datarunmobile/features/form_submission/application/repeat_row_edit_session.dart';
import 'package:datarunmobile/features/scanned_code/application/sent_codes.dart';
import 'package:datarunmobile/features/scanned_code/application/stored_code_validator.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:reactive_forms/reactive_forms.dart';

import '../../dev/support/form_template_fixture.dart';
import 'support/itn_labels.dart';

/// A code the server holds already is not judged on the phone, as the
/// upload does not judge it (data-run-api's ScannedCodeCheck): in a record
/// sent at least once, the codes it held when the form opened it, at that
/// field in any row. A code entered or changed since is judged, and every
/// code of a record never sent. Every code here is invented.
void main() {
  late AppDatabase database;
  late FormTemplateRepository repository;

  setUp(() async {
    await appLocator.reset();
    database =
        AppDatabase(executor: NativeDatabase.memory(), userId: 'sent-codes');
    appLocator.registerSingleton<AppDatabase>(database);
    repository = formRepositoryFromJson({
      'uid': 'receipt-v1',
      'name': 'Receipt',
      'versionUid': 'receipt-v1',
      'versionNumber': 1,
      'fields': [
        {
          'id': 'pallet-field',
          'name': 'pallet',
          'type': 'ScannedCode',
          'path': 'pallet',
        },
        {
          'id': 'code-field',
          'name': 'code',
          'type': 'ScannedCode',
          'path': 'bales.code',
          'parent': 'bales-section',
        },
      ],
      'sections': [
        {
          'id': 'bales-section',
          'name': 'bales',
          'path': 'bales',
          'repeatable': true,
        },
      ],
    });
  });

  tearDown(() async {
    await database.close();
    await appLocator.reset();
  });

  /// A raw scan an app up to 6.1.x stored at the record's field and in its
  /// second row; a normalized code in its first. [refusedWith], the
  /// server's answer to its last send.
  DataInstance record(InstanceSyncStatus state,
          {required bool toUpdate, String? refusedWith}) =>
      DataInstance(
        id: 'submission-1',
        formTemplate: 'receipt',
        templateVersion: 'receipt-v1',
        syncState: state,
        isToUpdate: toUpdate,
        lastSyncMessage: refusedWith == null
            ? null
            : FailureSnapshot.fromServerResponse(refusedWith).encode(),
        deleted: false,
        startEntryTime: DateTime.utc(2026, 12, 29),
        formData: {
          'pallet': baleNumberStrip,
          'bales': [
            {'_id': 'row-0', 'code': baleCode},
            {'_id': 'row-1', 'code': baleNumberStrip},
          ],
        },
      );

  /// The record opened as the form opens it (FormFlowBootstrapper).
  FormInstance open(DataInstance record, {required bool enabled}) {
    final sent = SentCodes.ofRecord(repository, record);
    final form = FormGroup(FormElementControlBuilder.formDataControls(
        repository, record.formData,
        sent: sent));
    final root = Section(
      template: repository.rootSection,
      form: form,
      elements: FormElementBuilder.buildFormElements(form, repository,
          initialFormValue: record.formData, sent: sent),
    )
      ..bindControlReferences()
      ..resolveDependencies()
      ..evaluate(emitEvent: false);
    final instance = FormInstance(
      submissionId: record.id,
      entryStarted: record.startEntryTime,
      enabled: enabled,
      form: form,
      rootSection: root,
      formFlatTemplate: repository,
      sentCodes: sent,
      formMetadata:
          const FormMetadata(formId: 'receipt', versionUid: 'receipt-v1'),
      fieldKeysRegistery: FieldContextRegistry(),
    );
    addTearDown(instance.dispose);
    return instance;
  }

  FieldInstance<dynamic> pallet(FormInstance instance) =>
      instance.formSection.element('pallet') as FieldInstance<dynamic>;
  RepeatSection bales(FormInstance instance) =>
      instance.formSection.element('bales') as RepeatSection;
  FieldInstance<dynamic> codeIn(FormInstance instance, int row) =>
      bales(instance).elements[row].element('code') as FieldInstance<dynamic>;

  test('a record synced, opened read-only: no code it holds is an error', () {
    final instance =
        open(record(InstanceSyncStatus.synced, toUpdate: true), enabled: false);

    expect(pallet(instance).hasErrors, isFalse);
    expect(codeIn(instance, 1).hasErrors, isFalse,
        reason: 'a row not open is judged by its value alone');
    expect(instance.formSection.hasErrors, isFalse);
  });

  for (final (kind, state, toUpdate) in [
    ('synced', InstanceSyncStatus.synced, true),
    (
      'synced, recorded by an app that kept no isToUpdate',
      InstanceSyncStatus.synced,
      false
    ),
    (
      'sent, then changed and made final again',
      InstanceSyncStatus.finalized,
      true
    ),
    ('sent, then changed and kept as a draft', InstanceSyncStatus.draft, true),
  ]) {
    test(
        'a record $kind, opened to edit: a code it held does not block; a '
        'code changed is judged', () {
      final instance = open(record(state, toUpdate: toUpdate), enabled: true);

      expect(pallet(instance).hasErrors, isFalse);
      expect(codeIn(instance, 1).hasErrors, isFalse);
      expect(instance.formSection.hasErrors, isFalse,
          reason: 'it can be made final');

      pallet(instance).updateValue(otherBaleNumberStrip);
      expect(pallet(instance).errors, contains(StoredCodeValidator.errorKey),
          reason: 'a code the server does not hold');
      pallet(instance).updateValue(baleNumberStrip);
      expect(pallet(instance).hasErrors, isFalse, reason: 'held again');

      codeIn(instance, 0).updateValue(otherBaleNumberStrip);
      expect(codeIn(instance, 0).errors, contains(StoredCodeValidator.errorKey),
          reason: 'a row not open, changed');
      codeIn(instance, 0).updateValue(baleNumberStrip);
      expect(codeIn(instance, 0).hasErrors, isFalse,
          reason: 'a code the field held in another row: the server holds '
              'it at this field, in any row');
    });
  }

  test(
      'a record synced, a row opened to edit: its held code does not block '
      'its save; a code changed there is judged', () {
    final instance =
        open(record(InstanceSyncStatus.synced, toUpdate: true), enabled: true);
    final row = bales(instance).elements[1];
    instance.materializeRepeatItem(row);
    final session = RepeatRowEditSession(
      formInstance: instance,
      parent: bales(instance),
      item: row,
      isNew: false,
    );

    expect(session.isValid, isTrue);

    (row.element('code') as FieldInstance<dynamic>)
        .updateValue(otherBaleNumberStrip);
    expect(session.isValid, isFalse);
  });

  test(
      'a record synced, a row\'s edit discarded: the code it held is back in '
      'the row, not judged', () {
    final instance =
        open(record(InstanceSyncStatus.synced, toUpdate: true), enabled: true);
    final row = bales(instance).elements[1];
    instance.materializeRepeatItem(row);
    final session = RepeatRowEditSession(
      formInstance: instance,
      parent: bales(instance),
      item: row,
      isNew: false,
    );
    (row.element('code') as FieldInstance<dynamic>)
        .updateValue(otherBaleNumberStrip);
    expect(session.isValid, isFalse);

    final restored = session.discard()!;

    final code = restored.element('code') as FieldInstance<dynamic>;
    expect(code.value, baleNumberStrip);
    expect(code.hasErrors, isFalse);
    expect(instance.formSection.hasErrors, isFalse);
  });

  test(
      'a record synced, a row added: a code the field held, in any row, is '
      'not judged once its edit ends; another code is', () {
    final instance =
        open(record(InstanceSyncStatus.synced, toUpdate: true), enabled: true);

    RepeatItemInstance addRow(String code) {
      final row = instance.onAddRepeatedItem(bales(instance));
      instance.materializeRepeatItem(row);
      (row.element('code') as FieldInstance<dynamic>).updateValue(code);
      instance.dematerializeRepeatItem(row);
      return row;
    }

    expect(addRow(baleNumberStrip).element('code').hasErrors, isFalse);
    expect(instance.formSection.hasErrors, isFalse);
    expect(addRow(otherBaleNumberStrip).element('code').errors,
        contains(StoredCodeValidator.errorKey));
  });

  test(
      'a draft never sent: every code is judged, at the record and in a row, '
      'so it cannot be made final', () {
    final instance =
        open(record(InstanceSyncStatus.draft, toUpdate: false), enabled: true);

    expect(pallet(instance).errors, contains(StoredCodeValidator.errorKey));
    expect(codeIn(instance, 1).errors, contains(StoredCodeValidator.errorKey));
    expect(codeIn(instance, 0).hasErrors, isFalse, reason: 'a code accepted');
    expect(instance.formSection.hasErrors, isTrue);
  });

  for (final (kind, state) in [
    ('as the upload left it', InstanceSyncStatus.refused),
    ('then changed and kept as a draft', InstanceSyncStatus.draft),
  ]) {
    test(
        'a record sent, then refused with E4130, $kind: every code is judged, '
        'so the field shows why', () {
      final instance = open(
          record(state,
              toUpdate: true,
              refusedWith: 'E4130: The code in `code` (row 2 of `bales`) is '
                  'not accepted: it is not a code the label holds'),
          enabled: true);

      expect(codeIn(instance, 1).errors, contains(StoredCodeValidator.errorKey),
          reason: 'the code the server refused');
      expect(pallet(instance).errors, contains(StoredCodeValidator.errorKey),
          reason: 'every code: the server names only the first it refuses');
      expect(codeIn(instance, 0).hasErrors, isFalse, reason: 'a code accepted');
    });
  }

  test(
      'a record sent, then refused for another reason (E4117): the codes it '
      'held are not judged', () {
    final instance = open(
        record(InstanceSyncStatus.refused,
            toUpdate: true,
            refusedWith: 'E4117: The household value is not valid'),
        enabled: true);

    expect(instance.formSection.hasErrors, isFalse);
  });

  test('a record never sent, made final under 6.1.x: judged as a draft', () {
    final instance = open(record(InstanceSyncStatus.finalized, toUpdate: false),
        enabled: true);

    expect(instance.formSection.hasErrors, isTrue);
  });
}
