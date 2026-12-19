import 'dart:async';

import 'package:datarunmobile/core/auth/session_operation_tracker.dart';
import 'package:datarunmobile/core/form/element_template/field_template.entity.dart';
import 'package:datarunmobile/core/http/http_client.dart';
import 'package:datarunmobile/database/app_database.dart';
import 'package:datarunmobile/database/shared/submission_status.dart';
import 'package:datarunmobile/database/shared/value_type.dart';
import 'package:datarunmobile/features/data_instance/application/submission_table_service.dart';
import 'package:datarunmobile/features/data_instance/application/submission_upload_result.dart';
import 'package:datarunmobile/features/data_instance/application/submission_upload_service.dart';
import 'package:datarunmobile/features/form_submission/application/submission_edit_access.dart';
import 'package:dio/dio.dart';
import 'package:drift/drift.dart'
    show ApplyInterceptor, QueryExecutor, QueryInterceptor, Value;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';

/// What a send's result writes to a record that the person, or another send,
/// changed while the request was out.
void main() {
  late AppDatabase db;
  late _HeldHttpClient api;
  late SubmissionUploadService uploads;
  late _RecordStatementHook hook;

  setUp(() async {
    hook = _RecordStatementHook();
    db = AppDatabase(
      executor: NativeDatabase.memory().interceptWith(hook),
      userId: 'test-user',
    );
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
      expect(saved.isToUpdate, isTrue,
          reason: 'the first answer said the server holds it');
    });
  });

  group('a record saved while its send is being prepared', () {
    // A repeat row without its metadata: the prepare writes the normalised
    // data back, so it runs three statements on records (a read, then two
    // writes) before the request.
    const before = {
      'textField': 'value',
      'households': [
        {'name': 'A'},
      ],
    };
    const edited = {
      'textField': 'edited',
      'households': [
        {'name': 'A'},
      ],
    };

    for (final statement in [1, 2, 3]) {
      test(
          'keeps the edit, and the edit goes with the next send (saved after '
          'statement $statement of 3)', () async {
        await _insert(db, 'prepared001', formData: before);
        final person = Zone.current;
        Future<void>? save;
        hook.after(statement, () async {
          // The person's save runs on its own, outside the send.
          save = person.run(() =>
              db.dataInstancesDao.updateData('prepared001', data: edited));
          await _settle();
        });

        await _answerIfSent(api, uploads.upload(['prepared001']));
        expect(save, isNotNull, reason: 'the save came during the prepare');
        await save;

        final saved = await row('prepared001');
        expect(saved.syncState, InstanceSyncStatus.draft,
            reason: 'not marked sent: the server never got the edit');
        expect(saved.formData!['textField'], 'edited');

        await db.dataInstancesDao.markFinal('prepared001');
        final next = uploads.upload(['prepared001']);
        final nextRequest = await api.sent(api.requests.length);
        expect(nextRequest.values, ['edited']);
        nextRequest.answer({
          'updated': ['prepared001'],
        });
        await next;
        expect((await row('prepared001')).syncState, InstanceSyncStatus.synced);
      });
    }

    test('is neither marked nor sent once it is no longer final when marked',
        () async {
      // The mark checks the state itself. Here the save runs inside the
      // prepare, where only that check can stop it.
      await _insert(db, 'prepared002');
      hook.after(
          1,
          () => db.dataInstancesDao
              .updateData('prepared002', data: {'textField': 'edited'}));

      final result = await _answerIfSent(api, uploads.upload(['prepared002']));

      expect(api.requests, isEmpty);
      expect(result.outcome, SubmissionUploadOutcome.nothingToUpload);
      final saved = await row('prepared002');
      expect(saved.syncState, InstanceSyncStatus.draft);
      expect(saved.formData!['textField'], 'edited');
    });
  });

  group('a failed send of a record the server holds', () {
    late SubmissionTableService table;

    setUp(() async {
      table = SubmissionTableService(database: db, uploadService: uploads);
      await _grant(db, canEdit: true);
    });

    /// Sends [id], edits it with the permission and makes it final again.
    Future<void> sendThenEdit(String id) async {
      await _insert(db, id);
      final send = uploads.upload([id]);
      (await api.sent(api.requests.length)).answer({
        'created': [id],
      });
      await send;
      expect(await table.canDeleteLocalOnly([id]), isFalse);
      await db.dataInstancesDao.updateData(id, data: {'textField': 'changed'});
      await db.dataInstancesDao.markFinal(id);
    }

    Future<void> sendAgain(String id, void Function(_Request) outcome) async {
      final send = uploads.upload([id]);
      outcome(await api.sent(api.requests.length));
      await send;
    }

    Future<void> expectStillHeld(String id, InstanceSyncStatus state) async {
      final saved = await row(id);
      expect(saved.syncState, state);
      expect(saved.isToUpdate, isTrue, reason: 'the server still holds it');
      expect(await table.canDeleteLocalOnly([id]), isFalse);
      expect(await table.deleteLocalOnly([id]),
          LocalSubmissionDeletionResult.blockedByServerRetention);
      expect(await row(id), isNotNull);
      expect(await canEditSubmission(db, submissionId: id), isTrue,
          reason: 'an unsent change can still be opened, corrected and sent');
    }

    test('when the request fails, stays protected from deletion', () async {
      await sendThenEdit('held0000001');
      await sendAgain('held0000001', (request) => request.fail(_offline()));
      await expectStillHeld('held0000001', InstanceSyncStatus.syncFailed);
    });

    test('when the server refuses it, stays protected from deletion',
        () async {
      await sendThenEdit('held0000002');
      await sendAgain(
          'held0000002',
          (request) => request.answer({
                'failed': {
                  'held0000002': 'E4122: You may not submit form `form-1` '
                      'for assignment `assignment-1`',
                },
              }));
      await expectStillHeld('held0000002', InstanceSyncStatus.syncFailed);
    });

    test('when the server refuses the change for good (E4127), stays '
        'protected from deletion', () async {
      await sendThenEdit('held0000003');
      await sendAgain(
          'held0000003',
          (request) => request.answer({
                'failed': {'held0000003': _changeRefused},
              }));
      await expectStillHeld('held0000003', InstanceSyncStatus.refused);
    });

    test('when the answer leaves it out, stays protected from deletion',
        () async {
      await sendThenEdit('held0000004');
      await sendAgain('held0000004',
          (request) => request.answer({'created': <String>[]}));
      await expectStillHeld('held0000004', InstanceSyncStatus.syncFailed);
    });

    test('an E4127 refusal says the server holds it, even when the phone '
        'never learnt that', () async {
      // Its first send stored it, but the answer was lost (or the app was
      // stopped mid-send), so the phone never recorded that.
      await _insert(db, 'unknown0001');
      await db.customStatement(
          'UPDATE assignment_forms SET can_edit_submissions = 0');
      await sendAgain(
          'unknown0001',
          (request) => request.answer({
                'failed': {'unknown0001': _changeRefused},
              }));

      final saved = await row('unknown0001');
      expect(saved.syncState, InstanceSyncStatus.refused);
      expect(saved.isToUpdate, isTrue);
      expect(await table.canDeleteLocalOnly(['unknown0001']), isFalse);
      expect(await canEditSubmission(db, submissionId: 'unknown0001'), isTrue,
          reason: 'the refused copy still opens; the server decides');
    });

    test('other final refusals say nothing about this record on the server',
        () async {
      await _insert(db, 'otherform01');
      await _insert(db, 'household01');
      final send = uploads.upload(['otherform01', 'household01']);
      (await api.sent(0)).answer({
        'failed': {
          'otherform01': 'E4123: Submission `otherform01` is a record of '
              'form `form-2`',
          'household01': 'E4117: Invalid Reference value',
        },
      });
      await send;

      for (final id in ['otherform01', 'household01']) {
        final saved = await row(id);
        expect(saved.syncState, InstanceSyncStatus.refused, reason: id);
        expect(saved.isToUpdate, isFalse, reason: id);
      }
      expect(await table.canDeleteLocalOnly(['otherform01', 'household01']),
          isTrue);
    });

    test('a record never sent stays deletable when its send fails', () async {
      await _insert(db, 'never000001');
      await sendAgain('never000001', (request) => request.fail(_offline()));
      expect((await row('never000001')).isToUpdate, isFalse);
      expect(await table.canDeleteLocalOnly(['never000001']), isTrue);
    });
  });
}

