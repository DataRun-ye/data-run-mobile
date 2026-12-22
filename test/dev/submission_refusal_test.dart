import 'package:datarunmobile/core/auth/session_operation_tracker.dart';
import 'package:datarunmobile/core/exception/failure_snapshot.dart';
import 'package:datarunmobile/core/http/http_client.dart';
import 'package:datarunmobile/core/form/element_template/field_template.entity.dart';
import 'package:datarunmobile/database/app_database.dart';
import 'package:datarunmobile/database/shared/submission_status.dart';
import 'package:datarunmobile/database/shared/value_type.dart';
import 'package:datarunmobile/features/data_instance/application/submission_table_service.dart';
import 'package:datarunmobile/features/data_instance/application/submission_upload_service.dart';
import 'package:datarunmobile/features/data_instance/presentation/submission_sync_failure_message.dart';
import 'package:datarunmobile/generated/l10n.dart';
import 'package:dio/dio.dart';
import 'package:drift/drift.dart' show Value;
import 'package:drift/native.dart';
import 'package:fast_immutable_collections/fast_immutable_collections.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

const _changeRefused = 'E4127: This record was already received. Your '
    'change was not saved. Ask your supervisor to correct it.';
const _formNotPermitted =
    'E4122: You may not submit form `form-1` for assignment `assignment-1`';
const _serverError = 'Server error: this submission was not saved. Send it '
    'again later; if it keeps failing, tell your supervisor.';

/// The same two answers from data-run-api 6.5.13, which leads each with its
/// code (`ErrorCode.java`: E4128, E4129); the form's uid is invented.
const _versionNotOnServer =
    'Form version 3 of form Fq9aXk2LmN1 is not on the server';
const _versionNotOnServer6513 =
    'E4128: Form version 3 of form Fq9aXk2LmN1 is not on the server';
const _serverError6513 = 'E4129: Server error: this submission was not '
    'saved. Send it again later; if it keeps failing, tell your system '
    'administrator.';

