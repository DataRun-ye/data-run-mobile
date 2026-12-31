import 'package:datarunmobile/core/util/contrast.dart';
import 'package:datarunmobile/data/model/bottom_sheet_content_model.data.dart';
import 'package:datarunmobile/data/model/dialog_button_style.data.dart';
import 'package:datarunmobile/features/form_submission/presentation/widgets/bottom_sheet.widget.dart';
import 'package:datarunmobile/features/form_submission/presentation/widgets/form_completion_dialog.dart';
import 'package:datarunmobile/generated/l10n.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart' show RenderParagraph;
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../support/app_theme.dart';
import '../../support/real_fonts.dart';

/// The completion sheet as painted in the app's light and dark themes:
/// its two buttons, the record's next step and the way out, read 4.5:1 or
/// more on what they are drawn on; one is the primary; its sign is the
/// error's only when there are errors. Every label is invented.
void main() {
  setUpAll(() => S.load(const Locale('ar')));

  FormCompletionDialog sheet({required bool errors}) => FormCompletionDialog(
        bottomSheetContentModel: DialogContentModel(
          title: errors
              ? S.current.formContainsSomeErrors
              : S.current.finalDataSheetTitle,
          icon: errors ? Icons.error : Icons.check_circle,
          body: BottomSheetBodyModel.messageBody(message: 'Message'),
        ),
        mainButton: FormCompletionButton(
          buttonStyle: errors
              ? DialogButtonStyle.mainButton(text: S.current.reviewFormData)
              : DialogButtonStyle.finalizeButton(),
          action: errors
              ? FormBottomDialogActionType.CheckFields
              : FormBottomDialogActionType.MarkAsFinal,
        ),
        secondaryButton: FormCompletionButton(
          buttonStyle: DialogButtonStyle.secondaryButton(
              text: errors ? S.current.checkFieldsLater : S.current.notNow),
          action: FormBottomDialogActionType.NotNow,
        ),
      );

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

  // The sheet's words at their longest: a 360 dp phone at text 2.0, in a
  // phone's fonts, in both languages. Every button's label is whole, on
  // the screen, and nothing overflows.
  for (final locale in [const Locale('ar'), const Locale('en')]) {
    for (final errors in [false, true]) {
      testWidgets(
          'at 360 x 640 dp and text 2.0 in ${locale.languageCode}, '
          '${errors ? 'with errors' : 'ready to mark final'}: both buttons\' '
          'labels whole and on the screen, nothing overflowing',
          (tester) async {
        await tester.runAsync(loadRealFonts);
        await S.load(locale);
        addTearDown(() => S.load(const Locale('ar')));
        tester.view.devicePixelRatio = 3;
        tester.view.physicalSize = const Size(360, 640) * 3;
        addTearDown(tester.view.reset);
        tester.platformDispatcher.textScaleFactorTestValue = 2.0;
        addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
        final dialog = sheet(errors: errors);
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
          home: Scaffold(
            body: Builder(
              builder: (context) => ElevatedButton(
                onPressed: () => showModalBottomSheet<void>(
                  context: context,
                  isScrollControlled: true,
                  builder: (_) =>
                      QBottomSheetDialog(completionDialogModel: dialog),
                ),
                child: const Text('Open'),
              ),
            ),
          ),
        ));
        await tester.tap(find.text('Open'));
        await tester.pumpAndSettle();

        expect(tester.takeException(), isNull, reason: 'no overflow');
        final buttons = find.descendant(
            of: find.byType(QBottomSheetDialog),
            matching: find.byWidgetPredicate((w) => w is ButtonStyleButton));
        for (final button in [dialog.mainButton, dialog.secondaryButton]) {
          final words = button.buttonStyle.text;
          final label =
              find.descendant(of: buttons, matching: find.text(words));
          final paragraph = tester.renderObject<RenderParagraph>(label);
          expect(paragraph.didExceedMaxLines, isFalse, reason: words);
          expect(
              paragraph.size.width + 0.5,
              greaterThanOrEqualTo(
                  paragraph.getMinIntrinsicWidth(double.infinity)),
              reason: '$words whole');
          final rect = tester.getRect(label);
          expect(
              rect.left >= 0 && rect.right <= 360 && rect.bottom <= 640, isTrue,
              reason: '$words on the screen: $rect');
        }
      });
    }
  }

  for (final brightness in Brightness.values) {
    for (final errors in [false, true]) {
      testWidgets(
          'the ${brightness.name} theme, ${errors ? 'with errors' : 'ready to '
              'mark final'}: both buttons read 4.5:1 or more as painted; one '
          'primary; the sign in the error\'s colour only for errors',
          (tester) async {
        final dialog = sheet(errors: errors);
        await tester.pumpWidget(MaterialApp(
          locale: const Locale('ar'),
          theme: appTheme(brightness: brightness),
          localizationsDelegates: const [
            S.delegate,
            GlobalMaterialLocalizations.delegate,
            GlobalCupertinoLocalizations.delegate,
            GlobalWidgetsLocalizations.delegate,
          ],
          supportedLocales: S.delegate.supportedLocales,
          home: Scaffold(
            body: Builder(
              builder: (context) => ElevatedButton(
                onPressed: () => showModalBottomSheet<void>(
                  context: context,
                  isScrollControlled: true,
                  builder: (_) =>
                      QBottomSheetDialog(completionDialogModel: dialog),
                ),
                child: const Text('Open'),
              ),
            ),
          ),
        ));
        await tester.tap(find.text('Open'));
        await tester.pumpAndSettle();

        final cs = appTheme(brightness: brightness).colorScheme;
        final inSheet = find.byType(QBottomSheetDialog);
        // A button's label: the title of a sheet ready to mark final says
        // «بيانات نهائية» too.
        final buttons = find.descendant(
            of: inSheet,
            matching: find.byWidgetPredicate((w) => w is ButtonStyleButton));
        for (final button in [dialog.mainButton, dialog.secondaryButton]) {
          final label = find.descendant(
              of: buttons, matching: find.text(button.buttonStyle.text));
          final words =
              tester.renderObject<RenderParagraph>(label).text.style!.color!;
          final behind = paintedBehind(tester, label);
          expect(contrastRatio(Color.alphaBlend(words, behind), behind),
              greaterThanOrEqualTo(4.5),
              reason: button.buttonStyle.text);
        }
        expect(
            find.descendant(of: inSheet, matching: find.byType(FilledButton)),
            findsOneWidget,
            reason: 'one primary');
        expect(
            find.ancestor(
                of: find.descendant(
                    of: buttons,
                    matching: find.text(dialog.mainButton.buttonStyle.text)),
                matching: find.byType(FilledButton)),
            findsOneWidget,
            reason: 'the record\'s next step is the primary');
        final sign = tester.widget<Icon>(find.descendant(
            of: inSheet,
            matching: find.byIcon(dialog.bottomSheetContentModel.icon)));
        expect(sign.color == cs.error, errors);
      });
    }
  }
}
