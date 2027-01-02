import 'package:datarunmobile/generated/l10n.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

/// A thin line under a bar while the session's sync runs ([running]), in
/// the bar's own foreground colour; an empty strip of the same height
/// otherwise, so the bar never moves when a run starts or ends. It only
/// shows: 4 dp is no target. The run's details open from the bar's
/// [SyncRunningAction].
class SyncProgressLine extends StatelessWidget implements PreferredSizeWidget {
  const SyncProgressLine({super.key, required this.running});

  final ValueListenable<bool> running;

  static const height = 4.0;

  @override
  Size get preferredSize => const Size.fromHeight(height);

  @override
  Widget build(BuildContext context) {
    final foreground = AppBarTheme.of(context).foregroundColor ??
        Theme.of(context).colorScheme.onPrimary;
    return ValueListenableBuilder<bool>(
      valueListenable: running,
      builder: (context, on, _) => on
          ? ExcludeSemantics(
              child: LinearProgressIndicator(
                key: const ValueKey('sync-progress-line'),
                minHeight: height,
                color: foreground,
                backgroundColor: foreground.withValues(alpha: 0.24),
              ),
            )
          : const SizedBox(height: height),
    );
  }
}

/// A bar's action while the session's sync runs ([running]): a small
/// progress ring, named «جارٍ المزامنة…» by its tooltip and to a screen
/// reader, that opens the run's details ([onPressed]); nothing otherwise.
class SyncRunningAction extends StatelessWidget {
  const SyncRunningAction(
      {super.key, required this.running, required this.onPressed});

  final ValueListenable<bool> running;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final foreground = AppBarTheme.of(context).foregroundColor ??
        Theme.of(context).colorScheme.onPrimary;
    return ValueListenableBuilder<bool>(
      valueListenable: running,
      builder: (context, on, _) => on
          ? IconButton(
              key: const ValueKey('sync-running-action'),
              tooltip: S.of(context).syncRunning,
              onPressed: onPressed,
              icon: SizedBox.square(
                dimension: 20,
                child: CircularProgressIndicator(
                    strokeWidth: 2.5, color: foreground),
              ),
            )
          : const SizedBox.shrink(),
    );
  }
}
