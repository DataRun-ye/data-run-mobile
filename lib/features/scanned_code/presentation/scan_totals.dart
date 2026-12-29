import 'package:datarunmobile/features/scanned_code/application/scanned_rows.dart';
import 'package:datarunmobile/features/scanned_code/presentation/scan_words.dart';
import 'package:datarunmobile/features/scanned_code/presentation/whole_words_text.dart';
import 'package:datarunmobile/generated/l10n.dart';
import 'package:flutter/material.dart';
import 'package:scanned_code/scanned_code.dart';

/// The levels [words]' field accepts, a bale's first.
List<CodeLevel> _levelsOf(ScanWords words) => [
      for (final level in CodeLevel.values)
        if (words.settings.acceptedLevels.contains(level)) level,
    ];

/// [number] as a left-to-right run, so a count beside Arabic words never
/// moves.
String _isolated(Object number) => '\u2066$number\u2069';

/// [words] held on one line: «من 607», «ينقص 4» never part at a wrap.
String _whole(String words) => words.replaceAll(' ', '\u00A0');

/// The counter under the scan screen's camera band (scan-flow design S1 and
/// 2.4): a tile for each level the field accepts, its word above its rows'
/// number, and one for the total of the rows' counts, with «من 607» beside
/// it when the record expects a count, in the tertiary colour while the two
/// differ. A count follows its word, never precedes it (design 0). A
/// number wider than its tile is drawn smaller, never broken (design 2.4).
class ScanCounter extends StatelessWidget {
  const ScanCounter({super.key, required this.totals, required this.words});

  final ScanTotals totals;
  final ScanWords words;

  static const _padding = EdgeInsets.symmetric(horizontal: 12, vertical: 8);

  /// How far under the counter's top its numbers start at [context]'s text
  /// size, its words above them one line or more: what a strip may cover of
  /// it at a large text size, never its numbers (scan-flow design 2.4).
  static double numbersTop(BuildContext context) {
    final words = Theme.of(context).textTheme.labelMedium!;
    final size = words.fontSize ?? 12;
    return _padding.top +
        _Tile._padding.top +
        MediaQuery.textScalerOf(context).scale(size) * (words.height ?? 1.0);
  }

  @override
  Widget build(BuildContext context) {
    final s = S.of(context);
    final theme = Theme.of(context);
    final expected = totals.expected;
    return Material(
      color: theme.colorScheme.surfaceContainerLow,
      child: Padding(
        padding: _padding,
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            for (final level in _levelsOf(words))
              Expanded(
                child: _Tile(
                  label: words.level(level),
                  value: '${totals.rowsAt(level)}',
                ),
              ),
            Expanded(
              child: _Tile(
                label: s.scanTotal,
                value: '${totals.counted}',
                of: expected == null
                    ? null
                    : _whole(s.scanOfExpected(_isolated(expected))),
                differs: (totals.shortBy ?? 0) != 0,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Tile extends StatelessWidget {
  const _Tile({
    required this.label,
    required this.value,
    this.of,
    this.differs = false,
  });

  final String label;
  final String value;
  final String? of;
  final bool differs;

  static const _padding = EdgeInsets.symmetric(horizontal: 8, vertical: 4);

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    return Padding(
      padding: _padding,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label,
              style: theme.textTheme.labelMedium
                  ?.copyWith(color: colors.onSurfaceVariant)),
          WholeWordsText.rich(
            TextSpan(children: [
              TextSpan(
                text: value,
                style: theme.textTheme.headlineSmall
                    ?.copyWith(color: colors.onSurface),
              ),
              if (of case final of?)
                TextSpan(
                  text: ' $of',
                  style: theme.textTheme.bodyMedium?.copyWith(
                      color:
                          differs ? colors.tertiary : colors.onSurfaceVariant),
                ),
            ]),
          ),
        ],
      ),
    );
  }
}

/// The record's totals above its repeat's table, once rows were scanned
/// (scan-flow design S11): «بندل: 12 · ناموسية: 7 · المجموع: 603 من 607 ·
/// ينقص 4». What is short or over shows in the tertiary colour; it never
/// stops the record being made final.
class ScanTotalsLine extends StatelessWidget {
  const ScanTotalsLine({super.key, required this.totals, required this.words});

  final ScanTotals totals;
  final ScanWords words;

  @override
  Widget build(BuildContext context) {
    final s = S.of(context);
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final style =
        theme.textTheme.bodyMedium?.copyWith(color: colors.onSurfaceVariant);
    final value =
        TextStyle(color: colors.onSurface, fontWeight: FontWeight.w600);
    const separator = ' · ';
    final expected = totals.expected;
    final shortBy = totals.shortBy ?? 0;
    final spans = <InlineSpan>[];
    void pair(String label, Object number) {
      if (spans.isNotEmpty) spans.add(const TextSpan(text: separator));
      spans
        ..add(TextSpan(text: s.scanPair(label, '')))
        ..add(TextSpan(text: _isolated(number), style: value));
    }

    for (final level in _levelsOf(words)) {
      pair(words.level(level), totals.rowsAt(level));
    }
    pair(s.scanTotal, totals.counted);
    if (expected != null) {
      spans.add(
          TextSpan(text: ' ${_whole(s.scanOfExpected(_isolated(expected)))}'));
    }
    if (shortBy != 0) {
      spans.add(TextSpan(
        text:
            '$separator${_whole(shortBy > 0 ? s.scanShortBy(_isolated(shortBy)) : s.scanOverBy(_isolated(-shortBy)))}',
        style: TextStyle(color: colors.tertiary, fontWeight: FontWeight.w600),
      ));
    }
    return Text.rich(TextSpan(style: style, children: spans));
  }
}
