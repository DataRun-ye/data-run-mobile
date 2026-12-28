// The server's shared test vectors (test/fixtures/scanned_code), read on
// this host with the engine the app ships.
import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:scanned_code/scanned_code.dart';

void main() {
  final vectors = (jsonDecode(
    File(
      'test/fixtures/scanned_code/test-vectors.json',
    ).readAsStringSync(),
  ) as List<Object?>)
      .cast<Map<String, Object?>>();
  final reader = ScannedCodeReader();

  test('the engine loads on this host', () {
    expect(reader.loadEngine(), isNull);
  });

  test('there are 48 vectors', () {
    expect(vectors, hasLength(48));
  });

  group('a stored value reads as the server reads it', () {
    for (final vector in vectors) {
      test(vector['case']! as String, () {
        final reading = reader.readStored(vector['input']! as String);
        expect(_verdict(reading), _readingOf(vector), reason: '$reading');
      });
    }
  });
}

/// A reading's verdict: (valid, the problem's stable name).
(bool, String?) _verdict(CodeReading reading) => switch (reading) {
      CodeRead() => (true, null),
      CodeRefused(:final problem) => (false, problem.reason.stableName),
      EngineUnavailable(:final cause) => throw StateError(cause),
    };

/// A vector's verdict on its reading alone: a code its field refuses still
/// reads.
(bool, String?) _readingOf(Map<String, Object?> vector) {
  final reason = vector['reason'] as String?;
  const fieldReasons = {
    'NO_INSTANCE',
    'LEVEL_NOT_ACCEPTED',
    'PRODUCT_NOT_ACCEPTED',
  };
  return reason == null || fieldReasons.contains(reason)
      ? (true, null)
      : (false, reason);
}
