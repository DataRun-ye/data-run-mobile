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
/// for practice. When the app returns to the foreground, it also ends a
/// practice session whose day is over ([AuthManager.endPracticeIfDayIsOver]).
///
/// The app draws edge to edge, so the bar sits below the system status bar
/// and the screens below the bar: it never covers the clock or the system
/// icons. The status bar keeps the app bar's colour and icon style.
class PracticeBar extends StatefulWidget {
  const PracticeBar({super.key, required this.child});

  final Widget child;

  @override
  State<PracticeBar> createState() => _PracticeBarState();
}

class _PracticeBarState extends State<PracticeBar> {
  late final AppLifecycleListener _lifecycle;

  @override
  void initState() {
    super.initState();
    _lifecycle = AppLifecycleListener(onResume: _endPracticeIfDayIsOver);
  }

  void _endPracticeIfDayIsOver() {
    if (!appLocator.isRegistered<AuthManager>()) return;
    unawaited(appLocator<AuthManager>()
        .endPracticeIfDayIsOver()
        .catchError((Object error, StackTrace stackTrace) {
      logError(
        'Failed to end a practice session whose day is over',
        source: error,
        stackTrace: stackTrace,
      );
    }));
  }

  @override
  void dispose() {
    _lifecycle.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final child = widget.child;
    if (!appLocator.isRegistered<AuthManager>()) return child;
    final authManager = appLocator<AuthManager>();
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
        (ThemeData.estimateBrightnessForColor(statusBarColor) ==
                Brightness.dark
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
