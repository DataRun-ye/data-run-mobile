import 'package:datarunmobile/app/di/injection.dart';
import 'package:datarunmobile/core/form/element_template/field_template.entity.dart';
import 'package:datarunmobile/core/sync/model/sync_progress_event.dart';
import 'package:datarunmobile/database/app_database.dart';
import 'package:datarunmobile/datasource/remote_data_sources/form_template_datasource.dart';
import 'package:drift/drift.dart' show driftRuntimeOptions;
import 'package:flutter_test/flutter_test.dart';

import 'route_harness.dart';

/// `GET formTemplateVersions?paged=false` (FormTemplateVersionsReader),
/// fetched with the forms' route.
void main() {
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
  late AppDatabase database;

  setUp(() => database = memoryDatabase('versions-reader'));

  tearDown(() async {
    await database.close();
    await appLocator.reset();
  });

  Future<SyncOutcome> sync(Map<String, dynamic> versions) =>
      syncResource(database, DataFormTemplateDatasource.new, {
        'formTemplates': sampleAnswer('formTemplates'),
        'formTemplateVersions': versions,
      });

  Future<List<String>> stored() async => [
        for (final row
            in await database.select(database.formTemplateVersions).get())
          '${row.template} v${row.versionNumber} ${row.fields.length} fields',
      ]..sort();

  List<Map<String, dynamic>> versionsOf(Map<String, dynamic> answer) =>
      itemsOf(answer, 'formTemplateVersions');

  List<Map<String, dynamic>> fieldsOf(Map<String, dynamic> version) =>
      (version['fields'] as List).cast<Map<String, dynamic>>();

  const both = ['Frm0000001a v1 1 fields', 'Frm0000001a v2 7 fields'];

  test(
      'the sample is stored whole: an element\'s resourceType and '
      'scannedCodeProperties are not read', () async {
    final outcome = await sync(sampleAnswer('formTemplateVersions'));

    expect(outcome.state, SyncProgressState.SUCCEEDED);
    expect(await stored(), both);
    expect(outcome.log.isEmpty, isTrue, reason: outcome.log.summary());
  });

  test('an unknown resourceType is not read', () async {
    final answer = sampleAnswer('formTemplateVersions');
    fieldsOf(versionsOf(answer)[1])[4]['resourceType'] = 'Household';

    final outcome = await sync(answer);

    expect(outcome.state, SyncProgressState.SUCCEEDED);
    expect(await stored(), both);
  });

  test('an unknown key, on a version or an element, is ignored', () async {
    final answer = sampleAnswer('formTemplateVersions');
    for (final version in versionsOf(answer)) {
      version['aKeyAddedLater'] = {'any': 1};
      for (final field in fieldsOf(version)) {
        field['aPropertyAddedLater'] = [1, 2];
      }
    }

    final outcome = await sync(answer);

    expect(outcome.state, SyncProgressState.SUCCEEDED);
    expect(await stored(), both);
  });

  test('missing optional fields are tolerated: the options, a field\'s code',
      () async {
    final answer = sampleAnswer('formTemplateVersions');
    versionsOf(answer).first.remove('options');
    fieldsOf(versionsOf(answer).first).first.remove('code');

    final outcome = await sync(answer);

    expect(outcome.state, SyncProgressState.SUCCEEDED);
    expect(await stored(), both);
  });

  test(
      'a version whose element cannot be parsed is skipped and reported; its '
      'form\'s stored versions stay', () async {
    await sync(sampleAnswer('formTemplateVersions'));
    final answer = sampleAnswer('formTemplateVersions');
    // The form's v1 no longer sent, its v2 broken; the other form's first
    // version read, so the versions are replaced.
    final other = versionsOf(answer).removeAt(0)
      ..['uid'] = 'Ver0000003c'
      ..['templateUid'] = 'Frm0000002b';
    fieldsOf(versionsOf(answer).first).first.remove('id');
    versionsOf(answer).add(other);

    final outcome = await sync(answer);

    expect(outcome.state, SyncProgressState.SUCCEEDED);
    expect(outcome.log.skippedRows, 1);
    expect(outcome.log.summary(), contains("fields 'visit_date'"));
    expect(await stored(), [...both, 'Frm0000002b v1 1 fields']);
  });

  test(
      'a form the reader skips keeps its stored versions, the answer\'s for '
      'it not stored; the others are replaced', () async {
    await sync(sampleAnswer('formTemplateVersions'));
    final forms = sampleAnswer('formTemplates');
    itemsOf(forms, 'formTemplates').first.remove('name');
    final answer = sampleAnswer('formTemplateVersions');
    final versions = versionsOf(answer);
    // The skipped form: its v1 no longer sent, a v3 added; the other form's
    // version sent for the first time.
    final third = sampleAnswer('formTemplateVersions');
    final v3 = versionsOf(third)[1]
      ..['uid'] = 'Ver0000004d'
      ..['versionNumber'] = 3;
    final other = versionsOf(third).first
      ..['uid'] = 'Ver0000003c'
      ..['templateUid'] = 'Frm0000002b';
    versions
      ..removeAt(0)
      ..addAll([v3, other]);

    final outcome = await syncResource(database, DataFormTemplateDatasource.new,
        {'formTemplates': forms, 'formTemplateVersions': answer});

    expect(outcome.state, SyncProgressState.SUCCEEDED);
    expect(await stored(), [...both, 'Frm0000002b v1 1 fields']);
    expect(outcome.log.skippedRows, 1);
  });

  test(
      'no version read, every one broken: the versions\' step fails, '
      'every stored version kept', () async {
    await sync(sampleAnswer('formTemplateVersions'));
    final answer = sampleAnswer('formTemplateVersions');
    for (final version in versionsOf(answer)) {
      version.remove('versionNumber');
    }

    final outcome = await sync(answer);

    expect(outcome.state, SyncProgressState.PARTIAL_ERROR);
    expect(await stored(), both);
    expect(outcome.log.skippedRows, 2);
  });

  test(
      'a field\'s defaultValue of any JSON type is read, its version '
      'stored', () async {
    // The server's defaultValue is an Object (FormDataElementConf).
    final answer = sampleAnswer('formTemplateVersions');
    final fields = fieldsOf(versionsOf(answer)[1]);
    fields[3]['defaultValue'] = 2;
    fields[0]['defaultValue'] = {'today': true};

    final outcome = await sync(answer);

    expect(outcome.state, SyncProgressState.SUCCEEDED);
    expect(await stored(), both);
    expect(outcome.log.isEmpty, isTrue, reason: outcome.log.summary());
  });

  test(
      'a version\'s own options, as the server sends them (uid, '
      'optionSetUid, properties), are not read: the version is stored',
      () async {
    final answer = sampleAnswer('formTemplateVersions');
    versionsOf(answer)[1]['options'] = [
      {
        'uid': 'Opt0000001a',
        'optionSetUid': 'OSet000001a',
        'properties': {'colour': 'green'},
      },
    ];

    final outcome = await sync(answer);

    expect(outcome.state, SyncProgressState.SUCCEEDED);
    expect(await stored(), both);
    expect(outcome.log.isEmpty, isTrue, reason: outcome.log.summary());
  });

  test('a rule\'s assigned value survives the stored version', () async {
    final answer = sampleAnswer('formTemplateVersions');
    final field = fieldsOf(versionsOf(answer)[1])[3];
    field['rules'] = [
      {
        'expression': '#{visit_date} != null',
        'action': 'Assign',
        'assignedValue': 3,
      },
    ];

    await sync(answer);

    final version = await (database.select(database.formTemplateVersions)
          ..where((row) => row.id.equals('Ver0000002b')))
        .getSingle();
    final stored = version.fields
        .singleWhere((element) => element.name == field['name']);
    expect(stored.rules!.single.ruleAction.assignedValue, 3);
  });

  test(
      'a field\'s attributeType, no longer read, in another type skips '
      'nothing', () async {
    final answer = sampleAnswer('formTemplateVersions');
    fieldsOf(versionsOf(answer)[1])[2]['attributeType'] = 5;

    final outcome = await sync(answer);

    expect(outcome.state, SyncProgressState.SUCCEEDED);
    expect(await stored(), both);
    expect(outcome.log.isEmpty, isTrue, reason: outcome.log.summary());
  });

  test('a version without its versionNumber is skipped, the others stored',
      () async {
    final answer = sampleAnswer('formTemplateVersions');
    versionsOf(answer).first.remove('versionNumber');

    final outcome = await sync(answer);

    expect(outcome.state, SyncProgressState.SUCCEEDED);
    expect(await stored(), ['Frm0000001a v2 7 fields']);
    expect(outcome.log.skippedRows, 1);
  });

  test('an answer without its list keeps every stored version', () async {
    await sync(sampleAnswer('formTemplateVersions'));

    final outcome = await sync(
        sampleAnswer('formTemplateVersions')..remove('formTemplateVersions'));

    expect(outcome.state, SyncProgressState.PARTIAL_ERROR);
    expect(await stored(), both);
  });

  test('a stored field no longer writes resourceType or scannedCodeProperties',
      () {
    final json = FieldTemplate.fromJson({
      'id': 'Fld000005ee',
      'name': 'district',
      'type': 'OrganisationUnit',
      'resourceType': 'OrgUnit',
      'scannedCodeProperties': {'gtin': <String>[]},
    }).toJson();

    expect(json.containsKey('resourceType'), isFalse);
    expect(json.containsKey('scannedCodeProperties'), isFalse);
  });

  test(
      'a field type the app does not know is stored as Unknown, the version '
      'kept, and reported', () async {
    final answer = sampleAnswer('formTemplateVersions');
    fieldsOf(versionsOf(answer)[1])[4]['type'] = 'Entity';

    final outcome = await sync(answer);

    expect(outcome.state, SyncProgressState.SUCCEEDED);
    expect(await stored(), both);
    expect(outcome.log.summary(), contains("unknown 'Entity'"));
    final version = await (database.select(database.formTemplateVersions)
          ..where((row) => row.id.equals('Ver0000002b')))
        .getSingle();
    expect(
        version.fields
            .singleWhere((field) => field.name == 'district')
            .type
            ?.name,
        'Unknown');
  });
}
