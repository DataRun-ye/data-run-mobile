import 'dart:async';
import 'dart:io' show Platform;

import 'package:datarunmobile/core/logging/new_app_logging.dart';
import 'package:datarunmobile/generated/l10n.dart';
import 'package:flutter/material.dart';
import 'package:in_app_update/in_app_update.dart';

/// What the app does with Google Play's answer about updates.
enum AppUpdateAction { none, offer, require, install }

/// Releases rolled out with this in-app update priority or higher must be
/// installed before the app can be used. Priority (0-5) can only be set through
/// the Google Play Developer API when the release is rolled out; releases
/// published from the Play Console have priority 0.
const int requiredUpdatePriority = 4;

AppUpdateAction decideAppUpdate({
  required UpdateAvailability availability,
  required InstallStatus installStatus,
  required int priority,
  required bool immediateAllowed,
  required bool flexibleAllowed,
}) {
  if (installStatus == InstallStatus.downloaded) {
    return AppUpdateAction.install;
  }
  if (availability == UpdateAvailability.developerTriggeredUpdateInProgress) {
    return AppUpdateAction.require;
  }
  if (availability != UpdateAvailability.updateAvailable) {
    return AppUpdateAction.none;
  }
  if (priority >= requiredUpdatePriority && immediateAllowed) {
    return AppUpdateAction.require;
  }
  return flexibleAllowed ? AppUpdateAction.offer : AppUpdateAction.none;
}

/// Whether work stops after Google Play has answered a required update: only
/// when the person declined it. Play's own failure leaves the app usable, as
/// does any call that never reached Play.
bool requiredUpdateBlocksWork(AppUpdateResult result) =>
    result == AppUpdateResult.userDeniedUpdate;

/// Asks Google Play once per app start whether a newer version exists, then
/// offers it, requires it, or asks to restart into a downloaded one; see
/// [decideAppUpdate]. Installs that did not come from Google Play, and phones
/// without a connection, skip the check silently.
///
/// The app asks as it starts ([startOnce], from the splash), before a
/// session opens: a fault in opening one (an upgrade of the phone's data
/// that fails on every start leaves the person on the login screen) never
/// keeps a required update away. Play's answer is the run's, shown by every
/// screen this widget wraps: the login and the home.
///
/// The restart offer is a bar on the screen this widget wraps (the login,
/// the home), not a snack bar over whatever screen is open: restarting drops
/// anything not yet saved, so it is offered only where no form is open.
///
/// A required update the person declines on Play's screen replaces that
/// screen with [RequiredUpdateNotice], whose button asks Play again, until
/// the update is installed or Play cannot be reached; see
/// [requiredUpdateBlocksWork]. Forms are reached only through the home screen,
/// so no work starts meanwhile. Records already saved stay on the phone.
class AppUpdateCheck extends StatefulWidget {
  const AppUpdateCheck({super.key, required this.child});

  final Widget child;

  static bool _checkedThisRun = false;

  /// Whether the app runs on Android, where Google Play is asked. Tests
  /// set it, to ask a stand-in Play on the host.
  @visibleForTesting
  static bool Function() onAndroid = platformIsAndroid;

  @visibleForTesting
  static bool platformIsAndroid() => Platform.isAndroid;

  /// The person declined a required update in this run. Kept for the run,
  /// not by one screen, so that a screen built again (the home after the
  /// login, or after logging out and in) stays stopped while Play is asked
  /// only once per start.
  static bool _requiredUpdateDeclined = false;

  /// Google Play has downloaded an update in this run: the restart is
  /// offered on whichever wrapped screen shows, however long ago the
  /// download began.
  static bool _updateReady = false;

  static StreamSubscription<InstallStatus>? _installStates;

  /// Google Play's update check did not answer within [playAnswerTimeout]
  /// the last time it was asked; the notice says so.
  static bool _playDidNotAnswer = false;

  /// How long the app waits for Google Play's answer to its check. Play
  /// Core answers only from its task's listeners, and a disabled, outdated
  /// or stuck Play Store is reported never to: the notice's «تحديث» then
  /// stayed off for the rest of the run, the login or the home stopped.
  static const playAnswerTimeout = Duration(seconds: 15);

  /// Tells the wrapped screens that this run's answer changed.
  static final ValueNotifier<int> _answered = ValueNotifier(0);

  /// Asks Google Play, once per app start and on Android only. The splash
  /// calls it before a session opens; a wrapped screen calls it too, for
  /// a start that did not.
  static void startOnce() {
    if (_checkedThisRun || !onAndroid()) return;
    _checkedThisRun = true;
    unawaited(_check());
  }

