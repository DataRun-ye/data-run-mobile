import 'package:datarunmobile/app/di/injection.dart';
import 'package:datarunmobile/database/app_database.dart';
import 'package:datarunmobile/database/shared/submission_status.dart';
import 'package:datarunmobile/features/sync_badges/sync_status_badges_view.dart';
import 'package:datarunmobile/generated/l10n.dart';
import 'package:drift/drift.dart' show Value;
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  late AppDatabase db;

  setUp(() async {
    await appLocator.reset();
    // A state icon names its state in the person's language.
    await S.load(const Locale('en'));
    db = AppDatabase(
      executor: NativeDatabase.memory(),
      userId: 'test-user',
    );
    appLocator.registerSingleton<AppDatabase>(db);
  });

  tearDown(() async {
    await db.close();
    await appLocator.reset();
  });

  testWidgets('keeps the loading badge within the action row height',
      (tester) async {
    await tester.pumpWidget(
      const ProviderScope(
        child: MaterialApp(
          home: Scaffold(
            body: SyncStatusBadgesView(formId: 'form-1'),
          ),
        ),
      ),
    );

    final loading = find.byKey(
      const ValueKey('sync-status-badges-loading'),
    );
    expect(loading, findsOneWidget);
    expect(tester.getSize(loading), const Size.square(24));

    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump(const Duration(milliseconds: 1));
    await tester.pump();
  });

  testWidgets('renders live submission status counts from the scoped database',
      (tester) async {
    await db.into(db.dataInstances).insert(
          DataInstancesCompanion.insert(
            id: 'submission-1',
            formTemplate: 'form-1',
            templateVersion: 'version-1',
            syncState: InstanceSyncStatus.finalized,
            isToUpdate: false,
          ),
        );

    await tester.pumpWidget(
      const ProviderScope(
        child: MaterialApp(
          home: Scaffold(
            body: SyncStatusBadgesView(formId: 'form-1'),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.byIcon(Icons.cloud_upload), findsOneWidget);
    expect(find.text('1'), findsOneWidget);

    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump(const Duration(milliseconds: 1));
    await tester.pump();
  });
  testWidgets(
      'an assignment\'s badges come from one statement for its activity, '
      'in display order, without deleted records', (tester) async {
    Future<void> record(String id, String assignment, InstanceSyncStatus state,
            {bool deleted = false}) =>
        db.into(db.dataInstances).insert(DataInstancesCompanion.insert(
              id: id,
              formTemplate: 'form-1',
              templateVersion: 'version-1',
              assignment: Value(assignment),
              syncState: state,
              isToUpdate: state == InstanceSyncStatus.synced,
              deleted: Value(deleted),
            ));
    await tester.runAsync(() async {
      for (final (id, activity) in [
        ('a-1', 'activity-1'),
        ('a-2', 'activity-1'),
        ('a-3', 'activity-2'),
      ]) {
        await db.into(db.assignments).insert(AssignmentsCompanion.insert(
              id: id,
              activity: activity,
              team: 'team-1',
              orgUnit: 'ou-$id',
              syncState: InstanceSyncStatus.synced,
            ));
      }
      await record('s1', 'a-1', InstanceSyncStatus.synced);
      await record('s2', 'a-1', InstanceSyncStatus.synced);
      await record('r1', 'a-1', InstanceSyncStatus.refused);
      await record('d1', 'a-1', InstanceSyncStatus.draft);
      await record('d2', 'a-1', InstanceSyncStatus.draft, deleted: true);
      await record('f1', 'a-2', InstanceSyncStatus.finalized);
      await record('x1', 'a-3', InstanceSyncStatus.syncFailed);
    });

    await tester.pumpWidget(
      const ProviderScope(
        child: MaterialApp(
          home: Scaffold(
            body: Column(children: [
              AssignmentSyncStatusBadges(
                  key: ValueKey('a-1'),
                  activityId: 'activity-1',
                  assignmentId: 'a-1'),
              AssignmentSyncStatusBadges(
                  key: ValueKey('a-2'),
                  activityId: 'activity-1',
                  assignmentId: 'a-2'),
            ]),
          ),
        ),
      ),
    );
    for (var i = 0; i < 4; i++) {
      await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 10)));
      await tester.pump();
    }

    List<IconData?> iconsOf(String assignment) => tester
        .widgetList<Icon>(find.descendant(
            of: find.byKey(ValueKey(assignment)), matching: find.byType(Icon)))
        .map((icon) => icon.icon)
        .toList();
    List<String?> countsOf(String assignment) => tester
        .widgetList<Text>(find.descendant(
            of: find.byKey(ValueKey(assignment)), matching: find.byType(Text)))
        .map((text) => text.data)
        .toList();

    // Draft, refused, sent: the deleted draft is not counted.
    expect(iconsOf('a-1'), [Icons.edit_note, Icons.block, Icons.cloud_done]);
    expect(countsOf('a-1'), ['1', '1', '2']);
    expect(iconsOf('a-2'), [Icons.cloud_upload]);
    expect(find.byIcon(Icons.error), findsNothing,
        reason: 'another activity\'s record');

    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump(const Duration(milliseconds: 1));
    await tester.pump();
  });
}
