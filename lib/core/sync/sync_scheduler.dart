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

  /// Whether the session's first sync completed.
  bool get firstSyncDone => _metadataRepo.isInitialSyncDone;

  /// Whether a due sync runs behind the screens: the server's
  /// [AppSettings.backgroundSync]; off, a due sync blocks at start.
  bool get runsBehindScreens => _settings.current.backgroundSync;

  /// Whether a sync is due behind the screens: an hour ([retryGap]) since
  /// the session's last run started, and its first sync not done, or the
  /// server's interval ([AppSettings.syncIntervalHours], 24 hours by
  /// default) since its last successful sync, or that sync dated in the
  /// future. Asks no network.
  bool get isDue {
    final lastAttempt = _metadataRepo.lastAttemptTime;
    final now = DateTime.now();
    // A last run "in the future" says the phone's clock moved back: no
    // wait then, or none might run until the clock catches up.
    if (lastAttempt != null &&
        !lastAttempt.isAfter(now) &&
        now.difference(lastAttempt) < retryGap) {
      return false;
    }
    if (!firstSyncDone) return true;
    final lastSync = _metadataRepo.lastSyncTime;
    // A last success "in the future" says the phone's clock was ahead and
    // has been corrected: due now, or none might run until the clock
    // catches up. The run stamps both times again with the corrected clock.
    if (lastSync == null || lastSync.isAfter(now)) return true;
    return now.difference(lastSync) > _settings.current.syncInterval;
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
  Future<bool> startIfDue(SyncManager sync) async {
    if (!runsBehindScreens || !isDue || sync.isRunning) return false;
    if (!await _connectivity.isOnline) return false;
    if (!isDue || sync.isRunning) return false;
    unawaited(sync.syncAll().catchError((Object error, StackTrace stackTrace) {
      logError('The sync behind the screens stopped',
          source: error, stackTrace: stackTrace);
    }));
    return true;
  }
}
