import 'package:datarunmobile/app/di/injection.dart';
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
import 'package:datarunmobile/features/sync/presentation/sync_when_resumed.dart';
import 'package:drift/drift.dart' show Insertable;
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// When the app returns to the foreground, whatever screen shows, a sync
/// due runs behind it. Every resource is a stand-in.
void main() {
  const session = UserSession(
    id: 'user-1',
    username: 'field-user',
    activated: true,
    authorities: ['ROLE_USER'],
    activityUIDs: [],
    userTeamsUIDs: [],
    managedTeamsUIDs: [],
    userGroupsUIDs: [],
    userFormsUIDs: [],
  );

  late SharedPreferences prefs;
  late List<String> synced;
  late SyncManager sync;

  Future<void> setUpSession({required bool signedIn}) async {
    await appLocator.reset();
    SharedPreferences.setMockInitialValues({});
    prefs = await SharedPreferences.getInstance();
    final metadata = SyncMetadataRepository.forSession(prefs, () => session);
    synced = [];
    sync = SyncManager(
      operationTracker: SessionOperationTracker(),
      settings: _NoSettings(),
      metadata: metadata,
      resources: [_Resource('projects', synced)],
    );
    appLocator
      ..registerSingleton<AuthManager>(_Auth(signedIn))
      ..registerSingleton<SyncManager>(sync)
      ..registerSingleton<SyncScheduler>(SyncScheduler(
        metadataRepo: metadata,
        connectivity: _Online(),
        settings: AppSettingsStore.forSession(prefs, () => session),
      ));
  }

  tearDown(() async {
    await sync.onDispose();
    await appLocator.reset();
  });

  Future<void> lastSyncedAgo(Duration ago) => Future.wait([
        prefs.setBool('${SyncMetadataRepository.SYNC_DONE}:field-user', true),
        prefs.setInt('${SyncMetadataRepository.LAST_SYNC_TIME}:field-user',
            DateTime.now().subtract(ago).millisecondsSinceEpoch),
      ]);

  Future<void> leaveAndReturn(WidgetTester tester) async {
    await tester.pumpWidget(
        const SyncWhenResumed(child: SizedBox(key: ValueKey('screen'))));
    // The app goes to the background and comes back, as Android reports it.
    for (final state in const [
      AppLifecycleState.inactive,
      AppLifecycleState.hidden,
      AppLifecycleState.paused,
      AppLifecycleState.hidden,
      AppLifecycleState.inactive,
      AppLifecycleState.resumed,
    ]) {
      tester.binding.handleAppLifecycleStateChanged(state);
      await tester.pump();
    }
    await tester.runAsync(() async {
      for (var turn = 0; turn < 20; turn++) {
        await Future<void>.delayed(Duration.zero);
      }
    });
    await tester.pump();
  }

  testWidgets('the app back in the foreground, a sync due: one run behind it',
      (tester) async {
    await tester.runAsync(() => setUpSession(signedIn: true));
    await tester.runAsync(() => lastSyncedAgo(const Duration(hours: 25)));

    await leaveAndReturn(tester);

    expect(synced, ['projects']);
    expect(find.byKey(const ValueKey('screen')), findsOneWidget);
  });

  testWidgets('the app back in the foreground, no sync due: none',
      (tester) async {
    await tester.runAsync(() => setUpSession(signedIn: true));
    await tester.runAsync(() => lastSyncedAgo(const Duration(hours: 2)));

    await leaveAndReturn(tester);

    expect(synced, isEmpty);
  });

  testWidgets(
      'the app back in the foreground, the server\'s backgroundSync off: '
      'none', (tester) async {
    await tester.runAsync(() => setUpSession(signedIn: true));
    await tester.runAsync(() => lastSyncedAgo(const Duration(hours: 25)));
    await tester.runAsync(() =>
        AppSettingsStore.forSession(prefs, () => session)
            .keep({'backgroundSync': false}));

    await leaveAndReturn(tester);

    expect(synced, isEmpty);
  });

  testWidgets('the app back in the foreground, signed out: none',
      (tester) async {
    await tester.runAsync(() => setUpSession(signedIn: false));
    await tester.runAsync(() => lastSyncedAgo(const Duration(hours: 25)));

    await leaveAndReturn(tester);

    expect(synced, isEmpty);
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

class _Online implements ConnectivityService {
  @override
  Future<bool> get isOnline async => true;

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _Auth extends ChangeNotifier implements AuthManager {
  _Auth(this.signedIn);

  final bool signedIn;

  @override
  bool isAuthenticated() => signedIn;

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}
