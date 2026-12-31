import 'package:datarunmobile/app/di/injection.dart';
import 'package:datarunmobile/core/settings/app_settings.dart';
import 'package:datarunmobile/core/sync/sync_metadata_repository.dart';
import 'package:datarunmobile/core/sync_manager/sync_manager.dart';
import 'package:datarunmobile/features/activity_forms/presentation/activity_forms_view.dart';
import 'package:datarunmobile/generated/l10n.dart';
import 'package:flutter/material.dart';

/// Says on the home that the phone's data is old: its last complete sync
/// ([SyncMetadataRepository.lastSyncTime]) is older than twice the
/// server's interval (`syncIntervalHours`, 48 hours by default), whatever
/// the cause: no connection, failures, or one resource that keeps
/// failing, when it says the update is incomplete instead (another synced
/// since: [SyncMetadataRepository.latestResourceSync]). One failed run is
/// not said here: the app retries it within the hour, and the drawer says
/// it.
///
/// Quiet, on the surface's high container, not the error colour: it never
/// competes with the clock warning above it. «مزامنة الآن» beside it
/// ([SyncNowButton]). It follows the session's sync: the first run that
/// completes removes it.
class PhoneDataOld extends StatelessWidget {
  const PhoneDataOld({super.key});

  @override
  Widget build(BuildContext context) {
    final sync = appLocator<SyncManager>();
    return ValueListenableBuilder<bool>(
      valueListenable: sync.running,
      builder: (context, _, __) {
        final metadata = appLocator<SyncMetadataRepository>();
        final lastComplete = metadata.lastSyncTime;
        if (!metadata.isInitialSyncDone || lastComplete == null) {
          return const SizedBox.shrink();
        }
        final now = DateTime.now();
        final old = appSettings.syncInterval * 2;
        final age = now.difference(lastComplete);
        if (age <= old) return const SizedBox.shrink();

        final s = S.of(context);
        final theme = Theme.of(context);
        final cs = theme.colorScheme;
        final latest = metadata.latestResourceSync;
        final partly = latest != null && now.difference(latest) <= old;
        final ageText =
            age.inDays >= 1 ? s.ageDays(age.inDays) : s.ageHours(age.inHours);
        return Card(
          key: const ValueKey('phone-data-old'),
          margin: const EdgeInsets.fromLTRB(8, 8, 8, 0),
          elevation: 0,
          color: cs.surfaceContainerHigh,
          child: Padding(
            padding: const EdgeInsetsDirectional.fromSTEB(16, 12, 12, 8),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Icon(Icons.update, color: cs.onSurfaceVariant),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        partly
                            ? s.phoneDataPartlyOld(ageText)
                            : s.phoneDataOld(ageText),
                        style: theme.textTheme.bodyMedium
                            ?.copyWith(color: cs.onSurface),
                      ),
                    ),
                  ],
                ),
                const Align(
                  alignment: AlignmentDirectional.centerEnd,
                  child: SyncNowButton(tonal: true),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}
