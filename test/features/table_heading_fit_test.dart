import 'package:datarunmobile/commons/custom_widgets/lazy_table.dart';
import 'package:datarunmobile/core/form/ui/factories/hint_provider.dart';
import 'package:datarunmobile/core/form/ui/factories/hint_provider_impl.dart';
import 'package:datarunmobile/core/sync_manager/sync_manager.dart';
import 'package:datarunmobile/data/form_template_repository.dart';
import 'package:datarunmobile/database/app_database.dart';
import 'package:datarunmobile/database/shared/assignment_model.dart';
import 'package:datarunmobile/database/shared/d_identifiable_model.dart';
import 'package:datarunmobile/database/shared/form_template_model.dart';
import 'package:datarunmobile/database/shared/submission_status.dart';
import 'package:datarunmobile/di/injection.dart';
import 'package:datarunmobile/features/assignment/application/assignment_filter.provider.dart';
import 'package:datarunmobile/features/assignment/presentation/assignment_screen.dart';
import 'package:datarunmobile/features/assignment/presentation/assignments_table/assignment_table_view.dart';
import 'package:datarunmobile/features/data_instance/presentation/table_screen.dart';
import 'package:datarunmobile/features/form/application/form_provider.dart';
import 'package:datarunmobile/features/form_submission/application/element/form_instance.dart';
import 'package:datarunmobile/features/form_submission/presentation/section/repeat_table.widget.dart';
import 'package:datarunmobile/features/form_summary/presentation/form_summary_screen.dart';
import 'package:datarunmobile/generated/l10n.dart';
import 'package:data_table_2/data_table_2.dart';
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/intl.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../dev/support/form_template_fixture.dart';
import '../support/app_theme.dart';
import '../support/real_fonts.dart';
import '../support/records_harness.dart';
import '../support/summary_forms.dart' show household, householdRecord;
import '../support/table_heading_fit.dart';
import 'scanned_code/support/receipt_form.dart';

