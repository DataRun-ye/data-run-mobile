import 'package:datarunmobile/core/exception/http_errors.dart';
import 'package:datarunmobile/core/http/http_client.dart';
import 'package:datarunmobile/core/logging/new_app_logging.dart';
import 'package:datarunmobile/core/sync/model/sync_config.dart';
import 'package:datarunmobile/core/sync/model/sync_progress_event.dart';
import 'package:datarunmobile/core/sync/sync_logger.dart';
import 'package:datarunmobile/database/app_database.dart';
import 'package:datarunmobile/database/shared/sync_error.dart';
import 'package:datarunmobile/data/reference_entry_repository.dart';
import 'package:datarunmobile/datasource/abstract_datasource.dart';
import 'package:datarunmobile/datasource/readers/read_log.dart';
import 'package:datarunmobile/datasource/readers/reference_entries_reader.dart';
import 'package:dio/dio.dart' hide ProgressCallback;
import 'package:drift/drift.dart';

class ReferenceEntryDatasource extends AbstractDatasource<ReferenceEntry> {
  ReferenceEntryDatasource(
    this._database,
    this._apiClient, {
    required bool Function() anyFormOpen,
    ReferenceEntryRepository? repository,
  })  : _anyFormOpen = anyFormOpen,
        _repository = repository ?? ReferenceEntryRepository(_database);

  /// Entries per requested page; a village's list may span several.
  static const int pageSize = 500;

  /// Villages whose lists are fetched at the same time.
  static const int maxConcurrentScopes = 4;

  final AppDatabase _database;
  final HttpClient<dynamic> _apiClient;
  final ReferenceEntryRepository _repository;

  /// Whether a form is open on the phone ([anyFormOpen] in form_scope.dart).
  /// What the person picks or adds in a form is not in any saved record until
  /// they save it, so a village's list drops nothing while a form is open.
  final bool Function() _anyFormOpen;

  @override
  String get resourceName => 'referenceEntries';

  @override
  String get resourcePath => resourceName;

