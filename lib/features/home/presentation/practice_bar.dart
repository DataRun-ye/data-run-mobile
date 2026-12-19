import 'dart:async';

import 'package:datarunmobile/app/di/injection.dart';
import 'package:datarunmobile/core/auth/auth_manager.dart';
import 'package:datarunmobile/core/logging/new_app_logging.dart';
import 'package:datarunmobile/generated/l10n.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart' show SystemUiOverlayStyle;

/// Finds the practice bar in tests.
const practiceBarKey = Key('practiceBar');

/// Shows a full-width "practice" bar above every screen while a practice
/// session is active, so nobody mistakes practice for real work, or real work
/// for practice. It also ends a practice session whose day is over
/// ([AuthManager.endPracticeIfDayIsOver]) when the app returns to the
/// foreground and, while the app stays open, at midnight.
///
/// The app draws edge to edge, so the bar sits below the system status bar
/// and the screens below the bar: it never covers the clock or the system
/// icons. The status bar keeps the app bar's colour and icon style.
class PracticeBar extends StatefulWidget {
  const PracticeBar(
      {super.key, required this.child, this.clock = DateTime.now});

  final Widget child;

  /// The phone's time; tests replace it.
  final DateTime Function() clock;

  @override
  State<PracticeBar> createState() => _PracticeBarState();
}

class _PracticeBarState extends State<PracticeBar> {
  late final AppLifecycleListener _lifecycle;
  AuthManager? _authManager;

  /// Fires just after the next midnight while a practice session is open.
  Timer? _dayEnd;

  @override
  void initState() {
    super.initState();
    _lifecycle = AppLifecycleListener(onResume: _endPracticeIfDayIsOver);
    if (appLocator.isRegistered<AuthManager>()) {
      _authManager = appLocator<AuthManager>()..addListener(_scheduleDayEnd);
      _scheduleDayEnd();
    }
  }

  /// Times the check for the next midnight (phone time) while a practice
  /// session is open. Timers do not run while the phone sleeps the app, so a
  /// return to the foreground checks and times it again.
  void _scheduleDayEnd() {
    _dayEnd?.cancel();
    _dayEnd = null;
    if (_authManager?.activeUserSession?.practice != true) return;
    final now = widget.clock();
    final nextMidnight = DateTime(now.year, now.month, now.day + 1);
    _dayEnd = Timer(
      nextMidnight.difference(now) + const Duration(seconds: 1),
      _endPracticeIfDayIsOver,
    );
  }

  void _endPracticeIfDayIsOver() {
    final authManager = _authManager;
    if (authManager == null) return;
    unawaited(authManager
        .endPracticeIfDayIsOver(widget.clock())
        .catchError((Object error, StackTrace stackTrace) {
      logError(
        'Failed to end a practice session whose day is over',
        source: error,
        stackTrace: stackTrace,
      );
    }).whenComplete(() {
      // A session that goes on (the phone's clock moved back) is timed for
      // its own midnight; one that ended has no timer.
      if (mounted) _scheduleDayEnd();
    }));
  }

  @override
  void dispose() {
    _dayEnd?.cancel();
    _authManager?.removeListener(_scheduleDayEnd);
    _lifecycle.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final child = widget.child;
    final authManager = _authManager;
    if (authManager == null) return child;
    return ListenableBuilder(
      listenable: authManager,
      builder: (context, _) {
        final practice = authManager.activeUserSession?.practice == true;
        // One structure either way, so the navigator below keeps its place
        // (and its pages) when the bar appears or goes.
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (practice) const _PracticeStrip(),
            Expanded(
              key: const ValueKey('practiceBarScreens'),
              child: MediaQuery.removePadding(
                context: context,
                removeTop: practice,
                child: child,
              ),
            ),
          ],
        );
      },
    );
  }
}

/// The status bar's own space, in the app bar's colour, then the bar.
class _PracticeStrip extends StatelessWidget {
  const _PracticeStrip();

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final statusBarColor =
        theme.appBarTheme.backgroundColor ?? theme.colorScheme.primary;
    final overlayStyle = theme.appBarTheme.systemOverlayStyle ??
        (ThemeData.estimateBrightnessForColor(statusBarColor) == Brightness.dark
            ? SystemUiOverlayStyle.light
            : SystemUiOverlayStyle.dark);
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: overlayStyle,
      child: ColoredBox(
        color: statusBarColor,
        child: Padding(
          padding: EdgeInsets.only(top: MediaQuery.paddingOf(context).top),
          child: Material(
            key: practiceBarKey,
            color: Colors.deepOrange.shade700,
            child: SafeArea(
              top: false,
              bottom: false,
              minimum: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Icon(Icons.school, color: Colors.white, size: 22),
                  const SizedBox(width: 8),
                  Flexible(
                    child: Text(
                      S.of(context).practiceBar,
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
