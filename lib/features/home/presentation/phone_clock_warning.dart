import 'dart:async';

import 'package:datarunmobile/app/di/injection.dart';
import 'package:datarunmobile/core/http/server_clock.dart';
import 'package:datarunmobile/core/logging/new_app_logging.dart';
import 'package:datarunmobile/core/settings/app_settings.dart';
import 'package:datarunmobile/core/util/date_helper.dart';
import 'package:datarunmobile/generated/l10n.dart';
import 'package:flutter/material.dart';

/// Says on the home that the phone's date or time is wrong: it differs
/// from the server's by more than [ServerClock.tolerance], as the server's
/// latest answer measured it (every answer does, a sync's, a send's). Forms
/// take "today" and entry times from the phone, so it would record wrong
/// dates. What is wrong, the next step, then the two times; nothing while
/// the clock is right.
///
/// The person corrects the clock in the phone's settings and comes back:
/// while it shows, the app's return asks the server once more (its
/// settings read, the first request of every sync, [AppSettingsReader]),
/// whose answer clears it, or keeps it.
class PhoneClockWarning extends StatefulWidget {
  const PhoneClockWarning({super.key, this.clock});

  /// The server's clock; [ServerClock.instance] unless a test gives one.
  final ServerClock? clock;

  @override
  State<PhoneClockWarning> createState() => _PhoneClockWarningState();
}

class _PhoneClockWarningState extends State<PhoneClockWarning> {
  late final AppLifecycleListener _lifecycle;

  ServerClock get _clock => widget.clock ?? ServerClock.instance;

  @override
  void initState() {
    super.initState();
    _lifecycle = AppLifecycleListener(onResume: _askServerAgain);
  }

  void _askServerAgain() {
    if (!_clock.isWrong) return;
    unawaited(appLocator<AppSettingsReader>()
        .refresh()
        .catchError((Object error, StackTrace stackTrace) {
      logInfo('The server was not asked its time again', source: error);
    }));
  }

  @override
  void dispose() {
    _lifecycle.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final clock = _clock;
    return ValueListenableBuilder<Duration?>(
      valueListenable: clock.skew,
      builder: (context, _, __) {
        final serverNow = clock.serverNow;
        if (!clock.isWrong || serverNow == null) {
          return const SizedBox.shrink();
        }
        final s = S.of(context);
        final theme = Theme.of(context);
        final cs = theme.colorScheme;
        final format = DateHelper.uiDateFormatNoSeconds();
        final on = cs.onErrorContainer;
        return Card(
          key: const ValueKey('phone-clock-warning'),
          margin: const EdgeInsets.fromLTRB(8, 8, 8, 0),
          color: cs.errorContainer,
          child: Padding(
            padding: const EdgeInsetsDirectional.fromSTEB(16, 12, 16, 12),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(Icons.schedule, color: on),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(s.phoneClockWrongTitle,
                          style:
                              theme.textTheme.titleSmall?.copyWith(color: on)),
                      const SizedBox(height: 4),
                      Text(s.phoneClockWrongStep,
                          style:
                              theme.textTheme.bodyMedium?.copyWith(color: on)),
                      const SizedBox(height: 4),
                      Text(
                          s.phoneClockWrongTimes(
                            format.format(DateTime.now()),
                            format.format(serverNow),
                          ),
                          style:
                              theme.textTheme.bodySmall?.copyWith(color: on)),
                    ],
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}
