import 'package:datarunmobile/core/main_constants.dart';
import 'package:datarunmobile/core/util/contrast.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/app_theme.dart';

/// The app's chips as the app's own theme paints them: a selected chip's
/// checkmark reads against the chip it is painted on, in every seed of the
/// light and dark themes. The list-match screen, the summary's filters and
/// the form's choices show them; a record that cannot be edited shows its
/// choices selected and disabled.
void main() {
  /// What [chip] paints: its background (over [page] when translucent)
  /// and its checkmark.
  ({Color background, Color check}) painted(Finder chip, Color page) {
    Color? background, check;
    expect(
        chip,
        paints
          ..everything((method, arguments) {
            final paint = arguments.whereType<Paint>().firstOrNull;
            if (paint == null) return true;
            if (method == #drawRRect && paint.style == PaintingStyle.fill) {
              background ??= Color.alphaBlend(paint.color, page);
            } else if (method == #drawPath &&
                background != null &&
                paint.style == PaintingStyle.stroke) {
              check ??= paint.color;
            }
            return true;
          }));
    return (background: background!, check: check!);
  }

  for (final brightness in Brightness.values) {
    for (final (kind, enabled) in [
      ('ChoiceChip', true),
      ('FilterChip', true),
      ('ChoiceChip', false),
    ]) {
      testWidgets(
          'a selected $kind${enabled ? '' : ', disabled,'} shows its '
          'checkmark at 3:1 or more as painted, in every seed of the '
          'app\'s ${brightness.name} theme', (tester) async {
        for (final seed in ColorSeed.values) {
          final theme = appTheme(brightness: brightness, seed: seed);
          final onSelected = enabled ? (bool _) {} : null;
          await tester.pumpWidget(MaterialApp(
            theme: theme,
            home: Scaffold(
              body: Center(
                child: kind == 'ChoiceChip'
                    ? ChoiceChip(
                        key: const ValueKey('chip'),
                        label: const Text('Chosen'),
                        selected: true,
                        onSelected: onSelected)
                    : FilterChip(
                        key: const ValueKey('chip'),
                        label: const Text('Chosen'),
                        selected: true,
                        onSelected: onSelected),
              ),
            ),
          ));
          await tester.pumpAndSettle();
          final chip = painted(
              find.byKey(const ValueKey('chip')), theme.scaffoldBackgroundColor);
          expect(contrastRatio(chip.check, chip.background),
              greaterThanOrEqualTo(3),
              reason: seed.name);
        }
      });
    }
  }
}
