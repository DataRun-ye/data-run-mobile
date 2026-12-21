import 'dart:async';

import 'package:datarunmobile/app/di/injection.dart';
import 'package:datarunmobile/app/stacked/app.router.dart';
import 'package:datarunmobile/core/auth/session_operation_tracker.dart';
import 'package:datarunmobile/core/settings/app_settings.dart';
import 'package:datarunmobile/core/sync/model/sync_config.dart';
import 'package:datarunmobile/core/sync/model/sync_progress_event.dart';
import 'package:datarunmobile/core/sync/sync_logger.dart';
import 'package:datarunmobile/core/sync/sync_metadata_repository.dart';
import 'package:datarunmobile/core/sync_manager/sync_manager.dart';
import 'package:datarunmobile/core/user_session/user_session.dart';
import 'package:datarunmobile/datasource/abstract_datasource.dart';
import 'package:datarunmobile/di/init_active_session_scope.dart';
import 'package:datarunmobile/features/form_submission/application/form_scope.dart';
import 'package:datarunmobile/features/sync/presentation/sync_resources_view.dart';
import 'package:datarunmobile/generated/l10n.dart';
import 'package:drift/drift.dart' show Insertable;
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:stacked_services/stacked_services.dart';

/// The session's one sync: who builds it, what it syncs, who records it,
/// and the sync screen that observes it. Every resource is a stand-in.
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

  late List<String> synced;
  late Map<String, Completer<void>> held;
  late SyncMetadataRepository metadata;
  late _Navigation navigation;
  late SessionOperationTracker tracker;

  setUp(() async {
    await appLocator.reset();
    SharedPreferences.setMockInitialValues({});
    metadata = SyncMetadataRepository.forSession(
        await SharedPreferences.getInstance(), () => session);
    navigation = _Navigation();
    appLocator
      ..enableRegisteringMultipleInstancesOfOneType()
      ..registerSingleton<AppSettingsReader>(_NoSettings())
      ..registerSingleton<SyncMetadataRepository>(metadata)
      ..registerSingleton<NavigationService>(navigation);
    synced = [];
    held = {};
    appLocator.pushNewScope(scopeName: 'field-user');
    for (final name in ['first', 'second', 'third']) {
      appLocator.registerFactory<AbstractDatasource<dynamic>>(
          () => _Resource(name, synced, held));
    }
    tracker = SessionOperationTracker();
    registerSessionSync(appLocator, operationTracker: tracker);
  });

  tearDown(() async {
    for (final gate in held.values) {
      if (!gate.isCompleted) gate.complete();
    }
    await closeFormScope('rec00000001');
    await appLocator.reset();
  });

  /// Holds [name] when it is asked for, until the test lets it go.
  Completer<void> hold(String name) => held[name] = Completer<void>();

  Future<void> until(bool Function() condition) async {
    for (var turn = 0; turn < 100 && !condition(); turn++) {
      await Future<void>.delayed(Duration.zero);
    }
    expect(condition(), isTrue);
  }

  test(
      'a sync built while a form is open, its scope on top, syncs every '
      'resource of the session', () async {
    await openFormScope('rec00000001', (_) async {});

    final sync = appLocator<SyncManager>();
    await sync.syncAll();

    expect(synced, ['first', 'second', 'third']);
    expect(sync.globalState.overallState, SyncProgressState.SUCCEEDED);
  });

  test('two triggers during a run give one run: each resource is asked once',
      () async {
    final second = hold('second');

    final one = appLocator<SyncManager>().syncAll();
    await until(() => synced.contains('second'));
    final other = appLocator<SyncManager>().syncAll();
    second.complete();
    await Future.wait([one, other]);

    expect(synced, ['first', 'second', 'third']);
  });

  test('a run that completes is recorded with no screen', () async {
    expect(metadata.isInitialSyncDone, isFalse);

    await appLocator<SyncManager>().syncAll();

    expect(metadata.isInitialSyncDone, isTrue);
    expect(metadata.lastSyncTime, isNotNull);
  });

  test(
      'a session that ends stops the sync after the resource in flight, and '
      'ends once it has', () async {
    final second = hold('second');
    final run = appLocator<SyncManager>().syncAll();
    await until(() => synced.contains('second'));

    // What a logout, a practice day's end or a revoked session does.
    var ended = false;
    final idle = tracker.stopAndWaitForIdle().then((_) => ended = true);
    await Future<void>.delayed(Duration.zero);
    expect(ended, isFalse, reason: 'the resource in flight goes on');
    second.complete();
    await Future.wait([run, idle]);

    expect(synced, ['first', 'second'], reason: 'nothing after it');
    expect(metadata.isInitialSyncDone, isFalse);
  });

  test('a trigger once the session has ended starts nothing, and says nothing',
      () async {
    await tracker.stopAndWaitForIdle();

    await appLocator<SyncManager>().syncAll();

    expect(synced, isEmpty);
    expect(appLocator<SyncManager>().isRunning, isFalse);
  });

  Future<void> openScreen(WidgetTester tester) async {
    await tester.pumpWidget(ProviderScope(
      child: MaterialApp(
        locale: const Locale('ar'),
        localizationsDelegates: const [
          S.delegate,
          GlobalMaterialLocalizations.delegate,
          GlobalCupertinoLocalizations.delegate,
          GlobalWidgetsLocalizations.delegate,
        ],
        supportedLocales: S.delegate.supportedLocales,
        home: const SyncResourcesView(),
      ),
    ));
    await S.load(const Locale('ar'));
    await tester.pump();
  }

  /// Lets the run's own futures go on, as frames pass.
  Future<void> runOn(WidgetTester tester) async {
    for (var i = 0; i < 6; i++) {
      await tester.runAsync(() => Future<void>.delayed(Duration.zero));
      await tester.pump(const Duration(milliseconds: 500));
    }
  }

  testWidgets(
      'a sync screen opened during a run shows it, the resources done before '
      'it included, and starts no other run', (tester) async {
    final second = hold('second');
    final run = appLocator<SyncManager>().syncAll();
    await tester.runAsync(() => until(() => synced.contains('second')));

    await openScreen(tester);
    await runOn(tester);

    expect(find.text('first'), findsOneWidget,
        reason: 'done before the screen opened');
    expect(find.text(S.current.cancelSyncing), findsOneWidget);
    second.complete();
    await tester.runAsync(() => run);
    await runOn(tester);
    expect(synced, ['first', 'second', 'third'], reason: 'one run');
    expect(find.text('third'), findsOneWidget);
  });

  testWidgets('leaving the sync screen leaves the run on', (tester) async {
    final second = hold('second');
    await openScreen(tester);
    await tester.runAsync(() => until(() => synced.contains('second')));
    await runOn(tester);

    await tester.pumpWidget(const SizedBox());
    second.complete();
    await tester.runAsync(() => until(() => synced.contains('third')));

    expect(synced, ['first', 'second', 'third']);
    expect(metadata.isInitialSyncDone, isTrue);
  });

  testWidgets(
      'the sync screen\'s cancel stops the run after the resource in flight, '
      'and goes home', (tester) async {
    final second = hold('second');
    await openScreen(tester);
    await tester.runAsync(() => until(() => synced.contains('second')));
    await runOn(tester);

    await tester.tap(find.text(S.current.cancelSyncing));
    second.complete();
    await tester
        .runAsync(() => until(() => !appLocator<SyncManager>().isRunning));

    expect(synced, ['first', 'second']);
    expect(navigation.shown, [Routes.homeWrapperPage]);
    expect(metadata.isInitialSyncDone, isFalse);
    await tester.pumpWidget(const SizedBox());
  });
}

class _Resource extends AbstractDatasource<dynamic> {
  _Resource(this.resourceName, this.synced, this.held);

  @override
  final String resourceName;
  final List<String> synced;
  final Map<String, Completer<void>> held;

  @override
  Future<List<Insertable<dynamic>>> syncWithRemote({
    SyncConfig? options,
    ProgressCallback? progressCallback,
    bool Function()? isCancelled,
  }) async {
    synced.add(resourceName);
    await held[resourceName]?.future;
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

/// Records where the app was sent.
class _Navigation extends NavigationService {
  final List<String> shown = [];

  @override
  Future<T?>? clearStackAndShow<T>(
    String routeName, {
    dynamic arguments,
    int? id,
    Map<String, String>? parameters,
  }) {
    shown.add(routeName);
    return null;
  }
}
