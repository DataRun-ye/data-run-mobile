import 'dart:convert';
import 'dart:math' as math;
import 'dart:ui' show FramePhase, FrameTiming;

import 'package:datarunmobile/commons/custom_widgets/lazy_table.dart';
import 'package:datarunmobile/database/app_database.dart';
import 'package:datarunmobile/database/shared/submission_status.dart';
import 'package:datarunmobile/di/injection.dart';
import 'package:datarunmobile/features/form/application/form_provider.dart';
import 'package:datarunmobile/features/form_summary/presentation/form_summary_screen.dart';
import 'package:datarunmobile/generated/l10n.dart';
import 'package:drift/drift.dart' show Value;
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../test/support/app_theme.dart';
import '../test/support/records_harness.dart';

/// The form summary's scroll on a real phone, in profile mode: a form of
/// [places] places, almost all without a record, 50 rows a page, three value
/// columns, in English; three fixed vertical swipes over the table, each
/// frame's build and raster times recorded ([FrameTiming]).
///
/// DANGER: `flutter drive` uninstalls, when it ends, the package it
/// resolved before building. In a tree with no APK built yet that is the
/// Gradle `namespace`, `org.datarun.app`: a plain `flutter drive` run
/// uninstalled the Play-installed app, and its data, from a field tablet
/// (2026-12-22). Never run it plainly. On a device, only this way:
///
/// 1. In a local tree, never committed, set `applicationId` in
///    `android/app/build.gradle.kts` to `org.datarun.app.perf`.
/// 2. Build the APK, then check its id before anything touches the device:
///
///    ```sh
///    flutter build apk --profile \
///      -t integration_test/summary_scroll_perf_test.dart
///    aapt dump badging build/app/outputs/flutter-apk/app-profile.apk \
///      | grep "package: name='org.datarun.app.perf'"
///    ```
///
/// 3. Drive that APK, so the package installed, stopped and uninstalled is
///    the one read from it:
///
///    ```sh
///    flutter drive --profile \
///      --use-application-binary build/app/outputs/flutter-apk/app-profile.apk \
///      --driver=test_driver/perf_driver.dart \
///      --target=integration_test/summary_scroll_perf_test.dart
///    ```
///
/// The numbers land in `build/perf/summary_scroll.json` and on the
/// console (`PERF ...`). The database is in memory and the preferences are
/// mocked: the run reads and writes nothing on the phone but its own app.
///
/// Every form, place and value here is invented.
void main() {
  final binding = IntegrationTestWidgetsFlutterBinding.ensureInitialized();
  // Frames as the engine and the framework ask for them, as in the app.
  binding.framePolicy = LiveTestWidgetsFlutterBindingFramePolicy.benchmarkLive;

  const places = 1156;
  const withRecords = 24;
  const formId = 'form-perf';

  testWidgets('the summary of $places places scrolls', (tester) async {
    await appLocator.reset();
    SharedPreferences.setMockInitialValues({});
    final db = AppDatabase(executor: NativeDatabase.memory(), userId: 'perf');
    await registerRecordsServices(db);

    await storeTestTeam(db, 'team-own', code: '7');
    await db.batch((batch) {
      batch.insertAll(db.orgUnits, [
        for (var p = 1; p <= places; p++)
          OrgUnitsCompanion.insert(
            id: 'ou-$p',
            name: 'قرية الوادي رقم $p',
            code: Value((10000 + p).toString()),
            path: 'ou-$p',
            level: 1,
          ),
      ]);
      batch.insertAll(db.assignments, [
        for (var p = 1; p <= places; p++)
          AssignmentsCompanion.insert(
            id: 'a-$p',
            activity: testActivity,
            team: 'team-own',
            orgUnit: 'ou-$p',
          ),
      ]);
      batch.insertAll(db.assignmentForms, [
        for (var p = 1; p <= places; p++)
          AssignmentFormsCompanion.insert(
            assignment: 'a-$p',
            form: formId,
            canAddSubmissions: const Value(true),
          ),
      ]);
    });
    final form = await storeTestForm(db, formId,
        label: 'Distribution',
        sections: [testSection('main')],
        fields: [
          testField('hh01', 'households', 'IntegerZeroOrPositive', 'main',
              'Households'),
          testField('pp01', 'people', 'IntegerZeroOrPositive', 'main',
              'People'),
          testField('nt01', 'nets', 'IntegerZeroOrPositive', 'main',
              'Nets given'),
        ]);
    for (var p = 1; p <= withRecords; p++) {
      await storeTestRecord(db,
          id: 'r$p',
          formId: formId,
          assignment: 'a-${p * 3}',
          state: switch (p % 3) {
            0 => InstanceSyncStatus.synced,
            1 => InstanceSyncStatus.draft,
            _ => InstanceSyncStatus.finalized,
          },
          createdDate: DateTime.utc(2026, 12, 1 + p % 20, 9),
          data: {
            'main': {'households': p, 'people': 5 * p, 'nets': 2 * p},
          });
    }

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          formTemplateProvider(formId: formId).overrideWith((ref) async => form),
        ],
        child: MaterialApp(
          locale: const Locale('en'),
          theme: appTheme(),
          localizationsDelegates: const [
            S.delegate,
            GlobalMaterialLocalizations.delegate,
            GlobalCupertinoLocalizations.delegate,
            GlobalWidgetsLocalizations.delegate,
          ],
          supportedLocales: S.delegate.supportedLocales,
          home: const FormSummaryScreen(
              activityId: testActivity, formId: formId),
        ),
      ),
    );

    // The records read, the pass run, the table shown.
    final opening = Stopwatch()..start();
    while (find.byType(LazyTable).evaluate().isEmpty) {
      if (opening.elapsed > const Duration(minutes: 2)) {
        fail('The summary did not show in two minutes');
      }
      await Future<void>.delayed(const Duration(milliseconds: 100));
    }
    opening.stop();
    // Settled, and the timings of the opening flushed.
    await Future<void>.delayed(const Duration(seconds: 3));

    final timings = <FrameTiming>[];
    void collect(List<FrameTiming> batch) => timings.addAll(batch);
    SchedulerBinding.instance.addTimingsCallback(collect);

    // Three swipes up the page, as a finger does them: 400 dp in a fifth of
    // a second, released moving, the fling left to run out.
    final table = tester.getRect(find.byType(LazyTable));
    final start = Offset(table.center.dx, table.top + table.height * 0.75);
    for (var swipe = 0; swipe < 3; swipe++) {
      await tester.timedDragFrom(start, const Offset(0, -400),
          const Duration(milliseconds: 200));
      await Future<void>.delayed(const Duration(milliseconds: 1500));
    }
    // The engine reports timings in batches, up to a second apart.
    await Future<void>.delayed(const Duration(seconds: 2));
    SchedulerBinding.instance.removeTimingsCallback(collect);

    final report = frameReport(timings)
      ..['openingMs'] = opening.elapsedMilliseconds
      ..['places'] = places
      ..['screen'] = '${tester.view.physicalSize} @${tester.view.devicePixelRatio}';
    binding.reportData = {'summary_scroll': report};
    // ignore: avoid_print
    print('PERF summary_scroll ${jsonEncode(report)}');

    await tester.pumpWidget(const SizedBox.shrink());
    await db.close();
  });
}