  /// Asks Google Play and acts on its answer.
  static Future<void> _check() async {
    try {
      _playDidNotAnswer = false;
      final info =
          await InAppUpdate.checkForUpdate().timeout(playAnswerTimeout);
      final action = decideAppUpdate(
        availability: info.updateAvailability,
        installStatus: info.installStatus,
        priority: info.updatePriority,
        immediateAllowed: info.immediateUpdateAllowed,
        flexibleAllowed: info.flexibleUpdateAllowed,
      );
      if (action != AppUpdateAction.require) _stopWork(false);
      switch (action) {
        case AppUpdateAction.none:
          return;
        case AppUpdateAction.require:
          final result = await InAppUpdate.performImmediateUpdate();
          _stopWork(requiredUpdateBlocksWork(result));
        case AppUpdateAction.offer:
          _installStates ??= InAppUpdate.installUpdateListener.listen((status) {
            if (status == InstallStatus.downloaded) _offerRestart();
          });
          await InAppUpdate.startFlexibleUpdate();
        case AppUpdateAction.install:
          _offerRestart();
      }
    } on TimeoutException {
      // Play did not answer: what was stopped stays stopped (a required
      // update declined), and the notice says so and offers «تحديث» again.
      _playDidNotAnswer = true;
      _answered.value++;
      logInfo('In-app update check: Google Play did not answer within '
          '${playAnswerTimeout.inSeconds} s');
    } catch (error) {
      // Play unavailable or failing: never stop work on its account.
      _stopWork(false);
      logInfo('In-app update check skipped: $error');
    }
  }

  static void _stopWork(bool stop) {
    _requiredUpdateDeclined = stop;
    _answered.value++;
  }

  static void _offerRestart() {
    if (_updateReady) return;
    _updateReady = true;
    _answered.value++;
  }

  /// Forgets this run's check, for tests that start the app over.
  @visibleForTesting
  static void resetForTest() {
    _checkedThisRun = false;
    _requiredUpdateDeclined = false;
    _updateReady = false;
    _playDidNotAnswer = false;
    _installStates?.cancel();
    _installStates = null;
  }

  @override
  State<AppUpdateCheck> createState() => AppUpdateCheckState();
}

class AppUpdateCheckState extends State<AppUpdateCheck> {
  bool _checking = false;

  @override
  void initState() {
    super.initState();
    AppUpdateCheck._answered.addListener(_onAnswer);
    if (!AppUpdateCheck._checkedThisRun && AppUpdateCheck.onAndroid()) {
      WidgetsBinding.instance
          .addPostFrameCallback((_) => AppUpdateCheck.startOnce());
    }
  }

  void _onAnswer() {
    if (mounted) setState(() {});
  }

  /// Asks Google Play and acts on its answer, for tests.
  @visibleForTesting
  Future<void> check() => AppUpdateCheck._check();

  /// The notice's button: asks Play again.
  Future<void> _askAgain() async {
    setState(() => _checking = true);
    try {
      await AppUpdateCheck._check();
    } finally {
      if (mounted) setState(() => _checking = false);
    }
  }

  /// Shows the restart bar, as once Google Play has downloaded the update;
  /// for tests.
  @visibleForTesting
  void offerRestart() => AppUpdateCheck._offerRestart();

  Future<void> _restart() async {
    try {
      await InAppUpdate.completeFlexibleUpdate();
    } catch (error) {
      logInfo('In-app update restart failed: $error');
    }
  }

  @override
  void dispose() {
    AppUpdateCheck._answered.removeListener(_onAnswer);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (AppUpdateCheck._requiredUpdateDeclined) {
      return RequiredUpdateNotice(
        onUpdate: _checking ? null : _askAgain,
        playDidNotAnswer: AppUpdateCheck._playDidNotAnswer && !_checking,
      );
    }
    return Column(
      children: [
        Expanded(child: widget.child),
        if (AppUpdateCheck._updateReady) UpdateReadyBar(onRestart: _restart),
      ],
    );
  }
}

/// Stops work until a required update is installed: why, in the person's
/// language, and an "update" button that opens Google Play's update screen.
class RequiredUpdateNotice extends StatelessWidget {
  const RequiredUpdateNotice({
    super.key,
    required this.onUpdate,
    this.playDidNotAnswer = false,
  });

  /// Null while Play is being asked.
  final VoidCallback? onUpdate;

  /// Play did not answer the last «تحديث»: said under the text, with what
  /// to do.
  final bool playDidNotAnswer;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.system_update,
                size: 56, color: theme.colorScheme.primary),
            const SizedBox(height: 16),
            Text(
              S.of(context).updateRequired,
              textAlign: TextAlign.center,
              style: theme.textTheme.titleMedium,
            ),
            if (playDidNotAnswer) ...[
              const SizedBox(height: 16),
              Text(
                S.of(context).updatePlayNoAnswer,
                key: const ValueKey('update-play-no-answer'),
                textAlign: TextAlign.center,
                style: theme.textTheme.bodyMedium
                    ?.copyWith(color: theme.colorScheme.error),
              ),
            ],
            const SizedBox(height: 24),
            FilledButton.icon(
              onPressed: onUpdate,
              icon: const Icon(Icons.system_update),
              label: Text(S.of(context).updateNow),
            ),
          ],
        ),
      ),
    );
  }
}

/// "Update ready - RESTART", at the bottom of the home screen.
class UpdateReadyBar extends StatelessWidget {
  const UpdateReadyBar({super.key, required this.onRestart});

  final VoidCallback onRestart;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Material(
      color: colors.inverseSurface,
      child: Padding(
        padding: const EdgeInsetsDirectional.fromSTEB(16, 4, 8, 4),
        child: Row(
          children: [
            Expanded(
              child: Text(
                S.of(context).updateReadyToInstall,
                style: TextStyle(color: colors.onInverseSurface),
              ),
            ),
            TextButton(
              onPressed: onRestart,
              child: Text(
                S.of(context).restartToUpdate,
                style: TextStyle(color: colors.inversePrimary),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