const _changeRefused = 'E4127: This record was already received. Your '
    'change was not saved. Ask your supervisor to correct it.';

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

/// Waits for [send], answering its request, if it makes one, as a success
/// for every record it carries.
Future<SubmissionUploadResult> _answerIfSent(
  _HeldHttpClient api,
  Future<SubmissionUploadResult> send,
) async {
  final request = await Future.any<_Request?>([
    api.sent(api.requests.length),
    send.then((_) => null),
  ]);
  request?.answer({'created': request.uids});
  return send;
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
  Map<String, dynamic> formData = const {'textField': 'value'},
}) =>
    db.into(db.dataInstances).insert(
          DataInstancesCompanion.insert(
            id: id,
            formTemplate: 'form-1',
            templateVersion: 'version-1',
            assignment: const Value('assignment-1'),
            syncState: state,
            isToUpdate: serverHoldsIt,
            formData: Value(formData),
          ),
        );

/// Runs one action after a given number of statements on records, counted
/// from when it is set, and before that statement's result is returned.
class _RecordStatementHook extends QueryInterceptor {
  int _left = 0;
  Future<void> Function()? _action;

  void after(int statements, Future<void> Function() action) {
    _left = statements;
    _action = action;
  }

  Future<T> _counted<T>(String statement, Future<T> run) async {
    final result = await run;
    final action = _action;
    if (action != null && statement.contains('data_instances')) {
      if (--_left == 0) {
        _action = null;
        await action();
      }
    }
    return result;
  }

  @override
  Future<List<Map<String, Object?>>> runSelect(
          QueryExecutor executor, String statement, List<Object?> args) =>
      _counted(statement, executor.runSelect(statement, args));

  @override
  Future<int> runUpdate(
          QueryExecutor executor, String statement, List<Object?> args) =>
      _counted(statement, executor.runUpdate(statement, args));
}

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
