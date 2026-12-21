import 'package:datarunmobile/core/util/contrast.dart';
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

/// A record state's icon color. On [background], when given, the same hue
/// darkened or lightened as little as needed to stay legible on it: 4.5:1,
/// aimed at 4.6:1 so the screen's 8-bit rounding of both colors keeps it.
Color statusIconColor(InstanceSyncStatus state, ColorScheme cs,
    {Color? background}) {
  final color = switch (state) {
    InstanceSyncStatus.synced => Colors.green,
    InstanceSyncStatus.finalized => Colors.grey,
    InstanceSyncStatus.draft => Colors.grey.shade500,
    InstanceSyncStatus.syncFailed => Colors.red,
    InstanceSyncStatus.refused => Colors.red,
    InstanceSyncStatus.uploading => cs.primaryContainer,
  };
  return background == null ? color : legibleOn(color, background, ratio: 4.6);
}

/// A record state's icon and color; its name on long-press or hover.
class StatusIcon extends StatefulWidget {
  const StatusIcon({
    super.key,
    required this.syncState,
    this.size = 20,
    this.showTooltip = true,
    this.background,
    this.spins = true,
  });

  final InstanceSyncStatus? syncState;
  final double size;

  /// False when a wider tooltip around the icon names the state.
  final bool showTooltip;

  /// The opaque color the icon is drawn on, when its own color must stay
  /// legible there ([statusIconColor]).
  final Color? background;

  /// False where the icon names a state rather than shows a record's, as
  /// in a list of states to choose: the sending icon then stands still.
  final bool spins;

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

    if (parsed == InstanceSyncStatus.uploading && widget.spins) {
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

    if (parsed == null) return const SizedBox.shrink();
    final color = statusIconColor(parsed, cs, background: widget.background);

    final icon = switch (parsed) {
      InstanceSyncStatus.synced =>
        Icon(Icons.cloud_done, color: color, size: size),
      InstanceSyncStatus.finalized =>
        Icon(Icons.cloud_upload, color: color, size: size),
      InstanceSyncStatus.draft =>
        Icon(Icons.edit_note, color: color, size: size),
      InstanceSyncStatus.syncFailed =>
        Icon(Icons.error, color: color, size: size),
      InstanceSyncStatus.refused => Icon(Icons.block, color: color, size: size),
      InstanceSyncStatus.uploading => RotationTransition(
          turns: _controller,
          child: Icon(Icons.sync, color: color, size: size),
        ),
    };
    if (!widget.showTooltip) return icon;
    return Tooltip(message: syncStateLabel(parsed), child: icon);
  }
}
