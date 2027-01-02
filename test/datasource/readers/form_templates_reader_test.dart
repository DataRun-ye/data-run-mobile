import 'package:datarunmobile/app/di/injection.dart';
import 'package:datarunmobile/core/sync/model/sync_progress_event.dart';
import 'package:datarunmobile/database/app_database.dart';
import 'package:datarunmobile/datasource/remote_data_sources/form_template_datasource.dart';
import 'package:flutter_test/flutter_test.dart';

import 'route_contract.dart';
import 'route_harness.dart';

/// `GET formTemplates?paged=false` (FormTemplatesReader); the versions'
/// route has its own test.
void main() {
  Future<List<String>> all(AppDatabase database) async => [
        for (final row in await database.select(database.formTemplates).get())
          row.id,
      ];

  routeContract(
    sample: 'formTemplates',
    listKey: 'formTemplates',
    resource: DataFormTemplateDatasource.new,
    answers: (answer) => {
      'formTemplates': answer,
      'formTemplateVersions': {'formTemplateVersions': <Object?>[]},
    },
    storedIds: all,
    // No enum is read: a status the server may add.
    unknownEnumField: 'status',
    unknownEnumValue: 'DRAFT',
    optionalField: 'description',
    badRowField: 'name',
  );

  test('a form without its versionUid, which nothing reads, is stored',
      () async {
    final database = memoryDatabase('form-templates-version-uid');
    addTearDown(() async {
      await database.close();
      await appLocator.reset();
    });
    final answer = sampleAnswer('formTemplates');
    itemsOf(answer, 'formTemplates').first.remove('versionUid');

    final outcome =
        await syncResource(database, DataFormTemplateDatasource.new, {
      'formTemplates': answer,
      'formTemplateVersions': {'formTemplateVersions': <Object?>[]},
    });

    expect(outcome.state, SyncProgressState.SUCCEEDED);
    expect((await all(database))..sort(), ['Frm0000001a', 'Frm0000002b']);
    expect(outcome.log.isEmpty, isTrue, reason: outcome.log.summary());
  });

  test(
      'fields no feature reads, in another type, no longer skip the form: '
      'versionNumber as text, a date that does not parse', () async {
    final database = memoryDatabase('form-templates-unread');
    addTearDown(() async {
      await database.close();
      await appLocator.reset();
    });
    final answer = sampleAnswer('formTemplates');
    itemsOf(answer, 'formTemplates').first
      ..['versionNumber'] = '2'
      ..['lastModifiedDate'] = 'yesterday';

    final outcome =
        await syncResource(database, DataFormTemplateDatasource.new, {
      'formTemplates': answer,
      'formTemplateVersions': {'formTemplateVersions': <Object?>[]},
    });

    expect(outcome.state, SyncProgressState.SUCCEEDED);
    expect((await all(database))..sort(), ['Frm0000001a', 'Frm0000002b']);
    expect(outcome.log.isEmpty, isTrue, reason: outcome.log.summary());
  });
}
