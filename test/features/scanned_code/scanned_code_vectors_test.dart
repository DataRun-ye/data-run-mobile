// The server's shared test vectors (test/fixtures/scanned_code), read on
// this host with the engine the app ships, and checked against their field.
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

  test('there are 62 vectors', () {
    expect(vectors, hasLength(62));
  });

  group('a stored value gets the server\'s verdict', () {
    for (final vector in vectors) {
      test(vector['case']! as String, () {
        final reading = reader.readStored(vector['input']! as String);
        expect(
          _verdict(reading, vector['scan']),
          (vector['valid'], vector['reason']),
          reason: '$reading',
        );
      });
    }
  });

  group('the same value typed gets the same verdict', () {
    // Typed entry normalizes what it reads, where a stored value must
    // already be normalized: these read as the code they stand for. A
    // space typed is the label's print spacing, which no GS1 character set
    // holds, so it is left out.
    const normalizedWhenTyped = {
      'unsorted: the net typed in its printed order':
          '(01)06973325391877(10)YE522545(11)251200(21)032561AD7',
      'AIs sorted as numbers: (37) before (240)':
          '(00)069733253918768274(02)06973325391877(10)YE522545(11)251200'
              '(240)ABC(37)50',
      'an AI twice, the same value': '(01)06973325391877(21)A1',
      'a space in the batch': '(01)06973325391877(10)YE522545(21)A1',
    };
    for (final vector in vectors) {
      final name = vector['case']! as String;
      test(name, () {
        final reading = reader.readTyped(vector['input']! as String);
        final normalized = normalizedWhenTyped[name];
        if (normalized != null) {
          expect(reading, isA<CodeRead>());
          expect((reading as CodeRead).code.value, normalized);
          expect(_verdict(reading, vector['scan']), (true, null));
        } else {
          expect(
            _verdict(reading, vector['scan']),
            (vector['valid'], vector['reason']),
            reason: '$reading',
          );
        }
      });
    }
  });
}

/// A reading's verdict for a field with the vector's settings: (valid, the
/// problem's stable name).
(bool, String?) _verdict(CodeReading reading, Object? scan) {
  switch (reading) {
    case CodeRefused(:final problem):
      return (false, problem.reason.stableName);
    case EngineUnavailable(:final cause):
      throw StateError(cause);
    case CodeRead(:final code):
      final settings = (scan as Map<String, Object?>?) ?? const {};
      final problem = ScannedCodeCheck.problemOf(
        code,
        accepts: {
          for (final name in (settings['accepts'] as List<Object?>?) ?? [])
            CodeLevel.named(name! as String)!,
        },
        gtins: (settings['gtins'] as List<Object?>?)?.cast<String>().toSet(),
      );
      return problem == null
          ? (true, null)
          : (false, problem.reason.stableName);
  }
}
