import 'dart:convert';

import 'package:datarunmobile/database/app_database.dart';
import 'package:datarunmobile/database/shared/form_template_model.dart';
import 'package:datarunmobile/database/shared/submission_status.dart';
import 'package:datarunmobile/di/injection.dart';
import 'package:datarunmobile/features/form/application/form_provider.dart';
import 'package:datarunmobile/features/form_summary/application/form_summary.dart';
import 'package:datarunmobile/features/form_summary/presentation/form_summary_screen.dart';
import 'package:datarunmobile/features/record_export/record_export.dart';
import 'package:datarunmobile/generated/l10n.dart';
import 'package:drift/drift.dart' show Value;
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../support/export_sharing.dart';
import '../../support/records_harness.dart';
import '../../support/sheet_heading.dart';
import '../../support/summary_controls.dart';
import '../../support/summary_forms.dart';
import '../../support/xlsx_reading.dart';

/// The summary's «مشاركة»: what it shows, as one file in the format the
/// person picks («المشاركة بصيغة»: Excel or CSV) and a short text, behind the
/// server's `share` setting. Every place, team and value here is invented.
void main() {
  late AppDatabase db;
  late RecordingSharer sharer;

  /// The screen's clock: a fixed minute, so that two shares in one test
  /// are stamped alike whatever the phone's clock does meanwhile.
  late DateTime now;

  setUp(() async {
    now = DateTime(2026, 12, 30, 9, 59, 40);
    await appLocator.reset();
    SharedPreferences.setMockInitialValues({});
    db = AppDatabase(executor: NativeDatabase.memory(), userId: 'test-user');
    await registerRecordsServices(db);
    sharer = RecordingSharer();
    appLocator.registerSingleton<ExportSharer>(sharer);
  });

  tearDown(() async {
    await db.close();
    await appLocator.reset();
  });

  Future<void> settle(WidgetTester tester, {int rounds = 8}) async {
    for (var i = 0; i < rounds; i++) {
      await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 50)));
      await tester.pump(const Duration(milliseconds: 20));
    }
  }

  /// North: a draft whose households hold 4 people and no weight; South: a
  /// sent record of 0 people weighing 0; West: granted, no record.
  Future<FormTemplateModel> store() async {
    // Named in the person's language, as the home names it: the label.
    await db.into(db.activities).insert(ActivitiesCompanion.insert(
        id: testActivity,
        name: 'Trial activity',
        label: const Value({'ar': 'نشاط تجريبي', 'en': 'Trial activity'})));
    await storeTestTeam(db, 'team-own', code: '7');
    final form = await storeHouseholdForm(db);
    for (final (assignment, place, name, code) in [
      ('a-north', 'ou-north', 'الشمال', '0412'),
      ('a-south', 'ou-south', 'الجنوب', '0413'),
      ('a-west', 'ou-west', 'الغرب', '0418'),
    ]) {
      await storeTestAssignment(db,
          assignment: assignment,
          orgUnit: place,
          orgUnitName: name,
          orgUnitCode: code,
          team: 'team-own');
    }
    await grantTestForm(db, householdForm, ['a-north', 'a-south', 'a-west']);
    await storeTestRecord(db,
        id: 'rec-north',
        formId: householdForm,
        assignment: 'a-north',
        data: householdRecord(
            households: [household(population: 4), household(population: 0)]));
    await storeTestRecord(db,
        id: 'rec-south',
        formId: householdForm,
        assignment: 'a-south',
        state: InstanceSyncStatus.synced,
        data:
            householdRecord(households: [household(population: 0, weight: 0)]));
    return form;
  }

  Future<void> open(WidgetTester tester, FormTemplateModel form,
      {Size screen = const Size(360, 800)}) async {
    await pumpRecordsScreen(
      tester,
      FormSummaryScreen(
          activityId: testActivity, formId: form.id, now: () => now),
      locale: const Locale('ar'),
      screen: screen,
      overrides: [
        formTemplateProvider(formId: form.id).overrideWith((ref) async => form),
      ],
      settle: false,
    );
    await settle(tester);
  }

  /// «مشاركة», from the bar's menu: the choice «المشاركة بصيغة» opens.
  Future<void> openShare(WidgetTester tester) =>
      tapSummaryBarAction(tester, 'summary-share');

  /// «مشاركة», then [format]'s line: the share, as the sharer receives it.
  Future<void> shareAs(WidgetTester tester, ExportFormat format) async {
    await openShare(tester);
    await tester.tap(exportFormatLine(format));
    await settle(tester, rounds: 3);
  }

  testWidgets(
      '«مشاركة» asks «المشاركة بصيغة», Excel first, then CSV; CSV shares exactly '
      'one .csv of what the summary shows: the form, the activity, the team '
      'by code, the grouping and filters over its columns, its totals and '
      'every row, the states one column each; blank stays blank and 0 stays '
      '0; and a short text of the totals', (tester) async {
    final form = (await tester.runAsync(store))!;
    await open(tester, form);
    final s = S.current;
    // Refused records left out: none is, so every number holds.
    await openSummaryControls(tester);
    await toggleSummaryState(tester, InstanceSyncStatus.refused);
    await closeSummaryControls(tester);

    await tester.tap(find.byKey(const ValueKey('summary-more')));
    await summaryFrames(tester);
    expect(find.text(s.share), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('summary-share')));
    await summaryFrames(tester);
    expectSheetHeading(tester, s.shareAs);
    final excel = tester.getRect(exportFormatLine(ExportFormat.xlsx));
    final csv = tester.getRect(exportFormatLine(ExportFormat.csv));
    expect(excel.bottom, lessThanOrEqualTo(csv.top), reason: 'Excel first');
    expect(sharer.shared, isEmpty, reason: 'nothing before the choice');
    await tester.tap(exportFormatLine(ExportFormat.csv));
    await settle(tester, rounds: 3);

    expect(sharer.shared, hasLength(1));
    final share = sharer.shared.single;
    final file = await sharedFile(tester, share);
    expect(share.subject, startsWith('Distribution_'));
    expect(file.name, '${share.subject}.csv');
    expect(file.type, 'text/csv');
    // UTF-8 after a byte order mark, which the decoding drops.
    expect(file.bytes.take(3), [0xEF, 0xBB, 0xBF]);
    final lines = _parse(utf8.decode(file.bytes));
    expect(lines[0], [s.shareForm, 'Distribution']);
    expect(lines[1], [s.activity, 'نشاط تجريبي']);
    // A header line, read as a sentence: the code isolated, as the screen
    // writes it.
    expect(lines[2], [s.teams, 'الفريق \u20667\u2069'],
        reason: 'a code, never a person');
    expect(lines[3], [s.groupBy, s.place]);
    expect(lines[4],
        [s.summaryFilter, '${s.status}: ${s.summaryAllBut(s.refused)}']);
    expect(lines[5].first, s.sharedAt);
    expect(lines[6], ['سجلات هذا الهاتف فقط']);
    expect(lines[7], ['']);

    final header = lines[8];
    expect(header.take(2), [s.place, s.records]);
    expect(header, containsAll(['Households', 'Population', 'Weight']));
    expect(header.sublist(header.length - 6), [
      for (final state in InstanceSyncStatus.displayOrder)
        switch (state) {
          InstanceSyncStatus.draft => s.draft,
          InstanceSyncStatus.finalized => s.finalized,
          InstanceSyncStatus.uploading => s.uploading,
          InstanceSyncStatus.syncFailed => s.syncFailed,
          InstanceSyncStatus.refused => s.refused,
          InstanceSyncStatus.synced => s.sent,
        },
    ]);
    String cell(List<String> line, String column) =>
        line[header.indexOf(column)];
    List<String> row(String title) =>
        lines.firstWhere((line) => line.first == title);

    final totals = lines[9];
    expect(totals.first, s.summaryTotal(2));
    expect(cell(totals, s.records), '2');
    expect(cell(totals, 'Population'), '4');
    expect(cell(totals, 'Weight'), '0', reason: '0 is a value');
    expect(cell(totals, s.draft), '1');
    expect(cell(totals, s.sent), '1');

    final north = row('0412 الشمال');
    expect(cell(north, 'Population'), '4');
    expect(cell(north, 'Weight'), '', reason: 'no weight: blank, never «—»');
    final south = row('0413 الجنوب');
    expect(cell(south, 'Population'), '0');
    expect(cell(south, 'Weight'), '0');
    final west = row('0418 الغرب');
    expect(cell(west, s.records), '0');
    expect(cell(west, 'Population'), '', reason: 'no record holds one');
    expect(cell(west, s.draft), '0');
    expect(lines.where((line) => line.any((c) => c == '—')), isEmpty);
    expect(lines.length, 14,
        reason: 'the totals and three rows, each line ending in a CRLF');
    expect(lines.last, ['']);
    expect(
        share.text!.split('\n'),
        containsAllInOrder([
          'Distribution',
          'نشاط تجريبي',
          startsWith(s.sharedAt),
          contains('${s.records}: 2'),
          contains('${s.draft} 1'),
          'سجلات هذا الهاتف فقط',
        ]));

    // Excel shares exactly one .xlsx of the same lines, right to left as
    // the app reads in Arabic, the headings bold; a count or a sum is a
    // number cell, 0 too, the place is text, and blank is no cell; and the
    // same short text.
    await shareAs(tester, ExportFormat.xlsx);
    expect(sharer.shared, hasLength(2));
    final excelShare = sharer.shared.last;
    final excelFile = await sharedFile(tester, excelShare);
    expect(excelFile.name, '${excelShare.subject}.xlsx');
    expect(excelFile.type,
        'application/vnd.openxmlformats-officedocument.spreadsheetml.sheet');
    final xlsx = excelFile.bytes;
    expect(xlsxLines(xlsx), asXlsxLines(lines));
    expect(xlsxRightToLeft(xlsx), isTrue);
    final cells = xlsxCells(xlsx);
    String? kind(List<String> line, String column) =>
        xlsxKind(cells[xlsxRef(lines.indexOf(line), header.indexOf(column))]);

    for (final (column, _) in header.indexed) {
      expect(cells[xlsxRef(8, column)]!.getAttribute('s'), '1',
          reason: 'heading ${header[column]} bold');
    }
    expect(cells[xlsxRef(9, 0)]!.getAttribute('s'), isNull);
    expect(kind(totals, s.records), 'number');
    expect(kind(totals, 'Weight'), 'number', reason: '0');
    expect(kind(totals, s.draft), 'number');
    expect(kind(north, s.place), 'text');
    expect(kind(north, 'Population'), 'number');
    expect(kind(north, 'Weight'), isNull, reason: 'blank: no cell');
    expect(kind(west, s.records), 'number', reason: '0');

    expect(
        excelShare.text!.split('\n'),
        containsAllInOrder([
          'Distribution',
          'نشاط تجريبي',
          startsWith(s.sharedAt),
          contains('${s.records}: 2'),
          contains('${s.draft} 1'),
          'سجلات هذا الهاتف فقط',
        ]));
    expect(tester.takeException(), isNull);
    await unmountRecordsScreen(tester);
  });

  testWidgets(
      'each share is stamped with the minute it is made: a CSV at 09:59, '
      'then an Excel once the clock has crossed into 10:00, each names its '
      'own minute in its file\'s name, its time of sharing and its short '
      'text; nothing else differs', (tester) async {
    final form = (await tester.runAsync(store))!;
    await open(tester, form);
    final s = S.current;

    final csvAt = now;
    await shareAs(tester, ExportFormat.csv);
    now = DateTime(2026, 12, 30, 10, 0, 5);
    final excelAt = now;
    await shareAs(tester, ExportFormat.xlsx);

    expect(exportTime(csvAt), isNot(exportTime(excelAt)));
    expect(sharer.shared, hasLength(2));
    final [csvShare, excelShare] = sharer.shared;
    final csv = asXlsxLines(
        _parse(utf8.decode((await sharedFile(tester, csvShare)).bytes)));
    final excel = xlsxLines((await sharedFile(tester, excelShare)).bytes);
    for (final (what, share, lines, at) in [
      ('CSV', csvShare, csv, csvAt),
      ('Excel', excelShare, excel, excelAt),
    ]) {
      expect(share.subject, exportName('Distribution', at), reason: what);
      expect(lines[5], [s.sharedAt, exportTime(at)], reason: what);
      expect(
          share.text!.split('\n'), contains('${s.sharedAt}: ${exportTime(at)}'),
          reason: what);
    }
    List<List<String>> untimed(List<List<String>> lines) =>
        [...lines]..removeAt(5);
    expect(untimed(excel), untimed(csv));
    await unmountRecordsScreen(tester);
  });

  testWidgets(
      'the header\'s teams line names each team of the rows once, by its '
      'code, in the codes\' order (7, 8, 10, 70), whatever order they are '
      'stored in', (tester) async {
    final form = (await tester.runAsync(() async {
      final form = await store();
      for (final (team, code) in [
        ('team-70', '70'),
        ('team-8', '8'),
        ('team-10', '10'),
      ]) {
        await storeTestTeam(db, team, code: code);
        await storeTestAssignment(db,
            assignment: 'a-$team',
            orgUnit: 'ou-$team',
            orgUnitName: 'قرية $code',
            orgUnitCode: '05$code',
            team: team);
        await grantTestForm(db, householdForm, ['a-$team']);
        await storeTestRecord(db,
            id: 'rec-$team',
            formId: householdForm,
            assignment: 'a-$team',
            data: householdRecord(households: [household()]));
      }
      return form;
    }))!;
    await open(tester, form);
    final s = S.current;
    await shareAs(tester, ExportFormat.csv);

    final lines = _parse(
        utf8.decode((await sharedFile(tester, sharer.shared.single)).bytes));
    expect(lines[2], [
      s.teams,
      'الفريق \u20667\u2069، الفريق \u20668\u2069، '
          'الفريق \u206610\u2069، الفريق \u206670\u2069',
    ]);
    await unmountRecordsScreen(tester);
  });

  testWidgets(
      'grouped by two keys, one column a key, as a spreadsheet\'s tabular '
      'form: each level-1 group\'s subtotal line «{group} · الإجمالي» over '
      'its lines, which name both values; the grouping names both keys; a '
      'count or a sum is a number cell, the keys text', (tester) async {
    final form = (await tester.runAsync(store))!;
    SharedPreferences.setMockInitialValues(
        {'form_summary.${form.id}.thenBy': SummaryKey.team.id});
    await appLocator.unregister<SharedPreferences>();
    appLocator.registerSingleton<SharedPreferences>(
        await SharedPreferences.getInstance());
    await open(tester, form);
    final s = S.current;
    await shareAs(tester, ExportFormat.csv);
    final lines = _parse(
        utf8.decode((await sharedFile(tester, sharer.shared.last)).bytes));
    expect(lines[3], [s.groupBy, s.summaryKeysPath(s.place, s.team)]);
    final header = lines[8];
    expect(header.take(3), [s.place, s.team, s.records]);
    String cell(List<String> line, String column) =>
        line[header.indexOf(column)];

    final totals = lines[9];
    expect(totals[1], '', reason: 'the totals line names no level-2 value');
    expect(cell(totals, s.records), '2');
    expect(cell(totals, 'Population'), '4');
    final body = lines.sublist(10, lines.length - 1);
    expect(body.map((line) => line.take(2).toList()).take(4), [
      // The subtotal's words, without the screen's isolates.
      ['0412 الشمال · الإجمالي', ''],
      ['0412 الشمال', 'الفريق 7'],
      ['0413 الجنوب · الإجمالي', ''],
      ['0413 الجنوب', 'الفريق 7'],
    ]);
    expect(cell(body[0], 'Population'), '4', reason: 'the subtotal');
    expect(cell(body[1], 'Population'), '4');
    expect(cell(body[2], 'Weight'), '0');
    // An empty place keeps its line, named as the screen names it: no
    // subtotal over no lines.
    final empty = body.where((line) => line.first.contains('0418')).toList();
    expect(empty.map((line) => line.take(2).toList()), [
      ['0418 الغرب', ''],
    ]);
    expect(cell(empty.single, s.records), '0');

    await shareAs(tester, ExportFormat.xlsx);
    final xlsx = (await sharedFile(tester, sharer.shared.last)).bytes;
    expect(xlsxLines(xlsx), asXlsxLines(lines));
    final cells = xlsxCells(xlsx);
    expect(xlsxKind(cells[xlsxRef(11, 1)]), 'text', reason: 'a team');
    expect(xlsxKind(cells[xlsxRef(11, header.indexOf(s.records))]), 'number');
    expect(tester.takeException(), isNull);
    await unmountRecordsScreen(tester);
  });

  testWidgets(
      'a number split by a choice heads each choice\'s column «{number}: '
      '{choice}» in its words alone, in the CSV and the sheet: a heading is '
      'a cell of its own, and a sheet finds it by its words; the short '
      'text, its labels on one line, keeps each isolated (FSI … PDI)',
      (tester) async {
    final form = (await tester.runAsync(() async {
      await storeTestAssignment(db,
          assignment: 'a-north',
          orgUnit: 'ou-north',
          orgUnitName: 'الشمال',
          orgUnitCode: '0412');
      await storeTestOptionSet(db, 'items', {'nets': 'Nets', 'tags': 'Tags'});
      final form = await storeWarehouseForm(db,
          quantityProperties: {'summaryBy': 'category'});
      await storeTestRecord(db,
          id: 'w1',
          formId: warehouseForm,
          assignment: 'a-north',
          data: warehouseRecord(lines: [
            {'category': 'nets', 'quantity': 140},
            {'category': 'tags', 'quantity': 30},
          ]));
      return form;
    }))!;
    await open(tester, form);

    await shareAs(tester, ExportFormat.csv);
    final csv = sharer.shared.last;
    final lines = _parse(utf8.decode((await sharedFile(tester, csv)).bytes));
    final header = lines[8];
    expect(header.map(_marksShown),
        containsAllInOrder(['Quantity: Nets', 'Quantity: Tags']));
    expect(header.map(_marksShown), everyElement(isNot(contains('<U+'))));

    await shareAs(tester, ExportFormat.xlsx);
    final excel = sharer.shared.last;
    final sheet = xlsxLines((await sharedFile(tester, excel)).bytes);
    expect(sheet[8].map(_marksShown), header);

    for (final share in [csv, excel]) {
      expect(
          share.text!.split('\n').map(_marksShown),
          contains(allOf(
            contains('<U+2068>Quantity<U+2069>: <U+2068>Nets<U+2069>: 140'),
            contains('<U+2068>Quantity<U+2069>: <U+2068>Tags<U+2069>: 30'),
          )));
    }
    expect(tester.takeException(), isNull);
    await unmountRecordsScreen(tester);
  });

  testWidgets(
      'no cell is a bare number with a leading zero, which a spreadsheet '
      'reads as a number and drops its zeros: a place without a name shows '
      'its id beside its code', (tester) async {
    final form = (await tester.runAsync(() async {
      final form = await store();
      await (db.update(db.orgUnits)..where((o) => o.id.equals('ou-west')))
          .write(const OrgUnitsCompanion(name: Value('')));
      return form;
    }))!;
    await open(tester, form);
    await shareAs(tester, ExportFormat.csv);

    final file = await sharedFile(tester, sharer.shared.single);
    final cells = [
      for (final line in _parse(utf8.decode(file.bytes))) ...line,
    ];
    expect(cells.where(RegExp(r'^\s*0\d+\s*$').hasMatch), isEmpty);
    expect(cells, contains('0418 ou-west'));
    await unmountRecordsScreen(tester);
  });

  testWidgets(
      'the header\'s filters line names a kept value as the title does, the '
      'key\'s label and the value each isolated, so that each reads in its '
      'own direction', (tester) async {
    final form = (await tester.runAsync(store))!;
    await open(tester, form);
    final s = S.current;
    await openSummaryControls(tester);
    await tapInSummaryControls(
        tester, find.byKey(const ValueKey('summary-add-filter')));
    await tester.tap(find.text(s.place).last);
    await tester.pumpAndSettle();
    await tester.tap(find.textContaining('الجنوب').last);
    await tester.pumpAndSettle();
    await closeSummaryControls(tester);
    await settle(tester, rounds: 3);

    await shareAs(tester, ExportFormat.csv);
    final lines = _parse(
        utf8.decode((await sharedFile(tester, sharer.shared.single)).bytes));
    expect(lines[4],
        [s.summaryFilter, '\u2068${s.place}\u2069: \u20680413 الجنوب\u2069']);
    await unmountRecordsScreen(tester);
  });

  testWidgets(
      'the ⓘ\'s note names the phone «الهاتف» in its title and its text, one '
      'word for it', (tester) async {
    final form = (await tester.runAsync(store))!;
    await open(tester, form);

    await tapSummaryBarAction(tester, 'summary-this-phone');
    final note = find.byType(AlertDialog);
    expect(note, findsOneWidget);
    final texts = [
      for (final text in tester.widgetList<Text>(
          find.descendant(of: note, matching: find.byType(Text))))
        if (text.data case final data?) data,
    ];
    expect(texts, contains(S.current.summaryThisPhoneOnly));
    expect(texts, contains(S.current.summaryThisPhoneOnlyDetail));
    expect(S.current.summaryThisPhoneOnlyDetail, contains('الهاتف'));
    expect(texts.where((text) => text.contains('الجهاز')), isEmpty);
    await unmountRecordsScreen(tester);
  });

  for (final (what, error, says) in [
    (
      'where the build shares no file (share_plus on Linux)',
      UnimplementedError('Sharing files not supported on Linux'),
      'لا تتاح المشاركة على هذا الجهاز. شارك من الهاتف.',
    ),
    (
      'on a phone (a share sheet still open, say)',
      StateError('prior share-sheet did not call back'),
      'تعذّرت المشاركة. حاول مرة أخرى.',
    ),
  ]) {
    testWidgets(
        'a share that fails $what says so in plain words, naming the next '
        'step, and nothing breaks', (tester) async {
      final form = (await tester.runAsync(store))!;
      sharer.fails = error;
      await open(tester, form);

      await shareAs(tester, ExportFormat.xlsx);
      await tester.pump(const Duration(milliseconds: 400));

      expect(find.text(says), findsOneWidget);
      expect(tester.takeException(), isNull);
      await unmountRecordsScreen(tester);
    });
  }

  testWidgets(
      'closing «المشاركة بصيغة» without a choice shares nothing; «مشاركة» asks '
      'again', (tester) async {
    final form = (await tester.runAsync(store))!;
    await open(tester, form);

    await openShare(tester);
    expectSheetHeading(tester, S.current.shareAs);
    // A tap above the sheet closes it, as the back button does.
    await tester.tapAt(const Offset(180, 20));
    await settle(tester, rounds: 3);
    await tester.pumpAndSettle();
    expect(exportFormatLine(ExportFormat.xlsx), findsNothing);
    expect(sharer.shared, isEmpty);
    expect(tester.takeException(), isNull);

    await openShare(tester);
    expectSheetHeading(tester, S.current.shareAs);
    await tester.tap(exportFormatLine(ExportFormat.xlsx));
    await settle(tester, rounds: 3);
    expect(sharer.shared, hasLength(1));
    expect(sharer.shared.single.fileNameOverrides!.single, endsWith('.xlsx'));
    await unmountRecordsScreen(tester);
  });

  testWidgets(
      'the server\'s share setting off hides «مشاركة», and on a bar with '
      'room the ⓘ shows on it again', (tester) async {
    final form = (await tester.runAsync(() async {
      final form = await store();
      await keepTestSettings({'share': false});
      return form;
    }))!;
    await open(tester, form, screen: const Size(800, 800));

    expect(find.byKey(const ValueKey('summary-more')), findsNothing);
    expect(find.byKey(const ValueKey('summary-share')), findsNothing);
    expect(find.text(S.current.share), findsNothing);
    expect(find.byKey(const ValueKey('summary-this-phone')), findsOneWidget);
    expect(sharer.shared, isEmpty);
    await unmountRecordsScreen(tester);
  });
}

