import 'package:datarunmobile/core/http/server_clock.dart';
import 'package:datarunmobile/core/settings/app_settings.dart';
import 'package:datarunmobile/core/sync/model/sync_progress_event.dart';
import 'package:datarunmobile/core/sync_manager/sync_progress_global_state.dart';
import 'package:datarunmobile/core/util/contrast.dart';
import 'package:datarunmobile/database/app_database.dart';
import 'package:datarunmobile/di/injection.dart';
import 'package:datarunmobile/features/activity_forms/application/current_activity.dart';
import 'package:datarunmobile/features/home/presentation/home_wrapper_page.dart';
import 'package:datarunmobile/features/sync/application/sync_resources.controller.dart';
import 'package:datarunmobile/features/sync/presentation/sync_resources_view.dart';
import 'package:datarunmobile/generated/l10n.dart';
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart' show RenderParagraph;
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../support/app_theme.dart';
import '../../support/real_fonts.dart';
import '../../support/records_harness.dart';

/// The phone clock's warning is on the home, from the server's latest
/// answer (any sync's, any send's), since a sync no longer needs its
/// screen; the sync screen no longer shows it. Every name is invented.
void main() {
  late AppDatabase db;

  setUp(() async {
    await appLocator.reset();
    SharedPreferences.setMockInitialValues({});
    db = AppDatabase(executor: NativeDatabase.memory(), userId: 'test-user');
    await registerRecordsServices(db);
    final prefs = await SharedPreferences.getInstance();
    appLocator.registerSingleton<CurrentActivityStore>(
        CurrentActivityStore.forSession(prefs, () => testSession));
    await db
        .into(db.projects)
        .insert(ProjectsCompanion.insert(id: 'project-1', name: 'Project'));
    await db.into(db.activities).insert(ActivitiesCompanion.insert(
        id: testActivity, name: 'المسح', project: 'project-1'));
    await storeTestForm(db, 'form-1',
        label: 'زيارة المتابعة',
        sections: [testSection('main')],
        fields: [testField('cnt01', 'count', 'Integer', 'main', 'العدد')]);
    await storeTestAssignment(db, assignment: 'a-1', orgUnit: 'ou-1');
    await grantTestForm(db, 'form-1', ['a-1']);
  });

  tearDown(() async {
    ServerClock.instance.skew.value = null;
    await db.close();
    await appLocator.reset();
  });

  Future<void> openHome(WidgetTester tester,
      {Brightness brightness = Brightness.light,
      double scale = 1,
      Size screen = const Size(360, 640)}) async {
    await tester.runAsync(loadRealFonts);
    tester.platformDispatcher.textScaleFactorTestValue = scale;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    await pumpRecordsScreen(tester, const HomeWrapperPage(),
        locale: const Locale('ar'),
        screen: screen,
        theme: withRealFonts(appTheme(brightness: brightness)),
        settle: false);
    for (var i = 0; i < 4; i++) {
      await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 20)));
      await tester.pump(const Duration(milliseconds: 100));
    }
  }

  final warning = find.byKey(const ValueKey('phone-clock-warning'));

  testWidgets(
      'the server finds the phone two days off: the home says so, with the '
      'two times and the next step', (tester) async {
    ServerClock.instance.skew.value = const Duration(days: 2);
    await openHome(tester);

    expect(find.text(S.current.phoneClockWrongTitle), findsOneWidget);
    expect(find.text(S.current.phoneClockWrongStep), findsOneWidget);
    expect(find.textContaining('الخادم'), findsOneWidget);
    expect(find.text('زيارة المتابعة'), findsOneWidget,
        reason: 'the forms still under it');
    await unmountRecordsScreen(tester);
  });

  testWidgets(
      'each time is one left-to-right unit in the Arabic sentence, its date '
      'and time together', (tester) async {
    ServerClock.instance.skew.value = const Duration(days: 2);
    await openHome(tester);

    final times = tester.widget<Text>(find.textContaining('الخادم')).data!;
    final isolated = RegExp('\u2066([^\u2069]*)\u2069').allMatches(times);
    expect(isolated, hasLength(2), reason: times);
    for (final time in isolated) {
      expect(
          time.group(1), matches(RegExp(r'^\d{4}-\d\d-\d\d\u00A0\d\d:\d\d$')));
    }
    await unmountRecordsScreen(tester);
  });

  testWidgets('a clock within the hour: no warning', (tester) async {
    ServerClock.instance.skew.value = const Duration(minutes: 20);
    await openHome(tester);

    expect(warning, findsNothing);
    await unmountRecordsScreen(tester);
  });

  testWidgets(
      'the warning comes as soon as an answer finds the clock wrong, and goes '
      'when one finds it right', (tester) async {
    await openHome(tester);
    expect(warning, findsNothing);

    ServerClock.instance.skew.value = const Duration(hours: -5);
    await tester.pump();
    expect(warning, findsOneWidget);

    ServerClock.instance.skew.value = const Duration(seconds: 3);
    await tester.pump();
    expect(warning, findsNothing);
    await unmountRecordsScreen(tester);
  });

  for (final (brightness, scale) in [
    (Brightness.light, 1.0),
    (Brightness.dark, 1.0),
    (Brightness.light, 2.0),
  ]) {
    testWidgets(
        'at 360 dp, ${brightness.name}, text $scale: the warning whole, '
        '4.5:1 or more on its card, and the forms still on screen',
        (tester) async {
      ServerClock.instance.skew.value = const Duration(days: 2);
      await openHome(tester, brightness: brightness, scale: scale);

      final cs = appTheme(brightness: brightness).colorScheme;
      for (final text in [
        find.text(S.current.phoneClockWrongTitle),
        find.text(S.current.phoneClockWrongStep),
      ]) {
        final paragraph = tester.renderObject<RenderParagraph>(text);
        expect(paragraph.didExceedMaxLines, isFalse);
        expect(contrastRatio(paragraph.text.style!.color!, cs.errorContainer),
            greaterThanOrEqualTo(4.5));
      }
      final area = tester.getSize(warning);
      final bar = tester.getSize(find.byType(AppBar)).height;
      expect(area.height, lessThanOrEqualTo((640 - bar) * 0.4));
      expect(find.text('زيارة المتابعة'), findsOneWidget);
      expect(tester.takeException(), isNull);
      await unmountRecordsScreen(tester);
    });
  }

  testWidgets(
      'on a short screen at text 2.0 the warning takes at most 40 % of the '
      'home, and scrolls to its end', (tester) async {
    ServerClock.instance.skew.value = const Duration(days: 2);
    await openHome(tester, scale: 2, screen: const Size(360, 480));

    final area = tester.getSize(warning);
    final bar = tester.getSize(find.byType(AppBar)).height;
    expect(area.height, lessThanOrEqualTo((480 - bar) * 0.4));
    expect(find.text(S.current.phoneClockWrongTitle).hitTestable(),
        findsOneWidget);
    await tester.drag(
        find.descendant(
            of: warning, matching: find.byType(SingleChildScrollView)),
        const Offset(0, -300));
    await tester.pump();
    expect(find.textContaining('الخادم').hitTestable(), findsOneWidget,
        reason: 'the times, last, scroll into view');
    expect(tester.takeException(), isNull);
    await unmountRecordsScreen(tester);
  });

  Future<void> leaveAndReturn(WidgetTester tester) async {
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
    for (var i = 0; i < 4; i++) {
      await tester.runAsync(() => Future<void>.delayed(Duration.zero));
      await tester.pump();
    }
  }

  testWidgets(
      'the person corrects the clock in the phone\'s settings and returns: '
      'the warning asks the server again, whose answer clears it',
      (tester) async {
    final server = _Server(
        () => ServerClock.instance.skew.value = const Duration(seconds: 2));
    appLocator.registerSingleton<AppSettingsReader>(server);
    ServerClock.instance.skew.value = const Duration(days: 2);
    await openHome(tester);
    expect(warning, findsOneWidget);

    await leaveAndReturn(tester);

    expect(server.asked, 1);
    expect(warning, findsNothing);
    await unmountRecordsScreen(tester);
  });

  testWidgets('the clock right, returning asks the server nothing',
      (tester) async {
    final server = _Server(() {});
    appLocator.registerSingleton<AppSettingsReader>(server);
    await openHome(tester);

    await leaveAndReturn(tester);

    expect(server.asked, 0);
    await unmountRecordsScreen(tester);
  });

  testWidgets('the sync screen no longer says it', (tester) async {
    ServerClock.instance.skew.value = const Duration(days: 2);
    await pumpRecordsScreen(tester, const SyncResourcesView(),
        locale: const Locale('ar'),
        screen: const Size(360, 640),
        settle: false,
        overrides: [
          syncResourcesControllerProvider.overrideWith(_Completed.new),
        ]);
    await tester.pump(const Duration(seconds: 1));

    expect(find.text(S.current.phoneClockWrongTitle), findsNothing);
    expect(find.textContaining('الخادم'), findsNothing);
    await unmountRecordsScreen(tester);
  });
}

/// A sync that has completed.
class _Completed extends SyncResourcesController {
  @override
  SyncResourcesState build() => SyncResourcesState(
        globalState: SyncProgressGlobalState(
          overallPercentage: 100,
          overallState: SyncProgressState.SUCCEEDED,
          totalResources: 1,
          completedResources: 1,
          completed: true,
        ),
      );

  @override
  Future<void> triggerSync() async {}
}

/// The server's settings read, whose answer (as any) records the server's
/// time: [answer] stands for that.
class _Server implements AppSettingsReader {
  _Server(this.answer);

  final void Function() answer;
  var asked = 0;

  @override
  Future<void> refresh() async {
    asked++;
    answer();
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}
