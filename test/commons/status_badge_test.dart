import 'package:datarunmobile/commons/custom_widgets/status_badge.dart';
import 'package:datarunmobile/core/util/contrast.dart';
import 'package:datarunmobile/database/shared/submission_status.dart';
import 'package:datarunmobile/generated/l10n.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/app_theme.dart';
import '../support/real_fonts.dart';

/// A record state reads the same on every screen: one icon, one colour
/// and one word per state, from one table ([recordStateLook]), legible on
/// what it is drawn on. At 360 dp and text 2.0, right to left and left to
/// right. Every record and value here is invented.
void main() {
  setUpAll(loadRealFonts);

  Future<void> pump(WidgetTester tester, Widget child,
      {TextDirection direction = TextDirection.rtl,
      Locale locale = const Locale('ar')}) async {
    tester.view.devicePixelRatio = 2;
    tester.view.physicalSize = const Size(360, 640) * 2;
    addTearDown(tester.view.reset);
    tester.platformDispatcher.textScaleFactorTestValue = 2.0;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    await tester.pumpWidget(MaterialApp(
      locale: locale,
      theme: withRealFonts(appTheme()),
      localizationsDelegates: const [
        S.delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
      ],
      supportedLocales: S.delegate.supportedLocales,
      home: Directionality(
        textDirection: direction,
        child: Scaffold(body: Center(child: child)),
      ),
    ));
    await tester.pumpAndSettle();
  }

  test('one icon and one word per state, the words the app\'s glossary\'s',
      () async {
    await S.load(const Locale('ar'));
    final cs = appTheme().colorScheme;
    final looks = {
      for (final state in InstanceSyncStatus.values)
        state: recordStateLook(state, cs),
    };
    expect({for (final look in looks.values) (look.icon, look.word)},
        hasLength(InstanceSyncStatus.values.length));
    expect(looks[InstanceSyncStatus.synced]!.word, 'مُرسل',
        reason: 'never «مزامنة»');
    expect(looks[InstanceSyncStatus.draft]!.word, 'مسودة');
    for (final state in InstanceSyncStatus.values) {
      expect(recordStateWord(state), looks[state]!.word);
    }
  });

  test(
      'every state\'s colour reads 4.5:1 or more on the surface, light and '
      'dark, and on a band it is drawn on', () async {
    await S.load(const Locale('ar'));
    for (final brightness in Brightness.values) {
      final cs = appTheme(brightness: brightness).colorScheme;
      for (final background in [
        cs.surface,
        cs.secondaryContainer,
        cs.surfaceContainerHigh,
      ]) {
        for (final state in InstanceSyncStatus.values) {
          final color =
              recordStateLook(state, cs, background: background).color;
          expect(contrastRatio(color, background), greaterThanOrEqualTo(4.5),
              reason: '${brightness.name} $state');
        }
      }
    }
  });

  for (final direction in TextDirection.values) {
    testWidgets(
        '${direction.name}: the icon alone is named by its tooltip and to a '
        'screen reader; with a count or a word, they follow it',
        (tester) async {
      final semantics = tester.ensureSemantics();
      await pump(
          tester,
          const Column(mainAxisSize: MainAxisSize.min, children: [
            StatusBadge(
                key: ValueKey('icon'), state: InstanceSyncStatus.synced),
            StatusBadge(
                key: ValueKey('count'),
                state: InstanceSyncStatus.draft,
                count: 12),
            SizedBox(
              width: 120,
              child: StatusBadge(
                  key: ValueKey('word'),
                  state: InstanceSyncStatus.syncFailed,
                  showWord: true),
            ),
          ]),
          direction: direction);
      expect(tester.takeException(), isNull);
      expect(find.byTooltip(S.current.sent), findsOneWidget);
      expect(find.bySemanticsLabel(S.current.sent), findsOneWidget);
      expect(find.byTooltip('${S.current.draft}: 12'), findsOneWidget);
      final icon = tester.getRect(find.descendant(
          of: find.byKey(const ValueKey('count')),
          matching: find.byType(Icon)));
      final count = tester.getRect(find.text('12'));
      // The count after the icon in reading order.
      if (direction == TextDirection.rtl) {
        expect(count.right, lessThanOrEqualTo(icon.left));
      } else {
        expect(count.left, greaterThanOrEqualTo(icon.right));
      }
      expect(find.text(S.current.syncFailed), findsOneWidget,
          reason: 'the word beside the icon, in a narrow box at text 2.0');
      semantics.dispose();
    });
  }
}
