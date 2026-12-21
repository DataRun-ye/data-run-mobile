import 'package:collection/collection.dart';
import 'package:datarunmobile/core/exception/http_errors.dart';
import 'package:datarunmobile/core/http/http_client.dart';
import 'package:datarunmobile/core/logging/new_app_logging.dart';
import 'package:datarunmobile/core/sync/model/sync_config.dart';
import 'package:datarunmobile/core/sync/model/sync_progress_event.dart';
import 'package:datarunmobile/core/sync/sync_logger.dart';
import 'package:datarunmobile/core/sync/sync_slices.dart';
import 'package:datarunmobile/database/app_database.dart';
import 'package:datarunmobile/database/converters/custom_serializer.dart';
import 'package:datarunmobile/database/dao/sync_summaries_dao.dart';
import 'package:datarunmobile/database/shared/sync_error.dart';
import 'package:datarunmobile/datasource/abstract_datasource.dart';
import 'package:datarunmobile/datasource/readers/read_log.dart';
import 'package:datarunmobile/datasource/readers/row_reader.dart';
import 'package:datarunmobile/di/injection.dart';
import 'package:dio/dio.dart' hide ProgressCallback;
import 'package:drift/drift.dart';
import 'package:flutter/foundation.dart';

abstract class BaseDataSource<T extends TableInfo<T, D>,
    D extends Insertable<D>> extends AbstractDatasource<D> {
  HttpClient<dynamic> get apiClient => appLocator<HttpClient<dynamic>>();

  T get table;

  AppDatabase get db {
    final instance = appLocator<AppDatabase>();
    return instance;
  }

  SyncSummariesDao get _summariesDao => db.syncSummariesDao;

  /// The master “template” method we’ll never need to override.
  ///
  /// One request per resource, so [isCancelled] is left to the sync manager,
  /// which checks it before the next resource.
  @override
  Future<List<D>> syncWithRemote({
    SyncConfig? options,
    ProgressCallback? progressCallback,
    bool Function()? isCancelled,
  }) async {
    final SyncLogger logger = SyncLogger(
        progressCallback: progressCallback, resourceName: resourceName);
    // What the reader drops is reported once: at the run's end when the run
    // keeps the log, else at this resource's end.
    final readLog = options?.readLog ?? ReadLog();
    final syncErrors = <SyncError>[];
    final skipped = <SyncError>[];
    // A row skipped without an id may be any stored row: nothing is
    // disabled this run.
    var skippedWithoutId = false;
    RevokeTokenException? sessionExpired;
    NetworkHttpError? connectivityFailure;
    var fetchFailed = false;
    var databaseWriteFailed = false;
    var extraFetchSucceeded = false;
    List<Map<String, dynamic>> rawJson = [];
    // 1) Fetch
    try {
      // Fetch the answer's list; an item that is no object is skipped.
      final items = await getOnlineRaw(options: options);
      for (final item in items) {
        if (item is Map) {
          rawJson.add(item.cast<String, dynamic>());
        } else {
          skippedWithoutId = true;
          readLog.skippedRow(resourceName,
              reason: '${describeValue(item)}, not an object');
          skipped.add(SyncError(
              type: SyncStage.mapping, message: 'An item is no object'));
        }
      }
      logger(percentage: 20, message: 'fetched ${items.length} items');
    } on RevokeTokenException catch (e) {
      sessionExpired = e;
      fetchFailed = true;
      syncErrors.add(SyncError(
        type: SyncStage.fetch,
        message: 'Session expired while fetching configuration',
      ));
      logger(
        syncProgressState: SyncProgressState.RUNNING,
        message: 'Session expired while fetching configuration',
        completed: false,
      );
      rawJson = [];
    } on NetworkHttpError catch (e) {
      fetchFailed = true;
      if (e.httpErrorCode == null) {
        connectivityFailure = e;
      }
      syncErrors.add(SyncError(
          type: SyncStage.fetch, message: 'Fetch error: ${e.message}'));
      logger(
        syncProgressState: SyncProgressState.RUNNING,
        message: 'Fetch error: ${e.message}',
        completed: false,
      );
      rawJson = []; // proceed with empty payload (or rethrow if you prefer)
    } on DioException catch (e) {
      fetchFailed = true;
      syncErrors.add(SyncError(
          type: SyncStage.fetch, message: 'Fetch error: ${e.message}'));
      logger(
        syncProgressState: SyncProgressState.RUNNING,
        message: 'Fetch error: ${e.message}',
        completed: false,
      );
      rawJson = [];
    } catch (e) {
      fetchFailed = true;
      logError('Unexpected fetch error: `$resourcePath`', source: e);
      syncErrors.add(SyncError(
          type: SyncStage.fetch, message: 'Unexpected during fetch error: $e'));
      logger(
        syncProgressState: SyncProgressState.RUNNING,
        message: 'Unexpected error during fetch: $e',
        completed: false,
      );
      rawJson = [];
    }

    logger(message: 'fetching extra');

    // 2) Extract extras
    List<CompanionInsert> extra = [];
    if (!fetchFailed && (rawJson.isNotEmpty || fetchExtraWhenPrimaryEmpty)) {
      try {
        // A hook, let subclass extract any “auxiliary” entities
        extra = await extractExtraEntities(rawJson, readLog);
        extraFetchSucceeded = true;
        logger(percentage: 40, message: extra.length.toString());
      } on RevokeTokenException {
        rethrow;
      } catch (e) {
        logError('Extract extra entities error: `$resourcePath`', source: e);
        syncErrors.add(SyncError(
            type: SyncStage.fetchExtra,
            message: 'Extract extra entities error: $e'));
        logger(
          syncProgressState: SyncProgressState.PARTIAL_ERROR,
          message: 'Extract extra entities error: $e',
          completed: false,
        );
        extra = [];
      }
    }

    logger(message: 'identifiers');

    // 3) Read each row, and collect the server’s “live” IDs, in slices, the
    // screen let draw between them; one progress event once all are read.
    // A row the reader skips is reported, and its stored copy kept: its id
    // counts as live, so nothing disables it. It fails nothing: the rest of
    // the answer is stored and the resource succeeds.
    final mapped = <D>[];
    final liveIds = <String>[];
    for (var index = 0; index < rawJson.length; index++) {
      if (index > 0 && index % syncSliceSize == 0) await yieldToScreen();
      final item = rawJson[index];
      final id = idOf(item);
      try {
        final entity = readRow(RowReader(resourceName, item, readLog));
        mapped.add(entity);
        liveIds.add(id!);
      } catch (e) {
        final reason = e is SkippedRow ? e.reason : '$e';
        readLog.skippedRow(resourceName, id: id, reason: reason);
        skipped.add(SyncError(
            type: SyncStage.mapping,
            message: 'Skipped ${id ?? 'a row without an id'}: $reason',
            extra: {'uid': id}));
        if (id == null) {
          skippedWithoutId = true;
        } else {
          liveIds.add(id);
        }
      }
    }
    logger(percentage: 60, message: '${liveIds.length} mapped');

    // Transaction (upserts + disable), the rows handed to the database in
    // batches of [syncSliceSize], one transaction still.
    try {
      await db.transaction(() async {
        if (mapped.isNotEmpty) {
          logger(message: 'persisting $resourceName');
          for (final slice in mapped.slices(syncSliceSize)) {
            await db.batch((b) => b.insertAllOnConflictUpdate(table, slice));
          }
        }

        // let subclass write any extra tables it successfully fetched
        if (extraFetchSucceeded) {
          logger(message: 'persisting extra');
          await persistExtraEntities(extra);
        }

        logger(percentage: 80, message: rawJson.length.toString());

        // Only an answer that arrived disables anything: a failed fetch
        // leaves every row as it was. An empty answer disables every row
        // only where it means "none" ([emptyAnswerMeansNone]). A row skipped
        // without an id may be any stored row: then nothing is disabled.
        final answered =
            syncErrors.where((e) => e.type == SyncStage.fetch).isEmpty;
        if (answered &&
            !skippedWithoutId &&
            (liveIds.isNotEmpty || (rawJson.isEmpty && emptyAnswerMeansNone))) {
          logger(message: 'disable stale items (${liveIds.length} live)');

          // disable anything not in liveIds only if no errors
          await disableStale(liveIds);
        }
      });
    } catch (e) {
      databaseWriteFailed = true;
      logError('Database write error: `$resourcePath`', source: e);
      syncErrors.add(SyncError(
        type: SyncStage.databaseWrite,
        message: 'Database write error: $e',
      ));
      logger(
        syncProgressState: SyncProgressState.RUNNING,
        message: 'Database write error: $e',
        completed: false,
      );
    }

    final finalState = fetchFailed || databaseWriteFailed
        ? SyncProgressState.FAILED
        : syncErrors.isEmpty
            ? SyncProgressState.SUCCEEDED
            : SyncProgressState.PARTIAL_ERROR;
    await _summariesDao.upsertSummary(SyncSummary(
      entity: resourceName,
      lastSync: DateTime.now(),
      successCount: mapped.length,
      failureCount: syncErrors.length + skipped.length,
      errors: [...syncErrors, ...skipped],
    ));
    if (options?.readLog == null) readLog.report();

    logger(
      percentage: 100,
      message: finalState.isSuccess
          ? 'Saved ${rawJson.length}'
          : 'Completed with ${syncErrors.length} error(s)',
      resources: mapped.length,
      syncProgressState: finalState,
      completed: true,
    );

    if (sessionExpired != null) {
      throw sessionExpired;
    }
    if (connectivityFailure != null) {
      throw connectivityFailure;
    }

    return mapped;
  }

  /// Step 1: fetch the answer's list ([answerList]): an answer without it
  /// fails the fetch, which changes nothing.
  @protected
  Future<List<Object?>> getOnlineRaw({
    SyncConfig? options,
    Map<String, dynamic>? params,
  }) async {
    final response = await apiClient.request(
      resourceName: resourcePath,
      method: 'get',
    );
    return answerList(response.data, resourceName);
  }

  /// Whether a successful answer with no items means the user now has none,
  /// so [disableStale] disables every stored row. Every answer must carry
  /// its list ([answerList]): one without it never reads as "none".
  @protected
  bool get emptyAnswerMeansNone => false;

  /// Step 2: subclasses can override to return extra companion objects for other tables.
  /// Hook2: subclasses override to pull out extra tables’ inserts.
  /// E.g. TeamDS would pull out its `ManagedTeam` inserts here.
  /// Now async
  @protected
  Future<List<CompanionInsert>> extractExtraEntities(
      List<Map<String, dynamic>> raw, ReadLog log) async {
    return [];
  }

  @protected
  bool get fetchExtraWhenPrimaryEmpty => false;

  @protected
  Future<void> persistExtraEntities(List<CompanionInsert> extra) async {
    if (extra.isEmpty) return;
    await replaceExtraRows(extra.first.table, extra);
  }

  /// Replaces the rows of the child [table] with [children]' rows, inside
  /// the caller's transaction, but for the stored children of the parents
  /// [children] keeps ([parent] names a child's parent): the delete, then
  /// the rows in batches of [syncSliceSize].
  @protected
  Future<void> replaceChildren<C extends Table, R extends Insertable<R>>(
    TableInfo<C, R> table,
    Expression<String> Function(C child) parent,
    ChildRows<R> children,
  ) async {
    if (!children.keepAll) {
      final keep = children.keep;
      await (db.delete(table)
            ..where((child) => keep.isEmpty
                ? const Constant(true)
                : parent(child).isNotIn(keep)))
          .go();
    }
    for (final slice in children.rows.slices(syncSliceSize)) {
      await db.batch((batch) => batch.insertAllOnConflictUpdate(table, slice));
    }
  }

  /// Replaces every row of [table] with [extra], inside the caller's
  /// transaction: the delete, then the rows in batches of [syncSliceSize].
  @protected
  Future<void> replaceExtraRows(
    TableInfo<Table, dynamic> table,
    List<CompanionInsert> extra,
  ) async {
    await db.batch((batch) => batch.deleteAll(table));
    for (final slice in extra.slices(syncSliceSize)) {
      await db.batch((batch) {
        for (final item in slice) {
          batch.insertAllOnConflictUpdate(item.table, [item.entity]);
        }
      });
    }
  }

  /// Reads one row of the answer through [row], or throws (a [SkippedRow],
  /// or any error) for a row it cannot read: the row is then skipped and
  /// its stored copy kept.
  @protected
  D readRow(RowReader row) => mapRemoteItem(row.json);

  /// Maps one JSON item to its Drift row.
  @protected
  D mapRemoteItem(Map<String, dynamic> json) {
    // default just calls your existing fromApiJson
    final withFlags = {
      ...json,
      'id': idOf(json),
      'dirty': false,
      'isToUpdate': true,
      'label': json['label'] ?? <String, dynamic>{},
      'translations': (json['translations'] as List?) ?? [],
    };
    return fromApiJson(withFlags, serializer: CustomSerializer());
  }

  /// Hook4: disable (soft‑delete) any rows not in [liveIds].
  /// disables any authoritative enabled items, if they are no longer in current sync scope
  ///
  /// Subclasses must implement this, because only they know their `disable/soft delete` column.
  @protected
  Future<void> disableStale(List<Object> liveIds) async {
    // override in entities with disabling requirements
  }

  /// The id of one item of the answer (it matches the PK column), or null
  /// when it has none: then a skipped item names no stored row.
  @protected
  String? idOf(Map<String, dynamic> json) =>
      json['uid'] is String ? json['uid'] as String : null;

  /// Builds the row from [mapRemoteItem]'s map, for a datasource whose
  /// route has no reader yet; one with a reader overrides [readRow].
  D fromApiJson(
    Map<String, dynamic> data, {
    ValueSerializer? serializer,
  }) =>
      throw UnsupportedError('$resourceName is read by its reader');
}

/// Helper for “extra” batch inserts
@protected
class CompanionInsert<T extends Table, D extends DataClass> {
  CompanionInsert(this.table, this.entity);

  final TableInfo<T, D> table;
  final Insertable<D> entity;
}
