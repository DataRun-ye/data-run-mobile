import 'dart:math' as math;

import 'package:datarunmobile/commons/custom_widgets/place_label.dart';
import 'package:datarunmobile/core/util/place_label.dart';
import 'package:flutter/material.dart';

/// A screen's or a table's title, with what it is about under it: the
/// [title] (a form's name) and its [subtitle] (the context: the place, the
/// day, the filter). Each takes one line, cut at its end with «…»; a
/// long-press, or a hover on a desktop, shows them whole ([tooltip]).
///
/// In an app bar, with a subtitle, the title takes the smaller title style
/// and both lines fit the bar: the bar draws a title at most 1.34 times as
/// large, and two lines are drawn as large as that and the bar's height
/// let them. A bar as tall as [barHeight] holds both at the bar's own
/// clamp, so the context grows with the text as the rest of the screen
/// does. Elsewhere the title keeps the text's own style. The subtitle is
/// smaller, in the bar's own colour on a bar, else in the muted one for
/// secondary text; a place it starts with ([subtitlePlace]) shows as a
/// place shows: its name, then its code, smaller and muted.
class ScreenTitle extends StatelessWidget {
  const ScreenTitle({
    super.key,
    required this.title,
    this.subtitle,
    this.subtitlePlace,
    this.tooltip,
  });

  final String title;

  /// What the title is about; none, the title alone.
  final String? subtitle;

  /// The place [subtitle] starts with, written as `placeShownOf` writes it:
  /// drawn as [PlaceLabel] draws a place ([placeSpans]).
  final ({String name, String? code})? subtitlePlace;

  /// What a long-press shows: the title and the subtitle, unless given.
  final String? tooltip;

  /// The whole text a long-press shows.
  String get whole =>
      tooltip ??
      [
        title,
        if (subtitle case final subtitle? when subtitle.isNotEmpty) subtitle
      ].join('\n');

  /// The most an app bar scales its title (Flutter's AppBar,
  /// `_kMaxTitleTextScaleFactor`).
  static const _barTextScale = 1.34;

  /// Room above and below the two lines in a bar that grows for them.
  static const _barPadding = 4.0;

  /// The height of an app bar whose title is a [ScreenTitle] with a
  /// subtitle: the theme's bar, or taller when the two lines need it at
  /// the person's text size, up to the bar's own clamp (1.34).
  static double barHeight(BuildContext context) {
    final theme = Theme.of(context);
    final bar = theme.appBarTheme.toolbarHeight ?? kToolbarHeight;
    final scale =
        math.min(MediaQuery.textScalerOf(context).scale(1), _barTextScale);
    final base = theme.appBarTheme.titleTextStyle ??
        theme.textTheme.titleLarge ??
        const TextStyle();
    final needed = _linesHeight(context, base, theme.textTheme.titleMedium,
        theme.textTheme.bodySmall, scale);
    return math.max(bar, (needed + 2 * _barPadding).ceilToDouble());
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final base = DefaultTextStyle.of(context).style;
    final subtitle = this.subtitle;
    final hasSubtitle = subtitle != null && subtitle.isNotEmpty;
    final appBar = context.findAncestorWidgetOfExactType<AppBar>();
    final inBar = appBar != null;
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
          Text.rich(
              _subtitleSpan(context, subtitle, base.merge(subtitleStyle),
                  background: inBar
                      ? appBar.backgroundColor ??
                          AppBarTheme.of(context).backgroundColor ??
                          theme.colorScheme.surface
                      : null),
              key: const ValueKey('screen-subtitle'),
              style: subtitleStyle,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              textAlign: align),
        ],
      );
      text = inBar
          ? MediaQuery.withClampedTextScaling(
              maxScaleFactor: _fittingScale(context, titleStyle, subtitleStyle,
                  height: appBar.toolbarHeight ??
                      AppBarTheme.of(context).toolbarHeight ??
                      kToolbarHeight),
              child: lines)
          : lines;
    }
    return Tooltip(message: whole, child: text);
  }

  /// [subtitle] as drawn: the place it starts with as a place shows, the
  /// rest as written; all of it as written when it starts with none.
  TextSpan _subtitleSpan(BuildContext context, String subtitle, TextStyle style,
      {Color? background}) {
    final place = subtitlePlace;
    if (place == null) return TextSpan(text: subtitle);
    final shown = placeShownOf(name: place.name, code: place.code);
    if (!subtitle.startsWith(shown)) return TextSpan(text: subtitle);
    return TextSpan(children: [
      ...placeSpans(
          name: place.name,
          code: place.code,
          codeStyle: placeCodeStyle(style,
              scheme: Theme.of(context).colorScheme, background: background)),
      TextSpan(text: subtitle.substring(shown.length)),
    ]);
  }

  /// The height of a line of [title] over a line of [subtitle], each over
  /// [base], at [scale], as laid out (a line's height is rounded, so it
  /// does not grow in proportion).
  static double _linesHeight(BuildContext context, TextStyle base,
      TextStyle? title, TextStyle? subtitle, double scale) {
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

  /// The largest text scale, up to the person's, at which a line of
  /// [title] over a line of [subtitle] fits the bar's [height].
  static double _fittingScale(
      BuildContext context, TextStyle? title, TextStyle? subtitle,
      {required double height}) {
    final base = DefaultTextStyle.of(context).style;
    var scale = MediaQuery.textScalerOf(context).scale(1);
    for (var step = 0; step < 6; step++) {
      final needed = _linesHeight(context, base, title, subtitle, scale);
      if (needed <= height) break;
      scale *= (height - 0.5) / needed;
    }
    return scale;
  }
}
