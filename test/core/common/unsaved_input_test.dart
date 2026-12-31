import 'package:datarunmobile/core/common/unsaved_input.dart';
import 'package:datarunmobile/generated/l10n.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';

/// The rule's own parts, apart from the surfaces that use them (the row
/// editor, the row sheet, typed entry, whose tests hold each way out): the
/// question and its answers, and what keeps a sheet from closing past the
/// guard. On a 360 dp phone in Arabic.
void main() {
  setUpAll(() => S.load(const Locale('ar')));

  /// A page whose «open» runs [open] with its context.
  Future<void> pumpPage(
      WidgetTester tester, void Function(BuildContext context) open) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(360, 640);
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
                onPressed: () => open(context), child: const Text('open')),
          ),
        ),
      ),
    ));
    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();
  }

  Finder inQuestion(String text) =>
      find.descendant(of: find.byType(AlertDialog), matching: find.text(text));

  group('«تغييرات غير محفوظة», its words and its answers', () {
    for (final (canSave, tap, answer) in const [
      (false, 'متابعة التعديل', LeaveUnsavedAnswer.keepEditing),
      (false, 'خروج دون حفظ', LeaveUnsavedAnswer.leave),
      (false, null, LeaveUnsavedAnswer.keepEditing),
      (true, 'حفظ', LeaveUnsavedAnswer.save),
    ]) {
      final how = tap == null ? 'a tap outside it' : '«$tap»';
      testWidgets(
          '${canSave ? 'with' : 'without'} «حفظ» offered, $how answers '
          '${answer.name}', (tester) async {
        final answers = <LeaveUnsavedAnswer>[];
        await pumpPage(
            tester,
            (context) async => answers
                .add(await askToLeaveUnsaved(context, canSave: canSave)));
        for (final words in [
          'تغييرات غير محفوظة',
          'هل تريد الخروج دون حفظ؟',
          'متابعة التعديل',
          'خروج دون حفظ',
        ]) {
          expect(inQuestion(words), findsOneWidget, reason: words);
        }
        expect(inQuestion('حفظ'), canSave ? findsOneWidget : findsNothing);

        if (tap == null) {
          await tester.tapAt(const Offset(10, 10));
        } else {
          await tester.tap(inQuestion(tap));
        }
        await tester.pumpAndSettle();
        expect(find.byType(AlertDialog), findsNothing);
        expect(answers, [answer]);
      });
    }
  });

  /// [guarded] in a sheet over the page, on a route that mixes in
  /// [GuardsSheetClose] when [guards].
  void openSheet(BuildContext context,
      {required Widget guarded, bool guards = true}) {
    final navigator = Navigator.of(context);
    Widget builder(BuildContext _) => SizedBox(height: 200, child: guarded);
    final themes = InheritedTheme.capture(from: context, to: navigator.context);
    navigator.push(guards
        ? _GuardedSheet(builder: builder, capturedThemes: themes)
        : ModalBottomSheetRoute<void>(
            builder: builder,
            capturedThemes: themes,
            isScrollControlled: false));
  }

  testWidgets(
      'in a debug build, a guard in a bottom sheet whose drag would close it '
      'past the guard fails at once, and names the route it needs',
      (tester) async {
    await pumpPage(
        tester,
        (context) => openSheet(context,
            guards: false,
            guarded: const UnsavedInputGuard(
                unsaved: false, child: Text('a box'))));
    final error = tester.takeException();
    expect(error, isA<FlutterError>());
    expect('$error', contains('GuardsSheetClose'));
  });

  testWidgets(
      'a sheet holding input not applied goes with a pop of several routes '
      'at once (popUntil), asking nothing: the app\'s own navigation never '
      'stops at it', (tester) async {
    late BuildContext page;
    await pumpPage(tester, (context) {
      page = context;
      openSheet(context,
          guarded: const UnsavedInputGuard(unsaved: true, child: Text('typed')));
    });
    expect(find.text('typed'), findsOneWidget);

    Navigator.of(page).popUntil((route) => route.isFirst);
    await tester.pumpAndSettle();
    expect(find.text('typed'), findsNothing);
    expect(find.byType(AlertDialog), findsNothing);
    expect(tester.takeException(), isNull);
  });
}

class _GuardedSheet extends ModalBottomSheetRoute<void>
    with GuardsSheetClose<void> {
  _GuardedSheet({required super.builder, required super.capturedThemes})
      : super(isScrollControlled: false);
}
