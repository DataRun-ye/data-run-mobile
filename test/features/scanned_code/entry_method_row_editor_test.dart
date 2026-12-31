import 'package:datarunmobile/app/di/injection.dart';
import 'package:datarunmobile/core/auth/session_operation_tracker.dart';
import 'package:datarunmobile/core/form/ui/factories/hint_provider.dart';
import 'package:datarunmobile/core/form/ui/factories/hint_provider_impl.dart';
import 'package:datarunmobile/core/http/http_client.dart';
import 'package:datarunmobile/database/app_database.dart';
import 'package:datarunmobile/features/data_instance/application/submission_upload_service.dart';
import 'package:datarunmobile/features/form_submission/application/element/form_element.dart';
import 'package:datarunmobile/features/form_submission/application/element/form_instance.dart';
import 'package:datarunmobile/features/form_submission/presentation/section/edit_row_screen.dart';
import 'package:datarunmobile/features/form_submission/presentation/section/repeat_row_editor.dart';
import 'package:datarunmobile/features/scanned_code/presentation/scan_label_screen.dart';
import 'package:datarunmobile/features/scanned_code/presentation/scanned_code_field.dart';
import 'package:datarunmobile/features/scanned_code/presentation/typed_entry_dialog.dart';
import 'package:datarunmobile/generated/l10n.dart';
import 'package:dio/dio.dart';
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/intl.dart';

import '../../support/app_theme.dart';
import 'support/fake_scanner_platform.dart';
import 'support/itn_labels.dart';
import 'support/receipt_form.dart';

