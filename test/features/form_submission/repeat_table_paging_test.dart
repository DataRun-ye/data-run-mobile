import 'package:data_table_2/data_table_2.dart';
import 'package:datarunmobile/app/di/injection.dart';
import 'package:datarunmobile/commons/custom_widgets/table_pager.dart';
import 'package:datarunmobile/core/form/builder/form_element_builder.dart';
import 'package:datarunmobile/core/form/builder/form_element_control_builder.dart';
import 'package:datarunmobile/core/form/ui/factories/hint_provider.dart';
import 'package:datarunmobile/core/form/ui/factories/hint_provider_impl.dart';
import 'package:datarunmobile/data/form_template_repository.dart';
import 'package:datarunmobile/database/app_database.dart';
import 'package:datarunmobile/database/shared/form_template_model.dart';
import 'package:datarunmobile/database/shared/submission_status.dart';
import 'package:datarunmobile/features/form_submission/application/element/form_element.dart';
import 'package:datarunmobile/features/form_submission/application/element/form_instance.dart';
import 'package:datarunmobile/features/form_submission/application/element/form_metadata.dart';
import 'package:datarunmobile/features/form_submission/application/field_context_registry.dart';
import 'package:datarunmobile/features/form_submission/application/form_scope.dart';
import 'package:datarunmobile/features/form_submission/presentation/form_submission_screen.widget.dart';
import 'package:datarunmobile/generated/l10n.dart';
import 'package:drift/drift.dart' show Value;
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart' show RenderParagraph;
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:reactive_forms/reactive_forms.dart';

import '../../support/app_theme.dart';
import '../../support/placement_forms.dart';
import '../../support/real_fonts.dart';
import '../../support/records_harness.dart';

