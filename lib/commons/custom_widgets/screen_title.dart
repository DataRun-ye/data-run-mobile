import 'package:flutter/material.dart';

/// A screen's or a table's title, with what it is about under it: the
/// [title] (a form's name) and its [subtitle] (the context: the place, the
/// day, the filter). Each takes one line, cut at its end with «…»; a
/// long-press, or a hover on a desktop, shows them whole ([tooltip]).
///
/// In an app bar, with a subtitle, the title takes the smaller title style
/// and both lines fit the bar: the bar draws a title at most 1.34 times as
/// large, and two lines at a large text size are drawn as large as the
/// bar's height lets them. Elsewhere the title keeps the text's own style.
/// The subtitle is smaller, in the bar's own colour on a bar, else in the
/// muted one for secondary text.
class ScreenTitle extends StatelessWidget {
  const ScreenTitle({
    super.key,
    required this.title,
    this.subtitle,
    this.tooltip,
  });

  final String title;

  /// What the title is about; none, the title alone.
  final String? subtitle;

  /// What a long-press shows: the title and the subtitle, unless given.
  final String? tooltip;

  /// The whole text a long-press shows.
  String get whole =>
      tooltip ??
      [
        title,
        if (subtitle case final subtitle? when subtitle.isNotEmpty) subtitle
      ].join('\n');

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final base = DefaultTextStyle.of(context).style;
    final subtitle = this.subtitle;
    final hasSubtitle = subtitle != null && subtitle.isNotEmpty;
    final inBar = context.findAncestorWidgetOfExactType<AppBar>() != null;
    final align = inBar && (AppBarTheme.of(context).centerTitle ?? false)
        ? TextAlign.center
        : TextAlign.start;
    final titleStyle = inBar && hasSubtitle
        ? theme.textTheme.titleMedium?.copyWith(color: base.color)
        : null;
    final Widget text;
    if (!hasSubtitle) {
      text = Text(title,
          key: const ValueKey('screen-title'),
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          textAlign: align);
    } else {
      final subtitleStyle = inBar
          ? theme.textTheme.bodySmall?.copyWith(color: base.color)
          : theme.textTheme.bodyMedium
              ?.copyWith(color: theme.colorScheme.onSurfaceVariant);
      final lines = Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: align == TextAlign.center
            ? CrossAxisAlignment.center
            : CrossAxisAlignment.start,
        children: [
          Text(title,
              key: const ValueKey('screen-title'),
              style: titleStyle,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              textAlign: align),
          Text(subtitle,
              key: const ValueKey('screen-subtitle'),
              style: subtitleStyle,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              textAlign: align),
        ],
      );
      text = inBar
          ? MediaQuery.withClampedTextScaling(
              maxScaleFactor: _fittingScale(context, titleStyle, subtitleStyle),
              child: lines)
          : lines;
    }
    return Tooltip(message: whole, child: text);
  }

  /// The largest text scale, up to the person's, at which a line of
  /// [title] over a line of [subtitle] fits the bar's height, as laid out
  /// (a line's height is rounded, so it does not grow in proportion).
  static double _fittingScale(
      BuildContext context, TextStyle? title, TextStyle? subtitle) {
    final height = AppBarTheme.of(context).toolbarHeight ?? kToolbarHeight;
    final base = DefaultTextStyle.of(context).style;
    double lines(double scale) {
      var total = 0.0;
      for (final style in [title, subtitle]) {
        final painter = TextPainter(
          text: TextSpan(text: 'Agعـ', style: base.merge(style)),
          textDirection: Directionality.of(context),
          locale: Localizations.maybeLocaleOf(context),
          textScaler: TextScaler.linear(scale),
          maxLines: 1,
        )..layout();
        total += painter.height;
        painter.dispose();
      }
      return total;
    }

    var scale = MediaQuery.textScalerOf(context).scale(1);
    for (var step = 0; step < 6; step++) {
      final needed = lines(scale);
      if (needed <= height) break;
      scale *= (height - 0.5) / needed;
    }
    return scale;
  }
}