/// Each frame's build (UI thread) and raster time and its whole span, in
/// ms, and their median, 90th percentile and maximum; and the gaps between
/// frames' starts.
Map<String, Object?> frameReport(List<FrameTiming> timings) {
  double ms(Duration d) => d.inMicroseconds / 1000;
  final build = [for (final t in timings) ms(t.buildDuration)];
  final raster = [for (final t in timings) ms(t.rasterDuration)];
  final total = [for (final t in timings) ms(t.totalSpan)];
  final starts = [
    for (final t in timings) t.timestampInMicroseconds(FramePhase.vsyncStart)
  ];
  final gaps = [
    for (var i = 1; i < starts.length; i++) (starts[i] - starts[i - 1]) / 1000
  ];
  Map<String, num> stats(List<double> values) {
    if (values.isEmpty) return {};
    final sorted = [...values]..sort();
    double at(double q) =>
        sorted[math.min(sorted.length - 1, (q * sorted.length).floor())];
    double round(double v) => (v * 10).roundToDouble() / 10;
    return {
      'median': round(at(0.5)),
      'p90': round(at(0.9)),
      'max': round(sorted.last),
      'over16': values.where((v) => v > 16.7).length,
      'over50': values.where((v) => v > 50).length,
      'over100': values.where((v) => v > 100).length,
    };
  }

  return {
    'frames': timings.length,
    'buildMs': stats(build),
    'rasterMs': stats(raster),
    'totalMs': stats(total),
    'gapMs': stats(gaps),
    'perFrame': [
      for (var i = 0; i < timings.length; i++)
        [
          (build[i] * 10).round() / 10,
          (raster[i] * 10).round() / 10,
          (total[i] * 10).round() / 10,
        ],
    ],
  };
}
