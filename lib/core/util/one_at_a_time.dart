import 'package:flutter/scheduler.dart';
import 'package:flutter/widgets.dart';

/// A job that runs one at a time in the app's navigator: a start while the
/// same job runs is dropped, as the second tap of a double tap is. Each
/// entry point of a job goes through it, so two of them cannot stack
/// either (the home's «إضافة سجل» and the summary's "+" alike).
enum OneAtATime {
  /// Starting a new record: reading where it can be made, the place
  /// picker, and the form's opening.
  newRecord,

  /// Sharing records: the choice of format («المشاركة بصيغة»), reading them,
  /// then the share sheet.
  share;

  /// The jobs running, by navigator: a navigator gone takes its jobs with
  /// it.
  static final _running = Expando<Set<OneAtATime>>();

  /// Runs [action] unless this job already runs in [context]'s navigator.
  /// The job is held until [action] completes, however it ends, and one
  /// frame more: a screen it opened (a record's form) then covers the
  /// button the second tap was meant for.
  Future<void> run(BuildContext context, Future<void> Function() action) async {
    final navigator = Navigator.maybeOf(context, rootNavigator: true);
    if (navigator == null) return action();
    final running = _running[navigator] ??= <OneAtATime>{};
    if (!running.add(this)) return;
    try {
      await action();
    } finally {
      await SchedulerBinding.instance.endOfFrame;
      running.remove(this);
    }
  }
}
