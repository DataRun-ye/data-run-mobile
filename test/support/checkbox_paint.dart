import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

/// What a [Checkbox] paints, resolved as the checkbox resolves it: its own
/// colours, else the [CheckboxThemeData] in force where it is built, else
/// Material 3's defaults on the [ColorScheme] in force there. A package
/// that wraps its checkboxes in a theme of its own (data_table_2 does, in a
/// bare `ThemeData`) paints from that theme, not the app's.
typedef CheckboxPaint = ({
  /// The box's fill: the scheme's primary while ticked by default,
  /// transparent while not.
  Color fill,

  /// The box's outline while not ticked.
  Color side,

  /// The tick's colour while ticked.
  Color check,
});

/// The paint of the checkbox [finder] finds, in its current state.
CheckboxPaint checkboxPaint(WidgetTester tester, Finder finder) {
  final element = tester.element(finder);
  final checkbox = element.widget as Checkbox;
  final theme = Theme.of(element);
  final own = CheckboxTheme.of(element);
  final cs = theme.colorScheme;
  final states = <WidgetState>{
    if (checkbox.value ?? true) WidgetState.selected,
    if (checkbox.onChanged == null) WidgetState.disabled,
  };
  final disabled = states.contains(WidgetState.disabled);
  final selected = states.contains(WidgetState.selected);
  final fill = checkbox.fillColor?.resolve(states) ??
      own.fillColor?.resolve(states) ??
      (disabled
          ? (selected
              ? cs.onSurface.withValues(alpha: 0.38)
              : Colors.transparent)
          : (selected ? cs.primary : Colors.transparent));
  final check = checkbox.checkColor ??
      own.checkColor?.resolve(states) ??
      (disabled ? cs.surface : cs.onPrimary);
  final unticked = {...states}..remove(WidgetState.selected);
  BorderSide? sideOf(BorderSide? side) => side is WidgetStateBorderSide
      ? WidgetStateProperty.resolveAs<BorderSide?>(side, unticked)
      : side;
  final side = sideOf(checkbox.side) ??
      sideOf(own.side) ??
      BorderSide(
          width: 2,
          color: disabled
              ? cs.onSurface.withValues(alpha: 0.38)
              : cs.onSurfaceVariant);
  return (fill: fill, side: side.color, check: check);
}
