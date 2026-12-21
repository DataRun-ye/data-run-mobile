import 'package:datarunmobile/core/sync/sync_metadata_repository.dart';
import 'package:datarunmobile/app/di/injection.dart';
import 'package:datarunmobile/features/home/presentation/drawer/app_drawer_sync_item.dart';
import 'package:datarunmobile/generated/l10n.dart';
import 'package:flutter/material.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';

class SyncSettingTabView extends HookConsumerWidget {
  const SyncSettingTabView({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final syncMetadataRepo = appLocator<SyncMetadataRepository>();
    return ListView(
      padding: const EdgeInsets.all(16.0),
      children: [
        Text(S.of(context).syncSettings,
            style: Theme.of(context).textTheme.titleLarge),

        // When the last sync completed, as the drawer says it: a sync that
        // fails records nothing, so a status would keep reading "done".
        Card(
          child: ListTile(
            leading: Icon(Icons.sync,
                color: Theme.of(context).colorScheme.onSurfaceVariant),
            title: Text(S.of(context).lastSync),
            subtitle: Text(
                lastSyncText(context, syncMetadataRepo.lastSyncTime)),
          ),
        ),

        // const SizedBox(height: 20),
        // Text(S.of(context).syncSummaryTitle,
        //     style: Theme.of(context).textTheme.titleMedium),

        // Show summary for *all* entities:
        // const SyncSummaryCard(),

        // Or, show just “formTemplates”:
        // const SyncSummaryCard(entityFilter: 'formTemplates'),
      ],
    );
  }
}
