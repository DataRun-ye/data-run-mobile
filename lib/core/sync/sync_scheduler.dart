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

  /// Whether the session's first sync completed.
  bool get firstSyncDone => _metadataRepo.isInitialSyncDone;

  /// Whether a sync is due: the session's first is not done, or the
  /// server's interval ([AppSettings.syncIntervalHours], 24 hours by
  /// default) has passed since its last successful sync. Asks no network.
  bool get isDue {
    if (!firstSyncDone) return true;
    final lastSync = _metadataRepo.getLastSyncTimeMillis() ?? 0;
    final interval = _settings.current.syncInterval;
    final currentTime = DateTime.now().millisecondsSinceEpoch;
    return (currentTime - lastSync) > interval.inMilliseconds;
  }

  /// Online, and a sync is due ([isDue]).
  Future<bool> shouldSync() async {
    if (!await _connectivity.isOnline) return false;
    return isDue;
  }

  /// Starts [sync] behind the screens when a sync is due and the phone is
  /// online, unless it runs already; returns once that is decided, with
  /// whether it started. The run goes on by itself, and says how it went
  /// itself.
  Future<bool> startIfDue(SyncManager sync) async {
    if (!isDue || sync.isRunning) return false;
    if (!await _connectivity.isOnline) return false;
    if (!isDue || sync.isRunning) return false;
    unawaited(sync.syncAll().catchError((Object error, StackTrace stackTrace) {
      logError('The sync behind the screens stopped',
          source: error, stackTrace: stackTrace);
    }));
    return true;
  }
}
