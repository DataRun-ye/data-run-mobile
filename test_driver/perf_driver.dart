import 'package:integration_test/integration_test_driver.dart';

/// Writes what an on-device profile run of `integration_test/` reports to
/// `build/perf/<name>.json`. Run it only as
/// `integration_test/summary_scroll_perf_test.dart` says: a plain
/// `flutter drive` uninstalls `org.datarun.app` from the device.
Future<void> main() => integrationDriver(
      responseDataCallback: (data) async {
        if (data == null) return;
        for (final MapEntry(key: name, value: report) in data.entries) {
          await writeResponseData({name: report},
              testOutputFilename: name, destinationDirectory: 'build/perf');
        }
      },
    );
