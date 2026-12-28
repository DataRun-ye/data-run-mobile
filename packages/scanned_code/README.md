# scanned_code

A scanned-code field's codes, read with GS1's Barcode Syntax Engine. The
design is data-run-api's `docs/features/scanned-code/` (decision D7 chose the
engine); its glossary's words name the code here.

## The engine

`third_party/gs1-syntax-engine/` holds the engine's C library, as GS1
publishes it:

- source: <https://github.com/gs1/gs1-syntax-engine>, tag `1.4.1`, commit
  `ec595ff68364dd0056abd3b89d087ff5fbc9bf8e` (2026-05-28), which embeds the
  GS1 Barcode Syntax Dictionary of 2026-01-27;
- licence: Apache-2.0, `third_party/gs1-syntax-engine/LICENSE`; the
  repository has no NOTICE file. The package's `LICENSE` puts that licence on
  the app's licence page as "GS1 Barcode Syntax Engine" (Flutter collects
  each package's `LICENSE` into the app's `NOTICES`, which `LicenseRegistry`
  reads);
- files: `LICENSE`, `CHANGES`, and the library's sources under `src/c-lib/`:
  `ai`, `dl`, `scandata`, `syn` and `gs1encoders` (`.c` and `.h`),
  `aitable.inc`, `debug.h`, `enc-private.h`, `tr.h`, `tr_EN.h`, and in
  `syntax/` the dictionary's `gs1syntaxdictionary.c`, its two headers and
  every `lint_*.c`. The engine's tests, fuzzers, other platforms' build files
  and the dictionary text file are left out: the AI table is compiled in.

Every file is byte for byte the tag's. To check it, or to move to a new
release, from the app's root and a clone of GS1's repository (`git diff`
then shows what changed):

```bash
C=<commit>; DEST=packages/scanned_code/third_party/gs1-syntax-engine
rm -rf $DEST && mkdir -p $DEST
git -C <clone> ls-tree -r --name-only $C src/c-lib \
  | grep -E '^src/c-lib/((ai|dl|scandata|syn|gs1encoders)\.(c|h)|aitable\.inc|debug\.h|enc-private\.h|tr\.h|tr_EN\.h|syntax/gs1syntaxdictionary\.(c|h)|syntax/gs1syntaxdictionary-utils\.h|syntax/lint_[^/]+\.c)$' \
  | xargs git -C <clone> archive $C LICENSE CHANGES | tar -x -C $DEST
```

## The build

`hook/build.dart` compiles the library with the app, through Dart's build
hooks (`native_toolchain_c`): for each Android ABI the app builds, with the
app's NDK, and for the host, so `flutter test` runs it. It builds a release
library (`-O2`, `NDEBUG` defined, so the engine's `assert()` calls never abort
the app), exports only the engine's API (`-fvisibility=hidden`), keeps the
linters' messages in English (`GS1_LINTER_ERR_STR_EN`), and on Android aligns
it to 16 KB pages (`-Wl,-z,max-page-size=16384`), as Google Play requires of
64-bit libraries. A C compiler is all it needs: on Linux, clang or gcc.
