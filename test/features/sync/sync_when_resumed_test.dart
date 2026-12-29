import 'package:datarunmobile/app/di/injection.dart';
import 'package:datarunmobile/core/auth/auth_manager.dart';
import 'package:datarunmobile/core/auth/session_operation_tracker.dart';
import 'package:datarunmobile/core/http/server_clock.dart';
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
import 'package:datarunmobile/datasource/readers/form_template_versions_reader.dart';
import 'package:datarunmobile/features/home/presentation/phone_clock_warning.dart';
import 'package:datarunmobile/features/sync/presentation/sync_when_resumed.dart';
import 'package:datarunmobile/generated/l10n.dart';
import 'package:drift/drift.dart' show Insertable;
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// When the app returns to the foreground, whatever screen shows, a sync
/// due runs behind it. Every resource is a stand-in.
void main() {
  const session = UserSession(
    id: 'user-1',
    username: 'field-user',
    userTeamsUIDs: [],
  );

  late SharedPreferences prefs;
  late List<String> synced;
  late SyncManager sync;

  /// The server's settings read, the first request of every run; its
  /// answer, as any, records the server's time ([_Server.answer]).
  late _Server server;

  Future<void> setUpSession({required bool signedIn}) async {
    await appLocator.reset();
    SharedPreferences.setMockInitialValues({});
    prefs = await SharedPreferences.getInstance();
    final metadata = SyncMetadataRepository.forSession(prefs, () => session);
    synced = [];
    server = _Server();
    sync = SyncManager(
      operationTracker: SessionOperationTracker(),
      settings: server,
      metadata: metadata,
      resources: [_Resource('projects', synced)],
    );
    appLocator
      ..registerSingleton<AuthManager>(_Auth(signedIn))
      ..registerSingleton<AppSettingsReader>(server)
      ..registerSingleton<SyncManager>(sync)
      ..registerSingleton<SyncScheduler>(SyncScheduler(
        metadataRepo: metadata,
        connectivity: _Online(),
        settings: AppSettingsStore.forSession(prefs, () => session),
      ));
  }

  tearDown(() async {
    ServerClock.instance.skew.value = null;
    await sync.onDispose();
    await appLocator.reset();
  });

  /// A sync this app ran [ago]: the form versions stored in its format.
  Future<void> lastSyncedAgo(Duration ago) => Future.wait([
        prefs.setBool('${SyncMetadataRepository.SYNC_DONE}:field-user', true),
        prefs.setInt('${SyncMetadataRepository.LAST_SYNC_TIME}:field-user',
            DateTime.now().subtract(ago).millisecondsSinceEpoch),
        prefs.setInt(
            '${SyncMetadataRepository.FORM_VERSIONS_FORMAT}:field-user',
            FormTemplateVersionsReader.storedFormat),
      ]);

  Future<void> report(
      WidgetTester tester, List<AppLifecycleState> states) async {
    for (final state in states) {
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

  Future<void> leaveAndReturn(WidgetTester tester, {Widget? screen}) async {
    await tester.pumpWidget(SyncWhenResumed(
        child: screen ?? const SizedBox(key: ValueKey('screen'))));
    // The app goes to the background and comes back, as Android reports it.
    await report(tester, const [
      AppLifecycleState.inactive,
      AppLifecycleState.hidden,
      AppLifecycleState.paused,
      AppLifecycleState.hidden,
      AppLifecycleState.inactive,
      AppLifecycleState.resumed,
    ]);
  }

  /// The notification shade pulled and let go, a permission prompt, the
  /// share sheet, Play's update dialog: Android reports a loss of focus and
  /// its return, and the app never left the screen.
  Future<void> focusLostAndBack(WidgetTester tester) => report(tester, const [
        AppLifecycleState.inactive,
        AppLifecycleState.resumed,
      ]);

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

  testWidgets(
      'a return of focus alone (the notification shade, a dialog) is no '
      'return: no run, and nothing asked', (tester) async {
    await tester.runAsync(() => setUpSession(signedIn: true));
    await tester.runAsync(() => lastSyncedAgo(const Duration(hours: 25)));
    await tester.pumpWidget(
        const SyncWhenResumed(child: SizedBox(key: ValueKey('screen'))));
    ServerClock.instance.skew.value = const Duration(days: 2);

    await focusLostAndBack(tester);

    expect(synced, isEmpty);
    expect(server.asked, 0);
  });

  testWidgets(
      'the phone clock wrong and no sync due: the return asks the server its '
      'time once, whose answer clears the warning', (tester) async {
    await tester.runAsync(() => setUpSession(signedIn: true));
    await tester.runAsync(() => lastSyncedAgo(const Duration(hours: 2)));
    ServerClock.instance.skew.value = const Duration(days: 2);
    // The person corrected the clock in the phone's settings meanwhile.
    server.answer =
        () => ServerClock.instance.skew.value = const Duration(seconds: 2);

    await leaveAndReturn(tester);

    expect(synced, isEmpty);
    expect(server.asked, 1);
    expect(ServerClock.instance.isWrong, isFalse);
  });

  testWidgets('the phone clock right and no sync due: the return asks nothing',
      (tester) async {
    await tester.runAsync(() => setUpSession(signedIn: true));
    await tester.runAsync(() => lastSyncedAgo(const Duration(hours: 2)));

    await leaveAndReturn(tester);

    expect(server.asked, 0);
  });

  testWidgets(
      'the phone clock wrong, the home\'s warning on, and a sync due: one '
      'request, the run\'s settings read', (tester) async {
    await tester.runAsync(() => setUpSession(signedIn: true));
    await tester.runAsync(() => lastSyncedAgo(const Duration(hours: 25)));
    ServerClock.instance.skew.value = const Duration(days: 2);

    await leaveAndReturn(tester,
        screen: MaterialApp(
          locale: const Locale('ar'),
          localizationsDelegates: const [
            S.delegate,
            GlobalMaterialLocalizations.delegate,
            GlobalWidgetsLocalizations.delegate,
            GlobalCupertinoLocalizations.delegate,
          ],
          supportedLocales: S.delegate.supportedLocales,
          home: const Scaffold(body: PhoneClockWarning()),
        ));

    expect(synced, ['projects']);
    expect(server.asked, 1);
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

class _Server implements AppSettingsReader {
  var asked = 0;
  void Function() answer = () {};

  @override
  Future<void> refresh() async {
    asked++;
    answer();
  }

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
