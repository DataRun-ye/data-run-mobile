import 'dart:async';

import 'package:datarunmobile/di/app_environment.dart';
import 'package:datarunmobile/app/di/injection.dart';
import 'package:datarunmobile/app/stacked/app.router.dart';
import 'package:datarunmobile/core/main_constants.dart';
import 'package:datarunmobile/core/telemetry/app_telemetry.dart';
import 'package:datarunmobile/core/user_session/app_locale_policy.dart';
import 'package:datarunmobile/core/user_session/preference.provider.dart';
import 'package:datarunmobile/features/common_ui_element/common/app_colors.dart';
import 'package:datarunmobile/features/home/presentation/practice_bar.dart';
import 'package:datarunmobile/features/sync/presentation/sync_when_resumed.dart';
import 'package:datarunmobile/generated/l10n.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart'
    show SystemUiOverlayStyle, SystemChrome, SystemUiMode;
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:stack_trace/stack_trace.dart' as stack_trace;
import 'package:stacked_services/stacked_services.dart';
import 'package:timeago/timeago.dart' as timeago;
import 'package:sentry_flutter/sentry_flutter.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  await SentryFlutter.init(
    AppTelemetry.configure,
    appRunner: () async {
      WidgetsFlutterBinding.ensureInitialized();
      await configureDependencies();

      SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);

      FlutterError.demangleStackTrace = (StackTrace stack) {
        if (stack is stack_trace.Trace) {
          return stack.vmTrace;
        }
        if (stack is stack_trace.Chain) {
          return stack.toTrace().vmTrace;
        }
        return stack;
      };

      timeago.setLocaleMessages('ar', timeago.ArMessages());
      timeago.setLocaleMessages('en', timeago.EnMessages());

      runApp(SentryWidget(
        child: const ProviderScope(
          child: App(key: ValueKey('DATARUN_MAIN_APP')),
        ),
      ));
    },
  );
}

