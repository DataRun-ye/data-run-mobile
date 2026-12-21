import 'dart:async';

import 'package:datarunmobile/app/stacked/app.router.dart';
import 'package:datarunmobile/core/auth/auth_manager.dart';
import 'package:datarunmobile/core/auth/session_operation_tracker.dart';
import 'package:datarunmobile/core/network/reactive_connectivity_service.dart';
import 'package:datarunmobile/core/settings/app_settings.dart';
import 'package:datarunmobile/core/sync/model/sync_config.dart';
import 'package:datarunmobile/core/sync/model/sync_progress_event.dart';
import 'package:datarunmobile/core/sync/sync_logger.dart';
import 'package:datarunmobile/core/sync/sync_metadata_repository.dart';
import 'package:datarunmobile/core/sync/sync_scheduler.dart';
import 'package:datarunmobile/core/sync_manager/sync_manager.dart';
import 'package:datarunmobile/core/user_session/user_session.dart';
import 'package:datarunmobile/datasource/abstract_datasource.dart';
import 'package:datarunmobile/features/startup/application/startup_coordinator.dart';
import 'package:drift/drift.dart' show Insertable;
import 'package:flutter/material.dart'
    show ChangeNotifier, RouteTransitionsBuilder;
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:stacked_services/stacked_services.dart';

/// Where the app opens, and whether a sync runs behind it: the session's
/// first sync blocks, on the sync screen, as before; a sync due later runs
/// behind the home, which shows at once. Every resource is a stand-in.
void main() {
  const session = UserSession(
    id: 'user-1',
    username: 'field-user',
    userTeamsUIDs: [],
  );

  late SharedPreferences prefs;
  late SyncMetadataRepository metadata;
  late _Navigation navigation;
  late List<String> synced;
  late SyncManager sync;

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    prefs = await SharedPreferences.getInstance();
    metadata = SyncMetadataRepository.forSession(prefs, () => session);
    navigation = _Navigation();
    synced = [];
    sync = SyncManager(
      operationTracker: SessionOperationTracker(),
      settings: _NoSettings(),
      metadata: metadata,
      resources: [_Resource('projects', synced)],
    );
  });

  tearDown(() => sync.onDispose());

  Future<void> lastSyncedAgo(Duration ago) => Future.wait([
        prefs.setBool('${SyncMetadataRepository.SYNC_DONE}:field-user', true),
        prefs.setInt('${SyncMetadataRepository.LAST_SYNC_TIME}:field-user',
            DateTime.now().subtract(ago).millisecondsSinceEpoch),
      ]);

  Future<void> start({Future<bool>? online, bool signedIn = true}) async {
    await StartupCoordinator(
      authManager: _Auth(signedIn),
      syncScheduler: SyncScheduler(
        metadataRepo: metadata,
        connectivity: _Connectivity(online ?? Future.value(true)),
        settings: AppSettingsStore.forSession(prefs, () => session),
      ),
      navigationService: navigation,
      sessionSync: () => sync,
    ).run();
    // The run behind the home, if any, goes on after the start.
    for (var turn = 0; turn < 20; turn++) {
      await Future<void>.delayed(Duration.zero);
    }
  }

  test('the first sync not done, online: the sync screen, as before', () async {
    await start();

    expect(navigation.shown, [Routes.syncResourcesView]);
  });

  test('the first sync not done, offline: the home, and no sync', () async {
    await start(online: Future.value(false));

    expect(navigation.shown, [Routes.homeWrapperPage]);
    expect(synced, isEmpty);
  });

  test('a sync due: the home at once, and one run behind it', () async {
    await lastSyncedAgo(const Duration(hours: 25));

    await start();

    expect(navigation.shown, [Routes.homeWrapperPage]);
    expect(synced, ['projects']);
    expect(
        metadata.lastSyncTime!
            .isAfter(DateTime.now().subtract(const Duration(minutes: 1))),
        isTrue,
        reason: 'the run behind the home is recorded');
  });

  test('a sync due: the home shows without waiting for the connection check',
      () async {
    await lastSyncedAgo(const Duration(hours: 25));
    final online = Completer<bool>();

    await start(online: online.future);

    expect(navigation.shown, [Routes.homeWrapperPage]);
    expect(synced, isEmpty, reason: 'still checking the connection');
    online.complete(true);
    for (var turn = 0; turn < 20; turn++) {
      await Future<void>.delayed(Duration.zero);
    }
    expect(synced, ['projects']);
  });

  test('a sync due, offline: the home, and no sync', () async {
    await lastSyncedAgo(const Duration(hours: 25));

    await start(online: Future.value(false));

    expect(navigation.shown, [Routes.homeWrapperPage]);
    expect(synced, isEmpty);
  });

  test('no sync due: the home, and no sync', () async {
    await lastSyncedAgo(const Duration(hours: 2));

    await start();

    expect(navigation.shown, [Routes.homeWrapperPage]);
    expect(synced, isEmpty);
  });

  test(
      'the server\'s backgroundSync off: a sync due opens the sync screen, as '
      'before, and none runs behind it', () async {
    await lastSyncedAgo(const Duration(hours: 25));
    await AppSettingsStore.forSession(prefs, () => session)
        .keep({'backgroundSync': false});

    await start();

    expect(navigation.shown, [Routes.syncResourcesView]);
    expect(synced, isEmpty, reason: 'the sync screen runs it');
  });

  test('the server\'s backgroundSync off, no sync due: the home', () async {
    await lastSyncedAgo(const Duration(hours: 2));
    await AppSettingsStore.forSession(prefs, () => session)
        .keep({'backgroundSync': false});

    await start();

    expect(navigation.shown, [Routes.homeWrapperPage]);
    expect(synced, isEmpty);
  });

  test('signed out: the login', () async {
    await start(signedIn: false);

    expect(navigation.shown, [Routes.loginView]);
    expect(synced, isEmpty);
  });

  test(
      'Google Play is asked for an update first, before the session opens: '
      'a session that never opens still gets it', () async {
    final steps = <String>[];
    unawaited(StartupCoordinator(
      authManager: _Auth(true, opening: () {
        steps.add('session');
        return Completer<void>().future;
      }),
      syncScheduler: SyncScheduler(
        metadataRepo: metadata,
        connectivity: _Connectivity(Future.value(true)),
        settings: AppSettingsStore.forSession(prefs, () => session),
      ),
      navigationService: navigation,
      sessionSync: () => sync,
      checkForUpdate: () => steps.add('update check'),
    ).run());
    await Future<void>.delayed(Duration.zero);

    expect(steps, ['update check', 'session']);
    expect(navigation.shown, isEmpty, reason: 'the session is still opening');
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

class _NoSettings implements AppSettingsReader {
  @override
  Future<void> refresh() async {}

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _Connectivity implements ConnectivityService {
  _Connectivity(this.online);

  final Future<bool> online;

  @override
  Future<bool> get isOnline => online;

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _Auth extends ChangeNotifier implements AuthManager {
  _Auth(this.signedIn, {this.opening});

  final bool signedIn;

  /// Opening the stored session, when it does more than succeed at once.
  final Future<void> Function()? opening;

  @override
  Future<void> initialize() async => opening?.call();

  @override
  bool isAuthenticated() => signedIn;

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

/// Records the screen the app was sent to.
class _Navigation extends NavigationService {
  final List<String> shown = [];

  @override
  Future<T?>? replaceWith<T>(
    String routeName, {
    dynamic arguments,
    int? id,
    bool preventDuplicates = true,
    Map<String, String>? parameters,
    RouteTransitionsBuilder? transition,
  }) {
    shown.add(routeName);
    return null;
  }
}
