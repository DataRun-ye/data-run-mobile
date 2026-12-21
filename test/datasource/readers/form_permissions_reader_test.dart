import 'dart:convert';

import 'package:datarunmobile/app/di/injection.dart';
import 'package:datarunmobile/core/sync/model/sync_progress_event.dart';
import 'package:datarunmobile/database/app_database.dart';
import 'package:datarunmobile/database/converters/custom_serializer.dart';
import 'package:datarunmobile/database/converters/form_permissions.converter.dart';
import 'package:datarunmobile/database/shared/form_permission.dart';
import 'package:datarunmobile/datasource/remote_data_sources/user_form_permission_datasource.dart';
import 'package:drift/drift.dart' show driftRuntimeOptions;
import 'package:flutter_test/flutter_test.dart';

import 'route_harness.dart';

/// `GET formPermissions` (FormPermissionsReader): a route no feature reads,
/// kept safe until it goes (C2); and the table's dormant converter.
void main() {
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
  late AppDatabase database;

  setUp(() => database = memoryDatabase('form-permissions-reader'));

  tearDown(() async {
    await database.close();
    await appLocator.reset();
  });

  Future<SyncOutcome> sync(Map<String, dynamic> answer) => syncResource(
      database, UserFormAccessesDatasource.new, {'formPermissions': answer});

  Future<List<String>> stored() async => [
        for (final row
            in await database.select(database.userFormPermissions).get())
          '${row.team}/${row.form}',
      ]..sort();

  const both = ['Tm00000001a/Frm0000001a', 'Tm00000012b/Frm0000001a'];

  List<Map<String, dynamic>> rows(Map<String, dynamic> answer) =>
      itemsOf(answer, 'formPermissions');

  test('an unknown permission is not read: the row is stored', () async {
    final answer = sampleAnswer('formPermissions');
    rows(answer).first['permissions'] = ['APPROVE_EVERYTHING'];
    rows(answer)[1]['aKeyAddedLater'] = true;
    rows(answer)[1].remove('user');

    final outcome = await sync(answer);

    expect(outcome.state, SyncProgressState.SUCCEEDED);
    expect(await stored(), both);
    expect(outcome.log.isEmpty, isTrue, reason: outcome.log.summary());
  });

  test('a row without its form is skipped and reported', () async {
    final answer = sampleAnswer('formPermissions');
    rows(answer).first.remove('form');

    final outcome = await sync(answer);

    expect(outcome.state, SyncProgressState.SUCCEEDED);
    expect(await stored(), ['Tm00000012b/Frm0000001a']);
    expect(outcome.log.skippedRows, 1);
  });

  test('an answer without its list fails and changes nothing', () async {
    await sync(sampleAnswer('formPermissions'));

    final outcome =
        await sync(sampleAnswer('formPermissions')..remove('formPermissions'));

    expect(outcome.state, SyncProgressState.FAILED);
    expect(await stored(), both);
  });

  test('the stored permissions\' converter leaves out a name it does not know',
      () {
    expect(
      const FormPermissionsConverter()
          .fromSql(jsonEncode(['ADD_SUBMISSIONS', 'APPROVE_EVERYTHING', null])),
      [FormPermission.ADD_SUBMISSIONS],
    );
    expect(const FormPermissionsConverter().fromSql('{}'), isEmpty);
  });

  test('the serializer leaves out a permission name it does not know', () {
    expect(
      CustomSerializer().fromJson<List<FormPermission>>(
          ['EDIT_SUBMISSIONS', 'APPROVE_EVERYTHING']),
      [FormPermission.EDIT_SUBMISSIONS],
    );
  });
}
