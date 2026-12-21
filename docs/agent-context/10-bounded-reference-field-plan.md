# Bounded Reference Field

Role: implementation contract and activation plan

Status: MOBILE PRODUCTION; SERVER `develop`; PRODUCTION ACTIVATION PENDING

Repository evidence was rechecked against mobile production `6.0.2+53` at
`fbd75b48` and server `develop` at `0d83c580` on 2026-07-25. The mobile
field/catalog/upload path is production-installed but inactive until a
Reference form is assigned. The server catalog/upload path is implemented and
tested but not production-deployed. Do not expose a production form using
`Reference` until the deployment, import, and activation gates below pass.

Mutable cross-repository status belongs in
[DataRun API issue #34](https://github.com/DataRun-ye/data-run-api/issues/34).
Mobile-owned activation verification belongs in
[DataRun Mobile issue #33](https://github.com/DataRun-ye/data-run-mobile/issues/33).

## Purpose

Stabilize the existing `Reference` form field as one deliberately narrow,
domain-neutral capability inside the current form and repeat flow.

The initial workflow is rapid entry:

1. shared answers stay outside a repeat and are entered once;
2. one referenced item is selected or created inside each repeat row;
3. the row is saved using the existing `Save and add another` flow;
4. the field stores only the referenced item's UID.

The implementation must not use a campaign concept such as household or
person as a code, table, route, or service name. A form's localized label gives
the field its current business meaning.

## Locked Product Contract

The bounded field:

- reads an offline catalog scoped by organization unit;
- reaches that catalog only through assignments available to the current user;
- displays one server-authoritative name;
- stores one 11-character UID in `formData`;
- supports deliberate offline creation using only a validated name;
- works as an ordinary field and inside top-level or nested repeats;
- preserves the selected or generated UID through edit, restart, and retry;
- prevents the same `Reference` element from selecting one UID more than once
  in one submission;
- carries no targeting, completion, coverage, workflow, or analytical state.

The mobile catalog row is exactly:

```text
uid
orgUnitUid
displayName
```

Since 6.1.3 (schema 9) the row also carries `addedOnPhone`, nullable: true
for an entry the field added on this phone (`insertLocal`) until a list from
the server for its place includes it (`replaceScope` writes it null); null
for every entry stored before schema 9, which counts as the server's. The
owner's go of 2026-12-21 asked for it: a record's move or split must know
which entries it may take along, and a new record's place check which
places have a list from the server. It is no sync state: nothing is sent or
retried by it.

Since 6.1.3 (schema 10) the row also carries `definitionSentDate`, nullable:
when a send from this phone first carried, or may have carried, the entry's
definition. A send writes it with its records' own date (`lastSyncDate`), in
the transaction that marks them uploading, before the request
(`DataInstancesDao.prepareUpload`, `RecordPlacement.dateDefinitionsSent`),
for every entry of a record's own place that the record's data holds, read
as the keep rule reads a record's use: every entry an upload defines, and at
most a uid another field holds, or the entries of a record whose upload
cannot be built. Nothing clears it: not an answer, a lost one, a list sync
(which clears only `addedOnPhone`) or a move. It is a fact apart from
`addedOnPhone`, whose meaning the keep rule relies on, and no sync state
either. Only a change of place reads it: an added entry moves with a record
only while it is null (09, "A Record's Place"). Schema 10 dates, best effort,
the entries stored before it: an entry added on the phone that a record
dated by a send holds takes the earliest such date. It reads the sent
records' data only when such an entry is left to date; a phone from 6.1.2
has none, and reads no record. It cannot know an entry
whose sending record was deleted, or edited away from it, before then, nor
one a build before it moved: those stay null.

Residual (verification V-L8, 2026-12-21; named, not changed): a send dates
the entries of a record whose upload then cannot be built (its form version
missing, an invalid list value), which is not sent. Once that record no
longer uses such an entry, a record never sent that picks it is blocked
from changing place as a pick from the old place's list
(`placementListEntries`), whose advice, to choose the matching entry from
the new place's list, cannot be followed: the server never got it. It is
rare and safe: it blocks, and never corrupts. The person can remove the
entry from the record, or add it again in the new place.

Accepted (data review L6, 2026-12-21): an entry a phone added before
schema 9 (6.1.2 or earlier) carries no marker either, so it counts as the
server's although the server may not list it. The direction is safe: it
blocks and never corrupts. A record that uses one cannot move or split it
to another place (the block names the entry), and its place counts as one
with a list, so the new-record place question is not asked there. No
migration can tell such an entry from the server's: 6.1.2 stored no origin.

The mobile must not add:

- `source`;
- `available`;
- `lastSeenSyncRun`;
- a synchronization-state enum;
- a domain type;
- a submission-level subject column;
- a generic reference-source registry.

`orgUnitUid` is catalog ownership. Assignment and activity provide access and
first-registration context; they do not become catalog identity.

## Evidence And Implementation Status

### Supported foundations

| Current capability | Evidence | Consequence |
| --- | --- | --- |
| `ValueType.Reference` exists on mobile and server | `lib/database/shared/value_type.dart`; `lib/core/form/builder/form_element_control_builder.dart`; server `datatemplateelement/enumeration/ValueType.java` | No new form field type or template-schema property is needed. |
| Active builders use `FieldInstance<String>` and `FormControl<String>` | `lib/core/form/builder/form_element_builder.dart`; `lib/core/form/builder/form_element_control_builder.dart` | A Reference value can remain a UID string in whole-form JSON. |
| Form entry carries assignment, template, version, and submission IDs | `lib/features/form_submission/application/element/form_metadata.dart`; `lib/features/form_submission/application/form_flow_bootstrapper_controller.dart` | The field can resolve assignment scope without a new submission column. |
| Assignments already contain activity, team, and org-unit UIDs | `lib/database/tables/assignments.table.dart`; `lib/database/dao/assignments_dao.dart` | The local assignment can resolve the catalog org unit. |
| Available forms come from `assignment_forms` | `lib/data/form_template_list_service.dart`; `lib/database/dao/form_template_versions_dao.dart` | Filtering the assignment-form response is an effective old-client gate. |
| Drafts pin a concrete form-version UID | `lib/database/tables/data_submissions.table.dart`; `lib/database/tables/form_template_versions.table.dart` | Upload extraction can use the exact template that created the draft. |
| Submission values are one JSON object | `lib/database/tables/data_submissions.table.dart` | Reference stays in `formData`; no normalized reference-value table is needed. |
| Repeat rapid entry already exists | `lib/features/form_submission/presentation/section/repeat_table.widget.dart` | No queue, entry-session, or subject workflow should be introduced. |
| Submission upload is centralized | `lib/features/data_instance/application/submission_upload_service.dart`; `lib/database/extensions/data_submission.extension.dart` | One upload decorator can own transient reference definitions. |
| Production migration fixtures exist | `test/dev/app_database_migration_test.dart`; `test/fixtures/database/schema_v3.sql` | Schema 3/4/5/6 to 7 preservation is characterized. |

### Delivery status

| Area | Current status | Evidence |
| --- | --- | --- |
| Server catalog, paging, capability gate, and scope guard | Implemented and tested on server `develop`; not deployed to production | `09b9b27d` |
| Server upload extraction, resolution, and transaction boundary | Implemented and tested on server `develop`; not deployed to production | `8fa1d7ac` |
| Mobile schema 7, bounded catalog repository, and paging sync | Implemented and tested on mobile `develop` | `585df63e` through `230a493a` |
| Successful-empty assignment-form replacement | Implemented and tested on mobile `develop` | `7d4244a2` |
| Mobile extraction and upload definitions | Implemented and tested on mobile `develop` | `e0c744f3`, `cedbb9f4` |
| Field UI, offline creation/search, duplicate prevention, and restored display | Implemented, tested, and exercised against local staging | `3f3ea57b`, `6051359f` |
| Production server deployment, catalog import, form assignment, and campaign activation | Pending | Activation sequence below |

No captured production form under `test/fixtures/live_forms/` used Reference
before this work. The metadata-submission, Party, and
`resourceMetadataSchema` surfaces do not provide this capability and were not
revived.

## Field Contract

### Form configuration

The existing form shape is sufficient:

```json
{
  "type": "Reference",
  "name": "configuredReferenceField",
  "label": {
    "ar": "Campaign-specific label",
    "en": "Campaign-specific label"
  },
  "mandatory": true
}
```

Version 1 has one source: the org-unit catalog defined here. It has no
`resourceType`, schema selector, provider dispatch, or domain-specific mode.

### Runtime scope

The field reads `FormMetadata.assignmentId`, resolves the local assignment,
and obtains its `orgUnitUid`. Missing assignment or org-unit context is an
unsupported configuration error. The field must not query a global list or
infer scope from another submission.

For Reference-enabled work, activity and org unit are immutable properties of
an issued assignment UID. Moving the work to another activity or org unit
requires a new assignment UID. The server foundation must reject such scope
mutation once an assignment exposes a Reference form; this avoids adding
duplicated scope columns to every submission.

### Stored value

The control and `formData` store only:

```json
"configuredReferenceField": "a1234567890"
```

A repeat row still has its separate `_id`; Reference never reads, writes, or
mentions repeat identity.

### Selection and local creation

Selecting an existing item:

1. resolves a row under the current org unit;
2. writes only its UID to the control;
3. does not insert a duplicate catalog row;
4. restores the same visible and selected item when reopened.

Creating a missing item:

1. is an explicit secondary action after showing matching search results;
2. validates and normalizes the entered display name;
3. generates one client UID using `CodeGenerator.generateUid()`;
4. inserts `uid`, `orgUnitUid`, and `displayName`;
5. selects that UID;
6. persists it when the repeat row or form is saved.

The name is whitespace-collapsed and trimmed before insertion. New names use
the active `ArEnFullNameValidator` behavior: supported Arabic/Latin name
characters and at least four valid name parts. Imported names are not
revalidated, because earlier campaigns may contain three-part names.

The server must implement the same new-name behavior from shared contract
fixtures; no equivalent server validator exists today.

### UID validation

Reference gets a focused validator matching the server contract:

```text
^[a-zA-Z][a-zA-Z0-9]{10}$
```

Do not broaden this slice by changing validation for every other UID-valued
field. The current general mobile `UidValidator` accepts a numeric first
character and may have compatibility consumers.

### Duplicate selection

Within one submission, one `Reference` element path cannot contain the same UID
twice:

- options used by another occurrence are visible but disabled;
- an occurrence being edited may retain its own current UID;
- clearing or deleting an occurrence releases its UID;
- a form validator enforces the rule independently of picker state;
- dormant repeat rows and nested repeat rows are included without hydrating
  every row;
- historical duplicates remain visible and invalid, never auto-cleared;
- another Reference element or another submission may use the same UID.

The duplicate set is derived from current form values. It adds no persisted
state.

### Missing display row

If saved `formData` contains a UID absent from the local catalog:

- preserve the UID;
- show a neutral localized fallback containing a shortened UID;
- do not fabricate a name or silently clear the value;
- do not offer the missing item as a new selectable option.

At upload, the server alone decides whether the UID is a known acceptable
identity or an unknown identity missing a definition.

## Mobile Persistence

Mobile schema 7 adds one per-user table:

```text
reference_entries
  uid            primary key
  orgUnitUid
  displayName

index: orgUnitUid + displayName
```

There is no foreign key from a submission to this cache. Catalog changes must
never cascade into `formData`.

The migration must prove:

- production schema 3 upgrades to 7;
- current schema 6 upgrades to 7;
- submissions, whole `formData`, assignment forms, templates, and sync
  summaries remain unchanged;
- obsolete physical tables intentionally preserved for compatibility, notably
  `metadata_submissions`, remain untouched;
- generated Drift schema code is updated intentionally.

No normalized-name column is added initially. Database-backed search is
characterized with at least 1,500 rows under one org unit before another
persisted projection is considered.

## Catalog Synchronization

### Endpoint and authority

Use one authenticated paginated endpoint under an assignment context:

```text
GET /assignments/{assignmentUid}/referenceEntries
```

The server:

- proves that the assignment belongs to the current user's accessible work;
- proves that the current user may add submissions to a Reference-capable form
  on that assignment;
- derives activity and org unit from that assignment;
- returns a standard `PagedResponse` of UID/name/org-unit rows;
- uses a stable UID ordering for page boundaries;
- never accepts an org-unit UID from the client as authority;
- returns no submission, targeting, coverage, or workflow state.

Illustrative response:

```json
{
  "paged": true,
  "page": 0,
  "totalPages": 2,
  "totalElements": 150,
  "size": 100,
  "referenceEntries": [
    {
      "uid": "a1234567890",
      "name": "Display Name",
      "orgUnitUid": "o1234567890"
    }
  ]
}
```

The catalog is shared by org unit. When multiple eligible assignments resolve
to the same org unit, the mobile fetches that scope once using one valid
assignment context.

### Mobile sync owner

Add one custom `ReferenceEntryDatasource` implementing
`AbstractDatasource`. Register it after `AssignmentDatasource`.

It must not extend `BaseDataSource`. It:

1. discovers assignment forms with `canAddSubmissions=true` whose latest local
   template contains `Reference`;
2. groups them by local org unit;
3. requests every page through one authorized assignment per group;
4. once a village's pages have all arrived, replaces the phone's copy of that
   village in one transaction (`ReferenceEntryRepository.replaceScope`);
5. records one retryable sync-resource outcome;
6. restarts from the first page on retry.

Since 6.1.3, a village's successful list is the phone's list for that
village: a known UID's server name refreshes the local display name, new
entries are added, and entries the server no longer lists are dropped. A
successful empty list means the village has none. A village whose fetch fails
keeps its copy as it was, earlier pages included. Before 6.1.3 the sync only
added and updated.

No entry that work on the phone uses, or could use, is dropped. Each
village's replace decides inside its own transaction, and the phone's one
database connection runs nothing else until it ends. It drops an entry only
when all of these hold:

- the entry was on the phone when the sync began (`findUidsByScope`), so a
  household added during the sync stays;
- no record not yet sent (draft, finalized, failed, refused or uploading)
  uses it at that moment (`findUidsUsedByUnsentRecords`, read in the same
  transaction);
- no form is open (`anyFormOpen` in `form_scope.dart`): a pick or an added
  household lives only in the form until it is saved;
- the run is not cancelled: by the sync screen's «إيقاف والمزامنة
  لاحقًا», or by the session's end (a logout, a practice day's end, a
  session revoked or expired). A cancel stops the run: no village starts after it, and no
  village's list is replaced.

A run nobody cancels, as a sync behind the home is while the person
works, drops under the first three alone (decision D1 (a), 2026-12-21):
they carry the safety
(`test/data/list_sync_nobody_cancels_test.dart`: a household added, a
draft saved, a form open, a record sent, a record moved and a record
split, each while the run is on). One case keeps nothing: a record made
while the run is on, with an entry the server no longer lists, sent and
accepted before that place's replace. The entry is dropped on the phone
while that sent record names it; it comes back when the server's list
names it again. It is pinned by the same test. It needs no server
deletion: an entry added on the phone and left unused (its form
discarded) drops the same way when a record made during the run picks
it and is sent and accepted between the server building that place's
list and the phone's replace (a window under a second); the next sync
brings it back.

Households added on the phone therefore stay available for their record's
upload. The marker agrees: a listed entry loses it; one not listed that an
unsent record uses keeps it; one nothing uses goes. An entry added on the
phone that the server lists under another place takes the server's place
instead of failing the sync; an unmarked one in another place still fails
it. Under the move's rule (09) neither a moved record's own send nor any
other send carried the entries it takes along (`definitionSentDate`), so
only what schema 10 could not date leads here: an entry a build before it
moved, or one whose sending record was deleted, or edited away from it,
before it. A record that uses the entry elsewhere is then refused E4119
until it moves back to the entry's place, which the move allows: an entry
already in the target place neither blocks nor moves.

A record that never left the phone (no `lastSyncDate`, see 09, "A
Record's Place") may move or split to another place with the entries added
on the phone that only it uses and whose definition no send carried. The
marker says only that no list sync has listed an entry yet, not that the
server lacks it; the date says that a send carried, or may have carried,
its definition, and stays.

An incoming UID already cached under another org unit is a typed
synchronization conflict. The mobile preserves its existing row and fails that
resource sync; it never moves identity between org units through upsert.

Paging follows the server's existing `page`, `size`, and `totalPages`
convention. Do not add a second cursor protocol or depend on an unbounded
`paged=false` response.

This rule deliberately avoids an `available` column, run markers, staging
tables, and interpreting a network failure as deletion. On a laptop, a sync
of 300 villages of 400 names (3,000 records, 600 unsent) took 4.6 s when the
server dropped a tenth of the entries and 2.9 s unchanged, against 2.6 s and
2.3 s before the replace. The unsent-record lookup is one 3 ms pass at the
start, and again inside each village's transaction only when that village
still has something to drop
(`test/dev/reference_list_replace_measurement_test.dart`).

Assignment access controls whether the form workflow is reachable. Removing
assignment access does not erase catalog identity or saved form values.

### Search

Search is database-backed by `orgUnitUid` and display name, debounced, and
limited or paginated. The widget must not materialize the complete catalog on
each rebuild or keystroke.

## Submission Upload

### Request shape

Each existing submission request may add one optional transport-only property:

```json
{
  "...existingSubmissionFields": "...",
  "referenceDefinitions": [
    {
      "uid": "a1234567890",
      "name": "Display Name"
    }
  ]
}
```

`referenceDefinitions`:

- remains optional for old and non-Reference clients;
- is never stored in mobile `DataInstances`, server `DataSubmission`, or
  `formData`;
- is rebuilt on every retry;
- includes every locally resolvable UID actually referenced by that one
  submission, regardless of whether the row originated locally or remotely.

No pending flag or separate ensure/outbox workflow is needed. A server-known
UID makes a repeated definition harmless; a server-unknown UID uses the
definition for idempotent creation.

### Mobile upload owner

Introduce one focused `ReferenceUploadPayloadBuilder`, used only by
`SubmissionUploadService`. For each upload candidate it:

1. loads the submission's pinned `form_template_versions` row;
2. identifies the template's `Reference` element paths;
3. extracts actual UID values from ordinary, repeat, and arbitrary
   nested-repeat JSON;
4. resolves available names from `reference_entries`;
5. attaches deduplicated definitions to that submission's existing upload map.

Introduce one template-aware `ReferenceValueExtractor` shared by upload
preparation and duplicate derivation where their inputs overlap. Do not reuse
`FormDataUtil.getRawByPath` or the server flattening utility; neither proves
arbitrary nested-repeat traversal.

Contract fixtures must cover:

- an ordinary Reference field;
- a Reference in a repeat;
- a Reference in a nested repeat;
- multiple parent repeat rows;
- null, missing, malformed, and duplicate values;
- another String field at a similar path that must not be extracted.

A missing local name simply omits that definition. The server may accept a
known UID; an unknown UID without a valid supplied name fails clearly.

### Server request handling

Add `referenceDefinitions` to `DataSubmissionV1Dto` as a request-only
collection and explicitly ignore it in `DataSubmissionV1Mapper`. Keep each
DTO associated with its mapped submission during preprocessing.

Reference resolution is an explicit phase after the current access and
composite validators finish. Do not register it inside the unordered
`List<SubmissionValidator>`.

For each submission, `ReferenceSubmissionResolver`:

1. uses the now validated assignment-derived activity and org unit;
2. loads the pinned form version;
3. extracts actual Reference UIDs with the same contract fixtures as mobile;
4. rejects supplied definitions not used by that submission;
5. accepts a known UID only in the derived org unit;
6. never overwrites a known UID's name or first-registration lineage;
7. creates an unknown UID only with a valid matching definition;
8. rejects an unknown UID without a name;
9. rejects a UID owned by another org unit.

### Transaction and bulk behavior

Current submission preprocessing runs outside the transaction opened by
`DefaultDataSubmissionService.upsertAll`. The implementation must move the
transaction boundary outward.

The smallest owner is the public V1 `upsertAll` coordinator:

```text
transaction starts
  map DTOs while retaining definitions
  validate access
  run existing assignment/form-version enrichment
  resolve/create references
  persist the complete submission bulk through DataSubmissionService
transaction commits
```

An exception at any stage rolls back new catalog rows, submissions, and outbox
rows participating in that transaction. A rollback integration test is
mandatory.

Version 1 preserves the active all-or-fail request behavior:

- the mobile sends the selected submissions in one bulk request;
- one validation or persistence exception fails the request;
- the mobile marks every attempted submission `syncFailed`;
- retry rebuilds definitions and reuses the same submission and Reference UIDs.

The current mobile response parser also supports a server summary containing
some accepted and some rejected submission UIDs. Preserve that compatibility
path. Reference resolution itself does not introduce such partial server
processing: a thrown Reference error still fails and rolls back the complete
request.

## Server Catalog And Lineage

The canonical server entity contains:

```text
uid
displayName
orgUnit
firstRegisteredActivityUid   nullable, immutable
```

It extends the existing identifiable/audited base, which supplies the internal
26-character ID and `createdBy`, `createdDate`, `lastModifiedBy`, and
`lastModifiedDate`. No `source` column is added.

Creation rules:

- existing UID: preserve canonical name, org unit, and first-registration
  audit;
- new UID: use the client-generated UID, server-derived org unit, validated
  assignment activity, and authenticated audit identity;
- retry: find the same UID and do not rewrite lineage;
- later activity: reuse identity without changing first activity.

Historical import:

- preserves or generates a canonical 11-character UID;
- records the identifiable previous activity as first registration;
- uses a deterministic migration/system audit identity;
- leaves first activity null when historical origin is not provable;
- never attributes import lineage to the first device that downloads it.

The upload response needs no per-reference `created` or `existing` result.
Persisted server lineage is sufficient for version 1.

## Automatic Old-Client Gate

This capability already requires server changes, so the old-client gate is
included in the server foundation rather than relying on a manual device list.
It is intentionally not a generic capability framework.

The exact bounded protocol is:

```text
old client: GET /assignments/forms?paged=false
new client: GET /assignments/forms?paged=false&referenceVersion=1
```

The server treats a missing value as version 0:

- version 0 excludes assignment forms whose latest version contains a
  `Reference` element;
- version 1 includes them when ordinary access rules allow;
- non-Reference assignment forms are unchanged.

The filter applies only to `assignments/forms`. Old clients may cache template
JSON, but `FormTemplateListService` cannot offer a form without its
`assignment_forms` row.

Two supporting requirements close current blind spots:

1. After a successful assignment fetch, the mobile also fetches assignment
   forms when the assignment list is empty. A successful assignment-form
   response atomically replaces local `assignment_forms` even when its
   flattened list is empty. A failed assignment or assignment-form response
   preserves the previous rows for offline use.
2. The initial Reference campaign uses a new form-template UID. It must not
   turn the latest version of a form with old-client drafts into a Reference
   form, because filtering that template could also remove edit access to its
   older pinned drafts.

Tests must prove old requests cannot see Reference forms, version 1 requests
can, ordinary forms remain visible, successful-empty replacement clears local
rows including when the assignment list is empty, and fetch failure preserves
local rows.

## Delivery Sequence

The numbered items below are milestones, not instructions to combine all their
bullets into one PR. Every distinct cleanup, prerequisite, or behavior change
must be handled as a bounded unit:

1. discover and prove its active path, existing behavior, and production risk;
2. define the smallest plan, ownership boundary, checks, and acceptance state;
3. make and verify only that change;
4. close it before starting the next unit.

Do not hide preparatory cleanup inside feature implementation or expand a unit
because adjacent debt was discovered. Required debt becomes an earlier bounded
unit; unrelated debt stays deferred. If discovery contradicts this plan,
revise and review the affected contract before changing code.

Do not start campaign activation with only part of this sequence deployed.

### 1. Shared contract characterization — characterized in both repositories

- add a neutral form fixture with ordinary, repeat, and nested-repeat Reference
  paths;
- add shared JSON extraction cases consumable by mobile and server tests;
- lock UID and new-name normalization/validation cases;
- characterize duplicate selection and missing-name behavior;
- characterize database search with at least 1,500 rows.

No runtime behavior changes in this slice.

### 2. Server catalog, read API, and compatibility gate — implemented on `develop`

- record the deployed server revision and Liquibase state, and verify the
  audited endpoint call paths still match;
- add the neutral audited catalog and Liquibase migration;
- add access-scoped paginated reads;
- add `referenceVersion=1` filtering to `assignments/forms`;
- reject activity/org-unit mutation for Reference-enabled assignment UIDs;
- use batched latest-template lookup rather than one query per form;
- test existing non-Reference responses, old-client filtering, and assignment
  scope-mutation rejection;
- deploy without assigning a Reference form.

### 3. Server upload resolution — implemented on `develop`

- add the request-only DTO definitions;
- implement template-aware extraction and explicit resolution;
- move the V1 bulk transaction boundary outward;
- test known, new, retry, wrong-org-unit, stale-name, malformed UID,
  unknown-without-name, unused-definition, import-lineage, old payload, and
  complete rollback cases;
- deploy while the feature remains unassigned.

### 4. Mobile schema and catalog sync — implemented on `develop`

- add schema 7 `reference_entries`;
- prove schema 3 and 6 upgrades;
- add the focused repository and custom paginated datasource;
- register it after assignment synchronization;
- correct successful-empty `assignment_forms` replacement;
- test paging failure, retry from page one, name refresh, local-row retention,
  cross-org UID conflict, zero assignments, access loss, and bounded search.

### 5. Mobile field and upload integration — implemented and staging-smoked

- replace the hardcoded incomplete Reference widget/provider;
- add the focused UID validator;
- add database search, selected-value restoration, and explicit local creation;
- add duplicate exclusion and validation;
- add the shared extractor and upload payload builder;
- advertise `referenceVersion=1` on the one assignment-form request;
- remove superseded metadata-reference source files only after references prove
  they are unused;
- keep the physical legacy `metadata_submissions` table unchanged;
- run focused form, upload, and migration tests.

### 6. Device and campaign activation — pending

- install the complete mobile build through the production signing path;
- import prior catalog identities with truthful lineage;
- create a new form-template UID using Reference inside the existing repeat
  flow;
- keep shared answers outside the repeat;
- verify old-client and new-client assignment-form responses;
- smoke initial sync, offline search, local creation, save-and-add-another,
  nested repeat, edit/reopen, draft/restart, finalization, failed-upload retry,
  known identity, new identity, and server lineage;
- assign the form only after every gate passes.

## Acceptance Gates

- Existing non-Reference forms and payloads are unchanged.
- Old clients cannot receive an assignment form requiring Reference.
- The first Reference workflow uses a new template UID.
- Shared outer answers are entered once.
- Existing repeat `Save and add another` remains the rapid-entry flow.
- The field stores only a UID, never a name or object.
- The mobile catalog stores only UID, org unit, and display name; since
  6.1.3, besides, the two local facts a change of place reads
  (`addedOnPhone`, schema 9; `definitionSentDate`, schema 10), neither a
  sync state.
- No domain name appears in implementation ownership.
- No source, pending, availability, run-marker, or workflow state is added.
- New names follow the agreed four-part contract; imported names remain usable.
- Local creation generates one UID and preserves it through restart and retry.
- A saved field reopens with the same visible and selected item.
- The same Reference element cannot select one UID twice in one submission.
- Nested-repeat extraction passes the shared contract fixtures on both sides.
- Search never loads the whole catalog on each widget rebuild.
- Interrupted catalog sync does not erase prior or locally created rows.
- Successful empty assignment-form sync removes stale access rows.
- Missing display data never clears a saved UID.
- Definitions are transient and reconstructed from the pinned template.
- Existing submission requests without definitions remain accepted.
- Server identity, canonical name, and lineage are not overwritten by retry.
- Server derives org unit and activity from validated assignment context.
- Reference-enabled assignment scope cannot change under an existing UID.
- Catalog creation and complete bulk submission persistence are atomic.
- One invalid bulk item rolls back the complete request.
- Mobile retry keeps the same submission, repeat, and Reference UIDs.

## Deferred Boundaries

The following are not partial version-1 features:

- domain-specific subject or household modeling;
- one submission per referenced item;
- submission-level subject identity;
- targeting, coverage, acceptance, flagging, or processing pipelines;
- workflow queues or carry-forward sessions;
- canonical-name edits from the data-entry field;
- activity-specific display aliases;
- automatic same-name merging;
- historical submission conversion;
- generic reference providers;
- unrelated large-repeat optimization.

Individual catalog deactivation is a separate bounded capability. If it is
required for the campaign, complete it before activation using sparse state:

```text
server reference_entry_deactivations
  referenceUid
  audit fields

mobile reference_entry_exclusions
  referenceUid
```

A successful scoped sync replaces the small exclusion set atomically; a failed
sync preserves it. Search excludes those UIDs from new selection while saved
values still resolve and remain visible. Reactivation removes the exclusion.
Do not infer deactivation from an omitted catalog page.

## Known Version-1 Limits

1. Two offline users can create different UIDs for the same real-world item.
   Names are not identity and are never auto-merged.
2. A local row never referenced by a submission remains local; this is the
   intentional cost of avoiding durable pending state.
3. A saved unknown UID with no local name can be accepted only if the server
   already knows it; otherwise upload fails without fabricating a name.
4. Historical identity with unprovable origin has null first-activity lineage.
5. Lineage is not available offline because it is not part of the three-column
   mobile projection.
6. Version 1 bulk upload is all-or-fail, matching the active server and mobile
   failure path.
