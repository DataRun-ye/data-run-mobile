# Production Boundaries And Working Strategy

Validated: 2026-07-27

Purpose: own current product contracts, the production compatibility boundary,
and durable working/closure rules. Focused technical evidence remains in the
other numbered maps. Current work belongs in `11-current-work.md`; completed
history belongs in `12-completed-work.md`.

## Last Verified Production Baseline

- Current production release: `6.0.3+54`.
- Source/tag: commit `f3ba1ddb`, tag `v6.0.3`.
- Google Play status: production rollout completed on 2026-07-27.
- Observation status: adoption, installs, crash rate, and field telemetry are
  still pending. An empty metric before users update is not evidence of zero
  crashes.
- Verified production Drift schema: 7. Schema 7 adds only the bounded
  Reference catalog described in `10-bounded-reference-field-plan.md`.
  Reference campaign activation remains gated there.
- Production migration source observed from Play `5.3.1+21`: schema 3.
- Release artifacts: exact Play-uploaded AAB retained outside the repo at
  `/home/hamza/datarun/releases/v6.0.3/datarun-6.0.3+54.aab`; demo APK and
  source release are published at GitHub tag `v6.0.3`.

Production-style upgrade evidence:

1. The V6 foundation was proven through a Play `5.3.1+21` to `6.0.0+50`
   in-place upgrade with cached auth, configuration, historical forms, drafts,
   repeats, nested repeats, unsynced data, and synced data.
2. Play Internal Testing updated the prepared Redmi dataset to `6.0.2+52`.
   Ordinary configuration/forms, historical submissions, Reference staging
   flows, protected deletion, and assignment scrolling passed device smoke.
3. Production `6.0.2+53` uses the same runtime source as tested build 52; only
   the build number changed before upload.
4. Play Internal Testing smoke passed for `6.0.3+54`; the same artifact was
   promoted to production after removing unsupported Navigator restoration.
5. This proves the exercised migrations and workflows, not all production
   devices.

The Play-installed APK uses the Google Play App Signing certificate. Local release builds use the Hamza/nmcpye upload key stored outside git. A local APK cannot update a Play installation in place; future production upgrade gates must use a Play-distributed track.

## Authority Order

When evidence disagrees:

1. Observed production behavior and production data.
2. Reachable call paths, persistence/network effects, and active registration.
3. Product contracts in this document.
4. The focused map for that boundary.
5. Names, comments, generated-only registrations, historical tests, and old docs.

Use the strict comment-out labels in `05-classification-reconciliation.md`. Revalidate the touched call path before changing it.

## Product Contracts

### Submission Lifecycle

- Submission synchronization is push-only. Submission pull is not registered or supported.
- A client-generated 11-character submission UID is the idempotency key for create/retry upload.
- Only completed submissions are eligible to upload. Drafts are never sent:
  only the app checks a record, and one with errors cannot be made final.
  Since 6.1.3 a send whose selection holds drafts says at once how many were
  not sent and why (`draftsNotSent`), also when only drafts are selected; a
  selection with nothing to send and no draft is left as it was.
- `finishedEntryTime` is written when the user marks a valid submission complete; draft saves do not create or advance it.
- Since 6.1.3 a new record's form left with nothing entered (the form not
  dirty and its value as it opened) leaves no draft: the back path deletes
  the record, and the delete takes only a draft that holds no form data and
  was never sent. A record saved even once (the save button, a repeat row's
  save) is kept. A form killed while open still leaves its empty draft.
- Invalid completion exposes errors and lets the user remain for review or save a draft.
- An unsynced completed submission may return to draft and be completed again while retaining submission/repeat identities.
- Since 6.1.3, an uploaded item the server refuses with a final code
  (`FinalRefusal`: E4117, E4118, E4123, E4127, and E4130 from the
  scanned-code release, each justified there) becomes
  `refused`: it is never sent again, and its Arabic reason shows on tap. It
  is sent again only after the user edits it and makes it final again. Every
  other failure, and every failed request, stays `syncFailed` and is sent
  again as before. The state is a new value of the stored sync-state text:
  schema 7 is unchanged.
- Since 6.1.3, a session sends one upload at a time, and a send's result
  (state, reason, time) is written only to records still marked `uploading`.
  A record the user saves while its upload is out keeps the state they gave
  it; its edit goes with the next send. A send reads its records and marks
  them `uploading` in one transaction, marking only those still final or
  failed, so a save made while a send is prepared is kept the same way.
