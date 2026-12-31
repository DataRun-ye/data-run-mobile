import 'package:datarunmobile/app/di/injection.dart';
import 'package:datarunmobile/core/form/builder/form_element_builder.dart';
import 'package:datarunmobile/core/form/builder/form_element_control_builder.dart';
import 'package:datarunmobile/data/form_template_repository.dart';
import 'package:datarunmobile/database/app_database.dart';
import 'package:datarunmobile/features/form_submission/application/element/form_element.dart';
import 'package:datarunmobile/features/form_submission/application/element/form_instance.dart';
import 'package:datarunmobile/features/form_submission/application/element/form_metadata.dart';
import 'package:datarunmobile/features/form_submission/application/field_context_registry.dart';
import 'package:datarunmobile/features/form_submission/presentation/section/repeat_table_rows_source.dart';
import 'package:datarunmobile/features/scanned_code/application/row_codes.dart';
import 'package:datarunmobile/features/scanned_code/application/sent_codes.dart';
import 'package:datarunmobile/generated/l10n.dart';
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/intl.dart';
import 'package:reactive_forms/reactive_forms.dart';

import '../../dev/support/form_template_fixture.dart';
import '../scanned_code/support/receipt_form.dart' show sscc;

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
  late FormGroup formGroup;
  late Section root;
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
    final form = formGroup = FormGroup(FormElementControlBuilder.formDataControls(
        repository, value,
        sent: sentCodes));
    root = Section(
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

  group('the record open', () {
    late AppDatabase db;
    late FormInstance instance;

    setUp(() async {
      await appLocator.reset();
      db = AppDatabase(
          executor: NativeDatabase.memory(), userId: 'repeat-table-r6');
      appLocator.registerSingleton<AppDatabase>(db);
    });

    tearDown(() async {
      instance.dispose();
      await db.close();
      await appLocator.reset();
    });

    testWidgets(
        'two rows holding one bale (R6): each one\'s cell says the row has '
        'errors, as a row\'s other errors do; the third row\'s does not',
        (tester) async {
      build([
        {'code': bale, 'nets': 50, 'how': 'SCANNED'},
        {'code': other, 'nets': 50, 'how': 'SCANNED'},
        {'code': '(00)069733253918768274', 'nets': 50, 'how': 'TYPED'},
      ]);
      instance = FormInstance(
        submissionId: 'submission-1',
        entryStarted: DateTime.utc(2026, 12, 31),
        enabled: true,
        form: formGroup,
        rootSection: root,
        formFlatTemplate: repository,
        formMetadata:
            const FormMetadata(formId: 'receipt', versionUid: 'receipt-v1'),
        fieldKeysRegistery: FieldContextRegistry(),
      );

      for (final (row, erring) in [(0, true), (1, false), (2, true)]) {
        await pumpCell(tester, row, 'code');
        expect(find.textContaining('! يحوي أخطاء'),
            erring ? findsOneWidget : findsNothing,
            reason: 'row ${row + 1}');
      }
    });
  });

  group('the code column\'s words, over many rows', () {
    List<Map<String, Object?>> balesOf(int count) => [
          for (var i = 1; i <= count; i++)
            {'code': '(00)${sscc(i)}', 'nets': 50, 'how': 'SCANNED'},
        ];

    test(
        'cost reads of the rows\' repeat in proportion to the rows, never to '
        'their square: with 500 rows, a few a row to gather the column\'s '
        'words, and a few for a cell\'s', () {
      build(balesOf(500));
      final rows = bales.elements;
      final repeat = _CountedRepeat(bales);
      source = RepeatTableDataSource(form: repository, elements: rows);
      addTearDown(source.dispose);
      // A row's field finds its row's place in the repeat as its value is
      // read: a read or two of the repeat for each value.
      repeat.reads = 0;
      final words = source.codeCellTextsOf('code-field');
      final gathering = repeat.reads;
      repeat.reads = 0;
      source.userFriendlyValue(rows[250].element('code') as FieldInstance);
      final cell = repeat.reads;

      expect(words, hasLength(500));
      expect(gathering, lessThan(10 * 500),
          reason: 'the column\'s words read the repeat $gathering times');
      expect(cell, lessThan(10),
          reason: 'a cell\'s words read the repeat $cell times');
    });

    test(
        'are gathered again only when the rows or a code change: the same '
        'words while neither does; a code changed, or the rows given again, '
        'gather them anew', () {
      build(balesOf(3));
      final codes = RowCodes(bales, 'code-field');
      source = RepeatTableDataSource(
          form: repository,
          elements: bales.elements,
          codeChanges: (_) => codes.changes);
      addTearDown(source.dispose);

      final first = source.codeCellTextsOf('code-field');
      expect(source.codeCellTextsOf('code-field'), same(first));

      fieldOf(1, 'code').updateValue('(00)${sscc(9)}');
      final changed = source.codeCellTextsOf('code-field');
      expect(changed, isNot(same(first)));
      expect(
          changed, contains('بندل ${ltr('…\u2060${sscc(9).substring(14)}')}'));
      expect(source.codeCellTextsOf('code-field'), same(changed));

      source.replaceItems(bales.elements.sublist(0, 2));
      final fewer = source.codeCellTextsOf('code-field');
      expect(fewer, hasLength(2));
      expect(source.codeCellTextsOf('code-field'), same(fewer));
    });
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

/// A repeat over [of]'s rows that counts its reads of them.
class _CountedRepeat extends RepeatSection {
  _CountedRepeat(RepeatSection of)
      : super(template: of.template, form: of.form, elements: of.elements);

  int reads = 0;

  @override
  List<RepeatItemInstance> get elements {
    reads++;
    return super.elements;
  }
}
