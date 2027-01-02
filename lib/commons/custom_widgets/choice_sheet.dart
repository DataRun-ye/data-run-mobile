import 'dart:math' as math;

import 'package:datarunmobile/commons/custom_widgets/place_label.dart';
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
    this.tag,
    this.code,
    this.suffix,
    this.icon,
    this.enabled = true,
  });

  final String label;
  final T value;

  /// An icon at the line's start, before its label: what kind of thing the
  /// line offers (a file's format, say).
  final IconData? icon;

  /// A place's code: the line shows [label] as a place's name, the code
  /// after it ([PlaceLabel]).
  final String? code;

  /// What follows the label, and its code, on the line: a count, «(4)».
  final String? suffix;

  /// The line's text as one plain string: what it is measured and found by.
  String get _text => [label, if (code != null) ' $code', suffix ?? ''].join();

  /// The current choice: it carries a tick.
  final bool selected;
  final String? subtitle;

  /// A short word at the line's end that sets it apart (as «اليوم»); on
  /// a line not on offer, why ([enabled]).
  final String? tag;

  /// The line can be chosen. A line not on offer shows greyed, with its
  /// [tag], and takes no tap: what is there but cannot be picked here (as
  /// the key that already holds the summary's level 1).
  final bool enabled;

  /// What a search finds the line by, as its name and code; the label, the
  /// code and the subtitle when not given.
  final String? searchText;
}

/// A modal sheet of [choices]; the chosen line's value, or null when the
/// sheet is closed without a choice. A [title] (over its [subtitle]) heads
/// every sheet: what the choice is for. A [searchable] sheet has a search
/// field over its lines. [subtitleText], when given, draws the subtitle
/// (a place in it, as a place shows), which [subtitle] says in plain
/// text.
///
/// Only the lines on screen are built: a sheet can list thousands.
Future<T?> showChoiceSheet<T>(
  BuildContext context,
  List<SheetChoice<T>> choices, {
  required String title,
  bool searchable = false,
  String? subtitle,
  Widget? subtitleText,
}) =>
    showModalBottomSheet<T>(
      context: context,
      isScrollControlled: true,
      builder: (context) => SafeArea(
          child: ChoiceSheet<T>(
              choices: choices,
              searchable: searchable,
              title: title,
              subtitle: subtitle,
              subtitleText: subtitleText)),
    );

class ChoiceSheet<T> extends StatefulWidget {
  const ChoiceSheet({
    super.key,
    required this.choices,
    required this.title,
    this.searchable = false,
    this.subtitle,
    this.subtitleText,
  });

  final List<SheetChoice<T>> choices;
  final bool searchable;

  /// What the choice is for, heading the sheet.
  final String title;
  final String? subtitle;

  /// The subtitle as drawn, in the subtitle's style, when it holds more
  /// than plain text: [subtitle] stays its plain text, measured.
  final Widget? subtitleText;

  @override
  State<ChoiceSheet<T>> createState() => _ChoiceSheetState<T>();
}

class _ChoiceSheetState<T> extends State<ChoiceSheet<T>> {
  /// The sheet is as tall as its lines, up to [_maxShare] of the screen
  /// above the keyboard; with the keyboard up (a search being typed), up to
  /// [_typingShare] of what the keyboard leaves.
  static const _maxShare = 0.7;
  static const _typingShare = 0.9;

