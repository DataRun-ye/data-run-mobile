import 'package:datarunmobile/app/di/injection.dart';
import 'package:datarunmobile/core/form/element_template/scan_settings.dart';
import 'package:datarunmobile/core/form/ui/factories/hint_provider.dart';
import 'package:datarunmobile/core/form/ui/factories/hint_provider_impl.dart';
import 'package:datarunmobile/data/form_template_repository.dart';
import 'package:datarunmobile/data/model/bottom_sheet_content_model.data.dart';
import 'package:datarunmobile/database/app_database.dart';
import 'package:datarunmobile/features/form_submission/application/configure_form_completion_dialog.dart';
import 'package:datarunmobile/features/form_submission/application/element/form_element.dart';
import 'package:datarunmobile/features/form_submission/application/element/form_element_validator/form_element_validator.dart';
import 'package:datarunmobile/features/form_submission/application/element/form_instance.dart';
import 'package:datarunmobile/features/form_submission/application/repeat_row_edit_session.dart';
import 'package:datarunmobile/features/form_submission/presentation/section/edit_row_screen.dart';
import 'package:datarunmobile/features/form_submission/presentation/section/repeat_row_editor.dart';
import 'package:datarunmobile/features/form_submission/presentation/widgets/bottom_sheet.widget.dart';
import 'package:datarunmobile/features/form_submission/presentation/widgets/form_completion_dialog.dart';
import 'package:datarunmobile/features/scanned_code/application/entered_code.dart';
import 'package:datarunmobile/features/scanned_code/application/scanned_rows.dart';
import 'package:datarunmobile/features/scanned_code/presentation/typed_entry_dialog.dart';
import 'package:datarunmobile/generated/l10n.dart';
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/intl.dart';
import 'package:scanned_code/scanned_code.dart';

import '../../support/app_theme.dart';
import '../../support/pump_until.dart';
import 'support/fake_scanner_platform.dart';
import 'support/receipt_form.dart';

