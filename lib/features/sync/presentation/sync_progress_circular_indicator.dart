import 'package:datarunmobile/core/sync_manager/sync_progress_global_state.dart';
import 'package:datarunmobile/features/common_ui_element/common/app_colors.dart';
import 'package:datarunmobile/generated/l10n.dart';
import 'package:flutter/material.dart';
import 'package:percent_indicator/circular_percent_indicator.dart';

class SyncProgressCircularIndicator extends StatelessWidget {
  const SyncProgressCircularIndicator({
    super.key,
    required this.syncProgressInfo,
    this.color,
    this.progressColor,
    this.failureColor,
    this.stopped = false,
  });

  final SyncProgressGlobalState? syncProgressInfo;

  /// The words in the middle, on what the indicator is drawn on: the
  /// scheme's onPrimary by default.
  final Color? color;

  /// The arc: the scheme's inversePrimary by default.
  final Color? progressColor;

  /// The failure's glyph, legible on what the indicator is drawn on: the
  /// scheme's error by default.
  final Color? failureColor;

  /// The person stopped the run: a pause in the words' colour, never the
  /// failure's glyph.
  final bool stopped;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return CircularPercentIndicator(
      radius: 40.0,
      lineWidth: 9.0,
      animation: true,
      animateFromLastPercent: true,
      circularStrokeCap: CircularStrokeCap.round,
      backgroundColor: Colors.transparent,
      progressColor: progressColor ?? cs.inversePrimary,
      // Summed progress can land a hair above 100 (1.0000000000000002), and
      // the indicator throws outside 0..1.
      percent: ((syncProgressInfo?.overallPercentage ?? 0) / 100)
          .clamp(0.0, 1.0)
          .toDouble(),
      center: (syncProgressInfo?.completed ?? false) && stopped
          ? Icon(Icons.pause_circle_outline,
              color: color ?? cs.onPrimary, size: 40)
          : (syncProgressInfo?.completed ?? false)
              ? Icon(
                  syncProgressInfo?.overallState.isSuccess == true
                      ? Icons.check
                      : Icons.error_outline,
                  color: syncProgressInfo?.overallState.isSuccess == true
                      ? DColors.Orange600
                      : failureColor ?? cs.error,
                  size: 40,
                )
              : Text(
                  syncProgressInfo?.overallState.isSuccess == false
                      ? '${syncProgressInfo?.completedResources}/${syncProgressInfo?.totalResources}'
                      : S.of(context).configurationReady,
                  style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                      fontSize: 13.0,
                      fontWeight: FontWeight.bold,
                      color: color ?? cs.onPrimary),
                ),
    );
  }
}