  /// Each line's search text, folded once ([SearchFolding]): spelling
  /// variants, diacritics, digits and spaces match as the app's other
  /// searches do.
  late final List<String> _folded = [
    for (final choice in widget.choices)
      SearchFolding.fold(
          choice.searchText ?? '${choice._text} ${choice.subtitle ?? ''}'),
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
  double _textLine(BuildContext context, TextStyle? style) =>
      _textHeight(context, 'Agعـ', style, maxLines: 1);

  /// How tall [text] is in [style] at the person's text size, wrapped at
  /// [width].
  double _textHeight(BuildContext context, String text, TextStyle? style,
      {double width = double.infinity, int? maxLines}) {
    final painter = TextPainter(
      text: TextSpan(text: text, style: style),
      textDirection: Directionality.of(context),
      textScaler: MediaQuery.textScalerOf(context),
      locale: Localizations.maybeLocaleOf(context),
      maxLines: maxLines,
    )..layout(maxWidth: width);
    final height = painter.height;
    painter.dispose();
    return height.ceilToDouble();
  }

  /// How wide [text] is in [style] at the person's text size, on one line.
  double _textWidth(BuildContext context, String text, TextStyle? style) {
    final painter = TextPainter(
      text: TextSpan(text: text, style: style),
      textDirection: Directionality.of(context),
      textScaler: MediaQuery.textScalerOf(context),
      locale: Localizations.maybeLocaleOf(context),
      maxLines: 1,
    )..layout();
    final width = painter.width;
    painter.dispose();
    return width.ceilToDouble();
  }

  /// A sheet of up to this many lines is sized by each line's own height,
  /// its texts wrapped as the line wraps them; a longer one fills its
  /// share of the screen anyway.
  static const _measuredLines = 40;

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
    final titleStyle = tiles.titleTextStyle ?? theme.textTheme.bodyLarge;
    final subtitleStyle = tiles.subtitleTextStyle ?? theme.textTheme.bodyMedium;
    final title = _textLine(context, titleStyle);
    final lineHeight = choices.any((choice) => choice.subtitle != null)
        ? math.max(72.0, 16 + title + _textLine(context, subtitleStyle))
        : math.max(56.0, 16 + title);
    // A tag's width: its text in its pill.
    final tagStyle = theme.textTheme.labelMedium;
    double tagWidth(String? tag) =>
        tag == null ? 0 : 16 + 16 + _textWidth(context, tag, tagStyle);
    // A short sheet's lines one by one, as a list tile lays them out: its
    // text between 16 dp before and 24 after, an icon before it 40 dp more
    // (24 and the 16 dp gap), a check 40 dp more, a tag its own width.
    double heightOf(SheetChoice<T> choice) {
      final width = media.size.width -
          40 -
          (choice.icon != null ? 40 : 0) -
          (choice.selected ? 40 : 0) -
          tagWidth(choice.tag);
      final text =
          _textHeight(context, choice._text, titleStyle, width: width) +
              (choice.subtitle == null
                  ? 0
                  : _textHeight(context, choice.subtitle!, subtitleStyle,
                      width: width));
      return math.max(choice.subtitle == null ? 56.0 : 72.0, 16 + text);
    }

    final allLines = choices.length <= _measuredLines
        ? choices.fold(0.0, (total, choice) => total + heightOf(choice))
        : choices.length * lineHeight;
    // The search field: its text, padding and border, within its margins.
    final searchHeight = widget.searchable
        ? 16 +
            math.max(48.0, 24 + _textLine(context, theme.textTheme.bodyLarge))
        : 0.0;
    // The heading: its title and subtitle, wrapped, with their padding.
    // With the keyboard up the lines need the room: the title alone, on
    // one line.
    final typing = media.viewInsets.bottom > 0;
    final subtitle = typing ? null : widget.subtitle;
    final textWidth = media.size.width - 32;
    final headingHeight = 20 +
        _textHeight(context, widget.title, theme.textTheme.titleMedium,
            width: textWidth, maxLines: typing ? 1 : null) +
        (subtitle == null
            ? 0
            : _textHeight(context, subtitle, theme.textTheme.bodyMedium,
                width: textWidth));
    // As tall as every line, so a search does not move the field.
    final height = math.min(
        allLines,
        (media.size.height - media.viewInsets.bottom) *
                (typing ? _typingShare : _maxShare) -
            searchHeight -
            headingHeight);
    final count = shown?.length ?? choices.length;
    final list = SizedBox(
      height: math.max(height, lineHeight),
      child: count == 0
          ? Center(child: Text(S.of(context).nothingMatches))
          : ListView.builder(
              itemCount: count,
              itemBuilder: (context, index) {
                final choice = choices[shown?[index] ?? index];
                final tag = choice.tag;
                final check = choice.selected ? const Icon(Icons.check) : null;
                return ListTile(
                  enabled: choice.enabled,
                  leading: choice.icon == null ? null : Icon(choice.icon),
                  title: choice.code == null
                      ? Text(choice._text)
                      : PlaceLabel(
                          name: choice.label,
                          code: choice.code,
                          suffix: choice.suffix),
                  subtitle:
                      choice.subtitle == null ? null : Text(choice.subtitle!),
                  trailing: tag == null
                      ? check
                      : Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            _Tag(
                                text: tag,
                                style: tagStyle,
                                enabled: choice.enabled),
                            if (check != null) ...[
                              const SizedBox(width: 16),
                              check,
                            ],
                          ],
                        ),
                  onTap: choice.enabled
                      ? () => Navigator.of(context).pop(choice.value)
                      : null,
                );
              },
            ),
    );
    final heading = Padding(
      key: const ValueKey('choice-sheet-heading'),
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 4),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(widget.title,
              style: theme.textTheme.titleMedium,
              maxLines: typing ? 1 : null,
              overflow: typing ? TextOverflow.ellipsis : null),
          if (subtitle != null)
            DefaultTextStyle.merge(
              style: theme.textTheme.bodyMedium
                  ?.copyWith(color: theme.colorScheme.onSurfaceVariant),
              child: widget.subtitleText ?? Text(subtitle),
            ),
        ],
      ),
    );
    if (!widget.searchable) {
      return Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [heading, list],
      );
    }
    return Padding(
      // Above the keyboard.
      padding: EdgeInsets.only(bottom: media.viewInsets.bottom),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          heading,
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

/// A line's tag: a short word in a pill, in the scheme's tonal pair (as
/// the home card's unsent count).
///
/// On a line not on offer, the pill is the surface's own muted pair, as
/// the line's greyed text: it says why, not that it can be picked.
class _Tag extends StatelessWidget {
  const _Tag({required this.text, required this.style, this.enabled = true});

  final String text;
  final TextStyle? style;
  final bool enabled;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return DecoratedBox(
      decoration: BoxDecoration(
        color: enabled ? cs.secondaryContainer : cs.surfaceContainerHighest,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
        child: Text(text,
            style: style?.copyWith(
                color:
                    enabled ? cs.onSecondaryContainer : cs.onSurfaceVariant)),
      ),
    );
  }
}
