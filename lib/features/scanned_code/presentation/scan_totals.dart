import 'package:datarunmobile/features/scanned_code/application/scanned_rows.dart';
import 'package:datarunmobile/features/scanned_code/presentation/scan_words.dart';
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

/// The counter under the scan screen's camera band (scan-flow design S1 and
/// 2.4): a tile for each level the field accepts, its word above its rows'
/// number, and one for the total of the rows' counts, with «من 607» beside
/// it when the record expects a count, in the tertiary colour while the two
/// differ. A count follows its word, never precedes it (design 0).
class ScanCounter extends StatelessWidget {
  const ScanCounter({super.key, required this.totals, required this.words});

  final ScanTotals totals;
  final ScanWords words;

  @override
  Widget build(BuildContext context) {
    final s = S.of(context);
    final theme = Theme.of(context);
    final expected = totals.expected;
    return Material(
      color: theme.colorScheme.surfaceContainerLow,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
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
                    : s.scanOfExpected(_isolated(expected)),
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

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label,
              style: theme.textTheme.labelMedium
                  ?.copyWith(color: colors.onSurfaceVariant)),
          Text.rich(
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

