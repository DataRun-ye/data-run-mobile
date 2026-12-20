import 'package:flutter/material.dart';

/// The button that opens a screen's filters: one icon, with a badge that
/// counts the filters set when there are any. Every screen that filters
/// records shows this one button.
class FilterButton extends StatelessWidget {
  const FilterButton({
    super.key,
    required this.count,
    required this.tooltip,
    this.onPressed,
  });

  /// The filter icon, the same on every screen.
  static const icon = Icons.filter_list;

  /// The filters set; no badge when none.
  final int count;
  final String tooltip;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    return IconButton(
      tooltip: tooltip,
      // The icon keeps its size at any text size; so does the badge, or at
      // a large text size its number covers the icon.
      icon: MediaQuery.withNoTextScaling(
        child: Badge(
          isLabelVisible: count > 0,
          label: Text('$count'),
          child: const Icon(icon),
        ),
      ),
      onPressed: onPressed,
    );
  }
}
