import 'package:data_table_2/data_table_2.dart';
import 'package:datarunmobile/commons/custom_widgets/lazy_table.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';

import 'whole_in_view.dart';

/// A table's column headings as a person sees them: for every heading of
/// [table] (a [LazyTable] or a [PaginatedDataTable2]), each column
/// scrolled to the start of the room it scrolls in, what is wrong with it
/// on a [screen]-sized phone, one line each; empty when nothing is.
///
/// A heading of words fits when each word is whole, on one line and inside
/// the heading's box, nothing cut at its edge or its foot; the heading
/// whole on the screen, beside the pinned columns when it scrolls, nothing
/// over it, and clear of the headings beside it. Words
/// that need more lines than the heading takes end in an ellipsis, and a
/// long press on the heading shows them whole. A screen reader reads the
/// words whole, from the heading's text, or an icon heading's name, each
/// once ([_readFaults]).
Future<List<String>> headingFaults(
    WidgetTester tester, Finder table, Size screen) async {
  final faults = <String>[];
  final widget = tester.widget(table);
  final count = switch (widget) {
    LazyTable(:final columns) => columns.length,
    PaginatedDataTable2(:final columns) => columns.length,
    _ => throw ArgumentError('$widget is not one of the app\'s tables'),
  };
  for (var index = 0; index < count; index++) {
    await _reveal(tester, table, index);
    final labels = _labels(tester, table);
    final label = find.byWidget(labels[index]);
    final others = [
      for (final (other, widget) in labels.indexed)
        if (other != index) find.byWidget(widget),
    ];
    faults.addAll(await _faultsOf(
        tester, label, _roomOf(tester, table, index, screen), others));
  }
  await _reveal(tester, table, 0);
  return faults;
}

/// The words of every heading of words of [table], in its columns' order,
/// each column scrolled into view.
Future<List<String>> headingWords(WidgetTester tester, Finder table) async {
  final words = <String>[];
  for (var index = 0; index < _labels(tester, table).length; index++) {
    await _reveal(tester, table, index);
    final text = _textOf(find.byWidget(_labels(tester, table)[index]));
    if (text.evaluate().isNotEmpty) {
      words.add(tester.widget<Text>(text).data!);
    }
  }
  await _reveal(tester, table, 0);
  return words;
}

List<Widget> _labels(WidgetTester tester, Finder table) =>
    switch (tester.widget(table)) {
      LazyTable(:final columns) => [for (final c in columns) c.label],
      PaginatedDataTable2(:final columns) => [for (final c in columns) c.label],
      _ => const [],
    };

Finder _textOf(Finder label) =>
    find.descendant(of: label, matching: find.byType(Text), matchRoot: true);

/// A [LazyTable]'s column [index] at the start of the room it scrolls in:
/// beside the pinned columns, or at the table's start edge; the sideways
/// scroll at rest, on a column's edge. A [PaginatedDataTable2] of this
/// app fits its screen.
Future<void> _reveal(WidgetTester tester, Finder table, int index) async {
  final widget = tester.widget(table);
  if (widget is! LazyTable) return;
  final pinned = widget.pinnedColumnCount;
  if (index < pinned) index = pinned;
  final checkboxes = widget.selection != null && pinned == 0 && index > 0
      ? LazyTable.selectionWidth(widget.horizontalMargin)
      : 0.0;
  final before = widget.columns
      .sublist(pinned, index)
      .fold(checkboxes, (sum, column) => sum + column.width);
  final sideways = tester
      .state<ScrollableState>(find.descendant(
          of: table,
          matching: find.byWidgetPredicate((widget) =>
              widget is Scrollable &&
              axisDirectionToAxis(widget.axisDirection) == Axis.horizontal)))
      .position;
  sideways.jumpTo(before.clamp(0.0, sideways.maxScrollExtent));
  await tester.pumpAndSettle();
}

/// Where column [index] of [table] shows on a [screen]-sized phone: the
/// screen, less the pinned columns' room when it scrolls under them.
Rect _roomOf(WidgetTester tester, Finder table, int index, Size screen) {
  final room = Offset.zero & screen;
  final widget = tester.widget(table);
  if (widget is! LazyTable || index < widget.pinnedColumnCount) return room;
  final pinned = widget.pinnedColumnCount;
  if (pinned == 0) return room;
  final checkboxes = widget.selection != null && widget.rowCount > 0
      ? LazyTable.selectionWidth(widget.horizontalMargin)
      : 0.0;
  final pinnedWidth = widget.columns
      .take(pinned)
      .fold(checkboxes, (sum, column) => sum + column.width);
  final at = tester.getRect(table);
  return switch (Directionality.of(tester.element(table))) {
    TextDirection.ltr => Rect.fromLTRB(
        at.left + pinnedWidth, room.top, room.right, room.bottom),
    TextDirection.rtl => Rect.fromLTRB(
        room.left, room.top, at.right - pinnedWidth, room.bottom),
  };
}

