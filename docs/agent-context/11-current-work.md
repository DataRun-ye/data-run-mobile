# Current Work

Updated: 2026-12-21 (C2 fixes, final look pass)

Purpose: hold only accepted current and queued work. This file is not a product,
architecture, or code authority. Revalidate every item against production,
active code, tests, and its focused context map before acting.

## Now: ITN 2026 Campaign on 6.1.2

- App `6.1.2+57` (`v6.1.2`) is the campaign build for Google Play, following
  `6.1.1+56`, with server 6.5.1. The ITN 2026 campaign starts the week of
  2026-11-23. Field problems come first; fixes ship through staging and
  Google Play.
- Shared status:
  [DataRun API #34](https://github.com/DataRun-ye/data-run-api/issues/34).
  The durable contract stays in `10-bounded-reference-field-plan.md`.
- Backlog: a serial-number field for card and coupon numbers (#36), research
  first. It owns repeat checks for those numbers: the generic `warnIfRepeated`
  field flag was removed in 6.1.1.

## Before Publishing 6.1.3

- One release build (`flutter build apk --release`, R8) and, on a real
  phone, a share from the summary's and the records table's «مشاركة»:
  share_plus 12.0.2 is new in 6.1.3, and its debug manifest adds only its
  provider and its receiver (review A–B, I4). A share hands on one file,
  in the format picked in «مشاركة كـ»: share once as «ملف Excel» and once
  as «ملف CSV» to WhatsApp and to Telegram; check that each takes its
  file, that the .xlsx opens right to left in Excel and Google Sheets,
  and that the .csv shows its Arabic, on the phone.
- A device smoke of the sync behind the home on a slow phone (background
  sync study, 2026-12-21, §8.2): time a team's run and a large
  supervisor's; scroll during a supervisor's run and watch for dropped
  frames (its JSON is mapped on the UI isolate), recording the stalls
  against the laptop's (`test/data/assignment_sync_at_scale_test.dart`:
  the assignments step of 2,516 places, done in slices since 1e33c91b,
  stalled the screen's isolate at most 27-33 ms there, against 58-86 ms in
  one piece, in 1e33c91b's three runs; 9-10 ms on a first sync and 1-4 ms
  unchanged when measured again for review C1); save a form while the run
  is in its assignments step; log out during a run.
- Recorded answers for the route readers' contract (required): the lab
  was down when the readers were written, so each route's sample answer
  (`test/fixtures/server_answers/`) was built from the server's code
  (6.5.12), not recorded. Once staging is back, record one real answer
  per route the app reads (activities, orgUnits, optionSets,
  formTemplates, formTemplateVersions, teams, assignments and
  assignments/forms with `X-App-Version` 6.1.3, a field
  user's and a supervisor's; one place's referenceEntries; myDetails,
  authenticate, refresh), names and contacts replaced by invented ones,
  as further samples beside the built ones (`_derivedFrom` naming the
  server, the account kind and the date), and run the contract and
  equivalence tests (`test/datasource/readers/`) against them. A
  difference is a finding for the consumer contract (03, "The Consumer
  Contract"), to settle before publishing, not a sample to adjust.
- A Play-distributed update from 6.1.2 to 6.1.3 on a phone holding a real
  campaign account's data (09's closure rule: migration touched): schema
  11 rebuilds seven tables and drops four (03, "Schema 11"); check the
  first start's time, the home, the place list, a form's choices, a
  draft and a sent record, then a sync. Since schema 11 the update cannot
  be rolled back to 6.1.2's code (09, "Production Compatibility
  Boundary"): a fault after publishing is fixed forward. Do this canary
  first, on a phone of a real campaign account.
- Release safety (review C2, F7), since a fault is fixed forward only:
  - a staged rollout at a small percentage first, watching GlitchTip and
    Play vitals for login failures, start crashes and upgrade (migration)
    errors before widening it;
  - a halt of the rollout on any such error;
  - a `release/6.1.4` fix-forward branch ready from the 6.1.3 tag, with a
    fix rolled out as a required update (in-app update priority 4 or 5,
    through the Play Developer API): since 6.1.3 Play is asked as the app
    starts, before a session opens (09), so it reaches a phone stuck on
    the login screen.
  - For the next release: report a failed upgrade as its own crash-report
    event.

## Temporary In 6.1.3, Removed In The Next Release

- «الأماكن», the home bar's button to the activity's old place list
  (`PlacesListButton`), and the place list behind it, with the server's
  `home: "places"` setting that opens it: kept one tap away for 6.1.3 only
  (the owner's decision (b) of 2026-12-21). The next app release removes
  them (option (c)); see `09`, "The Home: An Activity's Forms".

## Next: Operational UX

1. Add a local read-only work projection without a schema or server change.
2. Replace the activity-only home with direct access to drafts, attention
   states, assignments, forms, and new entry.
3. Add a global local Records view for Draft, Ready to send, Needs attention,
   and Sent records.
4. Consolidate assignment details and form selection into one workspace using
   proven `assignment_forms` permissions.
5. Clarify form draft, review, and finalize actions.
6. Improve repeat summaries, rapid-entry actions, and invalid-row navigation.
7. Separate configuration refresh from submission upload and finish
   operational localization.
8. Remove superseded navigation only after replacement paths pass device smoke.

## Parked Policy Work

- Server-authoritative edit/delete for accepted submissions.
- Offline delete authorization, audit/tombstone, conflict, and retry.
- Synced-record cache retention after a safe reconstruction path exists.
- Historical-record visibility after activity, assignment, team, or access
  changes.

## Maintenance

- Keep this file ordered and short; do not retain completed checkboxes.
- When work closes, remove it here and add one factual line to
  `12-completed-work.md`.
- Put implementation evidence in code, tests, commits, and the focused map.
- Put an implemented contract in its focused context document and link it from
  the owning evidence map; do not record it here.
- Move an unresolved item to a GitHub issue when it needs discussion or spans
  releases; leave only a short link here if it remains prioritized.
- At each release, pause, or reprioritization, remove completed, stale, and
  unaccepted items and update the date.
