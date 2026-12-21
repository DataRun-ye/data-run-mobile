import 'dart:async';
import 'dart:typed_data';

import 'package:datarunmobile/core/auth/session_operation_tracker.dart';
import 'package:datarunmobile/core/http/default_http_adapter.dart';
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

/// The sync's cancel, the sync screen's or the session's end, stops the
/// request in flight at once: a logout, a practice day's end or a revoked
/// session never waits for a download, and the next login never waits for
/// the old session's. Requests go through the app's HTTP client
/// ([DefaultHttpAdapter]) to a server that never answers.
void main() {
  const session = UserSession(
    id: 'user-1',
    username: 'field-user',
    userTeamsUIDs: [],
  );

  late _Silent server;
  late SessionOperationTracker tracker;
  late SyncManager sync;
  late List<String> asked;
  late SyncMetadataRepository metadata;

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    server = _Silent();
    final client = DefaultHttpAdapter(
        Dio(BaseOptions(baseUrl: 'https://server.invalid'))
          ..httpClientAdapter = server);
    tracker = SessionOperationTracker();
    asked = [];
    sync = SyncManager(
      operationTracker: tracker,
      settings: _NoSettings(),
      metadata: metadata =
          SyncMetadataRepository.forSession(prefs, () => session),
      resources: [
        _Fetching('projects', client, asked),
        _Fetching('activities', client, asked),
      ],
    );
  });

  tearDown(() => sync.onDispose());

  Future<void> untilAsked() async {
    for (var turn = 0; turn < 100 && server.requests == 0; turn++) {
      await Future<void>.delayed(Duration.zero);
    }
    expect(server.requests, 1);
  }

  test(
      'a session that ends cancels the sync\'s request in flight: the session '
      'is idle at once, not when the server answers', () async {
    final run = sync.syncAll();
    await untilAsked();

    // What a logout, a practice day's end or a revoked session does.
    await tracker.stopAndWaitForIdle().timeout(const Duration(seconds: 2));
    await run;

    expect(server.cancelled, 1);
    expect(asked, ['projects'], reason: 'nothing after it');
  });

  test('the sync screen\'s cancel cancels the request in flight', () async {
    final run = sync.syncAll();
    await untilAsked();

    sync.cancel();
    await run.timeout(const Duration(seconds: 2));

    expect(server.cancelled, 1);
    expect(asked, ['projects']);
    expect(sync.globalState.overallState, isNot(SyncProgressState.SUCCEEDED));
  });

  test(
      'a run the person stops (the sync screen\'s «إيقاف») ends as stopped, '
      'which the drawer tells apart; one a session\'s end cuts, as '
      'cancelled', () async {
    var run = sync.syncAll();
    await untilAsked();
    sync.cancel();
    await run.timeout(const Duration(seconds: 2));
    expect(metadata.lastRunOutcome?.name, 'stopped');
    expect(metadata.lastRunCompleted, isFalse);

    run = sync.syncAll();
    for (var turn = 0; turn < 100 && server.requests < 2; turn++) {
      await Future<void>.delayed(Duration.zero);
    }
    await tracker.stopAndWaitForIdle().timeout(const Duration(seconds: 2));
    await run;
    expect(metadata.lastRunOutcome?.name, 'cancelled');
  });

  test('a request outside the sync is not the sync\'s to cancel', () async {
    final run = sync.syncAll();
    await untilAsked();
    sync.cancel();
    await run.timeout(const Duration(seconds: 2));

    // The next run asks again, with a request of its own.
    final next = sync.syncAll();
    for (var turn = 0; turn < 100 && server.requests < 2; turn++) {
      await Future<void>.delayed(Duration.zero);
    }
    expect(server.requests, 2);
    expect(server.cancelled, 1, reason: 'the new request is not cancelled');
    sync.cancel();
    await next.timeout(const Duration(seconds: 2));
  });
}

/// A resource that asks the server through the app's HTTP client.
class _Fetching extends AbstractDatasource<dynamic> {
  _Fetching(this.resourceName, this.client, this.asked);

  @override
  final String resourceName;
  final HttpClient<dynamic> client;
  final List<String> asked;

  @override
  Future<List<Insertable<dynamic>>> syncWithRemote({
    SyncConfig? options,
    ProgressCallback? progressCallback,
    bool Function()? isCancelled,
  }) async {
    asked.add(resourceName);
    await client.request(resourceName: resourceName, method: 'get');
    progressCallback?.call(SyncProgressEvent(
      resourceName: resourceName,
      syncProgressState: SyncProgressState.SUCCEEDED,
      message: 'saved',
      percentage: 100,
      completed: true,
    ));
    return const [];
  }
}

/// A server that never answers: a request ends only when cancelled.
class _Silent implements HttpClientAdapter {
  var requests = 0;
  var cancelled = 0;

  @override
  void close({bool force = false}) {}

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) {
    requests++;
    final never = Completer<ResponseBody>();
    cancelFuture?.then((_) => cancelled++);
    return never.future;
  }
}

class _NoSettings implements AppSettingsReader {
  @override
  Future<void> refresh() async {}

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}
