import 'dart:async';

import 'package:datarunmobile/app/di/injection.dart';
import 'package:datarunmobile/core/app_identity.dart';
import 'package:datarunmobile/core/auth/auth_manager.dart';
import 'package:datarunmobile/core/sync/sync_scheduler.dart';
import 'package:datarunmobile/features/startup/presentation/splash_view.dart';
import 'package:datarunmobile/generated/l10n.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:stacked_services/stacked_services.dart';

import '../../support/app_theme.dart';

/// The splash names the system as the login and the About card do.
void main() {
  late Completer<void> opening;

  setUp(() async {
    await appLocator.reset();
    // The session is still being checked: the splash stays.
    opening = Completer<void>();
    appLocator
      ..registerSingleton<AuthManager>(_Opening(opening.future))
      ..registerSingleton<SyncScheduler>(_NoScheduler())
      ..registerSingleton<NavigationService>(NavigationService());
  });

  tearDown(() async {
    opening.complete();
    await appLocator.reset();
  });

  for (final locale in const [Locale('ar'), Locale('en')]) {
    testWidgets(
        'in ${locale.languageCode}, the splash writes «$appName», as the '
        'login and the About card do; never «DATARUN»', (tester) async {
      await tester.pumpWidget(MaterialApp(
        locale: locale,
        theme: appTheme(),
        localizationsDelegates: const [
          S.delegate,
          GlobalMaterialLocalizations.delegate,
          GlobalCupertinoLocalizations.delegate,
          GlobalWidgetsLocalizations.delegate,
        ],
        supportedLocales: S.delegate.supportedLocales,
        home: const SplashView(),
      ));
      await S.load(locale);
      await tester.pump();

      expect(find.text(appName), findsOneWidget);
      expect(find.text('DATARUN'), findsNothing);
    });
  }
}

class _Opening extends ChangeNotifier implements AuthManager {
  _Opening(this.opened);

  final Future<void> opened;

  @override
  Future<void> initialize() => opened;

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _NoScheduler implements SyncScheduler {
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}
