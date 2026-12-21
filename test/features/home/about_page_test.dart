import 'package:datarunmobile/core/util/contrast.dart';
import 'package:datarunmobile/data/app_about_info.provider.dart';
import 'package:datarunmobile/features/home/presentation/drawer/about_page.dart';
import 'package:datarunmobile/generated/l10n.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../support/app_theme.dart';

/// The About card in three titled sections: «عن التطبيق», the app for the
/// programme with its version; «للتواصل», the programme and its email;
/// «التطوير», the developer and his phone. Tapping the email's or the
/// phone's line copies it, with no copy icon or other button (UI pass 2:
/// the developer's name no longer shares a line with the programme's).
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

  Future<void> pumpAbout(WidgetTester tester,
      {required Locale locale, ThemeData? theme}) async {
    await tester.pumpWidget(ProviderScope(
      child: MaterialApp(
        theme: theme,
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

  for (final (
        locale,
        sections,
        app,
        programme,
        developer,
        emailConfirmation,
        phoneConfirmation
      ) in [
    (
      const Locale('en'),
      ['About', 'Contact', 'Development'],
      'Datarun — NMCP Yemen',
      'NMCP Yemen',
      'Hamza Assada',
      '$email is Copied To Clipboard',
      '$phone is Copied To Clipboard',
    ),
    (
      const Locale('ar'),
      ['عن التطبيق', 'للتواصل', 'التطوير'],
      'Datarun — البرنامج الوطني لمكافحة الملاريا',
      'البرنامج الوطني لمكافحة الملاريا',
      'حمزة السادة',
      'تم نسخ $email للحافظة',
      'تم نسخ $phone للحافظة',
    ),
  ]) {
    testWidgets(
        '${locale.languageCode}: three sections, the app and its version, the '
        'programme and its email, the developer and his phone; the phone '
        'reads left to right', (tester) async {
      await pumpAbout(tester, locale: locale);

      for (final section in sections) {
        expect(find.text(section), findsOneWidget, reason: section);
      }
      expect(find.text(app), findsOneWidget);
      expect(find.textContaining('6.1.3 (60)'), findsOneWidget);
      // The programme's name and the developer's, each on its own line.
      expect(find.text(programme), findsOneWidget);
      expect(find.text(developer), findsOneWidget);
      expect(find.text(email), findsOneWidget);
      expect(find.text(phone), findsOneWidget);
      expect(tester.widget<Text>(find.text(phone)).textDirection,
          TextDirection.ltr);
      expect(laidOut(tester, find.text(phone), phone), phone);
      // The email and the phone start where their titles start: at the
      // right in Arabic, at the left in English.
      for (final (title, value) in [(programme, email), (developer, phone)]) {
        double edge(String text) {
          final paragraph =
              tester.renderObject<RenderParagraph>(find.text(text));
          final boxes = paragraph.getBoxesForSelection(TextSelection(
              baseOffset: 0,
              extentOffset: paragraph.text.toPlainText().length));
          final origin = paragraph.localToGlobal(Offset.zero).dx;
          return locale.languageCode == 'ar'
              ? origin +
                  boxes.map((b) => b.right).reduce((a, b) => a > b ? a : b)
              : origin +
                  boxes.map((b) => b.left).reduce((a, b) => a < b ? a : b);
        }

        expect(edge(value), closeTo(edge(title), 1), reason: value);
      }

      expect(find.byIcon(Icons.copy), findsNothing);
      expect(find.byType(IconButton), findsNothing);
      expect(find.byType(ButtonStyleButton), findsNothing);
      expect(
        tester.widgetList<Icon>(find.byType(Icon)).map((icon) => icon.icon),
        [Icons.info_outline, Icons.mail_outline, Icons.developer_mode],
        reason: "only the three cards' own icons",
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

  for (final (locale, hint) in [
    (const Locale('ar'), 'اضغط على البريد أو الرقم لنسخه'),
    (const Locale('en'), 'Tap the email or the number to copy it'),
  ]) {
    for (final brightness in Brightness.values) {
      testWidgets(
          '${locale.languageCode}, ${brightness.name}: one muted line under '
          'the contacts says a tap copies them, 4.5:1 or more; no icon',
          (tester) async {
        await pumpAbout(tester,
            locale: locale, theme: appTheme(brightness: brightness));

        final line = find.text(hint);
        expect(line, findsOneWidget);
        expect(tester.getRect(line).top,
            greaterThan(tester.getRect(find.text(phone)).bottom),
            reason: 'under the contacts');
        final cs = appTheme(brightness: brightness).colorScheme;
        final color =
            tester.renderObject<RenderParagraph>(line).text.style!.color!;
        expect(color, cs.onSurfaceVariant, reason: 'muted');
        final page = Theme.of(tester.element(line)).scaffoldBackgroundColor;
        expect(contrastRatio(color, page), greaterThanOrEqualTo(4.5));
        expect(find.byIcon(Icons.copy), findsNothing);
      });
    }
  }
}
