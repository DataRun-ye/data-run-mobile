import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

/// Real fonts, for tests that measure what a phone paints. Flutter's test
/// font draws every glyph as a square one em wide, so a test in it measures
/// nothing a phone shows.
///
/// - Roboto, Android's interface font, and the Material icons, from the
///   Flutter SDK that runs the test;
/// - Noto Naskh Arabic, Android's Arabic interface font, from
///   `test/support/fonts/`: version 2.004, the files the Debian and Ubuntu
///   package `fonts-noto-core` (20201225) installs, under the SIL Open Font
///   License 1.1 in `test/support/fonts/OFL.txt`.
///
/// The app names Rubik, which it does not bundle, so a phone draws its text
/// in Roboto, and its Arabic in Noto Naskh Arabic. [withRealFonts] does the
/// same in a test.
const robotoFamily = 'Roboto';
const arabicFamily = 'Noto Naskh Arabic';

bool _loaded = false;

/// Loads the fonts once per test file; fails with what is missing.
Future<void> loadRealFonts() async {
  if (_loaded) return;
  final sdkFonts = '${_flutterRoot()}/bin/cache/artifacts/material_fonts';
  // Relative to the package root, where `flutter test` runs.
  const arabicFonts = 'test/support/fonts';
  await _load(robotoFamily, [
    '$sdkFonts/Roboto-Regular.ttf',
    '$sdkFonts/Roboto-Medium.ttf',
    '$sdkFonts/Roboto-Bold.ttf',
  ]);
  await _load('MaterialIcons', ['$sdkFonts/MaterialIcons-Regular.otf']);
  await _load(arabicFamily, [
    '$arabicFonts/NotoNaskhArabic-Regular.ttf',
    '$arabicFonts/NotoNaskhArabic-Bold.ttf',
  ]);
  _loaded = true;
}

/// [theme] with its text in Roboto, and Arabic in Noto Naskh Arabic, as a
/// phone draws the app's text.
ThemeData withRealFonts(ThemeData theme) {
  TextStyle? real(TextStyle? style) => style?.copyWith(
      fontFamily: robotoFamily, fontFamilyFallback: const [arabicFamily]);
  return theme.copyWith(
    textTheme: theme.textTheme
        .apply(fontFamily: robotoFamily, fontFamilyFallback: [arabicFamily]),
    primaryTextTheme: theme.primaryTextTheme
        .apply(fontFamily: robotoFamily, fontFamilyFallback: [arabicFamily]),
    dataTableTheme: theme.dataTableTheme.copyWith(
      dataTextStyle: real(theme.dataTableTheme.dataTextStyle),
      headingTextStyle: real(theme.dataTableTheme.headingTextStyle),
    ),
  );
}

/// The SDK running the test: `flutter test` sets FLUTTER_ROOT; else the
/// engine's test shell lies in `<root>/bin/cache/artifacts/engine/<os>/`.
String _flutterRoot() {
  final root = Platform.environment['FLUTTER_ROOT'];
  if (root != null && root.isNotEmpty) return root;
  return File(Platform.resolvedExecutable)
      .parent
      .parent
      .parent
      .parent
      .parent
      .parent
      .path;
}

Future<void> _load(String family, List<String> paths) async {
  final loader = FontLoader(family);
  for (final path in paths) {
    final file = File(path);
    if (!file.existsSync()) {
      throw StateError('$family: $path is missing. Roboto and the icons come '
          'with the Flutter SDK; Noto Naskh Arabic is in test/support/fonts, '
          'read from the package root.');
    }
    loader.addFont(Future.value(ByteData.sublistView(file.readAsBytesSync())));
  }
  await loader.load();
}
