/// Waits in a widget test on a condition, never on a time.
library;

import 'package:flutter_test/flutter_test.dart';

/// Frames of 16 ms, real time let run between them for the database's and
/// the isolates' futures, until [done] holds; not within [frames] frames,
/// the test fails, saying [what].
Future<void> pumpUntil(WidgetTester tester, bool Function() done, String what,
    {int frames = 500}) async {
  for (var frame = 0; !done(); frame++) {
    if (frame >= frames) fail('$what: not within $frames frames');
    await tester
        .runAsync(() => Future<void>.delayed(const Duration(milliseconds: 2)));
    await tester.pump(const Duration(milliseconds: 16));
  }
}

/// Waits, as [pumpUntil] does, until [shown] shows.
Future<void> pumpUntilShown(WidgetTester tester, Finder shown,
        {int frames = 500}) =>
    pumpUntil(tester, () => shown.evaluate().isNotEmpty, '$shown shows',
        frames: frames);
