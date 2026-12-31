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

  testWidgets(
      'its body scrolls within half the window\'s height, the window\'s as '
      'it is now: a shorter window, a shorter body', (tester) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(360, 800);
    addTearDown(tester.view.reset);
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
              onPressed: () => askToConfirm(
                  context: context,
                  title: 'تأكيد',
                  body: longBody,
                  confirmLabel: 'حذف'),
              child: const Text('ask'),
            ),
          ),
        ),
      ),
    ));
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
}
