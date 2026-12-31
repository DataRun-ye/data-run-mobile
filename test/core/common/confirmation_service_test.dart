import 'package:datarunmobile/core/common/confirmation_service.dart';
import 'package:datarunmobile/generated/l10n.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';

/// The confirm dialog ([askToConfirm]) reads its words and its room from
/// its own place, the dialog's, as it is shown and as that changes.
void main() {
  setUpAll(() => S.load(const Locale('ar')));

  /// A body long enough to fill the dialog's room, opened whole.
  final longBody = List.filled(400, 'كلمة').join(' ');

  Finder body() => find.descendant(
      of: find.byType(AlertDialog),
      matching: find.byType(SingleChildScrollView));

  /// A page in Arabic, 360 x 800 dp, whose «ask» asks [askToConfirm] with
  /// [body] and [cancelLabel]; each answer goes into the list returned.
  Future<List<bool>> pumpAsker(WidgetTester tester,
      {required String body, String? cancelLabel}) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(360, 800);
    addTearDown(tester.view.reset);
    final answers = <bool>[];
    await tester.pumpWidget(MaterialApp(
      locale: const Locale('ar'),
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
    // The body opened whole, so that it fills its room.
    await tester.tap(find.descendant(
        of: find.byType(AlertDialog), matching: find.text('Show More')));
    await tester.pumpAndSettle();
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
}