class App extends ConsumerWidget {
  const App({
    super.key,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final language =
        ref.watch(preferenceProvider(Preference.language)) as String;

    final seed = ref.watch(preferenceProvider(Preference.colorSeed));
    final mode = ref.watch(preferenceProvider(Preference.themeMode));
    final colorSeed = ColorSeed.values[seed];
    final themeMode = ThemeMode.values[mode];

    return MaterialApp(
      navigatorKey: StackedService.navigatorKey,
      title: 'Datarun',
      debugShowCheckedModeBanner: false,
      themeMode: themeMode,
      theme: buildTheme(
          colorSeed: colorSeed, platform: Theme.of(context).platform),
      darkTheme: buildTheme(
          colorSeed: colorSeed,
          platform: Theme.of(context).platform,
          brightness: Brightness.dark),
      locale: AppLocalePolicy.explicitLocale(language, supportedLocales),
      localizationsDelegates: localizationsDelegates,
      supportedLocales: supportedLocales,
      localeListResolutionCallback: (deviceLocales, supportedLocales) =>
          AppLocalePolicy.resolveDeviceOrFallback(
        deviceLocales: deviceLocales,
        supportedLocales: supportedLocales,
        buildFallbackLanguage: AppEnvironment.defaultLocale,
      ),
      // stacked
      onGenerateRoute: StackedRouter().onGenerateRoute,
      navigatorObservers: [
        SentryNavigatorObserver(), // Automatically tracks screen navigation breadcrumbs
        StackedService.routeObserver,
      ],
      //
      initialRoute: Routes.splashView,
      builder: (context, child) => PracticeBar(
        navigatorKey: StackedService.navigatorKey,
        child: SyncWhenResumed(child: child ?? const SizedBox.shrink()),
      ),
    );
  }

  final supportedLocales = const <Locale>[
    Locale('en'),
    Locale('ar'),
  ];

  final localizationsDelegates = const <LocalizationsDelegate<dynamic>>[
    S.delegate,
    GlobalMaterialLocalizations.delegate,
    GlobalCupertinoLocalizations.delegate,
    GlobalWidgetsLocalizations.delegate,
  ];

  /// The app's theme in [brightness], on [colorSeed]'s scheme.
  ///
  /// The theme is built from the scheme, so every colour Flutter derives
  /// (the page, the canvas, cards, the selected table header) is the
  /// scheme's; only then come the app's overrides. Copying a stock theme
  /// with the scheme swapped in keeps the colours it derived from Material's
  /// purple baseline.
  ThemeData buildTheme(
      {required ColorSeed colorSeed,
      required TargetPlatform platform,
      Brightness brightness = Brightness.light}) {
    final cs = ColorScheme.fromSeed(
        seedColor: colorSeed.color, brightness: brightness, contrastLevel: 0.5);

    final bool isDark = brightness == Brightness.dark;

    final barBg = isDark ? cs.surface : cs.primary;
    final barFg = isDark ? cs.onSurface : cs.onPrimary;

    final base = ThemeData(
      useMaterial3: true,
      colorScheme: cs,
      typography: Typography.material2021(platform: platform, colorScheme: cs),
      // The selected records' header in a paginated table.
      secondaryHeaderColor: cs.surfaceContainerHighest,
    );

    return base.copyWith(
      // Icons outside a component: the scheme's colour for icons on its
      // surfaces.
      iconTheme: base.iconTheme.copyWith(color: cs.onSurfaceVariant),
      // An icon button paints its icon in the icon theme's colour, over its
      // own variant's, whenever that colour is not Flutter's default
      // (IconButton.themeStyleOf): a filled or tonal button's icon took the
      // icon theme's and read 1.0:1 to 2.3:1 on its fill. A theme colour
      // that resolves to none hands each variant back its own: onPrimary
      // on a filled button, onSecondaryContainer on a tonal one,
      // onSurfaceVariant on a plain one. A bar still sets its own.
      iconButtonTheme: const IconButtonThemeData(
        style: ButtonStyle(
          foregroundColor: WidgetStatePropertyAll<Color?>(null),
          iconColor: WidgetStatePropertyAll<Color?>(null),
          overlayColor: WidgetStatePropertyAll<Color?>(null),
        ),
      ),
      visualDensity: VisualDensity.adaptivePlatformDensity,
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: cs.primary,
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        ),
      ),
      // On the bar: a tab not selected reads 4.5:1 or more (at 0.5 it read
      // 4.2:1), and the selected one's indicator 3:1 or more (the scheme's
      // primary vanished on the light theme's primary bar).
      tabBarTheme: base.tabBarTheme.copyWith(
        labelColor: barFg,
        unselectedLabelColor: barFg.withValues(alpha: 0.7),
        indicatorColor: barFg,
      ),
      appBarTheme: base.appBarTheme.copyWith(
        backgroundColor: barBg,
        foregroundColor: barFg,
        centerTitle: true,
        // The drawer and back icons as the actions: one weight on one bar.
        iconTheme: IconThemeData(color: barFg),
        actionsIconTheme: IconThemeData(color: barFg),
        surfaceTintColor: barBg,
        // The app is drawn edge to edge: the bar runs under the status
        // bar, whose icons take the brightness that reads on the bar's own
        // colour (light on the light theme's dark bar), and the navigation
        // bar's icons the one that reads on the page.
        systemOverlayStyle: _overlayStyleOn(barBg, page: cs.surface),
      ),
      cardTheme: CardThemeData(
        color: cs.surfaceContainerLow,
        surfaceTintColor: cs.surfaceTint,
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: isDark ? cs.surfaceContainerHighest : cs.surface,
        errorStyle: TextStyle(
            color: SurfaceColors.Error,
            backgroundColor: SurfaceColors.ErrorContainerHighest),
        errorBorder: OutlineInputBorder(
          borderSide: BorderSide(color: SurfaceColors.Error, width: 2),
        ),
        hintStyle: TextStyle(
            color: cs.onSurfaceVariant.withValues(alpha: 0.8), fontSize: 13),
        enabledBorder: OutlineInputBorder(
          borderSide: BorderSide(color: cs.outlineVariant, width: 0.5),
        ),
        border: OutlineInputBorder(
          borderSide: BorderSide(color: cs.primary, width: 1),
          borderRadius: BorderRadius.circular(10),
        ),
        focusedBorder: OutlineInputBorder(
          borderSide: BorderSide(color: cs.primary, width: 1),
        ),
        prefixIconColor: cs.onSurfaceVariant,
        floatingLabelStyle: TextStyle(color: cs.primary),
      ),
      //
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: cs.primary,
          foregroundColor: cs.onPrimary,
          elevation: 2,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(10),
          ),
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
        ),
      ),
      dividerTheme: DividerThemeData(
        color: cs.primary,
        thickness: 0.3,
        indent: 16,
        endIndent: 16,
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: cs.primary,
          side: BorderSide(color: cs.outline),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
        ),
      ),
      // The tonal pair of the home card's "+": every floating button (the
      // summary's and the records table's "+", the form's save) is the
      // same button.
      floatingActionButtonTheme: FloatingActionButtonThemeData(
        backgroundColor: cs.secondaryContainer,
        foregroundColor: cs.onSecondaryContainer,
        elevation: 4,
      ),
      actionIconTheme: ActionIconThemeData(
        drawerButtonIconBuilder: (BuildContext context) {
          return const _CustomDrawerIcon();
        },
        endDrawerButtonIconBuilder: (BuildContext context) {
          return const _CustomEndDrawerIcon();
        },
      ),
      dataTableTheme: DataTableThemeData(
        headingRowColor:
            WidgetStateProperty.all(cs.primary.withValues(alpha: 0.08)),
        headingTextStyle: base.textTheme.titleSmall!.copyWith(
          color: cs.onSurface,
          fontWeight: FontWeight.w600,
        ),
        dataTextStyle: base.textTheme.bodyMedium!.copyWith(
          color: cs.onSurface,
        ),
        dividerThickness: 0.3,
        decoration: BoxDecoration(
          border: Border(
            top: BorderSide(color: cs.outline),
            bottom: BorderSide(color: cs.outline),
          ),
        ),
      ),
      // Every state's colour from the scheme, as Material 3's defaults
      // give them: a table of data_table_2 paints its checkboxes in a bare
      // ThemeData of its own, Material's purple baseline, unless it is
      // handed this one (PaginatedItemsTable).
      checkboxTheme: CheckboxThemeData(
        fillColor: WidgetStateProperty.resolveWith((states) {
          if (!states.contains(WidgetState.selected)) return Colors.transparent;
          if (states.contains(WidgetState.disabled)) {
            return cs.onSurface.withValues(alpha: 0.38);
          }
          if (states.contains(WidgetState.error)) return cs.error;
          return cs.primary;
        }),
        checkColor: WidgetStateProperty.resolveWith((states) {
          if (!states.contains(WidgetState.selected)) return Colors.transparent;
          if (states.contains(WidgetState.disabled)) return cs.surface;
          if (states.contains(WidgetState.error)) return cs.onError;
          return cs.onPrimary;
        }),
        side: WidgetStateBorderSide.resolveWith((states) {
          if (states.contains(WidgetState.selected)) {
            return const BorderSide(width: 0, color: Colors.transparent);
          }
          if (states.contains(WidgetState.disabled)) {
            return BorderSide(
                width: 2, color: cs.onSurface.withValues(alpha: 0.38));
          }
          if (states.contains(WidgetState.error)) {
            return BorderSide(width: 2, color: cs.error);
          }
          if (states.contains(WidgetState.pressed) ||
              states.contains(WidgetState.hovered) ||
              states.contains(WidgetState.focused)) {
            return BorderSide(width: 2, color: cs.onSurface);
          }
          return BorderSide(width: 2, color: cs.onSurfaceVariant);
        }),
        overlayColor: WidgetStateProperty.resolveWith((states) {
          final selected = states.contains(WidgetState.selected);
          if (states.contains(WidgetState.pressed)) {
            return (selected ? cs.onSurface : cs.primary)
                .withValues(alpha: 0.1);
          }
          if (states.contains(WidgetState.hovered)) {
            return (selected ? cs.primary : cs.onSurface)
                .withValues(alpha: 0.08);
          }
          if (states.contains(WidgetState.focused)) {
            return (selected ? cs.primary : cs.onSurface)
                .withValues(alpha: 0.1);
          }
          return Colors.transparent;
        }),
      ),
      radioTheme: RadioThemeData(
        fillColor: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) return cs.primary;
          return cs.outline;
        }),
      ),
      textTheme: _buildShrineTextTheme(base.textTheme),
      chipTheme: base.chipTheme.copyWith(
        secondarySelectedColor: cs.primaryFixedDim,
        // A selected chip's own "on" colour, the one its label takes, on a
        // choice chip's selected colour and a filter chip's alike: an
        // orange read 1.3:1 to 2.2:1 there.
        checkmarkColor: cs.onSecondaryContainer,
        elevation: 2,
        pressElevation: 2,
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(5),
          side: BorderSide(color: cs.outline.withValues(alpha: .3)),
        ),
      ),
      splashColor: cs.primary.withValues(alpha: 0.08),
    );
  }

  /// The system bars' icons over [bar] (the status bar) and [page] (the
  /// navigation bar): light on a dark colour, dark on a light one. iOS
  /// names the status bar by its background's brightness instead.
  static SystemUiOverlayStyle _overlayStyleOn(Color bar,
      {required Color page}) {
    Brightness iconsOn(Color color) =>
        ThemeData.estimateBrightnessForColor(color) == Brightness.dark
            ? Brightness.light
            : Brightness.dark;
    return SystemUiOverlayStyle(
      statusBarBrightness: ThemeData.estimateBrightnessForColor(bar),
      statusBarIconBrightness: iconsOn(bar),
      systemNavigationBarIconBrightness: iconsOn(page),
    );
  }

  TextTheme _buildShrineTextTheme(TextTheme base) {
    return base.apply(
      fontFamily: 'Rubik', //'Raleway',
    );
  }
}

class _CustomEndDrawerIcon extends StatelessWidget {
  const _CustomEndDrawerIcon();

  @override
  Widget build(BuildContext context) {
    final MaterialLocalizations localization =
        MaterialLocalizations.of(context);
    return Icon(
      Icons.more_horiz,
      semanticLabel: localization.openAppDrawerTooltip,
    );
  }
}

class _CustomDrawerIcon extends StatelessWidget {
  const _CustomDrawerIcon();

  @override
  Widget build(BuildContext context) {
    final MaterialLocalizations localization =
        MaterialLocalizations.of(context);
    return Icon(
      Icons.segment,
      semanticLabel: localization.openAppDrawerTooltip,
    );
  }
}
