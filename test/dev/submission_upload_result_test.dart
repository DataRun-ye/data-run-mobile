import 'dart:async';

import 'package:datarunmobile/core/auth/session_operation_tracker.dart';
import 'package:datarunmobile/core/form/element_template/field_template.entity.dart';
import 'package:datarunmobile/core/http/http_client.dart';
import 'package:datarunmobile/database/app_database.dart';
import 'package:datarunmobile/database/shared/submission_status.dart';
import 'package:datarunmobile/database/shared/value_type.dart';
import 'package:datarunmobile/features/data_instance/application/submission_upload_service.dart';
import 'package:datarunmobile/features/form_submission/application/submission_edit_access.dart';
import 'package:dio/dio.dart';
import 'package:drift/drift.dart' show Value;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';

/// What a send's result writes to a record that the person, or another send,
/// changed while the request was out.
void main() {
  late AppDatabase db;
  late _HeldHttpClient api;
  late SubmissionUploadService uploads;

  setUp(() async {
    db = AppDatabase(executor: NativeDatabase.memory(), userId: 'test-user');
    api = _HeldHttpClient();
    uploads = SubmissionUploadService(
      database: db,
      apiClient: api,
      operationTracker: SessionOperationTracker(),
    );
    await _insertTemplate(db);
  });

  tearDown(() => db.close());

  Future<DataInstance> row(String id) async =>
      (await db.dataInstancesDao.getById(id))!;

  test('a second send starts only once the first one has its result',
      () async {
    await _insert(db, 'first000001');
    await _insert(db, 'second00001');

    final first = uploads.upload(['first000001']);
    final firstRequest = await api.sent(0);
    final second = uploads.upload(['second00001']);
    await _settle();

    expect(api.requests, hasLength(1), reason: 'the second send waits');
    expect((await row('second00001')).syncState, InstanceSyncStatus.finalized);

    firstRequest.answer({
      'created': ['first000001'],
    });
    final secondRequest = await api.sent(1);
    expect((await row('first000001')).syncState, InstanceSyncStatus.synced,
        reason: 'the first result is written before the second request');
    expect(secondRequest.uids, ['second00001']);

    secondRequest.answer({
      'created': ['second00001'],
    });
    await Future.wait([first, second]);
    expect((await row('second00001')).syncState, InstanceSyncStatus.synced);
  });

  group('a record saved while its send is out', () {
    test('keeps the edit, and the edit goes with the next send', () async {
      await _insert(db, 'edited00001');
      await _grant(db, canEdit: false);

      final send = uploads.upload(['edited00001']);
      final request = await api.sent(0);
      expect((await row('edited00001')).syncState, InstanceSyncStatus.uploading);
      expect(await canEditSubmission(db, submissionId: 'edited00001'), isTrue,
          reason: 'a record being sent opens for editing');
      await db.dataInstancesDao
          .updateData('edited00001', data: {'textField': 'edited'});
      request.answer({
        'created': ['edited00001'],
      });
      await send;

      expect(request.values, ['value'], reason: 'the copy before the edit');
      final saved = await row('edited00001');
      expect(saved.syncState, InstanceSyncStatus.draft,
          reason: 'not marked sent: the server never got the edit');
      expect(saved.formData!['textField'], 'edited');
      expect(saved.isToUpdate, isTrue,
          reason: 'the server holds the copy sent before the edit');
      expect(await canEditSubmission(db, submissionId: 'edited00001'), isTrue);

      await db.dataInstancesDao.markFinal('edited00001');
      final next = uploads.upload(['edited00001']);
      final nextRequest = await api.sent(1);
      expect(nextRequest.values, ['edited']);
      nextRequest.answer({
        'updated': ['edited00001'],
      });
      await next;
      expect((await row('edited00001')).syncState, InstanceSyncStatus.synced);
    });

    test('keeps its state when its send fails', () async {
      await _insert(db, 'edited00002');

      final send = uploads.upload(['edited00002']);
      final request = await api.sent(0);
      await db.dataInstancesDao
          .updateData('edited00002', data: {'textField': 'edited'});
      request.fail(_offline());
      await send;

      final saved = await row('edited00002');
      expect(saved.syncState, InstanceSyncStatus.draft);
      expect(saved.formData!['textField'], 'edited');
    });

    test('and sent again before the first answer arrives is not marked sent '
        'by that answer', () async {
      await _insert(db, 'edited00003');

      final first = uploads.upload(['edited00003']);
      final firstRequest = await api.sent(0);
      await db.dataInstancesDao
          .updateData('edited00003', data: {'textField': 'edited'});
      await db.dataInstancesDao.markFinal('edited00003');
      final second = uploads.upload(['edited00003']);

      firstRequest.answer({
        'created': ['edited00003'],
      });
      final secondRequest = await api.sent(1);
      expect(secondRequest.values, ['edited']);
      secondRequest.fail(_offline());
      await Future.wait([first, second]);

      final saved = await row('edited00003');
      expect(saved.syncState, InstanceSyncStatus.syncFailed,
          reason: 'the edit has not reached the server');
      expect(saved.formData!['textField'], 'edited');
    });
  });
}

