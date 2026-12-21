import 'package:datarunmobile/app/di/injection.dart';
import 'package:datarunmobile/core/auth/session_operation_tracker.dart';
import 'package:datarunmobile/core/http/http_client.dart';
import 'package:datarunmobile/core/logging/new_app_logging.dart';
import 'package:datarunmobile/core/settings/app_settings.dart';
import 'package:datarunmobile/core/sync/model/sync_config.dart';
import 'package:datarunmobile/core/sync/model/sync_progress_event.dart';
import 'package:datarunmobile/core/sync/sync_logger.dart';
import 'package:datarunmobile/core/sync/sync_metadata_repository.dart';
import 'package:datarunmobile/core/sync_manager/sync_manager.dart';
import 'package:datarunmobile/core/user_session/user_session.dart';
import 'package:datarunmobile/database/app_database.dart';
import 'package:datarunmobile/datasource/abstract_datasource.dart';
import 'package:datarunmobile/datasource/readers/read_log.dart';
import 'package:datarunmobile/datasource/remote_data_sources/assignment_datasource.dart';
import 'package:datarunmobile/datasource/remote_data_sources/team_datasource.dart';
import 'package:dio/dio.dart' hide ProgressCallback;
import 'package:drift/drift.dart' show Insertable, OrderingTerm;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// The boundary every route's reader shares (`lib/datasource/readers`): a
/// row the reader cannot read is skipped, its stored copy kept and the
/// resource not failed for it; an answer without its list changes nothing;
/// what was dropped is reported once per run.
void main() {
  late AppDatabase database;
  late List<String> warnings;
  late LogWriterCallback writer;

  setUp(() async {
    await appLocator.reset();
    database = AppDatabase(
      executor: NativeDatabase.memory(),
      userId: 'read-boundary-test',
    );
    await database.customStatement('''
      INSERT INTO teams (id, code, activity, disabled)
        VALUES ('team-1', '1', 'activity-1', 0);
      INSERT INTO assignments (id, activity, team, org_unit, sync_state, disabled)
        VALUES ('assignment-1', 'activity-1', 'team-1', 'org-1', 'synced', 0);
    ''');
    appLocator.registerSingleton<AppDatabase>(database);
    warnings = [];
    writer = logger.logWriter;
    logger.logWriter =
        (message, {isError = false, required level, data, stackTrace, source}) {
      if (level == LogLevel.warning) warnings.add(message);
    };
  });

  tearDown(() async {
    logger.logWriter = writer;
    await database.close();
    await appLocator.reset();
  });

  void serve(Map<String, Object?> answers) =>
      appLocator.registerSingleton<HttpClient<dynamic>>(_Server(answers));

  Map<String, Object?> assignment(String uid, {bool withActivity = true}) => {
        'uid': uid,
        if (withActivity) 'activity': {'uid': 'activity-1'},
        'orgUnit': {'uid': 'org-1'},
        'team': {'uid': 'team-1'},
      };

  Future<List<String>> enabledAssignments() async => [
        for (final row in await (database.select(database.assignments)
              ..where((row) => row.disabled.equals(false))
              ..orderBy([(row) => OrderingTerm.asc(row.id)]))
            .get())
          row.id,
      ];

  test(
      'a row the reader cannot read keeps its stored copy, is reported, '
      'and fails nothing', () async {
    serve({
      'assignments?paged=false': {
        'assignments': [
          assignment('assignment-1', withActivity: false),
          assignment('assignment-2'),
        ],
      },
      'assignments/forms': {'assignments': []},
    });
    final events = <SyncProgressEvent>[];

    await AssignmentDatasource().syncWithRemote(progressCallback: events.add);

    expect(await enabledAssignments(), ['assignment-1', 'assignment-2'],
        reason: 'the skipped row is not disabled');
    expect(events.last.syncProgressState, SyncProgressState.SUCCEEDED);
    expect(warnings, hasLength(1));
    expect(warnings.single, contains('assignments assignment-1: skipped'));
  });

  test('a row skipped without an id disables nothing this run', () async {
    serve({
      'assignments?paged=false': {
        'assignments': [
          assignment('assignment-2'),
          {'activity': 'no uid'},
          'not an object',
        ],
      },
      'assignments/forms': {'assignments': []},
    });

    await AssignmentDatasource().syncWithRemote();

    expect(await enabledAssignments(), ['assignment-1', 'assignment-2']);
    expect(warnings.single, contains('2 row(s)'));
  });

  test('an answer without its list fails the route and changes nothing',
      () async {
    serve({
      'teams?paged=false': {'paged': false, 'totalElements': 0},
    });
    final events = <SyncProgressEvent>[];

    await TeamDatasource().syncWithRemote(progressCallback: events.add);

    expect(events.last.syncProgressState, SyncProgressState.FAILED);
    final team = await database.select(database.teams).getSingle();
    expect(team.disabled, isFalse);
  });

  test('a run reports what its readers dropped once, at its end', () async {
    SharedPreferences.setMockInitialValues({});
    const session = UserSession(
      id: 'user-1',
      username: 'field-user',
      activated: true,
      authorities: [],
      activityUIDs: [],
      userTeamsUIDs: [],
      managedTeamsUIDs: [],
      userGroupsUIDs: [],
      userFormsUIDs: [],
    );
    final logs = <ReadLog?>[];
    final sync = SyncManager(
      operationTracker: SessionOperationTracker(),
      settings: _NoSettings(),
      metadata: SyncMetadataRepository.forSession(
          await SharedPreferences.getInstance(), () => session),
      resources: [
        _Dropping('first', logs),
        _Dropping('second', logs),
      ],
    );

    await sync.syncAll();

    expect(logs, hasLength(2));
    expect(logs.first, same(logs.last), reason: 'one log for the run');
    expect(warnings, hasLength(1));
    expect(warnings.single, contains('2 row(s)'));
    await sync.onDispose();
  });

  test('the summary names at most 20 entries and counts the rest', () {
    final log = ReadLog();
    for (var i = 0; i < 25; i++) {
      log.droppedValue('teams', id: 't$i', field: 'code', what: 'a number');
    }

    expect(log.summary(), startsWith('Sync readers dropped 0 row(s) and 25'));
    expect(log.summary(), endsWith('; and 5 more'));
  });
}

/// A resource whose reader skipped one row, into the run's log.
class _Dropping extends AbstractDatasource<dynamic> {
  _Dropping(this.resourceName, this.logs);

  @override
  final String resourceName;
  final List<ReadLog?> logs;

  @override
  Future<List<Insertable<dynamic>>> syncWithRemote({
    SyncConfig? options,
    ProgressCallback? progressCallback,
    bool Function()? isCancelled,
  }) async {
    logs.add(options?.readLog);
    options?.readLog?.skippedRow(resourceName, id: 'x', reason: 'no code');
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

class _NoSettings implements AppSettingsReader {
  @override
  Future<void> refresh() async {}

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

/// Answers each request with the body whose key starts its path.
class _Server extends HttpClient<dynamic> {
  _Server(this.answers);

  final Map<String, Object?> answers;

  @override
  Future<Response<dynamic>> request({
    required String resourceName,
    String? path,
    required String method,
    Object? data,
    Map<String, dynamic>? headers,
  }) async {
    final key = answers.keys.firstWhere(resourceName.startsWith);
    return Response<dynamic>(
      data: answers[key],
      statusCode: 200,
      requestOptions: RequestOptions(path: resourceName),
    );
  }
}