Future<List<String>> _faultsOf(WidgetTester tester, Finder label, Rect room,
    List<Finder> others) async {
  final text = _textOf(label);
  if (text.evaluate().isEmpty) {
    // An icon heading: named, and on the screen.
    final icon = find.descendant(
        of: label, matching: find.byType(Icon), matchRoot: true);
    if (icon.evaluate().length != 1)
      return ['a heading of neither words nor an icon'];
    final name = tester.widget<Icon>(icon).semanticLabel;
    return [
      if (name == null || name.isEmpty)
        'an icon heading has no name'
      else
        ..._readFaults(tester, icon, name, fromLabel: false),
      if (!_wholeIn(tester, icon, room))
        'the icon heading «$name» is not whole on the screen: '
            '${tester.getRect(icon)}, its room $room',
    ];
  }
  final words = tester.widget<Text>(text).data!;
  final paragraph = tester.renderObject<RenderParagraph>(text);
  final faults = [
    for (final fault in wordFaults(paragraph, words)) '«$words»: $fault',
  ];
  final rect = tester.getRect(text);
  if (!_wholeIn(tester, text, room)) {
    faults.add('«$words» is not whole on the screen: $rect, its room $room');
  }
  for (final other in others) {
    final shown = _textOf(other);
    if (shown.evaluate().isEmpty) continue;
    final otherRect = tester.getRect(shown);
    if (rect.overlaps(otherRect)) {
      faults.add('«$words» $rect overlaps «${tester.widget<Text>(shown).data}» '
          '$otherRect');
    }
  }
  faults.addAll(_readFaults(tester, text, words, fromLabel: true));
  if (paragraph.didExceedMaxLines) {
    if (paragraph.overflow != TextOverflow.ellipsis) {
      faults.add('«$words» is cut without an ellipsis');
    }
    // The whole words on a long press.
    await tester.longPress(text);
    await tester.pump(const Duration(milliseconds: 200));
    if (find.text(words).evaluate().length < 2) {
      faults.add('a long press on «$words» does not show it whole');
    }
    // The tooltip gone again.
    await tester.pump(const Duration(seconds: 2));
    await tester.pumpAndSettle();
  }
  return faults;
}

/// What is wrong with what a screen reader reads for [part] of a heading,
/// its text or its icon: the node the platform is given for it (the one it
/// is merged into, when it is), read as TalkBack reads a node, its label,
/// value, hint and tooltip in turn. It reads [words] exactly once: a
/// heading of words from its text ([fromLabel]), whole past an ellipsis;
/// an icon heading from its label or its tooltip.
List<String> _readFaults(WidgetTester tester, Finder part, String words,
    {required bool fromLabel}) {
  final node = tester.getSemantics(part).getSemanticsData();
  final parts = {
    'label': node.label,
    'value': node.value,
    'hint': node.hint,
    'tooltip': node.tooltip,
  };
  int timesIn(String said) => words.allMatches(said).length;
  final times = parts.values.fold(0, (sum, said) => sum + timesIn(said));
  final read = [
    for (final MapEntry(:key, :value) in parts.entries)
      if (value.isNotEmpty) '$key «$value»',
  ].join(', ');
  return [
    if (times == 0)
      'a screen reader does not read «$words» whole: it reads '
          '${read.isEmpty ? 'nothing' : read}'
    else if (times > 1)
      'a screen reader reads «$words» $times times: $read'
    else if (fromLabel && timesIn(node.label) == 0)
      'a screen reader does not read «$words» from its text: $read',
  ];
}

/// Whether [part] is whole in its [room] ([_roomOf]): inside it at its
/// start and its end, and whole in view ([isWholeInView]) at its top and
/// its foot.
bool _wholeIn(WidgetTester tester, Finder part, Rect room) {
  final rect = tester.getRect(part);
  return rect.left >= room.left - 0.01 &&
      rect.right <= room.right + 0.01 &&
      isWholeInView(tester, part, within: room);
}

/// What cuts a word of [words] where [paragraph] draws them: a word broken
/// over two lines, or drawn past the paragraph's edge or foot, where it is
/// cut. Words past the last line an ellipsis ends are not drawn, and are
/// not faults.
List<String> wordFaults(RenderParagraph paragraph, String words) {
  final text = paragraph.text.toPlainText();
  final box = Offset.zero & paragraph.size;
  final faults = <String>[];
  var from = 0;
  for (final word in words.split(RegExp(r'\s+'))) {
    if (word.isEmpty) continue;
    final at = text.indexOf(word, from);
    if (at < 0) {
      faults.add('«$word» is not in the text drawn');
      continue;
    }
    from = at + word.length;
    final boxes = paragraph
        .getBoxesForSelection(
            TextSelection(baseOffset: at, extentOffset: at + word.length))
        .map((box) => box.toRect())
        .where((rect) => rect.width > 0)
        .toList();
    if (boxes.isEmpty) {
      if (!paragraph.didExceedMaxLines) faults.add('«$word» is not drawn');
      continue;
    }
    // A box is on a line another box is on when its middle is within that
    // box's height: a run in another font, the ellipsis's, is not as tall.
    final lines = <Rect>[];
    for (final rect in boxes) {
      final line = lines.indexWhere((line) =>
          (line.top <= rect.center.dy && rect.center.dy <= line.bottom) ||
          (rect.top <= line.center.dy && line.center.dy <= rect.bottom));
      if (line < 0) {
        lines.add(rect);
      } else {
        lines[line] = lines[line].expandToInclude(rect);
      }
    }
    if (lines.length > 1) {
      faults.add('«$word» is broken over ${lines.length} lines');
    }
    for (final rect in boxes) {
      if (rect.left < box.left - 0.5 ||
          rect.right > box.right + 0.5 ||
          rect.bottom > box.bottom + 0.5) {
        faults.add('«$word» is cut: drawn at $rect, the heading $box');
        break;
      }
    }
  }
  return faults;
}

/// Pumps, with real time between frames for the database's streams, until
/// [shown] finds what it looks for; fails past [frames].
Future<void> pumpUntilShown(WidgetTester tester, Finder shown,
    {int frames = 500}) async {
  for (var frame = 0; frame < frames; frame++) {
    if (shown.evaluate().isNotEmpty) return;
    await tester
        .runAsync(() => Future<void>.delayed(const Duration(milliseconds: 2)));
    await tester.pump(const Duration(milliseconds: 16));
  }
  fail('$shown did not show');
}
