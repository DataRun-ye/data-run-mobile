import 'dart:async';

import 'package:datarunmobile/app/di/injection.dart';
import 'package:datarunmobile/core/auth/auth_manager.dart';
import 'package:datarunmobile/core/http/server_clock.dart';
import 'package:datarunmobile/core/logging/new_app_logging.dart';
import 'package:datarunmobile/core/settings/app_settings.dart';
import 'package:datarunmobile/core/sync/sync_scheduler.dart';
import 'package:datarunmobile/core/sync_manager/sync_manager.dart';
import 'package:flutter/widgets.dart';

/// When the app returns from the background, while a session is open:
/// starts the session's sync behind the screens when one is due
/// ([SyncScheduler.startIfDue]), whatever screen shows; with none started
/// and the phone's clock wrong (the home's `PhoneClockWarning`), asks the
/// server again for its settings alone, the first request of every run,
/// whose answer records the server's time: a clock the person corrected
/// meanwhile clears the warning. A run started asks it itself: one
/// request, not two. The app's start does the same (`StartupCoordinator`).
///
/// A return is one from the background (the app hidden, then shown): the
/// notification shade, a permission prompt, the share sheet or Play's
/// update dialog take the focus and give it back, and Android reports that
/// as a return too; they start nothing and ask nothing.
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

  /// The app was hidden since its last return.
  bool _wasHidden = false;

  @override
  void initState() {
    super.initState();
    _lifecycle = AppLifecycleListener(
      onHide: () => _wasHidden = true,
      onResume: _returned,
    );
  }

  void _returned() {
    if (!_wasHidden) return;
    _wasHidden = false;
    if (!appLocator.isRegistered<AuthManager>() ||
        !appLocator<AuthManager>().isAuthenticated() ||
        !appLocator.isRegistered<SyncManager>()) {
      return;
    }
    unawaited(_syncOrAskTheTime());
  }

  Future<void> _syncOrAskTheTime() async {
    final bool started;
    try {
      started = await appLocator<SyncScheduler>()
          .startIfDue(appLocator<SyncManager>());
    } catch (error, stackTrace) {
      logError('Could not start a sync as the app returned',
          source: error, stackTrace: stackTrace);
      return;
    }
    if (started || !ServerClock.instance.isWrong) return;
    try {
      await appLocator<AppSettingsReader>().refresh();
    } catch (error) {
      logInfo('The server was not asked its time again', source: error);
    }
  }

  @override
  void dispose() {
    _lifecycle.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => widget.child;
}
