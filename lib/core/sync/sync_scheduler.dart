import 'dart:async';

import 'package:datarunmobile/core/logging/new_app_logging.dart';
import 'package:datarunmobile/core/network/reactive_connectivity_service.dart';
import 'package:datarunmobile/core/settings/app_settings.dart';
import 'package:datarunmobile/core/sync/sync_metadata_repository.dart';
import 'package:datarunmobile/core/sync_manager/sync_manager.dart';
import 'package:injectable/injectable.dart';

/// When the session's sync runs by itself: its first sync, which blocks
/// on the sync screen, and the syncs due later, which run behind the
/// screens.
@injectable
class SyncScheduler {
  SyncScheduler({
    required SyncMetadataRepository metadataRepo,
    required ConnectivityService connectivity,
    required AppSettingsStore settings,
  })  : _connectivity = connectivity,
        _metadataRepo = metadataRepo,
        _settings = settings;

  final ConnectivityService _connectivity;
  final SyncMetadataRepository _metadataRepo;
  final AppSettingsStore _settings;

  /// The least time after a run starts before the next automatic one: a
  /// run that failed, or was cut off, is not tried again before it (the
  /// owner's decision of 2026-12-21). A manual sync is always possible.
  static const retryGap = Duration(hours: 1);

  /// The wait after the last run started before the next automatic one:
  /// [retryGap] after a run that completed; after runs that did not, it
  /// doubles with each (1, 2, 4, 8 hours), at most the server's interval,
  /// so a resource that keeps failing is not asked hourly all day.
  Duration get retryWait {
    final runs = _metadataRepo.runsSinceComplete;
    final interval = _settings.current.syncInterval;
    if (_metadataRepo.lastRunCompleted || runs <= 1) {
      return retryGap < interval ? retryGap : interval;
    }
    final doubled = retryGap * (1 << (runs - 1).clamp(0, 20));
    return doubled < interval ? doubled : interval;
  }

  /// Whether the session's first sync completed.
  bool get firstSyncDone => _metadataRepo.isInitialSyncDone;

  /// Whether a due sync runs behind the screens: the server's
  /// [AppSettings.backgroundSync]; off, a due sync blocks at start.
  bool get runsBehindScreens => _settings.current.backgroundSync;

  /// Whether a sync is due behind the screens ([due]). Asks no network.
  bool get isDue => due != null;

  /// What a sync due behind the screens runs, if one is, once [retryWait]
  /// has passed since the session's last run started:
  /// - every resource ([DueSync.all]) when the server's interval
  ///   ([AppSettings.syncIntervalHours], 24 hours by default) has passed
  ///   since every resource last synced ([SyncMetadataRepository.lastSyncTime]),
  ///   or that time is in the future;
  /// - else the resources to retry ([DueSync.failed]): those whose last run
  ///   failed, and the forms' step while the form versions are stored in an
  ///   older format than this app's
  ///   ([SyncMetadataRepository.resourcesToRetry]; an app up to 6.1.3 stored
  ///   them without a scanned-code field's `scan`);
  /// - else, before the session's first sync completes, every resource.
  DueSync? get due {
    final lastAttempt = _metadataRepo.lastAttemptTime;
    final now = DateTime.now();
    // A last run "in the future" says the phone's clock moved back: no
    // wait then, or none might run until the clock catches up.
    if (lastAttempt != null &&
        !lastAttempt.isAfter(now) &&
        now.difference(lastAttempt) < retryWait) {
      return null;
    }
    if (firstSyncDone) {
      final lastSync = _metadataRepo.lastSyncTime;
      // A last success "in the future" says the phone's clock was ahead and
      // has been corrected: due now, or none might run until the clock
      // catches up. The run stamps the times again with the corrected
      // clock.
      if (lastSync == null ||
          lastSync.isAfter(now) ||
          now.difference(lastSync) > _settings.current.syncInterval) {
        return DueSync.all;
      }
    }
    if (_metadataRepo.resourcesToRetry.isNotEmpty) return DueSync.failed;
    return firstSyncDone ? null : DueSync.all;
  }

  /// Whether a sync blocks at start: online, and the session's first sync
  /// not done (whatever its last run), or a sync due ([isDue]).
  Future<bool> shouldSync() async {
    if (!await _connectivity.isOnline) return false;
    return !firstSyncDone || isDue;
  }

  /// Starts [sync] behind the screens when they run one
  /// ([runsBehindScreens]), a sync is due and the phone is online, unless
  /// it runs already; returns once that is decided, with
  /// whether it started. The run goes on by itself, and says how it went
  /// itself.
  ///
  /// A due sync can start nothing: a retry of resources [sync] does not
  /// run, or a session ending. It then reports no start, so the caller
  /// does what it does when none is due (`SyncWhenResumed` asks the
  /// server's time).
  Future<bool> startIfDue(SyncManager sync) async {
    if (!runsBehindScreens || !isDue || sync.isRunning) return false;
    if (!await _connectivity.isOnline) return false;
    final due = this.due;
    if (due == null || sync.isRunning) return false;
    final run = switch (due) {
      DueSync.all => sync.syncAll(),
      DueSync.failed => sync.retryFailed(),
    };
    if (!sync.isRunning) return false;
    unawaited(run.catchError((Object error, StackTrace stackTrace) {
      logError('The sync behind the screens stopped',
          source: error, stackTrace: stackTrace);
    }));
    return true;
  }
}

/// What a sync due behind the screens runs ([SyncScheduler.due]).
enum DueSync {
  /// Every resource.
  all,

  /// The resources to retry ([SyncMetadataRepository.resourcesToRetry]).
  failed,
}
