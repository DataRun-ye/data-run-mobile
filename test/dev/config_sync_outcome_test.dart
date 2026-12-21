import 'package:datarunmobile/app/di/injection.dart';
import 'package:datarunmobile/core/sync/model/sync_config.dart';
import 'package:datarunmobile/core/sync/model/sync_progress_event.dart';
import 'package:datarunmobile/core/exception/http_errors.dart';
import 'package:datarunmobile/database/app_database.dart';
import 'package:datarunmobile/database/shared/sync_error.dart';
import 'package:datarunmobile/datasource/base_datasource.dart';
import 'package:datarunmobile/datasource/readers/activities_reader.dart';
import 'package:datarunmobile/datasource/readers/row_reader.dart';
import 'package:dio/dio.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  late AppDatabase database;

  setUp(() async {
    await appLocator.reset();
    database = AppDatabase(
      executor: NativeDatabase.memory(),
      userId: 'sync-test',
    );
    appLocator.registerSingleton<AppDatabase>(
      database,
      dispose: (db) => db.close(),
    );
  });

  tearDown(appLocator.reset);

  test('a fetch failure remains failed after local persistence completes',
      () async {
    final events = <SyncProgressEvent>[];
    final datasource = _OutcomeDatasource(
      fetch: () => throw StateError('offline'),
    );

    await datasource.syncWithRemote(progressCallback: events.add);

    expect(events.last.syncProgressState, SyncProgressState.FAILED);
    expect(events.last.completed, isTrue);
    expect(
      events.skipWhile((event) => !event.syncProgressState.isFailed),
      isNot(contains(
        isA<SyncProgressEvent>().having(
          (event) => event.syncProgressState,
          'state',
          SyncProgressState.SUCCEEDED,
        ),
      )),
    );
    final summary = await (database.select(database.syncSummaries)
          ..where((row) => row.entity.equals('outcomes')))
        .getSingle();
    expect(summary.successCount, 0);
    expect(summary.failureCount, 1);
    expect(summary.errors?.single.type, SyncStage.fetch);
  });

  test(
      'a row the reader cannot read is skipped and recorded, and fails '
      'nothing (readers/row_reader.dart)', () async {
    final events = <SyncProgressEvent>[];
    final datasource = _OutcomeDatasource(
      fetch: () async => [
        {'uid': 'broken-activity', 'name': 'Broken'},
        {'uid': 'other-activity', 'name': 'Other'},
      ],
      failMapping: true,
    );

    await datasource.syncWithRemote(progressCallback: events.add);

    expect(events.last.syncProgressState, SyncProgressState.SUCCEEDED);
    expect(events.last.completed, isTrue);
    final summary = await (database.select(database.syncSummaries)
          ..where((row) => row.entity.equals('outcomes')))
        .getSingle();
    expect(summary.successCount, 1);
    expect(summary.failureCount, 1);
    expect(summary.errors?.single.type, SyncStage.mapping);
  });

  test(
      'an answer none of whose rows can be read fails, and stores nothing '
      '(base_datasource.dart)', () async {
    final events = <SyncProgressEvent>[];
    final datasource = _OutcomeDatasource(
      fetch: () async => [
        {'uid': 'broken-activity', 'name': 'Broken'},
        'not an object',
      ],
      failMapping: true,
    );

    await datasource.syncWithRemote(progressCallback: events.add);

    expect(events.last.syncProgressState, SyncProgressState.FAILED);
    expect(events.last.completed, isTrue);
    final summary = await (database.select(database.syncSummaries)
          ..where((row) => row.entity.equals('outcomes')))
        .getSingle();
    expect(summary.successCount, 0);
    expect([for (final error in summary.errors!) error.type],
        [SyncStage.mapping, SyncStage.mapping, SyncStage.mapping]);
    expect(await database.select(database.activities).get(), isEmpty);
  });

  test('connection failures persist their outcome before stopping the queue',
      () async {
    final events = <SyncProgressEvent>[];
    final request = RequestOptions(path: '/api/v1/outcomes');
    final connectionFailure = NetworkHttpError.fromDioException(
      DioException(
        requestOptions: request,
        type: DioExceptionType.connectionError,
        error: StateError('offline'),
      ),
    );
    final datasource = _OutcomeDatasource(
      fetch: () => throw connectionFailure,
    );

    await expectLater(
      datasource.syncWithRemote(progressCallback: events.add),
      throwsA(same(connectionFailure)),
    );

    expect(events.last.syncProgressState, SyncProgressState.FAILED);
    expect(events.last.completed, isTrue);
    final summary = await (database.select(database.syncSummaries)
          ..where((row) => row.entity.equals('outcomes')))
        .getSingle();
    expect(summary.failureCount, 1);
    expect(summary.errors?.single.type, SyncStage.fetch);
  });
}

class _OutcomeDatasource extends BaseDataSource<$ActivitiesTable, Activity> {
  _OutcomeDatasource({
    required this.fetch,
    this.failMapping = false,
  });

  final Future<List<Object?>> Function() fetch;
  final bool failMapping;

  @override
  String get resourceName => 'outcomes';

  @override
  $ActivitiesTable get table => db.activities;

  @override
  Future<List<Object?>> getOnlineRaw({
    SyncConfig? options,
    Map<String, dynamic>? params,
  }) {
    return fetch();
  }

  /// With [failMapping], the reader cannot read `broken-activity`.
  @override
  ActivitiesCompanion readRow(RowReader row) {
    if (failMapping && row.id == 'broken-activity') {
      throw FormatException('invalid activity', row.json);
    }
    return ActivitiesReader.read(row);
  }
}
