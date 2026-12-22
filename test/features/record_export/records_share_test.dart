import 'package:datarunmobile/database/app_database.dart';
import 'package:datarunmobile/database/shared/form_template_model.dart';
import 'package:datarunmobile/database/shared/submission_status.dart';
import 'package:datarunmobile/di/injection.dart';
import 'package:datarunmobile/features/data_instance/presentation/table_screen.dart';
import 'package:datarunmobile/features/form/application/form_provider.dart';
import 'package:datarunmobile/features/record_export/record_export.dart';
import 'package:datarunmobile/generated/l10n.dart';
import 'package:drift/drift.dart' show Value;
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../support/records_harness.dart';
import '../../support/summary_forms.dart';
import '../../support/xlsx_reading.dart';

/// The records table's «مشاركة»: one line per record, the evidence a
/// dispute needs, behind the server's `share` setting. Every place, team
/// and value here is invented.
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
      const TableScreen(formId: householdForm, assignmentId: 'a-north'),
      locale: const Locale('ar'),
      screen: const Size(360, 800),
      overrides: [
        formTemplateProvider(formId: form.id).overrideWith((ref) async => form),
      ],
      settle: false,
    );
    await settle(tester);
  }

  testWidgets(
      '«مشاركة» shares one line per record: its id, place, day, state and '
      'last send attempt, blank when it was never sent; and its number by '
      'state', (tester) async {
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

    final export = sharer.shared.single;
    expect(export.csv.startsWith('\uFEFF'), isTrue);
    final lines = [
      for (final line in export.csv.substring(1).split('\r\n')) line.split(','),
    ];
    expect(lines[0], [s.shareForm, 'Distribution']);
    expect(lines[1], [s.activity, 'نشاط تجريبي']);
    expect(lines[2], [s.teams, 'الفريق 7']);
    expect(lines[3], [s.summaryFilter, s.all]);
    expect(lines[4].first, s.sharedAt);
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

    // The Excel file holds the same lines, right to left as the app reads
    // in Arabic, the headings bold; every cell text: an id, a place, a day,
    // a state, a time.
    final xlsx = export.xlsx;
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
        export.text.split('\n'),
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
    await tester.tap(find.byKey(const ValueKey('records-more')));
    await settle(tester, rounds: 3);
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('records-share')));
    await settle(tester, rounds: 3);

    final cells = [
      for (final line in sharer.shared.single.csv.substring(1).split('\r\n'))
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

  testWidgets('a double tap on «مشاركة» shares once', (tester) async {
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
    expect(sharer.shared, hasLength(1));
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

class _RecordingSharer extends ExportSharer {
  final shared = <RecordExport>[];

  @override
  Future<void> share(RecordExport export) async => shared.add(export);
}
