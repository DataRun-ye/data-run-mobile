import 'dart:math' as math;

import 'package:flutter/material.dart';

/// The lines a column's heading wraps on, at most, before it ends in an
/// ellipsis.
const tableHeadingLines = 2;

/// The room above and below a heading's lines in its row, together.
const tableHeadingPadding = 8.0;

/// The narrowest screen the tables are made for, a small phone's: on a
/// narrower one a heading has the room it has on such a phone, and the
/// table scrolls.
const tableNarrowestScreen = 320.0;

/// A table's column heading by the app's one rule for headings, which
/// every table follows ([TableHeadings] sizes their columns and their row):
/// its words on up to [tableHeadingLines] lines, broken only between
/// words; words that need more end in an ellipsis. Its column gives the
/// whole words on a long press (its tooltip), and a screen reader reads
/// them whole: the ellipsis cuts only what is drawn.
class TableHeaderLabel extends StatelessWidget {
  const TableHeaderLabel(
      {super.key, required this.label, this.centered = true});

  /// The heading's words.
  final String label;

  /// Centred in its column, each line too; else from the column's start,
  /// where the table places its content.
  final bool centered;

  @override
  Widget build(BuildContext context) {
    final text = Text(
      label,
      maxLines: tableHeadingLines,
      softWrap: true,
      overflow: TextOverflow.ellipsis,
      textAlign: centered ? TextAlign.center : null,
    );
    return centered ? Center(child: text) : text;
  }
}

/// The room a table gives its headings, measured as the table draws them:
/// in its heading style, at the person's text size, in the language shown.
///
/// The rule, after Material's data tables (the widest item of a column,
/// its name included, sets its width; a long name is either shown in full,
/// the table scrolling sideways, or shortened and shown in full on a long
/// press) and WCAG 1.4.4 (text at 200 % loses nothing) and 1.4.10 (a data
/// table may scroll sideways):
/// - a column is never narrower than its heading needs on
///   [tableHeadingLines] lines broken between words, nor than its longest
///   word ([widthOf]); up to a cap the table sets, the room one column has
///   on the screen, past which the heading ends in an ellipsis;
/// - the heading row is as tall as its tallest heading's lines as they
///   wrap in their columns, Arabic's taller line included ([rowHeight]);
/// - columns wider together than the screen scroll sideways.
class TableHeadings {
  TableHeadings._({
    required this.style,
    required this.scaler,
    required this.direction,
    required this.locale,
  });

  /// The headings' measure under [context], in [style] when given, else
  /// the table theme's heading style, as the tables draw their headings;
  /// [kept] while it measures the same way, so that what it measured holds.
  factory TableHeadings.of(BuildContext context,
      {TextStyle? style, TableHeadings? kept}) {
    final headings = TableHeadings._(
      style: style ??
          DataTableTheme.of(context).headingTextStyle ??
          Theme.of(context).textTheme.titleSmall!,
      scaler: MediaQuery.textScalerOf(context),
      direction: Directionality.of(context),
      locale: Localizations.maybeLocaleOf(context),
    );
    if (kept != null &&
        kept.style == headings.style &&
        kept.scaler == headings.scaler &&
        kept.direction == headings.direction &&
        kept.locale == headings.locale) {
      return kept;
    }
    return headings;
  }

  /// The most [widthOf] gives a heading of a column that scrolls in a
  /// table [room] wide beside [beside] dp that stay (the pinned columns,
  /// the margins and the column's own padding): the room it has on the
  /// screen, so that it shows whole when scrolled to; on a screen narrower
  /// than [tableNarrowestScreen], the room it has on that one.
  static double capIn(double room, {required double beside}) =>
      math.max(0, math.max(room, tableNarrowestScreen) - beside);

  final TextStyle style;
  final TextScaler scaler;
  final TextDirection direction;
  final Locale? locale;

  final _widths = <(String, double), double>{};
  final _heights = <(String, double), double>{};
  double? _line;

  TextPainter _painter(String text, {int? maxLines}) => TextPainter(
        text: TextSpan(text: text, style: style),
        textDirection: direction,
        textScaler: scaler,
        locale: locale,
        maxLines: maxLines,
        ellipsis: maxLines == null ? null : '\u2026',
      );

  double _oneLine(String text) {
    final painter = _painter(text)..layout();
    final width = painter.width;
    painter.dispose();
    return width;
  }

  /// The narrowest width, in whole dp, that holds [words] on
  /// [tableHeadingLines] lines broken only between words, and never
  /// narrower than its longest word. Words that need more than [cap] for
  /// that get [cap], or their longest word where it is wider: they take
  /// more lines than the rule's, and the heading ends in an ellipsis. Its
  /// padding is the table's to add.
  double widthOf(String words, {double cap = double.infinity}) =>
      _widths.putIfAbsent((words, cap), () {
        final whole = _oneLine(words);
        final painter = _painter(words)..layout();
        final longestWord = painter.minIntrinsicWidth;
        painter.dispose();
        var low = math.max(longestWord, whole / tableHeadingLines);
        var high = whole;
        // The narrowest width at which it takes no more lines than the
        // rule's, to half a dp.
        while (high - low > 0.5) {
          final width = (low + high) / 2;
          final lines = _painter(words)..layout(maxWidth: width);
          final fits = lines.computeLineMetrics().length <= tableHeadingLines;
          lines.dispose();
          if (fits) {
            high = width;
          } else {
            low = width;
          }
        }
        // Whole dp, with a dp to spare: a table's rounding of its column
        // edges (LazyTable: 1/64 dp) would else break in two a word that
        // fits by a hair.
        return (math.max(longestWord, math.min(high, cap)) + 1).ceilToDouble();
      });

  /// The height of one line of a heading, the tallest script's: an Arabic
  /// line is taller than a Latin one.
  double get lineHeight => _line ??= () {
        final painter = _painter('Agعـ')..layout();
        final height = painter.height;
        painter.dispose();
        return height;
      }();

  /// The height of [words] as its heading draws them in [width].
  double heightOf(String words, double width) =>
      _heights.putIfAbsent((words, width), () {
        final painter = _painter(words, maxLines: tableHeadingLines)
          ..layout(maxWidth: math.max(0, width));
        final height = painter.height;
        painter.dispose();
        return height;
      });

  /// The heading row's height, in whole dp: its tallest heading of
  /// [headings] (each its words and the width its column gives them) and
  /// [tableHeadingPadding]; never less than [least], the table's own.
  double rowHeight(Iterable<(String, double)> headings,
      {required double least}) {
    final tallest = headings.fold(
        0.0, (tallest, h) => math.max(tallest, heightOf(h.$1, h.$2)));
    return math.max(least, (tallest + tableHeadingPadding).ceilToDouble());
  }
}
