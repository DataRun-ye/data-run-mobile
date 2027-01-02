import 'package:datarunmobile/datasource/readers/read_log.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sentry_flutter/sentry_flutter.dart';

/// What a sync run reports of what its readers dropped (ReadLog.report):
/// with rows skipped, one crash-report event, so a broken answer reaches
/// the server team; its routes, counts and reasons only, never a value.
void main() {
  late List<SentryEvent> sent;

  setUp(() async {
    sent = [];
    await Sentry.init((options) {
      options
        ..dsn = 'https://public@sentry.example.invalid/1'
        ..beforeSend = (event, hint) {
          sent.add(event);
          return null;
        };
    });
  });

  tearDown(Sentry.close);

  /// The events sent so far, once the crash reporter's queue ran.
  Future<List<SentryEvent>> events() async {
    for (var i = 0; i < 50 && sent.isEmpty; i++) {
      await Future<void>.delayed(const Duration(milliseconds: 10));
    }
    await Future<void>.delayed(const Duration(milliseconds: 20));
    return sent;
  }

  test(
      'a run that skipped rows sends one warning event: per route, the '
      'rows skipped and why', () async {
    final log = ReadLog()
      ..skippedRow('assignments', id: 'Asg0000001a', reason: 'no team.uid')
      ..skippedRow('assignments', id: 'Asg0000002b', reason: 'no team.uid')
      ..skippedRow('optionSets.options',
          id: 'OSet000001a', reason: 'options is missing')
      ..droppedValue('orgUnits',
          id: 'Ou00000001a', field: 'code', what: 'a number, not text');

    log.report();
    log.report();

    final event = (await events()).single;
    expect(event.level, SentryLevel.warning);
    expect(event.message?.formatted, 'Sync readers skipped rows');
    expect(event.contexts['sync_read'], {
      'skippedRows': 3,
      'droppedValues': 1,
      'routes': {
        'assignments': {
          'skipped': 2,
          'reasons': {'no team.uid': 2},
        },
        'optionSets.options': {
          'skipped': 1,
          'reasons': {'options is missing': 1},
        },
      },
    });
  });

  test('a run that only left values out sends no event', () async {
    ReadLog()
      ..droppedValue('orgUnits',
          id: 'Ou00000001a', field: 'code', what: 'a number, not text')
      ..report();

    expect(await events(), isEmpty);
  });
}
