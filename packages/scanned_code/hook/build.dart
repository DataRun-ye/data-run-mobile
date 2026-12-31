// Compiles the vendored GS1 Barcode Syntax Engine into the native library the
// package's Dart code calls, the code asset `package:scanned_code/gs1encoders`.
// Flutter runs it for each Android ABI the app builds and for the host (Linux,
// for tests); the NDK is the app's (android/app/build.gradle.kts).
import 'dart:io';

import 'package:code_assets/code_assets.dart';
import 'package:hooks/hooks.dart';
import 'package:native_toolchain_c/native_toolchain_c.dart';

/// The engine's C library, as vendored (third_party/gs1-syntax-engine).
const _engine = 'third_party/gs1-syntax-engine/src/c-lib';

void main(List<String> args) async {
  await build(args, (input, output) async {
    final root = input.packageRoot.toFilePath();
    // Every linter, as the engine's own Makefile takes them.
    final linters =
        Directory('$root$_engine/syntax')
            .listSync()
            .map((file) => file.uri.pathSegments.last)
            .where((name) => name.startsWith('lint_') && name.endsWith('.c'))
            .map((name) => '$_engine/syntax/$name')
            .toList()
          ..sort();
    final android =
        input.config.buildCodeAssets &&
        input.config.code.targetOS == OS.android;
    await CBuilder.library(
      name: 'gs1encoders',
      assetName: 'gs1encoders',
      sources: [
        for (final unit in ['ai', 'dl', 'scandata', 'syn', 'gs1encoders'])
          '$_engine/$unit.c',
        '$_engine/syntax/gs1syntaxdictionary.c',
        ...linters,
      ],
      includes: [_engine, '$_engine/syntax'],
      // English linter messages: a refusal's reason is read from the
      // engine's message, which gives no error code.
      defines: {'GS1_LINTER_ERR_STR_EN': null},
      // Optimized, with the engine's assert() calls kept, as upstream
      // builds, tests and fuzzes it: a broken invariant stops the app, as a
      // fault would, instead of going on to corrupt memory unseen.
      // native_toolchain_c defines NDEBUG in a release build unless told not
      // to.
      buildMode: BuildMode.release,
      ndebugDefine: false,
      optimizationLevel: OptimizationLevel.o2,
      flags: [
        // Export only the engine's API (GS1_ENCODERS_API).
        '-fvisibility=hidden',
        // 16 KB pages, which Google Play requires of 64-bit libraries.
        // native_toolchain_c passes it too; kept here so the requirement
        // does not rest on a default.
        if (android) '-Wl,-z,max-page-size=16384',
      ],
    ).run(input: input, output: output);
  });
}
