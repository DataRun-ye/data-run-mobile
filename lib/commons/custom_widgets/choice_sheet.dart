import 'dart:math' as math;

import 'package:flutter/material.dart';

/// One line of a choice sheet.
class SheetChoice<T> {
  const SheetChoice({
    required this.label,
    required this.value,
    this.selected = false,
    this.subtitle,
  });

  final String label;
  final T value;

  /// The current choice: it carries a tick.
  final bool selected;
  final String? subtitle;
}

/// A modal sheet of [choices]; the chosen line's value, or null when the
/// sheet is closed without a choice.
///
/// Only the lines on screen are built: a sheet can list thousands.
Future<T?> showChoiceSheet<T>(
  BuildContext context,
  List<SheetChoice<T>> choices,
) =>
    showModalBottomSheet<T>(
      context: context,
      isScrollControlled: true,
      builder: (context) => SafeArea(child: ChoiceSheet<T>(choices: choices)),
    );

class ChoiceSheet<T> extends StatelessWidget {
  const ChoiceSheet({super.key, required this.choices});

  final List<SheetChoice<T>> choices;

  /// A line's height, the taller with a subtitle: the sheet is as tall as
  /// its lines, up to [_maxShare] of the screen.
  static const _lineHeight = 56.0;
  static const _subtitledLineHeight = 72.0;
  static const _maxShare = 0.7;

  @override
  Widget build(BuildContext context) {
    final lineHeight = choices.any((choice) => choice.subtitle != null)
        ? _subtitledLineHeight
        : _lineHeight;
    final height = math.min(choices.length * lineHeight,
        MediaQuery.sizeOf(context).height * _maxShare);
    return SizedBox(
      height: height,
      child: ListView.builder(
        itemCount: choices.length,
        itemBuilder: (context, index) {
          final choice = choices[index];
          return ListTile(
            title: Text(choice.label),
            subtitle: choice.subtitle == null ? null : Text(choice.subtitle!),
            trailing: choice.selected ? const Icon(Icons.check) : null,
            onTap: () => Navigator.of(context).pop(choice.value),
          );
        },
      ),
    );
  }
}
