import 'package:datarunmobile/core/data_instance/form_data_aggregator.dart';
import 'package:datarunmobile/core/form/element_template/field_template.entity.dart';
import 'package:datarunmobile/database/app_database.dart';
import 'package:datarunmobile/database/shared/form_template_model.dart';
import 'package:datarunmobile/database/shared/submissions_filter.dart';
import 'package:datarunmobile/di/injection.dart';
import 'package:datarunmobile/features/data_instance/application/submission_table_service.dart';
import 'package:datarunmobile/features/data_instance/presentation/table_screen.dart';
import 'package:datarunmobile/features/form/application/form_provider.dart';
import 'package:datarunmobile/generated/l10n.dart';
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../support/records_harness.dart';
import '../../support/records_table.dart';

/// The records table shows a column for each field the server marks with
/// `showInSummary`, the only name the server emits (`mainField`, its
/// predecessor, the server accepts as input only, and the app no longer
/// reads).
///
/// Every form, label and value here is invented.
void main() {
  group('the summary marker of a field', () {
    Map<String, dynamic> field(Map<String, dynamic> marker) => {
          'id': 'fieldA1',
          'name': 'count',
          'type': 'IntegerZeroOrPositive',
          'parent': 'rows',
          'path': 'main.rows.fieldA1',
          ...marker,
        };

    test('is read from showInSummary, the name the server emits', () {
      final template = FieldTemplate.fromJson(field({'showInSummary': true}));

      expect(template.showInSummary, isTrue);
    });

    test(
        'is not read from mainField, which the server never sends and the '
        'app has not stored since 6.0.0', () {
      expect(
        FieldTemplate.fromJson(field({'mainField': true})).showInSummary,
        isFalse,
      );
      expect(FieldTemplate.fromJson(field({})).showInSummary, isFalse);
      expect(
        FieldTemplate.fromJson(
          field({'showInSummary': true, 'mainField': false}),
        ).showInSummary,
        isTrue,
      );
    });

    test('is written back under showInSummary only, like the server', () {
      final json =
          FieldTemplate.fromJson(field({'showInSummary': true})).toJson();

      expect(json['showInSummary'], isTrue);
      expect(json.containsKey('mainField'), isFalse);
      expect(FieldTemplate.fromJson(json).showInSummary, isTrue);
    });
  });

  group('the records table', () {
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

    Future<void> openTable(
      WidgetTester tester,
      FormTemplateModel form, {
      Locale locale = const Locale('en'),
      Size screen = const Size(1280, 800),
    }) =>
        pumpRecordsScreen(
          tester,
          TableScreen(formId: form.id, assignmentId: _assignment),
          locale: locale,
          screen: screen,
          overrides: [
            formTemplateProvider(formId: form.id)
                .overrideWith((ref) async => form),
          ],
        );

    Future<void> closeTable(WidgetTester tester) =>
        unmountRecordsScreen(tester);

    testWidgets(
        'shows a repeated field marked only with showInSummary, '
        'aggregated per record by its type', (tester) async {
      final form = await _storeForm(db, 'form-rows', [
        _field('cnt01', 'count', 'IntegerZeroOrPositive', _rows, 'Count'),
        _field('txt01', 'note', 'Text', _rows, 'Note'),
        _field('dat01', 'visitDate', 'Date', _rows, 'Visit date'),
        _field('yes01', 'hasNet', 'YesNo', _rows, 'Has a net'),
      ]);
      await _storeRecords(db, 'form-rows', {
        'record-a': [
          {
            'count': 6,
            'note': 'north',
            'visitDate': '2026-03-04',
            'hasNet': true
          },
          {
            'count': 7,
            'note': 'south',
            'visitDate': '2026-03-01',
            'hasNet': true
          },
        ],
        'record-b': [
          {
            'count': 9,
            'note': 'east',
            'visitDate': '2026-04-10',
            'hasNet': true
          },
          {
            'count': 11,
            'note': 'west',
            'visitDate': '2026-04-12',
            'hasNet': false
          },
          {
            'count': 12,
            'note': 'mid',
            'visitDate': '2026-04-11',
            'hasNet': true
          },
        ],
      });

      // What the table reads: one value per record and field.
      final page = await tester.runAsync(() =>
          appLocator<SubmissionTableService>().fetchByFilter(
              const SubmissionsFilter(formId: 'form-rows'),
              page: 0,
              pageSize: 10));
      final byId = {for (final s in page!.items) s.id: s.formData};
      expect(byId['record-a']!['$_rowsPath.cnt01']!.value, 13);
      expect(byId['record-b']!['$_rowsPath.cnt01']!.value, 32);
      expect(byId['record-a']!['$_rowsPath.txt01']!.value, 'north,south');
      expect(byId['record-b']!['$_rowsPath.txt01']!.value, 'east,west,mid');
      expect(byId['record-a']!['$_rowsPath.dat01']!.value,
          DateTime.parse('2026-03-01'));
      expect(byId['record-b']!['$_rowsPath.dat01']!.value,
          DateTime.parse('2026-04-10'));
      expect(byId['record-a']!['$_rowsPath.yes01']!.value,
          const TrueOfRows(trueRows: 2, rows: 2));
      expect(byId['record-b']!['$_rowsPath.yes01']!.value,
          const TrueOfRows(trueRows: 2, rows: 3));

      // What the person sees.
      await openTable(tester, form);

      for (final header in ['Count', 'Note', 'Visit date', 'Has a net']) {
        expect(find.text(header), findsOneWidget, reason: header);
      }
      expect(find.text('13'), findsOneWidget);
      expect(find.text('32'), findsOneWidget);
      expect(find.text('north,south'), findsOneWidget);
      expect(find.text('east,west,mid'), findsOneWidget);
      // A date-only field: the earliest date alone, as the form shows it.
      expect(find.text('2026-03-01'), findsOneWidget);
      expect(find.text('2026-04-10'), findsOneWidget);
      // A yes/no field: the rows that hold yes, out of the record's rows.
      expect(find.text('2 / 2'), findsOneWidget);
      expect(find.text('2 / 3'), findsOneWidget);
      expect(tester.takeException(), isNull);
      await closeTable(tester);
    });

    for (final appearance in const [
      {'compactTableView': false, 'fixedActionColumns': false},
      {'compactTableView': true, 'fixedActionColumns': true},
    ]) {
      testWidgets(
          'on a 360 dp phone in Arabic, ten summary columns scroll without '
          'overflow ($appearance)', (tester) async {
        SharedPreferences.setMockInitialValues(appearance);
        await appLocator.unregister<SharedPreferences>();
        appLocator.registerSingleton<SharedPreferences>(
            await SharedPreferences.getInstance());

        // Shaped like a household distribution form: a status and a work day
        // on the record, eight counts inside each repeated household.
        final counts = [
          for (var i = 1; i <= 8; i++)
            _field('cnt0$i', 'count$i', 'IntegerZeroOrPositive', _rows,
                'عدد الأفراد في الفئة رقم $i'),
        ];
        // The work day's code is also a code of another option set.
        await _storeOptionSet(db, 'workDays', {'day-1': 'اليوم الأول'});
        await _storeOptionSet(db, 'otherList', {'day-1': 'قائمة أخرى'});
        final form = await _storeForm(db, 'form-wide', [
          _field('sts01', 'status', 'Progress', _main, 'حالة العمل'),
          _field('day01', 'workDay', 'SelectOne', _main, 'يوم العمل',
              optionSet: 'workDays'),
          ...counts,
        ]);
        await _storeRecords(
          db,
          'form-wide',
          {
            for (var r = 1; r <= 3; r++)
              'record-$r': [
                for (var h = 1; h <= 4; h++)
                  {for (var i = 1; i <= 8; i++) 'count$i': r * 100 + h * i},
              ],
          },
          main: {'status': 'IN_PROGRESS', 'workDay': 'day-1'},
        );

        const phone = Size(360, 640);
        await openTable(tester, form,
            locale: const Locale('ar'), screen: phone);

        expect(tester.takeException(), isNull);
        expect(
          Directionality.of(tester.element(find.byType(TableScreen))),
          TextDirection.rtl,
        );
        // The table builds the columns in view: each comes into view as
        // the table scrolls sideways, with its header.
        for (var i = 1; i <= 8; i++) {
          await scrollRecordsToColumn(tester, 'عدد الأفراد في الفئة رقم $i');
          expect(find.text('عدد الأفراد في الفئة رقم $i'), findsOneWidget);
        }
        // Each of the 3 records: its status badge at its normal size with the
        // status name, and its work day's label from its own option set.
        await scrollRecordsToColumn(tester, 'حالة العمل');
        expect(find.text('حالة العمل'), findsOneWidget);
        expect(find.text('قيد التنفيذ'), findsNWidgets(3));
        for (final badge in tester.widgetList(find.byIcon(Icons.timelapse))) {
          expect(tester.getSize(find.byWidget(badge)), const Size(24, 24));
        }
        expect(find.byIcon(Icons.timelapse), findsNWidgets(3));
        await scrollRecordsToColumn(tester, 'يوم العمل');
        expect(find.text('يوم العمل'), findsOneWidget);
        expect(find.text('اليوم الأول'), findsNWidgets(3));
        expect(find.textContaining('قائمة أخرى'), findsNothing);
        // Record 1, count 8: 4 households, 100 + 8h each.
        await scrollRecordsToColumn(tester, 'عدد الأفراد في الفئة رقم 8');
        expect(find.text('${4 * 100 + 8 * (1 + 2 + 3 + 4)}'), findsOneWidget);

        // The last column starts off screen and scrolls into view.
        recordsSideways(tester).jumpTo(0);
        await tester.pumpAndSettle();
        final last = find.text(S.current.modified);
        expect(last.hitTestable(), findsNothing);
        await tester.dragUntilVisible(
          last,
          find.byType(TableScreen),
          const Offset(300, 0),
        );
        await tester.pumpAndSettle();
        expect(isOnScreen(tester, last, phone), isTrue);
        expect(tester.takeException(), isNull);
        await closeTable(tester);
      });
    }
  });
}

