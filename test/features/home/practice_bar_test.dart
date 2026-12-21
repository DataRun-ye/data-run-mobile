import 'package:datarunmobile/core/auth/auth_manager.dart';
import 'package:datarunmobile/core/user_session/user_session.dart';
import 'package:datarunmobile/di/injection.dart';
import 'package:datarunmobile/features/home/presentation/practice_bar.dart';
import 'package:datarunmobile/generated/l10n.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';

/// The practice mark is a full-width bar inside the app, below the system
/// status bar: the corner ribbon it replaces was small and, because the app
/// draws edge to edge, painted over the status bar's clock.
void main() {
  const statusBarHeight = 24.0;
  late _FakeAuthManager authManager;

  setUp(() {
    authManager = _FakeAuthManager();
    appLocator.registerSingleton<AuthManager>(authManager);
  });

  tearDown(() async {
    await appLocator.reset();
  });

  Future<void> pumpApp(
    WidgetTester tester, {
    required Locale locale,
    Size size = const Size(400, 800),
    double textScale = 1,
  }) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = size;
    tester.view.padding = const FakeViewPadding(top: statusBarHeight);
    tester.platformDispatcher.textScaleFactorTestValue = textScale;
    addTearDown(tester.view.reset);
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    final navigatorKey = GlobalKey<NavigatorState>();
    await tester.pumpWidget(MaterialApp(
      navigatorKey: navigatorKey,
      debugShowCheckedModeBanner: false,
      localizationsDelegates: const [
        S.delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      supportedLocales: S.delegate.supportedLocales,
      locale: locale,
      builder: (context, child) =>
          PracticeBar(navigatorKey: navigatorKey, child: child!),
      home: Scaffold(
        appBar: AppBar(title: const Text('Home')),
        body: const SizedBox.expand(),
      ),
    ));
    await tester.pumpAndSettle();
  }

  testWidgets('a practice session shows a full-width bar below the status bar',
      (tester) async {
    authManager.session = _session.asPractice();
    await pumpApp(tester, locale: const Locale('ar'));

    final bar = find.byKey(practiceBarKey);
    expect(bar, findsOneWidget);
    expect(find.byType(Banner), findsNothing);
    expect(find.textContaining('وضع التدريب'), findsOneWidget,
        reason: 'Arabic first: field users read Arabic');

    final barRect = tester.getRect(bar);
    expect(barRect.top, statusBarHeight,
        reason: 'never drawn over the status bar');
    expect(barRect.width, 400);
    expect(barRect.height, greaterThanOrEqualTo(32));

    final appBarRect = tester.getRect(find.byType(AppBar));
    expect(appBarRect.top, barRect.bottom,
        reason: 'the screen starts below the bar, not under it');
  });

  testWidgets('the bar is in English when the app is', (tester) async {
    authManager.session = _session.asPractice();
    await pumpApp(tester, locale: const Locale('en'));

    expect(find.textContaining('PRACTICE'), findsOneWidget);
  });

  testWidgets('a real session shows no bar and keeps the screen as it was',
      (tester) async {
    authManager.session = _session;
    await pumpApp(tester, locale: const Locale('ar'));

    expect(find.byKey(practiceBarKey), findsNothing);
    expect(find.byType(Banner), findsNothing);
    expect(tester.getRect(find.byType(AppBar)).top, 0,
        reason: 'the app bar still reaches under the status bar');
  });

  testWidgets('the bar appears and goes with the practice session',
      (tester) async {
    authManager.session = _session;
    await pumpApp(tester, locale: const Locale('ar'));
    expect(find.byKey(practiceBarKey), findsNothing);

    authManager
      ..session = _session.asPractice()
      ..notify();
    await tester.pumpAndSettle();
    expect(find.byKey(practiceBarKey), findsOneWidget);

    authManager
      ..session = null
      ..notify();
    await tester.pumpAndSettle();
    expect(find.byKey(practiceBarKey), findsNothing);
  });

  group('"end training" on the bar', () {
    testWidgets('fits the bar at 320 dp, in Arabic and English, at 1.3x text',
        (tester) async {
      authManager.session = _session.asPractice();
      for (final locale in const [Locale('ar'), Locale('en')]) {
        for (final textScale in const [1.0, 1.3]) {
          await pumpApp(tester,
              locale: locale, size: const Size(320, 640), textScale: textScale);
          expect(tester.takeException(), isNull,
              reason: 'no overflow: $locale at ${textScale}x');

          final bar = tester.getRect(find.byKey(practiceBarKey));
          final button = tester.getRect(find.byKey(endPracticeButtonKey));
          expect(bar.width, 320);
          expect(
              bar.contains(button.topLeft) && bar.contains(button.bottomRight),
              isTrue,
              reason: 'the button sits inside the bar: $locale ${textScale}x');
          expect(button.height, greaterThanOrEqualTo(36),
              reason: 'large enough to tap');
          expect(
              find.textContaining(
                  locale.languageCode == 'ar' ? 'وضع التدريب' : 'PRACTICE'),
              findsOneWidget,
              reason: 'the bar still says what it is');
        }
      }
    });

    testWidgets('asks in Arabic first, and nothing is deleted on cancel',
        (tester) async {
      authManager.session = _session.asPractice();
      await pumpApp(tester,
          locale: const Locale('ar'), size: const Size(320, 640));

      expect(
          find.descendant(
              of: find.byKey(endPracticeButtonKey),
              matching: find.text('إنهاء التدريب')),
          findsOneWidget);
      await tester.tap(find.byKey(endPracticeButtonKey));
      await tester.pumpAndSettle();

      expect(find.byType(AlertDialog), findsOneWidget);
      expect(find.text('إنهاء التدريب؟'), findsOneWidget);
      expect(
          find.text('سيُحذف من هذا الهاتف كل ما سُجّل في التدريب، '
              'ولا يمكن استرجاعه. عملك الفعلي لا يتأثر.'),
          findsOneWidget,
          reason: 'the whole warning shows, nothing cut');
      expect(tester.takeException(), isNull);

      await tester.tap(find.text('إلغاء'));
      await tester.pumpAndSettle();
      expect(find.byType(AlertDialog), findsNothing);
      expect(authManager.leavePracticeCalls, 0);
    });

    testWidgets('ends practice once it is confirmed', (tester) async {
      authManager.session = _session.asPractice();
      await pumpApp(tester, locale: const Locale('ar'));

      await tester.tap(find.byKey(endPracticeButtonKey));
      await tester.pumpAndSettle();
      await tester.tap(find.descendant(
          of: find.byType(AlertDialog), matching: find.text('إنهاء التدريب')));
      await tester.pumpAndSettle();

      expect(authManager.leavePracticeCalls, 1);
      expect(find.byType(AlertDialog), findsNothing);
      expect(find.byKey(practiceBarKey), findsNothing,
          reason: 'practice ended, so the bar goes');
    });
  });

  group('the practice day also ends at midnight while the app stays open', () {
    late DateTime now;

    Future<void> pumpBar(WidgetTester tester) async {
      final navigatorKey = GlobalKey<NavigatorState>();
      await tester.pumpWidget(MaterialApp(
        navigatorKey: navigatorKey,
        debugShowCheckedModeBanner: false,
        localizationsDelegates: const [
          S.delegate,
          GlobalMaterialLocalizations.delegate,
          GlobalWidgetsLocalizations.delegate,
          GlobalCupertinoLocalizations.delegate,
        ],
        supportedLocales: S.delegate.supportedLocales,
        locale: const Locale('ar'),
        builder: (context, child) => PracticeBar(
            navigatorKey: navigatorKey, clock: () => now, child: child!),
        home: const Scaffold(body: SizedBox.expand()),
      ));
    }

    /// Moves the clock and the app's timers forward together.
    Future<void> elapse(WidgetTester tester, Duration duration) async {
      now = now.add(duration);
      await tester.pump(duration);
    }

    testWidgets('the check runs at midnight, not before', (tester) async {
      now = DateTime(2026, 12, 19, 23, 59);
      authManager.session = _session.asPractice(DateTime(2026, 12, 19, 9));
      await pumpBar(tester);

      await elapse(tester, const Duration(seconds: 59));
      expect(authManager.checks, isEmpty, reason: 'still the practice day');

      await elapse(tester, const Duration(seconds: 2));
      expect(authManager.checks, hasLength(1));
      expect(authManager.checks.single.day, 20,
          reason: 'checked once the next day has begun');
    });

    testWidgets('the practice session ends at midnight and the bar goes',
        (tester) async {
      now = DateTime(2026, 12, 19, 22);
      authManager
        ..session = _session.asPractice(DateTime(2026, 12, 19, 9))
        ..endsPracticeAfterMidnight = true;
      await pumpBar(tester);
      await tester.pump();
      expect(find.byKey(practiceBarKey), findsOneWidget);

      await elapse(tester, const Duration(hours: 2, seconds: 2));
      await tester.pump();
      expect(authManager.activeUserSession, isNull);
      expect(find.byKey(practiceBarKey), findsNothing);

      await elapse(tester, const Duration(days: 1));
      expect(authManager.checks, hasLength(1),
          reason: 'no session, no further check');
    });

    testWidgets('a real session is never checked', (tester) async {
      now = DateTime(2026, 12, 19, 23, 59);
      authManager.session = _session;
      await pumpBar(tester);

      await elapse(tester, const Duration(days: 2));
      expect(authManager.checks, isEmpty);
    });

    testWidgets('practice that begins later is checked at its own midnight',
        (tester) async {
      now = DateTime(2026, 12, 19, 8);
      authManager.session = _session;
      await pumpBar(tester);

      authManager
        ..session = _session.asPractice(DateTime(2026, 12, 19, 20))
        ..notify();
      await elapse(tester, const Duration(hours: 12));
      await elapse(tester, const Duration(hours: 4, seconds: 2));
      expect(authManager.checks, hasLength(1));
      expect(authManager.checks.single.day, 20);
    });
  });
}

const _session = UserSession(
  id: 'user-1',
  username: 'trainee',
  activated: true,
  authorities: [],
  activityUIDs: [],
  userTeamsUIDs: [],
  managedTeamsUIDs: [],
  userGroupsUIDs: [],
  userFormsUIDs: [],
);

class _FakeAuthManager extends ChangeNotifier implements AuthManager {
  UserSession? session;

  @override
  UserSession? get activeUserSession => session;

  /// The times at which the bar asked whether the practice day is over.
  final checks = <DateTime>[];

  /// What [endPracticeIfDayIsOver] does, as [AuthManager] does it.
  bool endsPracticeAfterMidnight = false;

  @override
  Future<void> endPracticeIfDayIsOver([DateTime? now]) async {
    checks.add(now!);
    if (endsPracticeAfterMidnight && session?.practiceDayIsOver(now) == true) {
      session = null;
      notifyListeners();
    }
  }

  void notify() => notifyListeners();

  int leavePracticeCalls = 0;

  @override
  Future<void> leavePractice() async {
    leavePracticeCalls++;
    session = null;
    notifyListeners();
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}
