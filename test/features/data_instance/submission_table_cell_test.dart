import 'package:datarunmobile/core/data_instance/field_value.dart';
import 'package:datarunmobile/database/shared/value_type.dart';
import 'package:datarunmobile/features/data_instance/presentation/cell_widgets/submission_table_cell.dart';
import 'package:datarunmobile/generated/l10n.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

/// One cell of a form's records table, for one value type.
///
/// Every value here is invented.
void main() {
  /// Pumps [cell] in a cell as narrow as a compact records-table column.
  Future<void> pumpCell(
    WidgetTester tester,
    FieldValue value, {
    Locale locale = const Locale('en'),
    double width = 100,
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
                height: 40,
                child: Center(child: SubmissionTableCell(fieldValue: value)),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  FieldValue field(ValueType type, Object? value) =>
      FieldValue(id: 'field1', name: 'field', valueType: type, value: value);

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

      expect(tester.getSize(find.byIcon(Icons.check_circle)),
          const Size(24, 24));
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
}
