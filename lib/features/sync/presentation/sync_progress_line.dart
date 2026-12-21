import 'package:datarunmobile/generated/l10n.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

/// A thin line under a bar while the session's sync runs ([running]), in
/// the bar's own foreground colour; an empty strip of the same height
/// otherwise, so the bar never moves when a run starts or ends.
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
          ? LinearProgressIndicator(
              key: const ValueKey('sync-progress-line'),
              minHeight: height,
              color: foreground,
              backgroundColor: foreground.withValues(alpha: 0.24),
              semanticsLabel: S.of(context).syncRunning,
            )
          : const SizedBox(height: height),
    );
  }
}
