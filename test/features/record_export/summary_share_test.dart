import 'package:datarunmobile/database/app_database.dart';
import 'package:datarunmobile/database/shared/form_template_model.dart';
import 'package:datarunmobile/database/shared/submission_status.dart';
import 'package:datarunmobile/di/injection.dart';
import 'package:datarunmobile/features/form/application/form_provider.dart';
import 'package:datarunmobile/features/form_summary/presentation/form_summary_screen.dart';
import 'package:datarunmobile/features/record_export/record_export.dart';
import 'package:datarunmobile/generated/l10n.dart';
import 'package:drift/drift.dart' show Value;
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../support/records_harness.dart';
import '../../support/summary_controls.dart';
import '../../support/summary_forms.dart';
import '../../support/xlsx_reading.dart';

/// The summary's «مشاركة»: what it shows, as a CSV file and a short text,
/// behind the server's `share` setting. Every place, team and value here is
/// invented.
void main() {
  late AppDatabase db;
  late _RecordingSharer sharer;

  setUp(() async {
    await appLocator.reset();
    SharedPreferences.setMockInitialValues({});
    db = AppDatabase(executor: NativeDatabase.memory(), userId: 'test-user');
    await registerRecordsServices(db);
    sharer = _RecordingSharer();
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
      FormSummaryScreen(activityId: testActivity, formId: form.id),
      locale: const Locale('ar'),
      screen: screen,
      overrides: [
        formTemplateProvider(formId: form.id).overrideWith((ref) async => form),
      ],
      settle: false,
    );
    await settle(tester);
  }

  testWidgets(
      '«مشاركة» shares what the summary shows: the form, the activity, the '
      'team by code, the grouping and filters over its columns, its totals '
      'and every row, the states one column each; blank stays blank and 0 '
      'stays 0; and a short text of the totals', (tester) async {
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
    await settle(tester, rounds: 3);

    expect(sharer.shared, hasLength(1));
    final export = sharer.shared.single;
    expect(export.name, startsWith('Distribution_'));
    expect(export.xlsxFileName, '${export.name}.xlsx');
    expect(export.csvFileName, '${export.name}.csv');
    expect(export.csv.startsWith('\uFEFF'), isTrue);
    final lines = _parse(export.csv.substring(1));
    expect(lines[0], [s.shareForm, 'Distribution']);
    expect(lines[1], [s.activity, 'نشاط تجريبي']);
    expect(lines[2], [s.teams, 'الفريق 7'], reason: 'a code, never a person');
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

    // The Excel file holds the same lines, right to left as the app reads
    // in Arabic, the headings bold; a count or a sum is a number cell, 0
    // too, the place is text, and blank is no cell.
    final xlsx = export.xlsx;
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
        export.text.split('\n'),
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
    await tapSummaryBarAction(tester, 'summary-share');
    await settle(tester, rounds: 3);

    final cells = [
      for (final line in _parse(sharer.shared.single.csv.substring(1))) ...line,
    ];
    expect(cells.where(RegExp(r'^\s*0\d+\s*$').hasMatch), isEmpty);
    expect(cells, contains('0418 ou-west'));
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
      'تعذرت المشاركة. حاول مرة أخرى.',
    ),
  ]) {
    testWidgets(
        'a share that fails $what says so in plain words, naming the next '
        'step, and nothing breaks', (tester) async {
      final form = (await tester.runAsync(store))!;
      sharer.fails = error;
      await open(tester, form);

      await tester.tap(find.byKey(const ValueKey('summary-more')));
      await summaryFrames(tester);
      await tester.tap(find.byKey(const ValueKey('summary-share')));
      await settle(tester, rounds: 3);
      await tester.pump(const Duration(milliseconds: 400));

      expect(find.text(says), findsOneWidget);
      expect(tester.takeException(), isNull);
      await unmountRecordsScreen(tester);
    });
  }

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

class _RecordingSharer extends ExportSharer {
  final shared = <RecordExport>[];

  /// What the share throws, when it fails: as share_plus does on Linux,
  /// sharing a file, or on a phone.
  Object? fails;

  @override
  Future<void> share(RecordExport export) async {
    if (fails case final error?) throw error;
    shared.add(export);
  }
}
