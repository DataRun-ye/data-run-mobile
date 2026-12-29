import 'dart:async';

import 'package:datarunmobile/core/logging/new_app_logging.dart';
import 'package:datarunmobile/core/auth/session_operation_tracker.dart';
import 'package:datarunmobile/core/exception/http_errors.dart';
import 'package:datarunmobile/core/http/request_cancellation.dart';
import 'package:datarunmobile/core/settings/app_settings.dart';
import 'package:datarunmobile/core/sync/model/sync_config.dart';
import 'package:datarunmobile/core/sync/model/sync_progress_event.dart';
import 'package:datarunmobile/core/sync/sync_metadata_repository.dart';
import 'package:datarunmobile/core/sync_manager/sync_resource_status.dart';
import 'package:datarunmobile/datasource/abstract_datasource.dart';
import 'package:datarunmobile/datasource/readers/read_log.dart';
import 'package:datarunmobile/core/sync_manager/sync_progress_global_state.dart';
import 'package:dio/dio.dart' show CancelToken;
import 'package:fast_immutable_collections/fast_immutable_collections.dart';
import 'package:flutter/foundation.dart';
import 'package:get_it/get_it.dart';

/// The session's sync: one per session (`registerSessionSync`), which every
/// trigger starts and every screen observes. It runs the session's
/// configuration [resources], in their order, one run at a time: a second
/// trigger during a run joins it. It records how each run ends in
/// [SyncMetadataRepository] ([SyncRunOutcome]), and each resource's result,
/// so a later run can ask only those that failed; no screen does.
///
/// It takes its resources from the one who builds it, the session's scope,
/// never from whatever scope is on top when it is built: an open form
/// pushes its own scope, which holds none.
class SyncManager extends Disposable {
  SyncManager({
    required SessionOperationTracker operationTracker,
    required AppSettingsReader settings,
    required SyncMetadataRepository metadata,
    required Iterable<AbstractDatasource<dynamic>> resources,
  })  : _operationTracker = operationTracker,
        _settings = settings,
        _metadata = metadata,
        _remoteDataSourcesMap = IMap.fromIterable(
          resources,
          keyMapper: (resource) => resource.resourceName,
          valueMapper: (resource) => resource,
        ) {
    globalState =
        SyncProgressGlobalState.initial(totalResources: totalResources);
    _operationTracker.addStoppingListener(_cancelRequests);
  }

  final IMap<String, AbstractDatasource<dynamic>> _remoteDataSourcesMap;
  final SessionOperationTracker _operationTracker;

  /// The server's settings, read first in every run ([AppSettingsReader]).
  final AppSettingsReader _settings;

  /// Where a run that completes is recorded, for the session.
  final SyncMetadataRepository _metadata;

  int get totalResources => _remoteDataSourcesMap.length;
  int get retryableResourceCount => _toRetry.length;
  int _completedResources = 0;
  int _failedResources = 0;

  /// The resources of this session's runs that did not succeed.
  final Set<String> _retryableResources = {};

  /// The resources a retry asks, in their order: those of this session's
  /// runs that did not succeed, and those the phone records to retry now
  /// ([SyncMetadataRepository.resourcesToRetry]), read each time: an
  /// earlier run's, before the app's restart too, and the forms' step,
  /// which joins them once the session's first sync completes while the
  /// form versions are stored in an older format.
  List<String> get _toRetry {
    final recorded = _metadata.resourcesToRetry;
    return [
      for (final name in _remoteDataSourcesMap.keys)
        if (_retryableResources.contains(name) || recorded.contains(name)) name,
    ];
  }

  Future<void>? _activeRun;
  bool _cancelRequested = false;

  /// The current run's requests ([RequestCancellation]): a cancel, the
  /// person's or the session's end, ends the one in flight at once.
  CancelToken? _requests;

  /// The run stops at its next step: the person cancelled it, or the
  /// session is ending (a logout, a practice day's end, a session revoked
  /// or expired), which waits for it.
  bool get _cancelled =>
      _cancelRequested || _disposing || _operationTracker.isStopping;

  /// The session's end: its runs are cancelled, not stopped by the person.
  bool _disposing = false;
  bool _disposed = false;
  bool _hasRun = false;
  final Map<String, SyncResourceStatus> _resourceStates = {};

  /// Whether a run is on now.
  bool get isRunning => _activeRun != null;

  final ValueNotifier<bool> _running = ValueNotifier(false);

  /// Whether a run is on, for the screens that show it as it changes (the
  /// home's line, the drawer).
  ValueListenable<bool> get running => _running;

  /// Whether a run started in this session: [globalState] is its state.
  bool get hasRun => _hasRun;

  /// How the session's last run ended, as it recorded it at its end
  /// ([SyncMetadataRepository.lastRunOutcome]): [SyncRunOutcome.started]
  /// while one is on.
  SyncRunOutcome? get lastRunOutcome => _metadata.lastRunOutcome;

