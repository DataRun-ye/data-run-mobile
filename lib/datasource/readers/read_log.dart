import 'dart:async';

import 'package:datarunmobile/core/logging/new_app_logging.dart';
import 'package:sentry_flutter/sentry_flutter.dart';

/// What the readers dropped from the server's answers during one sync run
/// (or one call of a route outside it, such as the profile's): the rows
/// skipped and the values left out.
///
/// It is reported once, at the run's end ([report]): one line on the
/// phone's log and one crash-report breadcrumb, so a crash report sent
/// later in the session says what the server sent that this app could not
/// read; and, when rows were skipped, one crash-report event of its own
/// ([skippedRowsEvent]), so a broken answer reaches the server team even
/// when nothing crashes (a release build writes no log line). Ids are the
/// server's uids; a value is described ("unknown 'PAUSED'", "a number, not
/// text"), never copied, so no name or text a person entered reaches a
/// report.
class ReadLog {
  /// Entries kept in the report; the rest are counted.
  static const int reportedEntries = 20;

  /// Reasons kept per route in the event; the rest are counted.
  static const int reportedReasons = 10;

  /// The message of the event a run that skipped rows sends: one issue for
  /// every such run, its routes and reasons in the event's `sync_read`.
  static const String skippedRowsEvent = 'Sync readers skipped rows';

  final List<String> _entries = [];

  /// Per route, the rows skipped by reason.
  final Map<String, Map<String, int>> _skipped = {};
  int _rows = 0;
  int _values = 0;
  bool _reported = false;

  bool get isEmpty => _entries.isEmpty;

  /// Rows skipped so far.
  int get skippedRows => _rows;

  /// Values left out so far.
  int get droppedValues => _values;

  /// A row of [route]'s answer that could not be read: it is skipped and
  /// its stored copy, if any, is kept.
  void skippedRow(String route, {String? id, required String reason}) {
    _rows++;
    _entries.add('$route ${id ?? '(no id)'}: skipped, $reason');
    final reasons = _skipped.putIfAbsent(route, () => {});
    reasons[reason] = (reasons[reason] ?? 0) + 1;
  }

  /// A value of a row the reader kept, left out ([what] says why).
  void droppedValue(
    String route, {
    String? id,
    required String field,
    required String what,
  }) {
    _values++;
    _entries.add('$route ${id ?? '(no id)'}.$field: $what');
  }

  /// One line: the counts, then at most [reportedEntries] entries.
  String summary() {
    final shown = _entries.take(reportedEntries).join('; ');
    final more = _entries.length - reportedEntries;
    return 'Sync readers dropped $_rows row(s) and $_values value(s): '
        '$shown${more > 0 ? '; and $more more' : ''}';
  }

  /// What the event says: the counts, and per route the rows skipped and
  /// their reasons (at most [reportedReasons] each). No id, no value.
  Map<String, Object> skippedByRoute() => {
        'skippedRows': _rows,
        'droppedValues': _values,
        'routes': {
          for (final MapEntry(key: route, value: reasons) in _skipped.entries)
            route: {
              'skipped': reasons.values.fold(0, (sum, count) => sum + count),
              'reasons': {
                for (final MapEntry(:key, :value)
                    in reasons.entries.take(reportedReasons))
                  key: value,
                if (reasons.length > reportedReasons)
                  'and ${reasons.length - reportedReasons} more': reasons
                      .values
                      .skip(reportedReasons)
                      .fold(0, (sum, count) => sum + count),
              },
            },
        },
      };

  /// Reports what was dropped, once; nothing when nothing was. Rows skipped
  /// send one warning event ([skippedRowsEvent]).
  void report() {
    if (_reported || isEmpty) return;
    _reported = true;
    final line = summary();
    logWarning(line);
    Sentry.addBreadcrumb(Breadcrumb(
      category: 'sync.read',
      message: line,
      level: SentryLevel.warning,
    ));
    if (_rows == 0) return;
    final skipped = skippedByRoute();
    unawaited(Sentry.captureMessage(
      skippedRowsEvent,
      level: SentryLevel.warning,
      withScope: (scope) => scope.setContexts('sync_read', skipped),
    ));
  }
}

/// Describes [value] for the log without copying it.
String describeValue(Object? value) => switch (value) {
      null => 'missing',
      String() => 'text',
      bool() => 'a boolean',
      num() => 'a number',
      List() => 'a list',
      Map() => 'an object',
      _ => 'a ${value.runtimeType}',
    };
