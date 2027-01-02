# Config Fetching And Offline Cache Map

Generated: 2026-07-10
Reconciled: 2026-07-24 against production `v6.0.0+50`; the route readers
and the consumer contract: 2026-12-21 (`release/6.1.3`); the deletions of
C2 (schema 11): 2026-12-21

Scope: server-to-local fetching for configuration, metadata, assignments, forms, options, org units, teams, and related rows needed for offline work. This complements `01-production-code-path-map.md` and `02-form-flow.md`; it does not remap form rendering or submission save internals except where those depend on synced config.

Status legend:

- ACTIVE-CORE: removing the path without replacement breaks login/config sync, offline assignment/form access, or form loading.
- ACTIVE-SUPPORT: reached and useful to sync/UI, but not itself a core offline capability.
- ACTIVE-SEPARATE: core reachable path outside the bulk config sync loop.
- REGISTERED-UNUSED: fetched/written because it is registered, but no active consumer was found.
- SCHEMA-ONLY: table exists without a proven active reader; dropping it still requires a migration.
- INACTIVE: present but not referenced by active runtime flow found in this scan.
- INCOMPLETE: looks like unfinished feature work.
- LEGACY-RISK: old or duplicate-looking code that could be mistaken for the active path.
- UNKNOWN: cannot prove either way from static references.

## Executive Map

Active sync path:

1. The session's one sync (`SyncManager`, registered in the session's scope by `registerSessionSync`) runs: on the sync screen after a login (the first sync blocks), behind the home at start or when the app returns from the background when one is due (`SyncScheduler.startIfDue`), and from the drawer or «زامن الآن» on the sync screen, which observes it.
2. Every trigger calls `SyncManager.syncAll()`, or `retryFailed()` when only the resources whose last run failed are due; a trigger during a run joins it.
3. `SyncManager` takes the `AbstractDatasource` instances registered in the session's scope, read from that scope by its name (an open form's scope on top holds none).
4. Each registered datasource fetches one server resource through `BaseDataSource.syncWithRemote()`.
5. The base datasource reads the answer's list through its route's reader (`lib/datasource/readers`, "The Consumer Contract" below), upserts the rows in a transaction in batches of 500, replaces child rows by parent, disables the stale rows the answer leaves out, and writes a `sync_summaries` row. What the readers dropped is reported once per run.
6. Offline screens later read only local Drift tables through DAOs/managers.

Primary active config store:

- A per-user Drift database opened as `datarun_<username>.db`.
- Form definitions are cached as `form_templates` plus `form_template_versions`.
- Form elements live inside JSON/text columns on `form_template_versions.fields` and `sections`.
- Assignment access lives in `assignments` plus `assignment_forms`.
- Place, activity, team and option metadata live in their own local tables. Form field definitions live in cached template-version JSON; the unused `data_elements` sync/table path was removed in schema 6, and the unused projects, levels, form permissions and users tables in schema 11.

## Active Trigger And Session Setup

