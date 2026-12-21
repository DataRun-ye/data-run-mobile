import 'dart:async';
import 'dart:io';

import 'package:datarunmobile/core/http/http_client.dart';
import 'package:datarunmobile/core/sync/model/sync_progress_event.dart';
import 'package:datarunmobile/database/app_database.dart';
import 'package:datarunmobile/datasource/remote_data_sources/assignment_datasource.dart';
import 'package:datarunmobile/di/injection.dart';
import 'package:dio/dio.dart' hide ProgressCallback;
import 'package:drift/drift.dart' show driftRuntimeOptions;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';

/// The sync's assignments step at the size of a field supervisor's account
/// (2,516 places, 14,679 grants: the study's account A), its database on a
/// background isolate as on the phone (`NativeDatabase.createInBackground`),
/// and what it costs the screen's isolate meanwhile: a 16 ms timer there
/// measures the stalls. The answers come decoded (dio decodes a large one
/// off the screen's isolate); what is left on it is the mapping, the
/// progress events and handing the rows to the database's isolate.
///
/// The step works in slices (`sync_slices.dart`): a yield every 500 items
/// mapped, drift's batches of 500 rows in the one transaction, and one
/// progress event per step, not per row.
///
/// Times are printed (`SCALE ...`), not asserted: on a loaded machine one
/// stall can take seconds. Counts are asserted. Every id is invented.
void main() {
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
  const places = 2516;
  const grants = 14679;

  late Directory files;
  late AppDatabase db;

  setUp(() async {
    await appLocator.reset();
    files = await Directory.systemTemp.createTemp('assignments-at-scale');
    db = AppDatabase(
      executor:
          NativeDatabase.createInBackground(File('${files.path}/scale.sqlite')),
      userId: 'scale',
    );
    appLocator
      ..registerSingleton<AppDatabase>(db)
      ..registerSingleton<HttpClient<dynamic>>(
          _Server(places: places, grants: grants));
  });

  tearDown(() async {
    await db.close();
    await appLocator.reset();
    await files.delete(recursive: true);
  });

  test(
      'the assignments step of a 2,516-place account: its stalls of the '
      'screen\'s isolate, first stored and then unchanged', () async {
    for (final run in ['first', 'unchanged']) {
      final events = <SyncProgressEvent>[];
      final stalls = <int>[];
      var last = DateTime.now();
      final ticker = Timer.periodic(const Duration(milliseconds: 16), (_) {
        final now = DateTime.now();
        stalls.add(now.difference(last).inMilliseconds - 16);
        last = now;
      });
      final watch = Stopwatch()..start();
      await AssignmentDatasource().syncWithRemote(progressCallback: events.add);
      watch.stop();
      ticker.cancel();

      final longest =
          stalls.isEmpty ? 0 : stalls.reduce((a, b) => a > b ? a : b);
      // ignore: avoid_print
      print('SCALE assignments $run: step ${watch.elapsedMilliseconds} ms, '
          'longest stall $longest ms, '
          'stalls over 50 ms ${stalls.where((s) => s > 50).length}, '
          'progress events ${events.length}');

      expect(events.last.syncProgressState, SyncProgressState.SUCCEEDED);
      expect(events.length, lessThan(20),
          reason: 'one progress event per step, not one per row');
      expect(await db.select(db.assignments).get(), hasLength(places));
      expect(await db.select(db.assignmentForms).get(), hasLength(grants));
    }
  });
}

/// The server's two answers of the assignments step: the assignments, and
/// the forms each grants ([grants] spread over [places]).
class _Server extends HttpClient<dynamic> {
  _Server({required this.places, required this.grants});

  final int places;
  final int grants;

  static const forms = ['f-1', 'f-2', 'f-3', 'f-4', 'f-5', 'f-6', 'f-7'];

  String _id(int i) => 'a${i.toString().padLeft(10, '0')}';

  int _formsOf(int i) {
    final base = grants ~/ places;
    return base + (i < grants - base * places ? 1 : 0);
  }

  @override
  Future<Response<dynamic>> request({
    required String resourceName,
    String? path,
    required String method,
    Object? data,
    Map<String, dynamic>? headers,
  }) async {
    final Map<String, dynamic> body;
    if (resourceName.startsWith('assignments/forms')) {
      body = {
        'assignments': [
          for (var i = 0; i < places; i++)
            {
              'id': _id(i),
              'activity': 'activity-1',
              'team': 'team-${i % 40}',
              'orgUnit': 'ou-$i',
              'progressStatus': 'PLANNED',
              'accessibleForms': [
                for (var f = 0; f < _formsOf(i); f++)
                  {
                    'assignment': _id(i),
                    'form': forms[f],
                    'canAddSubmissions': true,
                    'canViewSubmissions': true,
                    'canEditSubmissions': f.isEven,
                    'canDeleteSubmissions': false,
                  },
              ],
            },
        ],
      };
    } else {
      body = {
        'assignments': [
          for (var i = 0; i < places; i++)
            {
              'uid': _id(i),
              'code': 'A$i',
              'activity': {'uid': 'activity-1', 'code': 'ACT'},
              'orgUnit': {'uid': 'ou-$i', 'code': '${4000 + i}'},
              'team': {'uid': 'team-${i % 40}', 'code': '${i % 40}'},
              'startDay': 1 + i % 10,
              'status': 'PLANNED',
              'disabled': false,
              'label': {'en': 'Village $i', 'ar': 'قرية $i'},
            },
        ],
      };
    }
    return Response<dynamic>(
      data: body,
      statusCode: 200,
      requestOptions: RequestOptions(path: resourceName),
    );
  }
}