DioException _offline() => DioException(
      requestOptions: RequestOptions(path: 'dataSubmission/bulk'),
      type: DioExceptionType.connectionError,
    );

Future<void> _grant(AppDatabase db, {required bool canEdit}) =>
    db.customStatement(
        'INSERT INTO assignment_forms (assignment, form, can_add_submissions, '
        'can_edit_submissions, can_delete_submissions) '
        "VALUES ('assignment-1', 'form-1', 1, ${canEdit ? 1 : 0}, 0)");

/// Lets every send that can move go as far as it can.
Future<void> _settle() async {
  for (var turn = 0; turn < 50; turn++) {
    await Future<void>.delayed(Duration.zero);
  }
}

Future<void> _insertTemplate(AppDatabase db) async {
  await db.customStatement('''
    INSERT INTO form_templates (id, version_uid, version_number, name)
    VALUES ('form-1', 'version-1', 1, 'Upload result test form');
  ''');
  await db.into(db.formTemplateVersions).insert(
        FormTemplateVersion(
          id: 'version-1',
          template: 'form-1',
          versionNumber: 1,
          fields: [
            FieldTemplate(id: 'text', name: 'textField', type: ValueType.Text),
          ],
          sections: const [],
          options: const [],
        ),
      );
}

Future<void> _insert(
  AppDatabase db,
  String id, {
  InstanceSyncStatus state = InstanceSyncStatus.finalized,
  bool serverHoldsIt = false,
}) =>
    db.into(db.dataInstances).insert(
          DataInstancesCompanion.insert(
            id: id,
            formTemplate: 'form-1',
            templateVersion: 'version-1',
            assignment: const Value('assignment-1'),
            syncState: state,
            isToUpdate: serverHoldsIt,
            formData: const Value({'textField': 'value'}),
          ),
        );

/// One request the phone made, held until the test answers it.
class _Request {
  _Request(this.items);

  final List<Map<String, dynamic>> items;
  final _reply = Completer<Response<dynamic>>();

  List<String> get uids => [for (final item in items) item['uid'] as String];

  List<Object?> get values => [
        for (final item in items)
          (item['formData'] as Map<String, dynamic>)['textField'],
      ];

  void answer(Map<String, dynamic> summary) => _reply.complete(
        Response<dynamic>(
          data: summary,
          requestOptions: RequestOptions(path: 'dataSubmission/bulk'),
        ),
      );

  void fail(Object error) => _reply.completeError(error);
}

class _HeldHttpClient extends HttpClient<dynamic> {
  final List<_Request> requests = [];
  final Map<int, Completer<_Request>> _arrivals = {};

  /// The request the phone makes in position [index] (from 0), once made.
  Future<_Request> sent(int index) =>
      (_arrivals[index] ??= Completer<_Request>()).future;

  @override
  Future<Response<dynamic>> request({
    required String resourceName,
    String? path,
    required String method,
    Object? data,
    Map<String, dynamic>? headers,
  }) {
    final request = _Request((data! as List).cast<Map<String, dynamic>>());
    (_arrivals[requests.length] ??= Completer<_Request>()).complete(request);
    requests.add(request);
    return request._reply.future;
  }
}
