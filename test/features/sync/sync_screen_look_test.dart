import 'dart:convert';
import 'dart:io';

import 'package:datarunmobile/core/http/http_client.dart';
import 'package:datarunmobile/core/sync/model/sync_progress_event.dart';
import 'package:datarunmobile/core/sync_manager/sync_progress_global_state.dart';
import 'package:datarunmobile/core/sync_manager/sync_resource_status.dart';
import 'package:datarunmobile/core/util/contrast.dart';
import 'package:datarunmobile/database/app_database.dart';
import 'package:datarunmobile/datasource/abstract_datasource.dart';
import 'package:datarunmobile/di/init_active_session_scope.dart';
import 'package:datarunmobile/features/sync/application/sync_resources.controller.dart';
import 'package:datarunmobile/features/sync/presentation/sync_resources_view.dart';
import 'package:datarunmobile/generated/l10n.dart';
import 'package:dio/dio.dart';
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart' show RenderParagraph;
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get_it/get_it.dart';
import 'package:percent_indicator/circular_percent_indicator.dart';

import '../../support/app_theme.dart';
import '../../support/real_fonts.dart';

/// The sync screen in both themes: on the bar's band in the light theme,
/// on the page in the dark one (its primary is a bright yellow), its
/// progress, words and rows legible on it.
void main() {
  Future<void> open(
      WidgetTester tester, Brightness brightness, SyncResourcesState state,
      {Size size = const Size(360, 640), ThemeData? theme}) async {
    tester.view.devicePixelRatio = 3;
    tester.view.physicalSize = size * 3;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(ProviderScope(
      overrides: [
        syncResourcesControllerProvider.overrideWith(() => _Shown(state)),
      ],
      child: MaterialApp(
        locale: const Locale('ar'),
        theme: theme ?? appTheme(brightness: brightness),
        localizationsDelegates: const [
          S.delegate,
          GlobalMaterialLocalizations.delegate,
          GlobalCupertinoLocalizations.delegate,
          GlobalWidgetsLocalizations.delegate,
        ],
        supportedLocales: S.delegate.supportedLocales,
        home: const SyncResourcesView(),
      ),
    ));
    await S.load(const Locale('ar'));
    await tester.pump(const Duration(seconds: 2));
  }

  Color screen(WidgetTester tester) => tester
      .widget<ColoredBox>(find
          .descendant(
              of: find.byType(SyncResourcesView),
              matching: find.byType(ColoredBox))
          .first)
      .color;

  Color textColor(WidgetTester tester, Finder text) =>
      tester.renderObject<RenderParagraph>(text).text.style!.color!;

  testWidgets(
      'every resource the session syncs is named in words, the household '
      'lists «قوائم الأماكن»; no row shows a resource\'s key', (tester) async {
    final names = _sessionResources();
    expect(names, contains('referenceEntries'));

    // Tall enough that the list builds every row: what fits at 360 dp is the
    // fit test's below.
    await open(tester, Brightness.light, _state(completed: true, names: names),
        size: const Size(360, 1600));

    for (final name in names) {
      expect(find.text(name), findsNothing, reason: name);
    }
    expect(find.text(S.current.referenceEntries), findsOneWidget);
  });

  testWidgets(
      'a sync that did not complete says so in plain words, names what did '
      'not update and the next step; «مزامنة الآن» is the one primary, '
      '«الرئيسية» a text button', (tester) async {
    await open(tester, Brightness.light, _state(completed: true));

    final s = S.current;
    expect(find.text(s.syncNotCompleted), findsOneWidget);
    expect(
        find.text('${s.syncNotCompletedWhat(s.formTemplates)} '
            '${s.syncNotCompletedNext}'),
        findsOneWidget);
    expect(find.text(s.syncFailed), findsNothing);
    expect(
        find.ancestor(
            of: find.text(s.syncNow), matching: find.byType(ElevatedButton)),
        findsOneWidget);
    expect(
        find.ancestor(of: find.text(s.home), matching: find.byType(TextButton)),
        findsOneWidget);
    expect(find.byType(ElevatedButton), findsOneWidget, reason: 'one primary');
  });

  for (final size in [const Size(320, 568), const Size(360, 640)]) {
    testWidgets(
        'at ${size.width.toInt()}x${size.height.toInt()} dp and text 2.0, '
        'every resource failed: nothing overflows; the failure\'s words, '
        '«مزامنة الآن» and every row scroll together, each reachable',
        (tester) async {
      await tester.runAsync(loadRealFonts);
      tester.platformDispatcher.textScaleFactorTestValue = 2.0;
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      final names = _sessionResources();
      await open(tester, Brightness.light,
          _state(completed: true, names: names, failed: names.toSet()),
          size: size, theme: withRealFonts(appTheme()));
      expect(tester.takeException(), isNull);

      final syncNow = find.text(S.current.syncNow);
      await tester.scrollUntilVisible(syncNow, 100,
          scrollable: find.byType(Scrollable).first);
      await tester.pump(const Duration(seconds: 1));
      final button = tester.getRect(
          find.ancestor(of: syncNow, matching: find.byType(ElevatedButton)));
      expect(button.top, greaterThanOrEqualTo(0));
      expect(button.bottom, lessThanOrEqualTo(size.height));
      await tester.scrollUntilVisible(
          find.text(S.current.referenceEntries), 100,
          scrollable: find.byType(Scrollable).first);
      await tester.pump(const Duration(seconds: 1));
      expect(tester.getRect(find.text(S.current.referenceEntries)).bottom,
          lessThanOrEqualTo(size.height),
          reason: 'the last row');
      expect(tester.takeException(), isNull);
    });
  }

  test(
      'in English every resource\'s row is a title, its first letter a '
      'capital, as the others', () {
    final en = jsonDecode(File('lib/l10n/intl_en.arb').readAsStringSync())
        as Map<String, dynamic>;
    expect([
      for (final name in _sessionResources())
        if (en[name] is! String ||
            (en[name] as String)[0] != (en[name] as String)[0].toUpperCase())
          '$name: ${en[name]}',
    ], isEmpty);
  });

  for (final brightness in Brightness.values) {
    testWidgets(
        'the ${brightness.name} theme: the screen is the '
        '${brightness == Brightness.dark ? 'page' : 'bar\'s band'}; its '
        'progress reads 3:1, its words 4.5:1', (tester) async {
      final cs = appTheme(brightness: brightness).colorScheme;

      await open(tester, brightness, _state(completed: false));
      final back = screen(tester);
      expect(back, brightness == Brightness.dark ? cs.surface : cs.primary);
      final arc = tester
          .widget<CircularPercentIndicator>(
              find.byType(CircularPercentIndicator))
          .progressColor;
      expect(contrastRatio(arc, back), greaterThanOrEqualTo(3),
          reason: 'the progress');
      expect(contrastRatio(textColor(tester, find.text('1/2')), back),
          greaterThanOrEqualTo(4.5),
          reason: 'the progress\'s words');

      await tester.pumpWidget(const SizedBox());
      await open(tester, brightness, _state(completed: true));
      for (final words in [
        find.text(S.current.syncNotCompleted),
        find.byKey(const ValueKey('sync-not-completed-next')),
      ]) {
        expect(contrastRatio(textColor(tester, words), screen(tester)),
            greaterThanOrEqualTo(4.5),
            reason: 'that the sync did not complete, and the next step');
      }
      expect(
          contrastRatio(
              textColor(
                  tester,
                  find.descendant(
                      of: find.byType(TextButton),
                      matching: find.text(S.current.home))),
              screen(tester)),
          greaterThanOrEqualTo(4.5),
          reason: '«الرئيسية», a text button on the screen');
      final failure = tester.widget<Icon>(find.descendant(
          of: find.byType(CircularPercentIndicator),
          matching: find.byIcon(Icons.error_outline)));
      expect(contrastRatio(failure.color!, screen(tester)),
          greaterThanOrEqualTo(3),
          reason: 'the failure\'s glyph in the ring');
      expect(tester.takeException(), isNull);
    });
  }

  for (final brightness in Brightness.values) {
    testWidgets(
        'the ${brightness.name} theme, a run on: the title «المزامنة», what '
        'goes on and each resource\'s state in words, each 4.5:1 or more on '
        'what it is drawn on', (tester) async {
      await tester.runAsync(loadRealFonts);
      final global = SyncProgressGlobalState(
        overallPercentage: 33,
        overallState: SyncProgressState.RUNNING,
        totalResources: 3,
        completedResources: 1,
      );
      SyncResourceStatus row(String name, SyncProgressState state) =>
          SyncResourceStatus(
              name: name, state: state, percentage: 0, completed: false);
      await open(
          tester,
          brightness,
          SyncResourcesState(globalState: global, resourceStates: {
            'orgUnits': row('orgUnits', SyncProgressState.SUCCEEDED),
            'formTemplates': row('formTemplates', SyncProgressState.RUNNING),
            'activities': row('activities', SyncProgressState.ENQUEUED),
          }),
          theme: withRealFonts(appTheme(brightness: brightness)));
      expect(tester.takeException(), isNull);

      final back = screen(tester);
      final title = find.descendant(
          of: find.byType(AppBar), matching: find.text(S.current.syncTitle));
      expect(title, findsOneWidget);
      expect(contrastRatio(textColor(tester, title), back),
          greaterThanOrEqualTo(4.5),
          reason: 'the title on the band');
      for (final words in [
        S.current.syncRunning,
        S.current.syncProgressCount(1, 3),
      ]) {
        expect(contrastRatio(textColor(tester, find.text(words)), back),
            greaterThanOrEqualTo(4.5),
            reason: words);
      }
      for (final (name, word) in [
        ('orgUnits', S.current.syncResourceUpdated),
        ('formTemplates', S.current.syncResourceRunning),
        ('activities', S.current.syncResourceWaiting),
      ]) {
        final rowFinder = find.byKey(ValueKey('sync-row-$name'));
        final stateWord =
            find.descendant(of: rowFinder, matching: find.text(word));
        expect(stateWord, findsOneWidget, reason: name);
        final card = tester
            .widget<Card>(
                find.descendant(of: rowFinder, matching: find.byType(Card)))
            .color!;
        expect(contrastRatio(textColor(tester, stateWord), card),
            greaterThanOrEqualTo(4.5),
            reason: '$name: $word');
      }
    });
  }
}

