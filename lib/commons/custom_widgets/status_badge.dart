import 'package:datarunmobile/core/util/contrast.dart';
import 'package:datarunmobile/database/shared/submission_status.dart';
import 'package:datarunmobile/generated/l10n.dart';
import 'package:flutter/material.dart';

/// How a record state reads on every screen: one icon, one colour and one
/// word, from one table ([recordStateLook]).
typedef RecordStateLook = ({IconData icon, Color color, String word});

/// A record state's icon, colour and word in the person's language, the
/// app's one table. The colour is drawn on [background] (the scheme's
/// surface unless given) in its own hue, darkened or lightened as little as
/// needed to read 4.5:1 there ([legibleOn], aimed at 4.6:1 so the screen's
/// 8-bit rounding keeps it).
RecordStateLook recordStateLook(InstanceSyncStatus state, ColorScheme scheme,
    {Color? background}) {
  final (icon, hue) = switch (state) {
    InstanceSyncStatus.draft => (Icons.edit_note, Colors.grey),
    InstanceSyncStatus.finalized => (Icons.cloud_upload, Colors.grey),
    InstanceSyncStatus.uploading => (Icons.sync, scheme.primary),
    InstanceSyncStatus.syncFailed => (Icons.error, Colors.red),
    InstanceSyncStatus.refused => (Icons.block, Colors.red),
    InstanceSyncStatus.synced => (Icons.cloud_done, Colors.green),
  };
  return (
    icon: icon,
    color: legibleOn(hue, background ?? scheme.surface, ratio: 4.6),
    word: recordStateWord(state),
  );
}

/// A record state's word in the person's language: a share's cell, a
/// filter's chip, a tooltip.
String recordStateWord(InstanceSyncStatus state) => switch (state) {
      InstanceSyncStatus.draft => S.current.draft,
      InstanceSyncStatus.finalized => S.current.finalized,
      InstanceSyncStatus.uploading => S.current.uploading,
      InstanceSyncStatus.syncFailed => S.current.syncFailed,
      InstanceSyncStatus.refused => S.current.refused,
      InstanceSyncStatus.synced => S.current.sent,
    };

/// A record state as every screen shows it ([recordStateLook]): its icon in
/// its colour; then its [count], or its word when [showWord]. The icon
/// alone is named by a tooltip (long-press, hover) and to a screen reader.
/// A record being sent turns its icon while [spins]; a count or a word
/// names a state, and its icon stands still.
class StatusBadge extends StatefulWidget {
  const StatusBadge({
    super.key,
    required this.state,
    this.size = 20,
    this.count,
    this.showWord = false,
    this.tooltip = true,
    this.background,
    this.spins = true,
    this.textStyle,
  });

  final InstanceSyncStatus state;
  final double size;

  /// How many records are in the state, beside the icon.
  final int? count;

  /// The state's word beside the icon, where a choice is made by it (a
  /// filter).
  final bool showWord;

  /// False where something around the badge already names the state.
  final bool tooltip;

  /// The opaque colour the badge is drawn on, when not the surface.
  final Color? background;

  /// False where the badge names a state rather than shows a record's (a
  /// list of states to choose): the sending icon then stands still.
  final bool spins;

  /// The style of the count or the word.
  final TextStyle? textStyle;

  @override
  State<StatusBadge> createState() => _StatusBadgeState();
}

class _StatusBadgeState extends State<StatusBadge>
    with SingleTickerProviderStateMixin {
  late final AnimationController _turns = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 900),
  );

  @override
  void initState() {
    super.initState();
    _spinIfSending();
  }

  @override
  void didUpdateWidget(covariant StatusBadge oldWidget) {
    super.didUpdateWidget(oldWidget);
    _spinIfSending();
  }

  void _spinIfSending() {
    if (widget.state == InstanceSyncStatus.uploading &&
        widget.spins &&
        widget.count == null &&
        !widget.showWord) {
      if (!_turns.isAnimating) _turns.repeat();
    } else if (_turns.isAnimating) {
      _turns
        ..stop()
        ..reset();
    }
  }

  @override
  void dispose() {
    _turns.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final look = recordStateLook(widget.state, Theme.of(context).colorScheme,
        background: widget.background);
    Widget icon = Icon(look.icon, color: look.color, size: widget.size);
    if (_turns.isAnimating) {
      icon = RotationTransition(turns: _turns, child: icon);
    }
    final count = widget.count;
    final text = count != null
        ? Text('$count',
            style: widget.textStyle, textDirection: TextDirection.ltr)
        : widget.showWord
            ? Text(look.word, style: widget.textStyle)
            : null;
    final badge = text == null
        ? Semantics(label: look.word, child: ExcludeSemantics(child: icon))
        : Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              ExcludeSemantics(child: icon),
              SizedBox(width: widget.showWord ? 6 : 2),
              Flexible(child: text),
            ],
          );
    if (!widget.tooltip) return badge;
    return Tooltip(
      message: count == null ? look.word : '${look.word}: $count',
      child: badge,
    );
  }
}
