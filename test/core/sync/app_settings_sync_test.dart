import 'dart:async';

import 'package:datarunmobile/core/auth/session_operation_tracker.dart';
import 'package:datarunmobile/core/exception/http_errors.dart';
import 'package:datarunmobile/core/http/http_client.dart';
import 'package:datarunmobile/core/settings/app_settings.dart';
import 'package:datarunmobile/core/sync/model/sync_config.dart';
import 'package:datarunmobile/core/sync/model/sync_progress_event.dart';
import 'package:datarunmobile/core/sync/sync_logger.dart';
import 'package:datarunmobile/core/sync/sync_metadata_repository.dart';
import 'package:datarunmobile/core/sync_manager/sync_manager.dart';
import 'package:datarunmobile/core/user_session/user_session.dart';
import 'package:datarunmobile/datasource/abstract_datasource.dart';
import 'package:dio/dio.dart' hide ProgressCallback;
import 'package:drift/drift.dart' show Insertable;
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// A sync run reads the server's settings first; whatever the answer, the
/// run goes on and the settings never make it fail, except where the run
/// stops anyway: no connection ends it as a resource's does.
void main() {
  const session = UserSession(
    id: 'user-1',
    username: 'field-user',
    activated: true,
    authorities: ['ROLE_USER'],
    activityUIDs: [],
    userTeamsUIDs: [],
    managedTeamsUIDs: [],
    userGroupsUIDs: [],
    userFormsUIDs: [],
  );

  late SharedPreferences prefs;
  late List<String> requests;
  late AppSettingsStore store;

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    prefs = await SharedPreferences.getInstance();
    store = AppSettingsStore.forSession(prefs, () => session);
    requests = [];
  });

  SyncManager managerReading(AppSettingsReader settings) => SyncManager(
        operationTracker: SessionOperationTracker(),
        metadata: _NoRecord(),
        settings: settings,
        resources: [
          for (final name in ['first', 'second']) _Resource(name, requests),
        ],
      );

  SyncManager managerAnswering(Object? Function(RequestOptions) answer) =>
      managerReading(AppSettingsReader(_Server(answer, requests), store));

  test('the settings are read first, then each resource, and kept', () async {
    final manager = managerAnswering((_) => {'syncIntervalHours': 6});
    addTearDown(manager.onDispose);

    await manager.syncAll();

    expect(requests, ['appSettings', 'first', 'second']);
    expect(store.current.syncIntervalHours, 6);
    expect(manager.globalState.overallState, SyncProgressState.SUCCEEDED);
  });

  for (final (what, answer) in [
    (
      'a 404 (servers before the route)',
      (RequestOptions options) => throw NetworkHttpError.error(
          Response(requestOptions: options, statusCode: 404, data: '')),
    ),
  ]) {
    test('$what keeps the last settings and never fails the sync', () async {
      await store.keep({'startConfirmation': false});
      final manager = managerAnswering(answer);
      addTearDown(manager.onDispose);

      await manager.syncAll();

      expect(requests, ['appSettings', 'first', 'second']);
      expect(store.current.startConfirmation, isFalse);
      expect(manager.globalState.completedResources, 2);
      expect(manager.globalState.failedResources, 0);
      expect(manager.globalState.totalResources, 2,
          reason: 'the settings are no resource of the sync screen');
      expect(manager.globalState.overallState, SyncProgressState.SUCCEEDED);
    });
  }

  for (final type in [
    DioExceptionType.connectionError,
    DioExceptionType.connectionTimeout,
  ]) {
    test(
        'no connection to read the settings (${type.name}) ends the run as a '
        'resource\'s does: the settings kept, no resource asked, each left '
        'to retry', () async {
      await store.keep({'startConfirmation': false});
      final manager = managerAnswering((options) =>
          throw NetworkHttpError.fromDioException(
              DioException(requestOptions: options, type: type)));
      addTearDown(manager.onDispose);

      await manager.syncAll();

      expect(requests, ['appSettings'],
          reason: 'each resource would wait out its own timeout');
      expect(store.current.startConfirmation, isFalse);
      expect(manager.retryableResourceCount, 2);
      expect(manager.globalState.completed, isTrue);
      expect(manager.globalState.overallState, SyncProgressState.FAILED);
    });
  }

  test(
      'a cancel while the settings are read stops the run before any '
      'resource', () async {
    final answered = Completer<Object?>();
    final manager = managerReading(
        AppSettingsReader(_Server((_) => answered.future, requests), store));
    addTearDown(manager.onDispose);

    final run = manager.syncAll();
    await Future<void>.delayed(Duration.zero);
    manager.cancel();
    answered.complete({'moveSplit': false});
    await run;

    expect(requests, ['appSettings']);
    expect(store.current.moveSplit, isFalse);
    expect(manager.retryableResourceCount, 2);
  });
}

class _Server extends HttpClient<dynamic> {
  _Server(this.answer, this.requests);

  final Object? Function(RequestOptions options) answer;
  final List<String> requests;

  @override
  Future<Response<dynamic>> request({
    required String resourceName,
    String? path,
    required String method,
    Object? data,
    Map<String, dynamic>? headers,
  }) async {
    requests.add(resourceName);
    final options = RequestOptions(path: '/api/v1/$resourceName');
    return Response(
        requestOptions: options, statusCode: 200, data: await answer(options));
  }
}

class _Resource implements AbstractDatasource<dynamic> {
  _Resource(this.resourceName, this.requests);

  @override
  final String resourceName;
  final List<String> requests;

  @override
  Future<List<Insertable<dynamic>>> syncWithRemote({
    SyncConfig? options,
    ProgressCallback? progressCallback,
    bool Function()? isCancelled,
  }) async {
    requests.add(resourceName);
    progressCallback?.call(SyncProgressEvent(
      resourceName: resourceName,
      syncProgressState: SyncProgressState.SUCCEEDED,
      message: 'done',
      percentage: 100,
      completed: true,
    ));
    return const [];
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

/// A run whose outcome is recorded nowhere: that is not what this tests.
class _NoRecord implements SyncMetadataRepository {
  @override
  Future<void> recordAttempt() async {}

  @override
  Future<void> recordRunEnd(SyncRunOutcome outcome) async {}

  @override
  Future<bool> recordResources({
    required Iterable<String> all,
    required Iterable<String> ran,
    required Set<String> succeeded,
  }) async =>
      false;

  @override
  Set<String> get resourcesToRetry => const {};

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}