/// A repeat's table on the form screen, paged by the app's pager, at
/// 360 dp and text 2.0 in the fonts a phone draws: it fits, and the page
/// holds what the person just did. Member n is aged 1000 + n, so an age
/// never reads as a row's number. Every name and value is invented.
void main() {
  late AppDatabase db;
  late FormInstance instance;

  setUpAll(loadRealFonts);

  /// The form, its record holding [members] members, and the form screen's
  /// scope.
  Future<void> store(int members, {int values = 0}) async {
    await appLocator.reset();
    db = AppDatabase(executor: NativeDatabase.memory(), userId: 'paging-test');
    appLocator
      ..registerSingleton<AppDatabase>(db)
      ..registerSingleton<HintProvider>(const HintProviderImpl());
    final stored = {
      'main': {
        'members': [
          for (var i = 1; i <= members; i++)
            {
              '_id': 'mem$i',
              'age': 1000 + i,
              for (var v = 1; v <= values; v++) 'note$v': 'Note $v of $i',
            },
        ],
      },
    };
    final FormTemplateModel form =
        await storeTestForm(db, 'form-paging', label: 'Visit', sections: [
      testSection('main', label: 'The visit'),
      testSection('main.members',
          repeatable: true, order: 2, label: 'Its members'),
    ], fields: [
      testField('day01', 'day', 'Text', 'main', 'Day'),
      testField('age01', 'age', 'Integer', 'main.members', 'Age'),
      for (var v = 1; v <= values; v++)
        testField('not0$v', 'note$v', 'Text', 'main.members', 'Note $v'),
    ]);
    await storeTestAssignment(db,
        assignment: 'a-1',
        orgUnit: 'ou-1',
        orgUnitName: 'North',
        orgUnitCode: '0412');
    await storeTestPlace(db, 'ou-1', name: 'North', code: '0412');
    await grantTestForm(db, 'form-paging', ['a-1']);
    await db.into(db.dataInstances).insert(DataInstancesCompanion.insert(
          id: 'rec00000001',
          formTemplate: 'form-paging',
          templateVersion: testVersionId('form-paging', 1),
          assignment: const Value('a-1'),
          syncState: InstanceSyncStatus.draft,
          isToUpdate: false,
          formData: Value(stored),
        ));
    final repository = FormTemplateRepository.inMemory(formTemplateModel: form);
    final group = FormGroup(
        FormElementControlBuilder.formDataControls(repository, stored));
    final root = Section(
      template: repository.rootSection,
      form: group,
      elements: FormElementBuilder.buildFormElements(group, repository,
          initialFormValue: stored),
    )
      ..bindControlReferences()
      ..resolveDependencies()
      ..evaluate(emitEvent: false);
    instance = FormInstance(
      submissionId: 'rec00000001',
      entryStarted: DateTime(2026),
      enabled: true,
      form: group,
      rootSection: root,
      formFlatTemplate: repository,
      formMetadata: FormMetadata(
          formId: 'form-paging',
          versionUid: testVersionId('form-paging', 1),
          submission: 'rec00000001',
          assignmentId: 'a-1'),
      fieldKeysRegistery: FieldContextRegistry(),
    );
    await openFormScope('rec00000001', (getIt) async {
      getIt
        ..registerSingleton<FormTemplateRepository>(repository)
        ..registerSingleton<FormInstance>(instance)
        ..registerSingleton<FieldContextRegistry>(instance.fieldKeysRegistery);
    });
  }

  tearDown(() async {
    await closeFormScope('rec00000001');
    instance.dispose();
    await db.close();
    await appLocator.reset();
  });

  Future<void> settle(WidgetTester tester) async {
    for (var i = 0; i < 4; i++) {
      await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 20)));
      await tester.pumpAndSettle();
    }
  }

  /// The form screen on the record of [members] members, scrolled to the
  /// repeat's pager.
  Future<void> openForm(WidgetTester tester,
      {required int members,
      int values = 0,
      double textScale = 2.0,
      Locale locale = const Locale('ar')}) async {
    await tester.runAsync(() => store(members, values: values));
    tester.view.devicePixelRatio = 3;
    tester.view.physicalSize = const Size(360, 640) * 3;
    addTearDown(tester.view.reset);
    tester.platformDispatcher.textScaleFactorTestValue = textScale;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    await tester.pumpWidget(ProviderScope(
      child: MaterialApp(
        locale: locale,
        theme: withRealFonts(appTheme()),
        localizationsDelegates: const [
          S.delegate,
          GlobalMaterialLocalizations.delegate,
          GlobalCupertinoLocalizations.delegate,
          GlobalWidgetsLocalizations.delegate,
        ],
        supportedLocales: S.delegate.supportedLocales,
        home: FormSubmissionScreen(
          submissionId: 'rec00000001',
          formId: 'form-paging',
          versionId: testVersionId('form-paging', 1),
          assignmentId: 'a-1',
        ),
      ),
    ));
    await S.load(locale);
    await settle(tester);
    await tester.scrollUntilVisible(find.byType(TablePager), 200,
        scrollable: find.byType(Scrollable).first);
    await settle(tester);
  }

  Finder inTable(Finder finder) =>
      find.descendant(of: find.byType(PaginatedDataTable2), matching: finder);
  Finder inPager(Finder finder) =>
      find.descendant(of: find.byType(TablePager), matching: finder);

  MaterialLocalizations words(WidgetTester tester) =>
      MaterialLocalizations.of(tester.element(find.byType(TablePager)));

  /// The members on the page shown, by their ages.
  List<int> shown(WidgetTester tester) => [
        for (final element in inTable(find.byType(Text)).evaluate())
          if (int.tryParse((element.widget as Text).data ?? '') case final age?
              when age > 1000)
            age - 1000,
      ];

  /// The pager's count of the rows shown.
  String count(WidgetTester tester) => tester
      .widget<Text>(inPager(find.byWidgetPredicate(
          (widget) =>
              widget is Text &&
              // Two numbers or more: the rows shown, not the rows a page.
              RegExp(r'\d\D+\d').hasMatch(widget.data ?? ''))))
      .data!;

  /// Scrolls [finder] into view below the pinned bands (they cover the
  /// screen's top) and taps it.
  Future<void> reveal(WidgetTester tester, Finder finder) async {
    Scrollable.ensureVisible(tester.element(finder), alignment: 0.7);
    await tester.pumpAndSettle();
  }

  Future<void> tapPage(WidgetTester tester, String tooltip) async {
    final button = inPager(find.byTooltip(tooltip));
    await reveal(tester, button);
    await tester.tap(button);
    await settle(tester);
  }

  /// Saves the row open in its editor, with the age [age].
  Future<void> saveRow(WidgetTester tester, int age) async {
    final field = find.byWidgetPredicate((widget) => widget is EditableText);
    await tester.enterText(field.last, '$age');
    await settle(tester);
    await tester.tap(find.byTooltip(S.current.saveAndClose));
    await settle(tester);
  }

  testWidgets(
      'the pager fits at 360 dp and text 2.0: first, previous, the count, '
      'next, last and the rows a page whole, on screen, none over another',
      (tester) async {
    await openForm(tester, members: 300);
    final l = words(tester);
    expect(tester.takeException(), isNull);
    expect(count(tester), l.pageRowsInfoTitle(1, 5, 300, false));
    final paragraph =
        tester.renderObject<RenderParagraph>(inPager(find.text(count(tester))));
    expect(paragraph.didExceedMaxLines, isFalse, reason: 'the count, cut');
    final rects = <Rect>[tester.getRect(inPager(find.text(count(tester))))];
    for (final tip in [
      l.firstPageTooltip,
      l.previousPageTooltip,
      l.nextPageTooltip,
      l.lastPageTooltip,
      l.rowsPerPageTitle,
    ]) {
      final control = inPager(find.byTooltip(tip));
      expect(control, findsOneWidget, reason: tip);
      await reveal(tester, control);
      final rect = tester.getRect(control);
      expect(rect.left, greaterThanOrEqualTo(0), reason: tip);
      expect(rect.right, lessThanOrEqualTo(360), reason: tip);
      rects.add(rect);
    }
    for (var i = 0; i < rects.length; i++) {
      for (var j = i + 1; j < rects.length; j++) {
        final over = rects[i].intersect(rects[j]);
        expect(over.width <= 0 || over.height <= 0, isTrue,
            reason: '${rects[i]} over ${rects[j]}');
      }
    }
    await tapPage(tester, l.lastPageTooltip);
    expect(count(tester), l.pageRowsInfoTitle(296, 300, 300, false));
    expect(shown(tester), [296, 297, 298, 299, 300]);
    // The page's rows show whole: the table never scrolls them inside it.
    final inside = [
      for (final scrollable in tester
          .stateList<ScrollableState>(inTable(find.byType(Scrollable))))
        if (scrollable.position.axis == Axis.vertical) scrollable.position,
    ];
    expect(inside, isNotEmpty);
    for (final position in inside) {
      expect(position.maxScrollExtent, 0);
    }
    expect(tester.takeException(), isNull);
  });

  /// Taps the table's «+», which opens a new row's editor.
  Future<void> add(WidgetTester tester) async {
    final plus = find.byKey(const ValueKey('repeat-add'));
    await reveal(tester, plus);
    await tester.tap(plus);
    await settle(tester);
  }

  testWidgets(
      'a 6th row added and saved shows: the table goes to page 2, with it',
      (tester) async {
    await openForm(tester, members: 5);
    final l = words(tester);
    expect(shown(tester), [1, 2, 3, 4, 5]);

    await add(tester);
    await saveRow(tester, 1006);

    expect(count(tester), l.pageRowsInfoTitle(6, 6, 6, false));
    expect(shown(tester), [6]);
    expect(tester.takeException(), isNull);
  });

  testWidgets(
      'rows added with «save and add another» show the page of the last '
      'saved; a new row left unsaved leaves the page as it was',
      (tester) async {
    await openForm(tester, members: 9);
    final l = words(tester);

    await add(tester);
    final field = find.byWidgetPredicate((widget) => widget is EditableText);
    await tester.enterText(field.last, '1010');
    await settle(tester);
    await tester.tap(find.byTooltip(S.current.addNew));
    await settle(tester);
    await saveRow(tester, 1011);
    expect(count(tester), l.pageRowsInfoTitle(11, 11, 11, false));
    expect(shown(tester), [11]);

    await tapPage(tester, l.firstPageTooltip);
    await add(tester);
    await tester.binding.handlePopRoute();
    await settle(tester);
    expect(count(tester), l.pageRowsInfoTitle(1, 5, 11, false));
    expect(shown(tester), [1, 2, 3, 4, 5]);
    expect(tester.takeException(), isNull);
  });

  testWidgets(
      'a row edited on page 2 is saved and the table stays on page 2, with '
      'the row\'s new value', (tester) async {
    await openForm(tester, members: 7);
    final l = words(tester);
    await tapPage(tester, l.nextPageTooltip);
    expect(shown(tester), [6, 7]);

    final edit = inTable(find.byIcon(Icons.edit)).first;
    await reveal(tester, edit);
    await tester.tap(edit);
    await settle(tester);
    await saveRow(tester, 1066);

    expect(count(tester), l.pageRowsInfoTitle(6, 7, 7, false));
    expect(shown(tester), [66, 7]);
    expect(tester.takeException(), isNull);
  });

  testWidgets('the last row of page 2 deleted, the table goes back to page 1',
      (tester) async {
    await openForm(tester, members: 6);
    final l = words(tester);
    await tapPage(tester, l.nextPageTooltip);
    expect(shown(tester), [6]);

    final delete = inTable(find.byIcon(Icons.delete));
    await reveal(tester, delete);
    await tester.tap(delete);
    await settle(tester);
    await tester.tap(find.widgetWithText(ElevatedButton, S.current.delete));
    await settle(tester);

    expect(count(tester), l.pageRowsInfoTitle(1, 5, 5, false));
    expect(shown(tester), [1, 2, 3, 4, 5]);
    expect(tester.takeException(), isNull);
  });

  testWidgets(
      'a change of the rows a page keeps the rows shown in view: the page at '
      'the new size that holds the first row shown', (tester) async {
    await openForm(tester, members: 12);
    final l = words(tester);
    Future<void> choose(int size) async {
      final menu = inPager(find.byTooltip(l.rowsPerPageTitle));
      await reveal(tester, menu);
      await tester.tap(menu);
      await tester.pumpAndSettle();
      await tester.tap(find.text(S.current.rowsAPage(size)).last);
      await settle(tester);
    }

    await tapPage(tester, l.lastPageTooltip);
    expect(shown(tester), [11, 12]);
    await choose(10);
    expect(count(tester), l.pageRowsInfoTitle(11, 12, 12, false));
    expect(shown(tester), [11, 12]);
    await tapPage(tester, l.previousPageTooltip);
    expect(shown(tester), [for (var i = 1; i <= 10; i++) i]);
    await choose(5);
    expect(count(tester), l.pageRowsInfoTitle(1, 5, 12, false));
    await tapPage(tester, l.nextPageTooltip);
    expect(shown(tester), [6, 7, 8, 9, 10]);
    await choose(10);
    expect(count(tester), l.pageRowsInfoTitle(1, 10, 12, false),
        reason: 'row 6 on the first page of 10');
    expect(tester.takeException(), isNull);
  });

  for (final (locale, rightToLeft) in [
    (const Locale('ar'), true),
    (const Locale('en'), false),
  ]) {
    for (final scale in [1.0, 2.0]) {
      testWidgets(
          'in ${locale.languageCode} at 360 dp and text $scale, a row of '
          'four values: its checkbox, edit and delete at its start, on '
          'screen without scrolling sideways', (tester) async {
        await openForm(tester,
            members: 3, values: 3, locale: locale, textScale: scale);
        final screen = Rect.fromLTWH(0, 0, 360, 640);
        final firstRow = [
          inTable(find.byType(Checkbox)).at(1),
          inTable(find.byIcon(Icons.edit)).first,
          inTable(find.byIcon(Icons.delete)).first,
        ];
        await reveal(tester, firstRow.last);
        for (final control in firstRow) {
          final box = tester.getRect(control);
          expect(
              screen.contains(box.topLeft) && screen.contains(box.bottomRight),
              isTrue,
              reason: '$control at $box');
        }
        // At the row's start: before the number, in the text's direction.
        final delete = tester.getCenter(firstRow.last).dx;
        final number = tester.getCenter(inTable(find.text('#'))).dx;
        expect(delete > number, rightToLeft);
        expect(tester.takeException(), isNull);
      });
    }

    testWidgets(
        'in ${locale.languageCode} the table and its pager run with the '
        'text: the row\'s number at the ${rightToLeft ? 'right' : 'left'}, '
        'first to last from there', (tester) async {
      await openForm(tester, members: 12, locale: locale);
      final l = words(tester);
      final xs = [
        for (final tip in [
          l.firstPageTooltip,
          l.previousPageTooltip,
          l.nextPageTooltip,
          l.lastPageTooltip,
        ])
          tester.getCenter(inPager(find.byTooltip(tip))).dx,
      ];
      final order = [...xs]..sort();
      expect(xs, rightToLeft ? order.reversed.toList() : order);
      final number = tester.getCenter(inTable(find.text('#'))).dx;
      final age = tester.getCenter(inTable(find.text('Age'))).dx;
      expect(number > age, rightToLeft);
      expect(tester.takeException(), isNull);
    });
  }
}
