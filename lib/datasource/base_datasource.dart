import 'package:collection/collection.dart';
import 'package:datarunmobile/core/exception/http_errors.dart';
import 'package:datarunmobile/core/http/http_client.dart';
import 'package:datarunmobile/core/logging/new_app_logging.dart';
import 'package:datarunmobile/core/sync/model/sync_config.dart';
import 'package:datarunmobile/core/sync/model/sync_progress_event.dart';
import 'package:datarunmobile/core/sync/sync_logger.dart';
import 'package:datarunmobile/core/sync/sync_slices.dart';
import 'package:datarunmobile/database/app_database.dart';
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
  Future<List<Insertable<D>>> syncWithRemote({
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
    // The rows the answer listed, objects or not.
    var answeredRows = 0;
    List<Map<String, dynamic>> rawJson = [];
    // 1) Fetch
    try {
      // Fetch the answer's list; an item that is no object is skipped.
      final items = await getOnlineRaw(options: options);
      answeredRows = items.length;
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

    logger(message: 'identifiers');

    // 2) Read each row, and collect the server’s “live” IDs, in slices, the
    // screen let draw between them; one progress event once all are read.
    // A row the reader skips is reported, and its stored copy kept: its id
    // counts as live, so nothing disables it, and its children stay as
    // stored. It fails nothing: the rest of the answer is stored and the
    // resource succeeds.
    final mapped = <Insertable<D>>[];
    final liveIds = <String>[];
    final skippedIds = <String>{};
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
          skippedIds.add(id);
        }
      }
    }
    logger(percentage: 40, message: '${liveIds.length} mapped');

    // An answer that listed rows none of which could be read is a broken
    // answer (a key renamed, a lazy proxy, a reader's bug), not a list to
    // store: like a failed fetch, it changes nothing stored (no row, no
    // child, nothing disabled), and the resource fails, so it is retried and
    // shows.
    final unreadable = answeredRows > 0 && mapped.isEmpty;
    if (unreadable) {
      syncErrors.add(SyncError(
          type: SyncStage.mapping,
          message: 'None of the answer\'s $answeredRows rows could be read'));
    }

    logger(message: 'reading the children');

    // 3) Read the children: what replaces them exists only once they are
    // read, so a step that failed replaces none. A skipped row's children
    // stay as stored.
    ChildReplace<Object?>? children;
    if (!fetchFailed &&
        !unreadable &&
        (rawJson.isNotEmpty || readChildrenWhenAnswerEmpty)) {
      try {
        children = await readChildren(rawJson, readLog);
        // Children that were there, none of which could be read: the same
        // broken answer, one level down; the step fails, replacing none.
        if (children != null && children.children.noneRead) {
          throw FormatException('None of the '
              '${children.children.skippedChildren} child rows could be read');
        }
        children?.children
            .keepChildrenOfSkipped(skippedIds, withoutId: skippedWithoutId);
        logger(
            percentage: 60,
            message: '${children?.children.rows.length ?? 0} children');
      } on RevokeTokenException {
        rethrow;
      } catch (e) {
        logError('Reading the children failed: `$resourcePath`', source: e);
        syncErrors.add(SyncError(
            type: SyncStage.fetchExtra,
            message: 'Reading the children failed: $e'));
        logger(
          syncProgressState: SyncProgressState.PARTIAL_ERROR,
          message: 'Reading the children failed: $e',
          completed: false,
        );
        children = null;
      }
    }

    // Transaction (upserts + disable), the rows handed to the database in
    // batches of [syncSliceSize], one transaction still.
    try {
      await db.transaction(() async {
        if (unreadable) return;
        if (mapped.isNotEmpty) {
          logger(message: 'persisting $resourceName');
          for (final slice in mapped.slices(syncSliceSize)) {
            await db.batch((b) => b.insertAllOnConflictUpdate(table, slice));
          }
        }

        if (children != null) {
          logger(message: 'replacing the children');
          await children.run();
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

    final finalState = fetchFailed || databaseWriteFailed || unreadable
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

  /// Step 2: the answer's child rows (a set's options, a team's managed
  /// teams, an assignment's grants, a form's versions), read through their
  /// reader from [raw] or from a route of their own, and how they replace
  /// the stored ones ([replaceChildren]); none for a datasource without
  /// children. The replace runs in the run's transaction; a read that
  /// throws fails the step, and nothing replaces the stored children.
  @protected
  Future<ChildReplace<Object?>?> readChildren(
          List<Map<String, dynamic>> raw, ReadLog log) async =>
      null;

  /// Whether the children are read when the answer's list is empty.
  @protected
  bool get readChildrenWhenAnswerEmpty => false;

  /// Replaces the rows of the child [table] with [children]' rows, inside
  /// the caller's transaction, but for the stored children of the parents
  /// [children] keeps ([parent] names a child's parent), and the answer's
  /// children of a skipped parent: the delete, then the rows in batches of
  /// [syncSliceSize].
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
    for (final slice in children.written.slices(syncSliceSize)) {
      await db.batch((batch) => batch.insertAllOnConflictUpdate(table, slice));
    }
  }

  /// Reads one row of the answer through [row], or throws (a [SkippedRow],
  /// or any error) for a row it cannot read: the row is then skipped and
  /// its stored copy kept. A data class writes its null values as nothing
  /// (drift); a companion writes what it holds, so an optional value the
  /// server cleared is cleared ([RowReader.column]).
  @protected
  Insertable<D> readRow(RowReader row);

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
}

/// The replace of one child table by the child rows one answer gave
/// ([BaseDataSource.readChildren]). It exists only once they are read, so
/// no replace runs on children that were not read.
class ChildReplace<R> {
  ChildReplace(this.children, this._replace);

  /// The child rows read, and the parents whose stored children stay.
  final ChildRows<R> children;

  final Future<void> Function(ChildRows<R> children) _replace;

  /// Replaces the stored children, in the caller's transaction.
  Future<void> run() => _replace(children);
}
