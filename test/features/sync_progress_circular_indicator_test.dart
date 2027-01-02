import 'package:datarunmobile/core/sync/model/sync_progress_event.dart';
import 'package:datarunmobile/core/sync_manager/sync_progress_global_state.dart';
import 'package:datarunmobile/features/sync/presentation/sync_progress_circular_indicator.dart';
import 'package:datarunmobile/generated/l10n.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  Future<void> show(WidgetTester tester, SyncProgressGlobalState info) =>
      tester.pumpWidget(MaterialApp(
        locale: const Locale('ar'),
        localizationsDelegates: const [
          S.delegate,
          GlobalMaterialLocalizations.delegate,
          GlobalCupertinoLocalizations.delegate,
          GlobalWidgetsLocalizations.delegate,
        ],
        supportedLocales: S.delegate.supportedLocales,
        home: Scaffold(
            body: SyncProgressCircularIndicator(syncProgressInfo: info)),
      ));

  // A run that has not completed: running, between one resource's success
  // and the next one's start (the state SUCCEEDED, not yet completed), or
  // with a resource failed so far.
  for (final (name, state, done) in [
    ('running', SyncProgressState.RUNNING, 3),
    ('between two resources', SyncProgressState.SUCCEEDED, 4),
    ('a resource failed so far', SyncProgressState.FAILED, 5),
  ]) {
    testWidgets(
        'a run $name, not completed: the ring says how far it is, $done of '
        '7, and nothing else', (tester) async {
      await show(
          tester,
          SyncProgressGlobalState(
            overallPercentage: 50,
            overallState: state,
            totalResources: 7,
            completedResources: done,
          ));
      await tester.pump();

      expect(
          tester.widgetList<Text>(find.byType(Text)).map((text) => text.data),
          ['$done/7']);
      expect(find.byType(Icon), findsNothing);
    });
  }

  testWidgets('progress summed a hair above 100% still draws', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        localizationsDelegates: const [
          S.delegate,
          GlobalMaterialLocalizations.delegate,
          GlobalWidgetsLocalizations.delegate,
        ],
        supportedLocales: S.delegate.supportedLocales,
        home: Scaffold(
          body: SyncProgressCircularIndicator(
            syncProgressInfo: SyncProgressGlobalState(
              overallPercentage: 100.00000000000002,
              overallState: SyncProgressState.RUNNING,
              totalResources: 10,
              completedResources: 10,
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);
  });
}
