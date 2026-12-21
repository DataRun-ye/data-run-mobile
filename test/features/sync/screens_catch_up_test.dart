import 'package:datarunmobile/core/auth/session_operation_tracker.dart';
import 'package:datarunmobile/core/settings/app_settings.dart';
import 'package:datarunmobile/core/sync/model/sync_config.dart';
import 'package:datarunmobile/core/sync/model/sync_progress_event.dart';
import 'package:datarunmobile/core/sync/sync_logger.dart';
import 'package:datarunmobile/core/sync/sync_metadata_repository.dart';
import 'package:datarunmobile/core/sync_manager/sync_manager.dart';
import 'package:datarunmobile/database/app_database.dart';
import 'package:datarunmobile/datasource/abstract_datasource.dart';
import 'package:datarunmobile/di/injection.dart';
import 'package:datarunmobile/features/activity_forms/application/current_activity.dart';
import 'package:datarunmobile/features/assignment/presentation/assignment_screen.dart';
import 'package:datarunmobile/features/home/presentation/home_wrapper_page.dart';
import 'package:datarunmobile/generated/l10n.dart';
import 'package:drift/drift.dart' show Insertable, Value;
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../support/records_harness.dart';

/// After a sync run behind the screens, the home and the place list read
/// again what it stored, once they show; the place list keeps its page.
/// Every activity, place and team is invented.
void main() {
  late AppDatabase db;
  late SyncManager sync;

  /// What the run stores: a stand-in for the sync's resources.
  late Future<void> Function() stores;

  setUp(() async {
    await appLocator.reset();
    SharedPreferences.setMockInitialValues({});
    db = AppDatabase(executor: NativeDatabase.memory(), userId: 'test-user');
    await registerRecordsServices(db);
    final prefs = await SharedPreferences.getInstance();
    stores = () async {};
    sync = SyncManager(
      operationTracker: SessionOperationTracker(),
      settings: _NoSettings(),
      metadata: SyncMetadataRepository.forSession(prefs, () => testSession),
      resources: [_Stores(() => stores())],
    );
    appLocator
      ..unregister<SyncManager>()
      ..registerSingleton<SyncManager>(sync)
      ..registerSingleton<CurrentActivityStore>(
          CurrentActivityStore.forSession(prefs, () => testSession));
    await db
        .into(db.projects)
        .insert(ProjectsCompanion.insert(id: 'project-1', name: 'Project'));
  });

  tearDown(() async {
    await db.close();
    await appLocator.reset();
  });

  Future<void> run(WidgetTester tester) async {
    await tester.runAsync(sync.syncAll);
    for (var i = 0; i < 4; i++) {
      await tester.runAsync(() => Future<void>.delayed(Duration.zero));
      await tester.pump();
    }
  }

  Future<void> activityGranted(String id, String name) async {
    await db.into(db.activities).insert(
        ActivitiesCompanion.insert(id: id, name: name, project: 'project-1'));
    await storeTestForm(db, 'form-1',
        label: 'Visits',
        sections: [testSection('main')],
        fields: [testField('cnt01', 'count', 'Integer', 'main', 'Count')]);
    await storeTestAssignment(db,
        assignment: 'a-1', orgUnit: 'ou-1', activity: id);
    await grantTestForm(db, 'form-1', ['a-1']);
  }

  testWidgets('after a run that stores an activity, the home shows it',
      (tester) async {
    await pumpRecordsScreen(tester, const HomeWrapperPage(),
        locale: const Locale('ar'), screen: const Size(360, 640));
    expect(find.text(S.current.noActivitiesYet), findsOneWidget);

    stores = () => activityGranted(testActivity, 'المسح');
    await run(tester);
    await tester.pumpAndSettle();

    expect(find.text('المسح'), findsOneWidget);
    expect(find.text('Visits'), findsOneWidget);
    await unmountRecordsScreen(tester);
  });

  testWidgets(
      'the server\'s home at "places", stored by a run behind the home, '
      'applies when the home is next created: the place list never opens '
      'over the person\'s work', (tester) async {
    await tester.runAsync(() => activityGranted(testActivity, 'المسح'));
    await pumpRecordsScreen(tester, const HomeWrapperPage(),
        locale: const Locale('ar'), screen: const Size(360, 640));
    expect(find.text('المسح'), findsOneWidget);

    stores = () => keepTestSettings({'home': 'places'});
    await run(tester);
    await tester.pumpAndSettle();

    expect(find.byType(AssignmentScreen), findsNothing);
    expect(find.text('Visits'), findsOneWidget, reason: 'still the forms');

    // The home created again (the next start, or after the sync screen):
    // the setting applies.
    await tester.pumpWidget(const SizedBox());
    await pumpRecordsScreen(tester, const HomeWrapperPage(),
        locale: const Locale('ar'), screen: const Size(360, 640));
    await tester.pumpAndSettle();
    expect(find.byType(AssignmentScreen), findsOneWidget);
    await unmountRecordsScreen(tester);
  });

  testWidgets(
      'the home under another screen reads again once it shows, not before',
      (tester) async {
    await pumpRecordsScreen(tester, const HomeWrapperPage(),
        locale: const Locale('ar'), screen: const Size(360, 640));
    final navigator = tester.state<NavigatorState>(find.byType(Navigator));
    navigator.push(MaterialPageRoute<void>(
        builder: (_) => const Scaffold(body: Text('over the home'))));
    await tester.pumpAndSettle();

    stores = () => activityGranted(testActivity, 'المسح');
    await run(tester);
    expect(find.text('المسح', skipOffstage: false), findsNothing,
        reason: 'covered, the home has not read again');
    navigator.pop();
    await tester.pumpAndSettle();
    await tester.runAsync(() => Future<void>.delayed(Duration.zero));
    await tester.pumpAndSettle();

    expect(find.text('المسح'), findsOneWidget);
    await unmountRecordsScreen(tester);
  });

  testWidgets(
      'after a run that disables a place, the place list hides it, on the '
      'page it showed', (tester) async {
    await db.into(db.activities).insert(ActivitiesCompanion.insert(
        id: testActivity, name: 'المسح', project: 'project-1'));
    String code(int i) => '0${(100 + i).toString()}';
    for (var i = 0; i < 45; i++) {
      await storeTestAssignment(db,
          assignment: 'a-${code(i)}',
          orgUnit: 'ou-${code(i)}',
          orgUnitName: 'Place ${code(i)}',
          orgUnitCode: code(i));
    }
    await pumpRecordsScreen(
        tester, const AssignmentScreen(activityId: testActivity),
        locale: const Locale('en'), screen: const Size(800, 1600));
    await tester.tap(find.byIcon(Icons.chevron_right));
    await tester.pumpAndSettle();
    expect(find.textContaining('0125'), findsOneWidget, reason: 'page 2');

    stores = () => (db.update(db.assignments)
          ..where((a) => a.id.equals('a-0125')))
        .write(const AssignmentsCompanion(disabled: Value(true)));
    await run(tester);
    await tester.pumpAndSettle();

    expect(find.textContaining('0125'), findsNothing, reason: 'disabled');
    expect(find.textContaining('0126'), findsOneWidget, reason: 'still page 2');
    expect(find.textContaining('0100'), findsNothing,
        reason: 'not back to page 1');
    await unmountRecordsScreen(tester);
  });
}

/// A resource that stores [store] when the run asks for it.
class _Stores extends AbstractDatasource<dynamic> {
  _Stores(this.store);

  final Future<void> Function() store;

  @override
  String get resourceName => 'assignments';

  @override
  Future<List<Insertable<dynamic>>> syncWithRemote({
    SyncConfig? options,
    ProgressCallback? progressCallback,
    bool Function()? isCancelled,
  }) async {
    await store();
    progressCallback?.call(const SyncProgressEvent(
      resourceName: 'assignments',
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
