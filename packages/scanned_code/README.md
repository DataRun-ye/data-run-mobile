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
library (`-O2`) with the engine's `assert()` calls kept (`NDEBUG` not
defined), as upstream builds, tests and fuzzes it: a broken invariant stops
the app as a fault would, rather than corrupting memory unseen. It exports
only the engine's API (`-fvisibility=hidden`), keeps the linters' messages in
English (`GS1_LINTER_ERR_STR_EN`), and on Android aligns it to 16 KB pages
(`-Wl,-z,max-page-size=16384`), as Google Play requires of 64-bit libraries. A C compiler is all it needs: on Linux, clang or gcc.

## Reading codes

`package:scanned_code/scanned_code.dart` gives `ScannedCodeReader`, which
reads a value into a `CodeReading`: `CodeRead` with its `NormalizedCode`,
`CodeRefused` with its `CodeProblem`, or `EngineUnavailable`.

- `readScan(ScannedSymbol)`: one symbol as the camera library returns it, a
  `Symbology` (Code 128, Data Matrix) and its raw value. A GS1 DataMatrix
  comes with a leading GS, which is dropped after `]d2`; a GS1-128 comes with
  `]C1`; a DataMatrix holding a Digital Link URI is read as one. A symbol
  without FNC1 holds no GS1 data.
- `readSymbol(ScannedSymbol)`: one symbol alone, for a label of more than
  one: its element strings checked but for their associations
  (`SymbolRead`), or `NotGs1Symbol` for a symbol without FNC1, or its
  refusal.
- `readLabel(List<ScannedSymbol>)`: a label's symbols joined and checked as
  one code. A bale's label is two symbols, its SSCC `(00)` and its content
  `(02)…(37)`, valid only together; an AI two symbols hold with other data
  is REPEATED_AI.
- `readTyped(String)`: a code typed from a label's printed text, element
  strings in brackets in any order, every space left out (labels print
  spaces in the text). It is split, sorted and then read as a stored value
  is, so it gets the reason a stored value gets.
- `readStored(String)`: a stored value, read as data-run-api's upload check
  reads it: it must already be normalized.

A normalized code is the element strings in printed form, sorted by AI, each
AI once (an AI a symbol repeats with the same data is kept once), e.g.
`(01)06973325391877(10)YE522545(11)251200(21)032561AD7`; a scanned and a
typed code are the same. A date stays as printed: day `00` is the month's
last day, and showing or comparing dates is the app's job. A refusal's
`CodeProblemReason` has the server's stable name, so the phone and an upload
give the same reason; the shared vectors (`test/fixtures/scanned_code/` at
the app's root) hold both to it.

The engine loads on the first read, or on `loadEngine()`, once per isolate,
and each isolate has its own instance. If its library cannot load, or the
engine fails its check on loading, every read returns `EngineUnavailable`:
typed entry goes through the same engine. No read throws for it.

The rules the engine's use needs (from the engine spike, data-run-api
`docs/features/scanned-code/research/2026-12-28-gs1-engine-ffi-spike.md`)
are kept in `lib/src/engine/gs1_engine.dart`: each result copied out at
once, the error read first, every option set on every call, one instance per
isolate. The engine gives no error code, so a refusal's reason is read from
its English message (`lib/src/engine/engine_message.dart`). Every message of
the vendored release is decided there as data-run-api's `EngineRefusals`
decides it: a linter's message not known reading as BAD_VALUE, any other
as NOT_ELEMENT_STRINGS; `test/features/scanned_code/engine_messages_test.dart`
reads the vendored `tr_EN.h` and linter table and fails on a message a new
release adds or changes. Every AI of GS1's Syntax Dictionary, as the engine
embeds it, is read, as the server reads it; an AI the dictionary does not
hold is UNKNOWN_AI, quoted at most four digits, as the server quotes it.

## The field's check

`ScannedCodeCheck.problemOf(code, accepts:, gtins:)` judges a read code
against its field's settings, as data-run-api's `ScannedCodeCheck` does on
upload: the code must name one thing (`NO_INSTANCE`: an SSCC `(00)`, or a
GTIN `(01)` with a serial `(21)`), of a level in `accepts` (empty: both),
and, when `gtins` is given, carry one of them in `(01)` or `(02)`; an SSCC
alone names no product, so only its level applies. Reading the settings from
the form is the field's job.
