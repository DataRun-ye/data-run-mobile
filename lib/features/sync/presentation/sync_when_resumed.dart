import 'dart:async';

import 'package:datarunmobile/app/di/injection.dart';
import 'package:datarunmobile/core/auth/auth_manager.dart';
import 'package:datarunmobile/core/logging/new_app_logging.dart';
import 'package:datarunmobile/core/sync/sync_scheduler.dart';
import 'package:datarunmobile/core/sync_manager/sync_manager.dart';
import 'package:flutter/widgets.dart';

/// Starts the session's sync behind the screens when the app returns to
/// the foreground and a sync is due ([SyncScheduler.startIfDue]), whatever
/// screen shows, while a session is open. The app's start does the same
/// (`StartupCoordinator`).
///
/// It sits above the app's navigator (`MaterialApp.builder`), as the
/// practice bar does, and shows nothing of its own.
class SyncWhenResumed extends StatefulWidget {
  const SyncWhenResumed({super.key, required this.child});

  final Widget child;

  @override
  State<SyncWhenResumed> createState() => _SyncWhenResumedState();
}

class _SyncWhenResumedState extends State<SyncWhenResumed> {
  late final AppLifecycleListener _lifecycle;

  @override
  void initState() {
    super.initState();
    _lifecycle = AppLifecycleListener(onResume: _startIfDue);
  }

  void _startIfDue() {
    if (!appLocator.isRegistered<AuthManager>() ||
        !appLocator<AuthManager>().isAuthenticated() ||
        !appLocator.isRegistered<SyncManager>()) {
      return;
    }
    unawaited(appLocator<SyncScheduler>()
        .startIfDue(appLocator<SyncManager>())
        .catchError((Object error, StackTrace stackTrace) {
      logError('Could not start a sync as the app returned',
          source: error, stackTrace: stackTrace);
      return false;
    }));
  }

  @override
  void dispose() {
    _lifecycle.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => widget.child;
}
