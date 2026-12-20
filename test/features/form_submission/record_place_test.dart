import 'package:datarunmobile/commons/custom_widgets/choice_sheet.dart';
import 'package:datarunmobile/core/util/contrast.dart';
import 'package:datarunmobile/database/app_database.dart';
import 'package:datarunmobile/di/injection.dart';
import 'package:datarunmobile/features/form_submission/presentation/form_flow_bootstrapper.dart';
import 'package:datarunmobile/features/form_submission/presentation/record_place.dart';
import 'package:datarunmobile/generated/l10n.dart';
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../support/app_theme.dart';
import '../../support/placement_forms.dart';
import '../../support/records_harness.dart';

/// Wrong-place prevention: the form screen names the record's place, and a
/// new record of a form with a list field, in a place with no list from the
/// server, is made only once the person says the place is right.
///
/// Every place, team and name here is invented.
void main() {
  late AppDatabase db;

  setUp(() async {
    await appLocator.reset();
    SharedPreferences.setMockInitialValues({});
    db = AppDatabase(executor: NativeDatabase.memory(), userId: 'test-user');
    appLocator.registerSingleton<AppDatabase>(db);
  });

  tearDown(() async {
    await db.close();
    await appLocator.reset();
  });

  /// East (no list) and North (a server list) under one district, both
  /// granted the list form; West granted it view-only; South disabled.
  Future<void> store() async {
    await storeTestTeam(db, 'team-7', code: '7');
    await storeListForm(db);
    await storeStockForm(db);
    for (final (assignment, place, code, disabled) in [
      ('a-east', 'ou-east', '0415', false),
      ('a-north', 'ou-north', '0412', false),
      ('a-west', 'ou-west', '0418', false),
      ('a-south', 'ou-south', '0413', true),
    ]) {
      await storeTestAssignment(db,
          assignment: assignment,
          orgUnit: place,
          team: 'team-7',
          disabled: disabled);
      await storeTestPlace(db, place,
          name: 'Place $code',
          code: code,
          level: 3,
          parents: ['ou-gov', 'ou-dist']);
      await grantForm(db, assignment, listForm, add: assignment != 'a-west');
      await grantForm(db, assignment, stockForm);
    }
    await storeTestPlace(db, 'ou-gov', name: 'Hill Governorate');
    await storeTestPlace(db, 'ou-dist',
        name: 'River District', level: 2, parents: ['ou-gov']);
    await storeEntry(db, 'n0000000001', 'ou-north');
  }

  /// A screen whose button asks [confirmNewRecordPlace] and keeps its answer.
  Future<List<String?>> pumpAsker(WidgetTester tester,
      {String formId = listForm,
      String assignmentId = 'a-east',
      Locale locale = const Locale('ar'),
      Size screen = const Size(360, 640),
      double textScale = 1}) async {
    final answers = <String?>[];
    tester.platformDispatcher.textScaleFactorTestValue = textScale;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    await pumpRecordsScreen(
      tester,
      Scaffold(
        body: Builder(
          builder: (context) => Center(
            child: FilledButton(
              onPressed: () async => answers.add(await confirmNewRecordPlace(
                context,
                database: db,
                formId: formId,
                assignmentId: assignmentId,
              )),
              child: const Text('new record'),
            ),
          ),
        ),
      ),
      locale: locale,
      screen: screen,
      settle: false,
    );
    return answers;
  }

  Future<void> settle(WidgetTester tester) async {
    for (var i = 0; i < 6; i++) {
      await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 20)));
      await tester.pumpAndSettle();
    }
  }

  Future<void> ask(WidgetTester tester) async {
    await tester.tap(find.text('new record'));
    await settle(tester);
  }

  final dialog = find.byKey(const ValueKey('place-check'));

  testWidgets(
      'a place with no server list: one confirmation names the place, its '
      'code and its parents; «ابدأ» makes the record there', (tester) async {
    await tester.runAsync(store);
    final answers = await pumpAsker(tester);
    await ask(tester);

    expect(dialog, findsOneWidget);
    expect(
        find.text(S.current.placeCheckRecordingIn(
            'Place 0415 (0415) — Hill Governorate › River District')),
        findsOneWidget);
    expect(find.text(S.current.placeCheckNoList), findsOneWidget);
    expect(find.text('ابدأ'), findsOneWidget);
    expect(find.text('اختر مكانًا آخر'), findsOneWidget);

    await tester.tap(find.byKey(const ValueKey('place-check-start')));
    await settle(tester);
    expect(answers, ['a-east']);
  });

  testWidgets('backing out of the confirmation makes no record', (tester) async {
    await tester.runAsync(store);
    final answers = await pumpAsker(tester);
    await ask(tester);
    await tester.tapAt(const Offset(4, 4));
    await settle(tester);
    expect(dialog, findsNothing);
    expect(answers, [null]);
  });

  testWidgets(
      'no question where the place has a server list, nor for a form '
      'without a list field', (tester) async {
    await tester.runAsync(store);
    var answers = await pumpAsker(tester, assignmentId: 'a-north');
    await ask(tester);
    expect(dialog, findsNothing);
    expect(answers, ['a-north']);

    answers = await pumpAsker(tester, formId: stockForm);
    await ask(tester);
    expect(dialog, findsNothing);
    expect(answers, ['a-east']);
  });

  testWidgets(
      '«اختر مكانًا آخر» lists the other places the person may add the form '
      'on, searchable; one with a list starts at once', (tester) async {
    await tester.runAsync(store);
    final answers = await pumpAsker(tester);
    await ask(tester);
    await tester.tap(find.byKey(const ValueKey('place-check-another')));
    await settle(tester);

    final sheet = find.byType(ChoiceSheet<String>);
    final lines = find.descendant(of: sheet, matching: find.byType(ListTile));
    // North only: not East itself, not the view-only West, not the
    // disabled South.
    expect(lines, findsOneWidget);
    expect(find.descendant(of: sheet, matching: find.text('0412 Place 0412')),
        findsOneWidget);
    await tester.tap(lines.first);
    await settle(tester);

    expect(dialog, findsNothing, reason: 'North has a list from the server');
    expect(answers, ['a-north']);
  });

  testWidgets('another place without a list is asked about in its turn',
      (tester) async {
    await tester.runAsync(() async {
      await store();
      await (db.delete(db.referenceEntries)).go();
    });
    final answers = await pumpAsker(tester);
    await ask(tester);
    await tester.tap(find.byKey(const ValueKey('place-check-another')));
    await settle(tester);
    await tester.tap(find.descendant(
        of: find.byType(ChoiceSheet<String>),
        matching: find.byType(ListTile)));
    await settle(tester);

    expect(
        find.textContaining('Place 0412 (0412)', findRichText: true),
        findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('place-check-start')));
    await settle(tester);
    expect(answers, ['a-north']);
  });

  for (final (screen, scale, locale) in [
    (const Size(360, 640), 1.0, const Locale('ar')),
    (const Size(360, 640), 2.0, const Locale('ar')),
    (const Size(360, 640), 1.3, const Locale('en')),
    (const Size(1280, 800), 1.3, const Locale('ar')),
    (const Size(1920, 1080), 2.0, const Locale('ar')),
  ]) {
    testWidgets(
        'the confirmation fits ${screen.width.toInt()}x'
        '${screen.height.toInt()} at text $scale, ${locale.languageCode}: '
        'both answers on screen', (tester) async {
      await tester.runAsync(store);
      await pumpAsker(tester,
          screen: screen, textScale: scale, locale: locale);
      await ask(tester);
      expect(tester.takeException(), isNull);
      for (final key in ['place-check-start', 'place-check-another']) {
        final button = find.byKey(ValueKey(key));
        await tester.ensureVisible(button);
        await tester.pumpAndSettle();
        expect(isOnScreen(tester, button, screen), isTrue, reason: key);
      }
    });
  }

  for (final (screen, scale, locale) in [
    (const Size(360, 640), 1.0, const Locale('ar')),
    (const Size(360, 640), 2.0, const Locale('ar')),
    (const Size(360, 640), 2.0, const Locale('en')),
    (const Size(1280, 800), 1.3, const Locale('ar')),
    (const Size(1920, 1080), 1.0, const Locale('ar')),
  ]) {
    testWidgets(
        'the place bar names the place, its code and its parents at '
        '${screen.width.toInt()}x${screen.height.toInt()}, text $scale, '
        '${locale.languageCode}', (tester) async {
      await tester.runAsync(store);
      tester.platformDispatcher.textScaleFactorTestValue = scale;
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      await pumpRecordsScreen(
        tester,
        Scaffold(
          appBar: AppBar(title: const Text('Visits')),
          body: Column(children: [
            RecordPlaceBar(database: db, assignmentId: 'a-east'),
            const Expanded(child: TextField()),
          ]),
        ),
        locale: locale,
        screen: screen,
        settle: false,
      );
      await settle(tester);
      final bar = find.byKey(const ValueKey('record-place-bar'));
      expect(bar, findsOneWidget);
      expect(find.descendant(of: bar, matching: find.text('Place 0415 (0415)')),
          findsOneWidget);
      expect(
          find.descendant(
              of: bar, matching: find.text('Hill Governorate › River District')),
          findsOneWidget);
      expect(tester.takeException(), isNull);
      // With the keyboard up the bar stays whole above the field.
      tester.view.viewInsets = FakeViewPadding(bottom: screen.height * 3 / 2);
      addTearDown(tester.view.resetViewInsets);
      await tester.tap(find.byType(TextField));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      expect(isOnScreen(tester, bar, screen), isTrue);
      expect(tester.getSize(bar).height, lessThan(screen.height / 4));
    });
  }

  for (final brightness in Brightness.values) {
    testWidgets('the place bar reads 4.5:1 or more in the app\'s '
        '${brightness.name} theme', (tester) async {
      await tester.runAsync(store);
      await pumpRecordsScreen(
        tester,
        Scaffold(body: RecordPlaceBar(database: db, assignmentId: 'a-east')),
        locale: const Locale('ar'),
        screen: const Size(360, 640),
        theme: appTheme(brightness: brightness),
        settle: false,
      );
      await settle(tester);
      final bar = find.byKey(const ValueKey('record-place-bar'));
      final fill = tester.widget<Material>(bar).color!;
      for (final text in tester.widgetList<Text>(
          find.descendant(of: bar, matching: find.byType(Text)))) {
        expect(contrastRatio(text.style!.color!, fill),
            greaterThanOrEqualTo(4.5),
            reason: text.data);
      }
    });
  }

  testWidgets(
      'the form flow: backing out makes no record; «ابدأ» makes it on the '
      'place shown', (tester) async {
    await tester.runAsync(store);
    await pumpRecordsScreen(
      tester,
      Builder(
        builder: (context) => Scaffold(
          body: Center(
            child: FilledButton(
              onPressed: () => Navigator.of(context).push(MaterialPageRoute(
                  builder: (_) => const FormFlowBootstrapper(
                      formId: listForm, assignmentId: 'a-east'))),
              child: const Text('add'),
            ),
          ),
        ),
      ),
      locale: const Locale('ar'),
      screen: const Size(360, 640),
      settle: false,
    );
    Future<List<DataInstance>> records() async =>
        (await tester.runAsync(() => db.select(db.dataInstances).get()))!;
    // The flow's spinner turns behind the question: pump, never settle.
    Future<void> pumpFor(WidgetTester tester) async {
      for (var i = 0; i < 12; i++) {
        await tester.runAsync(
            () => Future<void>.delayed(const Duration(milliseconds: 20)));
        await tester.pump(const Duration(milliseconds: 50));
      }
    }

    await tester.tap(find.text('add'));
    await pumpFor(tester);
    expect(dialog, findsOneWidget);
    await tester.tapAt(const Offset(4, 4));
    await pumpFor(tester);
    expect(find.byType(FormFlowBootstrapper), findsNothing,
        reason: 'the flow is left');
    expect(await records(), isEmpty, reason: 'no record is made');

    await tester.tap(find.text('add'));
    await pumpFor(tester);
    await tester.tap(find.byKey(const ValueKey('place-check-start')));
    await pumpFor(tester);
    final made = await records();
    expect(made, hasLength(1));
    expect(made.single.assignment, 'a-east');
  });
}
