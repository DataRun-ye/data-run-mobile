import 'package:datarunmobile/app/di/injection.dart';
import 'package:datarunmobile/core/app_identity.dart';
import 'package:datarunmobile/core/auth/auth_manager.dart';
import 'package:datarunmobile/core/main_constants.dart';
import 'package:datarunmobile/core/network/if_online_abstract.provider.dart';
import 'package:datarunmobile/core/sync/sync_metadata_repository.dart';
import 'package:datarunmobile/core/util/contrast.dart';
import 'package:datarunmobile/features/login/presentation/login_view.dart';
import 'package:datarunmobile/features/login/presentation/login_view_header.dart';
import 'package:datarunmobile/generated/l10n.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart' show RenderParagraph;
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:stacked_services/stacked_services.dart';

import '../../support/app_theme.dart';

/// The login in both themes, its colours as painted: one calm page, the
/// theme's surface, with no card, band, gradient or box; the brand (the
/// mark over «Datarun») in the page's paired colour; the fields as the
/// app's fields; one full-width button, whose disabled state is the
/// primary pair at low emphasis, still readable. Its measures are
/// [LoginSpacing]'s: wider between groups than inside one, the content at
/// most 400 dp wide and centred, scrolling when the keyboard is up.
void main() {
  Future<void> openLogin(WidgetTester tester, Brightness brightness,
      {Locale locale = const Locale('ar'),
      double textScale = 1.0,
      Size size = const Size(360, 720),
      bool practiceEnded = true}) async {
    tester.platformDispatcher.textScaleFactorTestValue = textScale;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    await appLocator.reset();
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    appLocator
      ..registerSingleton<AuthManager>(_Auth(practiceEnded))
      ..registerSingleton<NavigationService>(NavigationService())
      ..registerSingleton<SyncMetadataRepository>(
          SyncMetadataRepository.forSession(prefs, () => null));
    addTearDown(appLocator.reset);
    tester.view.devicePixelRatio = 2;
    tester.view.physicalSize = size * 2;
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
  /// first stop of its gradient, a coloured box, a card, a button's or the
  /// page's material.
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

  final button = find.byType(FilledButton);
  Finder buttonLabel() =>
      find.descendant(of: button, matching: find.text(S.current.login));
  final fields = find.byType(TextField);

  Future<void> fillIn(WidgetTester tester) async {
    await tester.enterText(fields.at(0), '700000001');
    await tester.enterText(fields.at(1), '1234');
    FocusManager.instance.primaryFocus?.unfocus();
    await tester.pumpAndSettle();
  }

  for (final (brightness, scale) in [
    (Brightness.light, 1.0),
    (Brightness.dark, 1.0),
    (Brightness.light, 2.0),
  ]) {
    final look = '${brightness.name}, text $scale';
    testWidgets(
        '($look) the login is one page, the theme\'s surface, with no card, '
        'band, gradient or box; the brand in the page\'s paired colour; '
        'every text on it 4.5:1 or more', (tester) async {
      final theme = appTheme(brightness: brightness);
      final cs = theme.colorScheme;
      await openLogin(tester, brightness, textScale: scale);
      final page = cs.surface;

      final scaffold = tester.widget<Scaffold>(find.byType(Scaffold));
      expect(scaffold.backgroundColor, page, reason: 'the page: one colour');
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
      expect(paintedUnder(tester, title), page);
      expect(drawn(tester, title), cs.onSurface);
      expect(find.text(S.current.nmcpYemen), findsNothing);
      final mark = find.byKey(const ValueKey('login-mark'));
      final image = tester.widget<Image>(mark);
      expect((image.image as AssetImage).assetName, appMarkAsset);
      expect(image.color, cs.onSurface,
          reason: 'the white mark tinted with the page\'s paired colour');
      expect(contrastRatio(image.color!, paintedUnder(tester, mark)),
          greaterThanOrEqualTo(3),
          reason: 'a graphic, 3:1 or more on the page');
      // The asset has margins: the mark is 823 of its 966 px tall.
      expect(tester.getSize(mark).height * 823 / 966, inInclusiveRange(72, 88),
          reason: 'the mark itself, 72 to 88 dp');

      final notice = find.text(S.current.practiceDayEnded);
      expect(paintedUnder(tester, notice), page,
          reason: 'the practice notice, plain on the page');
      expect(drawn(tester, notice), cs.onSurface);

      // The fields as the app's fields everywhere: their outline reads
      // 3:1 or more on the page, so each is a field, empty or not.
      for (final field in [fields.at(0), fields.at(1)]) {
        final decorator = tester.widget<InputDecorator>(
            find.descendant(of: field, matching: find.byType(InputDecorator)));
        final decoration = decorator.decoration;
        expect(decoration.helperText, isNull,
            reason: 'no «digits only» under it: the number keyboard says so');
        final edge = decoration.enabledBorder!.borderSide.color;
        expect(contrastRatio(edge, page), greaterThanOrEqualTo(3),
            reason: 'a field\'s outline');
      }
      final fill = theme.inputDecorationTheme.fillColor!;
      final labels = [
        find.text(S.current.username),
        find.text(S.current.password),
      ];

      // Empty fields: the button disabled, the primary pair at low
      // emphasis, in the brand's hue rather than grey, its label readable.
      final fillOf = tester.widget<Material>(
          find.descendant(of: button, matching: find.byType(Material)));
      expect(tester.widget<FilledButton>(button).onPressed, isNull);
      expect(fillOf.color, LoginButtonColors.disabledFill(cs));
      expect(drawn(tester, buttonLabel()), LoginButtonColors.disabledLabel(cs));
      expect(contrastRatio(fillOf.color!, page), lessThan(1.5),
          reason: 'low emphasis: the fill barely leaves the page');
      final disabledLabel = contrastRatio(
          drawn(tester, buttonLabel()), paintedUnder(tester, buttonLabel()));

      for (final (what, text, on) in [
        ('the name', title, page),
        ('the notice', notice, page),
        ('the practice word', find.text(S.current.practice), page),
        ('the user name label', labels[0], fill),
        ('the password label', labels[1], fill),
      ]) {
        expect(contrastRatio(drawn(tester, text), on),
            greaterThanOrEqualTo(4.5),
            reason: what);
      }
      expect(disabledLabel, greaterThanOrEqualTo(4.5),
          reason: 'the disabled label, readable');

      // Filled in: the button enabled, the primary pair at full emphasis.
      await fillIn(tester);
      final enabled = tester.widget<Material>(
          find.descendant(of: button, matching: find.byType(Material)));
      expect(tester.widget<FilledButton>(button).onPressed, isNotNull);
      expect(enabled.color, cs.primary);
      expect(drawn(tester, buttonLabel()), cs.onPrimary);
      expect(contrastRatio(cs.primary, page), greaterThanOrEqualTo(3),
          reason: 'the one strong shape on the page');
      expect(
          contrastRatio(
              drawn(tester, buttonLabel()), paintedUnder(tester, buttonLabel())),
          greaterThanOrEqualTo(4.5),
          reason: 'the enabled label');
      expect(tester.takeException(), isNull);
    });
  }

  test(
      'the disabled button\'s label reads 4.5:1 or more on its fill for '
      'every seed in both themes, and its fill stays near the page', () {
    for (final seed in ColorSeed.values) {
      for (final brightness in Brightness.values) {
        final cs = appTheme(brightness: brightness, seed: seed).colorScheme;
        final fill = LoginButtonColors.disabledFill(cs);
        final label = LoginButtonColors.disabledLabel(cs);
        expect(fill.a, 1.0, reason: 'opaque: measured as painted');
        expect(label.a, 1.0);
        expect(contrastRatio(label, fill), greaterThanOrEqualTo(4.5),
            reason: '${seed.name} ${brightness.name}');
        expect(contrastRatio(fill, cs.surface), lessThan(1.5),
            reason: '${seed.name} ${brightness.name}');
      }
    }
  });

  for (final (name, size, width) in [
    ('360 dp', const Size(360, 720), 360 - 2 * LoginSpacing.page),
    ('a tablet, 800 dp', const Size(800, 1280), LoginSpacing.maxWidth),
  ]) {
    testWidgets(
        'on $name the groups keep one rhythm (48 after the brand, 16 '
        'between the fields, 24 to practice and to the button), the '
        'content is ${width.toInt()} dp wide and centred, the button full '
        'width and 48 dp or more', (tester) async {
      await openLogin(tester, Brightness.light,
          size: size, practiceEnded: false);
      final brand = tester.getRect(find.byType(LoginViewHeader));
      final user = tester.getRect(fields.at(0));
      final password = tester.getRect(fields.at(1));
      final practice = tester.getRect(find.byType(PracticeSwitch));
      final pressable = tester.getRect(button);

      expect(user.top - brand.bottom, LoginSpacing.brandToForm);
      expect(password.top - user.bottom, LoginSpacing.insideGroup);
      expect(practice.top - password.bottom, LoginSpacing.betweenGroups);
      expect(pressable.top - practice.bottom, LoginSpacing.betweenGroups);
      expect(LoginSpacing.brandToForm, greaterThan(LoginSpacing.betweenGroups));
      expect(LoginSpacing.betweenGroups, greaterThan(LoginSpacing.insideGroup));
      for (final measure in [
        LoginSpacing.page,
        LoginSpacing.brandToForm,
        LoginSpacing.insideGroup,
        LoginSpacing.betweenGroups,
        LoginSpacing.markToName,
        LoginSpacing.iconToText,
        LoginSpacing.button,
      ]) {
        expect(measure % 4, 0, reason: 'on the 4/8 dp grid');
      }

      for (final rect in [user, password, pressable]) {
        expect(rect.width, width);
        expect(rect.center.dx, size.width / 2, reason: 'centred');
      }
      expect(pressable.height, greaterThanOrEqualTo(LoginSpacing.button));
      expect(user.height, 56, reason: 'a standard field');

      // One calm block, centred on the page's height.
      final above = brand.top;
      final below = size.height - pressable.bottom;
      expect((above - below).abs(), lessThanOrEqualTo(1),
          reason: 'above $above, below $below');
      expect(tester.takeException(), isNull);
    });
  }

  for (final (locale, scale) in [
    (const Locale('ar'), 1.0),
    (const Locale('en'), 2.0),
  ]) {
    testWidgets(
        'with the keyboard up (${locale.languageCode}, text $scale) the '
        'field typed in shows above it and the page scrolls to the button; '
        'nothing is hidden', (tester) async {
      const keyboard = 290.0;
      tester.view.viewInsets =
          const FakeViewPadding(bottom: keyboard * 2);
      addTearDown(tester.view.resetViewInsets);
      await openLogin(tester, Brightness.light,
          locale: locale, textScale: scale);
      await tester.showKeyboard(fields.at(0));
      await tester.enterText(fields.at(0), '7000');
      await tester.pumpAndSettle();
      const visible = 720 - keyboard;
      expect(tester.getRect(fields.at(0)).bottom, lessThanOrEqualTo(visible));
      expect(tester.getRect(fields.at(0)).top, greaterThanOrEqualTo(0));

      await tester.dragUntilVisible(
          button, find.byType(SingleChildScrollView), const Offset(0, -100));
      await tester.pumpAndSettle();
      final pressable = tester.getRect(button);
      expect(pressable.bottom, lessThanOrEqualTo(visible));
      expect(pressable.top, greaterThanOrEqualTo(0));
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
      expect(paintedUnder(tester, hint), cs.surface);
      expect(drawn(tester, hint), cs.onSurfaceVariant);
      expect(contrastRatio(drawn(tester, hint), cs.surface),
          greaterThanOrEqualTo(4.5));
      // Its text starts where the switch's word starts.
      final word = tester.getRect(find.text(S.current.practice));
      final explanation = tester.getRect(hint);
      expect(explanation.right, word.right, reason: 'right to left');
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
      'localized; the fields are «Username» and «Password»', (tester) async {
    await openLogin(tester, Brightness.light, locale: const Locale('en'));
    expect(find.text(appName), findsOneWidget);
    expect(appName, 'Datarun');
    expect(find.text(S.current.nmcpYemen), findsNothing);
    expect(find.text('Username'), findsOneWidget);
    expect(find.text('Password'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}

class _Auth extends ChangeNotifier implements AuthManager {
  _Auth(this.practiceDayEnded);

  @override
  final bool practiceDayEnded;

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}
