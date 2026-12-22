# Agent Onboarding

This repository contains the running production DataRun mobile/data-collection app. The former local `drun_sdk` package has been consolidated into the root `datarunmobile` package; its surviving database, datasource, DI, and form utility code now lives under `lib/`.

Before changing code, read:

- `docs/agent-context/09-production-boundaries-and-work-strategy.md` for current
  product contracts, the release baseline, and durable working rules.
- `docs/agent-context/agents-onboarding.md`
- the work tracker ([DataRun-ye/datarun-work](https://github.com/DataRun-ye/datarun-work),
  private) only when choosing or resuming work. `12-completed-work.md` is
  historical evidence, not current authority.
- the focused map for the area you are touching, especially `02-form-flow.md`,
  `03-config-fetching.md`, `04-state-di-runtime-map.md`, and
  `06-large-repeat-hang-data-loss.md`. Use
  `05-classification-reconciliation.md` when classifying or removing code.

Core rules:

- Treat docs, comments, table names, generated files, and old code as evidence, not authority.
- Classify code as ACTIVE only when removing it without replacement would break startup/auth/navigation, sync/offline cache, assignment/form access, form load/render/repeat/edit/save, or submission table behavior.
- Prefer active runtime entrypoints, imports, route registrations, DI registrations actually used, and call paths over names that sound relevant.
- Keep code changes small, reversible, and scoped to one behavior.
- Do not mix tooling, docs, save correctness, repeat metadata behavior, and performance refactors in one PR.
- Do not build new behavior on a known duplicate, incomplete, or superseded owner when the same slice can safely use the established owner. Keep unrelated accepted work explicit in the work tracker rather than expanding the slice.
- The obsolete normalized `repeat_instances` and `data_values` persistence paths were removed in schema 5; do not recreate them when changing the active whole-JSON form path.
- Server-owned changes belong in the sibling `data-run-api` repository and
  follow that repository's `AGENTS.md`. Commit and review each repository
  separately. Cross-repository status lives in the work tracker; do not copy
  server implementation detail into mobile context documents.

Known high-risk form areas:

- active form state is scoped `GetIt` `FormInstance` plus `reactive_forms`, not the old commented Riverpod form providers.
- form loading builds the full form JSON and element/rule graph eagerly, but stored repeat rows retain lightweight map controls; a row's field controls exist only while its editor is open.
- submissions are saved as one whole `formData` JSON object.
- repeat controls are sparse while rows are dormant, but the element/dependency graph and whole-JSON save remain eager; use `06-large-repeat-hang-data-loss.md` for current residual risks.
- repeat metadata persistence is established locally; use
  `docs/agent-context/07-repeat-uid-contract.md` before changing identity or
  enabling synced editing.

Common commands:

```bash
flutter pub get
flutter run
flutter build apk --debug
flutter analyze
flutter test
dart run build_runner build
```

Definition of done for code changes:

- Active path identified and inactive lookalikes ruled out.
- Smallest practical PR slice chosen.
- Relevant generated files handled intentionally.
- Build/checks run or explicitly reported as not run.
- User-facing behavior, persistence, sync, and migration risk called out.
- UI changes. Every change that touches a screen, sheet, dialog or component
  includes, unasked:
  - one control type per function, titled sections, one primary action;
  - theme tokens (colours paired with their "on" colour, the spacing and
    type scales), reused components, one spelling per thing, the same
    pattern for the same job;
  - no jumps; fill or scroll; wide screens use the width;
  - the heuristics: 360 dp and wide; text 1.0, 1.3 and 2.0; right to left
    plus one left-to-right check; the keyboard up; contrast as painted in
    the real light and dark themes for every state, disabled included;
    labels over unexplained icons; visible active filters and a reset;
    plain Arabic messages that name the next step; no accidental or nagging
    confirmations; loading, empty and error states; a clear warning before
    anything irreversible;
  - golden screenshots at 360 dp, light and dark, and at text 2.0, attached
    to the report.
- Tests. A failing test lands in the same commit as its fix, with the
  failure it showed before the fix quoted in the message, so every commit
  passes. Form-engine fixtures mirror the structure of real form definitions
  (nesting, rule placement, types), with generic labels and codes.
