import 'package:datarunmobile/data/app_about_info.provider.dart';
import 'package:datarunmobile/features/home/presentation/drawer/about_page.dart';
import 'package:datarunmobile/generated/l10n.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

/// The About page's developer section: the owner's name, then his email and
/// phone. Tapping either copies it, with no copy icon or other button.
void main() {
  const email = 'info@nmcpye.org';
  const phone = '+967-738596046';
  final messenger =
      TestWidgetsFlutterBinding.ensureInitialized().defaultBinaryMessenger;
  late List<String> copied;

  setUp(() {
    copied = [];
    messenger.setMockMethodCallHandler(
      SystemChannels.platform,
      (call) async {
        if (call.method == 'Clipboard.setData') {
          copied.add((call.arguments as Map)['text'] as String);
        }
        return null;
      },
    );
  });

  tearDown(() {
    messenger.setMockMethodCallHandler(SystemChannels.platform, null);
  });

  Future<void> pumpAbout(WidgetTester tester, {required Locale locale}) async {
    await tester.pumpWidget(ProviderScope(
      child: MaterialApp(
        localizationsDelegates: const [
          S.delegate,
          GlobalMaterialLocalizations.delegate,
          GlobalWidgetsLocalizations.delegate,
          GlobalCupertinoLocalizations.delegate,
        ],
        supportedLocales: S.delegate.supportedLocales,
        locale: locale,
        home: Scaffold(
          body: AboutPage(
            appAbout: AppAbout(
              appName: 'DataRun',
              packageName: 'org.nmcpye.datarun',
              version: '6.1.3',
              buildNumber: '60',
            ),
          ),
        ),
      ),
    ));
    await tester.pumpAndSettle();
  }

  /// Unicode direction marks, embeddings, overrides and isolates.
  final directionMarks =
      RegExp('[\u061C\u200E\u200F\u202A-\u202E\u2066-\u2069]');

  /// [part]'s characters as they are laid out, from left to right.
  String laidOut(WidgetTester tester, Finder text, String part) {
    final paragraph = tester.renderObject<RenderParagraph>(text);
    final start = paragraph.text.toPlainText().indexOf(part);
    expect(start, isNot(-1));
    double left(int i) => paragraph
        .getBoxesForSelection(
            TextSelection(baseOffset: start + i, extentOffset: start + i + 1))
        .first
        .left;
    final order = List.generate(part.length, (i) => i)
      ..sort((a, b) => left(a).compareTo(left(b)));
    return order.map((i) => part[i]).join();
  }

  final confirmation = find.descendant(
    of: find.byType(SnackBar),
    matching: find.byType(Text),
  );

  for (final (locale, title, emailConfirmation, phoneConfirmation) in [
    (
      const Locale('en'),
      'Hamza Assada for NMCP Yemen',
      '$email is Copied To Clipboard',
      '$phone is Copied To Clipboard',
    ),
    (
      const Locale('ar'),
      'حمزة السادة — البرنامج الوطني لمكافحة الملاريا',
      'تم نسخ $email للحافظة',
      'تم نسخ $phone للحافظة',
    ),
  ]) {
    testWidgets(
        '${locale.languageCode}: the name, the email and the phone show; '
        'the phone reads left to right', (tester) async {
      await pumpAbout(tester, locale: locale);

      expect(find.text(title), findsOneWidget);
      expect(find.text(email), findsOneWidget);
      expect(find.text(phone), findsOneWidget);
      expect(tester.widget<Text>(find.text(phone)).textDirection,
          TextDirection.ltr);
      expect(laidOut(tester, find.text(phone), phone), phone);

      expect(find.byIcon(Icons.copy), findsNothing);
      expect(find.byType(IconButton), findsNothing);
      expect(find.byType(ButtonStyleButton), findsNothing);
      expect(
        tester.widgetList<Icon>(find.byType(Icon)).map((icon) => icon.icon),
        [Icons.info_outline, Icons.developer_mode],
        reason: "only the two cards' own icons",
      );
    });

    testWidgets(
        '${locale.languageCode}: tapping the email or the phone copies '
        'exactly it and confirms', (tester) async {
      await pumpAbout(tester, locale: locale);

      await tester.tap(find.text(email));
      await tester.pumpAndSettle();
      expect(copied, [email]);
      expect(
        tester.widget<Text>(confirmation).data!.replaceAll(directionMarks, ''),
        emailConfirmation,
      );

      await tester.tap(find.text(phone));
      await tester.pumpAndSettle();
      expect(copied, [email, phone]);
      expect(copied.where(directionMarks.hasMatch), isEmpty);
      expect(
        tester.widget<Text>(confirmation).data!.replaceAll(directionMarks, ''),
        phoneConfirmation,
      );
      expect(laidOut(tester, confirmation, phone), phone,
          reason: 'the phone reads left to right in the confirmation too');
    });
  }
}