/// The resources the session syncs, in its order.
List<String> _sessionResources() {
  final getIt = GetIt.asNewInstance()
    ..enableRegisteringMultipleInstancesOfOneType();
  final database =
      AppDatabase(executor: NativeDatabase.memory(), userId: 'labels');
  getIt
    ..registerSingleton<AppDatabase>(database)
    ..registerSingleton<HttpClient<dynamic>>(_NoHttp());
  registerUserConfigurationDatasources(getIt);
  final names = [
    for (final resource in getIt.getAll<AbstractDatasource<dynamic>>())
      resource.resourceName,
  ];
  database.close();
  return names;
}

class _NoHttp extends HttpClient<dynamic> {
  @override
  Future<Response<dynamic>> request({
    required String resourceName,
    String? path,
    required String method,
    Object? data,
    Map<String, dynamic>? headers,
  }) =>
      throw StateError('no request is made');
}

/// A sync of [names] (two resources by default): running, or done with
/// the second failed.
SyncResourcesState _state(
    {required bool completed,
    List<String> names = const ['orgUnits', 'formTemplates'],
    Set<String>? failed}) {
  bool fails(int index, String name) =>
      completed && (failed?.contains(name) ?? index == 1);
  final global = SyncProgressGlobalState(
    overallPercentage: completed ? 100 : 50,
    overallState:
        completed ? SyncProgressState.PARTIAL_ERROR : SyncProgressState.RUNNING,
    totalResources: names.length,
    completedResources: completed ? names.length : names.length - 1,
    failedResources: completed ? failed?.length ?? 1 : 0,
    completed: completed,
  );
  return SyncResourcesState(globalState: global, resourceStates: {
    for (final (index, name) in names.indexed)
      name: SyncResourceStatus(
        name: name,
        state: fails(index, name)
            ? SyncProgressState.FAILED
            : SyncProgressState.SUCCEEDED,
        message: fails(index, name) ? 'failed' : 'saved',
        percentage: 100,
        completed: true,
        syncedResources: 3,
      ),
  });
}

class _Shown extends SyncResourcesController {
  _Shown(this.shown);

  final SyncResourcesState shown;

  @override
  SyncResourcesState build() => shown;

  @override
  Future<void> triggerSync() async {}
}
