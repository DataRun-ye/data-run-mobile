# Test strategy

Status: LIVING. Parts not yet built are marked **pending**.

Origin: adopted on 2026-12-30 as engineering's working policy. It comes from
an independent review of the scanned-code tests at
[`396cda6f`](https://github.com/DataRun-ye/data-run-mobile/commit/396cda6f5b0279db9d70b7e29c1d87e70c47497e)
and a sample of PRs [#42](https://github.com/DataRun-ye/data-run-mobile/pull/42),
[#46](https://github.com/DataRun-ye/data-run-mobile/pull/46),
[#48](https://github.com/DataRun-ye/data-run-mobile/pull/48) and
[#50](https://github.com/DataRun-ye/data-run-mobile/pull/50). The question it
answers is the owner's: would a professional engineer or test engineer accept
these tests? Each factual claim is marked **measured**, **read** or
**reasoned**.

Related: [08-validation-baseline.md](08-validation-baseline.md) (which checks
each kind of change runs).

## 1. Purpose and scope

The app is used in the field on Android phones, in Arabic and English. Tests
stop regressions in what a person sees and does, and in what a record stores
and sends. They are cheap enough to run on every change, and a correct
refactor does not break them.

The supported envelope (what the product promises, not a test matrix):

| Factor | Supported |
| --- | --- |
| Window | any window the app is given: phones in portrait, 360 dp and wider and 568 dp and taller (360 x 640 less the system bars); landscape; tablets; split screens. A window shorter than 568 dp does not overflow. The app locks no orientation, so all of these are reachable. (read) |
| Language | Arabic (right to left) and English (left to right) |
| Text size | 1.0 to 2.0; Android 14 and later scale large text less (the nonlinear curve) |
| Theme | light and dark |
| Input | touch, the on-screen keyboard (which takes height), TalkBack; on the Linux desktop build, mouse, wheel, trackpad and physical keys |

**Pending:** the scan screen's arrangement by window size (camera band and
list side by side in a wide, short window). Until it exists, that screen is
built for portrait.

## 2. Levels

Each claim lives at the lowest level that can show it failing.

| Level | What goes here | Tool | Runs | Budget per test |
| --- | --- | --- | --- | --- |
| Unit (pure Dart) | decision logic: parsing, totals, rules, and **layout and scroll decisions taken out of widgets as pure functions** | `package:test`, table-driven | every PR | < 10 ms |
| Widget | behaviour through the public surface: what is shown, what a tap does, what is saved, what reaches a platform channel | `flutter_test`, fakes at the platform boundary, a fake clock, in-memory drift | every PR | < 1 s |
| Golden | visual layout across the envelope: wrapping, clipping, covering, colour in both themes | `matchesGoldenFile`, real fonts vendored in the repo, Linux only, tagged `golden` | every PR (Linux) | < 0.5 s |
| Accessibility | tap targets, labels, contrast, semantics merging | `meetsGuideline(...)`, `getSemantics` | every PR, inside the widget tests | — |
| Device / integration | the real camera and ML Kit decode, tones and vibration, the keyboard, the system text scale, TalkBack; frame times | [`integration_test`](https://docs.flutter.dev/testing/integration-tests) on an Android emulator ([Gradle Managed Devices](https://developer.android.com/studio/test/gradle-managed-devices)); the Linux desktop build under Xvfb for pointer input; frame times in profile mode on a team test device, by hand | nightly and before a release; frame times by hand | minutes |

- No test runs on a personal or production device. Tests run on emulators,
  a team test device, or a device farm.
- An emulator stands in properly for the platform plumbing: channels, the
  keyboard and its insets, the system font scale through `SystemTextScaler`,
  TalkBack traversal (a manual pass plus
  [Accessibility Scanner](https://developer.android.com/guide/topics/ui/accessibility/testing)),
  and decoding through the emulator's virtual-scene camera, which takes
  imported images such as QR codes
  ([Android emulator camera](https://developer.android.com/studio/run/emulator-use-camera)).
  It does not stand in for performance on a real low-end phone, camera
  optics, or OEM quirks. (reasoned)
- A headless Linux `flutter test` run is a professional substitute for
  everything at the unit, widget and golden levels, Arabic shaping included,
  provided the fonts are vendored and goldens are made and compared on the
  same OS and Flutter version
  ([`matchesGoldenFile`](https://api.flutter.dev/flutter/flutter_test/matchesGoldenFile.html),
  "Including Fonts"). The Linux desktop integration run substitutes for
  mouse, wheel, trackpad and key input, never for Android-only behaviour.
  (reasoned)

The device level has one test so far:
[`integration_test/summary_scroll_perf_test.dart`](../../integration_test/summary_scroll_perf_test.dart),
driven by [`test_driver/perf_driver.dart`](../../test_driver/perf_driver.dart).
It records each frame's build and raster times while the form summary
scrolls, in profile mode, on a real phone.
[`integration_test/table_scroll_perf_app.dart`](../../integration_test/table_scroll_perf_app.dart)
is an app of the same kind for the records table and a repeat's table,
measured with fixed `adb` swipes. (read) The gate never runs either:
`flutter test` without paths reads only `test/` (Flutter 3.44.8,
`flutter_tools/lib/src/commands/test.dart`). (read)

They stay manual measurements on a team test device. They are not part of
the nightly emulator run, because frame times on an emulator say nothing
about a phone, and they never run on a personal or production device. The
test's header gives the reason in its DANGER note: when `flutter drive`
ends, it uninstalls the package it resolved before building, which in a
tree with no APK built yet is the production app's id, and the app's data
goes with it. It also gives the one safe way to run it: a distinct
application id, checked in the built APK before anything touches the
device.

**Pending:** goldens, the accessibility checks, and the nightly emulator and
Linux desktop runs. None exists yet. (measured: no test calls
`matchesGoldenFile` or `meetsGuideline`, and no workflow but the gate)

## 3. What a record stores and sends

§1 puts what a record stores and sends in scope. Five kinds of test guard
it, all under `test/`, so the gate runs them. (read; the test counts
measured on the gate's branch)

| What is guarded | Technique | Where |
| --- | --- | --- |
| A database an older app left | migration tests on schema fixtures: schema 3 as observed in production, 4 to 6 derived from it as those apps left it, 7 to 10 as the app created each, and the database app 6.1.2 wrote. Every upgrade to 11 keeps every value of the columns it keeps, runs a second time on the same file (a start killed before drift writes the new version), and leaves no free page; the 6.1.2 records are readable, and are sent or refused as the current app handles them. 42 tests | [`app_database_migration_test.dart`](../../test/dev/app_database_migration_test.dart), [`app_6_1_2_database_upgrade_test.dart`](../../test/dev/app_6_1_2_database_upgrade_test.dart), [`test/fixtures/database/`](../../test/fixtures/database/schema_v3.sql) |
| What the app reads from the server | contract tests on one sample answer per route: an unknown key, an unknown enum value and a missing optional field are tolerated; a bad row is skipped and its stored copy kept; and the route readers store what the former readers stored in every column a feature reads. 132 tests | [`test/datasource/readers/`](../../test/datasource/readers/route_contract.dart), samples in [`test/fixtures/server_answers/`](../../test/fixtures/README.md) |
| Forms as the server configures them | live-form fixtures, copied from a test tablet's database after a configuration sync, built and evaluated with repeat rows | [`live_form_fixture_smoke_test.dart`](../../test/dev/live_form_fixture_smoke_test.dart), [`test/fixtures/live_forms/`](../../test/fixtures/live_forms/manifest.json) |
| What a send does to a record | a fake server's answers: rows created, updated, rejected or left out, malformed summaries, final refusals. 25 tests | [`submission_upload_service_test.dart`](../../test/dev/submission_upload_service_test.dart), [`submission_refusal_test.dart`](../../test/dev/submission_refusal_test.dart) |
| What a move or a split never breaks | seeded scenario tests: 240 fixed seeds, each random records of every form shape and a random history against a simulated server (received, answer lost, cut off, refused, list syncs), then two to five steps, with the invariants checked after every step; one more test fails unless every risky path is reached a least number of times | [`record_placement_invariants_test.dart`](../../test/data/record_placement_invariants_test.dart) |

An upgrade through Play, over the installed release, is a manual smoke:
the signed bundle through Play's internal testing, which
[08-validation-baseline.md](08-validation-baseline.md#current-baseline)
records ("Release build and upgrade").

**Pending:** server answers recorded from a running server. The samples were
built from the deployed server's code (6.5.12) and its recorded goldens on
2026-12-21, while the lab was down
([fixtures README](../../test/fixtures/README.md)). (read)

## 4. Behaviour, not implementation

A test observes:

- text and icons as shown (`find.text`, `find.byTooltip`), semantics
  (`bySemanticsLabel`, `getSemantics`), and whether a control takes a tap
  (`hitTestable()`);
- what the record stores (the in-memory database) and what crosses a
  platform boundary (the fake camera, the mocked channels);
- user-visible geometry only through a small set of named matchers in
  `test/support/` (wholly visible in a region, not covered by, inside the
  screen), at the boundary configurations of §5.

A widget test does not read private render objects or their clippers,
`LayoutBuilder` constraints, layout ancestors or the font size of a span; raw
scroll offsets frame by frame, the frame on which something happens, or the
shape of a fling (those are Flutter's physics and scheduling). The one
exception: "the screen kept the person's scroll position", checked once, at
rest. Expected values are literals or come from the spec, never recomputed
with the production formula
([Software Engineering at Google, ch. 12, "Don't put logic in tests"](https://abseil.io/resources/swe-book/html/ch12.html#donapostrophet_put_logic_in_tests)).

Widgets are found by `Key`, semantics or visible text, never by layout widget
type. When the scan screen's `ListView` became a `CustomScrollView`
([`5036bdf0`](https://github.com/DataRun-ye/data-run-mobile/commit/5036bdf027de9e30144ce7c1d0458facbf950b01), on
`feat/scan-continuous`), the 30 test lines that found the list by its type
had to change: 29 in `continuous_scan_screen_test.dart` and 1 in
`record_scan_entry_test.dart`. (measured, from the commit's diff)

Sources:
[SWE at Google ch. 12, "Test via public APIs"](https://abseil.io/resources/swe-book/html/ch12.html#test_via_public_apis);
[Testing Library guiding principles](https://testing-library.com/docs/guiding-principles/);
[Test behavior, not implementation](https://testing.googleblog.com/2013/08/testing-on-toilet-test-behavior-not.html);
[Change-detector tests considered harmful](https://testing.googleblog.com/2015/01/testing-on-toilet-change-detector-tests.html).

## 5. Choosing configurations

The envelope's full product for one portrait screen is 3 heights x 2
languages x 4 text sizes x 2 themes x 3 keyboard states = 144
configurations. No test runs all of them. The configurations follow what the
claim depends on:

| Claim | Configurations | Technique |
| --- | --- | --- |
| Decision logic (room priority, scroll target, which part gives way) | every boundary, as table rows in a unit test | boundary values, equivalence partitions |
| Behaviour that does not depend on layout (accept, undo, refusal, save, signals) | one default: `ar`, 360 x 640, text 1.0, light | risk-based selection |
| Nothing overflows, everything is reachable | the worst case on each axis: the narrowest window (360 dp) and the shortest (a landscape phone, 360 dp less its system bars, about 300 dp (reasoned); a split screen can be shorter, and §12's short-window sheet is checked at 200 dp), linear text 2.0, the 330 dp keyboard where a field takes focus, in `ar` and in `en` (the English strings are wider) | worst-case dominance, per axis: a claim that gets harder as a factor grows (text size, the keyboard) or shrinks (the window's width or height) is checked at that factor's extreme. Linear 2.0 is at least as large as Android 14's 200 % at every font size ([`android_text_scale.dart`](https://github.com/DataRun-ye/data-run-mobile/blob/396cda6f5b0279db9d70b7e29c1d87e70c47497e/test/features/scanned_code/support/android_text_scale.dart#L11-L12), on the scan branch). It holds only for such claims, and only while the arrangement stays the same along the axis: where a width threshold switches the arrangement (an arrangement by window size, §1), the worst case of one arrangement says nothing about the other, and the pair either side of the threshold applies (next row) |
| A layout decision that flips at a threshold (the counter moves into the list; the sheet's actions scroll) | the two configurations either side of the threshold, the threshold taken from the unit table and asserted as a concrete outcome | boundary values |
| Visual layout | goldens, pairwise over screen state x window x language x text size x theme. With 9 states, 3 heights, 2 languages, 3 or 4 text sizes and 2 themes, 27 or 36 images cover every pair, against 324 or 432 for the full product (a greedy generator, measured) | 2-way combinatorial testing ([NIST SP 800-142](https://csrc.nist.gov/pubs/sp/800/142/final); [NIST ACTS](https://csrc.nist.gov/projects/automated-combinatorial-testing-for-software)) |
| Input kinds (finger, trackpad, wheel, keys, screen-reader scroll) | every kind, at one layout; `TargetPlatformVariant` only where the platform changes the behaviour | equivalence partitions |

NIST's empirical finding is that failures are triggered by the interaction of
only a few parameters, most often one or two. Pairwise coverage, plus the
worst case on each axis for claims that grow along it, is the established
middle ground between one configuration and all of them.

When a screen has an arrangement by window size, its threshold is a boundary
like any other: one window either side of it, plus a landscape phone and a
tablet window in the golden pairs.

The repository's UI checklist asks for "right to left plus one left-to-right
check" ([AGENTS.md](../../AGENTS.md), "UI changes"). Running every check in
both languages goes beyond that and is not required.

## 6. Goldens (pending)

- One golden suite per screen, under `test/goldens/`, tagged `golden`. Each
  image shows one named state at one configuration, and its file name says
  both (for example `scan_duplicate_ar_568_t2.0_dark.png`).
- Real fonts: Noto Naskh Arabic 2.004 is vendored in
  [`test/support/fonts/`](../../test/support/fonts/OFL.txt), under the SIL
  Open Font License 1.1, and
  [`real_fonts.dart`](../../test/support/real_fonts.dart) loads it from
  there; Roboto and the Material icons come with the Flutter SDK. (read)
- Goldens are made and compared on Linux with the pinned Flutter
  ([`.fvmrc`](../../.fvmrc), 3.44.8), the version the gate runs.
  When Flutter is upgraded, all goldens are made again in one commit and
  reviewed as images.
- The same run writes the screenshots the UI checklist asks a report to
  attach: 360 dp, light and dark, text 2.0.
- A golden is the oracle for "looks right". The person who approves a pull
  request approves the images it adds or changes, each seen next to the one
  it replaces; after that the image guards against regressions. It replaces
  geometry checks on glyph boxes, span font sizes and clip rectangles.

## 7. Determinism

- **Time:** production code reads time through an injected clock: a `now`
  parameter (as `ContinuousScanScreen` and `FormSummaryScreen` take), or
  [`package:clock`](https://pub.dev/packages/clock) with `withClock` in
  tests. At `396cda6f`, `lib/` reads `DateTime.now()` directly 59 times in 26
  files outside generated code. (measured)
- **No real waits:** `runAsync` only around real I/O (drift), awaiting the
  real future rather than a sleep. Fakes finish in fake time.
- **A condition, not a number of frames:** a shared `pumpUntil(condition,
  max:)` that fails with what it saw. A fixed frame loop is used only where
  "nothing moved in this frame" is itself the requirement.
- **Order independence:** the suite also runs in random order
  (`--test-randomize-ordering-seed=random`, §10), and a test restores any
  global state it changes (`S.load`, `Intl.defaultLocale`,
  `DExceptionReporter.instance`). **Pending:** the restoring. On `develop` at
  [`cf68e508`](https://github.com/DataRun-ye/data-run-mobile/commit/cf68e508565f364077da2121ad66ca443c3c9530), 36
  test files call `S.load(` or set `Intl.defaultLocale`, and 2 of them
  restore it in a tear-down. (measured)
- A flaky test is quarantined (tagged `flaky`, kept out of the gate) the day
  it is seen, and fixed at its root cause
  ([SWE at Google ch. 11](https://abseil.io/resources/swe-book/html/ch11.html#flaky_tests_are_expensive);
  [Fowler, "Eradicating Non-Determinism in Tests"](https://martinfowler.com/articles/nonDeterminism.html)).
  Whoever tags it opens an issue for it in the work tracker. The open issues
  are the quarantine, and the repository's maintainer owns it: a quarantined
  test is fixed or deleted, never left out of the gate for good.

## 8. Mutation checks

- Mutation testing measures whether tests catch faults
  ([State of Mutation Testing at Google](https://research.google/pubs/state-of-mutation-testing-at-google/)).
  Google runs it on diffs, on covered and non-trivial lines, and shows the
  surviving mutants in code review.
- Here, [`mutation_test`](https://pub.dev/packages/mutation_test) runs on the
  pure decision files (layout planners, scroll target, scan rules, number
  parsing) when a PR changes them. Their unit tests take milliseconds, so a
  run takes about a minute. (reasoned) Surviving mutants are listed in the PR
  and are killed or explained. **Pending:** until the pure files exist,
  mutation is done by hand in each review.
- Widgets are not mutated. A fix carries its red test, quoted in the commit,
  as the repository's [AGENTS.md](../../AGENTS.md) ("Tests") already asks.

## 9. File structure

- One file per behaviour area, a few hundred lines. A file past about 800
  lines is split. Group names follow the user-facing behaviour.
- Shared harnesses live in `test/support/` or the feature's `support/`, as
  top-level functions: opening a screen, a scan, a row's headline, switching
  the language and restoring it.
- Test bodies are straight-line Arrange-Act-Assert, with no branches on the
  configuration. A configuration that needs a different assertion is a
  different test with its own expected value.
- One reason to fail per test. A flow test (open, scan, undo, save) names the
  flow, and no layout assertions ride along on it.
- Probes and measurements are not tests. They live under `tool/`, or are
  tagged `probe` and kept out of the gate. They print nothing into the suite.
  At `396cda6f`, 14 test files print measurements. (measured)

## 10. The CI gate

- [`test.yml`](../../.github/workflows/test.yml) runs on every pull request,
  whatever its base, and on every push to `develop` and `main` (GitHub
  Actions, `ubuntu-24.04`, the Flutter version in [`.fvmrc`](../../.fvmrc)). Its
  steps (read):
  - `flutter pub get --enforce-lockfile`;
  - `flutter analyze --no-pub --no-fatal-infos`, then a check of its output.
    Errors and warnings fail the step through the analyzer's exit code. The
    check fails it on any info but four `sort_constructors_first` infos in
    two files the open scan branches change, and on output it cannot read.
    Once those branches merge, the four are fixed, and the flag and the
    check go;
  - `flutter test --no-pub --concurrency=$(nproc)`: every test under
    `test/`, goldens included once they exist.
- No test is tagged yet and the repository has no `dart_test.yaml`, so the
  gate runs every test, and the `probe` and `flaky` tags of §7 and §9 keep
  nothing out of it yet. (measured) The first pull request that tags a test
  declares its tags in `dart_test.yaml`, since the runner warns about a tag
  it does not know
  ([package:test 1.31.0, "Configuring Tags"](https://github.com/dart-lang/test/blob/021d056da4a63592371e84eb279f65881f42156c/pkgs/test/doc/configuration.md#configuring-tags)),
  and adds `--exclude-tags=probe,flaky` to the workflow's test step.
- **Budget: 10 minutes of wall time**
  ([Fowler, "Keep the Build Fast"](https://martinfowler.com/articles/continuousIntegration.html#build-fast)).
  The job's timeout, 15 minutes, only stops a hung run.
- **Pending:** the gate as a required check, a repository setting. `develop`
  and `main` have no branch protection, and the repository's one ruleset
  only stops the default branch being deleted, so a red run does not yet
  block a merge. (read, GitHub API, 2026-12-30)
- Coverage is a signal, not a target: a report of the lines no test runs
  points a review at untested code, and no threshold fails the gate, since
  a target rewards tests that run lines without checking them
  ([SWE at Google ch. 11, "A Note on Code Coverage"](https://abseil.io/resources/swe-book/html/ch11.html#a_note_on_code_coverage)).
  **Pending:** the gate makes no coverage report yet.
- **Pending, not enforced by the gate:** no single file over 60 s, and a
  test over 1 s tagged `slow` and justified. The gate's runner is the
  reference machine for both, not a laptop. On the development laptop, on
  `develop` at [`cf68e508`](https://github.com/DataRun-ye/data-run-mobile/commit/cf68e508565f364077da2121ad66ca443c3c9530) plus the gate, `--concurrency=4`: 205 files, 1,869
  tests, 178 s of wall time, 549 s of test time summed; 157 tests take over
  1 s, and none is tagged; the longest file,
  [`summary_state_column_test.dart`](../../test/features/form_summary/summary_state_column_test.dart),
  takes 46 s. (measured) A runner's cores can be slower than the laptop's, so
  that file can pass 60 s there. (reasoned)
- **Pending:** a nightly run: the emulator's integration tests, the Linux
  desktop input run, and the suite in random order (§7).
- Measured at `396cda6f` (the scan branch) on the development laptop,
  `--concurrency=4`:
  - the full suite: 213 files, 2,545 tests, 300 s of wall time, 692 s of
    test time summed;
  - `test/features/scanned_code`: 811 tests, 161 s;
  - `continuous_scan_screen_test.dart`: 306 tests, 159 s. It is the longest
    file and sets the folder's wall time: 12 % of the tests and 23 % of the
    test time.
- On the laptop, the suite fits the budget: 300 s at `396cda6f`, 178 s on
  the gate's branch. (measured, laptop) On the gate's runner, the pull
  request's first run took **[runner time: to be filled from the first
  run]**. The scan file's growth (155 s to 289 s in one day, on the local O2
  work) is the trend to reverse. (measured; the 289 s read from a run log)

## 11. Would a professional engineer or test engineer accept this test?

A test is accepted when every answer is yes:

1. Its name states one behaviour that a person or a caller can observe.
2. It survives a correct refactor: privates renamed, the list widget
   swapped, an animation curve changed.
3. It has one reason to fail, and its failure message shows the expected and
   the actual values without reading the test.
4. Its expected values are literals or come from the spec; none is
   recomputed with the production formula.
5. It sits at the lowest level that can show the fault (§2), and its
   configurations follow §5.
6. It is deterministic (§7) and within the budget (§10).
7. It was seen failing for the right reason.
8. It is not a probe and not a duplicate: no other test fails for the same
   fault in the same way.

## 12. The continuous scan screen's tests (pending)

Measured at `396cda6f`:
[`continuous_scan_screen_test.dart`](https://github.com/DataRun-ye/data-run-mobile/blob/396cda6f5b0279db9d70b7e29c1d87e70c47497e/test/features/scanned_code/continuous_scan_screen_test.dart)
has 3,128 lines and 55 `testWidgets` calls, which expand to 306 tests and
take 155.5 s. 35 single tests (the flows) take 19.6 s; 20 matrix templates
expand to 271 tests and take 135.8 s.

| Now | Becomes |
| --- | --- |
| The flows (S0–S11, T1–T7), signals, double taps, leaving, failures | kept, in their own file, on the shared harness, with `meetsGuideline` checks added |
| Band and room arithmetic, checked through rects at 8–24 configurations per claim ([L1098-L1270](https://github.com/DataRun-ye/data-run-mobile/blob/396cda6f5b0279db9d70b7e29c1d87e70c47497e/test/features/scanned_code/continuous_scan_screen_test.dart#L1098-L1270) and [L1321-L1682](https://github.com/DataRun-ye/data-run-mobile/blob/396cda6f5b0279db9d70b7e29c1d87e70c47497e/test/features/scanned_code/continuous_scan_screen_test.dart#L1321-L1682), the group around the motion test below) | the band's plan taken out of [`_BandLayout.performLayout`](https://github.com/DataRun-ye/data-run-mobile/blob/396cda6f5b0279db9d70b7e29c1d87e70c47497e/lib/features/scanned_code/presentation/continuous_scan_screen.dart#L1013-L1078) as a pure function, table-tested; 2–4 wiring tests; goldens |
| Strip, counter and headline typography: glyph boxes, span sizes, `TextPainter` oracles ([L697-L1034](https://github.com/DataRun-ye/data-run-mobile/blob/396cda6f5b0279db9d70b7e29c1d87e70c47497e/test/features/scanned_code/continuous_scan_screen_test.dart#L697-L1034)) | the `WholeWordsText` and `CodeTexts` component tests at boundary widths; goldens |
| The 200 ms motion's frame windows ([L1272-L1319](https://github.com/DataRun-ye/data-run-mobile/blob/396cda6f5b0279db9d70b7e29c1d87e70c47497e/test/features/scanned_code/continuous_scan_screen_test.dart#L1272-L1319)) | one "no jump" test: where it was on the first frame, where it goes on the last, monotone in between |
| Goal-physics tests ([L1759-L1897](https://github.com/DataRun-ye/data-run-mobile/blob/396cda6f5b0279db9d70b7e29c1d87e70c47497e/test/features/scanned_code/continuous_scan_screen_test.dart#L1759-L1897)) | removed with the physics they test |
| Who has the list, per input, frame by frame, with flings ([L1899-L2186](https://github.com/DataRun-ye/data-run-mobile/blob/396cda6f5b0279db9d70b7e29c1d87e70c47497e/test/features/scanned_code/continuous_scan_screen_test.dart#L1899-L2186)) | a pure rule (a pointer down or a scroll the person started means the person has the list), table-tested; one widget test per input kind at one layout, asserting where the list rests |
| The row sheet at 24 configurations, recomputing its fit ([L2368-L2614](https://github.com/DataRun-ye/data-run-mobile/blob/396cda6f5b0279db9d70b7e29c1d87e70c47497e/test/features/scanned_code/continuous_scan_screen_test.dart#L2368-L2614)) | the sheet's scroll decision ([`_scrolling`](https://github.com/DataRun-ye/data-run-mobile/blob/396cda6f5b0279db9d70b7e29c1d87e70c47497e/lib/features/scanned_code/presentation/scanned_row_sheet.dart#L191-L199)) as a pure function, table-tested; 3 concrete configurations; one semantics test |
| The short-window sheet, 32 configurations ([L2616-L2720](https://github.com/DataRun-ye/data-run-mobile/blob/396cda6f5b0279db9d70b7e29c1d87e70c47497e/test/features/scanned_code/continuous_scan_screen_test.dart#L2616-L2720)) | 200 dp at text 2.0, `ar` and `en`, a bale and a net: 4 tests |
| The same "reveal" arithmetic in the screen and the sheet ([screen](https://github.com/DataRun-ye/data-run-mobile/blob/396cda6f5b0279db9d70b7e29c1d87e70c47497e/lib/features/scanned_code/presentation/continuous_scan_screen.dart#L394-L401), [sheet](https://github.com/DataRun-ye/data-run-mobile/blob/396cda6f5b0279db9d70b7e29c1d87e70c47497e/lib/features/scanned_code/presentation/scanned_row_sheet.dart#L221-L225)) | one reveal function, table-tested |

Expected (reasoned): about 60 widget tests, about 80 unit table rows and 27–36
goldens, in place of 306 widget tests: about 30–40 s in place of 155 s. The
layout is then checked visually across the envelope, dark theme included,
for the first time.

Why the tests kept growing (reasoned): the screen's decisions are
inequalities over measured heights, inside a custom layout delegate, a room
animation and a bring-into-view routine, so they could be observed only
through rendering. Each review sampled the envelope, found a configuration
where an inequality flipped, and added it to the matrix: the matrix tested
arithmetic by sampling. As pure functions tested at their boundaries, the
arithmetic is covered once, and a new finding becomes a new table row, not a
new matrix.
