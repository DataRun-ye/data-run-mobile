import 'dart:async';

import 'package:datarunmobile/app/stacked/app.router.dart';
import 'package:datarunmobile/core/auth/session_operation_tracker.dart';
import 'package:datarunmobile/core/settings/app_settings.dart';
import 'package:datarunmobile/core/sync/model/sync_config.dart';
import 'package:datarunmobile/core/sync/model/sync_progress_event.dart';
import 'package:datarunmobile/core/sync/sync_logger.dart';
import 'package:datarunmobile/core/sync/sync_metadata_repository.dart';
import 'package:datarunmobile/core/sync_manager/sync_manager.dart';
import 'package:datarunmobile/datasource/abstract_datasource.dart';
import 'package:drift/drift.dart' show Insertable;
import 'package:datarunmobile/core/network/reactive_connectivity_service.dart';
import 'package:datarunmobile/database/app_database.dart';
import 'package:datarunmobile/di/injection.dart';
import 'package:datarunmobile/features/activity_forms/application/current_activity.dart';
import 'package:datarunmobile/features/home/presentation/home_wrapper_page.dart';
import 'package:datarunmobile/features/sync/presentation/sync_resources_view.dart';
import 'package:datarunmobile/generated/l10n.dart';
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:internet_connection_checker_plus/internet_connection_checker_plus.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:stacked_services/stacked_services.dart';

import '../../support/records_harness.dart';

