import 'package:datarunmobile/commons/custom_widgets/choice_sheet.dart';
import 'package:datarunmobile/core/util/contrast.dart';
import 'package:datarunmobile/features/record_export/record_export.dart';
import 'package:datarunmobile/generated/l10n.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart' show RenderParagraph;
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../support/app_theme.dart';
import '../../support/export_sharing.dart';
import '../../support/real_fonts.dart';
import '../../support/sheet_heading.dart';

/// «المشاركة بصيغة» as a phone paints it at 360 dp, in the app's theme and real
/// fonts: light, dark and at text 2.0, right to left in Arabic, and once
/// left to right in English. Its title heads it; Excel's line comes first,
/// then CSV's; each line shows its icon at its start, its label and its
/// one-line description whole, on a line a finger can tap, every text
/// 4.5:1 or more and the icon 3:1 or more on the sheet.
void main() {
  setUpAll(loadRealFonts);

  const phone = Size(360, 640);

  Future<void> openChoice(WidgetTester tester,
      {required Brightness brightness,
      required double textScale,
      required Locale locale}) async {
    tester.view.devicePixelRatio = 3;
    tester.view.physicalSize = phone * 3;
    addTearDown(tester.view.reset);
    tester.platformDispatcher.textScaleFactorTestValue = textScale;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    await tester.pumpWidget(MaterialApp(
      locale: locale,
      theme: withRealFonts(appTheme(brightness: brightness)),
      localizationsDelegates: const [
        S.delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
      ],
      supportedLocales: S.delegate.supportedLocales,
      home: Builder(
        builder: (context) => Scaffold(
          body: Center(
            child: TextButton(
              key: const ValueKey('open'),
              onPressed: () => pickExportFormat(context),
              child: const Text('open'),
            ),
          ),
        ),
      ),
    ));
    await tester.tap(find.byKey(const ValueKey('open')));
    await tester.pumpAndSettle();
  }

  /// The colour [finder] is drawn on: the colours of the [Material]s
  /// around it, from the nearest out, blended until one is opaque.
  Color paintedBehind(WidgetTester tester, Finder finder) {
    final layers = [
      for (final material in tester.widgetList<Material>(
          find.ancestor(of: finder, matching: find.byType(Material))))
        if (material.color case final color?) color,
    ];
    var under =
        layers.lastWhere((color) => color.a == 1, orElse: () => Colors.white);
    for (final color in layers.reversed) {
      under = Color.alphaBlend(color, under);
    }
    return under;
  }

  /// The colour a text or an icon's glyph is painted in, over [behind].
  Color paintedIn(WidgetTester tester, Finder text, Color behind) {
    final paragraph = tester.renderObject<RenderParagraph>(text);
    return Color.alphaBlend(paragraph.text.style!.color!, behind);
  }

  for (final (look, brightness, textScale, locale) in [
    ('light', Brightness.light, 1.0, const Locale('ar')),
    ('dark', Brightness.dark, 1.0, const Locale('ar')),
    ('text 2.0', Brightness.light, 2.0, const Locale('ar')),
    ('English, left to right', Brightness.light, 1.0, const Locale('en')),
  ]) {
    testWidgets(
        '$look: «المشاركة بصيغة» heads the sheet; Excel, then CSV, each with its '
        'icon at its start and its description, whole at 360 dp and '
        'legible', (tester) async {
      await openChoice(tester,
          brightness: brightness, textScale: textScale, locale: locale);
      final s = S.current;
      final rightToLeft = locale.languageCode == 'ar';
      final screen = Offset.zero & phone;

      expectSheetHeading(tester, s.shareAs);
      final list = find.descendant(
          of: find.byWidgetPredicate((widget) => widget is ChoiceSheet),
          matching: find.byType(ListView));
      expect(
          tester
              .state<ScrollableState>(
                  find.descendant(of: list, matching: find.byType(Scrollable)))
              .position
              .maxScrollExtent,
          lessThan(0.5),
          reason: 'both lines whole, nothing to scroll');
      final viewport = tester.getRect(list);

      final lines = [
        (ExportFormat.xlsx, s.shareExcel, s.shareExcelDetail),
        (ExportFormat.csv, s.shareCsv, s.shareCsvDetail),
      ];
      expect(find.descendant(of: list, matching: find.byType(ListTile)),
          findsNWidgets(lines.length),
          reason: 'two formats, no other');
      expect(
          tester.getRect(exportFormatLine(ExportFormat.xlsx)).bottom,
          lessThanOrEqualTo(
              tester.getRect(exportFormatLine(ExportFormat.csv)).top),
          reason: 'Excel first');

      for (final (format, label, detail) in lines) {
        final line = exportFormatLine(format);
        final labelText = find.descendant(of: line, matching: find.text(label));
        final detailText =
            find.descendant(of: line, matching: find.text(detail));
        final icon = find.descendant(of: line, matching: find.byType(Icon));
        expect(labelText, findsOneWidget);
        expect(detailText, findsOneWidget);
        expect(icon, findsOneWidget, reason: '${format.name}: its icon');

        final tile = tester.getRect(line);
        expect(tile.height, greaterThanOrEqualTo(48),
            reason: '${format.name}: a finger\'s tap');
        expect(tile.top, greaterThanOrEqualTo(viewport.top - 0.5));
        expect(tile.bottom, lessThanOrEqualTo(viewport.bottom + 0.5),
            reason: '${format.name}: whole in the sheet');
        for (final (what, part) in [
          ('label', labelText),
          ('description', detailText),
          ('icon', icon),
        ]) {
          final rect = tester.getRect(part);
          expect(screen.contains(rect.topLeft), isTrue,
              reason: '${format.name} $what on the screen');
          expect(screen.contains(rect.bottomRight - const Offset(0.01, 0.01)),
              isTrue,
              reason: '${format.name} $what on the screen');
        }

        // The icon at the line's start: the right in Arabic, the left in
        // English.
        final iconRect = tester.getRect(icon);
        final texts = tester
            .getRect(labelText)
            .expandToInclude(tester.getRect(detailText));
        if (rightToLeft) {
          expect(iconRect.left, greaterThanOrEqualTo(texts.right - 0.5),
              reason: '${format.name}: the icon at the right');
        } else {
          expect(iconRect.right, lessThanOrEqualTo(texts.left + 0.5),
              reason: '${format.name}: the icon at the left');
        }

        // One line of description at the normal text size.
        if (textScale == 1.0) {
          final paragraph = tester.renderObject<RenderParagraph>(detailText);
          final painter = TextPainter(
            text: paragraph.text,
            textDirection: paragraph.textDirection,
            textScaler: paragraph.textScaler,
            locale: paragraph.locale,
          )..layout(maxWidth: paragraph.size.width);
          expect(painter.computeLineMetrics(), hasLength(1),
              reason: '${format.name}: "$detail" on one line');
          painter.dispose();
        }

        final behind = paintedBehind(tester, labelText);
        expect(contrastRatio(paintedIn(tester, labelText, behind), behind),
            greaterThanOrEqualTo(4.5),
            reason: '${format.name} label');
        expect(contrastRatio(paintedIn(tester, detailText, behind), behind),
            greaterThanOrEqualTo(4.5),
            reason: '${format.name} description');
        final glyph =
            find.descendant(of: icon, matching: find.byType(RichText));
        expect(contrastRatio(paintedIn(tester, glyph, behind), behind),
            greaterThanOrEqualTo(3),
            reason: '${format.name} icon');
      }
      expect(tester.takeException(), isNull);
    });
  }
}