/// A row's count bounded by its label (scan-flow design 2.2): where a
/// row's code carries `(37)`, the nets the label says the bale holds, the
/// row's count may not exceed it, as an opened bale holds fewer, never
/// more; a net's code, a trade item with its serial, names one net, so its
/// count may not exceed 1. The record owns the rule: a count over its label
/// is an error of the row's count field, in a row open in its editor as in
/// one not open, whatever wrote the count, and the record cannot be made
/// final with it. A bale typed as its number alone, without `(37)`, bounds
/// nothing: the count typed is the only one. On the accepted receipt
/// proposal's form; every code here is invented.
void main() {
  setUpAll(() async {
    Intl.defaultLocale = 'ar';
    await S.load(const Locale('ar'));
  });
  tearDownAll(() => Intl.defaultLocale = null);
  useFakeScanner();

  late AppDatabase db;
  late Receipt receipt;

  setUp(() async {
    await appLocator.reset();
    db = AppDatabase(executor: NativeDatabase.memory(), userId: 'count-bound');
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
  });

  /// The message of a count over a label of 50.
  const over50 = 'العدد أكثر مما على الملصق: 50. اكتب 50 أو أقل.';

  /// The message of a net's count over 1.
  const overOne = 'العدد أكثر من 1: هذا الملصق يُعدّ واحدًا. اكتب 1.';

  /// Bale 1, its label's `(37)` 50.
  final bale1 = baleWith(sscc(1));

  /// Bale 1 read from a label of 60.
  final bale1Of60 = baleWith(sscc(1), count: 60);

  /// Bale 1 typed: its number alone, no `(37)`.
  final typed1 = '(00)${sscc(1)}';
  final net1 = netWith('032561AD01');

  Future<void> open(List<Map<String, Object?>> rows,
      {FormTemplateRepository? form}) async {
    receipt = await openReceipt(db, form: form ?? receiptForm(), rows: rows);
  }

  List<RepeatItemInstance> rows() => receipt.transactions.elements;

  FieldInstance<int> countField(RepeatItemInstance row) =>
      row.element('count') as FieldInstance<int>;

  FieldInstance<String> codeField(RepeatItemInstance row) =>
      row.element('barcode') as FieldInstance<String>;

  /// What [errors] tell the person, the first as the form shows a field's
  /// error; null for none.
  String? told(Map<String, dynamic> errors) {
    if (errors.isEmpty) return null;
    final MapEntry(:key, :value) = errors.entries.first;
    return validationMessages()[key]?.call(value) ?? key;
  }

  /// The messages the record's completion lists, in the rows' order; none
  /// when it offers to make the record final.
  List<String> completionMessages() {
    final dialog =
        const ConfigureFormCompletionDialog()(receipt.instance.formSection);
    return switch (dialog.bottomSheetContentModel.body) {
      final ErrorsBody body => [
          for (final issues in body.fieldsWithIssues.values)
            for (final issue in issues) issue.message,
        ],
      _ => const [],
    };
  }

  group('a draft stored with a row, as the record opens it', () {
    for (final c in [
      (name: 'a bale at its label\'s 50', code: bale1, count: 50, told: null),
      (name: 'a bale opened, 49', code: bale1, count: 49, told: null),
      (name: 'a bale over its label, 51', code: bale1, count: 51, told: over50),
      (
        name: 'a bale typed as its number alone, no (37), at 60',
        code: typed1,
        count: 60,
        told: null,
      ),
      (name: 'a net at 5', code: net1, count: 5, told: overOne),
    ]) {
      test('${c.name}: ${c.told ?? 'taken'}', () async {
        await open([receiptRow('r0', c.code, c.count)]);

        expect(told(countField(rows().single).errors), c.told);
        expect(completionMessages(), [if (c.told case final told?) told]);
      });
    }

    test(
        'outside the rows, as the single-field flow fills it: a count in the '
        'record, bounded by the code beside it', () async {
      await open(const [],
          form: receiptForm(headerCode: true, headerCount: true));
      final header = receipt.instance.formSection.element('main') as Section;
      final count = header.element('seal_count') as FieldInstance<int>;
      (header.element('seal') as FieldInstance<String>).updateValue(bale1);

      for (final (value, expected) in [(51, over50), (50, null)]) {
        count.updateValue(value);
        expect(told(count.errors), expected, reason: '$value');
      }
    });

    test(
        'a bale over its label whose code a rule hides: bounded by nothing, '
        'as the record is saved without the code', () async {
      await open([receiptRow('r0', bale1, 51)],
          form: receiptForm(barcodeShownWhen: '#{count} < 51'));
      expect(codeField(rows().single).hidden, isTrue);

      expect(told(countField(rows().single).errors), isNull);
      expect(completionMessages(), isEmpty);
    });
  });

  group('each writer of a count into a row meets the bound', () {
    test(
        'the scan screen\'s count, past the row sheet\'s own check: the '
        'record refuses 51', () async {
      await open([receiptRow('r0', bale1, 46)]);
      final scan = ScannedRows.of(receipt.instance, receipt.transactions)!;
      addTearDown(scan.dispose);

      await scan.setCount(rows().single, 51);

      expect(told(countField(rows().single).errors), over50);
      expect(completionMessages(), [over50]);
    });

    test('a scan: the row takes its label\'s count, in bounds', () async {
      await open(const []);
      final scan = ScannedRows.of(receipt.instance, receipt.transactions)!;
      addTearDown(scan.dispose);

      scan.add(EnteredCode(code(bale1), EntryMethod.scanned));
      await scan.saved;

      expect(countField(rows().single).value, 50);
      expect(completionMessages(), isEmpty);
    });

    test('appendRow: a row given a count over its label', () async {
      await open(const []);

      receipt.instance.appendRow(receipt.transactions,
          values: {'barcode-field': bale1, 'count-field': 51});

      expect(told(countField(rows().single).errors), over50);
      expect(completionMessages(), [over50]);
    });

    test(
        'a row open in its editor: its count\'s control refuses 51 and the '
        'row cannot be saved; it takes 50', () async {
      await open([receiptRow('r0', bale1, 46)]);
      final row = rows().single;
      receipt.instance.materializeRepeatItem(row);
      final count = countField(row);
      final control = count.elementControl;
      final session = RepeatRowEditSession(
        formInstance: receipt.instance,
        parent: receipt.transactions,
        item: row,
        isNew: false,
      );
      // As the row editor changes the count: its control given the value,
      // the field told by its control's stream.
      void countIs(int value) {
        control.updateValue(value);
        count.handleControlValueChanged(value);
      }

      countIs(51);
      expect(told(control.errors), over50);
      expect(session.isValid, isFalse);

      countIs(50);
      expect(control.errors, isEmpty);
      expect(session.isValid, isTrue);
    });

    test(
        'a row open in its editor is judged again as its code changes, its '
        'count kept at 51: typed as its number alone, nothing bounds it; a '
        'label of 60 takes it; the label of 50 again refuses it', () async {
      await open([receiptRow('r0', bale1, 51)]);
      final row = rows().single;
      receipt.instance.materializeRepeatItem(row);
      final control = countField(row).elementControl;
      expect(told(control.errors), over50);

      for (final (value, expected) in [
        (typed1, null),
        (bale1Of60, null),
        (bale1, over50),
      ]) {
        codeField(row).updateValue(value);
        expect(told(control.errors), expected, reason: value);
        expect(completionMessages(), [if (expected != null) expected],
            reason: value);
      }
    });

    test(
        'a row open in its editor is judged again as a rule hides its code, '
        'then shows it', () async {
      await open([
        {...receiptRow('r0', bale1, 51), 'note': 'shown'},
      ],
          form: receiptForm(
              rowFields: {'note': 'Text'},
              barcodeShownWhen: "#{note} == 'shown'"));
      final row = rows().single;
      receipt.instance.materializeRepeatItem(row);
      final control = countField(row).elementControl;
      final note = row.element('note') as FieldInstance<String>;
      expect(told(control.errors), over50);

      note.updateValue('hidden');
      expect(codeField(row).hidden, isTrue);
      expect(control.errors, isEmpty);

      note.updateValue('shown');
      expect(codeField(row).hidden, isFalse);
      expect(told(control.errors), over50);
    });
  });

  /// The window of a 360 x 640 dp phone, in Arabic.
  void phone(WidgetTester tester) {
    tester.view.devicePixelRatio = 3;
    tester.view.physicalSize = const Size(360, 640) * 3;
    addTearDown(tester.view.reset);
  }

  Widget app(Widget home) => ProviderScope(
        child: MaterialApp(
          locale: const Locale('ar'),
          theme: appTheme(),
          localizationsDelegates: const [
            S.delegate,
            GlobalMaterialLocalizations.delegate,
            GlobalWidgetsLocalizations.delegate,
            GlobalCupertinoLocalizations.delegate,
          ],
          supportedLocales: S.delegate.supportedLocales,
          home: home,
        ),
      );

  group('the row editor, as the record\'s table opens it, on a 360 dp phone',
      () {
    final countBox = find.widgetWithText(TextField, 'العدد *');
    Finder save() => find.byTooltip(S.current.saveAndClose);

    /// The receipt stored with [stored], and the row editor opened on its
    /// row.
    Future<RepeatItemInstance> openRow(
        WidgetTester tester, Map<String, Object?> stored) async {
      phone(tester);
      await tester.runAsync(() => open([stored]));
      final row = rows().single;
      await tester.pumpWidget(app(Builder(
        builder: (context) => TextButton(
          onPressed: () => editRepeatRow(
              context, receipt.instance, receipt.transactions, row,
              isNew: false),
          child: const Text('open'),
        ),
      )));
      await tester.tap(find.text('open'));
      await tester.pumpAndSettle();
      expect(find.byType(EditRowScreen), findsOneWidget);
      return row;
    }

    /// The count left by its keyboard's action, as the person moves on:
    /// its error then shows.
    Future<void> leaveCount(WidgetTester tester) async {
      await tester.testTextInput
          .receiveAction(tester.widget<TextField>(countBox).textInputAction!);
      await tester.pumpAndSettle();
    }

    /// [count] typed into the count, then the box left.
    Future<void> typeCount(WidgetTester tester, String count) async {
      await tester.enterText(countBox, count);
      await leaveCount(tester);
    }

    final refused = find.descendant(of: countBox, matching: find.text(over50));

    testWidgets(
        'a bale opened at 46: 51 is refused under the count, with no save; '
        '50 is taken and saved', (tester) async {
      await openRow(tester, receiptRow('r0', bale1, 46));

      await typeCount(tester, '51');
      expect(refused, findsOneWidget);
      expect(save(), findsNothing, reason: 'the row cannot be saved');

      await typeCount(tester, '50');
      expect(find.text(over50), findsNothing);
      await tester.tap(save());
      await pumpUntil(
          tester,
          () => find.byType(EditRowScreen).evaluate().isEmpty,
          'the row saved and its editor closed');
      expect(
          (await tester.runAsync(() => storedRows(db)))!.single['count'], 50);
    });

    testWidgets(
        'a net at its 1: 2 is refused under the count, with no save; 1 '
        'again clears it', (tester) async {
      await openRow(tester, receiptRow('r0', net1, 1));

      await typeCount(tester, '2');
      expect(find.descendant(of: countBox, matching: find.text(overOne)),
          findsOneWidget);
      expect(save(), findsNothing, reason: 'the row cannot be saved');

      await typeCount(tester, '1');
      expect(find.text(overOne), findsNothing);
    });

    testWidgets(
        'a bale stored over its label, at 51, typed again as its number alone '
        'with 51: nothing bounds its count now, and the row can be saved',
        (tester) async {
      await openRow(tester, receiptRow('r0', bale1, 51));
      await tester.tap(countBox);
      await leaveCount(tester);
      expect(refused, findsOneWidget, reason: 'over its label');

      await tester.tap(find.widgetWithText(TextButton, 'كتابة الرمز'));
      await tester.pumpAndSettle();
      final boxes = find.descendant(
          of: find.byType(TypedEntryDialog), matching: find.byType(TextField));
      await tester.enterText(boxes.at(0), sscc(1));
      await tester.enterText(boxes.at(1), '51');
      await tester.pumpAndSettle();
      await tester.tap(find.widgetWithText(FilledButton, 'استخدام الرمز'));
      await tester.pumpAndSettle();

      expect(codeField(rows().single).value, typed1);
      expect(countField(rows().single).value, 51);
      expect(find.text(over50), findsNothing);
      expect(save(), findsOneWidget);
    });
  });

  testWidgets(
      'the completion sheet, as the form screen opens it, on a 360 dp phone: '
      'a row over its label is listed at «العدد» with the message, and the '
      'sheet offers to check the fields, not to make the record final',
      (tester) async {
    phone(tester);
    await tester.runAsync(() => open([
          receiptRow('r0', bale1, 50),
          receiptRow('r1', baleWith(sscc(2)), 51),
        ]));
    await tester.pumpWidget(app(Scaffold(
      body: Builder(
        builder: (context) => TextButton(
          onPressed: () => showModalBottomSheet<FormBottomDialogActionType>(
            context: context,
            isScrollControlled: true,
            builder: (_) => QBottomSheetDialog(
                completionDialogModel: const ConfigureFormCompletionDialog()(
                    receipt.instance.formSection)),
          ),
          child: const Text('final data'),
        ),
      ),
    )));
    await tester.tap(find.text('final data'));
    await tester.pumpAndSettle();

    final issue = find.ancestor(
        of: find.text('العدد *: '), matching: find.byType(ListTile));
    expect(issue, findsOneWidget);
    expect(find.descendant(of: issue, matching: find.text(over50)),
        findsOneWidget);
    expect(find.text(S.current.reviewFormData), findsOneWidget);
    expect(find.text(S.current.finalDataSheetTitle), findsNothing);
  });
}

/// [value], a code as stored, read.
NormalizedCode code(String value) =>
    (ScannedCodeReader().readStored(value) as CodeRead).code;
