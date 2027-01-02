import 'dart:async';

import 'package:datarunmobile/core/auth/auth_manager.dart';
import 'package:datarunmobile/core/auth/session_operation_tracker.dart';
import 'package:datarunmobile/core/network/if_online_abstract.provider.dart';
import 'package:datarunmobile/core/settings/app_settings.dart';
import 'package:datarunmobile/core/sync/model/sync_config.dart';
import 'package:datarunmobile/core/sync/model/sync_progress_event.dart';
import 'package:datarunmobile/core/sync/sync_logger.dart';
import 'package:datarunmobile/core/sync/sync_metadata_repository.dart';
import 'package:datarunmobile/core/sync_manager/sync_manager.dart';
import 'package:datarunmobile/core/user_session/user_session.dart';
import 'package:datarunmobile/core/util/contrast.dart';
import 'package:datarunmobile/data/app_about_info.provider.dart';
import 'package:datarunmobile/database/app_database.dart';
import 'package:datarunmobile/datasource/abstract_datasource.dart';
import 'package:datarunmobile/di/injection.dart';
import 'package:datarunmobile/features/activity_forms/application/current_activity.dart';
import 'package:datarunmobile/features/home/presentation/home_wrapper_page.dart';
import 'package:datarunmobile/features/sync/presentation/sync_resources_view.dart';
import 'package:datarunmobile/generated/l10n.dart';
import 'package:drift/drift.dart' show Insertable;
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart' show RenderParagraph;
import 'package:flutter_test/flutter_test.dart';
import 'package:percent_indicator/circular_percent_indicator.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:timeago/timeago.dart' as timeago;

import '../../support/app_theme.dart';
import '../../support/real_fonts.dart';
import '../../support/records_harness.dart';

