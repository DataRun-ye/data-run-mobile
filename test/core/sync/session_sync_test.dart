import 'package:datarunmobile/app/di/injection.dart';
import 'package:datarunmobile/core/auth/session_operation_tracker.dart';
import 'package:datarunmobile/core/settings/app_settings.dart';
import 'package:datarunmobile/core/sync/model/sync_config.dart';
import 'package:datarunmobile/core/sync/model/sync_progress_event.dart';
import 'package:datarunmobile/core/sync/sync_logger.dart';
import 'package:datarunmobile/core/sync_manager/sync_manager.dart';
import 'package:datarunmobile/datasource/abstract_datasource.dart';
import 'package:datarunmobile/di/init_active_session_scope.dart';
import 'package:datarunmobile/features/form_submission/application/form_scope.dart';
import 'package:drift/drift.dart' show Insertable;
import 'package:flutter_test/flutter_test.dart';

/// The session's sync: who builds it, what it syncs, and when it stops.
/// Every resource is a stand-in.
void main() {
  late List<String> synced;

  setUp(() async {
    await appLocator.reset();
    appLocator
      ..enableRegisteringMultipleInstancesOfOneType()
      ..registerSingleton<AppSettingsReader>(_NoSettings());
    synced = [];
    appLocator.pushNewScope(scopeName: 'field-user');
    for (final name in ['projects', 'assignments', 'referenceEntries']) {
      appLocator.registerFactory<AbstractDatasource<dynamic>>(
          () => _Resource(name, synced));
    }
    registerSessionSync(appLocator,
        operationTracker: SessionOperationTracker());
  });

  tearDown(() async {
    await closeFormScope('rec00000001');
    await appLocator.reset();
  });

  test(
      'a sync built while a form is open, its scope on top, syncs every '
      'resource of the session', () async {
    await openFormScope('rec00000001', (_) async {});

    final sync = appLocator<SyncManager>();
    await sync.syncAll();

    expect(synced, ['projects', 'assignments', 'referenceEntries']);
    expect(sync.globalState.overallState, SyncProgressState.SUCCEEDED);
  });
}

class _Resource extends AbstractDatasource<dynamic> {
  _Resource(this.resourceName, this.synced);

  @override
  final String resourceName;
  final List<String> synced;

  @override
  Future<List<Insertable<dynamic>>> syncWithRemote({
    SyncConfig? options,
    ProgressCallback? progressCallback,
    bool Function()? isCancelled,
  }) async {
    synced.add(resourceName);
    progressCallback?.call(SyncProgressEvent(
      resourceName: resourceName,
      syncProgressState: SyncProgressState.SUCCEEDED,
      message: 'saved',
      percentage: 100,
      completed: true,
    ));
    return const [];
  }
}

/// A run without the server's settings: they are not what this tests.
class _NoSettings implements AppSettingsReader {
  @override
  Future<void> refresh() async {}

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}
