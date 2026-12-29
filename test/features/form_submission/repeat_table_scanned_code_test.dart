import 'package:datarunmobile/core/form/builder/form_element_builder.dart';
import 'package:datarunmobile/core/form/builder/form_element_control_builder.dart';
import 'package:datarunmobile/data/form_template_repository.dart';
import 'package:datarunmobile/features/form_submission/application/element/form_element.dart';
import 'package:datarunmobile/features/form_submission/presentation/section/repeat_table_rows_source.dart';
import 'package:datarunmobile/features/scanned_code/application/sent_codes.dart';
import 'package:datarunmobile/generated/l10n.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/intl.dart';
import 'package:reactive_forms/reactive_forms.dart';

import '../../dev/support/form_template_fixture.dart';

/// A scanned code in the form's repeat table (scan-flow design 1.7): the
/// level's word and the code's tail, lengthened where two rows share it;
/// the keyboard for a typed row; the label's count when the row has no
/// count of its own. Every code here is invented.
void main() {
  setUpAll(() async {
    Intl.defaultLocale = 'ar';
    await S.load(const Locale('ar'));
  });
  tearDownAll(() => Intl.defaultLocale = null);

  String ltr(String text) => '\u2066$text\u2069';
  const bale = '(00)069733253918768274(02)06973325391877(10)YE522545'
      '(11)251200(37)50';
  const sameTail = '(00)069733253918148274';
  const other = '(00)069733253918768281';

  late FormTemplateRepository repository;
  late RepeatSection bales;

  /// [sent]: a record the server holds a copy of, opened read-only, as a
  /// synced record the person may not edit is.
  void build(List<Map<String, Object?>> rows,
      {bool countField = true,
      bool sent = false,
      Map<String, Object?>? fills}) {
    repository = formRepositoryFromJson({
      'uid': 'receipt-v1',
      'name': 'Receipt',
      'versionUid': 'receipt-v1',
      'versionNumber': 1,
      'fields': [
        {
          'id': 'code-field',
          'name': 'code',
          'label': {'ar': 'الملصق'},
          'type': 'ScannedCode',
          'path': 'bales.code',
          'parent': 'bales-section',
          'scan': {
            'levelLabels': {
              'LOGISTIC_UNIT': {'ar': 'بندل'},
            },
            'fills': fills ??
                {
                  if (countField) 'count': 'nets',
                  'entryMethod': 'how',
                },
          },
        },
        {
          'id': 'nets-field',
          'name': 'nets',
          'type': 'IntegerPositive',
          'path': 'bales.nets',
          'parent': 'bales-section',
        },
        {
          'id': 'how-field',
          'name': 'how',
          'label': {'ar': 'الإدخال'},
          'type': 'Text',
          'path': 'bales.how',
          'parent': 'bales-section',
        },
      ],
      'sections': [
        {
          'id': 'bales-section',
          'name': 'bales',
          'path': 'bales',
          'repeatable': true,
        },
      ],
    });
    final value = <String, Object?>{
      'bales': [
        for (final (index, row) in rows.indexed) {'_id': 'row-$index', ...row},
      ],
    };
    final sentCodes = sent ? SentCodes.of(repository, value) : SentCodes.none;
    final form = FormGroup(FormElementControlBuilder.formDataControls(
        repository, value,
        sent: sentCodes));
    final root = Section(
      template: repository.rootSection,
      form: form,
      elements: FormElementBuilder.buildFormElements(form, repository,
          initialFormValue: value, sent: sentCodes),
    )..bindControlReferences();
    if (sent) form.markAsDisabled();
    bales = root.element('bales') as RepeatSection;
  }

  FieldInstance<dynamic> fieldOf(int row, String name) =>
      bales.elements[row].element(name) as FieldInstance<dynamic>;

  late RepeatTableDataSource source;
  Future<void> pumpCell(WidgetTester tester, int row, String name) async {
    source = RepeatTableDataSource(form: repository, elements: bales.elements);
    addTearDown(source.dispose);
    await tester.pumpWidget(MaterialApp(
      locale: const Locale('ar'),
      localizationsDelegates: const [
        S.delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      supportedLocales: S.delegate.supportedLocales,
      home: Scaffold(body: source.userFriendlyValue(fieldOf(row, name))),
    ));
    await tester.pumpAndSettle();
  }

  testWidgets('a bale reads «بندل …8274», with the scanner icon',
      (tester) async {
    build([
      {'code': bale, 'nets': 50, 'how': 'SCANNED'},
    ]);
    await pumpCell(tester, 0, 'code');

    expect(find.text('بندل ${ltr('…\u20608274')}'), findsOneWidget);
    expect(find.byIcon(Icons.qr_code_scanner), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('two rows sharing a tail both show more', (tester) async {
    build([
      {'code': bale},
      {'code': sameTail, 'how': 'TYPED'},
      {'code': other},
    ]);
    await pumpCell(tester, 0, 'code');
    expect(find.text('بندل ${ltr('…\u206068274')}'), findsOneWidget);
    await pumpCell(tester, 1, 'code');
    expect(find.text('بندل ${ltr('…\u206048274')}'), findsOneWidget);
    await pumpCell(tester, 2, 'code');
    expect(find.text('بندل ${ltr('…\u20608281')}'), findsOneWidget);
  });

  testWidgets(
      'a typed row has the keyboard, and says «مكتوب»; its entry method '
      'column reads the word', (tester) async {
    build([
      {'code': sameTail, 'how': 'TYPED'},
    ]);
    await pumpCell(tester, 0, 'code');
    expect(find.byIcon(Icons.keyboard), findsOneWidget);
    expect(find.bySemanticsLabel(RegExp('مكتوب')), findsOneWidget);

    await pumpCell(tester, 0, 'how');
    expect(find.text('مكتوب'), findsOneWidget);
    expect(find.text('TYPED'), findsNothing);
  });

  testWidgets('a row without a count field of its own adds the label\'s count',
      (tester) async {
    build([
      {'code': bale},
    ], countField: false);
    await pumpCell(tester, 0, 'code');

    expect(find.text('بندل ${ltr('…\u20608274')} · العدد: ${ltr('50')}'),
        findsOneWidget);
  });

  testWidgets(
      'a raw code an older app stored shows as stored, whole, and says the '
      'row has errors', (tester) async {
    build([
      {'code': ']C100069733253918768274'},
    ]);
    await pumpCell(tester, 0, 'code');

    expect(find.text('${ltr(']C100069733253918768274')}! يحوي أخطاء'),
        findsOneWidget);
    expect(source.spokenLabelOf(0),
        contains('الملصق: ]C100069733253918768274! يحوي أخطاء'));
  });

  testWidgets(
      'a raw code a record sent holds, opened read-only, shows as stored with '
      'no error: the server holds it', (tester) async {
    build([
      {'code': ']C100069733253918768274', 'nets': 50, 'how': 'SCANNED'},
    ], sent: true);
    await pumpCell(tester, 0, 'code');

    expect(find.text(ltr(']C100069733253918768274')), findsOneWidget);
    expect(find.textContaining('يحوي أخطاء'), findsNothing);
    expect(fieldOf(0, 'code').hasErrors, isFalse);
    expect(
        source.spokenLabelOf(0), contains('الملصق: ]C100069733253918768274, '));
  });

  test(
      'a raw code in a row not open, its field\'s settings refused (a fill '
      'naming no field): no error, since the person cannot mend it', () {
    build([
      {'code': ']C100069733253918768274', 'nets': 50, 'how': 'SCANNED'},
    ], fills: const {
      'count': 'bales'
    });
    expect(fieldOf(0, 'code').hasErrors, isFalse);
    expect(bales.hasErrors, isFalse);
  });

  test('a raw code in a row not open keeps the record from being made final',
      () {
    build([
      {'code': bale, 'nets': 50, 'how': 'SCANNED'},
      {'code': ']C100069733253918768274'},
    ]);
    expect(fieldOf(0, 'code').hasErrors, isFalse);
    expect(fieldOf(1, 'code').hasErrors, isTrue);
    expect(fieldOf(1, 'code').value, ']C100069733253918768274',
        reason: 'kept as stored');
    expect(bales.hasErrors, isTrue);
  });

  testWidgets('a row as a screen reader says it: «بندل ينتهي بـ 8274»',
      (tester) async {
    build([
      {'code': bale, 'nets': 50, 'how': 'SCANNED'},
    ]);
    await pumpCell(tester, 0, 'code');

    final spoken = source.spokenLabelOf(0);
    expect(spoken, contains('الملصق: بندل ينتهي بـ 8274'));
    expect(spoken, contains('الإدخال: ممسوح'));
  });
}
