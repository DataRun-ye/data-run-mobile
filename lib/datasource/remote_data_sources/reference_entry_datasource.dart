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
    // Once the run is cancelled (the sync screen's cancel, or the session's
    // end), no village starts, no further page is requested, and no list
    // is replaced or dropped from. A run nobody cancels drops under the
    // other guards only (10-bounded-reference-field-plan.md).
    final cancelled = isCancelled ?? () => false;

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
        var pageNumber = 0;
        while (true) {
          if (cancelled()) return;
          final page = await _fetchPage(
            assignmentUid: scope.assignmentUid,
            pageNumber: pageNumber,
          );
          _validatePage(page, requestedPage: pageNumber);
          entries.addAll(page.items.map(_mapRemoteItem));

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
          droppable: droppable.remove(scope.orgUnitUid) ?? const {},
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

  Future<_ReferencePage> _fetchPage({
    required String assignmentUid,
    required int pageNumber,
  }) async {
    final path = 'assignments/$assignmentUid/referenceEntries'
        '?page=$pageNumber&size=$pageSize';
    final response = await _apiClient.request(
      resourceName: path,
      method: 'get',
    );
    final data = response.data;
    if (data is! Map) {
      throw const FormatException('Reference page must be a JSON object');
    }
    return _ReferencePage.fromJson(Map<String, dynamic>.from(data));
  }

  ReferenceEntry _mapRemoteItem(Map<String, dynamic> json) {
    final uid = json['uid'];
    final orgUnitUid = json['orgUnitUid'];
    final name = json['name'];
    if (uid is! String ||
        orgUnitUid is! String ||
        name is! String ||
        uid.isEmpty ||
        orgUnitUid.isEmpty ||
        name.trim().isEmpty) {
      throw const FormatException('Reference entry is incomplete');
    }
    return ReferenceEntry(
      uid: uid,
      orgUnitUid: orgUnitUid,
      displayName: name,
    );
  }

  void _validatePage(
    _ReferencePage page, {
    required int requestedPage,
  }) {
    if (!page.paged ||
        page.page != requestedPage ||
        page.totalPages < 0 ||
        (page.totalPages == 0 && page.items.isNotEmpty) ||
        (page.totalPages > 0 && page.page >= page.totalPages) ||
        page.items.length > pageSize) {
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

class _ReferencePage {
  const _ReferencePage({
    required this.paged,
    required this.page,
    required this.totalPages,
    required this.items,
  });

  factory _ReferencePage.fromJson(Map<String, dynamic> json) {
    final paged = json['paged'];
    final page = json['page'];
    final totalPages = json['totalPages'];
    final rawItems = json['referenceEntries'];
    if (paged is! bool ||
        page is! int ||
        totalPages is! int ||
        rawItems is! List) {
      throw const FormatException('Reference page metadata is incomplete');
    }
    return _ReferencePage(
      paged: paged,
      page: page,
      totalPages: totalPages,
      items: rawItems.map((item) {
        if (item is! Map) {
          throw const FormatException(
            'Reference page item must be an object',
          );
        }
        return Map<String, dynamic>.from(item);
      }).toList(growable: false),
    );
  }

  final bool paged;
  final int page;
  final int totalPages;
  final List<Map<String, dynamic>> items;
}
