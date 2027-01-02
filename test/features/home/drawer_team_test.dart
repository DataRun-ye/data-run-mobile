import 'package:datarunmobile/core/auth/auth_manager.dart';
import 'package:datarunmobile/core/network/if_online_abstract.provider.dart';
import 'package:datarunmobile/core/user_session/user_session.dart';
import 'package:datarunmobile/data/app_about_info.provider.dart';
import 'package:datarunmobile/database/app_database.dart';
import 'package:datarunmobile/di/injection.dart';
import 'package:datarunmobile/features/home/presentation/drawer/app_drawer.dart';
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart' show RenderParagraph;
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../support/app_theme.dart';
import '../../support/real_fonts.dart';
import '../../support/records_harness.dart';

/// The drawer's header names the person and their own team, by code
/// (never another person): what the home's activity card said until
/// c43d6fc5. Every name and code is invented.
void main() {
  late AppDatabase db;

  const person = UserSession(
    id: 'user-1',
    username: '700000001',
    firstName: 'مستخدم تجريبي',
    userTeamsUIDs: ['team-own'],
  );

  setUp(() async {
    await appLocator.reset();
    SharedPreferences.setMockInitialValues({});
    db = AppDatabase(executor: NativeDatabase.memory(), userId: 'test-user');
    await registerRecordsServices(db);
    appLocator.registerSingleton<AuthManager>(_SignedIn(person));
    await storeTestTeam(db, 'team-own', code: '7');
    await storeTestTeam(db, 'team-other', code: '9');
  });

  tearDown(() async {
    await db.close();
    await appLocator.reset();
  });

  for (final scale in [1.0, 2.0]) {
    testWidgets(
        'the header names the person and their own team by code, no other '
        'team, whole at 360 dp and text $scale', (tester) async {
      await tester.runAsync(loadRealFonts);
      tester.platformDispatcher.textScaleFactorTestValue = scale;
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      await pumpRecordsScreen(
        tester,
        Scaffold(appBar: AppBar(), drawer: const AppDrawer()),
        locale: const Locale('ar'),
        screen: const Size(360, 640),
        theme: withRealFonts(appTheme()),
        settle: false,
        overrides: [
          isOnlineProvider.overrideWith((ref) => Stream.value(true)),
          appAboutInfoProvider.overrideWith((ref) async => AppAbout(
              appName: 'Datarun',
              packageName: 'org.example.datarun',
              version: '6.1.3',
              buildNumber: '60')),
        ],
      );
      await tester.tap(find.byType(DrawerButton));
      // The team is read from the database once the drawer opens.
      const ownTeam = 'الفريق \u20667\u2069';
      await pumpUntilShown(tester, find.textContaining(ownTeam));

      final header = find.byType(Drawer);
      expect(
          find.descendant(
              of: header, matching: find.textContaining('مستخدم تجريبي')),
          findsOneWidget);
      expect(
          find.descendant(of: header, matching: find.textContaining(ownTeam)),
          findsOneWidget);
      expect(find.descendant(of: header, matching: find.textContaining('9')),
          findsNothing);
      final team = tester.renderObject<RenderParagraph>(find.descendant(
          of: header, matching: find.textContaining(ownTeam)));
      expect(team.didExceedMaxLines, isFalse, reason: 'the team whole');
      expect(team.size.width + 0.5,
          greaterThanOrEqualTo(team.getMinIntrinsicWidth(double.infinity)),
          reason: 'the team whole');
      // Nothing draws over the avatar: the name and the account line lie
      // under it.
      final avatar = tester.getRect(find.byType(CircleAvatar));
      for (final line in [
        find.descendant(
            of: header, matching: find.textContaining('مستخدم تجريبي')),
        find.descendant(of: header, matching: find.textContaining(ownTeam)),
      ]) {
        expect(tester.getRect(line).overlaps(avatar), isFalse,
            reason: 'at text $scale: ${tester.getRect(line)} over $avatar');
      }
      expect(tester.takeException(), isNull);
      await unmountRecordsScreen(tester);
    });
  }

  testWidgets(
      'a person in several teams: the account line names each by its code, '
      'in the codes\' order (7, 8, 10, 70), whatever order they are stored in',
      (tester) async {
    for (final (team, code) in [
      ('team-70', '70'),
      ('team-8', '8'),
      ('team-10', '10'),
    ]) {
      await storeTestTeam(db, team, code: code);
    }
    appLocator
      ..unregister<AuthManager>()
      ..registerSingleton<AuthManager>(_SignedIn(const UserSession(
          id: 'user-3',
          username: '700000003',
          firstName: 'مستخدم تجريبي',
          userTeamsUIDs: ['team-70', 'team-8', 'team-10', 'team-own'])));
    await pumpRecordsScreen(
      tester,
      Scaffold(appBar: AppBar(), drawer: const AppDrawer()),
      locale: const Locale('ar'),
      screen: const Size(360, 640),
      settle: false,
      overrides: [
        isOnlineProvider.overrideWith((ref) => Stream.value(true)),
        appAboutInfoProvider.overrideWith((ref) async => AppAbout(
            appName: 'Datarun',
            packageName: 'org.example.datarun',
            version: '6.1.3',
            buildNumber: '60')),
      ],
    );
    await tester.tap(find.byType(DrawerButton));
    final line = find.byKey(const ValueKey('drawer-account-line'));
    await pumpUntilShown(
        tester,
        find.descendant(
            of: line, matching: find.textContaining('·'), matchRoot: true));

    expect(
        tester.widget<Text>(line).data,
        '700000003 · '
        'الفريق \u20667\u2069، الفريق \u20668\u2069، '
        'الفريق \u206610\u2069، الفريق \u206670\u2069');
    await unmountRecordsScreen(tester);
  });

  for (final firstName in ['', '   ']) {
    testWidgets(
        'a person whose first name is ${firstName.isEmpty ? 'empty' : 'blank'}: '
        'the drawer opens, its avatar and name read «-», nothing throws',
        (tester) async {
      appLocator
        ..unregister<AuthManager>()
        ..registerSingleton<AuthManager>(_SignedIn(UserSession(
            id: 'user-2',
            username: '700000002',
            firstName: firstName,
            userTeamsUIDs: const ['team-own'])));
      await pumpRecordsScreen(
        tester,
        Scaffold(appBar: AppBar(), drawer: const AppDrawer()),
        locale: const Locale('ar'),
        screen: const Size(360, 640),
        settle: false,
        overrides: [
          isOnlineProvider.overrideWith((ref) => Stream.value(true)),
          appAboutInfoProvider.overrideWith((ref) async => AppAbout(
              appName: 'Datarun',
              packageName: 'org.example.datarun',
              version: '6.1.3',
              buildNumber: '60')),
        ],
      );
      await tester.tap(find.byType(DrawerButton));
      await pumpUntilShown(
          tester, find.textContaining('700000002 · الفريق \u20667\u2069'));

      expect(tester.takeException(), isNull);
      expect(
          find.descendant(
              of: find.byType(CircleAvatar), matching: find.text('-')),
          findsOneWidget);
      expect(
          find.descendant(
              of: find.byKey(const ValueKey('drawer-header')),
              matching: find.text('-')),
          findsNWidgets(2),
          reason: 'the avatar and the name');
      await unmountRecordsScreen(tester);
    });
  }
}

class _SignedIn extends ChangeNotifier implements AuthManager {
  _SignedIn(this.session);

  final UserSession session;

  @override
  UserSession? get activeUserSession => session;

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

/// Lets the database and the frames run until [shown] shows; fails if it
/// never does.
Future<void> pumpUntilShown(WidgetTester tester, Finder shown) async {
  for (var frame = 0; frame < 500; frame++) {
    if (shown.evaluate().isNotEmpty) return;
    await tester
        .runAsync(() => Future<void>.delayed(const Duration(milliseconds: 2)));
    await tester.pump(const Duration(milliseconds: 16));
  }
  fail('$shown did not show');
}
