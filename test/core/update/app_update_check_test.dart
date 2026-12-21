import 'dart:async';

import 'package:datarunmobile/app/di/injection.dart';
import 'package:datarunmobile/core/auth/auth_manager.dart';
import 'package:datarunmobile/core/network/if_online_abstract.provider.dart';
import 'package:datarunmobile/core/sync/sync_metadata_repository.dart';
import 'package:datarunmobile/core/update/app_update_check.dart';
import 'package:datarunmobile/features/login/presentation/login_view.dart';
import 'package:datarunmobile/generated/l10n.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:in_app_update/in_app_update.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:stacked_services/stacked_services.dart';

void main() {
  AppUpdateAction decide({
    UpdateAvailability availability = UpdateAvailability.updateAvailable,
    InstallStatus installStatus = InstallStatus.unknown,
    int priority = 0,
    bool immediateAllowed = true,
    bool flexibleAllowed = true,
  }) =>
      decideAppUpdate(
        availability: availability,
        installStatus: installStatus,
        priority: priority,
        immediateAllowed: immediateAllowed,
        flexibleAllowed: flexibleAllowed,
      );

  test('an ordinary release is offered and can be dismissed', () {
    expect(decide(), AppUpdateAction.offer);
    expect(decide(priority: 3), AppUpdateAction.offer);
  });

  test('a release rolled out with priority 4 or 5 is required', () {
    expect(decide(priority: 4), AppUpdateAction.require);
    expect(decide(priority: 5), AppUpdateAction.require);
    expect(
      decide(priority: 5, immediateAllowed: false),
      AppUpdateAction.offer,
    );
  });

  test('a required update left unfinished is resumed', () {
    expect(
      decide(
          availability: UpdateAvailability.developerTriggeredUpdateInProgress),
      AppUpdateAction.require,
    );
  });

  test('a downloaded update asks to restart', () {
    expect(
      decide(
        availability: UpdateAvailability.updateNotAvailable,
        installStatus: InstallStatus.downloaded,
      ),
      AppUpdateAction.install,
    );
  });

  test('nothing happens without an update or when Play allows none', () {
    expect(
      decide(availability: UpdateAvailability.updateNotAvailable),
      AppUpdateAction.none,
    );
    expect(
      decide(availability: UpdateAvailability.unknown),
      AppUpdateAction.none,
    );
    expect(
      decide(immediateAllowed: false, flexibleAllowed: false),
      AppUpdateAction.none,
    );
  });

  test('only a declined required update stops work', () {
    expect(requiredUpdateBlocksWork(AppUpdateResult.userDeniedUpdate), isTrue);
    expect(requiredUpdateBlocksWork(AppUpdateResult.success), isFalse);
    expect(requiredUpdateBlocksWork(AppUpdateResult.inAppUpdateFailed), isFalse,
        reason: 'Play failing never blocks');
  });

  group('a required update', () {
    const channel = MethodChannel('de.ffuf.in_app_update/methods');
    late List<String> calls;
    late Object? Function(String method) play;

    setUp(() {
      calls = [];
      AppUpdateCheck.resetForTest();
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(channel, (call) async {
        calls.add(call.method);
        return play(call.method);
      });
    });

    tearDown(() {
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(channel, null);
      AppUpdateCheck.resetForTest();
    });

    /// Google Play's answers: a required update is available, and the
    /// person's answer to its screen is [immediate].
    Object? Function(String) required(Object? Function() immediate) =>
        (method) => switch (method) {
              'checkForUpdate' => _requiredUpdateInfo,
              'performImmediateUpdate' => immediate(),
              _ => throw PlatformException(code: 'UNEXPECTED $method'),
            };

    Never declined() => throw PlatformException(code: 'USER_DENIED_UPDATE');

    Future<void> openHome(WidgetTester tester) async {
      await tester.pumpWidget(
        MaterialApp(
          locale: const Locale('ar'),
          localizationsDelegates: const [
            S.delegate,
            GlobalMaterialLocalizations.delegate,
            GlobalCupertinoLocalizations.delegate,
            GlobalWidgetsLocalizations.delegate,
          ],
          supportedLocales: S.delegate.supportedLocales,
          home: const Scaffold(body: AppUpdateCheck(child: Text('home'))),
        ),
      );
    }

    Future<void> checkNow(WidgetTester tester) async {
      final check = tester
          .state<AppUpdateCheckState>(find.byType(AppUpdateCheck))
          .check();
      await tester.pumpAndSettle();
      await check;
      await tester.pumpAndSettle();
    }

    testWidgets('declined, stops work with a message and an update button',
        (tester) async {
      play = required(declined);
      await openHome(tester);
      await checkNow(tester);

      expect(calls, ['checkForUpdate', 'performImmediateUpdate']);
      expect(find.text('home'), findsNothing);
      expect(find.text(S.current.updateRequired), findsOneWidget);
      expect(RegExp(r'[؀-ۿ]').hasMatch(S.current.updateRequired), isTrue);
      expect(find.widgetWithText(FilledButton, S.current.updateNow),
          findsOneWidget);
    });

    testWidgets('the update button asks Play again, until it is installed',
        (tester) async {
      play = required(declined);
      await openHome(tester);
      await checkNow(tester);

      await tester.tap(find.text(S.current.updateNow));
      await tester.pumpAndSettle();
      expect(calls, hasLength(4), reason: 'checked and asked again');
      expect(find.text(S.current.updateRequired), findsOneWidget,
          reason: 'declined again: still stopped');

      play = required(() => null);
      await tester.tap(find.text(S.current.updateNow));
      await tester.pumpAndSettle();
      expect(calls, hasLength(6));
      expect(find.text('home'), findsOneWidget);
      expect(find.text(S.current.updateRequired), findsNothing);
    });

    testWidgets(
        '«تحديث» when Play does not answer: after 15 s the button is back and '
        'the notice says Play did not answer and what to do; still stopped',
        (tester) async {
      play = required(declined);
      await openHome(tester);
      await checkNow(tester);

      play = (method) => Completer<Object?>().future;
      await tester.tap(find.text(S.current.updateNow));
      await tester.pump();
      FilledButton button() => tester.widget<FilledButton>(find.ancestor(
          of: find.text(S.current.updateNow),
          matching:
              find.byWidgetPredicate((widget) => widget is FilledButton)));
      expect(button().onPressed, isNull, reason: 'asking Play');

      await tester.pump(const Duration(seconds: 16));
      await tester.pumpAndSettle();
      expect(button().onPressed, isNotNull, reason: 'Play never answered');
      expect(find.text(S.current.updatePlayNoAnswer), findsOneWidget);
      expect(find.text(S.current.updateRequired), findsOneWidget);
      expect(find.text('home'), findsNothing);

      play = required(() => null);
      await tester.tap(find.text(S.current.updateNow));
      await tester.pumpAndSettle();
      expect(find.text('home'), findsOneWidget, reason: 'answered: installed');
    });

    testWidgets('declined, stays stopped when the home screen is built again',
        (tester) async {
      play = required(declined);
      await openHome(tester);
      await checkNow(tester);

      await tester.pumpWidget(const SizedBox.shrink());
      await openHome(tester);
      await tester.pumpAndSettle();
      expect(find.text(S.current.updateRequired), findsOneWidget);
      expect(find.text('home'), findsNothing);
      expect(calls, hasLength(2), reason: 'Play is asked once per start');
    });

    testWidgets('Play failing to install it never stops work', (tester) async {
      play =
          required(() => throw PlatformException(code: 'IN_APP_UPDATE_FAILED'));
      await openHome(tester);
      await checkNow(tester);
      expect(find.text('home'), findsOneWidget);
      expect(find.text(S.current.updateRequired), findsNothing);
    });

    testWidgets('Play unavailable or erring never stops work', (tester) async {
      for (final unavailable in <Object? Function(String)>[
        (_) => throw PlatformException(code: 'TASK_FAILURE'),
        (_) => throw MissingPluginException(),
        required(
            () => throw PlatformException(code: 'REQUIRE_FOREGROUND_ACTIVITY')),
      ]) {
        play = unavailable;
        await openHome(tester);
        await checkNow(tester);
        expect(find.text('home'), findsOneWidget);
        expect(find.text(S.current.updateRequired), findsNothing);
      }
    });

    testWidgets(
        'declined while the login shows (a session that cannot open): the '
        'login stops too, with the update button', (tester) async {
      play = required(declined);
      await appLocator.reset();
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      appLocator
        ..registerSingleton<AuthManager>(_SignedOut())
        ..registerSingleton<NavigationService>(NavigationService())
        ..registerSingleton<SyncMetadataRepository>(
            SyncMetadataRepository.forSession(prefs, () => null));
      addTearDown(appLocator.reset);
      await tester.pumpWidget(ProviderScope(
        overrides: [isOnlineProvider.overrideWith((ref) => Stream.value(true))],
        child: MaterialApp(
          locale: const Locale('ar'),
          localizationsDelegates: const [
            S.delegate,
            GlobalMaterialLocalizations.delegate,
            GlobalCupertinoLocalizations.delegate,
            GlobalWidgetsLocalizations.delegate,
          ],
          supportedLocales: S.delegate.supportedLocales,
          home: const LoginView(),
        ),
      ));
      await tester.pumpAndSettle();
      expect(find.text(S.current.username), findsOneWidget);

      await checkNow(tester);

      expect(find.text(S.current.updateRequired), findsOneWidget);
      expect(find.widgetWithText(FilledButton, S.current.updateNow),
          findsOneWidget);
      expect(find.text(S.current.username), findsNothing,
          reason: 'no login while a required update is declined');
    });

    testWidgets('declined, then Play unavailable on the retry: work carries on',
        (tester) async {
      play = required(declined);
      await openHome(tester);
      await checkNow(tester);
      expect(find.text(S.current.updateRequired), findsOneWidget);

      play = (_) => throw PlatformException(code: 'TASK_FAILURE');
      await tester.tap(find.text(S.current.updateNow));
      await tester.pumpAndSettle();
      expect(find.text('home'), findsOneWidget);
    });
  });

  testWidgets(
      'the run\'s answer reaches every screen it wraps: a download finished '
      'while the login showed is offered on the home', (tester) async {
    AppUpdateCheck.resetForTest();
    addTearDown(AppUpdateCheck.resetForTest);
    Widget app(Widget screen) => MaterialApp(
          localizationsDelegates: const [
            S.delegate,
            GlobalMaterialLocalizations.delegate,
            GlobalWidgetsLocalizations.delegate,
          ],
          supportedLocales: S.delegate.supportedLocales,
          home: Scaffold(body: screen),
        );
    await tester.pumpWidget(app(const AppUpdateCheck(child: Text('login'))));
    final restart = find.text(S.current.restartToUpdate);
    tester
        .state<AppUpdateCheckState>(find.byType(AppUpdateCheck))
        .offerRestart();
    await tester.pump();
    expect(restart, findsOneWidget);

    // The login gives way to the home, a screen of its own.
    await tester.pumpWidget(app(const SizedBox.shrink()));
    await tester.pumpWidget(app(const AppUpdateCheck(child: Text('home'))));
    expect(find.text('home'), findsOneWidget);
    expect(restart, findsOneWidget);
  });

  testWidgets('the restart offer stays on the home screen, never over a form',
      (tester) async {
    AppUpdateCheck.resetForTest();
    addTearDown(AppUpdateCheck.resetForTest);
    final navigator = GlobalKey<NavigatorState>();
    await tester.pumpWidget(
      MaterialApp(
        navigatorKey: navigator,
        localizationsDelegates: const [
          S.delegate,
          GlobalMaterialLocalizations.delegate,
          GlobalWidgetsLocalizations.delegate,
        ],
        supportedLocales: S.delegate.supportedLocales,
        home: const Scaffold(body: AppUpdateCheck(child: Text('home'))),
      ),
    );
    final restart = find.text(S.current.restartToUpdate);
    expect(restart, findsNothing);

    tester
        .state<AppUpdateCheckState>(find.byType(AppUpdateCheck))
        .offerRestart();
    await tester.pump();
    expect(restart, findsOneWidget);
    expect(find.text('home'), findsOneWidget);

    navigator.currentState!.push(MaterialPageRoute<void>(
      builder: (_) => const Scaffold(body: Text('form')),
    ));
    await tester.pumpAndSettle();
    expect(find.text('form'), findsOneWidget);
    expect(restart, findsNothing,
        reason: 'restarting drops what an open form has not saved');

    navigator.currentState!.pop();
    await tester.pumpAndSettle();
    expect(restart, findsOneWidget);
  });
}

/// No session: the login screen.
class _SignedOut extends ChangeNotifier implements AuthManager {
  @override
  bool get practiceDayEnded => false;

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

const _requiredUpdateInfo = {
  'updateAvailability': 2,
  'immediateAllowed': true,
  'flexibleAllowed': true,
  'installStatus': 0,
  'packageName': 'org.datarun.app',
  'updatePriority': requiredUpdatePriority,
  'availableVersionCode': 100,
  'clientVersionStalenessDays': 1,
};
