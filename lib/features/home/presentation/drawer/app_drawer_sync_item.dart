import 'package:datarunmobile/app/di/injection.dart';
import 'package:datarunmobile/core/network/if_online_abstract.provider.dart';
import 'package:datarunmobile/core/sync/sync_metadata_repository.dart';
import 'package:datarunmobile/core/sync_manager/sync_manager.dart';
import 'package:datarunmobile/features/sync/application/start_sync.dart';
import 'package:datarunmobile/generated/l10n.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:timeago/timeago.dart' as timeago;

/// The drawer's sync, two rows:
/// - «مزامنة الآن» (online) starts a run as an automatic one runs
///   ([startSyncNow]): the drawer closes and the home's line shows it; while
///   one is on, it opens the run's details instead;
/// - the status, whose tap opens the sync's details ([openSyncDetails]):
///   a run on («جارٍ المزامنة…»), one the person stopped («أوقفتَ
///   المزامنة»), or one that did not complete («لم تكتمل آخر مزامنة»), with
///   that it retries by itself; then when the phone last synced, whichever
///   resource (one that keeps failing does not age it); and «غير متصل»
///   offline.
class DrawerSyncItem extends ConsumerWidget {
  const DrawerSyncItem({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final sync = appLocator<SyncManager>();
    final metadata = appLocator<SyncMetadataRepository>();
    // Known only once the connection has been checked: until then the
    // item says neither, and starts nothing.
    final connected = ref.watch(isOnlineProvider).value;
    final online = connected == true;

    return ValueListenableBuilder<bool>(
      valueListenable: sync.running,
      builder: (context, running, _) {
        final s = S.of(context);
        final theme = Theme.of(context);
        final cs = theme.colorScheme;
        final outcome = metadata.lastRunOutcome;
        final stopped = !running && outcome == SyncRunOutcome.stopped;
        final notCompleted = !running && !stopped && !metadata.lastRunCompleted;
        final quiet =
            theme.textTheme.bodyMedium?.copyWith(color: cs.onSurfaceVariant);
        void details() {
          Scaffold.maybeOf(context)?.closeDrawer();
          openSyncDetails(context);
        }

        return Column(
          key: const ValueKey('drawer-sync'),
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              key: const ValueKey('drawer-sync-now'),
              style: ListTileStyle.drawer,
              leading: const Icon(Icons.sync),
              title: Text(s.syncNow),
              trailing: running
                  ? const SizedBox.square(
                      dimension: 20,
                      child: CircularProgressIndicator(strokeWidth: 2))
                  : null,
              onTap: running
                  ? details
                  : online
                      ? () {
                          Scaffold.maybeOf(context)?.closeDrawer();
                          startSyncNow();
                        }
                      : null,
            ),
            ListTile(
              key: const ValueKey('drawer-sync-status'),
              style: ListTileStyle.drawer,
              leading: Icon(
                  running
                      ? Icons.sync
                      : stopped
                          ? Icons.pause_circle_outline
                          : notCompleted
                              ? Icons.error_outline
                              : switch (connected) {
                                  true => Icons.check_circle_outline,
                                  false => Icons.cloud_off,
                                  // Still being checked (up to 5 s):
                                  // neither.
                                  null => Icons.hourglass_empty,
                                },
                  color: notCompleted ? cs.error : cs.onSurfaceVariant),
              title: running
                  ? Text(s.syncRunning, style: quiet)
                  : stopped
                      ? Text(s.syncStoppedByYou,
                          style: theme.textTheme.bodyMedium)
                      : notCompleted
                          ? Text(s.lastSyncNotCompleted,
                              style: theme.textTheme.bodyMedium
                                  ?.copyWith(color: cs.error))
                          : Text(
                              s.lastSyncAt(lastSyncText(
                                  context, metadata.latestResourceSync)),
                              style: quiet),
              subtitle: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // The next step: none is needed; «مزامنة الآن», online, is
                  // sooner.
                  if (stopped || notCompleted)
                    Text(online ? s.lastSyncRetriesOrTap : s.lastSyncRetries,
                        style: quiet),
                  if (running || stopped || notCompleted)
                    Text(
                        s.lastSyncAt(
                            lastSyncText(context, metadata.latestResourceSync)),
                        style: quiet),
                  if (connected == false)
                    Text(s.noInternetAccess, style: quiet),
                ],
              ),
              trailing: const Icon(Icons.chevron_right),
              onTap: details,
            ),
          ],
        );
      },
    );
  }
}

/// When the session last synced, as time ago; or that there was none yet.
/// Under a minute ago it reads «الآن» (just now), never «منذ 0 ثانية»; a
/// time in the future (a phone clock corrected backwards since) reads as
/// now too, never as a negative age.
String lastSyncText(BuildContext context, DateTime? lastSyncTime) {
  if (lastSyncTime == null) return S.of(context).noSyncYet;
  final now = DateTime.now();
  if (now.difference(lastSyncTime) < const Duration(minutes: 1)) {
    return S.of(context).syncedJustNow;
  }
  return timeago.format(lastSyncTime, locale: Intl.getCurrentLocale());
}
