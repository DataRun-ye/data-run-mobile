import 'dart:async';

import 'package:datarunmobile/app/stacked/app.router.dart';
import 'package:datarunmobile/core/network/reactive_connectivity_service.dart';
import 'package:datarunmobile/database/app_database.dart';
import 'package:datarunmobile/di/injection.dart';
import 'package:datarunmobile/features/activity_forms/application/current_activity.dart';
import 'package:datarunmobile/features/home/presentation/home_wrapper_page.dart';
import 'package:datarunmobile/generated/l10n.dart';
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:internet_connection_checker_plus/internet_connection_checker_plus.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:stacked_services/stacked_services.dart';

import '../../support/records_harness.dart';

/// «زامن الآن» on the home (no activity, no form, forms not on the phone,
/// the phone's data old) asks whether the phone reaches the server when it
/// shows and when it is tapped: never every 3 s while it shows, which the
/// connection's watch does (a ping each time).
void main() {
  late AppDatabase db;
  late _Connectivity connectivity;
  late _Navigation navigation;

  setUp(() async {
    await appLocator.reset();
    SharedPreferences.setMockInitialValues({});
    db = AppDatabase(executor: NativeDatabase.memory(), userId: 'test-user');
    await registerRecordsServices(db);
    final prefs = await SharedPreferences.getInstance();
    connectivity = _Connectivity();
    navigation = _Navigation();
    appLocator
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
      'offline when it showed, online at the tap: it opens the sync screen',
      (tester) async {
    connectivity.online = false;
    await openHome(tester);
    connectivity.online = true;

    await tapSyncNow(tester);

    expect(navigation.replacedWith, [Routes.syncResourcesView]);
    await unmountRecordsScreen(tester);
  });

  testWidgets('online when it showed, a tap opens the sync screen at once',
      (tester) async {
    await openHome(tester);

    await tapSyncNow(tester);

    expect(connectivity.checks, 1, reason: 'no wait on a second check');
    expect(navigation.replacedWith, [Routes.syncResourcesView]);
    await unmountRecordsScreen(tester);
  });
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
