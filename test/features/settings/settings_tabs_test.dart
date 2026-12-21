import 'package:datarunmobile/core/auth/auth_manager.dart';
import 'package:datarunmobile/core/sync/sync_metadata_repository.dart';
import 'package:datarunmobile/core/user_session/user_session.dart';
import 'package:datarunmobile/di/injection.dart';
import 'package:datarunmobile/features/home/presentation/settings_view.dart';
import 'package:datarunmobile/generated/l10n.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart' show RenderParagraph;
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../support/app_theme.dart';
import '../../support/real_fonts.dart';
import '../../support/records_harness.dart';

/// The Settings screen's tabs, in the fonts a phone draws: each names what
/// it holds, and each label shows whole at 360 dp.
void main() {
  setUp(() async {
    await appLocator.reset();
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    appLocator
      ..registerSingleton<SharedPreferences>(prefs)
      ..registerSingleton<SyncMetadataRepository>(
          SyncMetadataRepository.forSession(prefs, () => testSession))
      ..registerSingleton<AuthManager>(_SignedIn());
  });

  tearDown(appLocator.reset);

  for (final scale in [1.0, 1.3, 2.0]) {
    testWidgets(
        'at 360 dp and text $scale the tabs are «الحساب», «المزامنة», '
        '«المظهر» and «عن التطبيق», each label whole', (tester) async {
      await tester.runAsync(loadRealFonts);
      tester.view.devicePixelRatio = 2;
      tester.view.physicalSize = const Size(360, 720) * 2;
      addTearDown(tester.view.reset);
      tester.platformDispatcher.textScaleFactorTestValue = scale;
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      await tester.pumpWidget(ProviderScope(
        child: MaterialApp(
          locale: const Locale('ar'),
          theme: withRealFonts(appTheme()),
          localizationsDelegates: const [
            S.delegate,
            GlobalMaterialLocalizations.delegate,
            GlobalCupertinoLocalizations.delegate,
            GlobalWidgetsLocalizations.delegate,
          ],
          supportedLocales: S.delegate.supportedLocales,
          home: const SettingsView(),
        ),
      ));
      await tester.pumpAndSettle();

      final tabs = find.byType(Tab);
      expect(tabs, findsNWidgets(4));
      expect([for (final tab in tester.widgetList<Tab>(tabs)) tab.text],
          ['الحساب', 'المزامنة', 'المظهر', 'عن التطبيق']);
      final cut = <String>[];
      for (final element in tabs.evaluate()) {
        final label = (element.widget as Tab).text!;
        final paragraph = tester.renderObject<RenderParagraph>(find.descendant(
            of: find.byWidget(element.widget), matching: find.text(label)));
        final whole = paragraph.getMaxIntrinsicWidth(double.infinity);
        if (paragraph.size.width + 0.5 < whole) {
          cut.add('$label: ${paragraph.size.width.toStringAsFixed(1)} of '
              '${whole.toStringAsFixed(1)} dp');
        }
      }
      expect(cut, isEmpty, reason: 'labels cut');
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets(
      'a language is offered by its own name, «العربية» and «English», '
      'never by its code', (tester) async {
    await tester.pumpWidget(ProviderScope(
      child: MaterialApp(
        locale: const Locale('ar'),
        theme: appTheme(),
        localizationsDelegates: const [
          S.delegate,
          GlobalMaterialLocalizations.delegate,
          GlobalCupertinoLocalizations.delegate,
          GlobalWidgetsLocalizations.delegate,
        ],
        supportedLocales: S.delegate.supportedLocales,
        home: const SettingsView(),
      ),
    ));
    await tester.pumpAndSettle();
    final language = find.byType(DropdownButton<String>);

    expect(find.descendant(of: language, matching: find.text('العربية')),
        findsOneWidget);
    await tester.ensureVisible(language);
    await tester.pumpAndSettle();
    await tester.tap(find.text('العربية'));
    await tester.pumpAndSettle();
    expect(find.text('English'), findsWidgets);
    expect(find.text('ar'), findsNothing);
    expect(find.text('en'), findsNothing);
  });
}

class _SignedIn extends ChangeNotifier implements AuthManager {
  @override
  UserSession? get activeUserSession => testSession;

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}