  /// Each resource's latest status in the current run, or the last, every
  /// resource of a run from its start (waiting its turn: ENQUEUED; its
  /// turn: RUNNING); a retry keeps those of the resources it does not run.
  Map<String, SyncResourceStatus> get resourceStates =>
      Map.unmodifiable(_resourceStates);

  /// A stream controller for progress events.
  final StreamController<SyncProgressEvent> _progressController =
      StreamController.broadcast();

  /// Expose the progress stream so the UI can subscribe.
  Stream<SyncProgressEvent> get progressStream => _progressController.stream;

  final StreamController<void> _configurationChanged =
      StreamController.broadcast();

  /// One event at the end of each run that stored anything (a resource
  /// that succeeded, or partly): the screens that read the configuration
  /// read it again, once they show.
  Stream<void> get configurationChanged => _configurationChanged.stream;

  /// Whether the current run stored anything yet.
  bool _stored = false;

  /// What the readers dropped in the current run, or the last.
  ReadLog? _readLog;

  /// The state of the current run, or the last.
  late SyncProgressGlobalState globalState;

  /// Sync a specific entity type T with granular progress.
  Future<void> _syncEntity(
    String resourceName, {
    required int resourceIndex,
    required int runTotalResources,
  }) async {
    final remoteSource = _remoteDataSourcesMap.get(resourceName);
    globalState = globalState.addSyncStatus(currentMessage: resourceName);
    final basePercent = (resourceIndex / runTotalResources) * 100;
    var finalized = false;

    void recordProgress(SyncProgressEvent event) {
      if (event.completed && !finalized) {
        finalized = true;
        _completedResources++;
        if (event.syncProgressState == SyncProgressState.SUCCEEDED ||
            event.syncProgressState == SyncProgressState.PARTIAL_ERROR) {
          _stored = true;
        }
        if (!event.syncProgressState.isSuccess) {
          _failedResources++;
          _retryableResources.add(resourceName);
        } else {
          _retryableResources.remove(resourceName);
        }
      }
      final overallProgress =
          basePercent + (event.percentage / 100) * (100 / runTotalResources);

      globalState = globalState.addSyncStatus(
        syncStatus: event.syncProgressState,
        overallPercentage: overallProgress,
        currentMessage: event.resourceName,
        completedResources: _completedResources,
        failedResources: _failedResources,
        syncedItems: event.resources,
      );
      _resourceStates[event.resourceName] = SyncResourceStatus.fromEvent(event);
      _progressController.add(event);
    }

    // Its turn: it updates now, whatever it reports itself.
    recordProgress(SyncProgressEvent(
      resourceName: resourceName,
      syncProgressState: SyncProgressState.RUNNING,
      message: 'Started',
      percentage: 0,
      completed: false,
    ));
    try {
      await remoteSource?.syncWithRemote(
        options: SyncConfig(readLog: _readLog),
        progressCallback: recordProgress,
        isCancelled: () => _cancelled,
      );
      if (!finalized) {
        recordProgress(SyncProgressEvent(
          resourceName: resourceName,
          syncProgressState: SyncProgressState.SUCCEEDED,
          message: 'Completed',
          percentage: 100,
          completed: true,
        ));
      }
    } catch (error) {
      if (!finalized) {
        recordProgress(SyncProgressEvent(
          resourceName: resourceName,
          syncProgressState: SyncProgressState.FAILED,
          message: 'Sync error: $error',
          percentage: 100,
          completed: true,
        ));
      }
      rethrow;
    }
  }

  /// Runs every resource; during a run, joins it.
  Future<void> syncAll() {
    if (_activeRun case final run?) return run;
    _retryableResources.clear();
    _resourceStates.clear();
    return _startRun(_remoteDataSourcesMap.keys.toList());
  }

  /// Runs the resources whose last run did not succeed, read when it is
  /// called: those of this session's runs, and those the phone records
  /// ([SyncMetadataRepository.resourcesToRetry], the forms' step included
  /// while the form versions are stored in an older format).
  Future<void> retryFailed() => _startRun(_toRetry);

  Future<void> _startRun(List<String> resources) {
    final activeRun = _activeRun;
    if (activeRun != null) return activeRun;
    // A trigger once the session ends starts nothing.
    if (resources.isEmpty || _operationTracker.isStopping) {
      return Future.value();
    }

    _cancelRequested = false;
    // Every resource of the run is named from its start, each waiting its
    // turn; a retry keeps the others as they ended.
    for (final name in resources) {
      _resourceStates[name] = SyncResourceStatus(
        name: name,
        state: SyncProgressState.ENQUEUED,
        percentage: 0,
        completed: false,
      );
    }
    final requests = _requests = CancelToken();
    late final Future<void> run;
    run = _operationTracker.track(() async {
      _stored = false;
      final readLog = _readLog = ReadLog();
      try {
        await RequestCancellation.run(
            requests, () => _syncResources(resources));
        final complete = await _metadata.recordResources(
          all: _remoteDataSourcesMap.keys,
          ran: resources,
          succeeded: {
            for (final name in resources)
              if (_resourceStates[name]?.state.isSuccess ?? false) name,
          },
        );
        await _metadata.recordRunEnd(_outcome(complete: complete));
      } finally {
        // What the readers dropped in this run, reported once.
        readLog.report();
        if (_stored && !_configurationChanged.isClosed) {
          _configurationChanged.add(null);
        }
      }
    }).whenComplete(
      () {
        if (identical(_activeRun, run)) {
          _activeRun = null;
          _requests = null;
          if (!_disposed) _running.value = false;
        }
      },
    );
    _activeRun = run;
    _running.value = true;
    return run;
  }

