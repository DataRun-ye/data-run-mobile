import 'package:datarunmobile/core/main_constants.dart';
import 'package:datarunmobile/core/user_session/preference.provider.dart';
import 'package:datarunmobile/main.dart' show App;
import 'package:flutter/material.dart';

/// The app's own theme, as `main.dart` builds it, in [brightness]: on the
/// seed a new install starts on (yellow) unless [seed] is given. A screen
/// tested in a plain `ThemeData()` hides what the person sees: a chip that
/// reads 12:1 there read 2.5:1 in the app.
ThemeData appTheme({
  Brightness brightness = Brightness.light,
  ColorSeed? seed,
}) =>
    const App().buildTheme(
      colorSeed:
          seed ?? ColorSeed.values[Preference.colorSeed.defaultValue! as int],
      base: brightness == Brightness.light
          ? ThemeData.light(useMaterial3: true)
          : ThemeData.dark(useMaterial3: true),
      platform: TargetPlatform.android,
      brightness: brightness,
    );
