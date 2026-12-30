# Validation Baseline Before Refactoring

Validated: 2026-07-27

Scope: smallest practical executable baseline for behavior-preserving cleanup and ownership work. Rerun commands before relying on these results.

How the app is tested, and what the CI gate runs: [14-test-strategy.md](14-test-strategy.md).

## Current Baseline

| Area | Command | Status | Evidence / notes |
| --- | --- | --- | --- |
| Dependency resolution | `flutter pub get` | PASS | Root package resolves. Former `drun_sdk` dependencies are declared directly in the root package. |
| Tests | `flutter test --no-pub` | PASS | All 192 tests passed for the `v6.0.3` runtime source. Coverage includes schema 3 through 7 migration, auth/session lifecycle, config sync outcomes, form ownership and validation, repeat lifecycle/dependencies/metadata/performance, Reference catalog/field/upload, submission table state, locale, telemetry, and active DI registration. |
| Static analysis | `flutter analyze --no-pub --no-fatal-infos`, then the gate's check of its output | PASS, FOUR KNOWN INFOS | The [test workflow](../../.github/workflows/test.yml) runs it on every pull request and on every push to `develop` and `main`. Errors and warnings fail it. Infos fail it too, except the four `sort_constructors_first` infos in `field_template.entity.dart` and `scanned_code_properties.dart`, left until the open scan branches merge. Measured locally on 2026-12-30. |
| Debug Android build | `flutter build apk --debug --no-pub` | PASS | Produces `build/app/outputs/flutter-apk/app-debug.apk`. Java source/target 8 deprecation warnings remain. |
| Code generation | `dart run build_runner build` | PASS | Generator ownership is constrained to active outputs. The measured clean run is about 95 seconds including builder compilation; a no-change run is about 5 seconds. Review generated diffs intentionally. |
| Release build and upgrade | `flutter build appbundle --release` plus Play-distributed upgrade | PASS FOR `v6.0.3+54` | The signed production bundle passed Internal Testing smoke on Redmi and the same artifact is live in production. Local upload-key APKs cannot replace Play-signed installs. |

## Required Checks By Slice

| Change type | Required checks |
| --- | --- |
| Docs-only | Confirm the diff is docs-only and current paths are valid. |
| Mechanical file/ownership move | `flutter pub get`, full `flutter test --no-pub`, `flutter analyze --no-pub`, generated-code equivalence where relevant, and `flutter build apk --debug --no-pub`. |
| Runtime behavior | Full tests plus focused characterization for the touched contract and a debug build. Smoke the affected workflow when persistence, sync, auth, or forms are touched. |
| Drift schema/migration | Migration fixture tests from production-observed schema 3, full tests, debug build, and explicit old-data preservation review. |
| Generated code | Run the relevant generator, review generated changes, then run the normal checks for the behavior changed. |

## Known Limits

- The tests are targeted characterization checks, not broad product coverage.
- Large-repeat metrics are deterministic harness measurements, not proof of behavior on slower field devices.
- The V6 foundation and `v6.0.2` release passed production-style upgrade
  smokes; future changes crossing login/config sync, form entry, local save, or
  upload still require a focused device smoke.
- Until the open scan branches merge, the analyzer gate lets through four
  `sort_constructors_first` infos; once they are fixed, the
  [test workflow](../../.github/workflows/test.yml) drops `--no-fatal-infos`
  and its check, and every info fails it.