| Area | Classification | File path | Evidence | Confidence | Why it matters |
| --- | --- | --- | --- | --- | --- |
| Login-triggered initial sync | ACTIVE-CORE | `lib/features/login/application/login_controller.dart` | Successful `AuthManager.login(...)` is followed by `replaceWithSyncResourcesView()`. | High | Fresh login always enters metadata/config sync before home. |
| Startup-triggered sync | ACTIVE-CORE | `lib/features/startup/application/startup_coordinator.dart` | After auth initialization: the session's first sync not done, the sync screen when online (the home offline); with the server's `backgroundSync` off, a due sync opens the sync screen too (`shouldSync`), as before 6.1.3; otherwise the home shows at once and `SyncScheduler.startIfDue` starts the session's sync behind it when one is due and the phone is online (the connection check runs behind the home). | High | Existing users refresh config without waiting at start. |
| Foreground-triggered sync | ACTIVE-CORE | `lib/features/sync/presentation/sync_when_resumed.dart` | Above the navigator (`MaterialApp.builder`): when the app returns from the background (hidden, then shown) with a session open, `startIfDue` runs, whatever screen shows, a form included. A return of focus alone (the notification shade, a permission prompt, the share sheet, Play's update dialog, which Android reports as inactive then resumed) starts nothing. When no run starts and the phone's clock is wrong, it asks the server's settings alone (the run's first request), whose answer records the server's time: one request, never the warning's and the run's together. No OS network-event trigger. | High | A phone left open for days syncs when due. |
| Manual refresh | ACTIVE-CORE | `lib/features/home/presentation/drawer/app_drawer_sync_item.dart`, `SyncNowButton`, `startSyncNow` | Since 6.1.3 the drawer's «زامن الآن» and the home's (its empty states, the data-old line) start the session's sync behind the home, joining a run on, as an automatic one runs; with `backgroundSync` off they open `SyncResourcesView`, which joins a run on or starts one. A manual sync is always possible. | High | Users can explicitly refresh offline config. |
| Sync due decision | ACTIVE-CORE | `lib/core/sync/sync_scheduler.dart` | `due` (`isDue`), once `retryWait` has passed since the session's last run started (`last_attempt_time:<localId>`, recorded at each run's start): an hour after a run that completed or a first failure; after runs that did not complete it doubles with each (1, 2, 4, 8 hours; `runs_since_complete:<localId>`), at most `syncIntervalHours`. Then every resource (`syncAll`) when the server's `syncIntervalHours` (24 by default) has passed since every resource last synced (`LAST_SYNC_TIME`: the resource that synced longest ago, once all have since their last failure), or that time is in the future (a phone clock corrected backwards); else the resources to retry (`retryFailed`, `resourcesToRetry`): those whose last run failed (`resources_to_retry:<localId>`, kept across restarts), and, once the first sync has completed, the forms' step while the form versions are stored in an older format than the app's (`formVersionsBehind`, `form_versions_format:<localId>`, absent for versions an app up to 6.1.3 stored, which lack `scan`: the first sync after the update fetches every version again, the forms' step alone, one request, after `retryWait` as any due sync; a failure retries that step alone, the wait doubling); else, before the first sync completes, every resource. A last run dated in the future waits nothing. `shouldSync` (start, blocking): online, and the first sync not done (whatever its last run) or due. Since 6.1.3 the phone keeps no interval of its own: the Settings screen's dropdown (default 15 days) and its stored choice are gone; a successful sync forgets the stored choice. | High | Offline startup does not force config fetch; existing local DB remains the source. |
| Session sync owner | ACTIVE-CORE | `lib/core/sync_manager/sync_manager.dart`, `lib/di/init_active_session_scope.dart` (`registerSessionSync`) | One lazy singleton per session scope, disposed with the scope. It records each run's start and how it ended (`last_run_outcome:<localId>`: started, complete, partial, failed, cancelled; "started" left by a run the app's end cut off), each resource's result (`resources_synced:<localId>`, when each last synced, none kept before 6.1.3, when each counts as synced at the last sync, `LAST_SYNC_TIME`, recorded once every resource had; `resources_to_retry:<localId>`), and a sync that completes (`SYNC_DONE`, `LAST_SYNC_TIME`); keeps each resource's latest status (`resourceStates`), says whether a run is on (`isRunning`, `running`) and announces a run that stored anything (`configurationChanged`; the home, the place list, the summary and the records table read again once shown). Its cancel is the sync screen's «إيقاف والمزامنة لاحقًا» or the session's end (`SessionOperationTracker`'s stopping listener, `isStopping`): the run's requests carry its cancel token (`RequestCancellation`, given by `DefaultHttpAdapter` to every request made in the run's zone), so the request in flight ends at once and the run stops; a trigger after the session's end starts nothing. Uploads carry no token. | High | A run has one owner whatever screen shows; a session's end, and the next login, never wait for a download. |
| Sync screen | ACTIVE-CORE | `lib/features/sync/presentation/sync_resources_view.dart`, `lib/features/sync/application/sync_resources.controller.dart` | The routed view triggers `SyncResourcesController.triggerSync()` after its first frame: it starts a run when none is on, or joins the one on, showing its earlier resources; it observes the session's sync, never owns it. Failed or partial runs stay visible and can retry only failed/unattempted resources (the set the phone keeps, after a restart too); home 2 s after a run that completes. Leaving the screen leaves the run on; only its cancel stops it. | High | Failed refreshes no longer advance metadata or force successful navigation, while already persisted resources are retained. |
| User profile fetch | ACTIVE-SEPARATE | `lib/core/auth/auth_api.dart` | Login posts to `/api/v1/authenticate`; profile fetch reads `/api/v1/myDetails` and converts authorities before `UserSession.fromJson`. | High | User/session config is fetched before bulk sync and saved outside the bulk datasource list. |
| User session activation | ACTIVE-CORE | `lib/core/auth/auth_manager.dart` | Login stores the profile and complete token pair, writes the active-user marker as the commit point, then opens/registers the user-scoped `AppDatabase` and calls `registerUserConfigurationDatasources`. Partial persistence or scope activation is rolled back. | High | Bulk sync only works after the committed session, per-user DB, and configuration datasources are registered. `AppDatabase` is the single database owner. |
| Per-user database file | ACTIVE-CORE | `lib/database/db_factory/platform_app.dart` | Opens `UserFileManager(userId).getUserFile('datarun_$userId.db')` and uses a background Drift connection. | High | Offline metadata is scoped by username. |

## Active Bulk Sync Registration

The runtime datasource list is explicitly registered in `lib/di/init_active_session_scope.dart`. Registration proves that a source executes; it does not prove its stored rows are required by a production feature.

Registered as `AbstractDatasource` and therefore collected by `SyncManager`:

1. `ActivityDatasource`
2. `OrgUnitDatasource`
3. `OptionSetDatasource`
4. `DataFormTemplateDatasource` (with the versions' route)
5. `TeamDatasource`
6. `AssignmentDatasource` (with the grants' route)
7. `ReferenceEntryDatasource` (the household lists, after the assignments)

The former concrete `UserDatasource` registration had no resolver/caller and was removed. Login still fetches the user profile through `AuthApi.getUserProfile()` before this list is registered.

Since 6.1.3 (C2) the app no longer syncs `projects`, `ouLevels` or `formPermissions`: nothing read what they stored. Their datasources, readers and tables are gone (schema 11); the server keeps the routes for older apps.

Why this matters: changing registration order or list membership changes what the app fetches during config sync. Some tables have foreign keys, so order is not just cosmetic.

## Server-Named Settings (6.1.3)

Since 6.1.3 the app reads named settings from the server, so the server can
switch a feature off or tune it without an app release. Owner:
`lib/core/settings/app_settings.dart` (`AppSettings`, `AppSettingsStore`,
`AppSettingsReader`); tests `test/core/settings/app_settings_test.dart` and
`test/core/sync/app_settings_sync_test.dart`.

**The contract, for the server to implement** (no server serves it yet;
today's servers answer 404, which the app reads as "no settings"):

- Route: `GET /api/v1/appSettings`, authenticated as every other route of
  the sync (the session's bearer token; the app also sends `X-App-Version`).
- Answer: `200` with one JSON object of named settings, for the account
  asked as. A name may be left out.

| Name | Type | Default | Accepted | Effect |
| --- | --- | --- | --- | --- |
| `moveSplit` | boolean | `true` | `true`, `false` | `false` hides a record's move and split. |
| `startConfirmation` | boolean | `true` | `true`, `false` | `false` makes a new record without the question that confirms its place. |
| `home` | string | `"forms"` | `"forms"`, `"places"` | `"places"` opens the current activity's place list over the home, as before 6.1.3 (temporary, as the place list is): when the home is created or the person switches activity, never on a later read; a setting a sync behind the home stored applies when the home is next created. |
| `syncIntervalHours` | integer | `24` | 1 to 720 | The hours after a successful sync when the next is due (at app start, or when the app returns to the foreground). |
| `share` | boolean | `true` | `true`, `false` | `false` hides «مشاركة»: the summary's and the records table's export of this phone's records. |
| `backgroundSync` | boolean | `true` | `true`, `false` | `false`: a sync due at app start opens the sync screen and blocks, and the app returning from the background starts none. Unlike 6.1.2, a run that did not complete is not due again before its wait (an hour, doubling after each that does not complete), so a failing sync does not block every start. `true`: a due sync runs behind the screens. The session's first sync not done blocks at start (online) either way; with the switch on, it also runs behind the screens when the app returns from the background once its wait has passed. |

- A name the app does not know is ignored, so the server may add names
  before the apps that read them ship.
- A name left out, or a value of another type or outside its bounds, is that
  setting's default (a whole number written as `48.0` is read as 48). One bad
  value changes only its own setting.
- The object is the server's whole statement: a `200` replaces what the
  phone kept, so a name the server stops sending returns to its default.
- Any error keeps what the phone last kept (or the defaults): a 404, any
  other status, no connection, a timeout, or a `200` whose body is not a
  JSON object. Two of them also stop the run before any resource, as they
  stop it when a resource meets them: a revoked session (the interceptor
  ends the session there), and a server not reached (no connection or a
  timeout), which leaves every resource to retry ("Connection
  unavailable") instead of each waiting out its own timeout.
- A setting comes with its feature: no name is added to the app before the
  feature it switches exists on the phone, so each name above has a
  feature in this release.

**On the phone:**

- Read first in every sync run (`SyncManager`, for a whole sync and for a
  retry of failed resources), before any resource. Also read alone when
  the app returns from the background, no run starts and the phone's clock
  is wrong (`SyncWhenResumed`; the home's `PhoneClockWarning` shows it):
  its answer, as any server answer, records the server's time, so a clock
  the person has just corrected clears the warning. It is no resource: no
  sync-screen row and no progress; it fails a sync only where a resource
  would have failed it too (no connection). A cancel during the read stops
  the run before any resource, as a cancel between resources does.
- Kept in the app's preferences per session (`app_settings:<localId>`, as
  the sync's own record): the server answers for the account asked as, and a
  practice session keeps its own. Kept as the server's object, name by name
  (a value JSON cannot hold, such as a number too large read as infinity,
  leaves out its own name only), read through the same rules each time.
- Features read them at once (`appSettings`, synchronous): the active
  session's kept settings, or the defaults before any answer, without a
  session, or where no store is registered.
- A changed setting reaches a phone at its next sync: a manual one, or the
  next online start or return to the foreground after the sync interval
  (24 hours by default) since the last. A setting switched off on the
  server (a kill switch) can therefore take up to the interval, and a
  start or a return, to arrive.

## Generic Fetch-Parse-Persist Algorithm

Active implementation: `lib/datasource/base_datasource.dart`, with the route
readers in `lib/datasource/readers`.

| Step | Evidence | Behavior |
| --- | --- | --- |
| Fetch | `BaseDataSource.getOnlineRaw`, `answerList` | GETs `resourcePath`, defaulting to `<resourceName>?paged=false`, and takes the answer's list (`response.data[resourceName]`). An answer without its list, or with something else there, fails the fetch: nothing stored changes, and the resource is retried. A connection failure is persisted as failed and stops the remaining queue until retry. |
| Read rows | `BaseDataSource.readRow`, `RowReader` | Each item goes through its route's reader, in slices of 500 (the screen draws between them). An item the reader cannot read is skipped and reported; its id counts as live, so nothing disables it; an item without an id disables nothing that run. A skipped row does not fail the resource, unless the answer listed rows and none could be read: such an answer is broken (a key renamed, a lazy proxy, a reader's bug), and, as a failed fetch, it stores nothing, disables nothing and fails the resource (`FAILED`), which is retried. The rows are read before the child rows, so a skipped row's children stay as stored. |
| Read child rows | `BaseDataSource.readChildren`, `ChildReplace` | Datasources read their child rows (options, form versions, managed teams, grants) through their readers, with the run's read log, and return the replace that writes them (`ChildReplace`): it exists only once they are read, so a step that failed replaces nothing. Children that were there, none of which could be read (`ChildRows.noneRead`), fail the step the same way (`PARTIAL_ERROR`). A child the reader cannot read names the parent whose stored children stay (`ChildRows`); a row the reader skipped keeps its stored children, and the answer's children of it are not written (`ChildRows.keepChildrenOfSkipped`; every stored child stays when a skipped row had no id). |
| Upsert main rows | `BaseDataSource.syncWithRemote` | The rows are written with `insertAllOnConflictUpdate`, in batches of 500, inside one transaction. A reader with optional values gives a companion (`RowReader.column`): an optional value absent from the answer is written as none, clearing what is stored; one present but unreadable is not written, so the stored value stays. A reader that gives a data class (assignments: no optional value read) writes its null values as nothing (drift's `nullToAbsent`). |
| Replace child rows | `BaseDataSource.replaceChildren`; `FormTemplateVersionsDao.replaceKeepingVersionsInUse` | Deletes the stored children but those of the parents a skipped child named (all of them when it named none) and those of a skipped parent, then upserts the answer's children, but a skipped parent's, in batches of 500. Form versions a record uses are kept too. |
| Disable stale rows | datasource `disableStale` override | When the answer arrived and listed rows (or is empty where empty means none: assignments), rows it leaves out are disabled (activities, form templates, teams, assignments). |
| Sync summary | `BaseDataSource.syncWithRemote` | Writes counts and errors, the skipped rows among them, to `sync_summaries` before emitting the resource terminal event. |
| Report | `ReadLog`, `SyncManager` | One log per run: at the run's end, one warning line (debug builds only: `isLogEnabled`) and one crash-report breadcrumb (category `sync.read`) list what the readers dropped: uids and value kinds, never a value's text. A run that skipped rows also sends one crash-report event, warning level, `Sync readers skipped rows`, its context `sync_read` giving per route the rows skipped and their reasons (no id, no value): a broken answer reaches the server team without a crash. |

Fetch, extraction and database errors retain their terminal `FAILED` or `PARTIAL_ERROR` outcome; a row a reader skips does not, unless every row of a non-empty answer is skipped (`FAILED`), or every child of a child answer (`PARTIAL_ERROR`). Global completion counts only terminal resource events; it cannot complete while the final resource is still fetching or persisting. `test/dev/config_sync_outcome_test.dart` and `test/dev/session_revocation_sync_test.dart` cover false-success prevention, completion timing, connection-stop behavior, cancellation, retry isolation, and per-run counter reset; `test/datasource/readers/` the readers.

## The Consumer Contract

What the app reads from each server route, and what it tolerates: what the
server side may rely on, and test against. One reader per route, at one
boundary (`lib/datasource/readers`); the session's routes are read in
`session_readers.dart`. Each reader reads only the fields a feature uses
(the column audit of 2026-12-21: each field's use followed to a screen or a
decision).

**Every route:**

- A key the reader does not read is ignored, at any level. The server may
  add keys, and drop or rename any key in a route's "Not read" column,
  without an app release.
- An enum value the reader does not know becomes its explicit unknown, or
  is left out, and is reported; it never throws. Today one enum is read
  from the sync: a form element's `type` (an unknown type is a field of
  type Unknown, shown as «حقل غير مدعوم», its value kept).
- A row missing a field marked required, or holding it in another type, is
  skipped and reported, and its stored copy is kept: never disabled, and
  its children (a team's managed teams, a set's options, an assignment's
  grants, a form's versions) stay as stored. A skipped row fails nothing:
  the rest of the answer is stored and the sync completes. An answer that
  listed rows none of which could be read is broken, not a list: it
  changes nothing and fails the route, which is retried (its children's
  step likewise, when it had children and read none; the household lists
  when the run's pages listed entries and none could be read). Every run
  that skipped rows is reported by a crash-report event (see Report).
- An optional value absent from the answer is the server's null (its
  Jackson leaves nulls out): it is written as none, so a value the server
  clears is cleared on the phone (an option set's `deletedAt`, which
  restores the set; a place's `code` and `parent`; a form's
  `description`; a team's `code`; a `disabled` flag, absent meaning
  enabled). An optional value present but unreadable (another type, or an
  object without its `uid`, as a lazy proxy's `{"id": ...}`) is left out
  and reported, and the stored value stays (`RowReader.column`).
- An answer without its list fails the route; nothing stored changes, and
  the route is retried.
- A uid is stored where a uid is expected, never an internal id. Two
  internal ids are stored by design: a managed team's `id` (what a Team
  field saves) and an option's `id` (the `data_options` key). The option's
  `uid` is not read.
- A form version's own options (`options`, the server's `DataOption`:
  `uid`, `optionSetUid`, `properties`) are not read (since C2): no feature
  worked on them, their parse threw on that shape and skipped the whole
  version, and their merge matched the option's uid against the stored
  options' internal id, which never matched. A select field offers its
  option set's stored options, filtered by the field's `choiceFilter`.
  Option properties and per-option filters are a future design: when one
  is needed, it is designed with the server (an explicit key, matched on
  one id), not revived from this path (FormOption's `listName`,
  `filterExpression` and `properties`, the choice filter's per-option
  branch and the five unused converters went after review C2).
- No placeholder is written: the columns no feature read but a table
  required (`activities.project`, `data_option_sets.name`,
  `form_templates.version_number`, `translations` on four tables, and the
  tables of the three resources no longer synced) were dropped in schema
  11, with the columns no feature read (see "Schema 11").

| Route | List key | Read (required) | Read (optional) | Not read |
| --- | --- | --- | --- | --- |
| `POST authenticate`, `POST refresh` | (object) | `accessToken`, `refreshToken` (else the login or the refresh fails) | | anything else, the `Authorization` header |
| `GET myDetails` | (object) | `id`, `username` (else the login fails) | `firstName`, `mobile`, `userTeamsUIDs` (its text values) | `lastName`, `email`, `langKey`, `activated`, `imageUrl`, `authorities`, the counts, `activityUIDs`, `managedTeamsUIDs`, `userGroupsUIDs`, `userFormsUIDs` |
| `GET appSettings` | (object) | | see "Server-Named Settings" | unknown names |
| `GET activities?paged=false` | `activities` | `uid`, `name` | `label` (text values; since 6.1.3's UI pass 2, the name in the person's language, as a form's), `disabled` (absent: enabled) | `project`, `code`, `startDate`, `endDate`, `validFrom`, `validTo`, `description`, `properties`, translations, dates |
| `GET orgUnits?paged=false` | `orgUnits` | `uid`, `name`, `path`, `level` | `code`, `label` (text values), `parent.uid` (a parent without its uid is left out) | `ancestors`, `displayName`, translations, `properties`, dates, the collections written empty |
| `GET optionSets?paged=false` | `optionSets` | set `uid`; per option `id`, `code`, `name`; the options' order is their place in the list | set `deletedAt`; set `options` (a set sent with none, as `[]`, `null` or no key, keeps its stored options and is reported: the server's sets always have one or more, so none sent is a broken answer, never a set emptied); option `label` (text values) | set `name`, `code`, `label`, `deleted`, `properties`; option `uid`, `displayName`; translations, dates |
| `GET formTemplates?paged=false` | `formTemplates` | `uid`, `name` | `label` (text values), `description` | `versionUid` (the household lists' sync asks each form's newest stored version, the one its new records use), `versionNumber`, `deleted`, `deletedAt`, `code`, `displayName`, translations, dates |
| `GET formTemplateVersions?paged=false` | `formTemplateVersions` | `uid`, `templateUid`, `versionNumber`, `fields`; each element parsed by the form engine (an element that cannot be parsed skips its version, whose form keeps its stored versions) | `sections` | `options` (the version's own: see "Every route"), `releaseNotes`, `dataTemplate`, dates; per element, what the element parser below does not read |
| `GET teams?paged=false` | `teams` | `uid`, `activity.uid`; per managed team `id` | `code`, `disabled`, `activity.disabled` (either disables); `managedTeams` (`[]`: the team manages none; `null` or no key keeps its stored managed teams and is reported: the server's are EAGER, so a team that manages none is sent with `[]`); per managed team `uid`, `code` | `users` (members' contacts), `name`, `description`, `formPermissions`, `properties`, translations, labels, dates |
| `GET assignments?paged=false` | `assignments` | `uid`, `activity.uid`, `orgUnit.uid`, `team.uid` | | `progressStatus`, `status`, `disabled`, `instanceDate` (neither sent), `code`, `name`, `startDay`, `forms`, `allocatedResources`, `path`, `level`, `parent`, `properties`, translations, dates, the nested objects' other fields |
| `GET assignments/forms?paged=false&referenceVersion=2` | `assignments` | per grant `assignment`, `form` | per grant `canAddSubmissions`, `canEditSubmissions` (absent: no; another type skips the grant); per record `id`, to keep a skipped grant's assignment | the record's `activity`, `team`, `orgUnit`, `code`, `progressStatus`; the grant's `canDeleteSubmissions` |
| `GET assignments/{uid}/referenceEntries?page=&size=500` | `referenceEntries` | `paged`, `page`, `totalPages` (else the place fails and keeps its list); per entry `uid` (a Reference UID), `orgUnitUid`, `name` (not blank) | | `size`, `totalElements`, `nextPage` |
| `GET /api/authenticate` (ping) | | | | the body |

The form engine's element parser (`FieldTemplate.fromJson`,
`SectionTemplate.fromJson`, `Rule.fromJson`, `ValidationRule.fromJson`)
reads only what a feature uses (since C2), and a stored version keeps
only that:
- per field: `id`, `name`, `type`, `path`, `parent`, `order`, `mandatory`,
  `readOnly`, `showInSummary`, `optionSet`, `choiceFilter`, `calculation`,
  `defaultValue` (any JSON value, given its input's type when a new
  record starts, else none), `rules`, `validationRule`, `label`,
  `properties` (its `aggregation`, the date pickers' and the summary's
  keys), `appearance` (its texts: a list's text items, a JSON text of a
  list, or one text; anything else is none, never a skipped version),
  `aggregation` (the phone's own stored value), `scan` (a scanned-code
  field's settings, `ScanSettings`: `accepts`, `levelLabels`, `gtins` and
  `fills` with `count` and `entryMethod`, as data-run-api's scanned-code
  glossary defines them; a key the app does not know is ignored and a
  value of another type reads as absent, never a skipped version; absent:
  both levels, any product, nothing filled; an app up to 6.1.3 stored
  versions without it, so the format the versions are stored in is kept,
  `form_versions_format:<localId>`, 2 since `scan`, recorded by a run in
  which the forms' step succeeded, and a phone whose format is older,
  absent included, is due a run of the forms' step alone: see the sync
  due decision above);
- per section: `id`, `name`, `path`, `parent`, `order`, `repeatable`,
  `itemTitle`, `children`, `rules`, `label`, `properties`;
- per rule: `expression`, `action`, `assignedValue` (an Assign rule's
  value, a text on the server, given its field's input type when the
  rule applies, as a `defaultValue` is; a value the field cannot hold is
  left out and logged, the field keeping its answer: no number, NaN or
  Infinity, a code none of a choice's options holds, a date that does not
  parse; a multiple choice and a list entry take none until the server
  defines their format (server to-do 20); a rule on a section is left
  out; a rule with no value does nothing: it clears no answer),
  `message` (an Error rule's text); per validation rule:
  `expression`, `validationMessage`.

Not read (C2 removed their parsing; each could skip a version on a value
of another type): per field `code`, `description`, `listName`,
`optionMap` (field-level options), `gs1Enabled`,
`resourceMetadataSchema`, `displayAttributes`, `valueTypeRendering`,
`attributeType` (C1: `resourceType`, `scannedCodeProperties`); per
section `code`, `description`, `readOnly`, `maxRepeats`, `minRepeats`;
per rule `filterInfo`. Of these, server 6.5.12 sends a field's `code`,
`description`, `gs1Enabled`, `resourceMetadataSchema` and
`valueTypeRendering` and a section's `code` and `description`; the
others are app-only keys it never sends (a section, `FormSectionConf`,
carries only `repeatable`, `categoryId` and `AbstractElement`'s keys; a
rule, `DataFieldRule`, only `expression`, `action`, `message` and
`assignedValue`; review C2). A read value of another type still skips its
version (a `mandatory` that is no boolean, a `label` that is no map). A
field's `type` the app knows but cannot build (a coordinate, an image, an
email) shows as «حقل غير مدعوم» too.

**The uploads** (`SubmissionUploadService`, `ImportSummaryModel`,
`DataInstancesDao.applyUploadResult`, `FinalRefusal`):
`POST dataSubmission/bulk?referenceVersion=1` (a practice session:
`dataSubmission/bulk/practice?referenceVersion=1`; the server routes on
that exact value), a list of records. The answer must be an object
(else the request fails and every record is retried); read: `created`
and `updated` (lists of record uids; also accepted as a JSON text) and
`failed` (an object, record uid to failure; also accepted as a JSON
text); a malformed one fails the request. A record named in `created` or
`updated` is synced; one in `failed` is refused for good only when its
failure's code is final, else it is retried, as is a record the answer
does not name. The code is the structured failure's `code`, else the
`E` and four digits that start its text (`SubmissionUploads
.failureMessage` writes "E4127: ..."). Final codes, load-bearing for the
server: `E4117` (an invalid household value), `E4118` (the same household
twice at one place), `E4123` (the uid is another form's record), `E4127`
(a change the uploader may not make; it also says the server holds the
record), `E4130` (a scanned code its field does not accept, from
data-run-api's scanned-code release; its text, "The code in `<field>`
(row <n> of `<section>`) is not accepted: ...", names the field and row
the message shows). Every other code, and every failure without one, is
retried.
From data-run-api 6.5.13 the two answers that had no code lead with one:
`E4128` (a form version the server does not hold) and `E4129` (an
unexpected server failure); both are retried and show the message their
words show from a 6.5.12 server, which the app still reads.
Not read: anything else in the answer.

**How it is tested:**

- One sample answer per route (`test/fixtures/server_answers`), built from
  the server's code (6.5.12) while the lab was down; each names the server
  files it was derived from under `_derivedFrom`. Recording real answers on
  staging and running the tests against them is a required step before
  publishing (`11-current-work.md`).
- Per route (`test/datasource/readers/*_reader_test.dart`, most through
  `route_contract.dart`): an unknown key, an unknown enum value, a missing
  optional field, a bad row and a missing list key are each tolerated as
  above.
- `route_readers_equivalence_test.dart`: for each route, the readers before
  this contract (frozen in `legacy_readers.dart`, as at 899bbb9f) and the
  route readers store the same values in every column a feature reads;
  then a second sync, over what the old readers stored, of a changed
  answer (values changed, optional keys absent, child lists `[]`, `null`
  or absent) leaves every such column as a first store of that answer
  would, but the stored copies the contract keeps on purpose.
- `optional_values_test.dart`: per route, an optional key absent (cleared)
  and present but unreadable (kept), over stored rows.

## Entity Fetch And Storage Map

| Entity/resource | Classification | Server endpoint/path | Parser/normalizer | Local storage | Stale behavior | Offline consumer evidence | Confidence |
| --- | --- | --- | --- | --- | --- | --- | --- |
| User session/profile | ACTIVE-SEPARATE | `POST /api/v1/authenticate`, `GET /api/v1/myDetails` | `SessionTokensReader` and `MyDetailsReader` (`session_readers.dart`); `AuthStorage` stores active user/session/tokens. | SharedPreferences/session storage/token storage; per-user DB then opens. | Not a bulk datasource refresh. | `AuthManager.login` requires profile before session activation. | High |
| Projects | OBSOLETE-REMOVED (C2, schema 11) | `projects?paged=false`, no longer asked | None. | The `projects` table is dropped. | N/A | Nothing joined the table; `activities.project` was stored empty and read by nothing. | High |
| Activities | ACTIVE-CORE | `activities?paged=false` | `ActivitiesReader`: uid, name, label, disabled. | `activities`: name, label (the home's title and sheet and the shares' header name an activity by it in the person's language, else by its name), disabled, and columns no reader writes (code, display name, start/end dates, description: 6.1.2's values, read by no screen). No project since schema 11. | Overrides `disableStale` to set `disabled = true`. | Assignment list prefetches activity refs. | High |
| OU levels | OBSOLETE-REMOVED (C2, schema 11) | `ouLevels?paged=false`, no longer asked | None. | The `ou_levels` table is dropped. | N/A | No reader ever. | High |
| Org units | ACTIVE-CORE | `orgUnits?paged=false` | `OrgUnitsReader`: uid, name, code, label, path, level, `parent.uid` (never the parent's internal id). | `org_units` table: name/code/path/level/parent. | No datasource `disableStale` override found. | Assignment list/detail prefetch org unit refs. | High |
| Option sets | ACTIVE-CORE | `optionSets?paged=false` | `OptionSetsReader`: the set's uid and `deletedAt`; per option id, code, name, label, its place (order). | `data_option_sets`; child `data_options`. | No option-set stale override found. Child `data_options` is replaced by set (`replaceChildren`); a set with a skipped option, or sent with no options, keeps its stored options; a set's options leave only when replaced by a non-empty list, or with the set (absent from the answer, or deleted: a deleted set's options are not offered). | `OptionSetService.getOptions` reads local `dataOptions` and `dataOptionSets` for select fields. | High |
| Data elements | OBSOLETE-REMOVED | No active fetch after removal of `DataElementDatasource`. | Form field metadata is parsed directly from cached `form_template_versions` JSON. | The former `data_elements` table is removed by schema migration 6. | N/A | No production read consumer was found outside generated Drift code; registration previously caused write-only synchronization. | High |
| Form templates | ACTIVE-CORE | `formTemplates?paged=false` | `FormTemplatesReader`: uid, name, label, description; a listed form is stored enabled. | `form_templates`: id/name/label/description/disabled (no version uid or number since schema 11). | Overrides `disableStale` to set `disabled = true`. | Form lists and assignment access query `formTemplates`. | High |
| Form template versions/elements | ACTIVE-CORE | Child fetch: `formTemplateVersions?paged=false` from `DataFormTemplateDatasource.readChildren`. | `FormTemplateVersionsReader`: uid, templateUid, versionNumber, and `fields`, `sections` through the form engine's parser. | `form_template_versions`: template FK, versionNumber, `fields`, `sections` (no `options` since schema 11). | Replaced but the versions records use and those of a form one of whose versions was skipped. Separate `FormTemplateVersionDatasource` is not active. | `FormTemplateListService.getTemplateByVersionOrLatest` reads this table to open forms (the only reader that does; `selectFormTemplatesWithRefs`, with no caller and failing SQL, was removed after review C2). | High |
| Teams | ACTIVE-CORE | `teams?paged=false` | `TeamsReader`: uid, code, `activity.uid`, disabled if the team or its activity is; per managed team id, uid, code. | `teams`; child `managed_teams`. | Overrides `disableStale` to set `disabled = true`. Child `managed_teams` is replaced by managing team (`replaceChildren`): `[]` replaces them with none; a team sent without the list (`null`, no key), or with a skipped managed team, keeps its stored ones. | Assignment list/detail prefetch team refs; team fields can read managed teams. | High |
| Form permissions | OBSOLETE-REMOVED (C2, schema 11) | `formPermissions`, no longer asked | None. | The `user_form_permissions` table is dropped. | N/A | The grants the app decides on are `assignment_forms`'; nothing read this table. | High |
| Users | OBSOLETE-REMOVED (C2, schema 11) | None (the profile is `myDetails`, kept in the session). | None. | The `users` table, which nothing wrote, is dropped. | N/A | Its one reader, the form-open attribute values, went in bed71889. | High |
| Assignments | ACTIVE-CORE | `assignments?paged=false` | `AssignmentsReader`: uid and the activity, org unit and team uids; stored enabled. | `assignments`: activity/team/orgUnit FKs, disabled (no instance date, sync state, status, completed date or client update time since schema 11). | Overrides `disableStale` to set `disabled = true`. | Assignment screens read assignments with org/team/activity/form refs. | High |
| Assignment forms/access | ACTIVE-CORE | Child fetch: `assignments/forms?paged=false&referenceVersion=2` | `AssignmentFormsReader`: per grant assignment, form, canAdd, canEdit. | `assignment_forms`: assignment+form PK, canAdd/canView/canEdit/canDelete flags (view and delete unread). | Replaced by assignment (`replaceChildren`); an assignment with a skipped grant keeps its stored grants; an answer without its list keeps them all. | `FormTemplateListService.userAvailableForms` and assignment permission checks read this table. | High |
| Data submissions | ACTIVE LOCAL/PUSH; INACTIVE PULL | No active fetch endpoint. `SubmissionUploadService` posts to `dataSubmission/bulk`; `DataInstancesDao` prepares eligible rows and applies results. | No active remote parser. The service builds the upload payload from DAO-prepared local `DataInstance` rows. | `data_instances`: formTemplate/templateVersion/assignment refs, whole `formData`, sync flags. | The unregistered `DataInstanceDatasource` pull implementation was removed. | Offline submission list/edit paths read `data_instances`; active synchronization only uploads eligible local rows. Covered more fully in `02-form-flow.md`. | High |
| Sync summaries | ACTIVE-SUPPORT (kept, C2) | Local only | `BaseDataSource.syncWithRemote` and `ReferenceEntryDatasource._recordSummary` write one summary row per resource. | `sync_summaries`: entity, lastSync, success/failure count, errors, lastSuccessfulSync. | Schema 11 deleted the rows of the three resources no longer synced. | Its one read: the household lists' datasource reads its own row's `lastSuccessfulSync` to carry it into the next row. No screen reads it: the settings tab's summary card is commented out; the drawer's status reads the session's sync record (`SyncMetadataRepository`). | High |

## How Key Entities Are Stored Locally

| Local table | Evidence | Stored shape |
| --- | --- | --- |
| `form_templates` | `lib/database/tables/form_templates.table.dart` | One row per form template: name, label JSON map, description, disabled. Its newest version is the newest stored in `form_template_versions`. |
| `form_template_versions` | `lib/database/tables/form_template_versions.table.dart` | One row per form version. `fields` and `sections` are JSON/text columns mapped by `TemplateListConverter`, holding only the element properties the parser reads. |
| `assignments` | `lib/database/tables/assignments.table.dart` | One row per assignment, linked to activity/team/org unit, with disabled. |
| `assignment_forms` | `lib/database/tables/assignment_forms.table.dart` | Join/access table between assignment and form with add/view/edit/delete booleans. |
| `org_units` | `lib/database/tables/org_units.table.dart` | Org unit hierarchy with name/code/path/level/parent. |
| `activities` | `lib/database/tables/activities.table.dart` | Activity rows: name, label, disabled, and unread code, display name, dates and description (see "Schema 11"). |
| `teams` and `managed_teams` | `lib/database/tables/teams.table.dart`; `managed_teams.table.dart` | Team rows (keyed by uid) linked to activity; managed teams linked to managing team and activity, keyed by the server's internal id (what a Team field saves), with their uid (what assignments use) since schema 8. |
| `data_option_sets` and `data_options` | `option_sets.table.dart`; `options.table.dart` | Option sets (id and deletedAt only since schema 11) and options: code, name, label, order, option-set FK, deletedAt. |
| `data_instances` | `data_submissions.table.dart` | Offline submission data and synced server submissions as one whole `formData` JSON map plus sync flags. |
| `sync_summaries` | `sync_summaries.dart` | Per-resource sync status, counts, serialized errors, and timestamps. |

`AppDatabase` registers both active and inactive-looking tables in one Drift database at `lib/database/app_database.dart`; table presence alone does not prove active sync use.

## Schema 11: What The Phone Stored And Nothing Read (C2)

`AppDatabase._dropUnusedStorage11`, run once from any older schema.
Origin, not authority: points A and C put to the owner on 2026-12-21
after the interaction and simplification study (stop the three syncs;
delete the unused reads and storage rather than guard them), which he
answered yes. Each deletion rests on its own evidence (its commit) and
on review C2, which ran the upgrade on copies of six real databases.

- Dropped tables: `projects`, `ou_levels`, `user_form_permissions` (the
  three resources no longer synced; their `sync_summaries` rows are
  deleted too) and `users` (nothing wrote it).
- Dropped columns, each table rebuilt as declared (`_rebuildWithoutDroppedColumns`):
  - `activities`: `project` (with its foreign key to `projects`, which
    SQLite cannot drop otherwise), `translations`;
  - `assignments`: `instance_date`, `sync_state`, `status` (and its
    index), `completed_date`, `updated_at_client`;
  - `form_templates`: `version_uid`, `version_number`;
  - `form_template_versions`: `options`;
  - `org_units`: `translations`;
  - `data_option_sets`: `name`, `code`, `label`, `display_name` (and their
    two indexes), `translations`;
  - `data_options`: `display_name`, `translations`.
- A rebuild is drift's `alterTable`: the declared table made, every row's
  kept columns copied, the old table dropped, the new one renamed, its
  indexes made again, in one transaction per table. An index on a
  dropped column is dropped first. Foreign keys are off on the phone, so
  the rows that name a rebuilt table keep their rows (and a set's options
  are not cascaded away). Every part can run again: a table already as
  declared is left alone, a dropped table is dropped if it exists. The
  owner's largest database holds about 2,600 places and 2,500
  assignments; the rebuilds copy rows only, no record (`data_instances`
  and `reference_entries` are not rebuilt).
- Then, once, VACUUM gives the freed pages back (`_giveFreedPagesBack`;
  review C2 found 7 to 23 % of six real files left free): 27 to 29 ms on
  the laptop at the owner's largest database's size (4.3 MB), 100 ms at
  four times it. Best effort: a phone short of room for the file's copy
  keeps its file as it is, the upgrade done.
- Tests (`test/dev/app_database_migration_test.dart`): every fixture
  (schemas 3 to 10, and app 6.1.2's database) upgrades to exactly a new
  install's tables, columns, indexes and foreign keys, with none of the
  dropped tables, columns or summaries; every value of every kept column
  survives, row for row, and so it does when the upgrade runs a second
  time on the upgraded file (set back to its old version); every step
  runs twice from schema 1.

Rollback: app 6.1.2's code opens a database at schema 11 but cannot
work on it (review C2: 6.1.2's own `AppDatabase` on a copy of a real
database upgraded to 11). drift calls `onUpgrade(11, 7)`, which runs no
step, and writes `user_version` 7. Then:
- its reads of activities, places (`org_units`), assignments, forms
  (`form_templates`), option sets and options throw a `TypeError` (it
  reads columns schema 11 dropped, several required in its schema:
  `activities.project`, `assignments.sync_state`,
  `form_templates.version_uid`, `data_option_sets.name`);
- users, ou_levels, projects and user_form_permissions: "no such table";
- the home fails ("no such column: assignments.instance_date"), and so
  does its activities sync's write ("has no column named
  translations");
- teams, managed teams, grants, versions, records and list entries still
  read, and a new record is still written.
Reopened with 6.1.3's code, the same file upgrades again from 7 to 11:
every kept value equals that of a copy never touched by 6.1.2, plus the
record 6.1.2 wrote, and the integrity check passes. A mistaken re-release
of 6.1.2's code is therefore mended by the next build of 6.1.3's code,
with nothing lost; a rollback after 6.1.3 is installed is a new build of
6.1.3's code with a fix, never a re-release of 6.1.2's code (Play allows
no downgrade either; 09, "Production Compatibility Boundary").

Kept, though no feature reads them (not in C2's list; for the next
deletion): `activities.code`, `display_name`, `start_date`,
`end_date`, `description` (`code` is carried into the activity and
assignment models; review C1 found an activity's code shown on no
screen, which C2 did not check again); `org_units.display_name`;
`assignment_forms.can_view_submissions` and `can_delete_submissions`;
the `last_modified_date` and `created_date` of every table with the
base mixin; `data_instances.updated_at_client`, written by a record's
saves, moves and splits and read by nothing (not sent either);
`sync_summaries.last_sync`, `success_count`, `failure_count` and
`errors`, written on every run and read by nothing (only
`last_successful_sync` is read, by the household lists' datasource).
Some older databases keep stale `sync_summaries` rows of resources gone
before C2 (`dataElements`, `dataSubmission`; two of the owner's six,
review C2): schema 11 deletes only the three resources' rows, and the
others are harmless.

## Offline Consumption After Sync

| Consumer | Evidence | Local rows required |
| --- | --- | --- |
| Assignment list | `lib/database/dao/assignments_dao.dart` reads non-disabled assignments with prefetched forms, team, activity, and org unit. | `assignments`, `assignment_forms`, `teams`, `activities`, `org_units`. |
| Assignment list and form access | `lib/features/assignment/application/assignment_model.provider.dart` loads assignment rows and joins active `userAvailableFormsProvider`; `lib/data/form_template_list_service.dart` enforces `canAddSubmissions`; `lib/features/form_submission/application/submission_edit_access.dart` checks edit access for an existing submission. | `assignments`, `assignment_forms`, `form_templates`, `data_instances`. |
| Available forms | `lib/data/form_template_list_service.dart` reads `assignmentForms`, then `formTemplates`, and filters by active-user forms and `canAddSubmissions`. | `assignment_forms`, `form_templates`, user session form ids. |
| Form list/latest version | `lib/data/form_template_list_service.dart` (`getTemplateByVersionOrLatest`) reads a version, the requested or the newest, with its form, to produce `FormTemplateModel`. | `form_templates`, `form_template_versions`. |
| Form opening | `lib/data/form_template_repository.dart` loads the selected version and option sets/options before the form tree is built. | `form_template_versions`, `data_option_sets`, `data_options`. |
| Select/choice fields | `lib/data/option_set_service.dart` and `72-98` read local options and option sets, filtering out deleted records. | `data_options`, `data_option_sets`. |

## Inactive, Incomplete, Or Duplicate-Looking Paths

| Classification | File path | Evidence | Why it matters |
| --- | --- | --- | --- |
| OBSOLETE-REMOVED | Abandoned manifest services, party resolver, and `assignment_manifests`/party table declarations | No runtime consumer existed; persistence was TODO/comment-only; the resolver returned placeholders; the Play schema-3 database has none of these tables. Removed from active DI/schema declarations without a `DROP TABLE` migration. | Existing databases that happen to contain these unowned tables retain them, but active code no longer presents them as a production capability. |
| OBSOLETE-REMOVED | Duplicate DAO `syncWithRemote` mixin and metadata DAO wrappers | The active `SyncManager` calls registered `AbstractDatasource.syncWithRemote`; the duplicate DAO implementation and unused DAO wrappers were removed without changing tables. | Configuration sync now has one implementation path. |
| OBSOLETE-REMOVED | Former datasource order annotations/map | Ordering metadata did not determine active registration membership. The explicit order in `init_active_session_scope.dart` is now the only active source and is covered by a registration test. | Prevents generated annotations from being mistaken for sync membership. |
| OBSOLETE-REMOVED | `AssignmentService` and `AssignmentServiceImpl` | No runtime lookup or direct consumer existed; injectable registration was their only external reference. Active listing, creation availability, and edit access use the provider/service/query paths above. | Dormant assignment status/delete policy methods no longer look like active production authorization. |
| OBSOLETE-REMOVED | Unregistered data-value, repeat-instance, metadata-submission, form-version, and option datasources | No active `AbstractDatasource` registration or runtime caller existed. | Their names no longer imply active fetch paths. |
| OBSOLETE-REMOVED | Old Riverpod sync service and NMC worker providers | No active watcher or worker registration existed; the facade did not perform the real download. | Active config fetching remains the session's `SyncManager`; `SyncResourcesController` is a presentation projection over it, not a second sync implementation. |
| OBSOLETE-REMOVED | `UserDatasource` | Its concrete registration had no resolver/caller and it was never part of `SyncManager.syncAll()`; active profile fetch remains `AuthApi.getUserProfile`. | Removes a false second user-profile fetch/persistence path from architectural reasoning. |

## What The Server May Retire Once 6.1.3 Is The Oldest App In Use

App 6.1.3 asks, reads and tolerates only what "The Consumer Contract"
lists; apps up to 6.1.2 read more, some of it strictly (review C1: 6.1.2
casts myDetails' `activated`, an activity's `project`, a form's
`versionUid`, the grants' record `activity`, `team` and `orgUnit`; older
builds call other routes still: the 2026-12-21 study, 4.1). So none of
this may go before 6.1.3, or a later app, is the oldest in use
(`telemetry.client_route_use` and `X-App-Version` tell). This list
holds for the apps only: before a route or a key goes, the server's other
clients are checked too (`telemetry.client_route_use` per client
signature). Then the server may:

- Stop answering the apps on `GET projects`, `GET ouLevels` and `GET
  formPermissions`: 6.1.3 asks none of them. That is necessary, not
  sufficient: `projects` and `ouLevels` are also admin resources (full
  CRUD on `/api/custom` and `/api/v1`; on the server a project is an
  activity's parent), which the admin's own clients may call (reasoned:
  the admin works through Postman and Swagger).
- Drop or rename, per route, every key in the "Not read" column of the
  route table above, with no app release:
  - `myDetails`: `lastName`, `email`, `langKey`, `activated`, `imageUrl`,
    `authorities`, the counts, `activityUIDs`, `managedTeamsUIDs`,
    `userGroupsUIDs`, `userFormsUIDs`;
  - `activities`: `project`, `code`, `startDate`, `endDate`,
    `validFrom`, `validTo`, `description`, `properties`, translations,
    dates (`label` is read again since 6.1.3's UI pass 2);
  - `orgUnits`: `ancestors`, `displayName`, translations, `properties`,
    dates, the collections it writes empty;
  - `optionSets`: a set's `name`, `code`, `label`, `deleted`,
    `properties`; an option's `uid`, `displayName`; translations, dates;
  - `formTemplates`: `versionUid`, `versionNumber`, `deleted`,
    `deletedAt`, `code`, `displayName`, translations, dates;
  - `formTemplateVersions`: `options`, `releaseNotes`, `dataTemplate`,
    dates; per field `code`, `description`, `gs1Enabled`,
    `resourceMetadataSchema`, `valueTypeRendering`, `resourceType`,
    `scannedCodeProperties`, `aggregationType`, `isMeasure`,
    `isDimension`; per section `code`, `description` (and the app-only
    keys, never sent, so not the server's to drop: a field's `listName`,
    `optionMap`, `displayAttributes`, `attributeType`; a section's
    `readOnly`, `maxRepeats`, `minRepeats`; a rule's `filterInfo`);
  - `teams`: `users` (the members, with their contacts), `name`,
    `description`, `formPermissions`, `properties`, translations, labels,
    dates, the activity's fields but `uid` and `disabled`;
  - `assignments`: `progressStatus`, `status`, `code`, `name`,
    `startDay`, `forms`, `allocatedResources`, `path`, `level`, `parent`,
    `properties`, translations, dates, the nested objects' fields but
    `uid`;
  - `assignments/forms`: the record's `activity`, `team`, `orgUnit`,
    `code`, `progressStatus`; a grant's `canDeleteSubmissions`;
  - `referenceEntries`: `size`, `totalElements`, `nextPage`;
  - `authenticate`, `refresh`: anything but `accessToken` and
    `refreshToken`.
- Keep, because 6.1.3 reads them: every key in the "Read" columns, the
  upload route's `referenceVersion=1` and its final refusal codes, and a
  field's `readOnly` (sent as a constant false today, read by the form).
- A version's own options, and per-option filters and properties, need a
  design with the app before the server fills them (see "Every route").

## Residual Risks And Questions

1. Should resources without `disableStale` keep stale rows indefinitely, especially org units and option sets?
2. Child-table refresh deletes the stored children before reinserting the answer's, except those of the parents a skipped child named and of the parents skipped themselves. It runs only when the child answer arrived with its list (a grants' or versions' route), and per parent only when that parent's list was read: a set's `options` or a team's `managedTeams` that is `null` or absent keeps that parent's stored children (and a set's `[]` too: the server's sets always have options); a team's `[]` replaces its managed teams with none. A child answer none of whose children could be read replaces nothing.
3. Cancellation (the sync screen's or the session's end) cancels the sync's request in flight at once (`RequestCancellation`) and stops the queue. An upload in flight is not cancelled: a session's end waits for it, bounded by its timeouts.
4. Each resource is still a sequential whole `paged=false` download. Delta/versioned transfer requires measured deployed payloads and an explicit server contract.
5. Resolved (C2): `projects`, `ouLevels` and `formPermissions` are no longer synced; their tables, and the columns no feature read, are dropped (schema 11). The columns still kept unread are listed in "Schema 11".
6. Resolved: an optional value the server clears is cleared on the phone (absent is written as none); one present but unreadable keeps the stored value (`RowReader.column`).
7. Resolved (C2): a version's own `options` are not read, so a version that carries them is stored. Option properties and per-option filters are a future design.
8. A rollback to 6.1.2's code is impossible once a phone ran 6.1.3 (schema 11); see "Schema 11".
9. Resolved (final look pass): the split's row text names a choice by its label, read from the stored option sets of the form's choice fields (`RecordPlacement._choiceLabels`), a multiple choice by its labels and a yes/no in words; a code no option of its set holds shows as it is. Before, it looked the label up in the version's own options, which no version carries, and showed the code.

## Do Not Touch Until Understood

- `lib/features/sync/application/sync_resources.controller.dart`
- `lib/core/sync_manager/sync_manager.dart`
- `lib/datasource/base_datasource.dart`
- `lib/datasource/readers/` (the consumer contract: change a reader with its contract row above and its tests)
- `lib/di/init_active_session_scope.dart`
- `lib/core/auth/auth_manager.dart`
- `lib/core/auth/auth_api.dart`
- `lib/core/auth/auth_storage.dart`
- `lib/database/db_factory/database_factory.dart`
- `lib/database/db_factory/platform_app.dart`
- `lib/database/app_database.dart`
- `lib/datasource/remote_data_sources/form_template_datasource.dart`
- `lib/datasource/remote_data_sources/assignment_datasource.dart`
- `lib/datasource/remote_data_sources/option_set_datasource.dart`
- `lib/datasource/remote_data_sources/team_datasource.dart`
- `lib/datasource/remote_data_sources/org_unit_datasource.dart`
- `lib/data/form_template_list_service.dart`
- `lib/data/form_template_repository.dart`
- `lib/data/option_set_service.dart`
- `lib/features/assignment/application/assignment_model.provider.dart`
- `lib/features/form_submission/application/submission_edit_access.dart`
- `lib/database/dao/form_template_versions_dao.dart`
- `lib/database/dao/assignments_dao.dart`