  /// How the run that just ended went: [complete] when every resource has
  /// synced since its last failure, a retry's included.
  SyncRunOutcome _outcome({required bool complete}) {
    if (complete) return SyncRunOutcome.complete;
    // The person's «إيقاف», unless the session ended meanwhile.
    if (_cancelRequested && !_disposing && !_operationTracker.isStopping) {
      return SyncRunOutcome.stopped;
    }
    if (_cancelled) return SyncRunOutcome.cancelled;
    return _stored ? SyncRunOutcome.partial : SyncRunOutcome.failed;
  }

  Future<void> _syncResources(List<String> resources) async {
    _hasRun = true;
    _retryableResources.removeAll(resources);
    globalState =
        SyncProgressGlobalState.initial(totalResources: resources.length);
    _completedResources = 0;
    _failedResources = 0;

    await _metadata.recordAttempt();

    // The server's settings first. They are no resource: whatever the
    // answer, an error or a 404 included, the stored settings stay and the
    // run goes on, neither failed nor shown. A cancel meanwhile stops it;
    // a revoked session ends it, and no connection leaves every resource
    // to retry, as a resource's does.
    try {
      await _settings.refresh();
    } on RevokeTokenException catch (e) {
      logError('Session expired while reading the app settings', source: e);
      return;
    } catch (e) {
      if (_cancelled) {
        _cancelRemaining(resources, reason: 'Sync cancelled');
        return;
      }
      if (!isConnectionFailure(e)) rethrow;
      logError('App settings: the server was not reached', source: e);
      _cancelRemaining(resources, reason: 'Connection unavailable');
      return;
    }
    if (_cancelled) {
      _cancelRemaining(resources, reason: 'Sync cancelled');
      return;
    }

    for (var resourceIndex = 0;
        resourceIndex < resources.length;
        resourceIndex++) {
      final remoteDataSource = resources[resourceIndex];
      try {
        await _syncEntity(
          remoteDataSource,
          resourceIndex: resourceIndex,
          runTotalResources: resources.length,
        );
      } on RevokeTokenException catch (e) {
        logError('Session expired while syncing $remoteDataSource', source: e);
        return;
      } catch (e) {
        logError('Error syncing $remoteDataSource', source: e);
        // A cancel ends the request in flight with an error: the run
        // stops below, not for want of a connection.
        if (!_cancelled && isConnectionFailure(e)) {
          _cancelRemaining(
            resources.skip(resourceIndex + 1),
            reason: 'Connection unavailable',
          );
          return;
        }
      }

      if (_cancelled) {
        _cancelRemaining(
          resources.skip(resourceIndex + 1),
          reason: 'Sync cancelled',
        );
        return;
      }
    }
  }

  void _cancelRemaining(
    Iterable<String> remaining, {
    required String reason,
  }) {
    for (final resourceName in remaining) {
      _completedResources++;
      _failedResources++;
      _retryableResources.add(resourceName);
      globalState = globalState.addSyncStatus(
        syncStatus: SyncProgressState.CANCELLED,
        overallPercentage:
            (_completedResources / globalState.totalResources) * 100,
        currentMessage: resourceName,
        completedResources: _completedResources,
        failedResources: _failedResources,
      );
      final event = SyncProgressEvent(
        resourceName: resourceName,
        syncProgressState: SyncProgressState.CANCELLED,
        message: reason,
        percentage: 100,
        completed: true,
      );
      _resourceStates[resourceName] = SyncResourceStatus.fromEvent(event);
      _progressController.add(event);
    }
  }

  /// Stops the run at once: its request in flight is cancelled, and no
  /// resource starts after it. The person asked to (the sync's «إيقاف»),
  /// so the run ends as [SyncRunOutcome.stopped]; leaving the screen does
  /// not stop it.
  void cancel() {
    _cancelRequested = true;
    _cancelRequests();
  }

  void _cancelRequests() => _requests?.cancel('The sync was cancelled');

  @override
  Future<void> onDispose() async {
    if (_disposed) return;
    _disposed = true;
    _operationTracker.removeStoppingListener(_cancelRequests);
    _disposing = true;
    _cancelRequests();
    await _activeRun;
    logDebug('dispose sync Manager');
    await _progressController.close();
    await _configurationChanged.close();
    _running.dispose();
  }
}
