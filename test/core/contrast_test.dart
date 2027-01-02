import 'package:datarunmobile/core/util/contrast.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

/// A color kept legible on a background: its own hue, as little darker or
/// lighter as reaches the ratio.
void main() {
  const white = Color(0xFFFFFFFF);
  const black = Color(0xFF000000);
  const darkSurface = Color(0xFF1C1B1F);

  test('the WCAG ratio: 21 for black on white, 1 for a color on itself', () {
    expect(contrastRatio(black, white), closeTo(21, 0.001));
    expect(contrastRatio(white, black), closeTo(21, 0.001));
    expect(contrastRatio(Colors.green, Colors.green), closeTo(1, 0.001));
  });

  test('a color that already reaches the ratio is kept', () {
    expect(legibleOn(black, white), black);
    expect(legibleOn(Colors.red.shade900, white), Colors.red.shade900);
  });

  for (final (name, background, darker) in [
    ('white', white, true),
    ('a dark surface', darkSurface, false),
  ]) {
    test('on $name, each state color keeps its hue, made just legible', () {
      for (final color in [
        Colors.green,
        Colors.grey,
        Colors.red,
        Colors.amber,
        const Color(0xFF3F3A00),
      ]) {
        final legible = legibleOn(color, background);
        final before = HSLColor.fromColor(color);
        final after = HSLColor.fromColor(legible);
        expect(contrastRatio(legible, background), greaterThanOrEqualTo(4.5),
            reason: '$color');
        if (contrastRatio(color, background) >= 4.5) {
          expect(legible, color, reason: '$color');
          continue;
        }
        expect(after.lightness < before.lightness, darker, reason: '$color');
        if (before.saturation > 0.1) {
          expect(after.hue, closeTo(before.hue, 3), reason: '$color');
        }
        // As little as needed: one step back toward the color fails.
        final step = darker ? 0.01 : -0.01;
        expect(
            contrastRatio(after.withLightness(after.lightness + step).toColor(),
                background),
            lessThan(4.5),
            reason: '$color');
      }
    });
  }

  test('a ratio no shade of the hue reaches gives black or white', () {
    expect(legibleOn(Colors.green, white, ratio: 22), black);
    expect(legibleOn(Colors.green, black, ratio: 22), white);
  });
}
