import 'dart:math' as math;

import 'package:flutter/painting.dart';

/// The WCAG 2 contrast ratio of two opaque colors, from 1 to 21.
double contrastRatio(Color a, Color b) {
  final la = a.computeLuminance();
  final lb = b.computeLuminance();
  return (math.max(la, lb) + 0.05) / (math.min(la, lb) + 0.05);
}

/// [color] in its own hue and saturation, darkened on a light [background]
/// or lightened on a dark one, as little as needed to reach [ratio] against
/// it; [color] itself when it already does. [background] is opaque.
Color legibleOn(Color color, Color background, {double ratio = 4.5}) {
  if (contrastRatio(color, background) >= ratio) return color;
  const black = Color(0xFF000000);
  const white = Color(0xFFFFFFFF);
  final darken =
      contrastRatio(black, background) >= contrastRatio(white, background);
  final hsl = HSLColor.fromColor(color);
  // Luminance grows with lightness at a fixed hue and saturation: search the
  // lightness between the color's own, which fails, and black or white.
  var fails = hsl.lightness;
  var passes = darken ? 0.0 : 1.0;
  if (contrastRatio(hsl.withLightness(passes).toColor(), background) < ratio) {
    return hsl.withLightness(passes).toColor();
  }
  for (var step = 0; step < 24; step++) {
    final middle = (fails + passes) / 2;
    if (contrastRatio(hsl.withLightness(middle).toColor(), background) >=
        ratio) {
      passes = middle;
    } else {
      fails = middle;
    }
  }
  return hsl.withLightness(passes).toColor();
}
