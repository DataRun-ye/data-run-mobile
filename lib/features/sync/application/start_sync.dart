import 'dart:async';

import 'package:datarunmobile/app/di/injection.dart';
import 'package:datarunmobile/app/stacked/app.router.dart';
import 'package:datarunmobile/core/logging/new_app_logging.dart';
import 'package:datarunmobile/core/settings/app_settings.dart';
import 'package:datarunmobile/core/sync_manager/sync_manager.dart';
import 'package:datarunmobile/features/sync/presentation/sync_resources_view.dart';
import 'package:flutter/material.dart';
import 'package:stacked_services/stacked_services.dart';

/// A sync the person asks for («مزامنة الآن»), run as an automatic one is:
/// behind the screens, the home's line and the drawer showing it, unless
/// the server's `backgroundSync` is off, when it blocks on the sync screen
/// as an automatic one then does. A run already on is joined. Returns
/// whether it runs behind the screens: the sync screen says the rest.
bool startSyncNow() {
  if (!appSettings.backgroundSync) {
    appLocator<NavigationService>().replaceWithSyncResourcesView();
    return false;
  }
  unawaited(appLocator<SyncManager>()
      .syncAll()
      .catchError((Object error, StackTrace stackTrace) {
    logError('A sync asked for could not run',
        source: error, stackTrace: stackTrace);
  }));
  return true;
}

/// The sync's details over the screen ([SyncResourcesView.details]): the
/// run on, or the last, each resource's row; «متابعة في الخلفية» closes
/// them, the run going on, and «إيقاف» stops it.
Future<void> openSyncDetails(BuildContext context) =>
    openSyncDetailsOn(Navigator.of(context));

/// [openSyncDetails] on [navigator]: from a snack bar, whose screen may
/// have rebuilt since.
Future<void> openSyncDetailsOn(NavigatorState navigator) =>
    navigator.push(MaterialPageRoute<void>(
      builder: (_) => const SyncResourcesView(details: true),
    ));
