import 'package:datarunmobile/core/util/contrast.dart';
import 'package:datarunmobile/core/util/place_label.dart';
import 'package:flutter/material.dart';

/// How a [PlaceLabel] lays out a place's name and code.
enum PlaceLabelLayout {
  /// The name, then the code, over as many lines as they take: nothing is
  /// cut. A sheet's line, a bar with room.
  wrap,

  /// One line: the name, then the code. A short line cuts the name at its
  /// end («…») and keeps the code whole. A table cell; a bar with the
  /// keyboard up.
  oneLine,

  /// Up to two lines, for a narrow cell: the name, then the code after it,
  /// or under it when only the code does not fit the first line; a name
  /// too long for both lines is cut at its end before the code, which
  /// stays whole. With no code, the name has both lines.
  twoLines,
}

/// A place as the app shows it to the person: its [name] in the text's own
/// style, then its [code], which is supplementary identifying information,
/// not another name: smaller, muted, in tabular digits ([placeCodeStyle]).
/// A place without a code shows its name alone, with no gap. Read aloud as
/// "name, code".
///
/// Plain text keeps its one form, the code first («0412 الاسم»,
/// `placeLabelOf`): an export's cell, a log, the sort and the search.
class PlaceLabel extends StatelessWidget {
  const PlaceLabel({
    super.key,
    required this.name,
    this.code,
    this.layout = PlaceLabelLayout.wrap,
    this.style,
    this.suffix,
    this.textAlign,
    this.background,
  });

  /// The place's name; its id when it has none on the phone.
  final String name;

  /// The place's code; null or empty when it has none.
  final String? code;

  final PlaceLabelLayout layout;

  /// The name's style, merged over the surrounding text's; the code's is
  /// drawn from it.
  final TextStyle? style;

  /// What follows the place on its line, in the name's style (a count, as
  /// «(4)»). Laid out with [PlaceLabelLayout.wrap] only.
  final String? suffix;

  final TextAlign? textAlign;

  /// The opaque colour the label is drawn on, when it is not the scheme's
  /// surface (a band, a bar): the code's muted colour stays 4.5:1 on it
  /// ([placeCodeStyle]).
  final Color? background;

  bool get _hasCode => code != null && code!.isNotEmpty;

  /// What a screen reader says: "name, code".
  String get semanticsLabel => placeSpokenOf(name: name, code: code);

  @override
  Widget build(BuildContext context) {
    final base = DefaultTextStyle.of(context).style.merge(style);
    final codeStyle = placeCodeStyle(base,
        scheme: Theme.of(context).colorScheme, background: background);
    final Widget label;
    if (!_hasCode) {
      label = Text(
        suffix == null ? name : '$name$suffix',
        style: base,
        textAlign: textAlign,
        // A narrow cell's two lines are the name's alone when there is no
        // code to share them.
        maxLines: switch (layout) {
          PlaceLabelLayout.wrap => null,
          PlaceLabelLayout.oneLine => 1,
          PlaceLabelLayout.twoLines => 2,
        },
        overflow:
            layout == PlaceLabelLayout.wrap ? null : TextOverflow.ellipsis,
      );
    } else {
      label = switch (layout) {
        PlaceLabelLayout.wrap => Text.rich(
            TextSpan(style: base, children: [
              ...placeSpans(name: name, code: code, codeStyle: codeStyle),
              if (suffix != null) TextSpan(text: suffix),
            ]),
            textAlign: textAlign,
          ),
        PlaceLabelLayout.oneLine => Row(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.baseline,
            textBaseline: TextBaseline.alphabetic,
            children: [
              Flexible(
                child: Text(name,
                    style: base, maxLines: 1, overflow: TextOverflow.ellipsis),
              ),
              const SizedBox(width: placeCodeGap),
              Text(code!,
                  style: codeStyle,
                  maxLines: 1,
                  textDirection: TextDirection.ltr),
            ],
          ),
        PlaceLabelLayout.twoLines => LayoutBuilder(
            builder: (context, constraints) => Text.rich(
              _fitted(context, base, codeStyle, constraints.maxWidth, lines: 2),
              maxLines: 2,
              textAlign: textAlign,
            ),
          ),
      };
    }
    return Semantics(
      label: suffix == null ? semanticsLabel : '$semanticsLabel$suffix',
      excludeSemantics: true,
      child: label,
    );
  }