void main() {
  late AppDatabase db;
  late _FakeHttpClient apiClient;
  late SubmissionUploadService service;

  setUp(() async {
    db = AppDatabase(executor: NativeDatabase.memory(), userId: 'test-user');
    apiClient = _FakeHttpClient();
    service = SubmissionUploadService(
      database: db,
      apiClient: apiClient,
      operationTracker: SessionOperationTracker(),
    );
    await _insertTemplate(db);
  });

  tearDown(() => db.close());

  Future<InstanceSyncStatus> stateOf(String id) async =>
      (await db.dataInstancesDao.getById(id))!.syncState;

  test('a final refusal marks the record refused; other failures stay failed',
      () async {
    for (final id in [
      'sent0000001',
      'refused0001',
      'notallowed1',
      'error000001'
    ]) {
      await _insertSubmission(db, id, InstanceSyncStatus.finalized);
    }
    apiClient.responses.add({
      'created': ['sent0000001'],
      'updated': <String>[],
      'failed': {
        'refused0001': _changeRefused,
        'notallowed1': _formNotPermitted,
        'error000001': _serverError,
      },
    });

    await service
        .upload(['sent0000001', 'refused0001', 'notallowed1', 'error000001']);

    expect(await stateOf('sent0000001'), InstanceSyncStatus.synced);
    expect(await stateOf('refused0001'), InstanceSyncStatus.refused);
    expect(await stateOf('notallowed1'), InstanceSyncStatus.syncFailed);
    expect(await stateOf('error000001'), InstanceSyncStatus.syncFailed);
    final stored = (await db.dataInstancesDao.getById('refused0001'))!;
    expect(
      FailureSnapshot.tryDecode(stored.lastSyncMessage)?.serverFailure?.detail,
      _changeRefused,
      reason: 'the reason is kept to show it',
    );
  });

  test('a refused record is never sent again; failed ones are', () async {
    await _insertSubmission(db, 'refused0001', InstanceSyncStatus.finalized);
    await _insertSubmission(db, 'notallowed1', InstanceSyncStatus.finalized);
    apiClient.responses.add({
      'failed': {
        'refused0001': _changeRefused,
        'notallowed1': _formNotPermitted,
      },
    });
    await service.upload(['refused0001', 'notallowed1']);

    final table = SubmissionTableService(database: db, uploadService: service);
    expect(
      await table.getSyncableIds(ISet(const ['refused0001', 'notallowed1'])),
      ['notallowed1'],
    );

    apiClient.responses.add({
      'updated': ['notallowed1'],
    });
    await service.upload(['refused0001', 'notallowed1']);

    expect(apiClient.sentIds.last, ['notallowed1']);
    expect(await stateOf('refused0001'), InstanceSyncStatus.refused);
    expect(await stateOf('notallowed1'), InstanceSyncStatus.synced);
  });

  test('a refused record that is edited and finalized again is sent again',
      () async {
    await _insertSubmission(db, 'refused0001', InstanceSyncStatus.finalized);
    apiClient.responses.add({
      'failed': {
        'refused0001': 'E4118: Submission `refused0001` repeats '
            'Reference `r1` at `households.household`'
      },
    });
    await service.upload(['refused0001']);
    expect(await stateOf('refused0001'), InstanceSyncStatus.refused);

    await db.dataInstancesDao
        .updateData('refused0001', data: {'textField': 'x'});
    await db.dataInstancesDao.markFinal('refused0001');
    apiClient.responses.add({
      'created': ['refused0001'],
    });
    await service.upload(['refused0001']);

    expect(apiClient.sentIds.last, ['refused0001']);
    expect(await stateOf('refused0001'), InstanceSyncStatus.synced);
  });

  test(
      'a 6.5.13 server\'s codes for its two answers that had none (E4128, '
      'E4129) stay failed and are sent again, as their words were', () async {
    for (final id in ['version0001', 'servererr01', 'oldversion1']) {
      await _insertSubmission(db, id, InstanceSyncStatus.finalized);
    }
    apiClient.responses.add({
      'failed': {
        'version0001': _versionNotOnServer6513,
        'servererr01': _serverError6513,
        'oldversion1': _versionNotOnServer,
      },
    });

    await service.upload(['version0001', 'servererr01', 'oldversion1']);

    for (final id in ['version0001', 'servererr01', 'oldversion1']) {
      expect(await stateOf(id), InstanceSyncStatus.syncFailed, reason: id);
    }
    final table = SubmissionTableService(database: db, uploadService: service);
    expect(
      await table.getSyncableIds(
          ISet(const ['version0001', 'servererr01', 'oldversion1'])),
      unorderedEquals(['version0001', 'servererr01', 'oldversion1']),
    );
  });

  test('a whole request refused with a final code is not final', () async {
    await _insertSubmission(db, 'request0001', InstanceSyncStatus.finalized);
    apiClient.error = DioException(
      requestOptions: RequestOptions(path: 'dataSubmission/bulk'),
      response: Response<dynamic>(
        requestOptions: RequestOptions(path: 'dataSubmission/bulk'),
        statusCode: 400,
        data: {'code': 'E4127', 'message': 'refused'},
      ),
      type: DioExceptionType.badResponse,
    );

    await service.upload(['request0001']);

    expect(await stateOf('request0001'), InstanceSyncStatus.syncFailed,
        reason: 'only a refused item, never a failed request, becomes final');
  });

  group('the reason shown for a refused record', () {
    setUp(() => S.load(const Locale('ar')));

    String shown(String serverText) => submissionSyncFailureMessage(
          FailureSnapshot.fromServerResponse(serverText).encode(),
        );

    test('each final code has its own Arabic message', () {
      final messages = {
        for (final code in ['E4117', 'E4118', 'E4123', 'E4127'])
          code: shown('$code: server text'),
      };
      expect(messages.values.toSet(), hasLength(4));
      for (final message in messages.values) {
        expect(message, isNot(contains('server text')));
        expect(RegExp(r'[؀-ۿ]').hasMatch(message), isTrue, reason: message);
      }
      expect(messages['E4127'], S.current.refusedChangeNotSaved);
    });

    test('never says the record will not be sent again', () async {
      // Editing it and making it final sends it again.
      for (final locale in const [Locale('ar'), Locale('en')]) {
        await S.load(locale);
        for (final code in ['E4117', 'E4118', 'E4123', 'E4127']) {
          final message = shown('$code: server text');
          expect(message, isNot(contains('لن يُرسل')), reason: code);
          expect(message, isNot(contains('not be sent again')), reason: code);
        }
      }
    });

    test('other refusals show their own Arabic message', () {
      expect(shown(_formNotPermitted), S.current.submissionFormNotAllowed);
      expect(shown(_formNotPermitted), isNot(contains('form-1')));
    });

    test(
        'a 6.5.13 server\'s E4128 and E4129 show what their words showed '
        'from 6.5.12, never its English', () async {
      for (final locale in const [Locale('ar'), Locale('en')]) {
        await S.load(locale);
        expect(shown(_versionNotOnServer6513),
            S.current.submissionFormVersionNotOnServer);
        expect(shown(_versionNotOnServer),
            S.current.submissionFormVersionNotOnServer,
            reason: 'a 6.5.12 server sends the words alone');
        expect(shown(_serverError6513), S.current.submissionServerError);
        expect(shown(_serverError), S.current.submissionServerError,
            reason: 'a 6.5.12 server sends the words alone');
        expect(shown(_versionNotOnServer6513), isNot(contains('Fq9aXk2LmN1')));
      }
      await S.load(const Locale('ar'));
    });

    test('a record app 6.1.2 marked failed shows its code\'s message', () {
      // It is sent again; the message never says it will not be.
      expect(shown(_changeRefused), S.current.refusedChangeNotSaved);
    });
  });
}

Future<void> _insertTemplate(AppDatabase db) async {
  await db.customStatement('''
    INSERT INTO form_templates (id, name)
    VALUES ('form-1', 'Refusal test form');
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
        ),
      );
}

Future<void> _insertSubmission(
  AppDatabase db,
  String id,
  InstanceSyncStatus syncState,
) =>
    db.into(db.dataInstances).insert(
          DataInstancesCompanion.insert(
            id: id,
            formTemplate: 'form-1',
            templateVersion: 'version-1',
            syncState: syncState,
            isToUpdate: false,
            formData: const Value({'textField': 'value'}),
          ),
        );

class _FakeHttpClient extends HttpClient<dynamic> {
  final List<Map<String, dynamic>> responses = [];
  final List<List<String>> sentIds = [];
  Object? error;

  @override
  Future<Response<dynamic>> request({
    required String resourceName,
    String? path,
    required String method,
    Object? data,
    Map<String, dynamic>? headers,
  }) async {
    sentIds.add([
      for (final item in data! as List) (item as Map)['uid'] as String,
    ]);
    final requestError = error;
    if (requestError != null) throw requestError;
    return Response<dynamic>(
      data: responses.removeAt(0),
      requestOptions: RequestOptions(path: resourceName),
    );
  }
}
