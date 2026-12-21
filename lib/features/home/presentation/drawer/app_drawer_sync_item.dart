import 'package:datarunmobile/app/di/injection.dart';
import 'package:datarunmobile/app/stacked/app.router.dart';
import 'package:datarunmobile/core/network/if_online_abstract.provider.dart';
import 'package:datarunmobile/core/sync/sync_metadata_repository.dart';
import 'package:datarunmobile/core/sync_manager/sync_manager.dart';
import 'package:datarunmobile/generated/l10n.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:stacked_services/stacked_services.dart';
import 'package:timeago/timeago.dart' as timeago;

/// The drawer's sync: a tap opens the sync screen (online), which shows
/// the session's sync and starts one when none is on. Its lines follow the
/// session's last run, not its first: a run on («جارٍ المزامنة…»), or one
/// that did not complete («لم تكتمل آخر مزامنة», and that it retries by
/// itself, or a tap syncs now); then when the phone last
/// synced, whichever resource (one that keeps failing does not age it);
/// and «غير متصل» offline.
class DrawerSyncItem extends ConsumerWidget {
  const DrawerSyncItem({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final sync = appLocator<SyncManager>();
    final metadata = appLocator<SyncMetadataRepository>();
    // Known only once the connection has been checked: until then the
    // item says neither, and opens nothing.
    final connected = ref.watch(isOnlineProvider).value;
    final online = connected == true;

    return ValueListenableBuilder<bool>(
      valueListenable: sync.running,
      builder: (context, running, _) {
        final s = S.of(context);
        final theme = Theme.of(context);
        final cs = theme.colorScheme;
        final notCompleted = !running && !metadata.lastRunCompleted;
        final quiet =
            theme.textTheme.bodyMedium?.copyWith(color: cs.onSurfaceVariant);
        return ListTile(
          key: const ValueKey('drawer-sync'),
          style: ListTileStyle.drawer,
          leading: const Icon(Icons.sync),
          title: Text(s.fetchUpdates),
          subtitle: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (running)
                Text(s.syncRunning, style: quiet)
              else if (notCompleted) ...[
                Text(s.lastSyncNotCompleted,
                    style:
                        theme.textTheme.bodyMedium?.copyWith(color: cs.error)),
                // The next step: none is needed; a tap, online, is sooner.
                Text(online ? s.lastSyncRetriesOrTap : s.lastSyncRetries,
                    style: quiet),
              ],
              Text(
                  '${s.lastSync}: ${lastSyncText(context, metadata.latestResourceSync)}',
                  style: quiet),
              if (connected == false) Text(s.noInternetAccess, style: quiet),
            ],
          ),
          trailing: running
              ? const SizedBox.square(
                  dimension: 20,
                  child: CircularProgressIndicator(strokeWidth: 2))
              : Icon(
                  notCompleted
                      ? Icons.error_outline
                      : switch (connected) {
                          true => Icons.check_circle_outline,
                          false => Icons.cloud_off,
                          // Still being checked (up to 5 s): neither.
                          null => Icons.hourglass_empty,
                        },
                  color: notCompleted ? cs.error : cs.onSurfaceVariant),
          onTap: online
              ? () {
                  appLocator<NavigationService>().back();
                  appLocator<NavigationService>()
                      .replaceWithSyncResourcesView();
                }
              : null,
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
