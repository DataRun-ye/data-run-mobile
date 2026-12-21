import 'dart:convert';
import 'dart:io';

import 'package:datarunmobile/app/di/injection.dart';
import 'package:datarunmobile/core/http/http_client.dart';
import 'package:datarunmobile/core/sync/model/sync_config.dart';
import 'package:datarunmobile/core/sync/model/sync_progress_event.dart';
import 'package:datarunmobile/database/app_database.dart';
import 'package:datarunmobile/database/converters/custom_serializer.dart';
import 'package:datarunmobile/datasource/abstract_datasource.dart';
import 'package:datarunmobile/datasource/readers/read_log.dart';
import 'package:dio/dio.dart' hide ProgressCallback;
import 'package:drift/drift.dart' hide JsonKey;
import 'package:drift/native.dart';

/// A route's sample answer (`test/fixtures/server_answers/<name>.json`),
/// built from the server's code and marked with the files it was derived
/// from (`_derivedFrom`, a key every reader ignores). A deep copy each
/// time, so a test may change it.
Map<String, dynamic> sampleAnswer(String name) => jsonDecode(
      File('test/fixtures/server_answers/$name.json').readAsStringSync(),
    ) as Map<String, dynamic>;

/// The items of [answer]'s list [key], as objects a test may change.
List<Map<String, dynamic>> itemsOf(Map<String, dynamic> answer, String key) =>
    (answer[key] as List).cast<Map<String, dynamic>>();

/// A fresh in-memory database.
AppDatabase memoryDatabase(String name) => AppDatabase(
      executor: NativeDatabase.memory(),
      userId: name,
    );

/// Serves each request the answer whose key starts its path (the longest
/// such key); records what was asked.
class AnswerServer extends HttpClient<dynamic> {
  AnswerServer(this.answers);

  final Map<String, Object?> answers;
  final List<String> asked = [];

  @override
  Future<Response<dynamic>> request({
    required String resourceName,
    String? path,
    required String method,
    Object? data,
    Map<String, dynamic>? headers,
  }) async {
    asked.add(resourceName);
    final keys = answers.keys.where(resourceName.startsWith).toList()
      ..sort((a, b) => b.length.compareTo(a.length));
    if (keys.isEmpty) {
      throw DioException(
        requestOptions: RequestOptions(path: resourceName),
        response: Response<dynamic>(
          statusCode: 404,
          requestOptions: RequestOptions(path: resourceName),
        ),
        type: DioExceptionType.badResponse,
      );
    }
    return Response<dynamic>(
      data: answers[keys.first],
      statusCode: 200,
      requestOptions: RequestOptions(path: resourceName),
    );
  }
}

/// What one resource's sync did: its last progress event and what its
/// readers dropped.
class SyncOutcome {
  SyncOutcome(this.state, this.log);

  final SyncProgressState state;
  final ReadLog log;
}

/// Syncs [resource] against [answers] into [database] (registered for the
/// datasources, which find it in the app's locator).
Future<SyncOutcome> syncResource(
  AppDatabase database,
  AbstractDatasource<dynamic> Function() resource,
  Map<String, Object?> answers,
) async {
  await appLocator.reset();
  appLocator
    ..registerSingleton<AppDatabase>(database)
    ..registerSingleton<HttpClient<dynamic>>(AnswerServer(answers));
  final events = <SyncProgressEvent>[];
  final log = ReadLog();
  try {
    await resource().syncWithRemote(
      options: SyncConfig(readLog: log),
      progressCallback: events.add,
    );
  } on Object {
    // A connection failure rethrows after its outcome is recorded.
  }
  return SyncOutcome(events.last.syncProgressState, log);
}

/// [rows] as the values of [columns] (their Dart names), one map per row,
/// in a stable order: what the equivalence test compares.
List<String> columnsOf(
  Iterable<DataClass> rows,
  Set<String> columns,
) {
  final serializer = CustomSerializer();
  return [
    for (final row in rows)
      jsonEncode({
        for (final MapEntry(:key, :value)
            in row.toJson(serializer: serializer).entries)
          if (columns.contains(key)) key: value,
      }),
  ]..sort();
}
