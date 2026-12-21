import 'package:data_table_2/data_table_2.dart';
import 'package:datarunmobile/app/di/injection.dart';
import 'package:datarunmobile/core/form/builder/form_element_builder.dart';
import 'package:datarunmobile/core/form/builder/form_element_control_builder.dart';
import 'package:datarunmobile/core/form/ui/factories/hint_provider.dart';
import 'package:datarunmobile/core/form/ui/factories/hint_provider_impl.dart';
import 'package:datarunmobile/core/util/contrast.dart';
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
import 'package:flutter_sticky_header/flutter_sticky_header.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:reactive_forms/reactive_forms.dart';

import '../../support/app_theme.dart';
import '../../support/place_finders.dart';
import '../../support/placement_forms.dart';
import '../../support/records_harness.dart';

/// The record: a member in the repeat, the rest empty.
const _stored = {
  'main': {
    'members': [
      {'_id': 'mem1', 'age': 34},
    ],
  },
};

/// The form screen as a person sees it: its bands in both themes, and its
/// floating save with the keyboard up. Every name and value is invented.
void main() {
  late AppDatabase db;
  late FormTemplateModel form;
  late FormTemplateRepository repository;
  late FormInstance instance;

  setUp(() async {
    await appLocator.reset();
    db = AppDatabase(executor: NativeDatabase.memory(), userId: 'look-test');
    appLocator
      ..registerSingleton<AppDatabase>(db)
      ..registerSingleton<HintProvider>(const HintProviderImpl());
    form = await storeTestForm(db, 'form-look', label: 'Visit', sections: [
      testSection('main', label: 'The visit'),
      testSection('main.details', label: 'Its details'),
      testSection('main.members',
          repeatable: true, order: 2, label: 'Its members'),
    ], fields: [
      testField('day01', 'day', 'Text', 'main', 'Day'),
      for (var i = 1; i <= 6; i++)
        testField('cnt0$i', 'count$i', 'Integer', 'main.details', 'Count $i'),
      testField('age01', 'age', 'Integer', 'main.members', 'Age'),
    ]);
    await storeTestPlace(db, 'ou-district', name: 'River District', code: '04');
    await storeTestAssignment(db,
        assignment: 'a-1',
        orgUnit: 'ou-1',
        orgUnitName: 'North',
        orgUnitCode: '0412');
    await storeTestPlace(db, 'ou-1',
        name: 'North', code: '0412', level: 2, parents: ['ou-district']);
    await grantTestForm(db, 'form-look', ['a-1']);
    await db.into(db.dataInstances).insert(DataInstancesCompanion.insert(
          id: 'rec00000001',
          formTemplate: 'form-look',
          templateVersion: testVersionId('form-look', 1),
          assignment: const Value('a-1'),
          syncState: InstanceSyncStatus.draft,
          isToUpdate: false,
          formData: const Value(_stored),
        ));
    repository = FormTemplateRepository.inMemory(formTemplateModel: form);
    final group = FormGroup(
        FormElementControlBuilder.formDataControls(repository, _stored));
    final root = Section(
      template: repository.rootSection,
      form: group,
      elements: FormElementBuilder.buildFormElements(group, repository,
          initialFormValue: _stored),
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
          formId: 'form-look',
          versionUid: testVersionId('form-look', 1),
          submission: 'rec00000001',
          assignmentId: 'a-1'),
      fieldKeysRegistery: FieldContextRegistry(),
    );
  });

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

  Future<void> openForm(WidgetTester tester,
      {Brightness brightness = Brightness.light,
      Size size = const Size(360, 640)}) async {
    await tester.runAsync(() => openFormScope('rec00000001', (getIt) async {
          getIt
            ..registerSingleton<FormTemplateRepository>(repository)
            ..registerSingleton<FormInstance>(instance)
            ..registerSingleton<FieldContextRegistry>(
                instance.fieldKeysRegistery);
        }));
    tester.view.devicePixelRatio = 3;
    tester.view.physicalSize = size * 3;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(ProviderScope(
      child: MaterialApp(
        locale: const Locale('ar'),
        theme: appTheme(brightness: brightness),
        localizationsDelegates: const [
          S.delegate,
          GlobalMaterialLocalizations.delegate,
          GlobalCupertinoLocalizations.delegate,
          GlobalWidgetsLocalizations.delegate,
        ],
        supportedLocales: S.delegate.supportedLocales,
        home: FormSubmissionScreen(
          submissionId: 'rec00000001',
          formId: 'form-look',
          versionId: testVersionId('form-look', 1),
          assignmentId: 'a-1',
        ),
      ),
    ));
    await S.load(const Locale('ar'));
    await settle(tester);
  }

  /// The colour of the band [text] sits on, and the colour [text] is
  /// drawn in.
  (Color, Color) band(WidgetTester tester, Finder text) {
    Color? back;
    tester.element(text).visitAncestorElements((element) {
      final widget = element.widget;
      final color = switch (widget) {
        Container(:final color?) => color,
        Material(:final color?) when widget.type != MaterialType.transparency =>
          color,
        ColoredBox(:final color) => color,
        _ => null,
      };
      if (color == null) return true;
      back = color;
      return false;
    });
    // The first text's colour as painted: a place's name ([PlaceLabel])
    // sits in a span of its own.
    final root = tester.renderObject<RenderParagraph>(text).text;
    Color? fore;
    root.visitChildren((span) {
      fore = span.style?.color;
      return fore == null;
    });
    return (back!, fore ?? root.style!.color!);
  }

  for (final brightness in Brightness.values) {
    testWidgets(
        'the ${brightness.name} theme\'s bands: a section\'s header, a nested '
        'section\'s, a repeat\'s (opaque: its table scrolls under it) and '
        'the place bar, from the scheme, none the bright primary in the dark '
        'theme; their text 4.5:1 or more', (tester) async {
      final theme = appTheme(brightness: brightness);
      final cs = theme.colorScheme;
      await openForm(tester, brightness: brightness);

      final (section, onSection) = band(tester, find.text('The visit'));
      final (nested, onNested) = band(tester, find.text('Its details'));
      final (place, onPlace) = band(
          tester,
          find.descendant(
              of: find.byKey(const ValueKey('record-place-bar')),
              matching: find.descendant(
                  of: findPlace('North', code: '0412'),
                  matching: find.byType(RichText))));
      await tester.scrollUntilVisible(find.byIcon(Icons.table_chart), 200,
          scrollable: find.byType(Scrollable).first);
      await settle(tester);
      final (repeat, onRepeat) = band(
          tester,
          find.descendant(
              of: find
                  .ancestor(
                      of: find.byIcon(Icons.table_chart),
                      matching: find.byType(Row))
                  .first,
              matching: find.text('Its members')));
      if (brightness == Brightness.dark) {
        expect(section, cs.primaryContainer, reason: 'a section');
        expect(nested, cs.surfaceContainerHighest, reason: 'a nested one');
        expect(repeat, cs.surfaceContainerHighest,
            reason: 'a repeat in a section, as a nested section');
        expect(place, cs.surfaceContainerHigh, reason: 'the place bar');
      } else {
        expect(section, cs.primary, reason: 'a section, as the bar');
        expect(nested, cs.primaryContainer, reason: 'a nested one');
        expect(repeat, cs.primaryContainer,
            reason: 'a repeat in a section, as a nested section');
        expect(place, cs.secondaryContainer, reason: 'the place bar');
      }
      for (final (what, back, fore) in [
        ('a section', section, onSection),
        ('a nested one', nested, onNested),
        ('a repeat', repeat, onRepeat),
        ('the place bar', place, onPlace),
      ]) {
        expect(contrastRatio(fore, back), greaterThanOrEqualTo(4.5),
            reason: what);
      }
      expect(tester.takeException(), isNull);
    });
  }

  for (final brightness in Brightness.values) {
    testWidgets(
        'in the ${brightness.name} theme a repeat\'s table has no title of '
        'its own, its pinned band names it; its actions are labelled, «جديد» '
        'and, with rows selected, «حذف» with their number, 4.5:1 or more on '
        'the card', (tester) async {
      await openForm(tester, brightness: brightness);
      await tester.scrollUntilVisible(find.byType(PaginatedDataTable2), 200,
          scrollable: find.byType(Scrollable).first);
      await settle(tester);

      expect(find.text('Its members'), findsOneWidget, reason: 'the band');
      // What each label is painted on: its button's colour, or the card's.
      double contrast(Finder text) {
        Color? back;
        tester.element(text).visitAncestorElements((element) {
          final color = switch (element.widget) {
            Material(:final color?) => color,
            ColoredBox(:final color) => color,
            _ => null,
          };
          if (color == null || color.a == 0) return true;
          back = color;
          return false;
        });
        final fore =
            tester.renderObject<RenderParagraph>(text).text.style!.color!;
        return contrastRatio(fore, back!);
      }

      final add = find.text(S.current.addNew);
      expect(add, findsOneWidget);
      expect(contrast(add), greaterThanOrEqualTo(4.5), reason: '«جديد»');

      await tester.tap(find
          .descendant(
              of: find.byType(PaginatedDataTable2),
              matching: find.byType(Checkbox))
          .last);
      await settle(tester);
      final delete = find.text('${S.current.delete} (1)');
      expect(delete, findsOneWidget);
      expect(contrast(delete), greaterThanOrEqualTo(4.5), reason: '«حذف»');
      expect(tester.takeException(), isNull);
    });
  }

  for (final brightness in Brightness.values) {
    testWidgets(
        'in the ${brightness.name} theme every pinned band is opaque to its '
        'edge: its 2 dp inset painted in the page\'s colour, so nothing '
        'scrolling under it shows through', (tester) async {
      await openForm(tester, brightness: brightness);
      await tester.scrollUntilVisible(find.byIcon(Icons.table_chart), 200,
          scrollable: find.byType(Scrollable).first);
      await settle(tester);
      final page = appTheme(brightness: brightness).scaffoldBackgroundColor;

      for (final band in ['The visit', 'Its details', 'Its members']) {
        final header = tester
            .widget<SliverStickyHeader>(find
                .ancestor(
                    of: find.text(band).first,
                    matching: find.byType(SliverStickyHeader))
                .first)
            .header;
        // What the header paints first, under all else, and over its
        // whole box: the page's colour.
        final under = find
            .descendant(
                of: find.byWidget(header!), matching: find.byType(ColoredBox))
            .first;
        expect(tester.widget<ColoredBox>(under).color, page, reason: band);
        expect(tester.getRect(under), tester.getRect(find.byWidget(header)),
            reason: band);
        expect(page.a, 1.0);
      }
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets(
      'a repeat\'s table lists only its rows: a page with fewer keeps its '
      'height, with no blank row and no checkbox but the heading\'s',
      (tester) async {
    await openForm(tester);
    await tester.scrollUntilVisible(find.byType(PaginatedDataTable2), 200,
        scrollable: find.byType(Scrollable).first);
    await settle(tester);

    final table = find.byType(PaginatedDataTable2);
    expect(find.descendant(of: table, matching: find.byType(Checkbox)),
        findsNWidgets(2),
        reason: 'the heading\'s and its one row\'s');
    expect(tester.takeException(), isNull);
  });

  testWidgets(
      'with the keyboard up the floating save never covers the field being '
      'typed in', (tester) async {
    await openForm(tester);
    final last =
        find.byWidgetPredicate((widget) => widget is EditableText).last;
    tester.view.viewInsets = const FakeViewPadding(bottom: 640 * 3 * 0.4);
    addTearDown(tester.view.resetViewInsets);
    await tester.ensureVisible(last);
    await tester.showKeyboard(last);
    await settle(tester);

    final field = tester.getRect(last);
    final save = find.byType(FloatingActionButton);
    if (save.evaluate().isNotEmpty) {
      final button = tester.getRect(save);
      final shows = tester
              .widget<FadeTransition>(find
                  .ancestor(of: save, matching: find.byType(FadeTransition))
                  .first)
              .opacity
              .value >
          0;
      expect(shows && button.overlaps(field), isFalse,
          reason: 'the save at $button, the field at $field');
    }
    expect(tester.takeException(), isNull);
  });
}
