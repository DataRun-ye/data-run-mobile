import 'dart:math' as math;

import 'package:datarunmobile/core/util/search_folding.dart';
import 'package:datarunmobile/generated/l10n.dart';
import 'package:flutter/material.dart';

/// One line of a choice sheet.
class SheetChoice<T> {
  const SheetChoice({
    required this.label,
    required this.value,
    this.selected = false,
    this.subtitle,
    this.searchText,
  });

  final String label;
  final T value;

  /// The current choice: it carries a tick.
  final bool selected;
  final String? subtitle;

  /// What a search finds the line by, as its name and code; the label and
  /// the subtitle when not given.
  final String? searchText;
}

/// A modal sheet of [choices]; the chosen line's value, or null when the
/// sheet is closed without a choice. A [searchable] sheet has a search
/// field over its lines.
///
/// Only the lines on screen are built: a sheet can list thousands.
Future<T?> showChoiceSheet<T>(
  BuildContext context,
  List<SheetChoice<T>> choices, {
  bool searchable = false,
}) =>
    showModalBottomSheet<T>(
      context: context,
      isScrollControlled: true,
      builder: (context) => SafeArea(
          child: ChoiceSheet<T>(choices: choices, searchable: searchable)),
    );

class ChoiceSheet<T> extends StatefulWidget {
  const ChoiceSheet({
    super.key,
    required this.choices,
    this.searchable = false,
  });

  final List<SheetChoice<T>> choices;
  final bool searchable;

  @override
  State<ChoiceSheet<T>> createState() => _ChoiceSheetState<T>();
}

class _ChoiceSheetState<T> extends State<ChoiceSheet<T>> {
  /// The sheet is as tall as its lines, up to [_maxShare] of the screen
  /// above the keyboard.
  static const _maxShare = 0.7;

  /// Each line's search text, folded once ([SearchFolding]): spelling
  /// variants, diacritics, digits and spaces match as the app's other
  /// searches do.
  late final List<String> _folded = [
    for (final choice in widget.choices)
      SearchFolding.fold(choice.searchText ??
          '${choice.label} ${choice.subtitle ?? ''}'),
  ];

  /// The lines shown, by their index in the choices: those that hold every
  /// word searched, in their order.
  List<int>? _shown;

  void _search(String query) {
    final terms = SearchFolding.queryTerms(query);
    setState(() {
      _shown = terms.isEmpty
          ? null
          : [
              for (var i = 0; i < _folded.length; i++)
                if (SearchFolding.matches(_folded[i], terms)) i,
            ];
    });
  }

  /// One line of [style]'s text at the person's text size, Arabic and
  /// Latin alike: it is set before the lines are built, which a long sheet
  /// builds only as they show.
  double _textLine(BuildContext context, TextStyle? style) {
    final painter = TextPainter(
      text: TextSpan(text: 'Agعـ', style: style),
      textDirection: Directionality.of(context),
      textScaler: MediaQuery.textScalerOf(context),
      locale: Localizations.maybeLocaleOf(context),
      maxLines: 1,
    )..layout();
    final height = painter.height;
    painter.dispose();
    return height.ceilToDouble();
  }

  @override
  Widget build(BuildContext context) {
    final choices = widget.choices;
    final shown = _shown;
    final media = MediaQuery.of(context);
    final theme = Theme.of(context);
    final tiles = ListTileTheme.of(context);
    // A line is as tall as a list tile draws it at the person's text size:
    // its text with 8 dp above and below, and at least 56 dp, or 72 with a
    // second line (Material 3).
    final title = _textLine(
        context, tiles.titleTextStyle ?? theme.textTheme.bodyLarge);
    final lineHeight = choices.any((choice) => choice.subtitle != null)
        ? math.max(
            72.0,
            16 +
                title +
                _textLine(context,
                    tiles.subtitleTextStyle ?? theme.textTheme.bodyMedium))
        : math.max(56.0, 16 + title);
    // The search field: its text, padding and border, within its margins.
    final searchHeight = widget.searchable
        ? 16 + math.max(48.0, 24 + _textLine(context, theme.textTheme.bodyLarge))
        : 0.0;
    // As tall as every line, so a search does not move the field.
    final height = math.min(
        choices.length * lineHeight,
        (media.size.height - media.viewInsets.bottom) * _maxShare -
            searchHeight);
    final count = shown?.length ?? choices.length;
    final list = SizedBox(
      height: math.max(height, lineHeight),
      child: count == 0
          ? Center(child: Text(S.of(context).nothingMatches))
          : ListView.builder(
              itemCount: count,
              itemBuilder: (context, index) {
                final choice = choices[shown?[index] ?? index];
                return ListTile(
                  title: Text(choice.label),
                  subtitle:
                      choice.subtitle == null ? null : Text(choice.subtitle!),
                  trailing: choice.selected ? const Icon(Icons.check) : null,
                  onTap: () => Navigator.of(context).pop(choice.value),
                );
              },
            ),
    );
    if (!widget.searchable) return list;
    return Padding(
      // Above the keyboard.
      padding: EdgeInsets.only(bottom: media.viewInsets.bottom),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
            child: TextField(
              key: const ValueKey('choice-sheet-search'),
              decoration: InputDecoration(
                prefixIcon: const Icon(Icons.search),
                hintText: S.of(context).search,
                isDense: true,
                border: const OutlineInputBorder(),
              ),
              textInputAction: TextInputAction.search,
              onChanged: _search,
            ),
          ),
          list,
        ],
      ),
    );
  }
}
