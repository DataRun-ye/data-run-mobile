import 'package:datarunmobile/app/di/injection.dart';
import 'package:datarunmobile/app/stacked/app.router.dart';
import 'package:datarunmobile/commons/custom_widgets/async_value.widget.dart';
import 'package:datarunmobile/core/network/if_online_abstract.provider.dart';
import 'package:datarunmobile/core/sync/sync_metadata_repository.dart';
import 'package:datarunmobile/generated/l10n.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:stacked_services/stacked_services.dart';
import 'package:timeago/timeago.dart' as timeago;

class DrawerSyncItem extends ConsumerWidget {
  const DrawerSyncItem({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final syncMetadataRepo = appLocator<SyncMetadataRepository>();
    final lastSynced = lastSyncText(context, syncMetadataRepo.lastSyncTime);

    // ConnectivityBuilder(
    //   onlineBuilder: (BuildContext, WidgetRef) => ,
    //   offlineBuilder: (BuildContext, WidgetRef) => NoConnectionIndicator(),
    // );
    final isOnlineAsync = ref.watch(isOnlineProvider);

    return AsyncValueWidget(
      value: isOnlineAsync,
      valueBuilder: (bool isOnline) => ListTile(
        isThreeLine: true,
        style: ListTileStyle.drawer,
        leading: const Icon(Icons.sync),
        title: Text(S.of(context).fetchUpdates),
        subtitle: Text(
          '${S.of(context).lastSync}:\n '
          '$lastSynced',
          softWrap: true,
        ),
        trailing: isOnline
            ? Icon(Icons.check_circle,
                color: syncMetadataRepo.isInitialSyncDone
                    ? Colors.green
                    : Colors.red)
            : const Icon(Icons.cloud_off, color: Colors.grey),
        onTap: isOnline
            ? () {
                appLocator<NavigationService>().back();
                appLocator<NavigationService>().replaceWithSyncResourcesView();
              }
            : null,
      ),
      loadingBuilder: () => ListTile(
        isThreeLine: true,
        style: ListTileStyle.drawer,
        leading: const Icon(Icons.sync),
        title: Text(S.of(context).fetchUpdates),
        subtitle: Text(
          '${S.of(context).lastSync}:\n '
          '$lastSynced',
          softWrap: true,
        ),
        trailing: const Icon(Icons.cloud_off, color: Colors.grey),
        onTap: null,
      ),
    );
  }
}

/// When the session's last sync completed, as time ago; or that there was
/// none yet.
String lastSyncText(BuildContext context, DateTime? lastSyncTime) =>
    lastSyncTime != null
        ? timeago.format(lastSyncTime.toLocal(),
            locale: Intl.getCurrentLocale())
        : S.of(context).noSyncYet;