/// Every column heading of the app's tables (the places, a form's records,
/// a repeat's rows and a form's summary) fits a 360 dp phone, in Arabic and
/// in English, in a phone's fonts: each word whole on the screen, beside
/// the pinned columns, and clear of the next heading, or, past two lines,
/// ending in an ellipsis with the whole words a long press away; a screen
/// reader reads them whole, once, no tooltip repeating them, and an icon
/// heading's name once ([headingFaults]). The places table, which does
/// not scroll sideways until its columns need more than the screen, also
/// fits a 320 dp phone, the narrowest. Every label and value here is
/// invented.
///
/// The text sizes: the default, the largest, and, for each table and
/// language, a step either side of each size at which what a heading shows
/// changes: where it first stopped fitting before the tables shared one
/// rule for their headings (measured on 3543d7a1 in these fonts and on
/// these screens), and where it now first ends in an ellipsis, or the
/// table first scrolls sideways.
void main() {
  setUpAll(loadRealFonts);

  /// The text sizes of [thresholds]' matrix, in order, none past the
  /// largest.
  List<double> sizesAround(List<double> thresholds) => ({
        1.0,
        for (final threshold in thresholds)
          for (final step in [-5, 0, 5])
            (threshold * 100 + step).round() / 100,
        2.0,
      }.where((scale) => scale <= 2.0).toList()
        ..sort());

  Future<void> atTextSize(
      WidgetTester tester, double scale, Size screen) async {
    tester.view.devicePixelRatio = 3;
    tester.view.physicalSize = screen * 3;
    addTearDown(tester.view.reset);
    tester.platformDispatcher.textScaleFactorTestValue = scale;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
  }

  Future<void> expectFit(WidgetTester tester, Finder table, Size screen,
      {required List<String> including}) async {
    expect(table, findsOneWidget);
    expect(await headingWords(tester, table), containsAll(including));
    expect(await headingFaults(tester, table, screen), isEmpty);
    expect(tester.takeException(), isNull);
  }

  group('the places table', () {
    late AppDatabase db;

    setUp(() async {
      await appLocator.reset();
      db = AppDatabase(executor: NativeDatabase.memory(), userId: 'test-user');
      appLocator.registerSingleton<AppDatabase>(db);
      SharedPreferences.setMockInitialValues({});
      appLocator.registerSingleton<SyncManager>(
          idleSessionSync(await SharedPreferences.getInstance()));
    });

    tearDown(() async {
      await db.close();
      await appLocator.reset();
    });

    // «الفريق» was cut from text 1.85, "Team" from 1.65, in 57.5 dp on a
    // 360 dp phone; on a 320 dp one from 1.55 and 1.40, in 48.2 dp. There
    // the columns as wide as their headings need more than the screen at
    // 2.0 in Arabic and from 1.95 in English, and the table scrolls.
    for (final (screen, locale, thresholds) in const [
      (Size(360, 640), Locale('ar'), [1.85]),
      (Size(360, 640), Locale('en'), [1.65]),
      (Size(320, 640), Locale('ar'), [1.55, 2.0]),
      (Size(320, 640), Locale('en'), [1.4, 1.95]),
    ]) {
      for (final scale in sizesAround(thresholds)) {
        testWidgets(
            '${screen.width.round()} dp, ${locale.languageCode} at text '
            '$scale: every heading fits', (tester) async {
          await atTextSize(tester, scale, screen);
          await tester.pumpWidget(ProviderScope(
            overrides: [
              filterAssignmentsProvider('activity-a')
                  .overrideWith((ref) async => [
                        for (var village = 1; village <= 3; village++)
                          AssignmentModel(
                            id: 'assignment-$village',
                            orgUnit: IdentifiableModel(
                                id: 'village-$village',
                                code: 'V-01-02-00$village',
                                name: 'قرية الوادي $village'),
                            team: IdentifiableModel(
                                id: 'team-$village',
                                code: '$village',
                                name: ''),
                            addableFormCount: 1,
                          ),
                      ]),
              filterQueryProvider
                  .overrideWithValue(AssignmentFilterQuery(isCardView: false)),
            ],
            child: _app(locale,
                home: const AssignmentScreen(activityId: 'activity-a')),
          ));
          await tester.pumpAndSettle();

          final s = S.of(tester.element(find.byType(AssignmentTableView)));
          await expectFit(
              tester,
              find.descendant(
                  of: find.byType(AssignmentTableView),
                  matching: find.byType(PaginatedDataTable2)),
              screen,
              including: [s.synced, s.place, s.team]);
          await tester.pumpWidget(const SizedBox.shrink());
          await tester.pump(const Duration(milliseconds: 1));
        });
      }
    }
  });

  group('a form\'s records and its summary', () {
    late AppDatabase db;

    setUp(() async {
      await appLocator.reset();
      SharedPreferences.setMockInitialValues({});
      db = AppDatabase(executor: NativeDatabase.memory(), userId: 'test-user');
      await registerRecordsServices(db);
    });

    tearDown(() async {
      await db.close();
      await appLocator.reset();
    });

    Future<FormTemplateModel> store() async {
      await storeTestTeam(db, 'team-own', code: '7');
      await storeTestOptionSet(db, 'workDays', {'d1': 'اليوم الأول'});
      final form =
          await storeTestForm(db, _formId, label: 'Distribution', sections: [
        testSection('main'),
        testSection('households', order: 2),
        testSection(_rows, repeatable: true, label: 'Households'),
      ], fields: [
        for (final (id, name, type, parent, label) in [
          ('day01', 'workDay', 'SelectOne', 'main', _workDay),
          ('pop01', 'population', 'IntegerZeroOrPositive', _rows, _population),
          ('net01', 'nets', 'IntegerPositive', _rows, _nets),
          ('lng01', 'handed', 'IntegerPositive', _rows, _long),
        ])
          {
            ...testField(id, name, type, parent, label.en,
                optionSet: type == 'SelectOne' ? 'workDays' : null),
            'label': {'en': label.en, 'ar': label.ar},
          },
      ]);
      // Two places, so the records name each one's.
      for (final (i, place) in ['الشمال', 'الجنوب'].indexed) {
        await storeTestAssignment(db,
            assignment: 'a-$i',
            orgUnit: 'ou-$i',
            orgUnitName: place,
            orgUnitCode: '041$i',
            team: 'team-own');
      }
      await grantTestForm(db, _formId, ['a-0', 'a-1']);
      for (var i = 0; i < 2; i++) {
        await storeTestRecord(db,
            id: 'rec0000000$i',
            formId: _formId,
            assignment: 'a-$i',
            state: InstanceSyncStatus.synced,
            data: householdRecord(workDay: 'd1', households: [household()]));
      }
      return form;
    }

    String labelIn(Locale locale, ({String ar, String en}) label) =>
        locale.languageCode == 'ar' ? label.ar : label.en;

    // The records: a heading on two Arabic lines was cut at its foot from
    // text 1.20; no English heading stopped fitting, and the long English
    // label first ends in an ellipsis at 1.70. With the action columns
    // pinned, the room beside them is the least a heading gets: compact,
    // the narrowest columns; not, the widest, wider than that room unless
    // held to it.
    for (final (locale, threshold) in const [
      (Locale('ar'), 1.2),
      (Locale('en'), 1.7),
    ]) {
      for (final (scale, compact, pinned) in [
        for (final scale in sizesAround([threshold])) (scale, false, false),
        (2.0, false, true),
        (2.0, true, true),
      ]) {
        testWidgets(
            'the records in ${locale.languageCode} at text $scale'
            '${compact ? ', compact' : ''}${pinned ? ', pinned' : ''}: '
            'every heading fits', (tester) async {
          const screen = Size(360, 720);
          final preferences = appLocator<SharedPreferences>();
          await preferences.setBool('compactTableView', compact);
          await preferences.setBool('fixedActionColumns', pinned);
          final form = (await tester.runAsync(store))!;
          await atTextSize(tester, scale, screen);
          await pumpRecordsScreen(
            tester,
            const TableScreen(formId: _formId),
            locale: locale,
            screen: screen,
            theme: withRealFonts(appTheme()),
            overrides: [
              formTemplateProvider(formId: form.id)
                  .overrideWith((ref) async => form),
            ],
            settle: false,
          );
          final table = find.byType(LazyTable);
          // Its page read, both records, and found to span places.
          await pumpUntilShown(
              tester,
              find.byWidgetPredicate((widget) =>
                  widget is LazyTable &&
                  widget.rowCount == 2 &&
                  widget.selection != null &&
                  widget.columns
                      .any((column) => column.tooltip == S.current.place)));
          await tester.pumpAndSettle();

          await expectFit(tester, table, screen, including: [
            S.current.place,
            for (final label in [_workDay, _population, _nets, _long])
              labelIn(locale, label),
            S.current.created,
            S.current.modified,
          ]);
          await unmountRecordsScreen(tester);
        });
      }
    }

    // The summary: the long label's column grew wider than the room beside
    // the pinned column from text 1.50 in Arabic and 1.20 in English; held
    // to that room, the label first ends in an ellipsis at 1.40 and 1.10.
    for (final (locale, thresholds) in const [
      (Locale('ar'), [1.4, 1.5]),
      (Locale('en'), [1.1, 1.2]),
    ]) {
      for (final scale in sizesAround(thresholds)) {
        testWidgets(
            'the summary in ${locale.languageCode} at text $scale: every '
            'heading fits', (tester) async {
          const screen = Size(360, 640);
          final form = (await tester.runAsync(store))!;
          await atTextSize(tester, scale, screen);
          await pumpRecordsScreen(
            tester,
            const FormSummaryScreen(activityId: testActivity, formId: _formId),
            locale: locale,
            screen: screen,
            theme: withRealFonts(appTheme()),
            overrides: [
              formTemplateProvider(formId: form.id)
                  .overrideWith((ref) async => form),
            ],
            settle: false,
          );
          final table = find.byType(LazyTable);
          // Its rows read: the totals and a row a place.
          await pumpUntilShown(
              tester,
              find.descendant(
                  of: table, matching: find.textContaining('الجنوب')));
          await tester.pumpAndSettle();

          await expectFit(tester, table, screen, including: [
            for (final label in [_population, _nets, _long])
              labelIn(locale, label),
          ]);
          await unmountRecordsScreen(tester);
        });
      }
    }
  });

  group('a repeat\'s table', () {
    late AppDatabase db;
    const screen = Size(360, 640);

    setUp(() async {
      await appLocator.reset();
      db = AppDatabase(executor: NativeDatabase.memory(), userId: 'fit');
      appLocator
        ..registerSingleton<AppDatabase>(db)
        ..registerSingleton<HintProvider>(const HintProviderImpl());
    });

    tearDown(() async {
      if (appLocator.isRegistered<FormInstance>()) {
        appLocator<FormInstance>().dispose();
      }
      await db.close();
      await appLocator.reset();
      Intl.defaultLocale = null;
    });

    Future<void> pumpRepeat(WidgetTester tester, Locale locale,
        {FormTemplateRepository? form,
        required List<Map<String, Object?>> rows}) async {
      Intl.defaultLocale = locale.languageCode;
      await S.load(locale);
      final receipt = (await tester
          .runAsync(() => openReceipt(db, form: form, rows: rows)))!;
      await tester.pumpWidget(ProviderScope(
        child: _app(locale,
            home: Scaffold(
              body: SingleChildScrollView(
                child: RepeatTable(repeatInstance: receipt.transactions),
              ),
            )),
      ));
      await tester.pumpAndSettle();
    }

    // The receipt's scanned codes: «تعديل» was broken over two lines from
    // text 1.75, "Delete" from 1.25, each column a hair narrower than its
    // word at some sizes and not at others (1.80 and 1.30 were whole).
    for (final (locale, threshold) in const [
      (Locale('ar'), 1.75),
      (Locale('en'), 1.25),
    ]) {
      for (final scale in sizesAround([threshold])) {
        testWidgets(
            'the receipt\'s codes in ${locale.languageCode} at text $scale: '
            'every heading fits', (tester) async {
          await atTextSize(tester, scale, screen);
          await pumpRepeat(tester, locale,
              rows: [receiptRow('b1', baleWith(sscc(1)), 50)]);
          final ar = locale.languageCode == 'ar';
          await expectFit(tester, find.byType(LazyTable), screen, including: [
            ar ? 'الباركود' : 'Barcode',
            S.current.edit,
            S.current.delete,
            '#',
            ar ? 'العدد' : 'Count',
            ar ? 'طريقة الإدخال' : 'Entry',
          ]);
        });
      }
    }

    // A field's long label was cut on one line at every text size; it now
    // shows whole on two lines in Arabic at every size, and first ends in
    // an ellipsis at 1.55 in English.
    for (final (locale, thresholds) in const [
      (Locale('ar'), <double>[]),
      (Locale('en'), [1.55]),
    ]) {
      for (final scale in sizesAround(thresholds)) {
        testWidgets(
            'a long label in ${locale.languageCode} at text $scale: every '
            'heading fits', (tester) async {
          await atTextSize(tester, scale, screen);
          await pumpRepeat(tester, locale, form: _longLabelForm(), rows: [
            {'_id': 'r1', 'count': 3, 'handed': 2},
          ]);
          await expectFit(tester, find.byType(LazyTable), screen, including: [
            S.current.edit,
            locale.languageCode == 'ar' ? _long.ar : _long.en,
          ]);
        });
      }
    }
  });
}

