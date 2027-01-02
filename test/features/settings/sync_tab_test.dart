import 'package:datarunmobile/core/sync/sync_metadata_repository.dart';
import 'package:datarunmobile/di/injection.dart';
import 'package:datarunmobile/features/settings/presentation/sync_tab_view.dart';
import 'package:datarunmobile/generated/l10n.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../support/records_harness.dart';

/// The Settings screen's sync tab says when the last sync that completed
/// ran, as the drawer does; the phone keeps no interval of its own.
void main() {
  late SharedPreferences prefs;

  setUp(() async {
    await appLocator.reset();
    SharedPreferences.setMockInitialValues({});
    prefs = await SharedPreferences.getInstance();
    appLocator.registerSingleton<SyncMetadataRepository>(
        SyncMetadataRepository.forSession(prefs, () => testSession));
  });

  tearDown(appLocator.reset);

  Future<void> openTab(WidgetTester tester) => pumpRecordsScreen(
      tester, const Scaffold(body: SyncSettingTabView()),
      locale: const Locale('ar'), screen: const Size(360, 640));

  testWidgets(
      'after a sync it names when the last sync completed, never a status '
      'that a later failed sync would leave unchanged', (tester) async {
    await tester.runAsync(() =>
        SyncMetadataRepository.forSession(prefs, () => testSession)
            .recordRunEnd(SyncRunOutcome.complete));
    await openTab(tester);
    final s = S.current;

    expect(find.text(s.lastSync), findsOneWidget);
    expect(find.text(s.noSyncYet), findsNothing);
    expect(find.byType(DropdownButton), findsNothing,
        reason: 'the interval is the server\'s');
    expect(find.text('اكتمل'), findsNothing);
  });

  testWidgets(
      'a sync completed under a minute ago reads «الآن», never «منذ 0 ثانية»',
      (tester) async {
    await tester.runAsync(() =>
        SyncMetadataRepository.forSession(prefs, () => testSession)
            .recordRunEnd(SyncRunOutcome.complete));
    await openTab(tester);

    expect(find.text('الآن'), findsOneWidget);
    expect(find.textContaining('ثاني'), findsNothing);
  });

  testWidgets('before any sync it says there was none yet', (tester) async {
    await openTab(tester);

    expect(find.text(S.current.noSyncYet), findsOneWidget);
  });
}
