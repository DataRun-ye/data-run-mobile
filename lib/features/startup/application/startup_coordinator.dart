import 'dart:async';

import 'package:datarunmobile/app/stacked/app.router.dart';
import 'package:datarunmobile/commons/errors_management/d_exception_reporter.dart';
import 'package:datarunmobile/core/auth/auth_manager.dart';
import 'package:datarunmobile/core/logging/new_app_logging.dart';
import 'package:datarunmobile/core/sync/sync_scheduler.dart';
import 'package:datarunmobile/core/sync_manager/sync_manager.dart';
import 'package:datarunmobile/core/telemetry/app_telemetry.dart';
import 'package:datarunmobile/core/update/app_update_check.dart';
import 'package:stacked_services/stacked_services.dart';

/// Where the app opens. Signed in, the session's first sync blocks, on the
/// sync screen, until it completes (online; offline the home); a sync due
/// later runs behind the home, which shows at once
/// ([SyncScheduler.startIfDue]), unless the server's `backgroundSync` is
/// off, when it blocks too.
///
/// Google Play is asked for an update first, before the session opens
/// ([AppUpdateCheck.startOnce]): a fault in opening it, repeated on every
/// start, could otherwise keep the person on the login screen with no way
/// to the fix. The start never waits on Play: the check is fired, not
/// awaited, and one that throws is logged.
class StartupCoordinator {
  StartupCoordinator({
    required AuthManager authManager,
    required SyncScheduler syncScheduler,
    required NavigationService navigationService,
    required SyncManager Function() sessionSync,
    void Function() checkForUpdate = AppUpdateCheck.startOnce,
  })  : _authManager = authManager,
        _syncScheduler = syncScheduler,
        _navigationService = navigationService,
        _sessionSync = sessionSync,
        _checkForUpdate = checkForUpdate;

  final AuthManager _authManager;
  final SyncScheduler _syncScheduler;
  final NavigationService _navigationService;

  /// The signed-in session's sync, read once a session is open.
  final SyncManager Function() _sessionSync;

  final void Function() _checkForUpdate;

  Future<void> run() async {
    // In a try of its own: a check that fails is logged, and the start goes
    // on to the login or the home (in the session's try, a throw would send
    // a signed-in person to the login).
    try {
      _checkForUpdate();
    } catch (error, stackTrace) {
      logError('The update check could not start',
          source: error, stackTrace: stackTrace);
    }
    try {
      await _authManager.initialize();
      await AppTelemetry.captureDevelopmentStartupCheck();
      if (!_authManager.isAuthenticated()) {
        _navigationService.replaceWithLoginView();
      } else if (!_syncScheduler.firstSyncDone ||
          !_syncScheduler.runsBehindScreens) {
        // The first sync blocks; with the server's backgroundSync off, a
        // due one does too, as before 6.1.3.
        if (await _syncScheduler.shouldSync()) {
          _navigationService.replaceWithSyncResourcesView();
        } else {
          _navigationService.replaceWithHomeWrapperPage();
        }
      } else {
        _navigationService.replaceWithHomeWrapperPage();
        unawaited(_syncScheduler
            .startIfDue(_sessionSync())
            .catchError((Object error, StackTrace stackTrace) {
          logError('Could not start a sync behind the home',
              source: error, stackTrace: stackTrace);
          return false;
        }));
      }
    } catch (error) {
      _navigationService.replaceWithLoginView();
      DExceptionReporter.instance.report(error, showToUser: true);
      rethrow;
    }
  }
}
