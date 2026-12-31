import 'package:datarunmobile/core/common/confirmation_service.dart';
import 'package:datarunmobile/generated/l10n.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../support/app_theme.dart';
import '../../support/real_fonts.dart';

/// The confirm dialog ([askToConfirm]) reads its words and its room from
/// its own place, the dialog's, as it is shown and as that changes.
void main() {
  setUpAll(() => S.load(const Locale('ar')));

  /// A body long enough to fill the dialog's room, opened whole.
  final longBody = List.filled(400, 'كلمة').join(' ');

  Finder body() => find.descendant(
      of: find.byType(AlertDialog),
      matching: find.byType(SingleChildScrollView));

  /// A page in Arabic, [window] (360 x 800 dp unless given), at text
  /// [scale], in [theme], whose «ask» asks [askToConfirm] with [body] and
  /// [cancelLabel]; each answer goes into the list returned.
  Future<List<bool>> pumpAsker(WidgetTester tester,
      {required String body,
      String? cancelLabel,
      Size window = const Size(360, 800),
      double scale = 1,
      ThemeData? theme}) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = window;
    addTearDown(tester.view.reset);
    final answers = <bool>[];
    await tester.pumpWidget(MaterialApp(
      locale: const Locale('ar'),
      theme: theme,
      builder: (context, child) => MediaQuery(
        data: MediaQuery.of(context)
            .copyWith(textScaler: TextScaler.linear(scale)),
        child: child!,
      ),
      localizationsDelegates: const [
        S.delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      supportedLocales: S.delegate.supportedLocales,
      home: Builder(
        builder: (context) => Scaffold(
          body: Center(
            child: TextButton(
              onPressed: () async => answers.add(await askToConfirm(
                  context: context,
                  title: 'تأكيد',
                  body: body,
                  confirmLabel: 'حذف',
                  cancelLabel: cancelLabel)),
              child: const Text('ask'),
            ),
          ),
        ),
      ),
    ));
    return answers;
  }

  testWidgets(
      'its body scrolls within half the window\'s height, the window\'s as '
      'it is now: a shorter window, a shorter body', (tester) async {
    await pumpAsker(tester, body: longBody);
    await tester.tap(find.text('ask'));
    await tester.pumpAndSettle();
    // The body is whole, so it fills its room.
    expect(tester.getSize(body()).height, 400);

    tester.view.physicalSize = const Size(360, 700);
    await tester.pumpAndSettle();

    expect(tester.getSize(body()).height, 350);
    expect(find.widgetWithText(TextButton, S.current.cancel), findsOneWidget);
  });

  testWidgets(
      'its cancel says «إلغاء» unless its caller names it, as a question '
      'about an edit not saved does with «متابعة التعديل»; either answers no',
      (tester) async {
    for (final (given, shown, notShown) in [
      (null, 'إلغاء', 'متابعة التعديل'),
      (S.current.keepEditing, 'متابعة التعديل', 'إلغاء'),
    ]) {
      final answers =
          await pumpAsker(tester, body: 'هل تريد الحذف؟', cancelLabel: given);
      await tester.tap(find.text('ask'));
      await tester.pumpAndSettle();
      expect(find.widgetWithText(TextButton, notShown), findsNothing,
          reason: 'given: $given');
      await tester.tap(find.widgetWithText(TextButton, shown));
      await tester.pumpAndSettle();

      expect(find.byType(AlertDialog), findsNothing, reason: 'given: $given');
      expect(answers, [false], reason: 'given: $given');
    }
  });

  group('a body longer than its room, on a 360 x 640 dp phone in Arabic, in '
      'a phone\'s fonts', () {
    setUpAll(loadRealFonts);

    /// The question the body ends in, after more than its room holds at
    /// any text size: a consequence told at length, then the question.
    const question = 'هل تريد المتابعة؟';
    final consequence = List.filled(
        12, 'يبقى عملك على هذا الهاتف، بما فيه ما لم يُرسل بعد.').join(' ');
    final long = '$consequence $question';

    for (final scale in [1.0, 1.3, 2.0]) {
      testWidgets(
          'at text $scale it is whole and reads to its question by '
          'scrolling, its words all Arabic: no English link to open it',
          (tester) async {
        await pumpAsker(tester,
            body: long,
            window: const Size(360, 640),
            scale: scale,
            theme: withRealFonts(appTheme()));
        await tester.tap(find.text('ask'));
        await tester.pumpAndSettle();
        final dialog = find.byType(AlertDialog);
        final text = find.descendant(of: dialog, matching: find.text(long));

        expect(text, findsOneWidget);
        expect(tester.renderObject<RenderParagraph>(text).didExceedMaxLines,
            isFalse,
            reason: 'laid out whole, never cut at a number of lines');
        for (final shown in tester.widgetList<Text>(
            find.descendant(of: dialog, matching: find.byType(Text)))) {
          expect(shown.data, isNot(contains(RegExp('[A-Za-z]'))),
              reason: 'an Arabic dialog shows no English words');
        }
        expect(tester.getRect(text).bottom,
            greaterThan(tester.getRect(body()).bottom),
            reason: 'longer than its room, so the rest is a scroll away');

        await tester.drag(body(), const Offset(0, -2000));
        await tester.pumpAndSettle();

        expect(tester.getRect(text).bottom,
            moreOrLessEquals(tester.getRect(body()).bottom, epsilon: 0.5),
            reason: 'its last line, the question, in view');
        expect(tester.getSize(body()).height, 320,
            reason: 'its room, half the window');
      });
    }
  });
}