const _formId = 'form-fit';
const _rows = 'households.rows';

const _workDay = (ar: 'يوم العمل', en: 'Work day');
const _population = (ar: 'عدد السكان', en: 'Population');
const _nets = (ar: 'الناموسيات', en: 'Nets');

/// A field's label of many words, as a form may give one.
const _long = (
  ar: 'عدد الناموسيات الموزعة على أفراد الأسرة في هذا اليوم',
  en: 'Number of nets handed to the members of the household today',
);

/// A repeat of a count and a field of [_long]'s label.
FormTemplateRepository _longLabelForm() => formRepositoryFromJson({
      'uid': 'receipt',
      'name': 'Receipt',
      'versionUid': 'receipt-v2',
      'versionNumber': 2,
      'fields': [
        for (final (order, (name, label)) in [
          ('count', (ar: 'العدد', en: 'Count')),
          ('handed', _long),
        ].indexed)
          {
            'id': '$name-field',
            'name': name,
            'type': 'IntegerPositive',
            'path': 'transactions.$name',
            'parent': 'transactions-section',
            'order': order + 1,
            'label': {'ar': label.ar, 'en': label.en},
          },
      ],
      'sections': [
        {'id': 'main-section', 'name': 'main', 'path': 'main', 'order': 1},
        {
          'id': 'transactions-section',
          'name': 'transactions',
          'path': 'transactions',
          'order': 2,
          'repeatable': true,
        },
      ],
    });

Widget _app(Locale locale, {required Widget home}) => MaterialApp(
      locale: locale,
      theme: withRealFonts(appTheme()),
      localizationsDelegates: const [
        S.delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
      ],
      supportedLocales: S.delegate.supportedLocales,
      home: home,
    );
