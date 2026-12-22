import 'package:datarunmobile/app/di/injection.dart';
import 'package:datarunmobile/core/app_identity.dart';
import 'package:datarunmobile/core/auth/auth_manager.dart';
import 'package:datarunmobile/core/network/if_online_abstract.provider.dart';
import 'package:datarunmobile/core/sync/sync_metadata_repository.dart';
import 'package:datarunmobile/core/util/contrast.dart';
import 'package:datarunmobile/features/login/presentation/login_view.dart';
import 'package:datarunmobile/generated/l10n.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart' show RenderParagraph;
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:stacked_services/stacked_services.dart';

import '../../support/app_theme.dart';

/// The login screen in both themes, its colours as painted: one colour for
/// the whole page (the brand's container), no card, band, gradient or box;
/// everything on it in the page's paired colour.
void main() {
  Future<void> openLogin(WidgetTester tester, Brightness brightness,
      {Locale locale = const Locale('ar'), double textScale = 1.0}) async {
    tester.platformDispatcher.textScaleFactorTestValue = textScale;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    await appLocator.reset();
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    appLocator
      ..registerSingleton<AuthManager>(_PracticeEnded())
      ..registerSingleton<NavigationService>(NavigationService())
      ..registerSingleton<SyncMetadataRepository>(
          SyncMetadataRepository.forSession(prefs, () => null));
    addTearDown(appLocator.reset);
    tester.view.devicePixelRatio = 2;
    tester.view.physicalSize = const Size(360, 720) * 2;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(ProviderScope(
      overrides: [isOnlineProvider.overrideWith((ref) => Stream.value(true))],
      child: MaterialApp(
        locale: locale,
        theme: appTheme(brightness: brightness),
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
  }

  /// The first opaque colour painted under [finder]: a box's colour or the
  /// first stop of its gradient, a coloured box, a card.
  Color paintedUnder(WidgetTester tester, Finder finder) {
    Color? back;
    tester.element(finder).visitAncestorElements((element) {
      final color = switch (element.widget) {
        Container(decoration: BoxDecoration(:final color?)) => color,
        Container(decoration: BoxDecoration(:final gradient?)) =>
          gradient.colors.first,
        Container(:final color?) => color,
        ColoredBox(:final color) => color,
        Material(:final color?) => color,
        _ => null,
      };
      if (color == null || color.a == 0) return true;
      back = color;
      return false;
    });
    return back!;
  }

  Color drawn(WidgetTester tester, Finder text) =>
      tester.renderObject<RenderParagraph>(text).text.style!.color!;

  for (final brightness in Brightness.values) {
    testWidgets(
        'in the ${brightness.name} theme the login is one colour, the brand\'s '
        'container, with no card, band, gradient or box, and every text on it '
        '4.5:1 or more', (tester) async {
      final cs = appTheme(brightness: brightness).colorScheme;
      await openLogin(tester, brightness);

      final scaffold = tester.widget<Scaffold>(find.byType(Scaffold));
      expect(scaffold.backgroundColor, cs.primaryContainer,
          reason: 'the page: one colour');
      expect(find.byType(Card), findsNothing, reason: 'no card');
      expect(
          find.byWidgetPredicate((w) =>
              w is Container &&
              w.decoration is BoxDecoration &&
              ((w.decoration! as BoxDecoration).gradient != null ||
                  (w.decoration! as BoxDecoration).color != null)),
          findsNothing,
          reason: 'no band, no gradient, no box');

      // The system's name and mark, not the programme's.
      final title = find.text(appName);
      expect(paintedUnder(tester, title), cs.primaryContainer);
      expect(drawn(tester, title), cs.onPrimaryContainer);
      expect(find.text(S.current.nmcpYemen), findsNothing);
      final mark = find.byKey(const ValueKey('login-mark'));
      final image = tester.widget<Image>(mark);
      expect((image.image as AssetImage).assetName, appMarkAsset);
      expect(image.color, cs.onPrimaryContainer,
          reason: 'the white mark tinted with the page\'s paired colour');
      expect(contrastRatio(image.color!, paintedUnder(tester, mark)),
          greaterThanOrEqualTo(3),
          reason: 'a graphic, 3:1 or more on the page');
      expect(tester.getSize(mark).height, inInclusiveRange(72, 96));

      final notice = find.text(S.current.practiceDayEnded);
      expect(paintedUnder(tester, notice), cs.primaryContainer,
          reason: 'the practice notice, plain on the page');
      expect(drawn(tester, notice), cs.onPrimaryContainer);
      final icon = tester.widget<Icon>(find.descendant(
          of: find.byType(PracticeDayEndedNotice),
          matching: find.byIcon(Icons.school)));
      expect(icon.color, cs.onPrimaryContainer);

      for (final (what, text) in [
        ('the name', title),
        ('the notice', notice),
        ('the practice word', find.text(S.current.practice)),
      ]) {
        expect(contrastRatio(drawn(tester, text), paintedUnder(tester, text)),
            greaterThanOrEqualTo(4.5),
            reason: what);
      }
      expect(tester.takeException(), isNull);
    });
  }

  for (final (brightness, scale) in [
    (Brightness.light, 1.0),
    (Brightness.dark, 1.0),
    (Brightness.light, 2.0),
  ]) {
    testWidgets(
        '«تدريب» shows its icon, its word and its switch; what practice '
        'means slides in under it once on, plain on the page, and away '
        'once off; a screen reader hears it either way (${brightness.name}, '
        'text $scale)', (tester) async {
      final semantics = tester.ensureSemantics();
      final cs = appTheme(brightness: brightness).colorScheme;
      await openLogin(tester, brightness, textScale: scale);
      final explained = find.byKey(const ValueKey('practice-explained'));
      final hint = find.text(S.current.practiceHint);
      final tile = find.byType(SwitchListTile);
      expect(explained, findsNothing);
      expect(hint, findsNothing, reason: 'practice is the exception');
      expect(tester.getSemantics(tile).hint, S.current.practiceHint);

      await tester.ensureVisible(tile);
      await tester.pumpAndSettle();
      final below = tester.getRect(find.text(S.current.login).last).top;
      await tester.tap(find.byType(Switch));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));
      final sliding = tester.getRect(find.text(S.current.login).last).top;
      await tester.pumpAndSettle();
      final open = tester.getRect(find.text(S.current.login).last).top;
      expect(sliding, greaterThan(below), reason: 'it slides in');
      expect(sliding, lessThan(open), reason: 'not in one jump');
      expect(hint, findsOneWidget);
      expect(drawn(tester, hint), cs.onPrimaryContainer);
      expect(contrastRatio(drawn(tester, hint), cs.primaryContainer),
          greaterThanOrEqualTo(4.5));
      expect(tester.getSemantics(tile).hint, S.current.practiceHint);
      expect(tester.takeException(), isNull);

      await tester.tap(find.byType(Switch));
      await tester.pumpAndSettle();
      expect(hint, findsNothing);
      expect(tester.getRect(find.text(S.current.login).last).top, below);
      semantics.dispose();
    });
  }

  testWidgets(
      'in English the header writes «Datarun» too: one name, never '
      'localized', (tester) async {
    await openLogin(tester, Brightness.light, locale: const Locale('en'));
    expect(find.text(appName), findsOneWidget);
    expect(appName, 'Datarun');
    expect(find.text(S.current.nmcpYemen), findsNothing);
    expect(tester.takeException(), isNull);
  });
}

class _PracticeEnded extends ChangeNotifier implements AuthManager {
  @override
  bool get practiceDayEnded => true;

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}
