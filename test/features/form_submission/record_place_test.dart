import 'package:datarunmobile/commons/custom_widgets/choice_sheet.dart';
import 'package:datarunmobile/commons/custom_widgets/place_label.dart';
import 'package:datarunmobile/core/util/contrast.dart';
import 'package:datarunmobile/data/record_placement.dart';
import 'package:datarunmobile/database/app_database.dart';
import 'package:datarunmobile/di/injection.dart';
import 'package:datarunmobile/features/form_submission/presentation/form_flow_bootstrapper.dart';
import 'package:datarunmobile/features/form_submission/presentation/record_place.dart';
import 'package:datarunmobile/generated/l10n.dart';
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart' show RenderParagraph;
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../support/app_theme.dart';
import '../../support/place_finders.dart';
import '../../support/placement_forms.dart';
import '../../support/real_fonts.dart';
import '../../support/records_harness.dart';
import '../../support/sheet_heading.dart';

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
      bool placePicked = false,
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
                placePicked: placePicked,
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
      'code and its parents; «بدء» makes the record there', (tester) async {
    await tester.runAsync(store);
    final answers = await pumpAsker(tester);
    await ask(tester);

    expect(dialog, findsOneWidget);
    // The place's name, its code after it, then its parents.
    expect(
        find.text(S.current.placeCheckRecordingIn(shownPlace('Place 0415',
            code: '0415', after: ' — River District، Hill Governorate'))),
        findsOneWidget);
    expect(find.text(S.current.placeCheckNoList), findsOneWidget);
    expect(find.text('بدء'), findsOneWidget);
    expect(find.text('اختيار مكان آخر'), findsOneWidget);

    await tester.tap(find.byKey(const ValueKey('place-check-start')));
    await settle(tester);
    expect(answers, ['a-east']);
  });

  testWidgets(
      'a tap outside the question leaves it up; back leaves it and makes no '
      'record', (tester) async {
    await tester.runAsync(store);
    final answers = await pumpAsker(tester);
    await ask(tester);
    await tester.tapAt(const Offset(4, 4));
    await settle(tester);
    expect(dialog, findsOneWidget, reason: 'a stray touch costs nothing');
    expect(answers, isEmpty);

    await tester.binding.handlePopRoute();
    await settle(tester);
    expect(dialog, findsNothing);
    expect(answers, [null]);
  });

  testWidgets(
      'no question for a place just picked from a sheet that named it, nor '
      'where the phone already holds a record of the form', (tester) async {
    await tester.runAsync(store);
    var answers = await pumpAsker(tester, placePicked: true);
    await ask(tester);
    expect(dialog, findsNothing);
    expect(answers, ['a-east']);

    await tester.runAsync(() => storeTestRecord(db,
        id: 'east0000001', formId: listForm, assignment: 'a-east', data: {}));
    answers = await pumpAsker(tester);
    await ask(tester);
    expect(dialog, findsNothing);
    expect(answers, ['a-east']);
  });

  testWidgets(
      'with the server\'s startConfirmation off, no question: the record is '
      'made where it was started', (tester) async {
    await tester.runAsync(() async {
      await store();
      await keepTestSettings({'startConfirmation': false});
    });
    final answers = await pumpAsker(tester);
    await ask(tester);

    expect(dialog, findsNothing);
    expect(answers, ['a-east']);
  });

  testWidgets('no question when the person has no other place for the form',
      (tester) async {
    await tester.runAsync(() async {
      await store();
      await (db.delete(db.assignmentForms)
            ..where((g) => g.assignment.equals('a-north')))
          .go();
    });
    final answers = await pumpAsker(tester);
    await ask(tester);
    expect(dialog, findsNothing);
    expect(answers, ['a-east']);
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
      '«اختيار مكان آخر» lists the other places the person may add the form '
      'on, searchable; one with a list starts at once', (tester) async {
    await tester.runAsync(store);
    final answers = await pumpAsker(tester);
    await ask(tester);
    await tester.tap(find.byKey(const ValueKey('place-check-another')));
    await settle(tester);

    expectSheetHeading(tester, S.current.choosePlace, subtitle: 'Visits');
    final sheet = find.byType(ChoiceSheet<String>);
    final lines = find.descendant(of: sheet, matching: find.byType(ListTile));
    // North only: not East itself, not the view-only West, not the
    // disabled South. By code, name and nearest parent.
    expect(lines, findsOneWidget);
    expect(
        find.descendant(
            of: sheet, matching: findPlace('Place 0412', code: '0412')),
        findsOneWidget);
    expect(
        find.descendant(
            of: sheet, matching: find.textContaining('River District')),
        findsOneWidget);
    expect(
        find.descendant(
            of: sheet, matching: find.textContaining('الفريق \u20667\u2069')),
        findsNothing,
        reason: 'no other line has this place: the team tells nothing');
    await tester.tap(lines.first);
    await settle(tester);

    expect(dialog, findsNothing, reason: 'North has a list from the server');
    expect(answers, ['a-north']);
  });

  for (final (screen, scale, locale, brightness) in [
    (const Size(360, 640), 2.0, const Locale('ar'), Brightness.dark),
    (const Size(360, 640), 1.3, const Locale('ar'), Brightness.light),
    (const Size(1280, 800), 1.0, const Locale('en'), Brightness.dark),
  ]) {
    testWidgets(
        'the other places\' sheet at ${screen.width.toInt()}, text $scale, '
        '${locale.languageCode}, ${brightness.name}, keyboard up: each line '
        'names its place and nearest parent, nothing overflows',
        (tester) async {
      await tester.runAsync(store);
      final answers = <String?>[];
      tester.platformDispatcher.textScaleFactorTestValue = scale;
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
                  formId: listForm,
                  assignmentId: 'a-east',
                )),
                child: const Text('new record'),
              ),
            ),
          ),
        ),
        locale: locale,
        screen: screen,
        theme: appTheme(brightness: brightness),
        settle: false,
      );
      await ask(tester);
      await tester.tap(find.byKey(const ValueKey('place-check-another')));
      await settle(tester);
      final sheet = find.byType(ChoiceSheet<String>);
      await tester
          .tap(find.descendant(of: sheet, matching: find.byType(TextField)));
      tester.view.viewInsets = FakeViewPadding(bottom: screen.height * 3 * 0.4);
      addTearDown(tester.view.resetViewInsets);
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      final line = find.descendant(of: sheet, matching: find.byType(ListTile));
      expect(line, findsOneWidget);
      expect(isOnScreen(tester, line, screen), isTrue);
      expect(
          find.descendant(
              of: line, matching: find.textContaining('River District')),
          findsOneWidget);
      await tester.tap(line);
      await settle(tester);
      expect(answers, ['a-north']);
    });
  }

  testWidgets(
      'another place without a list, picked from «اختيار مكان آخر», is not '
      'asked about again: the sheet named it', (tester) async {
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

    expect(dialog, findsNothing);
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
        'the place bar names the place, its code and its parents, the '
        'nearest first, at '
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
      final place = find.descendant(
          of: bar, matching: findPlace('Place 0415', code: '0415'));
      expect(place, findsOneWidget);
      expect(
          find.descendant(
              of: bar,
              matching: find.text(locale.languageCode == 'ar'
                  ? 'River District، Hill Governorate'
                  : 'River District, Hill Governorate')),
          findsOneWidget);
      expect(tester.takeException(), isNull);
      // With the keyboard up the bar stays above the field, one line.
      tester.view.viewInsets = FakeViewPadding(bottom: screen.height * 3 / 2);
      addTearDown(tester.view.resetViewInsets);
      await tester.tap(find.byType(TextField));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      expect(isOnScreen(tester, bar, screen), isTrue);
      // One line, the place's name and code, leaves the form its room.
      expect(
          find.descendant(
              of: bar, matching: find.textContaining('River District')),
          findsNothing);
      expect(place, findsOneWidget);
      expect(tester.widget<PlaceLabel>(place).layout, PlaceLabelLayout.oneLine,
          reason: 'the name cut first, the code kept');
      final line = tester.getSize(place);
      expect(tester.getSize(bar).height, lessThanOrEqualTo(line.height + 16),
          reason: 'one line and its padding');

      // The keyboard down, the parents come back.
      tester.view.resetViewInsets();
      await tester.pumpAndSettle();
      expect(
          find.descendant(
              of: bar, matching: find.textContaining('River District')),
          findsOneWidget);
    });
  }

  testWidgets(
      'the place bar\'s tooltip and what a screen reader says name the '
      'place as the bar shows it: its name, then its code, then its parents',
      (tester) async {
    await tester.runAsync(store);
    final semantics = tester.ensureSemantics();
    await pumpRecordsScreen(
      tester,
      Scaffold(body: RecordPlaceBar(database: db, assignmentId: 'a-east')),
      locale: const Locale('ar'),
      screen: const Size(360, 640),
      settle: false,
    );
    await settle(tester);
    const parents = ' — River District، Hill Governorate';
    final bar = find.byKey(const ValueKey('record-place-bar'));
    expect(
        tester
            .widget<Tooltip>(
                find.ancestor(of: bar, matching: find.byType(Tooltip)))
            .message,
        'Place 0415 0415$parents');
    expect(
        find.bySemanticsLabel('${S.current.place}: Place 0415, 0415$parents'),
        findsOneWidget);
    semantics.dispose();
  });

  testWidgets(
      'with the keyboard up the place bar slides to one line, and back, '
      'never in one jump: the form under the finger moves smoothly',
      (tester) async {
    await tester.runAsync(store);
    await pumpRecordsScreen(
      tester,
      Scaffold(
        body: Column(children: [
          RecordPlaceBar(database: db, assignmentId: 'a-east'),
          const Expanded(child: TextField()),
        ]),
      ),
      locale: const Locale('ar'),
      screen: const Size(360, 640),
      settle: false,
    );
    await settle(tester);
    final bar = find.byKey(const ValueKey('record-place-bar'));
    final full = tester.getSize(bar).height;

    tester.view.viewInsets = const FakeViewPadding(bottom: 640 * 3 / 2);
    addTearDown(tester.view.resetViewInsets);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 60));
    final sliding = tester.getSize(bar).height;
    await tester.pump(const Duration(milliseconds: 600));
    final compact = tester.getSize(bar).height;
    expect(compact, lessThan(full));
    expect(sliding, lessThan(full), reason: 'it slides at once');
    expect(sliding, greaterThan(compact), reason: 'not in one jump');

    tester.view.resetViewInsets();
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 60));
    final back = tester.getSize(bar).height;
    await tester.pump(const Duration(milliseconds: 600));
    expect(back, greaterThan(compact));
    expect(back, lessThan(full), reason: 'not in one jump');
    expect(tester.getSize(bar).height, full);
  });

  testWidgets(
      'given the place read before the form opens, the bar shows on the '
      'form\'s first frame: the form does not jump down under a finger',
      (tester) async {
    final line = (await tester.runAsync(() async {
      await store();
      return RecordPlacement(db).placeLineOf(assignmentId: 'a-east');
    }))!;
    await pumpRecordsScreen(
      tester,
      Scaffold(
        body: Column(children: [
          RecordPlaceBar(
              database: db, assignmentId: 'a-east', initialLine: line),
          const Expanded(child: TextField()),
        ]),
      ),
      locale: const Locale('ar'),
      screen: const Size(360, 640),
      settle: false,
    );
    final bar = find.byKey(const ValueKey('record-place-bar'));
    expect(bar, findsOneWidget, reason: 'on the first frame');
    final field = tester.getTopLeft(find.byType(TextField));
    await settle(tester);
    expect(tester.getTopLeft(find.byType(TextField)), field,
        reason: 'nothing moves once the place is read again');
  });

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
      // Every text as painted, the place's muted code too.
      var texts = 0;
      for (final paragraph in tester.renderObjectList<RenderParagraph>(
          find.descendant(of: bar, matching: find.byType(RichText)))) {
        paragraph.text.visitChildren((span) {
          final color = span.style?.color;
          if (span is TextSpan && span.text != null && color != null) {
            texts++;
            expect(contrastRatio(Color.alphaBlend(color, fill), fill),
                greaterThanOrEqualTo(4.5),
                reason: span.text);
          }
          return true;
        });
      }
      expect(texts, greaterThanOrEqualTo(3),
          reason: 'the name, the code and the parents');
    });
  }

  for (final brightness in Brightness.values) {
    testWidgets(
        'behind the question the flow says it opens the form, readable '
        '(4.5:1) in the app\'s ${brightness.name} theme, and claims no draft',
        (tester) async {
      await tester.runAsync(store);
      await pumpRecordsScreen(
        tester,
        const FormFlowBootstrapper(formId: listForm, assignmentId: 'a-east'),
        locale: const Locale('ar'),
        screen: const Size(360, 640),
        theme: appTheme(brightness: brightness),
        settle: false,
      );
      for (var i = 0; i < 6; i++) {
        await tester.runAsync(
            () => Future<void>.delayed(const Duration(milliseconds: 20)));
        await tester.pump(const Duration(milliseconds: 50));
      }
      expect(dialog, findsOneWidget);
      final flow = find.byType(FormFlowBootstrapper);
      final texts = tester.widgetList<Text>(find.descendant(
          of: find.descendant(of: flow, matching: find.byType(Scaffold)),
          matching: find.byType(Text)));
      expect(texts.map((t) => t.data), [S.current.openingForm]);
      final background =
          Theme.of(tester.element(flow)).scaffoldBackgroundColor;
      final shown = tester.renderObject<RenderParagraph>(find.descendant(
          of: flow, matching: find.text(S.current.openingForm)));
      expect(contrastRatio(shown.text.style!.color!, background),
          greaterThanOrEqualTo(4.5));
    });
  }

  for (final (screen, scale, brightness) in [
    (const Size(360, 640), 1.0, Brightness.light),
    (const Size(360, 640), 2.0, Brightness.dark),
  ]) {
    testWidgets(
        'when the form cannot be opened, the flow stops its progress, says '
        'so and what to do, and offers «رجوع», which leaves '
        '(${screen.width.toInt()} dp, text $scale, ${brightness.name})',
        (tester) async {
      await tester.runAsync(store);
      // Whether «رجوع» is on the screen is measured in a phone's fonts:
      // the test font draws each glyph an em wide.
      await tester.runAsync(loadRealFonts);
      tester.platformDispatcher.textScaleFactorTestValue = scale;
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      await pumpRecordsScreen(
        tester,
        Builder(
          builder: (context) => Scaffold(
            body: Center(
              child: FilledButton(
                onPressed: () => Navigator.of(context).push(MaterialPageRoute(
                    builder: (_) => const FormFlowBootstrapper(
                        submissionId: 'nothing0001'))),
                child: const Text('open'),
              ),
            ),
          ),
        ),
        locale: const Locale('ar'),
        screen: screen,
        theme: withRealFonts(appTheme(brightness: brightness)),
        settle: false,
      );
      await tester.tap(find.text('open'));
      for (var i = 0; i < 8; i++) {
        await tester.runAsync(
            () => Future<void>.delayed(const Duration(milliseconds: 20)));
        await tester.pump(const Duration(milliseconds: 50));
      }
      final flow = find.byType(FormFlowBootstrapper);
      expect(flow, findsOneWidget);
      expect(
          find.descendant(
              of: flow, matching: find.byType(CircularProgressIndicator)),
          findsNothing,
          reason: 'no progress spins for what will not come');
      expect(find.text(S.current.openingFormFailed), findsOneWidget);
      expect(tester.takeException(), isNull, reason: 'no overflow');
      // Readable as painted on the page: its words 4.5:1, its icon 3:1.
      final page = Theme.of(tester.element(flow)).scaffoldBackgroundColor;
      for (final paragraph in tester.renderObjectList<RenderParagraph>(
          find.descendant(
              of: find.descendant(of: flow, matching: find.byType(Column)),
              matching: find.byType(RichText)))) {
        if (paragraph.text.toPlainText() == S.current.goBack) continue;
        expect(contrastRatio(paragraph.text.style!.color!, page),
            greaterThanOrEqualTo(4.5),
            reason: paragraph.text.toPlainText());
      }
      final icon = tester.widget<Icon>(
          find.descendant(of: flow, matching: find.byIcon(Icons.error_outline)));
      expect(contrastRatio(icon.color!, page), greaterThanOrEqualTo(3));
      final back = find.byKey(const ValueKey('form-flow-back'));
      expect(isOnScreen(tester, back, screen), isTrue);
      await tester.tap(back);
      await tester.pumpAndSettle();
      expect(flow, findsNothing, reason: '«رجوع» leaves');
    });
  }

  testWidgets(
      'the form flow: backing out makes no record; «بدء» makes it on the '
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
    await tester.binding.handlePopRoute();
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
