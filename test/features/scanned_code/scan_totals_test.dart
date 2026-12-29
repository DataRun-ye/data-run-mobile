import 'package:datarunmobile/core/form/element_template/scan_settings.dart';
import 'package:datarunmobile/features/scanned_code/application/scanned_rows.dart';
import 'package:datarunmobile/features/scanned_code/presentation/scan_totals.dart';
import 'package:datarunmobile/features/scanned_code/presentation/scan_words.dart';
import 'package:datarunmobile/generated/l10n.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/intl.dart' show Intl;
import 'package:scanned_code/scanned_code.dart';

import '../../support/app_theme.dart';
import '../../support/real_fonts.dart';

/// A text scaler that scales a large size by less than a small one, as
/// Android 14 and later scale text (Flutter's SystemTextScaler): at 200 %,
/// Android 14's table for it (FontScaleConverterFactory), from sp to dp,
/// linear between its points and 1:1 from 100 sp.
class _Android14At200 extends TextScaler {
  const _Android14At200();

  static const _sp = [0.0, 8, 10, 12, 14, 18, 20, 24, 30, 100];
  static const _dp = [0.0, 16, 20, 24, 26, 30, 34, 36, 38, 100];

  @override
  double scale(double fontSize) {
    for (var i = 1; i < _sp.length; i++) {
      if (fontSize <= _sp[i]) {
        final t = (fontSize - _sp[i - 1]) / (_sp[i] - _sp[i - 1]);
        return _dp[i - 1] + t * (_dp[i] - _dp[i - 1]);
      }
    }
    return fontSize;
  }

  @override
  // ignore: deprecated_member_use
  double get textScaleFactor => 2;

  @override
  bool operator ==(Object other) => other is _Android14At200;

  @override
  int get hashCode => (_Android14At200).hashCode;
}

/// The scan screen's counter (scan-flow design S1 and 2.4) alone, on a 360
/// dp phone in the app's theme and real fonts.
void main() {
  setUpAll(loadRealFonts);
  tearDownAll(() => Intl.defaultLocale = null);

  const settings = ScanSettings(levelLabels: {
    'LOGISTIC_UNIT': {'ar': 'بندل', 'en': 'Bale'},
    'TRADE_ITEM': {'ar': 'ناموسية', 'en': 'Net'},
  });

  /// The counter of [counted] of [expected], 360 dp wide, in [locale] at
  /// [scaler]; its rows 3 bales and a net.
  Future<void> pumpCounter(WidgetTester tester,
      {required Locale locale,
      required TextScaler scaler,
      required int counted,
      int? expected}) async {
    Intl.defaultLocale = locale.languageCode;
    await S.load(locale);
    tester.view.devicePixelRatio = 3;
    tester.view.physicalSize = const Size(360, 640) * 3;
    addTearDown(tester.view.reset);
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
      builder: (context, child) => MediaQuery(
        data: MediaQuery.of(context).copyWith(textScaler: scaler),
        child: child!,
      ),
      // As the scan screen's band lays it out: its width, any height.
      home: Scaffold(
        body: UnconstrainedBox(
          constrainedAxis: Axis.horizontal,
          alignment: Alignment.topCenter,
          child: ScanCounter(
            totals: ScanTotals(
              rowsByLevel: const {
                CodeLevel.logisticUnit: 3,
                CodeLevel.tradeItem: 1,
              },
              counted: counted,
              expected: expected,
            ),
            words: ScanWords(settings, locale.languageCode, S.current),
          ),
        ),
      ),
    ));
  }

  for (final locale in const [Locale('ar'), Locale('en')]) {
    for (final expected in const [607, 20000]) {
      testWidgets(
          'in ${locale.languageCode}, with text scaled as Android 14 scales '
          'it at 200 % (a large size by less than a small one), the counter '
          'of $expected keeps its height as the total grows to 99999',
          (tester) async {
        final heights = <int, double>{};
        for (final counted in const [9, 99, 607, 999, 1000, 10000, 99999]) {
          await pumpCounter(tester,
              locale: locale,
              scaler: const _Android14At200(),
              counted: counted,
              expected: expected);
          heights[counted] = tester.getSize(find.byType(ScanCounter)).height;
        }
        expect(heights.values.toSet(), hasLength(1),
            reason: 'the counter\'s height by its total: $heights');
        expect(tester.takeException(), isNull);
      });
    }
  }
}