const _assignment = 'assignment-1';
const _main = 'main';
const _rowsSection = 'households';
const _rows = 'rows';
const _rowsPath = '$_rowsSection.$_rows';

String _sectionPath(String section) => switch (section) {
      _main => _main,
      _rows => _rowsPath,
      _ => section,
    };

Map<String, dynamic> _field(
  String id,
  String name,
  String type,
  String section,
  String label, {
  String? optionSet,
}) =>
    testField(id, name, type, _sectionPath(section), label,
        optionSet: optionSet);

final _sections = [
  testSection(_main, order: 1),
  testSection(_rowsSection, order: 2),
  testSection(_rowsPath, repeatable: true, order: 1),
];

Future<FormTemplateModel> _storeForm(
  AppDatabase db,
  String formId,
  List<Map<String, dynamic>> fields,
) async {
  await storeTestAssignment(db,
      assignment: _assignment, orgUnit: 'org-unit-1');
  return storeTestForm(db, formId, fields: fields, sections: _sections);
}

Future<void> _storeRecords(
  AppDatabase db,
  String formId,
  Map<String, List<Map<String, dynamic>>> rowsByRecord, {
  Map<String, dynamic> main = const {},
}) async {
  var day = 0;
  for (final MapEntry(key: id, value: rows) in rowsByRecord.entries) {
    await storeTestRecord(
      db,
      id: id,
      formId: formId,
      assignment: _assignment,
      createdDate: DateTime.utc(2026, 5, 1 + day++),
      data: {
        _main: main,
        _rowsSection: {_rows: rows},
      },
    );
  }
}

Future<void> _storeOptionSet(
  AppDatabase db,
  String optionSet,
  Map<String, String> arabicLabelsByCode,
) =>
    storeTestOptionSet(db, optionSet, arabicLabelsByCode, languages: ['ar']);
