import 'package:datarunmobile/core/http/server_clock.dart';
import 'package:datarunmobile/core/util/date_helper.dart';
import 'package:datarunmobile/generated/l10n.dart';
import 'package:flutter/material.dart';

/// Says on the home that the phone's date or time is wrong: it differs
/// from the server's by more than [ServerClock.tolerance], as the server's
/// latest answer measured it (every answer does, a sync's, a send's). Forms
/// take "today" and entry times from the phone, so it would record wrong
/// dates. What is wrong, the next step, then the two times; nothing while
/// the clock is right.
class PhoneClockWarning extends StatelessWidget {
  const PhoneClockWarning({super.key, this.clock});

  /// The server's clock; [ServerClock.instance] unless a test gives one.
  final ServerClock? clock;

  @override
  Widget build(BuildContext context) {
    final clock = this.clock ?? ServerClock.instance;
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