- `isToUpdate` is the phone's only record that the server holds a
  submission, and the local delete guard relies on it. What says the
  server may hold one is `lastSyncDate`, written when a send marks it
  uploading, before the request: a move or a split reads that (see "A
  Record's Place"). Since 6.1.3 an answer
  that the server holds it sets it (a success, or an E4127 refusal: "already
  received"), and nothing clears it: a failed send says
  nothing about an earlier successful one. Rows that 6.1.2 already cleared
  stay cleared.
- Synced editing is not a validated general product capability. Current code permits it when `assignment_forms.canEditSubmissions` is true, so deployed permission data can expose an incomplete policy.

### Identity

- Server/network DTOs should expose external business `uid`, not internal database primary keys.
- Mobile Drift models commonly store that external UID in a property named `id`.
- Managed teams are the exception: `managed_teams.id` holds the server's
  internal id, which a Team field saves. Assignments name a team by uid, so
  since 6.1.3 (schema 8) a managed team also keeps its `uid`: the
  assignment list, the pickers and the summary find its code by it. A row
  stored before 6.1.3 has no uid until the next team sync replaces the
  managed teams. Since 6.1.3 there is no activity card: the home's bar
  names the activity (see "The Home: An Activity's Forms"); the card's
  team line, its team and assignment counts and its date rows (which never
  showed) went with it (c43d6fc5, c035afb1), with the team and assignment
  reads behind them. The drawer's header names the person's own teams by
  code on its account line, after the login («700000001 · الفريق 7»;
  `userTeamsUIDs`, as the phone stores them).
- New submission UIDs use the existing 11-character `CodeGenerator.generateUid()` format.
- Repeat rows use the implemented contract in `07-repeat-uid-contract.md`:
  stable `_id`, `_index`, `_parentId`, and `_submissionUid`; new row IDs are
  ULIDs.
- Existing IDs survive edits; only new rows receive new IDs.
- `id`/`uid` compatibility guards may be retired only endpoint by endpoint after payload and persisted-data checks.

### Forms, Rules, And Offline Data

- New submissions use the latest locally cached form version.
- Existing submissions load their stored `templateVersion`, preserving old cached forms.
- Form submissions persist as one whole `data_instances.formData` JSON object.
- Normalized repeat/data-value persistence is obsolete and must not be recreated.
- Temporary hide/show retains active editing values and identity. Hidden elements are excluded from validation and save projection; after save/reopen, omitted hidden data is gone.
- Since 6.1.3 a save asks first when it would delete stored repeat rows that a rule now hides (`FormInstance.hiddenStoredContent`): a hidden repeat's stored rows, and a hidden section's, each repeat inside it (at any depth) with its stored rows (the household form's rule sits on the section that holds its repeat), by label, with the rows and the fields whose answers hide it. A hidden field's value is dropped without a question, as before the question existed: only rows are costly to lose. The row editor's save stays inside its row: its question names only what lies inside the row (its nested repeats), and its save keeps what a rule hides outside the row as stored (`HiddenStoredContent.keepHiddenOutside`), for the form's save to ask about. That save writes the whole form's value, an unsaved change outside the row included: a status changed to one that hides content, then a row saved, then «اخرج دون حفظ», leaves a stored draft holding the new status and the content it hides, which the summary counts meanwhile; only the form's save, which asks, makes it final. This is decision B, "keep all else as stored", accepted as such (review of the UI batches, F15, 2026-12-22). «متابعة التعديل», the default, writes nothing and leaves the form or the row editor open; «احذفها واحفظ» saves the projection, as before; the question says how to keep the content (set the answer back as it was). Both saves ask: the form screen's (its save button, and back with errors or edits; `saveFormAskingFirst`) and the row editor's (`saveRowAskingFirst`; a row of a row saves with its row); when nothing is asked, the record is read once for the question and the save, and the question's walk reads each stored row once (its rows indexed by id). A row is matched to its stored row by id; where the stored ids cannot say (rows an older app stored without ids, a projection having made ids for them since, or an id stored twice), by position, so the question lists that content rather than a save deleting it unasked; a hidden section in rows is counted in the rows where it holds a stored repeat row (both since the review fixes). On the form screen's back only, a third answer, «اخرج دون حفظ», leaves the form and writes nothing: the record stays as last saved, the edits since then are lost, which the question says; so content already hidden when the form opened never traps the person. When the question cannot be computed (the record cannot be read back, or holds what the form cannot walk), nothing is saved and the person is told so, with «اخرج دون حفظ» on the form screen; a repeat stored as anything but a list counts no row. Nothing is asked when nothing would be deleted. The semantics are unchanged: hidden values are not saved.
- Since 6.1.3, before a record is marked final, the completion sheet names each repeat that shows and holds no row and the next step («"…" فارغ. أضف صفًا، أو تابع إن كان فارغًا فعلًا.», since the review fixes; outside any repeat's rows), on the tertiary container with an ⓘ (since UI pass 2; the error container read as an error), scrolling with the sheet's message above its buttons: a soft warning that never blocks «بيانات نهائية». The sheet's buttons take the theme's pairs, 4.5:1 or more as painted (since the review fixes; white on green and on grey read under 3:1): the record's next step filled in the primary pair, the way out («ليس الآن») outlined; its sign is the error's only when fields need checking. TEMPORARY, generic for every form, until a form can declare a repeat's minimum (a server-side form property); then the minimum decides and the warning goes (`ConfigureFormCompletionDialog._emptyRepeats`).
- Since 6.1.3 a repeat's table puts each row's edit and delete at its start, after its checkbox and before its number and values (`RepeatTable._buildColumns`, `RepeatTableDataSource.getRow`): at 360 dp they show without scrolling sideways, however many values a row holds.
- A field shown again regains required, type, choice, and rule validation.
- `validationRule` is authoritative when present. Legacy `Error` actions remain compatibility behavior only for cached forms without `validationRule`.
- `reactive_forms` controls own values and validity. Element state owns presentation/rule projection only.
- Calculated fields are unsupported/incomplete.
- Since 6.1.3 a form's records table has a column for each field marked
  `showInSummary`, the only name the server emits; a repeated field's value is
  aggregated per record by type (numbers sum, text joins, a date takes the
  earliest, a yes/no shows the rows that hold yes out of the rows, as
  "3 / 5"), and a nested repeat's inner rows count as rows. The phone
  reads and writes only `showInSummary` (the `mainField` fallback went in
  305295fe: no answer or stored version reached it). 6.0.0 to 6.1.2 read only `mainField`
  and stored every field with `showInSummary: false`, so no field columns
  showed. The columns come from the form's latest stored version and appear
  after the next configuration sync, which stores again every version the
  server sends. A record on an older version kept only for local
  submissions shows its values under those columns, for each field that
  keeps its path. Only a form the server no longer sends at all, while its
  local records remain, keeps the stored markers and shows no field columns.
- Since 6.1.3 the open records table reloads its page after every write to
  the stored records, so a corrected record shows its new values (it
  reloaded only when the number of records changed). Under another screen
  (the form it opened) it reloads once when it shows again
  (`ReloadWhenShown`), and a row's state comes from its page, with no
  statement of its own. A number's sum adds
  up as decimals do (0.1 + 0.2 shows 0.3; a whole decimal shows no point);
  a text cell's tooltip shows the whole text; an age inside a repeat shows
  the youngest and the oldest age, in years when the record was made.
- Since 6.1.3 the records table holds at 360 dp and text 2.0: its state
  and edit columns are headed by icons named by their tooltips, the other
  headers wrap on two lines and the columns widen with the text, the
  heading's title goes over its state badges above text 1.3 (and a
  selection's count over its actions), and its pager is the app's (`TablePagerView`, `lib/commons/custom_widgets/table_pager.dart`: the first and previous pages, the
  rows shown, the next and last pages, and the rows a page as a choice
  that says what it counts («25 صفًا ▾», its choices too, since the review
  fixes; it was a bare number), a new size showing the page that holds the first row shown; on one line when the widest count of the total fits beside the
  buttons, else the count on a line above them, so paging never moves
  the table), not the package's, which scrolled sideways.
- Since 6.1.3 the screens that filter records speak one language: the
  summary and the records table show the same filter button
  (`FilterButton`, `Icons.filter_list` with a badge counting the filters
  set), «تصفية» for filter and «إعادة الضبط» to put every filter back. The
  assignment list filters nothing; it searches (its never-filled filter
  line was removed). The app's texts name no activity's own concepts: a
  place is «المكان» and a Reference entry an entry of a place's list
  («عنصر», «القائمة»), never a village or a house, and never «إدخال»,
  which means entering data; a test over both string files guards it,
  the organisation's own name excepted.
- Since 6.1.3 the app has one UI glossary: one word per thing, on every
  screen and in every message, in new code and texts too. A test over
  the string files (`generic_wording_test`) guards the strays it
  replaced.
  - «المكان» / «الأماكن»: a place (an org unit), whatever its level;
    never «وحدة تنظيمية» or «الكيان».
  - «الاستمارة» / «الاستمارات»: a form; never «النموذج» on a screen.
  - «سجل» / «السجلات»: a record, what a form makes; never «مدخلات».
  - «عنصر» / «القائمة»: an entry of a place's list, and the list.
  - «الهاتف»: the phone. Only a desktop build's own messages say «الجهاز»
    (it cannot scan, or share a file). A person's number is «رقم
    الهاتف», never «الموبايل».
  - «المزامنة», and «زامن الآن» to start one; «مشاركة» to share.
  - «الفريق» and its code: a team, never a person; «النشاط»: an
    activity.
  - An assignment is shown as its place: «في هذا المكان», «تفاصيل
    المكان»; where the app must tell a team's places from every place,
    «أماكن العمل» (the sync screen's row; "Work places"). Never «المهام»
    or «مهمة».
  - A form's version: «نسخة الاستمارة» («إصدار» is the app's); never
    «النموذج». A record the server answers about is «هذا السجل», never
    «هذه الاستمارة».
  - «السيرفر»: the server, never «الخادم».
  - Whom to tell (the owner's rule, 2026-12-22: a supervisor has no
    business in technical issues): a technical problem goes to «مسؤول
    النظام» ("your system administrator"): a form's setup error, a
    field the app cannot show, a sync or a send that keeps failing, a
    server or app error, the phone's clock, the database, an update, a
    record the phone or the server cannot place or match (no place set,
    its form version missing, another form's record with its number), a
    disabled account. A work or data decision goes to «مشرفك» ("your
    supervisor"): correcting or moving a record the server already holds,
    permissions and access (a team, a place or a form no longer
    allowed), a refused record that needs a correction, a list's
    content. Never «المشرف», «المسؤول» alone or «الدعم».
- Since 6.1.3 the assignment list reads one row per assignment, its form
  counts added up by the database (`AssignmentsDao.allAssignments`; an
  assignment's own forms are read where shown), the table shows 20 rows a
  page (10, 20 or 50), and every badge comes from one statement per
  activity (`selectStatusByAssignment`), in the display order. Measured at
  2,000 assignments and 15,000 grants in `activity_at_scale_test`. The list
  keeps the database's order (village code, then id); a search
  or a filter only leaves assignments out, so no row moves.
- Since 6.1.3 a form is offered to add a record only where its grant lets
  the person make one: the add or the edit permission
  (`grantAllowsAdding`, `lib/data/assignment_form_grants.dart`), the rule
  the server applies to an uploaded record (`canSubmitData`; any other is
  refused with E4122). The server also sends view-only grants. The list's
  form button (`addableFormCount`), its form sheet, the detail page's add,
  the records table opened on an assignment and the summary's add all
  follow it; the detail page still lists every stored form for its
  records, and the list's "available / granted" label is unchanged.
- Since 6.1.3 a form's summary (`lib/features/form_summary/`) opens from
  the form's card on the home (below), and, while the place list lasts,
  from the summary icon of an activity's place list: the only form with
  records on the phone there, or the one picked from the activity's forms.
  It is read-only, reads no network and writes nothing.
  - It shows this phone's records only, and says so («سجلات هذا الهاتف
    فقط», with an explanation) from its bar: the phone holds no other
    team's records (push-only sync).
  - Its bar's title is the form's name over what the summary covers (the
    place a filter keeps, else «كل الأماكن»; the day a filter keeps; the
    states kept; each other value filter); it holds a search icon, one
    «العرض والتصفية» button and a menu (⋮) of «مشاركة» (below) and the
    note «سجلات هذا الهاتف فقط»; with the server's `share` setting off,
    the note is an ⓘ on the bar instead. The name gets the width it needs:
    when it does not fit on one line beside the three icons (in the
    smaller title style, at the bar's text scale, clamped at 1.34), the
    search goes into the menu too; a longer name is cut at its end on one
    line, its start always shown; a long-press shows «ملخص · », the whole
    name and the context. The button is the app's one filter button
    (`FilterButton`: `Icons.filter_list`, a badge drawn without text
    scaling); its badge counts the filters that leave records out (the
    states and each value filter). It opens one sheet in two titled
    sections over a fixed footer of «إعادة الضبط» and «تم»: «العرض», the
    grouping as a list with one round marker per choice (kept per form),
    and «التصفية», the states as an even grid of check items and the value
    filters (each chosen value a row with its ✕, then a drill-in row into
    the fields and their values). The sort is the table's: a tap on a
    column's header. Each change applies as it is made, the summary
    updating behind the sheet, and «تم», a tap above it, a swipe down or
    back close it, keeping everything. Under the bar a line of removable
    chips shows each choice off its default, first those that leave
    records out, then the grouping, scrolling sideways beside «إعادة
    الضبط», which stays whole at the line's end; there is no line when all
    are default. While the search field has the focus (the
    keyboard takes half a small phone) the line and the search's notice
    step aside. The search opens a field over the bar, which closes when
    emptied, when left empty and unfocused, or on back. The table takes
    the rest of the screen.
  - A floating "+" at the screen's end corner starts a new record of the
    form anywhere it can be made, as the home's card does
    (`startNewRecord`: one place opens the form at once, several the place
    picker, the places worked today first); it shows only when the add
    rule gives the form a place. The pager's buttons and the table's last
    row (the table's bottom margin) stay clear of it.
  - «إعادة الضبط», on the line or in the sheet, restores every default
    (by place, sorted by it, every state, no value filter, no search, the
    column fitted) and forgets the form's kept grouping, sort and width.
  - «مشاركة» (`lib/features/record_export/`) first asks «مشاركة كـ», a
    titled choice sheet of two lines, each with its icon and a one-line
    description: «ملف Excel», the first, then «ملف CSV»
    (`pickExportFormat`, `ExportFormat`); no choice is remembered, and
    closing the sheet shares nothing. The phone's share sheet
    (`share_plus`) then gets one file in that format, with the same
    short text: an Excel file (`xlsx.dart`, on `archive`: right to left
    in Arabic, the headings bold, a count or a sum a number cell, every
    other cell an inline text, so a code keeps its leading zeros and no
    text is a formula) or a CSV file of the same lines (UTF-8 with a BOM,
    so Excel shows the Arabic). The summary's holds what it shows: every
    row, all pages, with the grouping, filters and search applied, in its
    columns, the totals row first and the states one column each (a blank
    cell blank, a 0 a 0), after a header naming the form, the activity,
    the teams by code (never a person), the grouping, the filters, the
    time of sharing and «سجلات هذا الهاتف فقط»; the short text names the
    form, the activity, the time, the totals and «سجلات هذا الهاتف فقط».
    The records table's «مشاركة», in its bar's ⋮ menu beside the same
    note (an ⓘ on its bar with the `share` setting off), asks the same
    and shares one line per record it keeps, every cell text: the
    record's id, place, day made, state and last send attempt (the mark
    written before each send, `lastSyncDate`; blank when never sent). The
    server's record settles a dispute; the ids find it. Read-only; the
    server's `share` setting off hides both.
  - Rows group the form's records in the activity by the place (the org
    unit of the record's assignment, «المكان»: a village, a warehouse, a
    district...; `SummaryKeyKind.orgUnit`), the team
    (offered when they span teams), the entry day, or any field marked
    `showInSummary` outside repeats whose value can group (a choice, a
    status, a yes/no, a date, a team or a place). Nothing names a form or
    field; no two-level grouping. A filter by a day field with grouping by
    place gives the paper daily sheet.
  - A row counts its records, and in a state column each state's records
    beside the state's icon (the display order: draft, final, sending,
    failed, refused, sent; a state without records left out; its name on
    long-press); it sorts by those not yet sent (draft, final, failed,
    being sent; refused apart). The column and the rows are sized from the
    counts as drawn, at the person's text size: up to three states a line,
    fewer when three do not fit beside the pinned group column, and every
    row as tall as the totals' lines need, so no count leaves its row. It adds up each counted
    repeat's rows (a repeat outside any other that holds a marked field)
    and each marked field: a number's sum (the records table's own value
    per record), an age's youngest to oldest, a date's earliest to latest,
    a yes/no's yes rows out of rows (inside a repeat, by the layout: a
    record without the repeat's rows adds 0 of 0). A pinned totals row,
    painted in its own shade (a row decoration: the table ignores a pinned
    row's color), applies the same rules to every record the filters keep;
    its text and its state icons, each in its own hue, keep 4.5:1 or more
    on it. Drafts count by default; the state
    filter keeps any combination of the six states (every state is "all"),
    and its chip in the line names what it keeps. "Sent" is the phone's state: a held
    upload shows as sent.
  - The group column fits the page's labels on one line up to about 45 %
    of the screen, wrapping a longer one on two lines. Each data column
    has a content minimum: its widest value, so no number is cut, and its
    header on up to two lines (the header row grows for two; the tooltip
    keeps the whole header). When the minimums and the pinned group
    column (fitted or dragged) fit the screen, the data columns share the
    rest, first toward one-line headers, each up to twice its minimum and
    at most 200 dp (never below its minimum), from the pinned column; any
    width left lies after the last column, never between the pinned
    column and the data. Otherwise they keep their minimums and scroll
    sideways under it. A count (the records, a repeat's rows, the state
    cell) shows 0 when there is nothing to count, in the group rows and
    the totals alike, and sorts as 0; a value shows 0 when it adds up to
    nothing and "—" where no record of its row holds one to add up; never
    an empty cell. A handle on the group
    column's header edge resizes it by finger or mouse, right to left
    included (96 dp to 75 % of the screen, never so wide that the states
    no longer fit beside it or that the header and the totals row take
    more than half the table, never narrower than it fits); a double tap
    fits it again.
  - The search keeps the rows whose label or code holds every word typed
    (`SearchFolding`); the totals are then those rows' only, on every
    page, and the screen says so («الصفوف المطابقة»). The value sheet of a filter searches its
    values the same way, building only the lines shown.
  - Per form, in the app's preferences (`SummaryPreferences`), the summary
    keeps its grouping, its sort and its group column's width, and opens on
    them; opened on a kept sort of a column beyond the screen, it scrolls
    that column, and its header's arrow, into view. It never keeps what
    leaves records out (the states, a value
    filter, the search): each opening shows every record.
  - Grouped by place, a place of the form with no kept record shows as an
    empty row: a place where a new record of this form can be made, by the
    one add rule the add picker and the place question read
    (`selectAddTargets`, `readFormPlaces`). A form granted only on a
    team's store therefore shows only the store, never the team's other
    places. A supervisor's managed team's place shows when that rule
    offers the form there: it is part of the form's work. No other place
    shows empty, nor another place under a filter on a place, nor any
    under a filter on a team. Places holding records stay rows as before.
    Since the form-first home, places with records come before the empty
    ones for every sort and either direction, each part sorted the same
    way (`sortSummaryRows`): at 2,000 places the few with records no
    longer hide among pages of empty rows.
    The form's places are read once while the summary is open, in one
    statement of one row per assignment. The rows show 50 a page under the
    pinned totals row (25, 50 or 100: since UI pass 2 the summary pages
    with the app's one pager, `TablePagerView`, as the records and the
    repeats do, once the rows outnumber 25); only the page's rows are
    built, and they are built again only when a choice or the records
    change.
  - The summary's search opens on demand in its bar. The table keeps the
    app's small step (10 dp) under the bar or the line above it; while the
    search has the keyboard, the active-filters line and the search's
    notice slide away (`AnimatedSize`) and slide back when it leaves, the
    table with them, never in one jump. It is the app's only search that
    opens on demand: the place list's sits in its bar, and a choice
    sheet's shows from the start.
  - A tap on a row opens the records table on exactly the records the row
    counted (`SubmissionsFilter.recordIds`), named by the row's group, with
    a place column («المكان») when they span places, and no state badges.
    Its add offers the assignments the assignment list offers the form on
    (`readAddTargets`, read when add is tapped): grouped by place, every
    one of the place (a place can carry several of the user's
    assignments: two teams, or a managed team's); grouped by team, the
    one its records belong to when exactly one, else the team's; grouped
    otherwise, and on the totals row, every one; in each, in the place
    picker's one order (`orderForPicking`: the places worked today first,
    tagged «اليوم», then by code, name and team). It opens the form at
    once only on a place
    row whose place has one candidate and whose records all sit on it
    (`addOpensAtOnce`); otherwise the candidates are listed by place and
    team with a search, even one; none is said. A form's empty place row,
    which has no records to open, starts a record there itself: at once
    when the place has one candidate (the place question then applies as
    on every start), else the place's candidates by team, whose pick
    starts without asking again; but only when no filter and no search is
    on: under either, a row without a kept record may hold records left
    out, and a tap says «لا سجل هنا يطابق التصفية أو البحث. لسجل جديد اضغط
    +.» and starts nothing. The totals row of a form without records
    does nothing. A record added there shows on that table with the row's
    (`SubmissionsFilter.addedSince`). The summary keeps its filters and
    scroll while in the stack, and recomputes after any write to the
    stored records (under another screen, once when it shows again).
  - A record that cannot be read counts as a record, adds nothing, and is
    counted on screen as unreadable; nothing throws. A record on a version
    without one of the columns adds nothing there, and the screen counts
    such records. A form without marked fields shows its counts and asks
    for a configuration sync (6.1.2 stored every field unmarked).
  - A number field inside a repeat may carry `summaryBy` in its free
    `properties` map: the name of a select-one field of the same repeated
    section. Its sum is then never added across that choice: the records
    table shows "<choice>: <sum> · <choice>: <sum>" (a row without a
    choice as "—"), and the summary shows one column per choice, in the
    option set's order. A record on a version without the property adds
    its plain sum to no choice. Without it, or naming no select-one of the
    section, the sum is plain, as before. The latest versions of 9
    production forms carry it (measured 2026-12-29), each on a number of an
    `invoiceDetails` repeat split by a choice of the same repeat. The
    server keeps a field's `properties` as an open map and sends it to
    phones unchanged.
  - A field's `properties.aggregation` (an `Aggregation` name, in any case)
    replaces the aggregation its type gives (`FieldTemplate.aggregationProperty`;
    the top-level `aggregation` key is only the phone's own storage of the
    resolved value: the server keeps no such key). `none` means a number
    that names something, as a voucher number: the records table shows it
    per record (a repeat's values listed, never added), and the summary has
    no column for it. The summary adds up a number only when its
    aggregation adds up across records (`sum`, the default, or `count`);
    only a `sum` is split by `summaryBy`. Without the property, nothing
    changes. Configuration sets it, for example on the production warehouse
    form whose voucher number is marked `showInSummary`.
  - Records of a disabled assignment or a removed form grant are counted
    and open with the table's existing edit rule; they are not marked.
  - The pass decodes each record's JSON once, off the screen's isolate
    (`runSummaryPass`); measured in the volume test at 1,000 and 3,000
    records and with 200-row repeats.

### The Home: An Activity's Forms (6.1.3)

The owner's decision (b) of 2026-12-21, with the same day's design: the
home is the current activity's forms; the activity is their context, not a
screen (`lib/features/home/presentation/home_wrapper_page.dart`,
`lib/features/activity_forms/`; tests
`test/features/activity_forms/form_first_home_test.dart`).

- The bar's title is the current activity's name, on one line with an
  ellipsis; an activity is named as a form is, by its label in the
  person's language, else by its name (`displayLabel`; read again since
  UI pass 2; a label blank or only spaces is its name since the review
  fixes), here, in the sheet below and in a share's header. With one
  enabled activity (98.7 % of users) it is plain text, whole on
  long-press.
  With several, a ▾ follows it: a tap opens a sheet of the enabled
  activities by name, each with its records not sent when there are any;
  a pick switches the home. The ▾ carries a badge while another activity
  holds records not sent. There is no activity list screen.
- The home opens on the activity last shown, kept per user
  (`CurrentActivityStore`, `home_activity:<localId>`), while it is enabled;
  else on the first enabled by name. An activity disabled since drops out
  and the home falls back. With none enabled the home says so.
- One card per form of the activity the add rule grants
  (`addGrantWhere`: an enabled assignment, an add or edit grant) or that
  this phone holds records of there (`readActivityFormCards`), by label.
  A card shows the form's label, «اليوم N» (made on this phone today) and
  «غير مرسلة N», each only when N > 0 (draft, final, failed or being
  sent, as the
  summary counts; records whose assignment and version are on the phone:
  `readRecordCounts`), then two labelled actions: «الملخص», which opens
  the form's summary as a tap on the card does, and «جديد» with its "+"
  (a tonal button, the floating "+"'s pair) when the form is stored and
  granted to add. They stack when they do not fit side by side. The forms
  granted but not on the phone show as one card after the others, with
  their number («استمارتان غير متاحتين على هذا الهاتف» · «زامن للحصول
  عليها»); its one action, «زامن الآن», starts the sync as the drawer's
  item does, and offline says to connect first. The counts follow every
  write to the stored records (once when the home shows again).
- A home message that names a step offers it as a button: with no
  activity on the phone, or no form for the person in the activity,
  «زامن الآن»; when the forms could not be read, «إعادة المحاولة».
- "+" (`startNewRecord`): with one place (one assignment) the form opens
  at once and the place question applies as on every start; with several,
  the place picker, titled «اختر المكان» over the form's label, lists
  them (code, name, nearest parent; the team where a place repeats), the
  places where a record of the form was made today first, each tagged
  «اليوم», then by label (`readNewRecordTargets`); a pick skips the
  question. Every place picker (a new record's, a move's, a split's,
  «اختر مكانًا آخر») has this order and these tags (`orderForPicking`),
  and every choice sheet is titled (the place pickers «اختر المكان» over
  the form). A start runs one at a time (`OneAtATime.newRecord`, for
  every "+" and every row that adds; `OneAtATime.share` for «مشاركة»): a
  double tap opens one picker, never a second left behind the first. A
  place shows no parent line only when the phone holds no
  parent for it (the server sends each assigned place's ancestors).
- **Temporary, this release only:** «الأماكن» in the bar opens the
  activity's old place list (`PlacesListButton`), one tap away while the
  forms home is new to the field. The next app release removes it with
  the list (option (c)). The main path (home, a summary or "+", the form)
  never goes through it, which the home's test proves. Build nothing new
  on it. At a text size above 1.3, or when the activity's name would not
  fit whole beside its label, it is an icon named by its tooltip, and the
  name takes the bar.
- The server's `home` setting at `"places"` opens the current activity's
  place list over the home, as the app opened an activity before 6.1.3;
  back returns to the forms (`03-config-fetching.md`, "Server-Named
  Settings"). The default, `"forms"`, opens the forms.
- The bar no longer shows the app's major version: the drawer's version
  item does.

### A Record's Place: Prevention, Move And Split

Since 6.1.3 one owner, `RecordPlacement` (`lib/data/record_placement.dart`),
answers which place a record and its list entries belong to: a record's
place is its assignment's org unit (`data_instances.assignment`, its only
link to a place), an entry's place its `reference_entries` org unit. It also
holds where a new record of a form may be made, in one statement
(`selectAddTargets`: the assignment list's rule, `AssignmentsDao
.listedWhere`, and the add grant), which the pickers (`readAddTargets`)
and the summary's places (`readFormPlaces`) read. SQL that names a
record's place joins it through the owner (`orgUnitJoin`, `recordJoins`,
`recordInPlace`); a test guards it.

- The form screen names the record's place under its title, whatever its
  level: name, code and parents, the nearest first, as an address reads
  (`RecordPlaceBar`, `placeParentsText`).
- Since 6.1.3 a title says what it is about, and is never cut without a
  way to read it whole (`ScreenTitle`,
  `lib/commons/custom_widgets/screen_title.dart`): the title over its
  context, each on one line cut at its end, both whole on long-press (a
  hover on a desktop); in an app bar both lines fit the bar at every text
  size, and the summary's bar grows to hold them at the bar's own clamp,
  1.34 (`ScreenTitle.barHeight`; since the review fixes the context no
  longer shrinks below the rest of the screen's text). A place the context
  starts with shows as a place shows, its code smaller and muted. The summary's bar and the records table's heading are the form's
  name over what they show: the place (its name, then its code) or «كل
  الأماكن», the summary row's group when it is not a place, the day and
  the states filtered. The form screen's title and the home's activity
  (with one activity) are whole on long-press too.
- Since 6.1.3's UI pass 2 the login's header names the system, not the
  programme: the Datarun mark (`assets/images/datarun_mark_white.png`, a
  white mark drawn tinted with the band's paired colour, 3:1 or more on
  it in either theme) over «Datarun», in Latin letters in every language
  (`appName`, `lib/core/app_identity.dart`), as the splash writes it
  (it wrote «DATARUN» until the review fixes). The programme keeps its
  localized name (`nmcpYemen`) on the About card, whose email and phone
  are copied on a tap that a snack bar confirms; with no copy icon (the
  owner's choice), one muted line under them says so («اضغط على البريد أو
  الرقم لنسخه», since the review fixes). The round illustration
  (`assets/launcher_icon/header_logo_white.png`) went; nothing else drew
  it. The launcher icon is unchanged.
  Its «تدريب» row shows the icon, the word and the switch only; what
  practice means («تدرّب دون التأثير…») slides in under the switch once
  it is on, in the tertiary pair, and away once off (`PracticeSwitch`);
  the switch carries it for a screen reader either way.
- Since 6.1.3 a record's state reads the same on every screen: one icon,
  one colour and one word per state, from one table (`recordStateLook`,
  `StatusBadge`, `lib/commons/custom_widgets/status_badge.dart`), the
  colour drawn 4.5:1 on what it sits on. The records table's state cells
  and its heading's counts, its filter drawer and footer, the summary's
  state counts and its sheet's states all read it; where a state is
  chosen (a filter) its word shows beside its icon, elsewhere a tooltip
  and a screen reader name it. A sent record is «مرسلة» everywhere (the
  drawer's chips said «مزامنة»).
- Since 6.1.3 a screen shows a place by its name, then its code, which is
  supplementary, not another name: smaller, muted, in tabular digits, and
  a place without a code by its name alone (`PlaceLabel`,
  `lib/commons/custom_widgets/place_label.dart`; read aloud "name,
  code"). One line cuts the name before the code; a narrow cell (the
  summary's place column) takes two lines, the code after the name or
  under it, and a name without a code both; a message naming a place (the place question, the «نقل»
  confirmation and its result, the list's matches) shows it the same way
  inside its sentence (`PlaceInText`). The pickers, the summary's rows,
  filters and chips, the records table's place column and the place bar
  all show it so (the place list keeps its own, until it goes); their
  tooltips and what a screen reader says name it in the same order
  (`placeShownOf`, «الشمال 0412»; `placeSpokenOf`, "name, code"). Plain text
  keeps one form, the code then the name (`placeLabelOf`): the exports'
  one cell «0412 الاسم», the sort, the search (by name or code) and the
  logs. A place without a name, or not on the phone, is named by its id:
  a code never stands alone, which a spreadsheet would read as a number
  and drop its zeros.
- A new record is made only after one question naming its place when all
  of these hold (`newRecordNeedsPlaceCheck`, and the caller for the last):
  the form's latest version has a list field; the place has no entry from
  the server on the phone; this phone holds no record of the form in the
  place, in any state; the person has another place for the form
  (`otherPlaces`); the place was not just picked from a sheet that named
  it (the summary's picker, the question's own «اختر مكانًا آخر»); the
  server's `startConfirmation` setting is on (by default; off, no new
  record is asked about: `03-config-fetching.md`, "Server-Named
  Settings"). The
  answers: «ابدأ», or «اختر مكانًا آخر» (the other places, each line its
  name and code over its nearest parent, and its team where the place
  repeats), whose pick starts at
  once. A tap outside leaves the question up; back leaves it and makes no
  record. Every way to a new record goes through `FormFlowBootstrapper`,
  which asks (`placePicked` from the summary's picker).
- A record that never left the phone can move to an assignment of another
  place the add rules offer its form on whose grant holds the add
  permission (the server serves a place's list only with it;
  `placementTargets`): never to another team's assignment of its own place,
  which would change only the team. Moving the whole record and moving
  some of its rows are one action, «نقل», the only word the person reads
  (since 6.1.3; «تقسيم» left the UI, its code names stay; new docs say
  "move rows"). From the records table's selection header, labelled, for
  one selected record; with more selected it stays, drawn unavailable, and
  a tap says to select one. The server's `moveSplit` setting (its name
  kept in the contract) off hides it (on by default;
  `03-config-fetching.md`, "Server-Named Settings"). The flow
  (`moveRecordToAnotherPlace`): when the form has a repeat with two rows
  or more, a sheet «نقل السجل», naming the place the record is in («من:
  …», since the review fixes), asks what moves, «السجل كله» or «صفوف من
  "…"» for each such repeat (else the whole record, unasked); rows are
  ticked on their list, all of them being the whole record when no other
  repeat holds rows (never an empty one left); while another repeat holds
  rows, every row of one may move apart, the screen and the confirmation
  saying the other's rows stay (since the review fixes); the place; what blocks it, said plainly; the list's
  matches; one confirmation (from, to, what moves and what stays; for
  rows, that the original returns to draft, the values left empty and
  that it cannot be undone); the result with «افتحه». When only picks from
  the place's list hold the whole record back and some rows hold none
  (`RecordPlacement.rowsWithoutListPicks`), the block says so and offers
  «انقل الصفوف المضافة على الهاتف فقط»: those rows come ticked, and
  «متابعة» goes on to the place already chosen. On the rows screen, by
  either way, a row that cannot go to another place (a pick from the
  place's list, an added entry whose definition a send carried, one not
  on the phone; `rowsWithoutListPicks`, before a place is chosen too)
  shows unavailable, no checkbox, with «من قائمة المكان: يبقى في هذا
  السجل»; the screen names the place the rows leave («من: …») and, once
  chosen, the one they go to («إلى: …»). No block inside «نقل» advises
  removing entries from the record: the list's block says that a record of
  another place is the supervisor's to correct (since the review fixes). Cancel at any step writes
  nothing. Every
  action on selected records is a labelled button in that header, under
  the count, wrapping as the text grows: «إرسال» (drawn unavailable when
  none is ready to send, a tap saying how many drafts were not sent),
  «نقل», «حذف» (asks first) and «إلغاء» (clears the selection). An
  action drawn unavailable is muted, not faded: the scheme's outline grey
  at 4.5:1 on the header, plainly lighter than one that acts (since UI
  pass 2; the disabled 38 % read 2.3:1 to 3:1);
  nothing floats over the table while records are selected, and the
  floating "+" returns once none is. The header takes at most 45 % of the
  table's height; past that it scrolls. The
  table's app bar implies no drawer icon: the
  footer's filter button is the one way to the filters. Its data and state are
  unchanged. Rows of its repeats (nested rows with them), each listed by
  up to three of its values as the form shows them (a choice by its
  label, a yes/no in words), can move into a
  new record (a new uid, the original's form version, a draft) on such an
  assignment: their metadata is made anew by `RepeatMetadataNormalizer`,
  outside the rows the new record takes the values that describe the
  occasion (dates and times, choices from an option set, yes/no) and
  leaves each part's counts and identifiers empty (numbers, texts, list
  entries, team and place pickers, coordinates, files and every other
  type; `RecordPlacement.splitCopies` names every type), and the original
  keeps the rest and becomes a draft, as any data change makes it. Whatever
  its type, the new record also takes each value outside the rows that the
  rows read: in the Show/Hide, Assign and calculation rules of the repeat,
  of the sections holding it and of every element in its rows, resolved as
  the form engine resolves a name, and what those values read in turn
  (`RecordPlacement._readOutsideRows`). Otherwise a status left empty by
  its type (ITN's mandatory Progress status) hides the rows in the new
  record, and its first save, back included, drops them. Rows that read an
  element of another repeat, a section, or a name the engine finds only by
  searching the whole form (its answer depends on the rows that exist)
  cannot move apart (`rowsVisibility`, which says to move the whole record
  or ask the supervisor). A value its type copies is left empty when the new
  record would hide it: a Show or Hide rule of its own, or of a section
  holding it, reads a value the new record does not hold as the original
  does (`RecordPlacement._hiddenInNew`); copied, it would be stored
  hidden and unseen, and the new record's first save would ask about it.
  Its
  confirmation says, line by line, that moving rows cannot be undone, the
  place left and the new record's place, how many rows stay, that both
  must be made final again, and, in one line, the values the new record
  leaves empty, to fill before it is made final; then the
  snackbar offers to open the new record («افتحه»).
- "Never left the phone" is `lastSyncDate == null`, a draft or final
  record, not deleted, no `isToUpdate` (`RecordPlacement.canChangePlace`).
  A send writes that date when it marks the record uploading, before the
  request goes out (6.0.0 on, 6.1.2 included). A failed state does not
  mean the server lacks the record: an answer can be lost, and a stop of
  the app cuts a send off, while the server saved it. So a record sent
  once, even one refused on its first send, never changes place on the
  phone; its place goes to the supervisor.
- When the place changes, the entries added on this phone that only the
  moved record or rows use, and whose definition no send carried, go to
  the new place, and the upload defines them there. A pick from the old
  place's list (or an entry not on the phone), an added entry whose
  definition a send carried, or an added entry another record, or a row
  staying behind, uses too, blocks the change with its name and what to
  do.
- "A send carried its definition" is the entry's `definitionSentDate`
  (schema 10), the entries' twin of the record's `lastSyncDate`: a send
  writes it with the records' own date, in the transaction that marks them
  uploading, before the request, for every entry of a record's own place
  that its data holds (`RecordPlacement.dateDefinitionsSent`), and nothing
  clears it. The server may then hold the entry in that place whatever
  became of the record that carried it: edited away from it after it was
  received, or deleted after a lost answer. A record never sent that picks
  it would otherwise take it along and be refused E4119 at every send. It
  is a fact apart from `addedOnPhone`, which keeps its meaning for the list
  sync's keep rule (10). An entry already in the
  new place neither moves nor blocks. An added entry whose name the new
  place's list holds (the add flow's own name rule, `findSameName`, on
  the server's entries there) is asked about first, on one screen of only
  those entries: «من القائمة» (the record points at the list's entry and
  the added one is deleted) or «أبقها جديدة», or «من القائمة للجميع». The
  choices apply in the change's transaction; back writes nothing; a list
  entry gone meanwhile blocks the change (`listChanged`). "Uses" reads as the list sync's keep
  rule reads it (`findRecordsUsing`). The confirmation names the place the
  record leaves and the one it goes to. Each change is one transaction
  that checks again; a send prepared meanwhile wins.

### Repeat Editing And Performance

- Row editing is transactional: pristine close, save, discard, and continue-editing have explicit behavior.
- Discard restores the opening snapshot; discarding a new row removes that exact provisional row.
- Delete confirms once for one or many selected rows.
- Dormant repeat rows retain one map control; field controls exist only while a row editor is open.
- The element/dependency graph remains eager and whole-JSON save remains active. These are residual optimization candidates, not required implementation invariants.
- Nested, row-local, sibling-to-repeat, and root-to-repeat dependencies are characterized by live-form fixtures and tests.

### Authentication And Configuration Sync

- The app is offline-first. A committed cached session opens local work directly when its access token is valid.
- If an expired token cannot refresh because the device is offline or the failure is transient, cached local work remains available.
- Only an explicit refresh rejection (`401` or `403`) clears active credentials; cached profile/database files remain.
- Token refresh has one network/rotation owner and concurrent refreshes serialize.
- Logout/revocation drains active configuration/upload cleanup before closing the user database scope.
- Configuration sync is sequential and local writes are retained resource by resource.
- Failed or partial runs do not mark configuration globally ready or advance successful-sync metadata.
- Retry reruns only failed/unattempted resources. Leaving the sync screen leaves the run on; its cancel, or the session's end, cancels the sync's request in flight and stops it.
- Since 6.1.3 a run on the sync screen that does not complete says «لم تكتمل المزامنة», names what did not update (each resource that did not succeed, by its row's name) and the next step: what is on the phone stays and can be worked with; «زامن الآن» tries again (the one primary button), and if it keeps happening, tell the system administrator; «الرئيسة» is a text button beside it. The ring, the words, the buttons and the rows scroll as one, so «زامن الآن» stays reachable at 320x568 dp and text 2.0 with every resource failed.
- Since 6.1.3 the session has one sync (`SyncManager`, in the session's scope), which every trigger runs and every screen observes. The first sync after login blocks on the sync screen; a due sync runs behind the home at start and when the app returns from the background (not on a return of focus), unless the server's `backgroundSync` is off. Due: every resource once the server's `syncIntervalHours` has passed since every resource last synced, else only the resources whose last run failed; never before the wait since the last run started (an hour, doubling with each run that does not complete, at most the interval). Each run records how it ended and each resource's result. The home shows a thin line under its bar while a run is on, reads again what a run stored once it shows (the place list keeping its page, the summary and the records table too), and says quietly when the phone's data is old (its last complete sync older than twice the interval: `PhoneDataOld`, with «زامن الآن»); the drawer's sync item says a run is on, or that the person stopped the last («أوقفتَ المزامنة»), or that it did not complete, and that it retries by itself, with when the phone last synced (a resource that keeps failing does not age it); the phone clock's warning is on the home (`PhoneClockWarning`) and slides in. A run nobody cancels may drop a place's list entries only under the keep rule's first three guards (10, decision D1 (a)). Every «زامن الآن» (the drawer's, the home's empty states and the data-old line) runs a sync as an automatic one runs (`startSyncNow`): behind the home, the drawer closing and the line and the bar's ring showing it; with `backgroundSync` off it blocks on the sync screen, as an automatic one then does. The home's say so in a snack bar, «بدأت المزامنة», or «المزامنة جارية» when they join a run on, with «التفاصيل», which opens the details (since the review fixes; the button itself does not change). The sync screen blocks only for the first sync after login. While a run is on, the home's bar holds a small progress ring among its actions, named «جارٍ المزامنة…» by its tooltip and to a screen reader (`SyncRunningAction`); a tap on it, or on the drawer's status, opens the sync's details (`SyncResourcesView(details: true)`, over the home, starting nothing): «متابعة في الخلفية» closes them, the run going on, and «إيقاف» stops it. The sync screen and its details are titled «المزامنة» and say in words what goes on («جارٍ المزامنة…», «حُدّث 1 من 3»; «اكتملت المزامنة»; a stop; a failure), then every resource of the run by its name and state from the run's start («بالانتظار», «جارٍ التحديث…», «حُدّث», «لم يُحدَّث», «أُوقف»; `SyncManager.resourceStates`), since the review fixes; a run the person stops ends as `SyncRunOutcome.stopped`, apart from one the session's end cuts (`cancelled`); the details then say «أوقفتَ المزامنة», as the drawer does, with «زامن الآن» next and no failure to report (since the review fixes; they read the recorded outcome once the run is no longer on). The 4 dp line only shows that a run is on: it is no target.
- Whole-resource `paged=false` transfer remains; delta/versioned transfer requires a server contract.

### Access And Deletion

- `assignment_forms` is the proven form/submission access source.
- Since 6.1.3 the app no longer syncs or stores `formPermissions` (the
  `user_form_permissions` table, which nothing read, is dropped in schema
  11).
- Synced edit requires explicit authorization, state, conflict, identity, and retry policy.
- Synced deletion is intended as soft deletion, but client state transition, offline retry, payload ownership, and server-time semantics are incomplete.
- Do not expose or consolidate synced edit/delete until these contracts are characterized end to end.

### Errors And Telemetry

- User-facing network/auth/submission failures cross typed categories and localized Arabic/English presentation.
- Cancellations are silent; internal exception/plugin details are not shown.
- Mobile decodes current nested/RFC/plain-text server responses and known
  `E3000`-`E3006` codes. Since 6.1.3 every code the server can answer for one
  upload item (`E4110`, `E4114`, `E4117`-`E4130`) has its own short message,
  read from a structured `code` or from the start of the item's text
  (`ServerFailure.serverCode`), so the server's English text is not shown
  (E4130's names the field and its row, read from that text);
  `E4111`-`E4113`, `E4115` and `E4116` are reserved on the server and keep
  their texts. A record's failure dialog shows the whole message and, in
  small text, the code for support.
- Submission bulk upload distinguishes complete, partial, rejected, malformed, and transport outcomes; prepared rows cannot remain stuck in `uploading`.
- Since 6.1.3 a record whose upload cannot be built on the phone (its pinned
  form version missing, an invalid household value, a household record
  with no assignment or with one not on the phone) fails alone,
  `syncFailed` with its own reason,
  before the request; the request carries the others, and none is made when
  nothing remains. Before, one such record failed every record of its send.
  Its reason is typed (`UploadNotBuilt`: `uploadFormVersionMissing`,
  `uploadInvalidHousehold`, `uploadAssignmentMissing`,
  `uploadNoAssignment`) and says what to do in Arabic and English; only a
  missing version or assignment says to sync. A failure to write those reasons fails the send
  and marks every prepared record failed, so none stays `uploading`. The
  two code-less item answers of server 6.5.12 (a form version not on the
  server, the unexpected-failure text) are known by their text and shown in
  the person's language.
- GlitchTip/Sentry release identity is `org.datarun.app@6.0.3+54`. Production
  telemetry excludes screenshots and projects only approved user identity.
- Server response shape remains inconsistent; a structured additive server contract is still required.

## Active Production Boundaries

### App, Session, And Configuration

```text
lib/main.dart
-> lib/app/di/injection.dart
-> lib/core/auth/auth_manager.dart
-> lib/di/init_active_session_scope.dart
-> lib/core/sync_manager/sync_manager.dart
-> seven ordered AbstractDatasource registrations (since 6.1.3)
-> remote API + per-user Drift database
```

`lib/di/injection.dart` owns the single GetIt locator. `AuthManager` owns the user scope/database. `registerUserConfigurationDatasources()` is the sole active configuration membership/order source.

### Form Capture And Upload

```text
table/assignment action
-> FormFlowBootstrapperController
-> exact cached FormTemplateVersion
-> FormElementControlBuilder + FormElementBuilder
-> scoped FormInstance
-> FormSubmissionScreen / repeat row editor
-> FormInstance.saveFormData()
-> DataInstancesDao.updateData()
-> SubmissionUploadService
-> server bulk submission endpoint
```

The active ownership and lifecycle details are in `02-form-flow.md`. Repeat scaling evidence is in `06-large-repeat-hang-data-loss.md`.

## Production Compatibility Boundary

Before changing ownership, state, persistence, sync, or storage, preserve and test:

- Android application ID, upload/Play signing distinction, and in-place Play upgrade path;
- per-user database filename/location and secure/shared storage keys;
- every migration from production-observed schema 3;
- cached historical form versions referenced by submissions;
- 11-character submission UID and repeat metadata identity;
- whole-form JSON and upload DTO compatibility;
- offline drafts/finals, sync state, retry idempotency, and partial-failure recovery;
- active datasource membership/order and user/form GetIt scope lifecycle.

`test/fixtures/database/schema_v3.sql` captures the observed production schema.
`test/fixtures/database/app_6.1.2_schema_v7.sql` is a database written by app
6.1.2's own code, with records in every state it produces;
`test/dev/app_6_1_2_database_upgrade_test.dart` opens it with the current code.
`test/dev/app_database_migration_test.dart` proves schema 3/4/5/6/7/8/9/10 to
11 upgrades preserve active cached form/submission JSON and managed teams, remove
the obsolete normalized repeat/data-value and data-element tables, and add the
bounded Reference cache, the managed teams' uid, the list entries' marker
(schema 9, `test/fixtures/database/schema_v8.sql` its source) and the date a
send first carried an entry's definition (schema 10,
`test/fixtures/database/schema_v9.sql` its source; best effort, it dates an
entry added on the phone that a record dated by a send holds, with the
earliest such date, and cannot know one whose sending record was deleted, or
edited away from it, before it). Schema 11 (C2,
`test/fixtures/database/schema_v10.sql` its source) drops the tables and
columns the app stored and nothing read, rebuilding each table that loses a
column (03, "Schema 11"). Schema 7 as this branch
creates it (`test/fixtures/database/schema_v7.sql`, the same statements as
6.1.2's) upgrades to exactly the schema a new install creates. Every upgrade
step can run again: drift writes `user_version` after the whole upgrade, in
a separate statement, so a start killed before it, or a downgrade that sets
`user_version` back, leaves the steps' changes at the old version. Each step
adds a column, table or index only if it is missing; the table drops use
`IF EXISTS`; a table is rebuilt only while it has a column its declaration
dropped. The tests upgrade schemas 3 to 10 and app 6.1.2's database on one
file, set `user_version` back (to 1 as well, for the schema-2 and schema-3
steps) and open it again, to exactly the tables, columns, indexes and
foreign keys a new install creates, every value of every kept column kept,
row for row.

Since schema 11 app 6.1.2's code opens a database 6.1.3 upgraded but
cannot work on it: its home, its syncs and its reads of activities,
places, assignments, forms, option sets and options fail, as 6.1.2 reads
the dropped tables and columns, several required in its schema (03,
"Schema 11", lists what fails and what still works; review C2). The next
start of 6.1.3's code upgrades the file again, cleanly, with every kept
value. A rollback after 6.1.3 reaches phones is a new build of 6.1.3's
code, never a re-release of an older version's code. Before schema 11,
6.1.2 could open a 6.1.3 database (schemas 8 to 10 only added).

Since 6.1.3 the app asks Google Play for an update as it starts, before a
session opens (`StartupCoordinator.run` calls `AppUpdateCheck.startOnce`
first), and Play's answer is the run's, shown on the login as on the home:
a required update (in-app update priority 4 or 5, set through the Play
Developer API at rollout) declined stops both behind its notice and
button; a downloaded one is offered as a restart on either. So a fix
rolled out as required reaches a phone whose session cannot open, which
before 6.1.3 stayed on the login screen with the check unreached (review
C2, F7). Up to 6.1.2 the check ran only in the home. The start never
waits on Play: the check is fired, not awaited; one that throws is
logged and the start goes on (its own try); a Play that fails or never
answers holds nothing (`startup_coordinator_test`). The app waits 15 s
for Play's answer to its check: the notice's «تحديث» then comes back,
with «لم يردّ Google Play…» and what to do, and what was stopped stays
stopped.

## Evolution Rule

New feature work must not silently deepen a known ownership or boundary problem.

- Identify the current owner and relevant debt before implementation.
- If a bounded, behavior-preserving move to the established owner is necessary for the feature, include it and remove the superseded path.
- If debt is unrelated or would broaden production risk, keep the feature slice
  narrow and record it in `11-current-work.md` only when it is accepted and
  prioritized; otherwise use a GitHub issue.
- Do not add compatibility wrappers, duplicate state, generic service layers, or alternate persistence merely to avoid understanding the current boundary.
- Protect product/data behavior, not accidental class/folder structure.

## Closure Rule

A bounded slice is closed only when:

1. The product/data contract is stated.
2. Active owners and inactive lookalikes are named.
3. Persistence, network, identity, migration, offline, and generated-code effects are evaluated.
4. The smallest executable check characterizes or fails before the fix and passes after.
5. Appropriate full checks pass without increasing analyzer debt.
6. A production-style device smoke runs when user data, auth, sync, migration, or forms are touched.
7. The focused map changes only when evidence changed.
8. Unresolved policy remains explicit instead of being implemented by assumption.

A failing test lands in the same commit as its fix, with the failure it
showed quoted in the message, so every commit passes (`AGENTS.md`). Nine
commits of `release/6.1.3` fail a test; `git bisect skip` them:

- `c191479e`, `26e63ca2` and `405a0299` (older than the rule, a test
  ahead of its fix): two tests of `record_move_test` (an entry another
  record's send carried, both routes) fail until `b9b2087e`;
- `074f74cb` (likewise): two tests of `record_split_rows_visibility_test`
  (the Progress repeat and the number repeat) fail until `cd0df3e4`;
- `eef63939`, `305295fe`, `595a987e`, `b8f34db8` and `64761287` (a run
  too narrow): `record_split_test`'s "every value type of the form
  engine is classified" fails, ValueType.Unknown unclassified, until
  `33ef2e03`.

Before each commit run the test files it touches and every test file that
imports a library it changes; the full suite (about two minutes on the
laptop, capped) settles it.

Future agents should start here, then read only the focused map for the
boundary being changed. Read `11-current-work.md` only for current priority and
`12-completed-work.md` only when historical provenance is needed. A
full-repository rescan is justified only when work crosses an unclassified
boundary.
