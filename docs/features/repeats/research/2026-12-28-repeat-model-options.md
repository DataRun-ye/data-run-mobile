# Repeat model: the options, measured against the planned features

> **Origin:** an engineering study written by an agent on 2026-12-28. It answers the owner's question of the same
> day: building on the current repeat pattern "might limit any ux options or features around barcodes, calculations
> etc, that another model option would make it easier and more maintainable". The code was read only, at app
> [`92363fe5`](https://github.com/DataRun-ye/data-run-mobile/commit/92363fe544d050ab0fcf6fbedb9c3405419b25c7) (6.1.3;
> `develop` has the same `lib/`), server
> [`292f379d`](https://github.com/DataRun-ye/data-run-api/commit/292f379dfb55a0f7deff582be3af9eeb52443920) (develop)
> and core [`3294e1f6`](https://github.com/DataRun-ye/datarun-core/commit/3294e1f619070a07ebf7e1307e5852146962f46f).
> Nothing was built or tested, and nothing ran on a device. One synthetic SQLite timing ran on a laptop
> ([script](2026-12-28-sql-lookup-timing.py)). Labels: **[M]** measured (code read, count or timing), **[R]**
> reasoned, **[S]** written source. Names in `code` that the code does not have yet are working names. They are
> settled in the feature's glossary before any code uses them.

> **Correction, 2026-12-28 (owner's review):** the verdicts on options 3 and 4 do not stand. The study counted today's
> code touching the document as a cost against them, and it weighed them only against the planned features. Options 1
> and 2 hold as the near-term rules for the scanned-code work: the one row reader and one row writer are seams that lower
> the cost of any later move. The target model for rows, and the path to it, are being re-weighed.

## Answer first

Keep each record's rows inside its submission document (option 1). Starting with the scanned-code work, send every
read of rows through one row reader, and every write of rows from code through one `FormInstance` method. The storage
model limits no planned feature: at V1's measured sizes the document serves each one. The real limits are the form
engine's eager row graph and a separate stored-row reader per feature, and no storage change touches either. Options 3 and 4 would mean rewriting every stored record, or adding a second upload contract, in a
system whose activities leave for the core at a cut-off. Option 2 can be added later by changing one function's body,
and is taken if a low-end phone measurement calls for it.

## How rows live today [M]

- Each record is one JSON text, `data_instances.form_data`
  ([data_submissions.table.dart:39-40](https://github.com/DataRun-ye/data-run-mobile/blob/92363fe544d050ab0fcf6fbedb9c3405419b25c7/lib/database/tables/data_submissions.table.dart#L39-L40)).
  A repeat's rows are a list at its path. Each row carries `_id` (a ULID), `_index`, `_parentId` and `_submissionUid`
  ([07-repeat-uid-contract.md](https://github.com/DataRun-ye/data-run-mobile/blob/92363fe544d050ab0fcf6fbedb9c3405419b25c7/docs/agent-context/07-repeat-uid-contract.md#backend-validated-contract)).
- In the open form, every row is a `RepeatItemInstance` holding one element per field, each with its rules. A row not
  being edited keeps a single map control
  ([06:35-45](https://github.com/DataRun-ye/data-run-mobile/blob/92363fe544d050ab0fcf6fbedb9c3405419b25c7/docs/agent-context/06-large-repeat-hang-data-loss.md?plain=1#L35-L45)).
  A save reduces the whole form and writes the whole document
  ([form_instance.dart:145-192](https://github.com/DataRun-ye/data-run-mobile/blob/92363fe544d050ab0fcf6fbedb9c3405419b25c7/lib/features/form_submission/application/element/form_instance.dart#L145-L192)).
  The row editor's save makes the same call, with `within:` set to the row
  ([repeat_row_edit_session.dart:52-60](https://github.com/DataRun-ye/data-run-mobile/blob/92363fe544d050ab0fcf6fbedb9c3405419b25c7/lib/features/form_submission/application/repeat_row_edit_session.dart#L52-L60)).
- An upload sends the document as saved
  ([data_submission.extension.dart:19](https://github.com/DataRun-ye/data-run-mobile/blob/92363fe544d050ab0fcf6fbedb9c3405419b25c7/lib/database/extensions/data_submission.extension.dart#L19)).
  The server fills in missing row ids
  ([SubmissionUploads.java:738-746](https://github.com/DataRun-ye/data-run-api/blob/292f379dfb55a0f7deff582be3af9eeb52443920/src/main/java/org/nmcpye/datarun/jpa/datasubmission/command/SubmissionUploads.java#L738-L746))
  and stores the document as `jsonb`
  ([DataSubmission.java:66-68](https://github.com/DataRun-ye/data-run-api/blob/292f379dfb55a0f7deff582be3af9eeb52443920/src/main/java/org/nmcpye/datarun/jpa/datasubmission/DataSubmission.java#L66-L68)).
  Its normalizer, a pure function, reads rows out of the document and keys each by its stored `_id`
  ([SubmissionNormalizer.java:21-23, 49-51](https://github.com/DataRun-ye/data-run-api/blob/292f379dfb55a0f7deff582be3af9eeb52443920/src/main/java/org/nmcpye/datarun/submission/normalized/SubmissionNormalizer.java#L21-L51),
  [NormalizedRow.java:6-29](https://github.com/DataRun-ye/data-run-api/blob/292f379dfb55a0f7deff582be3af9eeb52443920/src/main/java/org/nmcpye/datarun/submission/normalized/NormalizedRow.java#L6-L29)).
- The phone once had normalized `repeat_instances` and `data_values` tables. Nothing read or wrote them, and schema 5
  dropped them
  ([`bba93699`](https://github.com/DataRun-ye/data-run-mobile/commit/bba936990bd4eb3250ba7bf40c97e6b74034cef5),
  [app_database.dart:64-67](https://github.com/DataRun-ye/data-run-mobile/blob/92363fe544d050ab0fcf6fbedb9c3405419b25c7/lib/database/app_database.dart#L64-L67)).

## What actually limits the planned features

1. **The form engine's rows, not where they are stored.** Every field of every row is an element instance whose
   rules are resolved and evaluated eagerly. A dependency resolves to a single element
   ([element_dependency.extension.dart:62-74](https://github.com/DataRun-ye/data-run-mobile/blob/92363fe544d050ab0fcf6fbedb9c3405419b25c7/lib/features/form_submission/application/element/element_dependency.extension.dart#L62-L74)),
   so a field outside a repeat cannot depend on the values of all its rows. Calculated fields do not evaluate at all
   ([field_instance.dart:443-453](https://github.com/DataRun-ye/data-run-mobile/blob/92363fe544d050ab0fcf6fbedb9c3405419b25c7/lib/features/form_submission/application/element/field_instance.dart#L443-L453)).
   At row 500, on a laptop: adding a row costs 23 ms, closing a row 160-190 ms (the whole-form reduce and encode),
   and reopening the record 0.57-0.68 s
   ([06:76-95](https://github.com/DataRun-ye/data-run-mobile/blob/92363fe544d050ab0fcf6fbedb9c3405419b25c7/docs/agent-context/06-large-repeat-hang-data-loss.md?plain=1#L76-L95))
   [M]. No storage option changes these, because options 3 and 4 still open the form through the same graph [R].
2. **A separate reader for each feature.** Nine code paths walk stored rows, each by its own rules:
   - `FormDataUtil` path reads, which flatten nested rows
     ([form_data_util.dart:118-155](https://github.com/DataRun-ye/data-run-mobile/blob/92363fe544d050ab0fcf6fbedb9c3405419b25c7/lib/core/data_instance/form_data_util.dart#L118-L155)),
     and its one-level split
     ([:85-111](https://github.com/DataRun-ye/data-run-mobile/blob/92363fe544d050ab0fcf6fbedb9c3405419b25c7/lib/core/data_instance/form_data_util.dart#L85-L111));
   - the list-pick extractor, which follows the template and refuses unexpected shapes
     ([reference_value_extractor.dart:28-83](https://github.com/DataRun-ye/data-run-mobile/blob/92363fe544d050ab0fcf6fbedb9c3405419b25c7/lib/features/data_instance/application/reference_value_extractor.dart#L28-L83));
   - move and split, which read only outermost repeats
     ([record_placement.dart:772-826](https://github.com/DataRun-ye/data-run-mobile/blob/92363fe544d050ab0fcf6fbedb9c3405419b25c7/lib/data/record_placement.dart#L772-L826)),
     and also read any depth
     ([:1123-1140](https://github.com/DataRun-ye/data-run-mobile/blob/92363fe544d050ab0fcf6fbedb9c3405419b25c7/lib/data/record_placement.dart#L1123-L1140));
   - the metadata normalizer
     ([repeat_metadata_normalizer.dart:11-123](https://github.com/DataRun-ye/data-run-mobile/blob/92363fe544d050ab0fcf6fbedb9c3405419b25c7/lib/core/data_instance/repeat_metadata_normalizer.dart#L11-L123));
   - the hidden-content check
     ([hidden_stored_content.dart:64](https://github.com/DataRun-ye/data-run-mobile/blob/92363fe544d050ab0fcf6fbedb9c3405419b25c7/lib/features/form_submission/application/hidden_stored_content.dart#L64));
   - the summary's row count
     ([summary_pass.dart:158-165](https://github.com/DataRun-ye/data-run-mobile/blob/92363fe544d050ab0fcf6fbedb9c3405419b25c7/lib/features/form_summary/application/summary_pass.dart#L158-L165));
   - SQL `json_tree` searches, at any depth and with no types
     ([reference_entry_repository.dart:241-276](https://github.com/DataRun-ye/data-run-mobile/blob/92363fe544d050ab0fcf6fbedb9c3405419b25c7/lib/data/reference_entry_repository.dart#L241-L276),
     [app_database.dart:170-188](https://github.com/DataRun-ye/data-run-mobile/blob/92363fe544d050ab0fcf6fbedb9c3405419b25c7/lib/database/app_database.dart#L170-L188))
     [M: count].

   A summary over rows and a duplicate lookup would add a tenth and an eleventh. This is the maintainability risk the
   owner names; it is a matter of code shape, which option 1 fixes [R].
3. **Checks that walked the element graph.** In 6.1.0, `warnIfRepeated` warned when a value repeated one in another
   row, or in another record on the phone. On every keystroke it recounted every row and refreshed every marked field:
   44 ms per digit at 500 rows, against 3 ms without it. It was removed in 6.1.1
   ([`2ed75ecb`](https://github.com/DataRun-ye/data-run-mobile/commit/2ed75ecbbe9b6a0ab14bddd753e04ec18f3578d9),
   [06:84](https://github.com/DataRun-ye/data-run-mobile/blob/92363fe544d050ab0fcf6fbedb9c3405419b25c7/docs/agent-context/06-large-repeat-hang-data-loss.md?plain=1#L84))
   [M]. The cost came from walking the graph on each change, not from the document [R].
4. **Row ids cannot serve as identities.** The server's history holds 1,115 writes that differ from the previous
   copy only in V1's row ids, 3 of them since 2026-11-25
   ([transition/README.md:114-120](https://github.com/DataRun-ye/datarun-core/blob/3294e1f619070a07ebf7e1307e5852146962f46f/transition/README.md?plain=1#L114-L120))
   [M, the core's study]. A split gives the rows it moves new ids
   ([record_placement.dart:596-600](https://github.com/DataRun-ye/data-run-mobile/blob/92363fe544d050ab0fcf6fbedb9c3405419b25c7/lib/data/record_placement.dart#L596-L600),
   [:1094-1117](https://github.com/DataRun-ye/data-run-mobile/blob/92363fe544d050ab0fcf6fbedb9c3405419b25c7/lib/data/record_placement.dart#L1094-L1117))
   [M]. A duplicate therefore means the same code's identity, never the same row id [R].
5. **The old analytics keeps rows that a later copy dropped.** The ETL upserts the rows it finds, keyed by row id,
   and deletes none of them
   ([EventProcessorServiceImpl.java:78-93](https://github.com/DataRun-ye/data-run-api/blob/292f379dfb55a0f7deff582be3af9eeb52443920/src/main/java/org/nmcpye/datarun/etl/service/impl/EventProcessorServiceImpl.java#L78-L93),
   [TallCanonicalJdbcRepository.java:39](https://github.com/DataRun-ye/data-run-api/blob/292f379dfb55a0f7deff582be3af9eeb52443920/src/main/java/org/nmcpye/datarun/etl/repository/TallCanonicalJdbcRepository.java#L39)).
   When a submission is deleted, only its `events` are marked
   ([EventEntityJdbcRepository.java:80-83](https://github.com/DataRun-ye/data-run-api/blob/292f379dfb55a0f7deff582be3af9eeb52443920/src/main/java/org/nmcpye/datarun/etl/repository/EventEntityJdbcRepository.java#L80-L83))
   [M]. So rows removed from a sent record, or given new ids as in point 4, stay in `analytics.tall_canonical` and
   `analytics.events` [R]. A cross-phone duplicate list built on those tables would list phantom rows.

## The yardstick: what each feature needs from rows

| Feature | What it needs | Served by the document? |
| --- | --- | --- |
| A scan adds a row and fills its sibling fields | Add a row from values, then save | Yes. A row can be built from values, as `restoreRepeatedItem` does, and saved with `saveFormData(within:)`; the row editor is not needed ([form_instance.dart:194-210, 351-408](https://github.com/DataRun-ye/data-run-mobile/blob/92363fe544d050ab0fcf6fbedb9c3405419b25c7/lib/features/form_submission/application/element/form_instance.dart#L194-L408)) [M] |
| Blocked within the open record | The open record's codes | Yes, in memory, at O(1) per scan with a set kept up to date [R] |
| Blocked against the phone's own records (same activity and movement kind) | The codes of the phone's other records, with each record's kind | Yes. One read per scan session: 0.1-20 ms on the laptop, from production's median to its maximum ([timing](#timing)) [M] |
| Listed across phones | Every phone's current codes | Yes, on the server, by the normalizer over current `form_data`. Not the ETL tables (point 5) [R] |
| Continuous scan | A cheap add and save per label | Yes at a receipt's size: one a day per team or fewer, often 10-20 bales (scan-flow design, in progress). Save cost grows with rows [M] |
| Summary over rows | Rows carrying their record's fields as dimensions; several keys; totals per movement kind | Yes. The summary already decodes each record whole, off the screen's isolate ([summary_pass.dart:99-100, 133-136](https://github.com/DataRun-ye/data-run-mobile/blob/92363fe544d050ab0fcf6fbedb9c3405419b25c7/lib/features/form_summary/application/summary_pass.dart#L99-L136)), and rows can come from the same pass [R] |
| Calculations (a row's quantity, record totals) | Dependencies on a collection of rows, and evaluation | Form-engine work under every option (point 1) |
| Move, split, edit, upload, server ETL | Nothing new | As today |

## The options

### 1. Rows embedded, with one row reader and one row writer

Storage, the upload contract and the server stay as they are. Add `RecordRows` (working name): a pure function that
takes a form version and a stored document, and returns the rows of one repeat. Each row carries its stored `_id`
(or its position when it has none, the way split keys rows,
[record_placement.dart:1119-1121](https://github.com/DataRun-ye/data-run-mobile/blob/92363fe544d050ab0fcf6fbedb9c3405419b25c7/lib/data/record_placement.dart#L1119-L1121)),
its parent row, its `_index`, its own values, and the values of its record and parent rows as dimensions. It is the
phone's counterpart of the server's `NormalizedRow`. Code that writes rows goes through one method,
`FormInstance.appendRow(repeat, values)` (working name), built on what `restoreRepeatedItem` already does.

- **Touched** [M: count]: two new files (the reader and the phone-wide lookup), [`form_instance.dart`](https://github.com/DataRun-ye/data-run-mobile/blob/92363fe544d050ab0fcf6fbedb9c3405419b25c7/lib/features/form_submission/application/element/form_instance.dart), and the
  summary's [`summary_layout.dart`](https://github.com/DataRun-ye/data-run-mobile/blob/92363fe544d050ab0fcf6fbedb9c3405419b25c7/lib/features/form_summary/application/summary_layout.dart), [`summary_pass.dart`](https://github.com/DataRun-ye/data-run-mobile/blob/92363fe544d050ab0fcf6fbedb9c3405419b25c7/lib/features/form_summary/application/summary_pass.dart), [`form_summary.dart`](https://github.com/DataRun-ye/data-run-mobile/blob/92363fe544d050ab0fcf6fbedb9c3405419b25c7/lib/features/form_summary/application/form_summary.dart) and [`form_summary_screen.dart`](https://github.com/DataRun-ye/data-run-mobile/blob/92363fe544d050ab0fcf6fbedb9c3405419b25c7/lib/features/form_summary/presentation/form_summary_screen.dart). The
  scanned-code feature's own files are the same under every option. No migration and no server change.
- **Risks:** none to stored data. The nine existing walkers move onto the reader only when each is next touched [R].
- **Phone performance:** as today. At 20 rows, a whole-document save is about 7 ms on the laptop, scaled linearly from
  160-190 ms at 500 rows [R].
- **Core fit:** the converter reads this document and keys rows by `_id`
  ([transition/README.md:183](https://github.com/DataRun-ye/datarun-core/blob/3294e1f619070a07ebf7e1307e5852146962f46f/transition/README.md?plain=1#L183)),
  so its input stays what it expects [M].

### 2. Option 1, plus a local derived index of row values

A table of (record, repeat path, row id, field, value), rebuilt from the document on every write and queried for
duplicates. It is a read model, so it can be dropped and rebuilt from `form_data` at any time.

- **Touched** [M: count]: option 1's files; a table and a schema-12 step with a backfill
  ([app_database.dart:40](https://github.com/DataRun-ye/data-run-mobile/blob/92363fe544d050ab0fcf6fbedb9c3405419b25c7/lib/database/app_database.dart#L40));
  the generated code; and upkeep at every write of `form_data`. Those are five statements in three files
  ([data_submissions_dao.dart:167-213, 267-275](https://github.com/DataRun-ye/data-run-mobile/blob/92363fe544d050ab0fcf6fbedb9c3405419b25c7/lib/database/dao/data_submissions_dao.dart#L167-L275),
  [record_placement.dart:358, 634-664](https://github.com/DataRun-ye/data-run-mobile/blob/92363fe544d050ab0fcf6fbedb9c3405419b25c7/lib/data/record_placement.dart#L358-L664),
  and [`form_instance.dart`](https://github.com/DataRun-ye/data-run-mobile/blob/92363fe544d050ab0fcf6fbedb9c3405419b25c7/lib/features/form_submission/application/element/form_instance.dart) through the data access object), plus two soft deletes. One SQLite trigger on
  `data_instances` could instead rebuild a record's index from `json_each`, which would also cover writers added
  later [R].
- **Risks:** the index drifting from the document when a later writer skips it (the trigger prevents this), and a
  backfill at upgrade on a phone holding unsent work. The backfill is bounded: 53 ms for 2,009 records × 20 rows on
  the laptop [M].
- **Gain** [M]: a code lookup takes 0.002 ms instead of 0.1-34 ms, and re-indexing a record costs 0.04-1.2 ms per
  save. At V1's sizes, the lookup without an index already fits easily inside a scan's feedback time [R].
- **Work redone if taken later:** only the body of the lookup, as long as the scanned-code work keeps rule 2.

### 3. Rows as their own records on the phone, still sent inside the document

A row table replaces the lists in `form_data`. The document is assembled again for the form and for the upload.

- **Touched** [M: count]: a migration that rewrites every stored record. The stored document is read by 14 files: 11
  through `formData`, the upload's `toUpload`, and 2 files whose 3 SQL statements read `form_data` with `json_tree`.
  It is written by 3 files, and the form builder takes its initial values from it.
- **Risks:** the list sync keeps a household added on the phone only while an unsent record uses it. It finds those
  records with `json_tree` over `form_data`
  ([reference_entry_repository.dart:190-197, 241-252](https://github.com/DataRun-ye/data-run-mobile/blob/92363fe544d050ab0fcf6fbedb9c3405419b25c7/lib/data/reference_entry_repository.dart#L190-L252)).
  Rows moved out of `form_data` would be missed, and the entries they use deleted [R, from M]. Every record would be
  rewritten at upgrade, on field phones holding unsent work. An older app opening the database after a downgrade
  would find records without their rows
  ([app_database.dart:42-48](https://github.com/DataRun-ye/data-run-mobile/blob/92363fe544d050ab0fcf6fbedb9c3405419b25c7/lib/database/app_database.dart#L42-L48))
  [R].
- **Gain:** saving a row writes only that row, and a split could keep row ids. The form still opens through the
  eager graph, so point 1's costs remain [R]. The normalized tables above were this shape, and were never used.

### 4. Line items as their own entity, server included

Option 3, with rows also getting their own server table and upload shape.

- **Touched** [M: count]: everything in option 3, plus 18 server files that read `form_data` (11 in
  `jpa/datasubmission`), a Liquibase change, the journal's item shapes and conflict detection, rehearsed on staging
  before production.
- **Contract:** phones older than 6.1.0 send no version. On 2026-11-27, 537 of the 619 phones active in the previous
  30 days could not be told apart
  ([active-production-interface.md:18-21](https://github.com/DataRun-ye/data-run-api/blob/292f379dfb55a0f7deff582be3af9eeb52443920/docs/agent-context/active-production-interface.md?plain=1#L18-L21))
  [M]. The embedded upload would have to be accepted alongside the new one for the rest of V1's life [R].
- **Core fit:** the core settles rows per kind of content. They are either part of the record or a stream each, and
  a movement's lines are among the kinds it covers
  ([model/README.md:53](https://github.com/DataRun-ye/datarun-core/blob/3294e1f619070a07ebf7e1307e5852146962f46f/model/README.md?plain=1#L53))
  [M]. Building line items in V1 now would settle that question inside a system whose activities leave at a cut-off
  ([transition/README.md:21-24](https://github.com/DataRun-ye/datarun-core/blob/3294e1f619070a07ebf7e1307e5852146962f46f/transition/README.md?plain=1#L21-L24)),
  and would change the converter's input [R]. The server's own open choice, rows inside the revision or as child
  records (N2), waits on its spike
  ([submissions/README.md:188-189](https://github.com/DataRun-ye/data-run-api/blob/292f379dfb55a0f7deff582be3af9eeb52443920/docs/features/submissions/README.md?plain=1#L188-L189))
  [M].

### 5. Added: rows held as plain values in the form engine

The form engine would hold rows as values and build element instances only for the row being edited. Storage stays
as it is. This is the lever for point 1 (opening, evaluating and saving at hundreds of rows) and for calculations over
a collection of rows. It is a rewrite of the form engine, and doc 06 rules out a speculative lazy graph without a field
symptom
([06, next slice](https://github.com/DataRun-ye/data-run-mobile/blob/92363fe544d050ab0fcf6fbedb9c3405419b25c7/docs/agent-context/06-large-repeat-hang-data-loss.md#next-evidence-driven-slice)).
Scanned-code forms are small; this option belongs to household-scale forms, on a measured symptom. The scanned-code
work keeps it open by never driving row controls itself (rule 4).

## Timing

A synthetic store with the app's shape: one JSON text per record, bale labels as normalized codes (D1), and header
`movement`. The record counts are production's records per user per form: median 8, 90th percentile 48, 99th 275,
maximum 2,009
([summary_volume_test.dart:18-20](https://github.com/DataRun-ye/data-run-mobile/blob/92363fe544d050ab0fcf6fbedb9c3405419b25c7/test/features/form_summary/summary_volume_test.dart#L18-L20)).
These are counts across all forms, and receipts are far fewer. Medians in ms, measured on an Intel Core Ultra 7 laptop
with SQLite 3.45.1 [M]. A field phone is several times slower [S: doc 06].

| Records × rows | All codes of one kind, one read, no index | One code, no index | One code, index | Re-index one record | Backfill |
| --- | --- | --- | --- | --- | --- |
| 8 × 20 | 0.09 | 0.09 | 0.002 | 0.04 | 0.2 |
| 48 × 20 | 0.5 | 0.6 | 0.002 | 0.04 | 1.3 |
| 275 × 20 | 2.6 | 2.9 | 0.001 | 0.03 | 6.4 |
| 2,009 × 20 | 20 | 21 | 0.002 | 0.04 | 53 |
| 275 × 200 | 29 | 34 | 0.002 | 0.5 | 90 |
| 50 × 500 | 17 | 16 | 0.002 | 1.2 | 39 |

Dart decoding of the same documents was not timed; the summary already pays it on each open, off the screen's
isolate.

## Verdicts

| Option | Verdict |
| --- | --- |
| 1 | **Recommended.** It serves every planned feature, fixes the real maintainability risk (one reader), and costs no migration and no contract change. |
| 2 | **Not now, by measurement.** At p99 it saves 3 ms per scan session; the price is a migration and a second copy to keep consistent. It is taken if the owner's check on a low-end phone (Play's internal track) shows the session's read above 100 ms; the app logs that read's time for the check. Only the lookup's body changes. |
| 3 | **Not weighed on its merits.** This study measured options only against the planned features, and it counted today's couplings as costs against this option: the documents to rewrite, the list sync's keep rule reaching into `form_data`, downgrades. Those couplings are migration work or defects to fix, not reasons against the model. A re-weigh on the right model, with a priced path, is queued ([datarun-work#50](https://github.com/DataRun-ye/datarun-work/issues/50), private). |
| 4 | **Not weighed on its merits,** for the same reason as option 3. The unversioned phones are a real contract constraint, met by a minimum app version and a forced update, which the owner allows. The same re-weigh covers it. |
| 5 | **Not for this work.** It is the household forms' lever, to be taken on a measured symptom. |

## Rules for the scanned-code work now, so the options stay open

1. **Rows are read through the row reader.** The phone-wide check and the summary over rows read rows through
   `RecordRows`. No new code walks `form_data` directly.
2. **One lookup for the phone's other records.** `codesOnPhone(activity, kind, exceptRecord)` (working name) returns,
   for each code: its record, that record's day, and the row's position. It covers every form of the activity that
   holds a scanned-code field with the same uniqueness scope, since D5's scope is the activity, not the form
   ([spec D5](https://github.com/DataRun-ye/data-run-api/blob/b19cc7174ad8e838ee87d3af4131e213d76e9a8a/docs/features/scanned-code/spec.md?plain=1#L46)).
   Its first body reads once per scan session (SQL `json_each`, or the reader in an isolate); callers keep the result
   in memory. Option 2 would replace only this body.
3. **The open record keeps an incremental code set** per repeat, held by `FormInstance` and updated on append,
   remove, restore and a code's change. It never walks the element graph per scan and never refreshes every field:
   `warnIfRepeated` did both (point 3), and the list-pick count rebuilds over the graph
   ([form_instance.dart:430-471](https://github.com/DataRun-ye/data-run-mobile/blob/92363fe544d050ab0fcf6fbedb9c3405419b25c7/lib/features/form_submission/application/element/form_instance.dart#L430-L471)).
4. **Rows are written through `FormInstance`.** `appendRow(repeat, values)` fills in the code, the quantity (`(37)`
   or 1, per
   [D2](https://github.com/DataRun-ye/data-run-api/blob/b19cc7174ad8e838ee87d3af4131e213d76e9a8a/docs/features/scanned-code/spec.md?plain=1#L43))
   and the entry method, then saves with `saveFormData(within: row)`. The scan screen never builds row controls or
   opens the row editor. Saving after each accepted label works today; its cost grows with rows, so it is measured on
   the low-end phone at a receipt's size.
5. **The code's identity is the key.** Duplicates are keyed by the identity part of the normalized code (D1): the SSCC
   `(00)` for a bale, the GTIN and serial `(01)`+`(21)` for a net. They are never keyed by the whole string, nor by `_id`
   or position. A bale typed as `(00)` alone, or read without its count barcode, has a shorter string than the same bale
   scanned whole, yet it is the same bale. A row's position appears only in what the user reads ("row 3").
6. **The movement kind is read wherever it lives**, header or row, through the dimensions the reader passes down. The
   check then works for either form shape, whichever the spec's open question chooses.
7. **The server's list reads current state:** the normalizer over `data_submission.form_data`, never
   `analytics.tall_canonical` or `events` (point 5).

## What the summary over rows depends on

- The row reader with inherited dimensions (rule 1). The summary pass already holds each decoded document.
- A counting unit in the layout: records, or the rows of one outermost repeat. Grouping keys may then lie inside that
  repeat. Today they must lie outside every repeat
  ([summary_layout.dart:115-125](https://github.com/DataRun-ye/data-run-mobile/blob/92363fe544d050ab0fcf6fbedb9c3405419b25c7/lib/features/form_summary/application/summary_layout.dart#L115-L125)).
- Grouping by several keys in the summary's source. Totals per movement kind then become a grouping by one dimension,
  whether that dimension sits in the header or in the row. Today's `summaryBy` splits by a choice of the row, within one
  record
  ([form_data_util.dart:58-111](https://github.com/DataRun-ye/data-run-mobile/blob/92363fe544d050ab0fcf6fbedb9c3405419b25c7/lib/core/data_instance/form_data_util.dart#L58-L111)).
  The spec's third option, a split by a choice of the record or of the row
  ([spec.md:82-88](https://github.com/DataRun-ye/data-run-api/blob/b19cc7174ad8e838ee87d3af4131e213d76e9a8a/docs/features/scanned-code/spec.md?plain=1#L82-L88)),
  falls out of this grouping without a new property.
- A choice for nested repeats: count the rows of the outermost repeat, with nested rows flattened the way today's
  path read flattens them
  ([form_data_util.dart:145-155](https://github.com/DataRun-ye/data-run-mobile/blob/92363fe544d050ab0fcf6fbedb9c3405419b25c7/lib/core/data_instance/form_data_util.dart#L145-L155)),
  or count the innermost rows.
- The volume test extended to the row unit, at up to 270 rows a record
  ([web-corrections spec:375](https://github.com/DataRun-ye/datarun-core/blob/3294e1f619070a07ebf7e1307e5852146962f46f/requests/web-corrections/spec.md?plain=1#L375)).

It needs no migration and no server change.

## Findings that belong elsewhere

- **The old analytics (point 5).** Rows removed from a sent record, or given new ids in a later copy, stay in the
  tall and events tables. The pivots read the events
  ([SqlGenerator.java:76-104](https://github.com/DataRun-ye/data-run-api/blob/292f379dfb55a0f7deff582be3af9eeb52443920/src/main/java/org/nmcpye/datarun/etl/pivot/SqlGenerator.java#L76-L104)).
  A read-only count on staging (events whose id is missing from their submission's current `form_data`) would show
  how large the problem is. It belongs to the V1 tidy track, not to this work.
- **The scan-flow design's Q4** says the app has no save path for a record left open. It has one:
  `saveFormData(within:)`. What is missing is `appendRow`, as rule 4 describes.