/// «مزامنة الآن» on the home (no activity, no form, forms not on the phone,
/// the phone's data old) asks whether the phone reaches the server when it
/// shows and when it is tapped: never every 3 s while it shows, which the
/// connection's watch does (a ping each time). Reached, it runs the sync
/// behind the home, as the drawer's does; the sync screen only with the
/// server's `backgroundSync` off.
void main() {
  late AppDatabase db;
  late _Connectivity connectivity;
  late _Navigation navigation;

  /// How many runs the session's sync started: its one resource counts.
  late int runs;

  setUp(() async {
    await appLocator.reset();
    SharedPreferences.setMockInitialValues({});
    db = AppDatabase(executor: NativeDatabase.memory(), userId: 'test-user');
    await registerRecordsServices(db);
    final prefs = await SharedPreferences.getInstance();
    connectivity = _Connectivity();
    navigation = _Navigation();
    runs = 0;
    appLocator
      ..unregister<SyncManager>()
      ..registerSingleton<SyncManager>(SyncManager(
        operationTracker: SessionOperationTracker(),
        settings: _NoSettings(),
        metadata: SyncMetadataRepository.forSession(prefs, () => testSession),
        resources: [_Counted(() => runs++)],
      ))
      ..registerSingleton<ConnectivityService>(connectivity)
      ..registerSingleton<NavigationService>(navigation)
      ..registerSingleton<CurrentActivityStore>(
          CurrentActivityStore.forSession(prefs, () => testSession));
  });

  tearDown(() async {
    await db.close();
    await appLocator.reset();
  });

  Future<void> openHome(WidgetTester tester) async {
    await pumpRecordsScreen(tester, const HomeWrapperPage(),
        locale: const Locale('ar'),
        screen: const Size(360, 640),
        settle: false);
    for (var i = 0; i < 6; i++) {
      await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 20)));
      await tester.pump(const Duration(milliseconds: 100));
    }
  }

  Future<void> tapSyncNow(WidgetTester tester) async {
    await tester.tap(find.text(S.current.syncNow));
    for (var i = 0; i < 4; i++) {
      await tester.runAsync(() => Future<void>.delayed(Duration.zero));
      await tester.pump();
    }
  }

  testWidgets(
      'shown, it asks the connection once, and never watches it (a ping '
      'every 3 s)', (tester) async {
    await openHome(tester);
    expect(find.text(S.current.noActivitiesYet), findsOneWidget);

    expect(connectivity.watched, 0);
    expect(connectivity.checks, 1);
    await unmountRecordsScreen(tester);
  });

  testWidgets(
      'offline when it showed, a tap asks again: still offline, it says to '
      'connect and opens nothing', (tester) async {
    connectivity.online = false;
    await openHome(tester);

    await tapSyncNow(tester);

    expect(connectivity.checks, 2);
    expect(find.text(S.current.noConnectionMessage), findsOneWidget);
    expect(navigation.replacedWith, isEmpty);
    await unmountRecordsScreen(tester);
  });

  testWidgets(
      'offline when it showed, online at the tap: it runs the sync behind '
      'the home', (tester) async {
    connectivity.online = false;
    await openHome(tester);
    connectivity.online = true;

    await tapSyncNow(tester);

    expect(navigation.replacedWith, isEmpty, reason: 'no sync screen');
    expect(runs, 1);
    await unmountRecordsScreen(tester);
  });

  testWidgets(
      'online when it showed, a tap runs the sync behind the home at once, '
      'as the drawer\'s does: no sync screen', (tester) async {
    await openHome(tester);

    await tapSyncNow(tester);

    expect(connectivity.checks, 1, reason: 'no wait on a second check');
    expect(navigation.replacedWith, isEmpty, reason: 'no sync screen');
    expect(runs, 1);
    await unmountRecordsScreen(tester);
  });

  testWidgets(
      'a tap that runs the sync behind the home says so, «بدأت المزامنة», '
      'with «التفاصيل», which opens the details', (tester) async {
    await openHome(tester);

    await tapSyncNow(tester);
    expect(find.text(S.current.syncStarted), findsOneWidget);
    final details =
        find.widgetWithText(SnackBarAction, S.current.syncDetails);
    expect(details, findsOneWidget);
    // The snack bar in place.
    await tester.pump(const Duration(milliseconds: 500));
    await tester.tap(details);
    for (var i = 0; i < 6; i++) {
      await tester.runAsync(() => Future<void>.delayed(Duration.zero));
      await tester.pump(const Duration(milliseconds: 100));
    }
    expect(find.byType(SyncResourcesView), findsOneWidget);
    await unmountRecordsScreen(tester);
  });

  testWidgets(
      'a tap while a run is on says «المزامنة جارية», with «التفاصيل»; it '
      'joins the run, no second', (tester) async {
    final gate = Completer<void>();
    appLocator
      ..unregister<SyncManager>()
      ..registerSingleton<SyncManager>(SyncManager(
        operationTracker: SessionOperationTracker(),
        settings: _NoSettings(),
        metadata: SyncMetadataRepository.forSession(
            await SharedPreferences.getInstance(), () => testSession),
        resources: [
          _Counted(() => runs++, wait: () => gate.future),
        ],
      ));
    await openHome(tester);
    unawaited(appLocator<SyncManager>().syncAll());
    await tester.pump();
    try {
      await tapSyncNow(tester);
      expect(find.text(S.current.syncAlreadyRunning), findsOneWidget);
      expect(find.widgetWithText(SnackBarAction, S.current.syncDetails),
          findsOneWidget);
    } finally {
      gate.complete();
      await tester.runAsync(() async {
        while (appLocator<SyncManager>().isRunning) {
          await Future<void>.delayed(Duration.zero);
        }
      });
    }
    expect(runs, 1, reason: 'one run, joined');
    await unmountRecordsScreen(tester);
  });

  testWidgets(
      'with the server\'s backgroundSync off, a tap opens the sync screen, '
      'as an automatic sync then does', (tester) async {
    await keepTestSettings({'backgroundSync': false});
    await openHome(tester);

    await tapSyncNow(tester);

    expect(navigation.replacedWith, [Routes.syncResourcesView]);
    expect(runs, 0);
    await unmountRecordsScreen(tester);
  });
}

class _NoSettings implements AppSettingsReader {
  @override
  Future<void> refresh() async {}

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

/// A resource that counts its runs and succeeds at once.
class _Counted extends AbstractDatasource<dynamic> {
  _Counted(this.counted, {this.wait});

  final void Function() counted;

  /// What it waits on before it succeeds; nothing by default.
  final Future<void> Function()? wait;

  @override
  String get resourceName => 'activities';

  @override
  Future<List<Insertable<dynamic>>> syncWithRemote({
    SyncConfig? options,
    ProgressCallback? progressCallback,
    bool Function()? isCancelled,
  }) async {
    counted();
    await wait?.call();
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

class _Connectivity implements ConnectivityService {
  var online = true;
  var checks = 0;
  var watched = 0;

  @override
  Future<bool> get isOnline async {
    checks++;
    return online;
  }

  @override
  Stream<InternetStatus> get onStatusChange {
    watched++;
    return const Stream.empty();
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _Navigation extends NavigationService {
  final replacedWith = <String>[];

  @override
  Future<T?>? replaceWith<T>(
    String routeName, {
    dynamic arguments,
    int? id,
    bool preventDuplicates = true,
    Map<String, String>? parameters,
    RouteTransitionsBuilder? transition,
  }) {
    replacedWith.add(routeName);
    return Future<T?>.value();
  }
}