/// «طريقة الإدخال», where the receipt's rows record how their code was
/// entered, in the row editor: it shows «ممسوح» or «مكتوب» and offers
/// nothing to pick; a scan writes SCANNED into it and typed entry TYPED,
/// and the row saved holds it, as its upload does. Every code here is
/// invented.
void main() {
  setUpAll(() async {
    Intl.defaultLocale = 'ar';
    await S.load(const Locale('ar'));
  });
  tearDownAll(() => Intl.defaultLocale = null);
  final platform = useFakeScanner();

  late AppDatabase db;
  late Receipt receipt;

  setUp(() async {
    await appLocator.reset();
    db = AppDatabase(executor: NativeDatabase.memory(), userId: 'entry-method');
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

  final methodBox = find.widgetWithText(TextField, 'طريقة الإدخال');

  /// Frames, with the database and the camera let run between them, until
  /// [done] holds; not so within 300, the test fails, saying [what].
  Future<void> pumpUntil(
      WidgetTester tester, String what, bool Function() done) async {
    for (var frame = 0; frame < 300; frame++) {
      if (done()) return;
      await tester.runAsync(() => Future<void>.delayed(Duration.zero));
      await tester.pump(const Duration(milliseconds: 16));
    }
    fail('$what: not within 300 frames');
  }

  /// The receipt stored with [rows], and the row editor opened on the row
  /// at [index] as the record's table opens it; with no [index], on a row
  /// «إضافة» adds.
  Future<RepeatItemInstance> openRow(WidgetTester tester,
      {List<Map<String, Object?>> rows = const [], int? index}) async {
    receipt = (await tester.runAsync(() => openReceipt(db, rows: rows)))!;
    final row = index == null
        ? receipt.instance.appendRow(receipt.transactions)
        : receipt.transactions.elements[index];
    await tester.pumpWidget(ProviderScope(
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
        home: Builder(
          builder: (context) => TextButton(
            onPressed: () => editRepeatRow(
                context, receipt.instance, receipt.transactions, row,
                isNew: index == null),
            child: const Text('open'),
          ),
        ),
      ),
    ));
    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();
    expect(find.byType(EditRowScreen), findsOneWidget);
    return row;
  }

  /// The row editor's «حفظ وإغلاق», and the row saved: the editor closes
  /// once the record is written.
  Future<void> saveRow(WidgetTester tester) async {
    await tester.tap(find.byTooltip(S.current.saveAndClose));
    await pumpUntil(tester, 'the row saved and its editor closed',
        () => find.byType(EditRowScreen).evaluate().isEmpty);
  }

  testWidgets(
      'a typed row: «طريقة الإدخال» shows «مكتوب» in a read-only box, '
      'announced so; a tap offers no option and opens no keyboard; the '
      'count beside it still takes a number', (tester) async {
    final row = await openRow(tester, index: 0, rows: [
      receiptRow('row-1', '(00)${sscc(1)}', 46, method: 'TYPED'),
    ]);

    expect(find.descendant(of: methodBox, matching: find.text('مكتوب')),
        findsOneWidget);
    expect(find.text('ممسوح'), findsNothing, reason: 'no option offered');
    final announced = find.semantics.byValue('مكتوب');
    expect(announced, findsOne);
    expect(announced.evaluate().single,
        isSemantics(isTextField: true, isReadOnly: true));

    await tester.tap(methodBox);
    await tester.pumpAndSettle();
    expect(find.text('ممسوح'), findsNothing, reason: 'no list opened');
    expect(tester.testTextInput.isVisible, isFalse, reason: 'no keyboard');
    expect(row.element('entry_method').value, 'TYPED');

    await tester.enterText(find.widgetWithText(TextField, 'العدد *'), '40');
    expect(row.element('count').value, 40);
  });

  testWidgets(
      'a bale typed into a row «إضافة» added: TYPED in the read-only field, '
      'and in the row saved', (tester) async {
    final row = await openRow(tester);
    expect(methodBox, findsOneWidget, reason: 'read-only, empty');
    expect(find.text('ممسوح'), findsNothing);

    await tester.tap(find.widgetWithText(TextButton, 'كتابة الرمز'));
    await tester.pumpAndSettle();
    final boxes = find.descendant(
        of: find.byType(TypedEntryDialog), matching: find.byType(TextField));
    await tester.enterText(boxes.at(0), sscc(1));
    await tester.enterText(boxes.at(1), '46');
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(FilledButton, 'استخدام الرمز'));
    await tester.pumpAndSettle();

    expect(row.element('entry_method').value, 'TYPED');
    expect(find.descendant(of: methodBox, matching: find.text('مكتوب')),
        findsOneWidget);

    await saveRow(tester);
    expect(await tester.runAsync(() => storedRows(db)), [
      {'barcode': '(00)${sscc(1)}', 'count': 46, 'entry_method': 'TYPED'},
    ]);
  });

  testWidgets(
      'a bale scanned into a row «إضافة» added: SCANNED in the read-only '
      'field, in the row saved, and in the record\'s upload', (tester) async {
    final row = await openRow(tester);
    expect(methodBox, findsOneWidget, reason: 'read-only, empty');
    expect(find.text('ممسوح'), findsNothing);

    await tester.tap(find.descendant(
        of: find.byType(ScannedCodeField),
        matching: find.byType(InputDecorator)));
    await pumpUntil(
        tester,
        'the camera running',
        () =>
            platform().starts == 1 &&
            find.text('وجّه الكاميرا إلى الملصق').evaluate().isNotEmpty);
    platform().frame([baleNumberStrip, baleContentStrip]);
    await pumpUntil(tester, 'the label taken and the camera closed',
        () => find.byType(ScanLabelScreen).evaluate().isEmpty);

    expect(row.element('barcode').value, baleCode);
    expect(row.element('entry_method').value, 'SCANNED');
    expect(find.descendant(of: methodBox, matching: find.text('ممسوح')),
        findsOneWidget);

    await saveRow(tester);
    const saved = {'barcode': baleCode, 'count': 50, 'entry_method': 'SCANNED'};
    expect(await tester.runAsync(() => storedRows(db)), [saved]);

    final server = _Server();
    final sent = await tester.runAsync(() async {
      await _storeVersion(db, receipt);
      await db.dataInstancesDao.markFinal(receiptId);
      await SubmissionUploadService(
        database: db,
        apiClient: server,
        operationTracker: SessionOperationTracker(),
      ).upload([receiptId]);
      return server.sent;
    });
    final upload = sent!.single;
    expect(upload['uid'], receiptId);
    final rows = (upload['formData'] as Map)['transactions'] as List;
    expect({
      for (final MapEntry(:key, :value) in (rows.single as Map).entries)
        if (!'$key'.startsWith('_')) key: value,
    }, saved);
  });
}

/// The receipt's form version, stored as the phone stores what the server
/// sends: an upload is built against the version its record names.
Future<void> _storeVersion(AppDatabase db, Receipt receipt) async {
  final template = receipt.form.template;
  await db
      .into(db.formTemplates)
      .insert(FormTemplatesCompanion.insert(id: 'receipt', name: 'Receipt'));
  await db.into(db.formTemplateVersions).insert(
        FormTemplateVersionsCompanion.insert(
          id: template.versionUid,
          template: 'receipt',
          versionNumber: template.versionNumber,
          fields: template.fields.toList(),
          sections: template.sections.toList(),
        ),
      );
}

/// The server: it keeps each record sent, and takes every one.
class _Server extends HttpClient<dynamic> {
  final sent = <Map<String, dynamic>>[];

  @override
  Future<Response<dynamic>> request({
    required String resourceName,
    String? path,
    required String method,
    Object? data,
    Map<String, dynamic>? headers,
  }) async {
    final items = (data as List).cast<Map<String, dynamic>>();
    sent.addAll(items);
    return Response<dynamic>(
      data: {
        'created': [for (final item in items) item['uid']],
        'updated': <String>[],
        'failed': {},
      },
      requestOptions: RequestOptions(path: resourceName),
    );
  }
}
