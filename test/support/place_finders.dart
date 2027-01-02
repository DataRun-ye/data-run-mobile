import 'package:datarunmobile/commons/custom_widgets/place_label.dart';
import 'package:datarunmobile/core/util/place_label.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

/// A place shown as the app shows one ([PlaceLabel]): its [name], then its
/// [code].
Finder findPlace(String name, {String? code}) => find.byWidgetPredicate(
    (widget) =>
        widget is PlaceLabel && widget.name == name && widget.code == code,
    description: 'the place "$name" ${code ?? 'with no code'}');

/// The text of a place in a message ([PlaceInText]), or of a [PlaceLabel]
/// that wraps: its name, its code tied to it and kept left to right, then
/// [after].
String shownPlace(String name, {String? code, String after = ''}) =>
    code == null || code.isEmpty
        ? '$name$after'
        : '$name\u00A0\u2066$code\u2069$after';

/// What a line or a cell names, in plain text: a place as plain text names
/// one ([placeLabelOf]: its code, then its name), whichever way the screen
/// lays it out; any other text as it reads.
String? plainText(Widget? widget) => switch (widget) {
      PlaceLabel(:final name, :final code) =>
        placeLabelOf(code: code, name: name, id: name),
      Text(:final data?) => data,
      Text(:final textSpan?) => textSpan.toPlainText(),
      _ => null,
    };

/// What reads [plain]: a text that says it, or a place whose plain text it
/// is ([placeLabelOf]: its code, then its name), however the screen lays
/// the place out.
Finder findShown(String plain) => find.byWidgetPredicate(
    (widget) => switch (widget) {
          PlaceLabel(:final name, :final code) =>
            placeLabelOf(code: code, name: name, id: name) == plain,
          Text(:final data?) => data == plain,
          _ => false,
        },
    description: 'what reads "$plain"');
