import 'dart:convert';

import 'package:datarunmobile/commons/custom_widgets/choice_sheet.dart';
import 'package:datarunmobile/commons/custom_widgets/screen_title.dart';
import 'package:datarunmobile/database/app_database.dart';
import 'package:datarunmobile/database/shared/form_template_model.dart';
import 'package:datarunmobile/database/shared/submission_status.dart';
import 'package:datarunmobile/di/injection.dart';
import 'package:datarunmobile/features/data_instance/application/table.providers.dart';
import 'package:datarunmobile/features/data_instance/presentation/table_screen.dart';
import 'package:datarunmobile/features/form/application/form_provider.dart';
import 'package:datarunmobile/features/record_export/record_export.dart';
import 'package:datarunmobile/generated/l10n.dart';
import 'package:drift/drift.dart' show Value;
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../support/export_sharing.dart';
import '../../support/records_harness.dart';
import '../../support/sheet_heading.dart';
import '../../support/summary_forms.dart';
import '../../support/xlsx_reading.dart';

/// The records table's «مشاركة»: one line per record, the evidence a
/// dispute needs, as one file in the format the person picks («المشاركة بصيغة»:
/// Excel or CSV), behind the server's `share` setting. Every place, team
/// and value here is invented.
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

  final attempt = DateTime.utc(2026, 5, 3, 9, 15);

  /// North's records: a draft never sent, one sent, one whose send failed.
  Future<FormTemplateModel> store() async {
    // Named in the person's language, as the home names it: the label.
    await db.into(db.activities).insert(ActivitiesCompanion.insert(
        id: testActivity,
        name: 'Trial activity',
        label: const Value({'ar': 'نشاط تجريبي', 'en': 'Trial activity'})));
    await storeTestTeam(db, 'team-own', code: '7');
    final form = await storeHouseholdForm(db);
    await storeTestAssignment(db,
        assignment: 'a-north',
        orgUnit: 'ou-north',
        orgUnitName: 'الشمال',
        orgUnitCode: '0412',
        team: 'team-own');
    await grantTestForm(db, householdForm, ['a-north']);
    for (final (id, state, day, sent) in [
      ('rec00000001', InstanceSyncStatus.draft, 1, false),
      ('rec00000002', InstanceSyncStatus.synced, 2, true),
      ('rec00000003', InstanceSyncStatus.syncFailed, 3, true),
    ]) {
      await db.into(db.dataInstances).insert(DataInstancesCompanion.insert(
            id: id,
            formTemplate: householdForm,
            templateVersion: testVersionId(householdForm, 1),
            assignment: const Value('a-north'),
            createdDate: Value(DateTime.utc(2026, 5, day, 8)),
            lastSyncDate: Value(sent ? attempt : null),
            syncState: state,
            isToUpdate: state == InstanceSyncStatus.synced,
            formData: Value(householdRecord(households: [household()])),
          ));
    }
    return form;
  }

  Future<void> open(WidgetTester tester, FormTemplateModel form) async {
    await pumpRecordsScreen(
      tester,
      TableScreen(
          formId: householdForm, assignmentId: 'a-north', now: () => now),
      locale: const Locale('ar'),
      screen: const Size(360, 800),
      overrides: [
        formTemplateProvider(formId: form.id).overrideWith((ref) async => form),
      ],
      settle: false,
    );
    await settle(tester);
  }

  /// «مشاركة», from the bar's menu: the choice «المشاركة بصيغة» opens.
  Future<void> openShare(WidgetTester tester) async {
    await tester.tap(find.byKey(const ValueKey('records-more')));
    await settle(tester, rounds: 3);
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('records-share')));
    await settle(tester, rounds: 3);
    await tester.pumpAndSettle();
  }

  /// «مشاركة», then [format]'s line: the share, as the sharer receives it.
  Future<void> shareAs(WidgetTester tester, ExportFormat format) async {
    await openShare(tester);
    await tester.tap(exportFormatLine(format));
    await settle(tester, rounds: 3);
  }

  test(
      'the header\'s teams line names each team once, by its code, in the '
      'codes\' order (7, 8, 10, 70), whatever order they are stored in',
      () async {
    await S.load(const Locale('ar'));
    for (final (team, code) in [
      ('team-70', '70'),
      ('team-8', '8'),
      ('team-10', '10'),
      ('team-7', '7'),
    ]) {
      await storeTestTeam(db, team, code: code);
      await storeTestAssignment(db,
          assignment: 'a-$team', orgUnit: 'ou-$team', team: team);
    }
    // A second assignment of team 8: the team once.
    await storeTestAssignment(db,
        assignment: 'a-team-8-south', orgUnit: 'ou-south', team: 'team-8');

    final scope = await readExportScope(db, {
      'a-team-70',
      'a-team-8',
      'a-team-10',
      'a-team-7',
      'a-team-8-south',
    });

    expect(scope.teams, [
      'الفريق \u20667\u2069',
      'الفريق \u20668\u2069',
      'الفريق \u206610\u2069',
      'الفريق \u206670\u2069',
    ]);
  });

  testWidgets(
      'opened on a summary row\'s group, with a state filtered: the title\'s '
      'line and the header\'s filters line isolate the group, a Latin one '
      'in Arabic, and the state, each reading in its own direction',
      (tester) async {
    final form = (await tester.runAsync(store))!;
    await pumpRecordsScreen(
      tester,
      TableScreen(
          formId: householdForm,
          assignmentId: 'a-north',
          title: 'Kind: In',
          now: () => now),
      locale: const Locale('ar'),
      screen: const Size(360, 800),
      overrides: [
        formTemplateProvider(formId: form.id).overrideWith((ref) async => form),
      ],
      settle: false,
    );
    await settle(tester);
    final s = S.current;
    ProviderScope.containerOf(tester.element(find.byType(TableScreen)))
        .read(dataInstanceFilterProvider(
                formId: householdForm, assignmentId: 'a-north')
            .notifier)
        .toggleSyncStatus(InstanceSyncStatus.synced);
    await settle(tester, rounds: 3);

    const fsi = '\u2068', pdi = '\u2069';
    final title =
        tester.widget<ScreenTitle>(find.byKey(const ValueKey('records-title')));
    expect(
        title.subtitle, endsWith(' · ${fsi}Kind: In$pdi · $fsi${s.sent}$pdi'));

    await shareAs(tester, ExportFormat.csv);
    final lines = [
      for (final line in utf8
          .decode((await sharedFile(tester, sharer.shared.single)).bytes)
          .split('\r\n'))
        line.split(','),
    ];
    expect(lines[3], [
      s.summaryFilter,
      '${fsi}Kind: In$pdi · $fsi${s.status}$pdi: $fsi${s.sent}$pdi',
    ]);
    await unmountRecordsScreen(tester);
  });

  testWidgets(
      '«مشاركة» asks «المشاركة بصيغة»; CSV shares exactly one .csv, one line per '
      'record: its id, place, day, state and last send attempt, blank when '
      'it was never sent; Excel exactly one .xlsx of the same lines; and '
      'their number by state', (tester) async {
    final form = (await tester.runAsync(store))!;
    await open(tester, form);
    final s = S.current;

    // As on the summary: in the bar's menu, beside the ⓘ's note.
    await tester.tap(find.byKey(const ValueKey('records-more')));
    await settle(tester, rounds: 3);
    await tester.pumpAndSettle();
    final share = find.byKey(const ValueKey('records-share'));
    expect(find.descendant(of: share, matching: find.text(s.share)),
        findsOneWidget);
    expect(
        find.descendant(
            of: find.byKey(const ValueKey('records-this-phone')),
            matching: find.text(s.summaryThisPhoneOnly)),
        findsOneWidget);
    await tester.tap(share);
    await settle(tester, rounds: 3);
    await tester.pumpAndSettle();
    expectSheetHeading(tester, s.shareAs);
    expect(sharer.shared, isEmpty, reason: 'nothing before the choice');
    await tester.tap(exportFormatLine(ExportFormat.csv));
    await settle(tester, rounds: 3);

    final csvShare = sharer.shared.single;
    final csv = await sharedFile(tester, csvShare);
    expect(csv.name, '${csvShare.subject}.csv');
    expect(csv.type, 'text/csv');
    // UTF-8 after a byte order mark, which the decoding drops.
    expect(csv.bytes.take(3), [0xEF, 0xBB, 0xBF]);
    final lines = [
      for (final line in utf8.decode(csv.bytes).split('\r\n')) line.split(','),
    ];
    expect(lines[0], [s.shareForm, 'Distribution']);
    expect(lines[1], [s.activity, 'نشاط تجريبي']);
    expect(lines[2], [s.teams, 'الفريق \u20667\u2069']);
    expect(lines[3], [s.summaryFilter, s.all]);
    expect(lines[4], [s.sharedAt, exportTime(now)]);
    expect(lines[5], ['سجلات هذا الهاتف فقط']);
    expect(lines[6], ['']);
    expect(lines[7],
        [s.recordId, s.place, s.entryDay, s.status, s.lastSendAttempt]);
    final sent = exportTime(attempt);
    expect(lines.sublist(8, 11), [
      ['rec00000003', '0412 الشمال', '2026-05-03', s.syncFailed, sent],
      ['rec00000002', '0412 الشمال', '2026-05-02', s.sent, sent],
      ['rec00000001', '0412 الشمال', '2026-05-01', s.draft, ''],
    ]);
    expect(lines.length, 12);
    expect(
        csvShare.text!.split('\n'),
        containsAllInOrder([
          'Distribution',
          'نشاط تجريبي',
          startsWith(s.sharedAt),
          '${s.records}: 3',
          '${s.draft} 1 · ${s.syncFailed} 1 · ${s.sent} 1',
          'سجلات هذا الهاتف فقط',
        ]));

    // Excel: exactly one .xlsx of the same lines, right to left as the app
    // reads in Arabic, the headings bold; every cell text: an id, a place,
    // a day, a state, a time; and the same short text.
    await shareAs(tester, ExportFormat.xlsx);
    expect(sharer.shared, hasLength(2));
    final excelShare = sharer.shared.last;
    final excel = await sharedFile(tester, excelShare);
    expect(excel.name, '${excelShare.subject}.xlsx');
    expect(excel.type,
        'application/vnd.openxmlformats-officedocument.spreadsheetml.sheet');
    final xlsx = excel.bytes;
    expect(xlsxLines(xlsx), asXlsxLines(lines));
    expect(xlsxRightToLeft(xlsx), isTrue);
    final cells = xlsxCells(xlsx);
    expect(cells.values.map(xlsxKind).toSet(), {'text'});
    for (final (column, heading) in lines[7].indexed) {
      expect(cells[xlsxRef(7, column)]!.getAttribute('s'), '1',
          reason: '$heading bold');
    }
    expect(cells.values.where((cell) => cell.getAttribute('s') != null),
        hasLength(5),
        reason: 'only the headings');

    expect(
        excelShare.text!.split('\n'),
        containsAllInOrder([
          'Distribution',
          'نشاط تجريبي',
          startsWith(s.sharedAt),
          '${s.records}: 3',
          '${s.draft} 1 · ${s.syncFailed} 1 · ${s.sent} 1',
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
    final csv = asXlsxLines([
      for (final line in utf8
          .decode((await sharedFile(tester, csvShare)).bytes)
          .split('\r\n'))
        line.split(','),
    ]);
    final excel = xlsxLines((await sharedFile(tester, excelShare)).bytes);
    for (final (what, share, lines, at) in [
      ('CSV', csvShare, csv, csvAt),
      ('Excel', excelShare, excel, excelAt),
    ]) {
      expect(share.subject, exportName('Distribution', at), reason: what);
      expect(lines[4], [s.sharedAt, exportTime(at)], reason: what);
      expect(
          share.text!.split('\n'), contains('${s.sharedAt}: ${exportTime(at)}'),
          reason: what);
    }
    List<List<String>> untimed(List<List<String>> lines) =>
        [...lines]..removeAt(4);
    expect(untimed(excel), untimed(csv));
    await unmountRecordsScreen(tester);
  });

  testWidgets(
      'no cell is a bare number with a leading zero, which a spreadsheet '
      'reads as a number and drops its zeros: a place without a name shows '
      'its id beside its code', (tester) async {
    final form = (await tester.runAsync(() async {
      final form = await store();
      await (db.update(db.orgUnits)..where((o) => o.id.equals('ou-north')))
          .write(const OrgUnitsCompanion(name: Value('')));
      return form;
    }))!;
    await open(tester, form);
    await shareAs(tester, ExportFormat.csv);

    final file = await sharedFile(tester, sharer.shared.single);
    final cells = [
      for (final line in utf8.decode(file.bytes).split('\r\n'))
        ...line.split(','),
    ];
    expect(cells.where(RegExp(r'^\s*0\d+\s*$').hasMatch), isEmpty);
    expect(cells, contains('0412 ou-north'));
    await unmountRecordsScreen(tester);
  });

  testWidgets('the table is titled «السجلات», the app\'s word for records',
      (tester) async {
    final form = (await tester.runAsync(store))!;
    await open(tester, form);

    expect(
        find.descendant(
            of: find.byType(AppBar), matching: find.text('السجلات')),
        findsOneWidget);
    await unmountRecordsScreen(tester);
  });

  testWidgets(
      'a double tap on «مشاركة» opens one «المشاركة بصيغة», and a quick double '
      'tap on its line shares once and leaves the table open', (tester) async {
    final form = (await tester.runAsync(store))!;
    await open(tester, form);
    final share = find.byKey(const ValueKey('records-share'));
    await tester.tap(find.byKey(const ValueKey('records-more')));
    await settle(tester, rounds: 3);
    await tester.pumpAndSettle();
    await tester.tap(share);
    await tester.tap(share, warnIfMissed: false);
    await settle(tester);
    await tester.pumpAndSettle();
    expect(find.byWidgetPredicate((widget) => widget is ChoiceSheet),
        findsOneWidget);

    // Two taps a finger can make, 50 ms apart.
    final excel = exportFormatLine(ExportFormat.xlsx);
    await tester.tap(excel);
    await tester.pump(const Duration(milliseconds: 50));
    await tester.tap(excel, warnIfMissed: false);
    await settle(tester);
    await tester.pumpAndSettle();
    expect(sharer.shared, hasLength(1));
    expect(find.byType(TableScreen), findsOneWidget);
    await unmountRecordsScreen(tester);
  });

  testWidgets(
      'closing «المشاركة بصيغة» without a choice shares nothing; «مشاركة» asks '
      'again', (tester) async {
    final form = (await tester.runAsync(store))!;
    await open(tester, form);

    await openShare(tester);
    expectSheetHeading(tester, S.current.shareAs);
    // The back button closes it, as a tap above it does.
    await tester.binding.handlePopRoute();
    await settle(tester, rounds: 3);
    await tester.pumpAndSettle();
    expect(exportFormatLine(ExportFormat.csv), findsNothing);
    expect(sharer.shared, isEmpty);
    expect(find.byType(TableScreen), findsOneWidget);

    await openShare(tester);
    await tester.tap(exportFormatLine(ExportFormat.csv));
    await settle(tester, rounds: 3);
    expect(sharer.shared, hasLength(1));
    expect(sharer.shared.single.fileNameOverrides!.single, endsWith('.csv'));
    await unmountRecordsScreen(tester);
  });

  testWidgets(
      'the ⓘ in the menu says only this phone\'s records count, as the '
      'summary\'s does', (tester) async {
    final form = (await tester.runAsync(store))!;
    await open(tester, form);

    await tester.tap(find.byKey(const ValueKey('records-more')));
    await settle(tester, rounds: 3);
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('records-this-phone')));
    await settle(tester, rounds: 3);
    await tester.pumpAndSettle();
    expect(
        find.descendant(
            of: find.byType(AlertDialog),
            matching: find.text(S.current.summaryThisPhoneOnlyDetail)),
        findsOneWidget);
    await unmountRecordsScreen(tester);
  });

  testWidgets('the server\'s share setting off hides «مشاركة»', (tester) async {
    final form = (await tester.runAsync(() async {
      final form = await store();
      await keepTestSettings({'share': false});
      return form;
    }))!;
    await open(tester, form);

    expect(find.byKey(const ValueKey('records-share')), findsNothing);
    expect(find.byKey(const ValueKey('records-more')), findsNothing);
    expect(find.text(S.current.share), findsNothing);
    // The ⓘ stays, on the bar, as on the summary.
    expect(find.byKey(const ValueKey('records-this-phone')), findsOneWidget);
    await unmountRecordsScreen(tester);
  });
}
