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
  /// A line's height, the taller with a subtitle: the sheet is as tall as
  /// its lines, up to [_maxShare] of the screen above the keyboard.
  static const _lineHeight = 56.0;
  static const _subtitledLineHeight = 72.0;
  static const _maxShare = 0.7;
  static const _searchHeight = 64.0;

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

  @override
  Widget build(BuildContext context) {
    final choices = widget.choices;
    final shown = _shown;
    final media = MediaQuery.of(context);
    final lineHeight = choices.any((choice) => choice.subtitle != null)
        ? _subtitledLineHeight
        : _lineHeight;
    // As tall as every line, so a search does not move the field.
    final height = math.min(
        choices.length * lineHeight,
        (media.size.height - media.viewInsets.bottom) * _maxShare -
            (widget.searchable ? _searchHeight : 0));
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
          SizedBox(
            height: _searchHeight,
            child: Padding(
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
          ),
          list,
        ],
      ),
    );
  }
}