  /// The name and the code within [lines] lines of [width]: the code may
  /// go to the next line on its own; when they do not fit, the name is cut
  /// at its end («…»), as little as needed, and the code stays whole.
  TextSpan _fitted(
      BuildContext context, TextStyle base, TextStyle codeStyle, double width,
      {required int lines}) {
    TextSpan spanOf(String shown) => TextSpan(style: base, children: [
          TextSpan(text: shown),
          TextSpan(text: ' \u2066$code\u2069', style: codeStyle),
        ]);
    final whole = spanOf(name);
    if (!width.isFinite) return whole;
    final direction = Directionality.of(context);
    final scaler = MediaQuery.textScalerOf(context);
    final locale = Localizations.maybeLocaleOf(context);
    bool fits(TextSpan span) {
      final painter = TextPainter(
        text: span,
        textDirection: direction,
        textScaler: scaler,
        locale: locale,
        maxLines: lines,
      )..layout(maxWidth: width);
      final fits = !painter.didExceedMaxLines;
      painter.dispose();
      return fits;
    }

    if (fits(whole)) return whole;
    final characters = name.characters.toList();
    String cut(int length) =>
        '${characters.take(length).join().trimRight()}\u2026';
    var low = 0;
    var high = characters.length - 1;
    while (low < high) {
      final middle = (low + high + 1) ~/ 2;
      if (fits(spanOf(cut(middle)))) {
        low = middle;
      } else {
        high = middle - 1;
      }
    }
    return spanOf(cut(low));
  }
}

/// The room between a place's name and its code laid out side by side.
const placeCodeGap = 4.0;

/// A place's code drawn from the style of its name ([base]): 85 % of its
/// size, in the regular weight, in tabular digits, and muted: on the
/// scheme's surface, in its variant colour for secondary text
/// ([ColorScheme.onSurfaceVariant]); on a [background] of its own, the
/// name's colour softened as far as 4.5:1 allows ([legibleOn]); else
/// (an inverse snack bar) the name's colour.
TextStyle placeCodeStyle(TextStyle base,
    {required ColorScheme scheme, Color? background}) {
  final color = base.color;
  final Color? muted;
  if (color != null && background != null) {
    muted = legibleOn(
        Color.alphaBlend(color.withValues(alpha: color.a * 0.7), background),
        background,
        ratio: 4.6);
  } else if (color == null || color == scheme.onSurface) {
    muted = scheme.onSurfaceVariant;
  } else {
    muted = color;
  }
  return base.copyWith(
    fontSize: (base.fontSize ?? 14) * 0.85,
    fontWeight: FontWeight.w400,
    color: muted,
    fontFeatures: [
      ...?base.fontFeatures,
      const FontFeature.tabularFigures(),
    ],
  );
}

/// A place as spans of a text: its name, then, tied to the name's last
/// word so a line never breaks between them, its code in [codeStyle], kept
/// left to right whatever the text's direction.
List<InlineSpan> placeSpans({
  required String name,
  String? code,
  required TextStyle codeStyle,
}) =>
    [
      TextSpan(text: name),
      if (code != null && code.isNotEmpty)
        TextSpan(text: '\u00A0\u2066$code\u2069', style: codeStyle),
    ];

/// A message that names a place, the place shown as [PlaceLabel] shows it.
/// [message] is the localized message, given the place as its argument;
/// [after] follows the code inside it (the place's parents, « — …»).
///
/// The message is built once with a marker for the place, so no language
/// has to say where the place goes twice; a translation without the place
/// shows the message as it reads.
class PlaceInText extends StatelessWidget {
  const PlaceInText({
    super.key,
    required this.message,
    required this.name,
    this.code,
    this.after,
    this.style,
    this.textAlign,
    this.background,
  });

  final String Function(String place) message;
  final String name;
  final String? code;
  final String? after;
  final TextStyle? style;
  final TextAlign? textAlign;

  /// As [PlaceLabel.background].
  final Color? background;

  static const _marker = '\uE000';

  @override
  Widget build(BuildContext context) {
    final base = DefaultTextStyle.of(context).style.merge(style);
    final spoken = [
      placeSpokenOf(name: name, code: code),
      if (after != null) after!,
    ].join();
    final parts = message(_marker).split(_marker);
    final span = parts.length != 2
        ? TextSpan(text: message(spoken))
        : TextSpan(children: [
            TextSpan(text: parts.first),
            ...placeSpans(
                name: name,
                code: code,
                codeStyle: placeCodeStyle(base,
                    scheme: Theme.of(context).colorScheme,
                    background: background)),
            if (after != null) TextSpan(text: after),
            TextSpan(text: parts.last),
          ]);
    return Text.rich(
      span,
      style: base,
      textAlign: textAlign,
      semanticsLabel: message(spoken),
    );
  }
}
