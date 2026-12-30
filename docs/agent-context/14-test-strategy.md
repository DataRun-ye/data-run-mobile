# Test strategy

Status: LIVING. §1 to §11 are policy: how a test is written, chosen and
run. What exists today and what is pending is stated once, in §12. §13 is
the planned rework of the scan screen's tests, from its measured baseline.

Origin: adopted on 2026-12-30 as engineering's working policy. It comes from
an independent review of the scanned-code tests at
[`396cda6f`](https://github.com/DataRun-ye/data-run-mobile/commit/396cda6f5b0279db9d70b7e29c1d87e70c47497e)
and a sample of PRs [#42](https://github.com/DataRun-ye/data-run-mobile/pull/42),
[#46](https://github.com/DataRun-ye/data-run-mobile/pull/46),
[#48](https://github.com/DataRun-ye/data-run-mobile/pull/48) and
[#50](https://github.com/DataRun-ye/data-run-mobile/pull/50). The question it
answers is the owner's: would a professional engineer or test engineer accept
these tests? Each factual claim is marked **measured**, **read** or
**reasoned**, and a measured number names its commit and machine.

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
| Window | any window Android gives the app, down to the floor below: phones in portrait and landscape, tablets, split screens. In each, nothing overflows and everything stays reachable. |
| Language | Arabic (right to left) and English (left to right) |
| Text size | 1.0 to 2.0. Android 14 and later scale large text less than small text ([Android 14, "Non-linear font scaling to 200%"](https://developer.android.com/about/versions/14/features#non-linear-font-scaling)) |
| Theme | light and dark |
| Input | touch, the on-screen keyboard (which takes height), TalkBack; on the Linux desktop build, mouse, wheel, trackpad and physical keys |

**Open decision: the window's floor, on each axis.** The manifest locks no
orientation and declares no minimum window (no `screenOrientation`, no
`<layout>`), so Android can give the app any window (read:
[`AndroidManifest.xml`](../../android/app/src/main/AndroidManifest.xml)).
Some are narrower or shorter than a phone in portrait: a side-by-side split
on a landscape phone is about 310 to 320 dp wide, a landscape phone's window
is about 300 dp tall, and Android's default minimum for a resizable window
is about 220 dp (reasoned; the last from AOSP, not verified here). Until a
floor is set, no configuration is "the worst case". The floor is decided in
the scan screen's arrangement-by-window-size step: either the manifest
declares a minimum window (`<layout android:minWidth android:minHeight>`),
or the app is tested down to the platform's minimum. Meanwhile §5 names the
extremes to check.

## 2. Levels

Each claim lives at the lowest level that can show it failing.

| Level | What goes here | Tool | Runs | Budget per test |
| --- | --- | --- | --- | --- |
| Unit (pure Dart) | decision logic: parsing, totals, rules, and **layout and scroll decisions taken out of widgets as pure functions** | `package:test`, table-driven | every PR | < 10 ms |
| Widget | behaviour through the public surface: what is shown, what a tap does, what is saved, what reaches a platform channel | `flutter_test`, fakes at the platform boundary, a fake clock, in-memory drift | every PR | < 1 s |
| Golden | visual layout: wrapping, clipping, covering, colour in both themes | `matchesGoldenFile`, pinned real fonts, Linux only, tagged `golden` | every PR | < 0.5 s |
| Accessibility | tap targets, labels, contrast, semantics merging | `meetsGuideline(...)`, `getSemantics` | every PR, inside the widget tests | — |
| Device / integration | the real camera and ML Kit decode, tones and vibration, the keyboard, the system text scale, TalkBack | [`integration_test`](https://docs.flutter.dev/testing/integration-tests) on an Android emulator ([Gradle Managed Devices](https://developer.android.com/studio/test/gradle-managed-devices)); the Linux desktop build under Xvfb for pointer input | nightly and before a release | minutes |

- No test runs on a personal or production device. Device tests run on
  emulators, a team test device, or a device farm.
- Frame times are measured by hand, in profile mode, on a team test device,
  never on an emulator, whose frame times do not predict a low-end phone's
  (reasoned).
- A `flutter drive` run installs only a build with a distinct application
  id, checked in the built APK before anything touches the device. When
  `flutter drive` ends, it uninstalls the package it resolved before
  building, which in a tree with no APK built yet is the production app's
  id, and the app's data goes with it (read: the DANGER note in
  [`summary_scroll_perf_test.dart`](../../integration_test/summary_scroll_perf_test.dart)).
- An emulator stands in for the platform plumbing: channels, the keyboard
  and its insets, the system font scale through `SystemTextScaler`,
  TalkBack traversal (a manual pass plus
  [Accessibility Scanner](https://developer.android.com/guide/topics/ui/accessibility/testing)),
  and decoding through the emulator's virtual-scene camera, which takes
  imported images such as QR codes
  ([Android emulator camera](https://developer.android.com/studio/run/emulator-use-camera)).
  It does not stand in for performance on a real low-end phone, camera
  optics, or OEM quirks. (reasoned)
- A headless Linux `flutter test` run substitutes for everything at the
  unit, widget and golden levels, Arabic shaping included, provided the
  fonts are vendored or come with the pinned SDK, and goldens are made and
  compared on the same OS and Flutter version
  ([`matchesGoldenFile`](https://api.flutter.dev/flutter/flutter_test/matchesGoldenFile.html),
  "Including Fonts"). The Linux desktop integration run substitutes for
  mouse, wheel, trackpad and key input, never for Android-only behaviour.
  (reasoned)

## 3. What a record stores and sends

§1 puts what a record stores and sends in scope. Each concern has its
technique:

| Concern | Technique |
| --- | --- |
| A database an older app left | migration tests on one schema fixture per schema a phone can hold: as observed in production where a copy exists, else derived from one or as that app created it. Every upgrade to the current schema keeps every value of the columns it keeps, runs a second time on the same file (a start killed before drift writes the new version), and leaves no free page. |
| What the app reads from the server | contract tests on one sample answer per route, recorded from a running server: an unknown key, an unknown enum value and a missing optional field are tolerated; a bad row is skipped and its stored copy kept; a new reader stores what the one it replaces stored, in every column a feature reads. |
| What the app sends | the request a send makes, its route and its body field by field, checked against a sample of a request the server accepts. |
| What a send does to a record | a fake server's answers: rows created, updated, rejected or left out, malformed summaries, final refusals. |
| Forms as the server configures them | dated live-form fixtures, copied from a test device's database after a configuration sync, built and evaluated with repeat rows. |
| What a move or a split never breaks | seeded scenario tests: fixed seeds, random records and histories against a simulated server, the invariants checked after every step, and a check that each risky path is reached a least number of times. |

An upgrade through Play, over the installed release, is a manual smoke:
the signed bundle through Play's internal testing, which
[08-validation-baseline.md](08-validation-baseline.md#current-baseline)
records ("Release build and upgrade").

## 4. Behaviour, not implementation

A test observes:

- text and icons as shown (`find.text`, `find.byTooltip`), semantics
  (`bySemanticsLabel`, `getSemantics`), and whether a control takes a tap
  (`hitTestable()`);
- what the record stores (the in-memory database) and what crosses a
  platform boundary (the fake camera, the mocked channels);
- user-visible geometry only through named matchers kept in
  `test/support/` (wholly visible in a region, not covered by, inside the
  window), at the configurations of §5.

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

No test runs every configuration. The scan tests' factors at `396cda6f`
show the size: 3 windows 360 dp wide (568, 640 and 780 dp tall) x 2
languages x 4 text sizes (linear 1.0, 1.3 and 2.0, and Android 14's 200 %)
x 2 themes x 3 keyboard states (none, 280 dp, 330 dp) = 144
configurations, all in portrait (read). The configurations follow what the
claim depends on:

| Claim | Configurations | Technique |
| --- | --- | --- |
| Decision logic (room priority, scroll target, which part gives way) | every boundary, as table rows in a unit test | boundary values, equivalence partitions |
| Behaviour that does not depend on layout (accept, undo, refusal, save, signals) | one default: `ar`, the 568 dp window (360 x 568 dp), text 1.0, light | risk-based selection |
| Nothing overflows, everything is reachable | the extremes below, combined where they can occur together | worst-case dominance, per axis: a claim that gets harder as a factor grows (text size, the keyboard) or shrinks (the window's width or height) is checked at that factor's extreme. Linear 2.0 is at least as large as Android 14's 200 % at every font size (read: [`android_text_scale.dart`](https://github.com/DataRun-ye/data-run-mobile/blob/396cda6f5b0279db9d70b7e29c1d87e70c47497e/test/features/scanned_code/support/android_text_scale.dart#L11-L12), on the scan branch). Dominance holds only while the arrangement stays the same along the axis (next row) |
| A layout decision that flips at a threshold on any axis or on several (the counter moves into the list; the sheet's actions scroll; an arrangement for a wide, short window) | the two configurations either side of the threshold, on each axis the threshold reads; the threshold taken from the unit table and asserted as a concrete outcome. The extreme of one arrangement says nothing about the other | boundary values |
| Visual layout | goldens, pairwise over screen state x window x language x text size x theme; once a screen arranges by window size, the windows include each side of its threshold, a landscape phone and a tablet. With, say, 9 screen states, 3 windows, 2 languages, 3 or 4 text sizes and 2 themes, 27 or 36 images cover every pair, against 324 or 432 for the full product (measured with a greedy generator; 27 and 36 are also the least possible, 9 times the next largest factor) | 2-way combinatorial testing ([NIST SP 800-142](https://csrc.nist.gov/pubs/sp/800/142/final); [NIST ACTS](https://csrc.nist.gov/projects/automated-combinatorial-testing-for-software)) |
| Input kinds (finger, trackpad, wheel, keys, screen-reader scroll) | every kind, at one layout; `TargetPlatformVariant` only where the platform changes the behaviour | equivalence partitions |

The extremes to check, until §1's floor is decided (§12 says which tests
reach today):

- width: 360 dp, the narrow case the UI checklist names
  ([AGENTS.md](../../AGENTS.md), "UI changes");
- height: the 568 dp window (a 360 x 640 dp phone less its status and
  navigation bars); a landscape phone's window, about 300 dp (reasoned);
  200 dp for a sheet in a short window;
- text: linear 2.0;
- the keyboard: 330 dp, the tallest the tests use. It is a chosen value,
  not a keyboard measured on a phone (read: no test or commit gives a
  source).

They combine in one configuration where they can occur together: 360 dp
wide with the 568 dp window, text 2.0 and, where a field takes focus, the
330 dp keyboard; a short window with text 2.0 and no keyboard, because a
330 dp keyboard cannot sit in a 300 dp window. A keyboard extreme combines
only with a height where the keyboard fits with room above it. Each such
configuration runs in `ar` and in `en`, because which language is wider
differs from string to string (reasoned).

NIST's empirical finding is that failures are triggered by the interaction of
only a few parameters, most often one or two. Pairwise coverage, plus each
axis's extreme for claims that grow along it, is the established middle
ground between one configuration and all of them.

The repository's UI checklist asks for "right to left plus one left-to-right
check" ([AGENTS.md](../../AGENTS.md), "UI changes"). The extremes above go
beyond that; no other check has to run in both languages.

## 6. Goldens

- One golden suite per screen, under `test/goldens/`, tagged `golden`. Each
  image shows one named state at one configuration, and its file name says
  both (for example `scan_duplicate_ar_568_t2.0_dark.png`).
- They render with pinned fonts, never the machine's: Noto Naskh Arabic
  from the repository, Roboto and the Material icons from the pinned
  Flutter SDK.
- They are made and compared on Linux with the pinned Flutter
  ([`.fvmrc`](../../.fvmrc)). The gate's runner (`ubuntu-24.04`) is the
  reference machine: an image made on another machine stands only once the
  gate passes on it. When Flutter is upgraded, all goldens are made again
  in one commit and reviewed as images.
- The same run writes the screenshots the UI checklist asks a report to
  attach: 360 dp, light and dark, text 2.0.
- A golden is the oracle for "looks right". The person who approves a pull
  request approves the images it adds or changes, each seen next to the one
  it replaces; after that the image guards against regressions. It replaces
  geometry checks on glyph boxes, span font sizes and clip rectangles.

## 7. Determinism

- **Time:** production code reads time through an injected clock: a `now`
  parameter, or [`package:clock`](https://pub.dev/packages/clock) with
  `withClock` in tests.
- **No real waits:** `runAsync` only around real I/O (drift), awaiting the
  real future rather than a sleep. Fakes finish in fake time.
- **A condition, not a number of frames:** a test waits through a shared
  `pumpUntil(condition, max:)` that fails with what it saw. A fixed frame
  loop is used only where "nothing moved in this frame" is itself the
  requirement.
- **Order independence:** each test passes alone and in any order. A test
  restores any global state it changes (`S.load`, `Intl.defaultLocale`,
  `DExceptionReporter.instance`), through the shared harness that switches
  the language (§9). The nightly run (§10) runs the suite in random order
  (`--test-randomize-ordering-seed=random`).
- **Flaky tests:** a flaky test is quarantined (tagged `flaky`, kept out of
  the gate) the day it is seen, and fixed at its root cause
  ([SWE at Google ch. 11](https://abseil.io/resources/swe-book/html/ch11.html#flaky_tests_are_expensive);
  [Fowler, "Eradicating Non-Determinism in Tests"](https://martinfowler.com/articles/nonDeterminism.html)).
  Whoever tags it opens an issue for it in the work tracker,
  [DataRun-ye/datarun-work](https://github.com/DataRun-ye/datarun-work)
  (private). The open issues are the quarantine, and the repository's
  maintainer owns it: a quarantined test is fixed or deleted, never left
  out of the gate for good.

## 8. Mutation checks

- Mutation testing measures whether tests catch faults
  ([State of Mutation Testing at Google](https://research.google/pubs/state-of-mutation-testing-at-google/)).
  Google runs it on diffs, on covered and non-trivial lines, and shows the
  surviving mutants in code review.
- Here, [`mutation_test`](https://pub.dev/packages/mutation_test) runs on the
  pure decision files (layout planners, scroll target, scan rules, number
  parsing) when a PR changes them. Their unit tests take milliseconds, so a
  run takes about a minute (reasoned). Surviving mutants are listed in the
  PR and are killed or explained. A decision not yet taken out as a pure
  function is mutated by hand in review.
- Widgets are not mutated. A fix carries its red test, quoted in the commit,
  as the repository's [AGENTS.md](../../AGENTS.md) ("Tests") already asks.

## 9. File structure

- One file per behaviour area, a few hundred lines. A file past about 800
  lines is split. Group names follow the user-facing behaviour.
- Shared harnesses live in `test/support/` or the feature's `support/`, as
  top-level functions: opening a screen, a scan, a row's headline,
  switching the language and restoring it.
- Test bodies are straight-line Arrange-Act-Assert, with no branches on the
  configuration. A configuration that needs a different assertion is a
  different test with its own expected value.
- One reason to fail per test. A flow test (open, scan, undo, save) names the
  flow, and no layout assertions ride along on it.
- Probes and measurements are not tests. They live under `tool/`, or are
  tagged `probe` and kept out of the gate, and they print nothing into the
  suite.

## 10. The CI gate

- [`test.yml`](../../.github/workflows/test.yml) runs on every pull request,
  whatever its base, and on every push to `develop` and `main` (GitHub
  Actions, `ubuntu-24.04`, the Flutter version in [`.fvmrc`](../../.fvmrc)).
  Its steps (read):
  - check the system SQLite: the database tests load the system's
    `libsqlite3` through `package:sqlite3`, so the step installs
    `libsqlite3-dev` if the image lacks it;
  - `flutter pub get --enforce-lockfile`;
  - `flutter analyze --no-pub --no-fatal-infos`, then a check of its output.
    Errors and warnings fail the step through the analyzer's exit code. The
    check fails it on any info but four `sort_constructors_first` infos in
    two files the open scan branches change, and on output it cannot read.
    Once those branches merge, the four are fixed, and the flag and the
    check go;
  - the tests in three parts that run at once, each a job of its own:
    `flutter test --no-pub --concurrency=$(nproc) --total-shards=3
    --shard-index=N`. Each part loads every file under `test/` and runs one
    unbroken third of each file's tests, by position
    ([test_core 0.6.17, `_shardSuite`](https://github.com/dart-lang/test/blob/021d056da4a63592371e84eb279f65881f42156c/pkgs/test_core/lib/src/runner.dart#L488-L511)),
    so a test that leans on an earlier test's state fails there;
  - `analyze and test`, the check `develop` and `main` require: it passes
    only when the analysis and every part passed. It runs even when a part
    failed or was cancelled, and then fails, because a required check that
    was skipped counts as passed
    ([GitHub, "Handling skipped but required checks"](https://docs.github.com/en/repositories/configuring-branches-and-merges-in-your-repository/managing-protected-branches/troubleshooting-required-status-checks#handling-skipped-but-required-checks)).
- Tests tagged `probe` or `flaky` stay out of the gate. The first pull
  request that tags a test declares its tags in `dart_test.yaml`, since the
  runner warns about a tag it does not know
  ([package:test 1.31.0, "Configuring Tags"](https://github.com/dart-lang/test/blob/021d056da4a63592371e84eb279f65881f42156c/pkgs/test/doc/configuration.md#configuring-tags)),
  and adds `--exclude-tags=probe,flaky` to the test step.
- **Budget: 10 minutes of a run's wall time**, from its first job's start
  to its last job's end, set-up and cache save included
  ([Fowler, "Keep the Build Fast"](https://martinfowler.com/articles/continuousIntegration.html#build-fast)).
  Each job's timeout, 15 minutes, only stops a hung run. No single file
  takes over 60 s, and a test over 1 s is tagged `slow` and justified. The
  gate's runner is the reference machine for all three, not a laptop.
- The gate is a required check on `develop` and `main`: a red run blocks a
  merge.
- Coverage is a signal, not a target: a report of the lines no test runs
  points a review at untested code, and no threshold fails the gate, since
  a target rewards tests that run lines without checking them
  ([SWE at Google ch. 11, "A Note on Code Coverage"](https://abseil.io/resources/swe-book/html/ch11.html#a_note_on_code_coverage)).
- A nightly run holds the emulator's integration tests, the Linux desktop
  input run, and the suite in random order.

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

## 12. Current state

Measured (or read, where marked) on `develop` at
[`77cd9c1a`](https://github.com/DataRun-ye/data-run-mobile/commit/77cd9c1a36117fb173a534fd58d7d8296c5edcb7)
unless a row names another commit: files and lines by `git grep` and
`wc -l`, test counts from the gate's run there.

| § | Today | Pending |
| --- | --- | --- |
| 1 | No floor: the manifest declares no minimum window and locks no orientation (read). The scan screen has no arrangement by window size: no orientation or width threshold in `lib/features/scanned_code/` (read, at the scan branch's tip [`f7a121f4`](https://github.com/DataRun-ye/data-run-mobile/commit/f7a121f4201627f3310a2761393168d15b0b5fdd)). | The floor, decided in the scan screen's arrangement-by-window-size step; that arrangement. |
| 2 | Unit and widget tests: 205 files, 1,869 tests, all under `test/`. The device level is two profile-mode measurements run by hand: [`summary_scroll_perf_test.dart`](../../integration_test/summary_scroll_perf_test.dart) (driven by [`perf_driver.dart`](../../test_driver/perf_driver.dart)) and [`table_scroll_perf_app.dart`](../../integration_test/table_scroll_perf_app.dart). The gate runs neither: `flutter test` without paths reads only `test/` (read: Flutter 3.44.8, `flutter_tools/lib/src/commands/test.dart`). | Goldens and accessibility checks: no test calls `matchesGoldenFile` or `meetsGuideline`. The nightly emulator and Linux desktop runs: `test.yml` is the only workflow. |
| 3 | Migrations, 42 tests: [`app_database_migration_test.dart`](../../test/dev/app_database_migration_test.dart), [`app_6_1_2_database_upgrade_test.dart`](../../test/dev/app_6_1_2_database_upgrade_test.dart), fixtures in [`test/fixtures/database/`](../../test/fixtures/database/schema_v3.sql): schema 3 as observed in production, 4 to 6 derived from it, 7 to 10 as the app created each, and the database app 6.1.2 wrote. Values kept, and a second run, from each; no free page left, checked from schemas 3, 7 and 10 only ([L386-L408](../../test/dev/app_database_migration_test.dart#L386-L408)). | The free-page check from the other schemas. |
| 3 | Route readers, 132 tests ([`test/datasource/readers/`](../../test/datasource/readers/route_contract.dart)), on samples in [`test/fixtures/server_answers/`](../../test/fixtures/README.md) built from the deployed server's code (6.5.12) and its recorded goldens on 2026-12-21, while the lab was down (read: the fixtures README). | Answers recorded from a running server. |
| 3 | What a send carries, checked against the app's own expectation: the upload test at [`submission_upload_service_test.dart` L87](../../test/dev/submission_upload_service_test.dart#L87) (finalized records only, to the bulk route; each repeat row's id and parent links persisted and sent); [`reference_upload_payload_builder_test.dart`](../../test/features/data_instance/reference_upload_payload_builder_test.dart), 7 tests (the list entries a record picks sent as definitions, once each, from the record's place only; a malformed id, or a record that cannot be built, stopped before the request); [`reference_definition_sent_test.dart`](../../test/data/reference_definition_sent_test.dart), 3 tests (each defined entry dated before the request, the date kept through a cut-off, lost or refused send). What a send does: [`submission_upload_service_test.dart`](../../test/dev/submission_upload_service_test.dart) and [`submission_refusal_test.dart`](../../test/dev/submission_refusal_test.dart), 25 tests. | A sample of a request the server accepts: the server samples are answers only. |
| 3 | Live forms: [`live_form_fixture_smoke_test.dart`](../../test/dev/live_form_fixture_smoke_test.dart), 1 test, on [`test/fixtures/live_forms/`](../../test/fixtures/live_forms/manifest.json), a 2026-07-22 snapshot of a test tablet's schema-5 database ([`manifest.json` L2](../../test/fixtures/live_forms/manifest.json#L2)). | — |
| 3 | Moves and splits, 242 tests ([`record_placement_invariants_test.dart`](../../test/data/record_placement_invariants_test.dart)): 240 seeds and two more: the reach check ([L42](../../test/data/record_placement_invariants_test.dart#L42)), and a check that the records table and the summary hear every move and split ([L63](../../test/data/record_placement_invariants_test.dart#L63)). The reach check reads the top-level `_paths` ([L145](../../test/data/record_placement_invariants_test.dart#L145)), which only the 240 scenarios fill, so it fails when it runs before them or alone; it also prints. | The order dependence, a tracked debt. |
| 4 | One geometry helper, `isOnScreen` ([`records_harness.dart` L335](../../test/support/records_harness.dart#L335)). | The named matchers. |
| 5 | The windows tests open (measured over the `Size(` literals in `test/`, here and at `f7a121f4`; the computed ones read): the scan screen at 360 dp wide and 480 to 780 dp tall, and down to 200 dp with its row sheet open; other screens also at 320 dp wide, and in tablet and desktop windows (800 x 1280, 1280 x 800, 1920 x 1080). Text up to linear 2.0; Android 14's 200 % in the scan tests only. The tallest keyboard is 330 dp, in the scan tests. | A landscape phone's window (about 300 dp tall): no test opens one. A keyboard's height measured on a phone. |
| 6 | Noto Naskh Arabic 2.004 in [`test/support/fonts/`](../../test/support/fonts/OFL.txt) (SIL Open Font License 1.1), loaded by [`real_fonts.dart`](../../test/support/real_fonts.dart) (read). | Goldens. The gate uploads no artifacts, so a failing golden's diff would be read from the log: uploading the diff images. |
| 7 | `lib/` reads `DateTime.now()` directly 59 times in 25 files outside generated code; `package:clock` is not a direct dependency. The one `pumpUntil` is local to [`activity_at_scale_test.dart` L131](../../test/features/activity_at_scale_test.dart#L131) and waits for a `Finder`. 36 test files call `S.load(` or set `Intl.defaultLocale`; 2 restore it ([`field_bound_message_test.dart`](../../test/features/form_submission/field_bound_message_test.dart), [`activities_test.dart`](../../test/features/activity_forms/activities_test.dart)). No harness switches the language and restores it. No workflow runs the suite in random order. | The injected clock; the shared `pumpUntil`; the language harness and the restoring; the random-order run. |
| 7, 9, 10 | No test is tagged and there is no `dart_test.yaml`, so the gate runs every test. 13 test files print measurements or counts into the suite's output. | Tags and `dart_test.yaml`; `--exclude-tags=probe,flaky` in the gate. |
| 8 | No mutation tool in `pubspec.yaml`. | `mutation_test` on the pure decision files, once they exist. |
| 9 | 10 test files are over 800 lines; the longest, [`lazy_table_test.dart`](../../test/commons/lazy_table_test.dart), has 1,184. | Splitting them. |
| 10 | The gate merged in [#51](https://github.com/DataRun-ye/data-run-mobile/pull/51). `develop` and `main` have no branch protection, and the one ruleset only stops the default branch being deleted, so a red run does not block a merge (read, GitHub API, 2026-12-30). No coverage report. On the laptop, 157 tests take over 1 s, and none is tagged `slow`. | The required check, a repository setting; a coverage report; the per-file and per-test limits, measured on the runner. |

Times (measured unless marked; the runner is GitHub's `ubuntu-24.04`, at
`--concurrency=$(nproc)`; the development laptop at `--concurrency=4`):

- PR #51's first run, at
  [`e1fba4ee`](https://github.com/DataRun-ye/data-run-mobile/commit/e1fba4ee897116949ce9667f29bcb15621b25925),
  with a cold cache
  ([run 52684414329](https://github.com/DataRun-ye/data-run-mobile/actions/runs/52684414329)):
  the job 435 s, of which Flutter's set-up 64 s, `pub get` 14 s, `analyze`
  25 s, the 1,869 tests 314 s, and the cache save 13 s.
- The first run on `develop` after the merge, at `77cd9c1a`, its cache cold
  too
  ([run 52685527868](https://github.com/DataRun-ye/data-run-mobile/actions/runs/52685527868)):
  the job 448 s; set-up 62 s, `pub get` 16 s, `analyze` 29 s, the tests
  322 s, the cache save 14 s.
- The same 1,869 tests on the laptop, on the gate's branch before it
  merged: 178 s of wall time, 549 s of test time summed; the longest file,
  [`summary_state_column_test.dart`](../../test/features/form_summary/summary_state_column_test.dart),
  46 s. The runner took about 1.76 times as long (314 s against 178 s).
- The scan branch on the laptop: at `396cda6f`, 2,545 tests in 300 s of
  wall time, 692 s summed (the review this policy comes from); at its
  pushed tip `f7a121f4`, 7 min 08 s (a later review).
- Projection (reasoned): at 1.76 times the laptop's time, `f7a121f4`'s
  tests take about 12.5 minutes on the runner, and the job, with the
  first run's 2 minutes outside the tests, about 14.5: past the 10-minute
  budget and near the 15-minute timeout. So the gate runs the tests in
  three parts (§10).

## 13. The continuous scan screen's tests: the planned rework

Measured at `396cda6f` on the development laptop, by the review this policy
comes from:
[`continuous_scan_screen_test.dart`](https://github.com/DataRun-ye/data-run-mobile/blob/396cda6f5b0279db9d70b7e29c1d87e70c47497e/test/features/scanned_code/continuous_scan_screen_test.dart)
has 3,128 lines and 55 `testWidgets` calls, which expand to 306 tests,
12 % of the suite's, taking 155.5 s of test time (the tests' own times
summed). 35 single tests (the flows and a few one-off layout checks) take
19.6 s; 20 templates expand to 271 tests and take 135.8 s. The table maps that commit's file. At the branch's
tip `f7a121f4`, 7 commits later, the file has 4,214 lines and 69
`testWidgets` calls (measured); the 14 calls added are not mapped yet.

| Now | Becomes |
| --- | --- |
| The flows (S0–S11, T1–T7), signals, double taps, leaving, failures; a tap while the list moves ([L2256-L2280](https://github.com/DataRun-ye/data-run-mobile/blob/396cda6f5b0279db9d70b7e29c1d87e70c47497e/test/features/scanned_code/continuous_scan_screen_test.dart#L2256-L2280)) | kept, in their own file, on the shared harness, with `meetsGuideline` checks added |
| Band and room arithmetic, checked through rects at 3–24 configurations per claim ([L1036-L1096](https://github.com/DataRun-ye/data-run-mobile/blob/396cda6f5b0279db9d70b7e29c1d87e70c47497e/test/features/scanned_code/continuous_scan_screen_test.dart#L1036-L1096), [L1098-L1270](https://github.com/DataRun-ye/data-run-mobile/blob/396cda6f5b0279db9d70b7e29c1d87e70c47497e/test/features/scanned_code/continuous_scan_screen_test.dart#L1098-L1270) and [L1321-L1682](https://github.com/DataRun-ye/data-run-mobile/blob/396cda6f5b0279db9d70b7e29c1d87e70c47497e/test/features/scanned_code/continuous_scan_screen_test.dart#L1321-L1682)); the band at its least in a 480 dp window ([L2215-L2254](https://github.com/DataRun-ye/data-run-mobile/blob/396cda6f5b0279db9d70b7e29c1d87e70c47497e/test/features/scanned_code/continuous_scan_screen_test.dart#L2215-L2254)) | the band's plan taken out of [`_BandLayout.performLayout`](https://github.com/DataRun-ye/data-run-mobile/blob/396cda6f5b0279db9d70b7e29c1d87e70c47497e/lib/features/scanned_code/presentation/continuous_scan_screen.dart#L1013-L1078) as a pure function, table-tested; 2–4 wiring tests, the 480 dp window's among them; goldens |
| The counter into the list at 568 dp and back over it at 780 dp ([L2188-L2213](https://github.com/DataRun-ye/data-run-mobile/blob/396cda6f5b0279db9d70b7e29c1d87e70c47497e/test/features/scanned_code/continuous_scan_screen_test.dart#L2188-L2213)) | the two windows either side of the threshold the band's table gives |
| Strip, counter and headline typography: glyph boxes, span sizes, `TextPainter` oracles ([L697-L1034](https://github.com/DataRun-ye/data-run-mobile/blob/396cda6f5b0279db9d70b7e29c1d87e70c47497e/test/features/scanned_code/continuous_scan_screen_test.dart#L697-L1034)) | the `WholeWordsText` and `CodeTexts` component tests at boundary widths; goldens |
| The 200 ms motion's frame windows ([L1272-L1319](https://github.com/DataRun-ye/data-run-mobile/blob/396cda6f5b0279db9d70b7e29c1d87e70c47497e/test/features/scanned_code/continuous_scan_screen_test.dart#L1272-L1319)) | one "no jump" test: where it was on the first frame, where it goes on the last, monotone in between |
| The row a duplicate brings into view, whole in every frame as the room moves, at 32 configurations ([L1684-L1757](https://github.com/DataRun-ye/data-run-mobile/blob/396cda6f5b0279db9d70b7e29c1d87e70c47497e/test/features/scanned_code/continuous_scan_screen_test.dart#L1684-L1757)) | rows of the reveal function's table (last row), at the room's heights the motion passes through; one widget test at one layout, the row whole at rest and under no strip |
| Goal-physics tests ([L1759-L1897](https://github.com/DataRun-ye/data-run-mobile/blob/396cda6f5b0279db9d70b7e29c1d87e70c47497e/test/features/scanned_code/continuous_scan_screen_test.dart#L1759-L1897)) | removed with the physics they test |
| Who has the list, per input, frame by frame, with flings ([L1899-L2186](https://github.com/DataRun-ye/data-run-mobile/blob/396cda6f5b0279db9d70b7e29c1d87e70c47497e/test/features/scanned_code/continuous_scan_screen_test.dart#L1899-L2186)) | a pure rule (a pointer down or a scroll the person started means the person has the list), table-tested; one widget test per input kind at one layout, asserting where the list rests |
| The row sheet at 24 configurations, recomputing its fit ([L2368-L2614](https://github.com/DataRun-ye/data-run-mobile/blob/396cda6f5b0279db9d70b7e29c1d87e70c47497e/test/features/scanned_code/continuous_scan_screen_test.dart#L2368-L2614)) | the sheet's scroll decision ([`_scrolling`](https://github.com/DataRun-ye/data-run-mobile/blob/396cda6f5b0279db9d70b7e29c1d87e70c47497e/lib/features/scanned_code/presentation/scanned_row_sheet.dart#L191-L199)) as a pure function, table-tested; 3 concrete configurations; one semantics test |
| The short-window sheet, 32 configurations ([L2616-L2720](https://github.com/DataRun-ye/data-run-mobile/blob/396cda6f5b0279db9d70b7e29c1d87e70c47497e/test/features/scanned_code/continuous_scan_screen_test.dart#L2616-L2720)) | 200 dp at text 2.0, `ar` and `en`, a bale and a net: 4 tests |
| The same "reveal" arithmetic in the screen and the sheet ([screen](https://github.com/DataRun-ye/data-run-mobile/blob/396cda6f5b0279db9d70b7e29c1d87e70c47497e/lib/features/scanned_code/presentation/continuous_scan_screen.dart#L394-L401), [sheet](https://github.com/DataRun-ye/data-run-mobile/blob/396cda6f5b0279db9d70b7e29c1d87e70c47497e/lib/features/scanned_code/presentation/scanned_row_sheet.dart#L221-L225)) | one reveal function, table-tested |

Expected (reasoned): about 60–65 widget tests in place of 306: the 35
single tests and the 4 of the two small flow templates kept (the motion
test becoming the "no jump" test), and about 2 more band wiring tests, 8
component tests (two components, each at a width it just fits and one it
just does not, in two languages), 3 input-kind tests, 4 row-sheet tests,
4 short-window sheet tests and 1 reveal test. Besides them, about 80–100
unit table rows and 27–36 goldens. At the single tests' measured 0.56 s a
test (19.6 s over 35) and the goldens' 0.5 s budget, about 50 s in place
of 155.5 s. The layout is then checked visually across the envelope, dark
theme included, for the first time.

Why the tests kept growing (reasoned): the screen's decisions are
inequalities over measured heights, inside a custom layout delegate, a room
animation and a bring-into-view routine, so they could be observed only
through rendering. Each review sampled the envelope, found a configuration
where an inequality flipped, and added it to the matrix: the matrix tested
arithmetic by sampling. As pure functions tested at their boundaries, the
arithmetic is covered once, and a new finding becomes a new table row, not a
new matrix.
