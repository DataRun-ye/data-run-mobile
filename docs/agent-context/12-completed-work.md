# Completed Work

Updated: 2026-12-21

Purpose: compact historical index only. This file is not current product,
architecture, or code authority. Use the referenced code, tests, commits, tags,
releases, and focused context maps as evidence.

## 2026-12-21 (release/6.1.3, not published)

- C1, `899bbb9f..33ef2e03`, fixes `33ef2e03..c29dad5a`: one tolerant
  reader per sync route (`lib/datasource/readers`, 03's consumer
  contract); a row it cannot read is skipped and kept, never disabled,
  and reported by one crash-report event per run.
- C2, from `c29dad5a`: the `projects`, `ouLevels` and `formPermissions`
  syncs stopped; schema 11 drops their tables, the `users` table and the
  columns no feature read, rebuilding seven tables (03, "Schema 11"); the
  form elements' unread properties and a version's own options are no
  longer read; the household lists are named on the sync screen.
- C2 fixes and the final look pass, from `2fbd5b2c`: an Assign rule's
  value takes its field's type; the dead query, converters and
  per-option fields removed; Play's update check runs as the app starts
  and on the login; schema 11 ends with a VACUUM; every main screen at
  360 dp, light, dark and text 2.0 reviewed side by side, and its texts
  brought to the UI glossary (09).
- Commit-message slips in that range (review final pass, N9; history is
  never rewritten): `bc41b5b3` names the update button «تحديث الآن», its
  text is «تحديث»; `2565e9d3`'s test title says the repeat table "keeps
  its height", the test counts checkboxes only (the heights are equal,
  the review measured); `83252d11` says "no value clears the field, as
  before", which reads as the opposite and was the choice `c1ecea6a`
  reversed (a rule with no value now does nothing).
- UI batch, from `0232400a`: one table pager for the records and repeat
  tables (first, last, the count above the buttons at 360 dp, a new size
  keeping the rows in view); the repeat table pages with it, shows a row
  just added, has no title of its own and labelled actions; the records
  header's actions labelled, the dial gone; the login in the theme's
  colours; Assign values a field cannot hold, or none, left out; the
  update check guarded at startup and timed on «تحديث»; opaque pinned
  bands; the sync screen scrolls as one; one «نقل» for a record or its
  rows; the save question only for stored rows, the row editor's inside
  its row; a soft empty-repeat warning before final (temporary); the
  drawer's sync behind the home, with details and «إيقاف».
- Slips in the UI batch, from `0232400a`: `3cda8917`'s "records 21 to 25
  missing" means the table's rows 21 to 25; `2fbd7884` counts "34 and
  10" tests, the second run passed 8; `83ce433a` counts 82, its run
  passed 83; `5be35b92` counts 28, its run passed 18; `b2c461a2` counts
  nine new strings, they are eight, and its run's "six other test files"
  were the other records-screen test files and two folders
  (form_summary, record_export). `ad188a01` and `d0a848ee` swept in the
  formatting of files they did not change; `a481519c` and `5be35b92`
  put it back.
- UI pass 2, from `975a2ab7`: three shared pieces, adopted where a place,
  a state or a title shows: `PlaceLabel` (a place's name, then its code,
  smaller and muted; plain text keeps «0412 الاسم»), `StatusBadge` (one
  icon, colour and word per record state) and `ScreenTitle` (the title
  over its context, whole on long-press); the summary's bar and the
  records' heading name the form over the place, the day and the
  filter; activity names localized as forms' are; the About card in
  three sections; the login's header the Datarun mark over «Datarun»,
  its practice explanation shown only once on; a sync's ring in the
  home's bar; every «زامن الآن» behind the home; the empty-repeat warning
  in the tertiary tone; unavailable actions readable; a repeat row's
  edit and delete at its start; the summary on the one pager.
- Slips in UI pass 2: `686664b0` ran the test files found by their
  imports and missed form_screen_look_test, which it broke (`2914908b`
  fixed it); `2914908b` swept in two deletions staged for the next
  change, so the app does not compile there (`798760ec` put the files
  back); `9dd494a9`'s run names login_look_test, it was
  settings_tabs_test.
- Review fixes of the UI batches, from `6df11bdc`: a sync the person
  stops reads «أوقفتَ المزامنة» in its details too, with a pause in the
  ring; the sync screen titled, its run and every resource said in words;
  the home's «زامن الآن» confirms in a snack bar; in «نقل» every row of
  one repeat may move while another keeps rows, the place's list rows
  show unavailable with their reason, the rows screen and the sheet name
  the places, no block advises removing entries; places read name first
  in tooltips and to a screen reader, a codeless one takes two lines, and
  a title's context grows with the text; the splash «Datarun»; the About
  card says a tap copies; the empty-repeat warning names the next step
  and scrolls; rows a page in words; the completion sheet's buttons
  readable; the save question lists hidden rows the ids cannot match and
  counts rows whatever their order; a blank activity label falls back to
  the name.
- Slips in the review fixes: `32d0a47f`'s "41 test files importing a
  changed library or the place finders" are all its run's files;
  `0078fc77`'s run was 48 files, not 54: 387 passed and
  summary_compact_controls_test failed reading the context as plain
  text, which the commit fixed; that file alone then passed 15, and 388
  adds the two; `474a695d`'s run was 13 files, not 15; `8bef05b8`
  counts 22 commits in `6df11bdc..474a695d`, they are 21.

## 2026-11-19

- `v6.1.2` / `d96c053c`: build `6.1.2+57` for Google Play, digits-only login
  and password (#37) and managed teams' assignments (GitHub release `v6.1.2`).
- `v6.1.1` / `2ed75ecb`: build `6.1.1+56` for Google Play (GitHub release
  `v6.1.1`).
- `v6.1.0` / `1ae2b9af`: build `6.1.0+55` published on Google Play after a
  device smoke of the update from 6.0.3 (GitHub release `v6.1.0`).

## 2026-07-27

- `v6.0.3` / `f3ba1ddb`: build `6.0.3+54` removed unsupported Navigator
  restoration and was smoke-tested, archived, published, and rolled out.

## 2026-07-25

- `v6.0.2` / `fbd75b48`: build `6.0.2+53` was signed, archived, published on
  GitHub, and rolled out to Google Play production after the build 52 Internal
  Testing smoke.
- `85414dd1`: local bulk deletion became atomic and retains any
  server-accepted or uploading submission.
- `3f3ea57b` through `6051359f`: bounded Reference catalog, field, upload, and
  picker behavior landed on `develop` and passed focused staging smoke.
- `65a5f317`: assignment-card scrolling was stabilized.

## V6 Foundation

- Production call paths, strict active/inactive classification, and agent
  onboarding were established.
- The former local SDK package was consolidated into the root package without
  changing active storage or payload contracts.
- Proven-dead source and normalized repeat/data-value persistence were removed
  through tested migrations.
- Active DI, form value/rule, validation, repeat identity/editing, locale,
  auth/session, configuration sync, error, and upload ownership were clarified
  and characterized.
- The first large-repeat phase reduced rule fan-out and dormant-row control
  memory while retaining whole-JSON persistence.
- Android/Linux tooling, signing, telemetry, release artifacts, and the
  production upgrade path were exercised for V6.

## Maintenance

- Add outcomes, not plans or explanations.
- Keep entries to one line where practical and group older entries by release.
- Do not copy implementation detail from focused maps.
- Never use this file alone to decide how current code behaves.
