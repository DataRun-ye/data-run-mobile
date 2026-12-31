import 'package:flutter/painting.dart';

/// A text scaler that scales a large size by less than a small one, as
/// Android 14 and later scale text (Flutter's SystemTextScaler): at 200 %,
/// Android 14's table for it (FontScaleConverterFactory), from sp to dp,
/// linear between its points and 1:1 from 100 sp.
class Android14At200 extends TextScaler {
  const Android14At200();

  static const _sp = [0.0, 8, 10, 12, 14, 18, 20, 24, 30, 100];
  static const _dp = [0.0, 16, 20, 24, 26, 30, 34, 36, 38, 100];

  @override
  double scale(double fontSize) {
    for (var i = 1; i < _sp.length; i++) {
      if (fontSize <= _sp[i]) {
        final t = (fontSize - _sp[i - 1]) / (_sp[i] - _sp[i - 1]);
        return _dp[i - 1] + t * (_dp[i] - _dp[i - 1]);
      }
    }
    return fontSize;
  }

  @override
  // ignore: deprecated_member_use
  double get textScaleFactor => 2;

  @override
  bool operator ==(Object other) => other is Android14At200;

  @override
  int get hashCode => (Android14At200).hashCode;

  @override
  String toString() => 'Android 14 at 200 %';
}
