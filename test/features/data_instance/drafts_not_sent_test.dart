import 'package:datarunmobile/core/auth/session_operation_tracker.dart';
import 'package:datarunmobile/core/http/http_client.dart';
import 'package:datarunmobile/database/app_database.dart';
import 'package:datarunmobile/database/shared/form_template_model.dart';
import 'package:datarunmobile/database/shared/submission_status.dart';
import 'package:datarunmobile/di/injection.dart';
import 'package:datarunmobile/features/data_instance/application/submission_table_service.dart';
import 'package:datarunmobile/features/data_instance/application/submission_upload_result.dart';
import 'package:datarunmobile/features/data_instance/application/submission_upload_service.dart';
import 'package:datarunmobile/features/data_instance/application/table_controller.provider.dart';
import 'package:datarunmobile/features/data_instance/presentation/table_screen.dart';
import 'package:datarunmobile/features/form/application/form_provider.dart';
import 'package:datarunmobile/generated/l10n.dart';
import 'package:dio/dio.dart';
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../support/records_harness.dart';
import '../../support/summary_forms.dart';

/// D8: drafts are never sent (only the app checks a record, and a record
/// with errors cannot be made final), so a send of a selection that holds
/// drafts tells the person how many were not sent and why.
///
/// Every form, village and value here is invented.
void main() {
  late AppDatabase db;
  late _Server server;

  setUp(() async {
    await appLocator.reset();
    SharedPreferences.setMockInitialValues({});
    db = AppDatabase(executor: NativeDatabase.memory(), userId: 'test-user');
    await registerRecordsServices(db);
    server = _Server();
    appLocator
      ..unregister<SubmissionTableService>()
      ..registerSingleton<SubmissionTableService>(SubmissionTableService(
        database: db,
        uploadService: SubmissionUploadService(
          database: db,
          apiClient: server,
          operationTracker: SessionOperationTracker(),
        ),
      ));
  });

  tearDown(() async {
    await db.close();
    await appLocator.reset();
  });

  Future<FormTemplateModel> storeRecords(
      Map<String, InstanceSyncStatus> states) async {
    final form = await storeHouseholdForm(db);
    await storeTestAssignment(db, assignment: 'a-north', orgUnit: 'ou-north');
    for (final MapEntry(key: id, value: state) in states.entries) {
      await storeTestRecord(db,
          id: id,
          formId: householdForm,
          assignment: 'a-north',
          state: state,
          data: householdRecord(households: [household(population: 3)]));
    }
    return form;
  }

  group('a send of the selected records', () {
    late ProviderContainer container;
    final table =
        tableControllerProvider(formId: householdForm, assignmentId: 'a-north');

    setUp(() => container = ProviderContainer());
    tearDown(() => container.dispose());

    TableController select(Iterable<String> ids) {
      container.listen(table, (_, __) {});
      final controller = container.read(table.notifier);
      ids.forEach(controller.toggleSelection);
      return controller;
    }

    test('sends the final records and counts the drafts it left', () async {
      await storeRecords({
        'draft-1': InstanceSyncStatus.draft,
        'draft-2': InstanceSyncStatus.draft,
        'final-1': InstanceSyncStatus.finalized,
      });

      final send = await select(['draft-1', 'final-1', 'draft-2'])
          .syncSelectedFinalizedItems();

      expect(send!.draftsNotSent, 2);
      expect(container.read(table), isEmpty);
      final upload = await send.upload;
      expect(upload.outcome, SubmissionUploadOutcome.complete);
      expect(server.sentUids, ['final-1']);
      expect((await db.dataInstancesDao.getById('draft-1'))!.syncState,
          InstanceSyncStatus.draft);
    });

    test('of drafts only sends nothing and counts them', () async {
      await storeRecords({
        'draft-1': InstanceSyncStatus.draft,
        'draft-2': InstanceSyncStatus.draft,
      });

      final send =
          await select(['draft-1', 'draft-2']).syncSelectedFinalizedItems();

      expect(send!.draftsNotSent, 2);
      expect(
          (await send.upload).outcome, SubmissionUploadOutcome.nothingToUpload);
      expect(server.sentUids, isEmpty);
    });

    test('with nothing to send and no draft leaves the selection as it is',
        () async {
      await storeRecords({'sent-1': InstanceSyncStatus.synced});

      final send = await select(['sent-1']).syncSelectedFinalizedItems();

      expect(send, isNull);
      expect(container.read(table), {'sent-1'});
    });
  });

  test('says how many drafts were not sent, and the step, in Arabic', () async {
    await S.load(const Locale('ar'));
    const step = 'واضغط «بيانات نهائية».';
    expect(S.current.draftsNotSent(1), 'لم تُرسل مسودة واحدة. افتحها $step');
    expect(S.current.draftsNotSent(2),
        'لم تُرسل مسودتان. افتح كلًّا منهما $step');
    expect(S.current.draftsNotSent(3), 'لم تُرسل 3 مسودات. افتح كلًّا منها $step');
    expect(S.current.draftsNotSent(11),
        'لم تُرسل 11 مسودةً. افتح كلًّا منها $step');
    expect(S.current.draftsNotSent(100),
        'لم تُرسل 100 مسودة. افتح كلًّا منها $step');

    await S.load(const Locale('en'));
    expect(S.current.draftsNotSent(1), startsWith('1 draft was not sent'));
    expect(S.current.draftsNotSent(4), startsWith('4 drafts were not sent'));
  });

  testWidgets('the records table tells the person when drafts are selected',
      (tester) async {
    final form = (await tester.runAsync(() => storeRecords({
          'draft-1': InstanceSyncStatus.draft,
          'draft-2': InstanceSyncStatus.draft,
        })))!;

    await pumpRecordsScreen(
      tester,
      TableScreen(formId: form.id, assignmentId: 'a-north'),
      locale: const Locale('ar'),
      screen: const Size(360, 640),
      overrides: [
        formTemplateProvider(formId: form.id).overrideWith((ref) async => form),
      ],
      settle: false,
    );
    Future<void> settle() async {
      for (var i = 0; i < 6; i++) {
        await tester.runAsync(
            () => Future<void>.delayed(const Duration(milliseconds: 40)));
        await tester.pump(const Duration(milliseconds: 50));
      }
    }

    await settle();
    final container =
        ProviderScope.containerOf(tester.element(find.byType(TableScreen)));
    container.read(
        tableControllerProvider(formId: form.id, assignmentId: 'a-north')
            .notifier)
      ..toggleSelection('draft-1')
      ..toggleSelection('draft-2');
    await settle();

    // Only drafts are selected: the send shows as unavailable, and a tap on
    // it says why.
    await tester.tap(find.byKey(const ValueKey('records-send')));
    await settle();

    expect(find.text(S.current.draftsNotSent(2)), findsOneWidget);
    expect(server.sentUids, isEmpty);
    expect(tester.takeException(), isNull);

    await unmountRecordsScreen(tester);
  });
}

class _Server extends HttpClient<dynamic> {
  final sentUids = <String>[];

  @override
  Future<Response<dynamic>> request({
    required String resourceName,
    String? path,
    required String method,
    Object? data,
    Map<String, dynamic>? headers,
  }) async {
    final uids = [
      for (final item in (data as List).cast<Map<String, dynamic>>())
        item['uid'] as String,
    ];
    sentUids.addAll(uids);
    return Response<dynamic>(
      data: {'created': uids, 'updated': <String>[], 'failed': {}},
      requestOptions: RequestOptions(path: resourceName),
    );
  }
}
