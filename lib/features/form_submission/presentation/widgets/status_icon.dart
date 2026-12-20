import 'package:datarunmobile/database/shared/submission_status.dart';
import 'package:datarunmobile/generated/l10n.dart';
import 'package:flutter/material.dart';

/// A record state's name in the person's language.
String syncStateLabel(InstanceSyncStatus state) => switch (state) {
      InstanceSyncStatus.draft => S.current.draft,
      InstanceSyncStatus.finalized => S.current.finalized,
      InstanceSyncStatus.uploading => S.current.uploading,
      InstanceSyncStatus.syncFailed => S.current.syncFailed,
      InstanceSyncStatus.refused => S.current.refused,
      InstanceSyncStatus.synced => S.current.sent,
    };

/// A record state's icon and color; its name on long-press or hover.
class StatusIcon extends StatefulWidget {
  const StatusIcon({
    super.key,
    required this.syncState,
    this.size = 20,
    this.showTooltip = true,
  });

  final InstanceSyncStatus? syncState;
  final double size;

  /// False when a wider tooltip around the icon names the state.
  final bool showTooltip;

  @override
  State<StatusIcon> createState() => _StatusIconState();
}

class _StatusIconState extends State<StatusIcon>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 900),
    );
    _maybeStartOrStop();
  }

  @override
  void didUpdateWidget(covariant StatusIcon oldWidget) {
    super.didUpdateWidget(oldWidget);
    _maybeStartOrStop();
  }

  void _maybeStartOrStop() {
    final parsed = widget.syncState;

    if (parsed == InstanceSyncStatus.uploading) {
      if (!_controller.isAnimating) {
        _controller.repeat();
      }
    } else {
      if (_controller.isAnimating) {
        _controller.stop();
        _controller.reset();
      }
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final parsed = widget.syncState;
    final size = widget.size;

    final icon = switch (parsed) {
      InstanceSyncStatus.synced =>
        Icon(Icons.cloud_done, color: Colors.green, size: size),
      InstanceSyncStatus.finalized =>
        Icon(Icons.cloud_upload, color: Colors.grey, size: size),
      InstanceSyncStatus.draft =>
        Icon(Icons.edit_note, color: Colors.grey[500], size: size),
      InstanceSyncStatus.syncFailed =>
        Icon(Icons.error, color: Colors.red, size: size),
      InstanceSyncStatus.refused =>
        Icon(Icons.block, color: Colors.red, size: size),
      InstanceSyncStatus.uploading => RotationTransition(
          turns: _controller,
          child: Icon(Icons.sync, color: cs.primaryContainer, size: size),
        ),
      null => const SizedBox.shrink(),
    };
    if (parsed == null || !widget.showTooltip) return icon;
    return Tooltip(message: syncStateLabel(parsed), child: icon);
  }
}
