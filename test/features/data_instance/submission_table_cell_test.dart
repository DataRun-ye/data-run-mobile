import 'package:datarunmobile/core/data_instance/field_value.dart';
import 'package:datarunmobile/core/form/element_template/scan_settings.dart';
import 'package:datarunmobile/core/data_instance/form_data_aggregator.dart';
import 'package:datarunmobile/core/element_instance/display_value_lookup.dart';
import 'package:datarunmobile/database/app_database.dart';
import 'package:datarunmobile/database/shared/value_type.dart';
import 'package:datarunmobile/di/injection.dart';
import 'package:datarunmobile/features/data_instance/presentation/cell_widgets/submission_table_cell.dart';
import 'package:datarunmobile/features/form/application/map_value_to_display.dart';
import 'package:datarunmobile/generated/l10n.dart';
import 'package:drift/drift.dart' show Value;
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

/// One cell of a form's records table, for one value type.
///
/// Every value here is invented.
void main() {
  late AppDatabase db;

  setUp(() async {
    await appLocator.reset();
    db = AppDatabase(executor: NativeDatabase.memory(), userId: 'test-user');
    appLocator
      ..registerSingleton<AppDatabase>(db)
      ..registerSingleton<MapValueToDisplay>(
          MapValueToDisplay(lookup: DisplayValueLookup()));
  });

  tearDown(() async {
    await db.close();
    await appLocator.reset();
  });

  /// Pumps [value]'s cell in a box as narrow as a compact records-table
  /// column and as tall as a compact row.
  Future<void> pumpCell(
    WidgetTester tester,
    FieldValue value, {
    Locale locale = const Locale('en'),
    double width = 100,
    double height = 40,
  }) async {
    await tester.pumpWidget(
      ProviderScope(
        child: MaterialApp(
          locale: locale,
          localizationsDelegates: const [
            S.delegate,
            GlobalMaterialLocalizations.delegate,
            GlobalCupertinoLocalizations.delegate,
            GlobalWidgetsLocalizations.delegate,
          ],
          supportedLocales: S.delegate.supportedLocales,
          home: Scaffold(
            body: Center(
              child: SizedBox(
                width: width,
                height: height,
                child: Center(child: SubmissionTableCell(fieldValue: value)),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  FieldValue field(ValueType type, Object? value, {String? optionSet}) =>
      FieldValue(
        id: 'field1',
        name: 'field',
        valueType: type,
        value: value,
        optionSet: optionSet,
      );

  group('a status (Progress) cell', () {
    testWidgets('shows the status badge at its normal size and its name',
        (tester) async {
      await pumpCell(tester, field(ValueType.Progress, 'IN_PROGRESS'));

      expect(tester.getSize(find.byIcon(Icons.timelapse)), const Size(24, 24));
      expect(find.text('In Progress'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('names the status in the app language', (tester) async {
      await pumpCell(tester, field(ValueType.Progress, 'DONE'),
          locale: const Locale('ar'));

      expect(
          tester.getSize(find.byIcon(Icons.check_circle)), const Size(24, 24));
      expect(find.text('اكتمل'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('fits a narrow column by cutting the name, not overflowing',
        (tester) async {
      await pumpCell(tester, field(ValueType.Progress, 'REASSIGNED'),
          locale: const Locale('ar'), width: 60);

      expect(find.byIcon(Icons.assignment_ind), findsOneWidget);
      expect(find.text('إعادة تعيين فريق آخر'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  });

  group('a select cell', () {
    // Two option sets that share the codes d1 and d2 with other meanings.
    setUp(() async {
      await _storeOptionSet(db, 'workDays', {
        'd1': 'Day one',
        'd2': 'Day two',
      });
      await _storeOptionSet(db, 'unrelated', {
        'd1': 'Unrelated one',
        'd2': 'Unrelated two',
      });
    });

    Future<void> pumpSelect(WidgetTester tester, FieldValue value) async {
      // The option labels are read from the database outside the fake clock.
      await tester.runAsync(() => pumpCell(tester, value));
      await tester.runAsync(() => Future<void>.delayed(Duration.zero));
      await tester.pumpAndSettle();
    }

    testWidgets('a select-one shows the label from its own option set only',
        (tester) async {
      await pumpSelect(
          tester, field(ValueType.SelectOne, 'd1', optionSet: 'workDays'));

      expect(find.text('Day one'), findsOneWidget);
      expect(find.textContaining('Unrelated'), findsNothing);
    });

    testWidgets(
        'a select-one inside a repeat shows each distinct label once, '
        'in the rows\' order', (tester) async {
      await pumpSelect(tester,
          field(ValueType.SelectOne, 'd2,d1,d2', optionSet: 'workDays'));

      expect(find.text('Day two, Day one'), findsOneWidget);
    });

    testWidgets('a select-multi shows the labels from its own option set only',
        (tester) async {
      await pumpSelect(
          tester, field(ValueType.SelectMulti, 'd1,d2', optionSet: 'workDays'));

      expect(find.text('Day one, Day two'), findsOneWidget);
      expect(find.textContaining('Unrelated'), findsNothing);
    });

    testWidgets('a code its option set does not hold shows as it is',
        (tester) async {
      await pumpSelect(
          tester, field(ValueType.SelectOne, 'd9', optionSet: 'workDays'));

      expect(find.text('d9'), findsOneWidget);
    });
  });

  group('a date cell', () {
    testWidgets('of a date-only field shows the date alone, as the form does',
        (tester) async {
      // The records table extracts a date as a DateTime.
      await pumpCell(tester, field(ValueType.Date, DateTime(2026, 3, 4)));

      expect(find.text('2026-03-04'), findsOneWidget);
    });

    testWidgets('of a date-time field keeps the time', (tester) async {
      await pumpCell(tester, field(ValueType.DateTime, '2026-03-04 10:30'),
          width: 400);

      expect(find.textContaining('2026'), findsOneWidget);
      expect(find.textContaining('10:30'), findsOneWidget);
    });
  });

  group('a yes/no cell', () {
    testWidgets('inside a repeat shows the yes rows out of the rows',
        (tester) async {
      await pumpCell(tester,
          field(ValueType.YesNo, const TrueOfRows(trueRows: 3, rows: 5)),
          locale: const Locale('ar'));

      expect(find.text('3 / 5'), findsOneWidget);
      // Read as a number, left to right, in Arabic too.
      expect(tester.widget<Text>(find.text('3 / 5')).textDirection,
          TextDirection.ltr);
    });

    testWidgets('outside repeats shows yes or no', (tester) async {
      await pumpCell(tester, field(ValueType.YesNo, true));
      expect(find.text('Yes'), findsOneWidget);

      await pumpCell(tester, field(ValueType.TrueOnly, false));
      expect(find.text('No'), findsOneWidget);
    });
  });

  group('a scanned code cell', () {
    const bale = '(00)069733253918768274(02)06973325391877(10)YE522545'
        '(11)251200(37)50';

    testWidgets('reads the form\'s word for its level, then its tail',
        (tester) async {
      await pumpCell(
          tester,
          FieldValue(
            id: 'field1',
            name: 'field',
            valueType: ValueType.ScannedCode,
            value: bale,
            scan: const ScanSettings(levelLabels: {
              'LOGISTIC_UNIT': {'en': 'Bale'},
            }),
          ),
          width: 200);

      expect(find.text('Bale \u2066…\u20608274\u2069'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('a value that is no code shows as stored, cut to the column',
        (tester) async {
      await pumpCell(tester, field(ValueType.ScannedCode, 'AB12'));
      expect(find.text('\u2066AB12\u2069'), findsOneWidget);

      await pumpCell(
          tester, field(ValueType.ScannedCode, ']C100069733253918768274'));
      expect(tester.takeException(), isNull);
    });
  });

  group('a team or org unit cell', () {
    Future<void> pumpLookup(WidgetTester tester, FieldValue value) async {
      // The names are read from the database outside the fake clock.
      await tester
          .runAsync(() => pumpCell(tester, value, width: 200, height: 80));
      await tester.runAsync(() => Future<void>.delayed(Duration.zero));
      await tester.pumpAndSettle();
    }

    testWidgets('shows nothing, and does not throw, for a team it lacks',
        (tester) async {
      await pumpLookup(tester, field(ValueType.Team, 'team-unknown'));

      expect(tester.takeException(), isNull);
      expect(find.byIcon(Icons.group), findsOneWidget);
    });

    testWidgets('shows nothing, and does not throw, for an org unit it lacks',
        (tester) async {
      await pumpLookup(
          tester, field(ValueType.OrganisationUnit, 'org-unit-unknown'));

      expect(tester.takeException(), isNull);
    });
  });

  group('a team cell', () {
    setUp(() async {
      await db.into(db.teams).insert(TeamsCompanion.insert(
          id: 'team-1', activity: 'activity-1', code: const Value('11')));
    });

    for (final height in [40.0, 55.0]) {
      testWidgets(
          'fits a $height dp row while its name loads and once it shows',
          (tester) async {
        await pumpCell(tester, field(ValueType.Team, 'team-1'),
            height: height, locale: const Locale('ar'));
        expect(tester.takeException(), isNull, reason: 'loading');

        await tester.runAsync(() => Future<void>.delayed(Duration.zero));
        await tester.pumpAndSettle();
        expect(find.byIcon(Icons.group), findsOneWidget);
        expect(find.textContaining('11'), findsOneWidget);
        expect(tester.takeException(), isNull, reason: 'shown');
      });
    }
  });

  group('a text cell', () {
    testWidgets('a long text\'s tooltip shows the whole text', (tester) async {
      const text = 'Received by the second team at the north store';
      await pumpCell(tester, field(ValueType.Text, text));

      final tooltip = tester.widget<Tooltip>(find.byType(Tooltip));
      expect(tooltip.message, text);
    });

    testWidgets('shows the text as entered, even a word the app translates',
        (tester) async {
      await pumpCell(tester, field(ValueType.Text, 'no'),
          locale: const Locale('ar'));
      expect(find.text('no'), findsOneWidget);

      await pumpCell(tester, field(ValueType.Text, 'done'),
          locale: const Locale('ar'));
      expect(find.text('done'), findsOneWidget);
    });
  });

  group('an age cell', () {
    testWidgets(
        'inside a repeat shows the youngest and the oldest age, in years '
        'when the record was made', (tester) async {
      await pumpCell(
        tester,
        FieldValue(
          id: 'field1',
          name: 'born',
          valueType: ValueType.Age,
          value: ValueRange<DateTime>(
            min: DateTime.utc(1990, 3, 15),
            max: DateTime.utc(2010, 6, 1),
          ),
          createdAt: DateTime.utc(2026, 5, 1),
        ),
        locale: const Locale('ar'),
      );

      expect(find.text('15–36'), findsOneWidget);
      expect(tester.widget<Text>(find.text('15–36')).textDirection,
          TextDirection.ltr);
    });

    testWidgets('outside repeats shows the age in years', (tester) async {
      await pumpCell(
        tester,
        FieldValue(
          id: 'field1',
          name: 'born',
          valueType: ValueType.Age,
          value: '1990-03-15T00:00:00.000Z',
          createdAt: DateTime.utc(2026, 5, 1),
        ),
      );

      expect(find.text('36'), findsOneWidget);
    });
  });

  group('a number split by a choice', () {
    testWidgets('shows each choice\'s sum after its label', (tester) async {
      await _storeOptionSet(db, 'items', {'nets': 'Nets', 'tags': 'Tags'});
      await tester.runAsync(() => pumpCell(
            tester,
            field(
              ValueType.IntegerZeroOrPositive,
              const SplitSums(
                  sums: {'nets': 150, 'tags': 20, '': 5}, optionSet: 'items'),
            ),
            width: 400,
          ));
      await tester.runAsync(() => Future<void>.delayed(Duration.zero));
      await tester.pumpAndSettle();

      expect(find.text('Nets: 150 · Tags: 20 · —: 5'), findsOneWidget);
      final tooltip = tester.widget<Tooltip>(find.byType(Tooltip));
      expect(tooltip.message, 'Nets: 150 · Tags: 20 · —: 5');
    });
  });

  group('a number cell', () {
    testWidgets('shows a decimal sum without a float artifact',
        (tester) async {
      await pumpCell(tester, field(ValueType.Number, 0.1 + 0.2));
      expect(find.text('0.3'), findsOneWidget);
    });

    testWidgets('shows a whole decimal as a whole number', (tester) async {
      await pumpCell(tester, field(ValueType.Number, 7.0));
      expect(find.text('7'), findsOneWidget);
    });
  });
}

Future<void> _storeOptionSet(
  AppDatabase db,
  String optionSet,
  Map<String, String> labelsByCode,
) async {
  await db
      .into(db.dataOptionSets)
      .insert(DataOptionSetsCompanion.insert(id: optionSet));
  var order = 0;
  for (final MapEntry(key: code, value: label) in labelsByCode.entries) {
    await db.into(db.dataOptions).insert(DataOptionsCompanion.insert(
          id: '$optionSet-$code',
          name: code,
          code: code,
          optionSet: optionSet,
          order: Value(order++),
          label: Value({'en': label}),
        ));
  }
}