  @override
  Future<List<Insertable<ReferenceEntry>>> syncWithRemote({
    SyncConfig? options,
    ProgressCallback? progressCallback,
    bool Function()? isCancelled,
  }) async {
    final logger = SyncLogger(
      progressCallback: progressCallback,
      resourceName: resourceName,
    );
    var persistedCount = 0;
    // The entries the pages listed, and those read: a run whose pages listed
    // entries none of which could be read had a broken answer, and fails.
    var entriesListed = 0;
    // Once the run is cancelled (the sync screen's cancel, or the session's
    // end), no village starts, no further page is requested, and no list
    // is replaced or dropped from. A run nobody cancels drops under the
    // other guards only (10-bounded-reference-field-plan.md).
    final cancelled = isCancelled ?? () => false;
    final readLog = options?.readLog ?? ReadLog();

    try {
      final scopes = await _repository.findSyncScopes();
      logger(percentage: 5, message: 'Found ${scopes.length} scopes');
      // What each village's replace may drop: the village's entries now, so
      // an entry added on the phone while the lists sync is never dropped by
      // this sync, less those that records not yet sent use now, which are
      // kept anyway. A replace that still has something to drop reads which
      // entries unsent records use again, inside its transaction, so the usual
      // sync, where nothing is dropped, reads them once. Each village's set is
      // let go once it is replaced.
      final droppable = <String, Set<String>>{};
      if (scopes.isNotEmpty) {
        droppable.addAll(await _repository.findUidsByScope(
          {for (final scope in scopes) scope.orgUnitUid},
        ));
        final usedNow = await _repository.findUidsUsedByUnsentRecords();
        for (final uids in droppable.values) {
          uids.removeAll(usedNow);
        }
      }

      // Each village is one small request whose time is mostly fixed
      // overhead (about 0.2 s on the server plus the network round trip), so
      // villages are fetched [maxConcurrentScopes] at a time. Pages of one
      // village stay in order. The first failure stops new villages from
      // starting and fails the sync once the running ones finish.
      var nextScope = 0;
      var completedScopes = 0;
      Object? firstError;
      StackTrace? firstStackTrace;

      // A village's list replaces the phone's copy once all its pages have
      // arrived, so a village whose fetch fails keeps its copy as it was.
      Future<void> syncScope(ReferenceCatalogScope scope) async {
        final entries = <ReferenceEntry>[];
        // The stored entries an entry the reader skipped keeps.
        final keep = <String>{};
        var keepAll = false;
        var pageNumber = 0;
        while (true) {
          if (cancelled()) return;
          final page = await _fetchPage(
            assignmentUid: scope.assignmentUid,
            pageNumber: pageNumber,
            log: readLog,
          );
          _validatePage(page, requestedPage: pageNumber);
          entriesListed += page.size;
          entries.addAll(page.entries);
          keep.addAll(page.keep);
          keepAll = keepAll || page.keepAll;

          final totalPages = page.totalPages < 1 ? 1 : page.totalPages;
          final scopeProgress = (pageNumber + 1) / totalPages;
          logger(
            percentage:
                5 + ((completedScopes + scopeProgress) / scopes.length) * 90,
            message: 'Fetched page ${pageNumber + 1} of ${page.totalPages}',
            resources: persistedCount,
          );

          if (page.totalPages == 0 || pageNumber + 1 >= page.totalPages) {
            break;
          }
          pageNumber++;
        }
        if (cancelled()) return;
        await _repository.replaceScope(
          orgUnitUid: scope.orgUnitUid,
          entries: entries,
          droppable: keepAll
              ? const {}
              : (droppable.remove(scope.orgUnitUid) ?? const {})
                  .difference(keep),
          // Asked inside the transaction, just before anything is dropped. A
          // form not open by then holds only what its record saved, and the
          // person cannot pick or add a household in it until the transaction
          // ends: the picker reads and writes the database, which waits.
          mayDrop: () => !cancelled() && !_anyFormOpen(),
        );
        persistedCount += entries.length;
      }

      Future<void> worker() async {
        while (
            firstError == null && !cancelled() && nextScope < scopes.length) {
          final scope = scopes[nextScope++];
          try {
            await syncScope(scope);
            completedScopes++;
          } catch (error, stackTrace) {
            firstError ??= error;
            firstStackTrace ??= stackTrace;
          }
        }
      }

      await Future.wait([
        for (var i = 0; i < maxConcurrentScopes && i < scopes.length; i++)
          worker(),
      ]);
      final failure = firstError;
      if (failure != null) {
        Error.throwWithStackTrace(failure, firstStackTrace!);
      }
      if (entriesListed > 0 && persistedCount == 0 && !cancelled()) {
        throw FormatException(
            'None of the $entriesListed household entries could be read');
      }
      if (cancelled()) {
        logger(
          percentage: 100,
          message: 'Sync cancelled',
          resources: persistedCount,
          syncProgressState: SyncProgressState.CANCELLED,
          completed: true,
        );
        return const [];
      }

      await _recordSummary(
        successCount: persistedCount,
        errors: const [],
        successful: true,
      );
      if (options?.readLog == null) readLog.report();
      logger(
        percentage: 100,
        message: 'Saved $persistedCount references',
        resources: persistedCount,
        syncProgressState: SyncProgressState.SUCCEEDED,
        completed: true,
      );
      return const [];
    } catch (error, stackTrace) {
      logError(
        'Reference catalog sync failed',
        source: error,
        stackTrace: stackTrace,
      );
      final syncError = SyncError(
        type: _stageFor(error),
        message: error.toString(),
      );
      await _recordSummary(
        successCount: persistedCount,
        errors: [syncError],
        successful: false,
      );
      logger(
        percentage: 100,
        message: 'Reference catalog sync failed',
        resources: persistedCount,
        syncProgressState: SyncProgressState.FAILED,
        completed: true,
      );
      rethrow;
    }
  }

  Future<ReferencePage> _fetchPage({
    required String assignmentUid,
    required int pageNumber,
    required ReadLog log,
  }) async {
    final path = 'assignments/$assignmentUid/referenceEntries'
        '?page=$pageNumber&size=$pageSize';
    final response = await _apiClient.request(
      resourceName: path,
      method: 'get',
    );
    return ReferenceEntriesReader.read(response.data, log);
  }

  void _validatePage(
    ReferencePage page, {
    required int requestedPage,
  }) {
    if (!page.paged ||
        page.page != requestedPage ||
        page.totalPages < 0 ||
        (page.totalPages == 0 && page.size > 0) ||
        (page.totalPages > 0 && page.page >= page.totalPages) ||
        page.size > pageSize) {
      throw const FormatException('Reference page metadata is invalid');
    }
  }

  SyncStage _stageFor(Object error) {
    if (error is NetworkHttpError ||
        error is RevokeTokenException ||
        error is DioException) {
      return SyncStage.fetch;
    }
    if (error is FormatException || error is ReferenceEntryScopeConflict) {
      return SyncStage.mapping;
    }
    return SyncStage.databaseWrite;
  }

  Future<void> _recordSummary({
    required int successCount,
    required List<SyncError> errors,
    required bool successful,
  }) async {
    final now = DateTime.now().toUtc();
    final previous = await (_database.select(_database.syncSummaries)
          ..where((row) => row.entity.equals(resourceName)))
        .getSingleOrNull();
    await _database.syncSummariesDao.upsertSummary(
      SyncSummary(
        entity: resourceName,
        lastSync: now,
        successCount: successCount,
        failureCount: errors.length,
        errors: errors,
        lastSuccessfulSync: successful ? now : previous?.lastSuccessfulSync,
      ),
    );
  }
}
