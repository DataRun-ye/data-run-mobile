import 'package:datarunmobile/core/network/reactive_connectivity_service.dart';
import 'package:datarunmobile/core/settings/app_settings.dart';
import 'package:datarunmobile/core/sync/sync_metadata_repository.dart';
import 'package:injectable/injectable.dart';

/// Whether a sync is due at app start.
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

  /// Online, and either the session's first sync is not done or the
  /// server's interval ([AppSettings.syncIntervalHours], 24 hours by
  /// default) has passed since its last successful sync.
  Future<bool> shouldSync() async {
    if (!await _connectivity.isOnline) return false;
    final syncDone = _metadataRepo.isInitialSyncDone;
    if (!syncDone) return true;
    final lastSync = _metadataRepo.getLastSyncTimeMillis() ?? 0;
    final interval = _settings.current.syncInterval;
    final currentTime = DateTime.now().millisecondsSinceEpoch;
    return (currentTime - lastSync) > interval.inMilliseconds;
  }
}
