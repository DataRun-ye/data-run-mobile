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
import 'package:drift/drift.dart' show Insertable;
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart' show RenderParagraph;
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../support/app_theme.dart';
import '../../support/real_fonts.dart';
import '../../support/records_harness.dart';

/// The home says the phone's data is old when its last complete sync is
/// older than twice the server's interval (48 hours by default), whatever
/// the cause; one failed run is the drawer's to say, with its next step.
/// Every name is invented.
void main() {
  late AppDatabase db;
  late SharedPreferences prefs;
  late SyncManager sync;
  late bool fails;

  setUp(() async {
    await appLocator.reset();
    SharedPreferences.setMockInitialValues({});
    db = AppDatabase(executor: NativeDatabase.memory(), userId: 'test-user');
    await registerRecordsServices(db);
    prefs = await SharedPreferences.getInstance();
    fails = false;
    final metadata =
        SyncMetadataRepository.forSession(prefs, () => testSession);
    sync = SyncManager(
      operationTracker: SessionOperationTracker(),
      settings: _NoSettings(),
      metadata: metadata,
      resources: [
        _Resource('projects', () => false),
        _Resource('referenceEntries', () => fails),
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
    await db.close();
    await appLocator.reset();
  });

  Future<void> lastCompleteAgo(Duration ago) => Future.wait([
        prefs.setBool(
            '${SyncMetadataRepository.SYNC_DONE}:${testSession.localId}', true),
        prefs.setInt(
            '${SyncMetadataRepository.LAST_SYNC_TIME}:${testSession.localId}',
            DateTime.now().subtract(ago).millisecondsSinceEpoch),
      ]);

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
    for (var i = 0; i < 6; i++) {
      await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 20)));
      await tester.pump(const Duration(milliseconds: 100));
    }
  }

  Future<void> run(WidgetTester tester) async {
    await tester.runAsync(sync.syncAll);
    await tester.pump(const Duration(seconds: 1));
  }

  final line = find.byKey(const ValueKey('phone-data-old'));

  testWidgets(
      'the last complete sync two days and more ago: the home says the '
      'phone\'s data is old, with «زامن الآن»; a run that completes removes '
      'it', (tester) async {
    await tester.runAsync(() => lastCompleteAgo(const Duration(hours: 50)));
    await openHome(tester);

    expect(find.text('لم تُحدَّث بيانات الهاتف منذ يومين'), findsOneWidget);
    expect(find.descendant(of: line, matching: find.text('زامن الآن')),
        findsOneWidget);
    expect(find.text('زيارة المتابعة'), findsOneWidget,
        reason: 'the forms under it');

    await run(tester);
    expect(line, findsNothing);
    await unmountRecordsScreen(tester);
  });

  testWidgets('within twice the interval: nothing', (tester) async {
    await tester.runAsync(() => lastCompleteAgo(const Duration(hours: 47)));
    await openHome(tester);

    expect(line, findsNothing);
    await unmountRecordsScreen(tester);
  });

  testWidgets('the server\'s interval at 6 hours: old after 12 hours, in hours',
      (tester) async {
    await tester.runAsync(() async {
      await keepTestSettings({'syncIntervalHours': 6});
      await lastCompleteAgo(const Duration(hours: 13, minutes: 5));
    });
    await openHome(tester);

    expect(find.text('لم تُحدَّث بيانات الهاتف منذ 13 ساعةً'), findsOneWidget);
    await unmountRecordsScreen(tester);
  });

  testWidgets(
      'one resource that keeps failing while the others sync: the home says '
      'the update is incomplete, not that nothing synced', (tester) async {
    await tester.runAsync(() => lastCompleteAgo(const Duration(days: 3)));
    fails = true;
    await openHome(tester);
    await run(tester);

    expect(
        find.text('لم يكتمل تحديث بيانات الهاتف منذ 3 أيام'), findsOneWidget);
    await unmountRecordsScreen(tester);
  });

  for (final (brightness, scale) in [
    (Brightness.light, 1.0),
    (Brightness.dark, 1.0),
    (Brightness.light, 2.0),
  ]) {
    testWidgets(
        'at 360 dp, ${brightness.name}, text $scale: the line whole, 4.5:1 '
        'or more on its fill, quieter than an error, the forms on screen',
        (tester) async {
      await tester.runAsync(() => lastCompleteAgo(const Duration(days: 4)));
      await openHome(tester, brightness: brightness, scale: scale);

      final text = find.text('لم تُحدَّث بيانات الهاتف منذ 4 أيام');
      final paragraph = tester.renderObject<RenderParagraph>(text);
      expect(paragraph.didExceedMaxLines, isFalse);
      final cs = appTheme(brightness: brightness).colorScheme;
      final card = tester.widget<Card>(line);
      expect(card.color, cs.surfaceContainerHigh);
      expect(contrastRatio(paragraph.text.style!.color!, card.color!),
          greaterThanOrEqualTo(4.5));
      expect(
          tester.getBottomLeft(find.text('زيارة المتابعة')).dy, lessThan(640));
      expect(tester.takeException(), isNull);
      await unmountRecordsScreen(tester);
    });
  }

  testWidgets(
      'the drawer\'s «لم تكتمل آخر مزامنة» names the next step: it retries by '
      'itself, or a tap syncs now', (tester) async {
    await tester.runAsync(() => lastCompleteAgo(const Duration(hours: 3)));
    fails = true;
    await openHome(tester);
    await run(tester);
    await tester.tap(find.byType(DrawerButton));
    for (var i = 0; i < 6; i++) {
      await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 20)));
      await tester.pump(const Duration(milliseconds: 100));
    }

    final item = find.byKey(const ValueKey('drawer-sync'));
    expect(
        find.descendant(
            of: item,
            matching: find.text('تُعاد تلقائيًا، أو اضغط للمزامنة الآن')),
        findsOneWidget);
    await unmountRecordsScreen(tester);
  });
}

class _Resource extends AbstractDatasource<dynamic> {
  _Resource(this.resourceName, this.fails);

  @override
  final String resourceName;
  final bool Function() fails;

  @override
  Future<List<Insertable<dynamic>>> syncWithRemote({
    SyncConfig? options,
    ProgressCallback? progressCallback,
    bool Function()? isCancelled,
  }) async {
    progressCallback?.call(SyncProgressEvent(
      resourceName: resourceName,
      syncProgressState:
          fails() ? SyncProgressState.FAILED : SyncProgressState.SUCCEEDED,
      message: 'done',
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
