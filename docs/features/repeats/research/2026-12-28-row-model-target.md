# Repeat rows: the target model, and the path to it from today

> **Origin:** an engineering study written by an agent on 2026-12-28, for step 10 of
> [datarun-work#50](https://github.com/DataRun-ye/datarun-work/issues/50) (private). It re-weighs the
> [first study](2026-12-28-repeat-model-options.md) on the models' merits. Code was read at app
> [`92363fe5`](https://github.com/DataRun-ye/data-run-mobile/commit/92363fe544d050ab0fcf6fbedb9c3405419b25c7), server
> [`292f379d`](https://github.com/DataRun-ye/data-run-api/commit/292f379dfb55a0f7deff582be3af9eeb52443920) and core
> [`3294e1f6`](https://github.com/DataRun-ye/datarun-core/commit/3294e1f619070a07ebf7e1307e5852146962f46f). The counts
> come from read-only queries on staging's copy of production. Nothing was built or run on a device. Labels: **[M]**
> measured, **[R]** reasoned, **[S]** a written source. Names in `code` that the code does not have yet are working
> names.

## Answer first

The target is **C, line items end to end, with the record as the aggregate**. Every repeat row is a child entity of its
record, with a stable id, a parent, a section, a position, and values keyed by field id. Rows are stored as rows on the
phone, sent as a flat list in the upload, and stored as rows on the server. The record stays the unit that is written,
sent and checked.

D's insight is right: some content has a life of its own. It decides which things are records, though, not a second way
to store rows, and V1 applies it when a form is designed. A stays the interim, and the first study's one reader and one
writer are the seams where each step switches.

The path ([section 2](#2-the-path)) has nine steps, each shippable. The phone moves first, by expand and contract. The server's steps
meet the phone's at a canonical upload, behind a minimum app version.

## What the data holds [M]

Staging, live records only:

- **Repeats are common, nesting is rare.** 73 of the 78 form versions in use have a repeat: 58 have one, 14 two and 1
  three. Three nest, at most two levels deep. All 234 versions hold 265 repeating sections.
- **Rows per record.** 71,528 records hold 266,740 rows: median 1, p99 52, maximum 270. The largest form has a median
  of 47, p99 201 and a maximum of 270. 246 records hold 100 rows or more, 29 hold 200 or more, and none holds 500.
- **References sit in rows.** Every list-entry (`Reference`) field ever defined sits in a repeat (6 of 6), and so does
  every `ScannedCode` field (3 of 3).
- **Row ids are already unique.** No `_id` repeats within a record or across records. 15,398 ids are older, non-ULID
  ids. 1,546 rows, in 71 records of one form last changed on 2025-09-26, have no `_id`.
- **Stale analytics rows.** 475 of the 257,975 live repeat-row events name rows that their record no longer holds, in
  75 records of 5 forms. This answers the first step of [datarun-work#51](https://github.com/DataRun-ye/datarun-work/issues/51).
- **Questions across records scan every document.** Finding the records that hold one value takes 1.2 s over the 71.5k
  documents, and listing every row takes 1.1-1.4 s. Both ran under the session limits.
- **Server stores.** The journal holds 72,122 revisions, each with its whole document. The parked feed's
  `submission_row` table is empty.

## What each model gives

| Need | A: embedded, one reader and one writer | B: rows on the phone | C: rows end to end | D: per kind |
| --- | --- | --- | --- | --- |
| References from rows (keep rule, entries carried by a move or split, "came back", coverage) | Phone: an untyped scan. Server: a scan of every document (1.2 s) | Typed and indexed on the phone; a scan on the server | Typed and indexed on both | C for entity kinds, A for the rest |
| Calculations across rows | Form-engine work | Form-engine work, with rows as values for its input | As B | Mixed |
| Editing, moving and splitting with stable ids | After a fix; identity stays four keys in each row's JSON | The id is a key; a move changes one column | As B, and the server sees the same row | Mixed |
| Summaries over rows | A Dart pass per document | SQL over rows and their record | As B, on the server too | Mixed |
| Duplicates across records | A scan per session, 0.1-20 ms on a laptop (first study) | An index | An index on phone and server | Mixed |
| Analytics without stale rows | The ETL fix ([#51](https://github.com/DataRun-ye/datarun-work/issues/51)) | As A | Rows replaced by id with each revision | Mixed |
| Sync and conflicts | Whole document, rows compared by position | As A | Rows compared by id within the record | Mixed |
| Engine at hundreds of rows | Each row's save rewrites the whole record: 160-190 ms at row 500 on a laptop ([06:82-89](https://github.com/DataRun-ye/data-run-mobile/blob/92363fe544d050ab0fcf6fbedb9c3405419b25c7/docs/agent-context/06-large-repeat-hang-data-loss.md?plain=1#L82-L89)) [M] | A row's save writes that row [R] | As B | Mixed |

## The models

The table above shows what each model opens. This section adds what each costs, its risks, and its rollback.

### A. Embedded document, with one reader and one writer

- **Costs:** only the seams.
- **Limits:**
  - Every question across records is an untyped scan. The phone's keep rule takes every 11-character text in every
    unsent record as a possible entry
    ([reference_entry_repository.dart:235-278](https://github.com/DataRun-ye/data-run-mobile/blob/92363fe544d050ab0fcf6fbedb9c3405419b25c7/lib/data/reference_entry_repository.dart#L235-L278))
    [M].
  - A row's identity is four keys repeated in every row
    ([07:23-41](https://github.com/DataRun-ye/data-run-mobile/blob/92363fe544d050ab0fcf6fbedb9c3405419b25c7/docs/agent-context/07-repeat-uid-contract.md?plain=1#L23-L41)),
    which a split strips and mints again (defect 1).
  - The server's conflict check compares rows by position
    ([ConflictComparison.java:17-24](https://github.com/DataRun-ye/data-run-api/blob/292f379dfb55a0f7deff582be3af9eeb52443920/src/main/java/org/nmcpye/datarun/jpa/datasubmission/conflict/ConflictComparison.java#L17-L24))
    [M].
- **Holds up:** at a receipt's size, not at a household village's [R].
- **Rollback:** by release.

### B. Rows as records on the phone, with the document assembled for upload

- **Costs** [M: counts]:
  - a schema step with a backfill, and two tables;
  - five statements in two files that write `form_data`, routed through one writer (defect 4);
  - about eight readers, the form's open and save paths, and the upload's assembly.

  The server and the contract do not change.
- **Risks:**
  - unsent work at upgrade;
  - two copies on the phone until the document stops being stored;
  - an assembly that must reproduce today's document exactly ([section 5](#5-a-spike-before-the-decision)).
- **Rollback:** expand and then contract [S: Sato, "Parallel Change"]. `form_data` is still written until the rollback
  window ends, and every schema step can run again
  ([app_database.dart:42-48](https://github.com/DataRun-ye/data-run-mobile/blob/92363fe544d050ab0fcf6fbedb9c3405419b25c7/lib/database/app_database.dart#L42-L48))
  [M].
- **Limits:**
  - Questions across phones stay scans.
  - The contract stays a document keyed by names and paths. The server resolves those paths across versions by the
    shape of each stored value
    ([SubmissionNormalizer.java:37-52](https://github.com/DataRun-ye/data-run-api/blob/292f379dfb55a0f7deff582be3af9eeb52443920/src/main/java/org/nmcpye/datarun/submission/normalized/SubmissionNormalizer.java#L37-L52))
    [M].

### C. Line items end to end

- **Costs:** B's, plus:
  - a server row table, backfilled with 266,740 rows [M] and written in the upload's transaction;
  - a canonical upload, with values by field id and the rows as a flat list. This is the format the server already
    plans
    ([submissions/README.md:182-189](https://github.com/DataRun-ye/data-run-api/blob/292f379dfb55a0f7deff582be3af9eeb52443920/docs/features/submissions/README.md?plain=1#L182-L189));
  - translation of older documents at the edge. The normalizer already does this: it turns a document into rows keyed
    by id
    ([NormalizedRow.java:21-30](https://github.com/DataRun-ye/data-run-api/blob/292f379dfb55a0f7deff582be3af9eeb52443920/src/main/java/org/nmcpye/datarun/submission/normalized/NormalizedRow.java#L21-L30))
    [M];
  - the conflict check by row id, the ETL reading rows, and a minimum app version.
- **Risks:**
  - two upload routes until the version gate;
  - overlap with the journal's own open questions: N2 (whether rows sit inside a revision or are child records) and
    N4 (what gives a field a stable identity);
  - the converter reads rows instead of documents. The transition adapts to V1 by its own rule
    ([transition/README.md:7-13](https://github.com/DataRun-ye/datarun-core/blob/3294e1f619070a07ebf7e1307e5852146962f46f/transition/README.md?plain=1#L7-L13)).
- **Rollback:** every server step only adds. A phone falls back to the document route when the server lacks the new
  one.
- **What C is not:** row operations, where adding, changing and removing a row are separate changes in the upload.
  A V1 record has one writer until it is sent. The app's only record endpoints are uploads
  ([submission_upload_service.dart:22-28](https://github.com/DataRun-ye/data-run-mobile/blob/92363fe544d050ab0fcf6fbedb9c3405419b25c7/lib/features/data_instance/application/submission_upload_service.dart#L22-L28))
  [M], so row operations would serve no second writer [R]. Sending the parent with its children whole, in one transaction, is the practice for aggregates and for offline
  uploads [S: Evans, aggregates; WatermelonDB and PowerSync batches].

### D. Per kind of content

- **Costs:**
  - a setting on each repeat;
  - two storage paths, A's and C's;
  - a classification of all 265 repeating sections [M], which nobody owns and no V1 mechanism reads.
- **Risks:** a repeat put in the wrong kind is a migration.
- **Where the idea belongs:** in aggregate design, where the core places it. A kind of content is either rows of a
  record or records of its own
  ([model/README.md:53](https://github.com/DataRun-ye/datarun-core/blob/3294e1f619070a07ebf7e1307e5852146962f46f/model/README.md?plain=1#L53)).
  The practice is to keep aggregates small and refer to others by id [S: Vernon, "Effective Aggregate Design"].
  - A village record with up to 270 household visits is a container of independent visits. That is why it needs a
    split, a keep rule over rows, and saves of the whole record [R].
  - V1's remedy is in form design: one record per visit, naming its household, the next time such a form is
    designed. ITN 2026's form is set for the campaign and stays as it is.
  - With rows as entities, storage is the same under either answer.

### Set aside

- **CRDT documents:** they merge concurrent edits, and V1 has one writer per record.
- **The form engine on row values:** the first study's [option 5](2026-12-28-repeat-model-options.md#5-added-rows-held-as-plain-values-in-the-form-engine). It is step 6 of the path, not a storage model.

## 1. The recommended target, and why

**C, with the record as the aggregate.**

1. **Rows hold what the features need.** The features the owner named rest on questions about rows across records,
   because the household reference and the scanned code are always row values [M]. Only rows as entities answer those
   questions with an index on both ends, typed by field rather than by the shape of a string.
2. **The identity exists already.** Row ids are unique [M]. C turns them into keys, so a split keeps them, which is
   also the core's working choice ([model/README.md:53](https://github.com/DataRun-ye/datarun-core/blob/3294e1f619070a07ebf7e1307e5852146962f46f/model/README.md?plain=1#L53)), and the analytics replace rows by id.
3. **One reader on each side.** It replaces the phone's nine walkers (first study) and the server's six.
4. **The server already thinks in rows.** Its normalizer keys rows by id, and the parked feed draws the same table
   ([20261125-feed-schema.xml:88-102](https://github.com/DataRun-ye/data-run-api/blob/292f379dfb55a0f7deff582be3af9eeb52443920/src/main/resources/config/liquibase/changelog/feed/20261125-feed-schema.xml#L88-L102)).
   C settles N2 for child records, which the server's own notes say suit row edits and splits.
5. **Practice.** A document column is a Serialized LOB, whose stated cost is that SQL cannot query inside it. Line items
   are dependent rows with their own keys, written with their order [S: Fowler, *Patterns of Enterprise Application
   Architecture*].
6. **The cost is bounded.** The phone rewrites no data until it has checked it. The server holds 266,740 rows. The
   contract rides on a format the server plans anyway. Installed phones constrain only the timing
   ([production-boundaries.md:38-43](https://github.com/DataRun-ye/data-run-api/blob/292f379dfb55a0f7deff582be3af9eeb52443920/docs/agent-context/production-boundaries.md?plain=1#L38-L43)).

C leaves two problems open. The form engine's eager graph is step 6. Records that are really containers are a matter of
form design (D).

## 2. The path

Sizes are reasoned, for one developer with agents: S is 1-3 days, M 1-2 weeks and L 3-6 weeks [R]. Each step ships on
its own.

1. **Seams.** Rows are read through `RecordRows`, the phone's counterpart of `NormalizedRow`. They are written through
   `FormInstance.appendRow` and one record writer in the data access object, which takes over the five statements that
   write `form_data`.
   - Cost S. Needs nothing; it lands with the scanned-code work. Rollback by release.
2. **Fixes that do not wait,** one pull request each: a split keeps row ids (defect 1); the ETL drops rows that a
   record's current copy dropped, and removes the 475 already stale ([#51](https://github.com/DataRun-ye/datarun-work/issues/51)); one constant for the row structure keys
   (defect 5).
   - Cost S each. Needs a staging rehearsal for the clean-up. Rollback by release or image; the clean-up lists what it
     deletes before it runs.
3. **Phone row tables, derived from the document (expand).** Schema 12 adds two tables:
   - `record_rows`: id, record, section id, parent row, position, and values and unmapped values by field id;
   - `row_values`: an index of the kinds something queries (references, a code's identity key, choices).

   The record writer fills both in the same transaction as each write of `form_data`, and the backfill can run again.
   The keep rule, "records using", what a move or split carries, the duplicate lookup and the summary's row grain ([#50](https://github.com/DataRun-ye/datarun-work/issues/50),
   step 8) move onto them.
   - Cost M. Needs step 1.
   - Rollback: an older build ignores the tables, and the next upgrade rebuilds them. Unsent work is untouched.
4. **Server rows as child records.** A row table, written from the normalizer in the upload's transaction and
   backfilled. It is read by the cross-phone duplicate list ([data-run-api#48](https://github.com/DataRun-ye/data-run-api/issues/48)), the entry use behind list replacement
   ([#30](https://github.com/DataRun-ye/datarun-work/issues/30)) and the ETL.
   - Cost M. Needs a staging rehearsal, and the journal's design note recording N2 as child records.
   - Rollback: the previous image ignores the table, and a later changeset drops it.
5. **The phone's flip: rows become the source.** A save writes the changed row and the record's own fields. The
   document is assembled for the upload, and until the rollback window ends it is also stored whenever the form is
   left. At upgrade, a record whose assembled document differs from the stored one stays on the document path and is
   reported.
   - Cost M-L.
   - Needs step 3, whose backfill and check the same build also runs for a phone that skipped it, and the spike in
     [section 5](#5-a-spike-before-the-decision).
   - Rollback: a step-3 build reads `form_data`, which is still current.
6. **The form engine on row values.** Rows open as values, and element instances exist only for the row being edited.
   The table pages by SQL, and calculations across rows fold over the values. This is the lever for doc 06's measured
   costs at 500 rows.
   - Cost L. Needs step 5. Rollback by release.
7. **The canonical upload.** Phones at or above the gate send the record's own fields and values by field id, with the
   rows as a flat list. The server translates older documents at the edge and compares rows by id.
   - Cost M on the server, S-M on the phone. Needs steps 4 and 5, and N4 settled.
   - Rollback: the phone falls back to the document route.
8. **The phone stops storing the document,** and drops `form_data` one release later.
   - Cost S. Needs the end of step 5's rollback window. Rollback: a release that stores the assembled document again.
9. **The document route retires.** The minimum app version and the forced update
   ([datarun-work#19](https://github.com/DataRun-ye/datarun-work/issues/19)) rise above the last build that sends the
   document. The route is removed once its callers are measured near zero.
   - Cost S-M. Needs [#19](https://github.com/DataRun-ye/datarun-work/issues/19)'s decision. Rollback by image, while the code remains.

The phone steps (1, 3, 5, 6 and 8) and the server steps (2, 4, 7 and 9) run in parallel, and meet at step 7.

## 3. Defects and couplings found (proposed tracker items)

1. **App: a split gives moved rows new ids.**
   - `_withoutRowMetadata` strips each moved row's `_id`, and new ones are minted
     ([record_placement.dart:590-601](https://github.com/DataRun-ye/data-run-mobile/blob/92363fe544d050ab0fcf6fbedb9c3405419b25c7/lib/data/record_placement.dart#L590-L601),
     [:1103-1117](https://github.com/DataRun-ye/data-run-mobile/blob/92363fe544d050ab0fcf6fbedb9c3405419b25c7/lib/data/record_placement.dart#L1103-L1117)).
   - The server and the analytics see rows removed and others added.
   - Fix: keep `_id`, and rewrite only `_parentId`, `_submissionUid` and `_index`. Ids are unique across records [M].
2. **Update to [#51](https://github.com/DataRun-ye/datarun-work/issues/51): stale rows, measured.**
   - 475 of 257,975 live repeat-row events, in 75 records of 5 forms, name rows that are gone from the current
     documents [M].
   - The pivots' repeat totals for those forms count them, so [#51](https://github.com/DataRun-ye/datarun-work/issues/51)'s fix and clean-up go ahead.
3. **App: the keep rule and "records using" read entries by the shape of a string.**
   - Any 11-character text value, at any depth of any record, counts as an entry
     ([reference_entry_repository.dart:235-278](https://github.com/DataRun-ye/data-run-mobile/blob/92363fe544d050ab0fcf6fbedb9c3405419b25c7/lib/data/reference_entry_repository.dart#L235-L278),
     [record_placement.dart:1130-1138](https://github.com/DataRun-ye/data-run-mobile/blob/92363fe544d050ab0fcf6fbedb9c3405419b25c7/lib/data/record_placement.dart#L1130-L1138)).
   - The read is untyped and unindexed, and its cost grows with every record on the phone.
   - Fix: read the `Reference` fields from `row_values` (step 3).
4. **App: five statements in two files write `form_data`.**
   - The placement code writes the records table directly
     ([record_placement.dart:358](https://github.com/DataRun-ye/data-run-mobile/blob/92363fe544d050ab0fcf6fbedb9c3405419b25c7/lib/data/record_placement.dart#L358),
     [:634-662](https://github.com/DataRun-ye/data-run-mobile/blob/92363fe544d050ab0fcf6fbedb9c3405419b25c7/lib/data/record_placement.dart#L634-L662)).
     The upload rewrites stored records as it goes
     ([data_submissions_dao.dart:166-213](https://github.com/DataRun-ye/data-run-mobile/blob/92363fe544d050ab0fcf6fbedb9c3405419b25c7/lib/database/dao/data_submissions_dao.dart#L166-L213)).
   - Anything derived from a record must be kept up to date at each of these places.
   - Fix: one record writer (step 1).
5. **Server: six walkers of the document's rows, each with its own rules.**
   - They are the normalizer, the ETL transform, `ConflictComparison`, `SubmissionChange`,
     `MigrationRepeatIdGenerator` and `ReferenceValueExtractor` [M]. The row structure keys are declared twice
     ([SubmissionNormalizer.java:81](https://github.com/DataRun-ye/data-run-api/blob/292f379dfb55a0f7deff582be3af9eeb52443920/src/main/java/org/nmcpye/datarun/submission/normalized/SubmissionNormalizer.java#L81),
     [SubmissionChange.java:58](https://github.com/DataRun-ye/data-run-api/blob/292f379dfb55a0f7deff582be3af9eeb52443920/src/main/java/org/nmcpye/datarun/jpa/datasubmission/service/SubmissionChange.java#L58)).
   - Fix: one constant now, and each walker moved onto the normalizer when it is next touched.
6. **Server: stored rows without ids.**
   - 1,546 rows in 71 records have no `_id`, and 15,398 ids are older, non-ULID ids [M].
   - Every backfill, and the converter, must derive the same keys for them as the normalizer does.
   - Fix: a one-off migration, rehearsed on staging, that stores a derived id for each row that lacks one.
7. **App docs: a rule that reads as a ban on rows as records.**
   - "Do not recreate" the normalized tables
     ([AGENTS.md:26](https://github.com/DataRun-ye/data-run-mobile/blob/92363fe544d050ab0fcf6fbedb9c3405419b25c7/AGENTS.md?plain=1#L26))
     was about dead tables that nothing used.
   - Written by an agent, as worded it steers agents away from step 3.
   - Fix: with step 3, reword it to forbid unused duplicates, not a row model.
8. **Server: questions about rows across records scan every document.**
   - One value's records take 1.2 s to find over 71.5k documents, and the time grows linearly [M].
   - The duplicate list and the entry-use check pay it on every query. This is step 4's measured need, not a defect.

## 4. What the scanned-code work must keep doing

1. Read rows only through `RecordRows`, shaped like `NormalizedRow`: id, parent, section, position, and values by field
   id. Step 3 then changes only its body.
2. Write rows only through `appendRow` and the one record writer.
3. Keep `codesOnPhone` a single function with a narrow signature. In step 3 it becomes a `row_values` query.
4. Compute a code's identity key (D1's identity part) in one function. Step 3's index stores that key.
5. Key new settings and lookups by field id wherever the form version is at hand.
6. Never strip or regenerate a row's `_id`.
7. On the server, read rows only through the normalizer, never with a new JSON walk or from the ETL's tables.
8. Keep the scan screen out of row controls; it acts through `FormInstance`.

## 5. A spike before the decision?

**None for the target.** It rests on what the models open and on the measured counts.

**One coded spike, before step 5's flip,** settles that step's risks to unsent work and to upgrade time:

- build `record_rows` from every stored document, assemble each document back, and compare the two by JSON equality;
- run it on staging's 71,528 live documents and on a read-only copy of the owner's Linux app database;
- time the backfill at the p99 record count on a low-end phone build;
- cover rows without ids, the older ids, nested rows, unmapped keys, and documents whose keys come in a different order.

Its cost is a throwaway Dart script.

N2 needs no separate spike. The server's planned spike (its sequence, step 1) measures the upload latency with the row
write.