/// [text] with each bidi isolate (U+2066 … U+2069) written as its code,
/// «<U+2068>», so that an expectation and its failure read.
String _marksShown(String text) => text.replaceAllMapped(
    RegExp('[\u2066-\u2069]'),
    (mark) => '<U+${mark[0]!.codeUnitAt(0).toRadixString(16).toUpperCase()}>');

/// The lines of a CSV without its BOM, each split into its cells.
List<List<String>> _parse(String csv) {
  final lines = <List<String>>[];
  var line = <String>[];
  final cell = StringBuffer();
  var quoted = false;
  for (var i = 0; i < csv.length; i++) {
    final char = csv[i];
    if (quoted) {
      if (char == '"' && i + 1 < csv.length && csv[i + 1] == '"') {
        cell.write('"');
        i++;
      } else if (char == '"') {
        quoted = false;
      } else {
        cell.write(char);
      }
    } else if (char == '"') {
      quoted = true;
    } else if (char == ',') {
      line.add(cell.toString());
      cell.clear();
    } else if (char == '\r' && i + 1 < csv.length && csv[i + 1] == '\n') {
      line.add(cell.toString());
      cell.clear();
      lines.add(line);
      line = <String>[];
      i++;
    } else {
      cell.write(char);
    }
  }
  lines.add([...line, cell.toString()]);
  return lines;
}
