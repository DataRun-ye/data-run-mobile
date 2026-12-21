import 'package:datarunmobile/core/auth/session_operation_tracker.dart';
import 'package:datarunmobile/core/settings/app_settings.dart';
import 'package:datarunmobile/core/sync/model/sync_config.dart';
import 'package:datarunmobile/core/sync/model/sync_progress_event.dart';
import 'package:datarunmobile/core/sync/sync_logger.dart';
import 'package:datarunmobile/core/sync/sync_metadata_repository.dart';
import 'package:datarunmobile/core/sync_manager/sync_manager.dart';
import 'package:datarunmobile/datasource/abstract_datasource.dart';
import 'package:datarunmobile/features/sync/application/sync_resources.controller.dart';
import 'package:drift/drift.dart' show Insertable;
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  test('the screen shows the latest status of each resource of the sync',
      () async {
    SharedPreferences.setMockInitialValues({});
    final sync = SyncManager(
      operationTracker: SessionOperationTracker(),
      settings: _NoSettings(),
      metadata: SyncMetadataRepository.forSession(
          await SharedPreferences.getInstance(), () => null),
      resources: [
        _Resource('projects', [
          const SyncProgressEvent(
            resourceName: 'projects',
            syncProgressState: SyncProgressState.RUNNING,
            message: 'fetching',
            percentage: 20,
          ),
          const SyncProgressEvent(
            resourceName: 'projects',
            syncProgressState: SyncProgressState.SUCCEEDED,
            message: 'saved',
            percentage: 100,
            completed: true,
            resources: 4,
          ),
        ]),
        _Resource('activities', [
          const SyncProgressEvent(
            resourceName: 'activities',
            syncProgressState: SyncProgressState.SUCCEEDED,
            message: 'saved',
            percentage: 100,
            completed: true,
            resources: 2,
          ),
        ]),
      ],
    );
    addTearDown(sync.onDispose);

    expect(SyncResourcesState.of(sync).globalState, isNull,
        reason: 'nothing before the first run');
    await sync.syncAll();
    final state = SyncResourcesState.of(sync);

    expect(state.resourceStates, hasLength(2));
    expect(
      state.resourceStates['projects']?.state,
      SyncProgressState.SUCCEEDED,
    );
    expect(state.resourceStates['projects']?.syncedResources, 4);
    expect(state.resourceStates['activities']?.syncedResources, 2);
    expect(
      () => state.resourceStates['other'] = state.resourceStates['projects']!,
      throwsUnsupportedError,
    );
  });
}

class _Resource extends AbstractDatasource<dynamic> {
  _Resource(this.resourceName, this.events);

  @override
  final String resourceName;
  final List<SyncProgressEvent> events;

  @override
  Future<List<Insertable<dynamic>>> syncWithRemote({
    SyncConfig? options,
    ProgressCallback? progressCallback,
    bool Function()? isCancelled,
  }) async {
    events.forEach(progressCallback ?? (_) {});
    return const [];
  }
}

class _NoSettings implements AppSettingsReader {
  @override
  Future<void> refresh() async {}

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}