/// How the home and the drawer show the session's sync, now that it runs
/// behind the home: a thin line under the home's bar while a run is on;
/// in the drawer, the last run's outcome, not the first's. Every name is
/// invented.
void main() {
  late AppDatabase db;
  late SharedPreferences prefs;
  late SyncMetadataRepository metadata;
  late SyncManager sync;
  late Completer<void> gate;

  setUp(() async {
    await appLocator.reset();
    SharedPreferences.setMockInitialValues({});
    db = AppDatabase(executor: NativeDatabase.memory(), userId: 'test-user');
    await registerRecordsServices(db);
    prefs = await SharedPreferences.getInstance();
    metadata = SyncMetadataRepository.forSession(prefs, () => testSession);
    gate = Completer<void>()..complete();
    sync = SyncManager(
      operationTracker: SessionOperationTracker(),
      settings: _NoSettings(),
      metadata: metadata,
      resources: [
        _Resource(() => gate.future),
        // A second: a stop during the first leaves it unrun.
        _Resource(() async {}, name: 'activities'),
      ],
    );
    appLocator
      ..unregister<SyncManager>()
      ..registerSingleton<SyncManager>(sync)
      ..unregister<SyncMetadataRepository>()
      ..registerSingleton<SyncMetadataRepository>(metadata)
      ..registerSingleton<AuthManager>(_SignedIn(testSession))
      ..registerSingleton<CurrentActivityStore>(
          CurrentActivityStore.forSession(prefs, () => testSession));
  });

  tearDown(() async {
    if (!gate.isCompleted) gate.complete();
    await db.close();
    await appLocator.reset();
  });

  /// Starts a run that holds until [release].
  Future<void> holdRun(WidgetTester tester) async {
    gate = Completer<void>();
    unawaited(sync.syncAll());
    await tester.pump();
  }

  Future<void> release(WidgetTester tester) async {
    gate.complete();
    await tester.runAsync(() async {
      while (sync.isRunning) {
        await Future<void>.delayed(Duration.zero);
      }
    });
    await tester.pump();
  }

  /// A run that ends without completing: the server cannot be reached.
  Future<void> runThatFails() async {
    await metadata.recordAttempt();
  }

  final overrides = [
    isOnlineProvider.overrideWith((ref) => Stream.value(true)),
    appAboutInfoProvider.overrideWith((ref) async => AppAbout(
        appName: 'Datarun',
        packageName: 'org.example.datarun',
        version: '6.1.3',
        buildNumber: '60')),
  ];

  Future<void> openHome(WidgetTester tester,
      {Brightness brightness = Brightness.light, double scale = 1}) async {
    await tester.runAsync(loadRealFonts);
    tester.platformDispatcher.textScaleFactorTestValue = scale;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    await pumpRecordsScreen(tester, const HomeWrapperPage(),
        locale: const Locale('ar'),
        screen: const Size(360, 640),
        theme: withRealFonts(appTheme(brightness: brightness)),
        settle: false,
        overrides: overrides);
    for (var i = 0; i < 4; i++) {
      await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 20)));
      await tester.pump(const Duration(milliseconds: 100));
    }
  }

  Future<void> openDrawer(WidgetTester tester) async {
    await tester.tap(find.byType(DrawerButton));
    for (var i = 0; i < 6; i++) {
      await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 20)));
      await tester.pump(const Duration(milliseconds: 100));
    }
  }

  final line = find.byKey(const ValueKey('sync-progress-line'));
  final action = find.byKey(const ValueKey('sync-running-action'));

  /// Lets screens and the drawer move: a progress line that runs never
  /// settles, so a fixed number of frames.
  Future<void> frames(WidgetTester tester) async {
    for (var i = 0; i < 8; i++) {
      await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 10)));
      await tester.pump(const Duration(milliseconds: 100));
    }
  }

  testWidgets(
      'while a run is on, a thin line under the home\'s bar and a ring among '
      'its actions named «جارٍ المزامنة…»; none after; the bar keeps its '
      'height', (tester) async {
    await openHome(tester);
    final idle = tester.getSize(find.byType(AppBar));
    expect(line, findsNothing);
    expect(action, findsNothing);

    await holdRun(tester);
    expect(line, findsOneWidget);
    expect(tester.getSize(find.byType(AppBar)), idle, reason: 'no jump');
    expect(find.descendant(of: find.byType(AppBar), matching: action),
        findsOneWidget);
    expect(tester.widget<IconButton>(action).tooltip, S.current.syncRunning);
    expect(tester.getSize(action).width,
        greaterThanOrEqualTo(kMinInteractiveDimension));

    await release(tester);
    expect(line, findsNothing);
    expect(action, findsNothing);
    expect(tester.getSize(find.byType(AppBar)), idle);
    await unmountRecordsScreen(tester);
  });

  for (final brightness in Brightness.values) {
    testWidgets(
        'the ${brightness.name} theme: the line and the ring read 3:1 or '
        'more on the bar', (tester) async {
      await openHome(tester, brightness: brightness);
      await holdRun(tester);

      final bar = appTheme(brightness: brightness).appBarTheme;
      final indicator = tester.widget<LinearProgressIndicator>(line);
      expect(contrastRatio(indicator.color!, bar.backgroundColor!),
          greaterThanOrEqualTo(3));
      final ring = tester.widget<CircularProgressIndicator>(find.descendant(
          of: action, matching: find.byType(CircularProgressIndicator)));
      expect(contrastRatio(ring.color!, bar.backgroundColor!),
          greaterThanOrEqualTo(3));
      await release(tester);
      await unmountRecordsScreen(tester);
    });
  }

  testWidgets('the drawer says a run is on, while it is', (tester) async {
    await openHome(tester);
    await holdRun(tester);
    await openDrawer(tester);

    final item = find.byKey(const ValueKey('drawer-sync'));
    expect(
        find.descendant(of: item, matching: find.text(S.current.syncRunning)),
        findsOneWidget);
    expect(
        find.descendant(
            of: item, matching: find.byType(CircularProgressIndicator)),
        findsOneWidget);
    await release(tester);
    expect(
        find.descendant(of: item, matching: find.text(S.current.syncRunning)),
        findsNothing);
    await unmountRecordsScreen(tester);
  });

  for (final (brightness, scale) in [
    (Brightness.light, 1.0),
    (Brightness.dark, 1.0),
    (Brightness.light, 2.0),
  ]) {
    testWidgets(
        'the drawer follows the last run, not the first: a run that did not '
        'complete says so, whole and legible (${brightness.name}, text '
        '$scale)', (tester) async {
      // The first sync completed long ago; the last run failed.
      await tester.runAsync(() async {
        await metadata.recordRunEnd(SyncRunOutcome.complete);
        await prefs.setInt(
            '${SyncMetadataRepository.LAST_SYNC_TIME}:${testSession.localId}',
            DateTime.now()
                .subtract(const Duration(hours: 30))
                .millisecondsSinceEpoch);
        await runThatFails();
      });
      await openHome(tester, brightness: brightness, scale: scale);
      await openDrawer(tester);

      final item = find.byKey(const ValueKey('drawer-sync'));
      final notCompleted = find.descendant(
          of: item, matching: find.text(S.current.lastSyncNotCompleted));
      expect(notCompleted, findsOneWidget);
      expect(
          find.descendant(of: item, matching: find.byIcon(Icons.error_outline)),
          findsOneWidget);
      final cs = appTheme(brightness: brightness).colorScheme;
      final paragraph = tester.renderObject<RenderParagraph>(notCompleted);
      expect(paragraph.didExceedMaxLines, isFalse);
      final drawer = tester.widget<Material>(find
          .descendant(of: find.byType(Drawer), matching: find.byType(Material))
          .first);
      expect(
          contrastRatio(paragraph.text.style!.color!,
              drawer.color ?? cs.surfaceContainerLow),
          greaterThanOrEqualTo(4.5));
      expect(tester.takeException(), isNull);

      // A run that completes: the drawer says no more that one did not.
      await tester.runAsync(sync.syncAll);
      await tester.pump();
      expect(notCompleted, findsNothing);
      await unmountRecordsScreen(tester);
    });
  }
  testWidgets(
      'the drawer\'s «مزامنة الآن» starts the run behind the home, as an '
      'automatic one: the drawer closes, the line shows, the drawer says it '
      'runs; no sync screen', (tester) async {
    gate = Completer<void>();
    await openHome(tester);
    await openDrawer(tester);
    await tester.tap(find.byKey(const ValueKey('drawer-sync-now')));
    await frames(tester);

    expect(find.byType(Drawer), findsNothing, reason: 'the drawer closed');
    expect(sync.isRunning, isTrue);
    expect(line, findsOneWidget);
    expect(find.byType(SyncResourcesView), findsNothing);
    await openDrawer(tester);
    expect(
        find.descendant(
            of: find.byKey(const ValueKey('drawer-sync-status')),
            matching: find.text(S.current.syncRunning)),
        findsOneWidget);
    await release(tester);
    await unmountRecordsScreen(tester);
  });

  testWidgets(
      'the drawer\'s status and the bar\'s ring open the sync\'s details, '
      'the line does not: «متابعة '
      'في الخلفية» closes them, the run going on; «إيقاف» stops it, and the '
      'drawer then says «أوقفتَ المزامنة», not that it did not complete',
      (tester) async {
    await openHome(tester);
    await holdRun(tester);
    await openDrawer(tester);
    await tester.tap(find.byKey(const ValueKey('drawer-sync-status')));
    await frames(tester);

    expect(find.byType(SyncResourcesView), findsOneWidget);
    await tester.tap(find.text(S.current.syncInBackground));
    await frames(tester);
    expect(find.byType(SyncResourcesView), findsNothing);
    expect(sync.isRunning, isTrue, reason: 'the run goes on');

    // The line is no target.
    await tester.tap(line, warnIfMissed: false);
    await frames(tester);
    expect(find.byType(SyncResourcesView), findsNothing);
    await tester.tap(action);
    await frames(tester);
    expect(find.byType(SyncResourcesView), findsOneWidget);
    await tester.tap(find.text(S.current.syncStop));
    await frames(tester);
    expect(find.byType(SyncResourcesView), findsNothing);
    await release(tester);
    expect(metadata.lastRunOutcome?.name, 'stopped');

    await openDrawer(tester);
    final status = find.byKey(const ValueKey('drawer-sync-status'));
    expect(
        find.descendant(
            of: status, matching: find.text(S.current.syncStoppedByYou)),
        findsOneWidget);
    expect(
        find.descendant(
            of: status, matching: find.text(S.current.lastSyncNotCompleted)),
        findsNothing);
    expect(tester.takeException(), isNull);
    await unmountRecordsScreen(tester);
  });

  testWidgets(
      'the details are titled «المزامنة» and say what goes on in words: a '
      'run on, how many of its resources updated, and each resource by its '
      'name and state, the one waiting its turn included', (tester) async {
    await openHome(tester);
    await holdRun(tester);
    await tester.tap(action);
    await frames(tester);
    final details = find.byType(SyncResourcesView);
    Finder inDetails(Finder finder) =>
        find.descendant(of: details, matching: finder);
    final waiting =
        inDetails(find.byKey(const ValueKey('sync-row-activities')));
    // The run is released whatever the checks find: a run held open would
    // hold the test's end.
    try {
      expect(
          inDetails(find.descendant(
              of: find.byType(AppBar),
              matching: find.text(S.current.syncTitle))),
          findsOneWidget,
          reason: 'the title');
      expect(inDetails(find.text(S.current.syncRunning)), findsOneWidget);
      expect(inDetails(find.text(S.current.syncProgressCount(0, 2))),
          findsOneWidget);
      // «projects» updates now; «الأنشطة» waits its turn.
      expect(waiting, findsOneWidget);
      expect(
          find.descendant(
              of: waiting, matching: find.text(S.current.activities)),
          findsOneWidget);
      expect(
          find.descendant(
              of: waiting, matching: find.text(S.current.syncResourceWaiting)),
          findsOneWidget);
      expect(
          find.descendant(
              of: inDetails(find.byKey(const ValueKey('sync-row-projects'))),
              matching: find.text(S.current.syncResourceRunning)),
          findsOneWidget);
    } finally {
      await release(tester);
    }
    expect(
        find.descendant(
            of: waiting, matching: find.text(S.current.syncResourceUpdated)),
        findsOneWidget);
    expect(inDetails(find.text(S.current.syncCompleted)), findsOneWidget);
    expect(tester.takeException(), isNull);
    await unmountRecordsScreen(tester);
  });

  testWidgets(
      'after «إيقاف», the details the drawer opens say «أوقفتَ المزامنة», '
      'as the drawer does, with «مزامنة الآن» as the next step: not that the '
      'sync did not complete, nor to tell the supervisor', (tester) async {
    await openHome(tester);
    await holdRun(tester);
    await tester.tap(action);
    await frames(tester);
    await tester.tap(find.text(S.current.syncStop));
    await frames(tester);
    await release(tester);
    expect(metadata.lastRunOutcome?.name, 'stopped');

    await openDrawer(tester);
    await tester.tap(find.byKey(const ValueKey('drawer-sync-status')));
    await frames(tester);
    final details = find.byType(SyncResourcesView);
    expect(details, findsOneWidget);
    Finder inDetails(Finder finder) =>
        find.descendant(of: details, matching: finder);
    expect(inDetails(find.text(S.current.syncStoppedByYou)), findsOneWidget);
    expect(inDetails(find.text(S.current.syncNotCompleted)), findsNothing);
    expect(inDetails(find.textContaining(S.current.syncNotCompletedNext)),
        findsNothing);
    expect(
        inDetails(find.ancestor(
            of: find.text(S.current.syncNow),
            matching: find.byType(ElevatedButton))),
        findsOneWidget,
        reason: 'the next step, the one primary');
    // The ring says a stop, not a failure: a pause, never the error's
    // glyph.
    final ring = inDetails(find.byType(CircularPercentIndicator));
    expect(
        find.descendant(of: ring, matching: find.byIcon(Icons.error_outline)),
        findsNothing);
    expect(
        find.descendant(
            of: ring, matching: find.byIcon(Icons.pause_circle_outline)),
        findsOneWidget);
    expect(tester.takeException(), isNull);
    await unmountRecordsScreen(tester);
  });

  testWidgets(
      'while the connection is being checked the drawer says neither online '
      'nor offline: a neutral icon, not «cloud off»', (tester) async {
    await tester.runAsync(loadRealFonts);
    final checking = StreamController<bool>();
    addTearDown(checking.close);
    await pumpRecordsScreen(tester, const HomeWrapperPage(),
        locale: const Locale('ar'),
        screen: const Size(360, 640),
        theme: withRealFonts(appTheme()),
        settle: false,
        overrides: [
          isOnlineProvider.overrideWith((ref) => checking.stream),
          overrides.last,
        ]);
    for (var i = 0; i < 4; i++) {
      await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 20)));
      await tester.pump(const Duration(milliseconds: 100));
    }
    await openDrawer(tester);

    final item = find.byKey(const ValueKey('drawer-sync'));
    expect(find.descendant(of: item, matching: find.byIcon(Icons.cloud_off)),
        findsNothing);
    expect(
        find.descendant(of: item, matching: find.byIcon(Icons.hourglass_empty)),
        findsOneWidget);

    checking.add(false);
    await tester.pump();
    expect(find.descendant(of: item, matching: find.byIcon(Icons.cloud_off)),
        findsOneWidget,
        reason: 'offline once known');
    await unmountRecordsScreen(tester);
  });

  testWidgets(
      'a last sync dated in the future (the clock corrected backwards) never '
      'reads as a negative age', (tester) async {
    // As main() sets them.
    timeago.setLocaleMessages('ar', timeago.ArMessages());
    await tester.runAsync(() async {
      await prefs.setBool(
          '${SyncMetadataRepository.SYNC_DONE}:${testSession.localId}', true);
      await prefs.setInt(
          '${SyncMetadataRepository.LAST_SYNC_TIME}:${testSession.localId}',
          DateTime.now().add(const Duration(days: 30)).millisecondsSinceEpoch);
    });
    await openHome(tester);
    await openDrawer(tester);

    final item = find.byKey(const ValueKey('drawer-sync'));
    final lastSync = find.descendant(
        of: item, matching: find.textContaining(S.current.lastSync));
    expect(lastSync, findsOneWidget);
    expect(tester.widget<Text>(lastSync).data, isNot(contains('-')));
    await unmountRecordsScreen(tester);
  });
}

class _Resource extends AbstractDatasource<dynamic> {
  _Resource(this.wait, {this.name = 'projects'});

  final Future<void> Function() wait;
  final String name;

  @override
  String get resourceName => name;

  @override
  Future<List<Insertable<dynamic>>> syncWithRemote({
    SyncConfig? options,
    ProgressCallback? progressCallback,
    bool Function()? isCancelled,
  }) async {
    await wait();
    progressCallback?.call(SyncProgressEvent(
      resourceName: name,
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

class _SignedIn extends ChangeNotifier implements AuthManager {
  _SignedIn(this.session);

  final UserSession session;

  @override
  UserSession? get activeUserSession => session;

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}
