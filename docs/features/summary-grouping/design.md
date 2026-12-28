# Summary grouping: design

Status: DRAFT, revised 2026-12-29 after an [independent review](research/2026-12-29-design-review.md). Not tried out.
Nothing here is built. The owner decided on 2026-12-29 to design once for a record's own fields and for the rows of a
repeat. Part 1 (a record's own fields) is built in the app release after the continuous scan flow. Part 2 (rows) is
built with row-model step 3, once the phone has row tables.

> **Origin:** written by an agent on 2026-12-29 and revised the same day by an agent applying the coordinator's
> decisions on the review's findings, and the owner's later decisions as the coordinator relayed them
> ([section 13](#13-decisions-and-where-they-came-from)). The code was read at app
> [`b9a1b292`](https://github.com/DataRun-ye/data-run-mobile/commit/b9a1b292922d4d1b733c3ef1bcf94929f5da738f) (develop).
> The summary's code is unchanged from there to this branch. The volumes come from the summary's volume test and the
> row-model studies on
> [`docs/repeat-model-study`](https://github.com/DataRun-ye/data-run-mobile/blob/514062901a9d5fb574f8880058ece363c116f573/docs/features/repeats/research/2026-12-28-row-model-target.md).
> No server, database or device was used. The words quoted in 1.2 come from the owner's notes of 2026-12-28; they state
> the need, not the design.

Labels: **[S]** a source says it, and the [pattern research](research/2026-12-29-grouping-patterns.md) holds the
source; **[M]** measured, read in the code, or rendered in the [prototype](prototype/index.html) at 360 dp; **[R]**
the designer's reasoning. Names marked † wait for the owner's yes or no ([section 11](#11-names-to-confirm)). Copy
marked ‡ waits for operations to confirm it.

## 0. Words

The words are defined in the feature's glossary, [CONTEXT.md](CONTEXT.md): grain, record, row and line; key, level,
header line, subtotal and totals line; choice field and option; not added across, held back and «لا يُجمع»; view, kept
and reset. Field names here are the forms' names in English (`workday`, `transaction`). The screens show each form's
own labels. The prototype's labels and values are invented.

### Screen copy

Existing words stay as they are in
[intl_ar.arb:512-554](https://github.com/DataRun-ye/data-run-mobile/blob/b9a1b292922d4d1b733c3ef1bcf94929f5da738f/lib/l10n/intl_ar.arb#L512-L554).

| Thing | Arabic | Status |
| --- | --- | --- |
| The sheet and its sections | «العرض والتصفية» · «العرض» · «التصفية» | existing |
| Level 1 | «تجميع حسب» (group by) | existing |
| Adding level 2 | the row «إضافة مستوى» (add a level), like «إضافة تصفية» | new ‡ |
| Level 2, once set | «ثم حسب: {key}» (then by), with ✕ to remove it; its list titled «ثم حسب» | new ‡ |
| The level-1 key in that list | disabled, with «المستوى 1» | new ‡ |
| The view, when not the form's | the chip «تجميع: {key 1} ثم {key 2}» | new ‡ |
| A held-back cell | «لا يُجمع» (not added up) | new ‡ |
| The held-back notice | «لا يُجمع عبر «{field}»: {numbers}»; several fields joined by «؛» | new ‡ |
| The totals line | «الإجمالي ({groups})» | existing |
| No record kept by the filters | «لا سجل يطابق التصفية أو البحث.», from today's `summaryRowNoMatch` | new ‡ |
| The fold chevron, read aloud | «طيّ {group}» · «فتح {group}» | new ‡ |
| Part 2 | «يُعدّ» (counted), «من السجل», «من {repeat}», «سجلات بلا صفوف لا تظهر هنا: {count}», «أُزيل من التجميع: {keys}.» | new ‡, step 3 |

The columns view's copy is in [section 12](#12-the-columns-view-designed-deferred).

## 1. Context and tasks

### 1.1 What the summary does today [M]

- **One key.** Lines group records by the place, the team (when the records span teams), the entry day, or a field key
  ([summary_layout.dart:115-125](https://github.com/DataRun-ye/data-run-mobile/blob/b9a1b292922d4d1b733c3ef1bcf94929f5da738f/lib/features/form_summary/application/summary_layout.dart#L115-L125),
  [form_summary.dart:262-271](https://github.com/DataRun-ye/data-run-mobile/blob/b9a1b292922d4d1b733c3ef1bcf94929f5da738f/lib/features/form_summary/application/form_summary.dart#L262-L271)).
  The sheet picks it from one radio list
  ([form_summary_screen.dart:1587-1611](https://github.com/DataRun-ye/data-run-mobile/blob/b9a1b292922d4d1b733c3ef1bcf94929f5da738f/lib/features/form_summary/presentation/form_summary_screen.dart#L1587-L1611)).
- **Filters.** The states, and one value for each of any number of keys
  ([form_summary.dart:101-129](https://github.com/DataRun-ye/data-run-mobile/blob/b9a1b292922d4d1b733c3ef1bcf94929f5da738f/lib/features/form_summary/application/form_summary.dart#L101-L129)).
  They show as chips, the filters first and the grouping after them, with «إعادة الضبط» at the line's end
  ([form_summary_screen.dart:748-819](https://github.com/DataRun-ye/data-run-mobile/blob/b9a1b292922d4d1b733c3ef1bcf94929f5da738f/lib/features/form_summary/presentation/form_summary_screen.dart#L748-L819)).
- **Columns.** The records; each repeat's row count; each marked number, range or yes share; and the states. A number
  inside a repeat whose `summaryBy` names a choice field with the same parent section becomes one column per option,
  headed «{number}: {option}»
  ([form_summary_screen.dart:890-913](https://github.com/DataRun-ye/data-run-mobile/blob/b9a1b292922d4d1b733c3ef1bcf94929f5da738f/lib/features/form_summary/presentation/form_summary_screen.dart#L890-L913),
  [form_data_util.dart:68-83](https://github.com/DataRun-ye/data-run-mobile/blob/b9a1b292922d4d1b733c3ef1bcf94929f5da738f/lib/core/data_instance/form_data_util.dart#L68-L83)).
  A record-level number's `summaryBy` is ignored: `SummaryLayout` reads it only inside a repeat
  ([summary_layout.dart:129-131](https://github.com/DataRun-ye/data-run-mobile/blob/b9a1b292922d4d1b733c3ef1bcf94929f5da738f/lib/features/form_summary/application/summary_layout.dart#L129-L131)).
  The split is read from each record's own version
  ([summary_pass.dart:264-271](https://github.com/DataRun-ye/data-run-mobile/blob/b9a1b292922d4d1b733c3ef1bcf94929f5da738f/lib/features/form_summary/application/summary_pass.dart#L264-L271)),
  and a record on a version without it adds its plain sum to the no-option column
  ([form_summary.dart:504-531](https://github.com/DataRun-ye/data-run-mobile/blob/b9a1b292922d4d1b733c3ef1bcf94929f5da738f/lib/features/form_summary/application/form_summary.dart#L504-L531)).
- **Widths at 360 dp.** The label column fits its widest label on one line, from 96 dp up to 45 % of the width less the
  12 dp margin (150 dp); a longer label takes two lines. A value column is at least 84 dp (72 compact), as wide as its
  widest number and its header on two lines. When they do not fit, the table scrolls sideways under the pinned label
  column
  ([form_summary_screen.dart:106-109](https://github.com/DataRun-ye/data-run-mobile/blob/b9a1b292922d4d1b733c3ef1bcf94929f5da738f/lib/features/form_summary/presentation/form_summary_screen.dart#L106-L109),
  [:927-929](https://github.com/DataRun-ye/data-run-mobile/blob/b9a1b292922d4d1b733c3ef1bcf94929f5da738f/lib/features/form_summary/presentation/form_summary_screen.dart#L927-L929),
  [:1038-1155](https://github.com/DataRun-ye/data-run-mobile/blob/b9a1b292922d4d1b733c3ef1bcf94929f5da738f/lib/features/form_summary/presentation/form_summary_screen.dart#L1038-L1155)).
  The table leaves room under its last line for the "+" button
  ([:284-287](https://github.com/DataRun-ye/data-run-mobile/blob/b9a1b292922d4d1b733c3ef1bcf94929f5da738f/lib/features/form_summary/presentation/form_summary_screen.dart#L284-L287)).
- **Drill-down.** A tap on a line opens the records table on exactly that line's records
  ([:957-973](https://github.com/DataRun-ye/data-run-mobile/blob/b9a1b292922d4d1b733c3ef1bcf94929f5da738f/lib/features/form_summary/presentation/form_summary_screen.dart#L957-L973),
  [:1348-1368](https://github.com/DataRun-ye/data-run-mobile/blob/b9a1b292922d4d1b733c3ef1bcf94929f5da738f/lib/features/form_summary/presentation/form_summary_screen.dart#L1348-L1368)).
- **Notices.** Above the table: unreadable records, a search's totals, and records on an older version
  ([:847-885](https://github.com/DataRun-ye/data-run-mobile/blob/b9a1b292922d4d1b733c3ef1bcf94929f5da738f/lib/features/form_summary/presentation/form_summary_screen.dart#L847-L885)).
- **Kept.** The grouping, the sort and the label column's width, per form on this phone, each in its own preference.
  Never what leaves records out
  ([summary_preferences.dart:6-61](https://github.com/DataRun-ye/data-run-mobile/blob/b9a1b292922d4d1b733c3ef1bcf94929f5da738f/lib/features/form_summary/application/summary_preferences.dart#L6-L61)).
  Reset forgets them all
  ([form_summary_screen.dart:596-608](https://github.com/DataRun-ye/data-run-mobile/blob/b9a1b292922d4d1b733c3ef1bcf94929f5da738f/lib/features/form_summary/presentation/form_summary_screen.dart#L596-L608)).
- **Scope.** This phone's records only
  ([:60-62](https://github.com/DataRun-ye/data-run-mobile/blob/b9a1b292922d4d1b733c3ef1bcf94929f5da738f/lib/features/form_summary/presentation/form_summary_screen.dart#L60-L62),
  [intl_ar.arb:554](https://github.com/DataRun-ye/data-run-mobile/blob/b9a1b292922d4d1b733c3ef1bcf94929f5da738f/lib/l10n/intl_ar.arb#L554)).
- **Cost.** One pass decodes each record off the screen's isolate
  ([summary_pass.dart:99-100](https://github.com/DataRun-ye/data-run-mobile/blob/b9a1b292922d4d1b733c3ef1bcf94929f5da738f/lib/features/form_summary/application/summary_pass.dart#L99-L100)).
  Grouping, filtering and sorting then run in memory and take 1-12 ms at 1,000-3,000 records on a laptop
  ([summary_volume_test.dart:188-190](https://github.com/DataRun-ye/data-run-mobile/blob/b9a1b292922d4d1b733c3ef1bcf94929f5da738f/test/features/form_summary/summary_volume_test.dart#L188-L190)).
- **`summaryBy` in production.** "No production form carries it yet"
  ([09-production-boundaries:417-426](https://github.com/DataRun-ye/data-run-mobile/blob/b9a1b292922d4d1b733c3ef1bcf94929f5da738f/docs/agent-context/09-production-boundaries-and-work-strategy.md?plain=1#L417-L426))
  was written when the property was added (ca92808c, 2026-12-20) and has not been measured since. The configuration
  pass checks it again, with record-level numbers and their choice fields.

### 1.2 The need

The owner, 2026-12-28: "the summary only groups by first-level fields"; patterns for summarizing what repeats hold
"without flattening forms"; a "multi-key group-by (pivot-like) that stays intuitive on a phone".

The case today is a supervisor's warehouse movement form. Each record is one movement: opening, IN, OUT or closing, with
its day and its quantity. Grouped by day, the summary adds every movement type into one number [M: one key, no split
for a record-level number]. IN and OUT add up over any period. An opening or closing count is a snapshot: it adds up
across warehouses on one day, but a sum across days means nothing [S: Kimball, "additive across all dimensions except
time"; Analysis Services, inventory "cannot be aggregated along a time dimension"].

### 1.3 Who and where

- **Who:** a supervisor checking a warehouse ledger; a team leader checking a day's work against the paper report
  ([form_summary_screen.dart:60-62](https://github.com/DataRun-ye/data-run-mobile/blob/b9a1b292922d4d1b733c3ef1bcf94929f5da738f/lib/features/form_summary/presentation/form_summary_screen.dart#L60-L62)).
  Not analysts.
- **With:** a low-end Android phone, 360 dp wide, Arabic right to left, the text scale often raised [R: not measured].
- **Volumes [M]:** records per user per form: median 8, 90th percentile 48, 99th 275, maximum 2,009
  ([summary_volume_test.dart:18-20](https://github.com/DataRun-ye/data-run-mobile/blob/b9a1b292922d4d1b733c3ef1bcf94929f5da738f/test/features/form_summary/summary_volume_test.dart#L18-L20)).
  Rows per record: median 1, 99th percentile 52, maximum 270; the largest form has a median of 47 and a 99th percentile
  of 201 ([row-model study](https://github.com/DataRun-ye/data-run-mobile/blob/514062901a9d5fb574f8880058ece363c116f573/docs/features/repeats/research/2026-12-28-row-model-target.md#what-the-data-holds-m)).

### 1.4 Tasks and targets

| Task | What the user does | Target |
| --- | --- | --- |
| T1 | Read the ledger: each day's opening, IN, OUT and closing | The form's default view, no setup. Each day on one line holding all four. At 360 dp the day column stays pinned; without a sideways scroll the line shows, beside the records count, two of the four at text 1.0, one at 1.3 and none at 2.0; the rest are one sideways scroll away [M: prototype, the app's width rule, section 2.3]. |
| T2 | The campaign's IN and OUT totals | In the totals line. A count's total across days shows «لا يُجمع», and the notice line says why. |
| T3 | Which teams received how many nets | Grouped by team, sorted by «الكمية: صادر»; then by day as level 2. ≤ 6 taps from the default [M: 6 in the prototype]. |
| T4 | See the records behind one number | 1 tap on the number, a split cell included [M] |
| T5 | A team leader: households and nets per village per day | Two keys, several measures, every subtotal right |
| T6 | After step 3: bales and loose nets received per day | The grain switched to the barcode rows; day from the record, level from the row |
| T7 | Change the view, close the summary, come back; then return to the form's view | The change is kept; one tap («إعادة الضبط») returns to the form's default |
| T8 | A supervisor with 2,009 records groups by two keys | Each change shows within 100 ms on the lowest-end campaign phone [R] |

## 2. Concepts compared

### 2.1 The concepts

The concepts share the model of section 3: a grain, keys and measures, and numbers that are not added across declared
fields. They differ in how two keys and a split number sit on 360 dp.

- **A. Nested groups.** The keys stack downwards: each level-1 group is a header line with its subtotals, its level-2
  lines indented under it, a chevron to fold it. The columns stay the measures, as today [S: Excel's compact form;
  Airtable's subgroups; Numbers' summary rows]. The first draft offered three levels.
- **A′. One key, a split, and one more level.** Today's table, grouped by one key. A number declared not added across a
  choice field (`summaryBy`) shows as split columns when that choice field is not a key, now for a record-level number
  too. One optional level 2 («ثم حسب») nests under it, as in A, with subtotals. Two keys at most.
- **B. One key per screen.** A tap on a line opens the next key's summary of that line's records, with a path at the
  top. The records open at the last level [S: Power BI's "show next level"; Hoober, the detail page].
- **C. A pivot.** A′, and the last key may be laid across as columns while the cells show one measure picked from a chip
  [S: Gray et al., group-by, cross-tab and subtotals are one aggregation].

A is A′ without the split and with a third level, so A′ replaces it. B gives no overview: nothing is side by side, and
T1 takes six openings. The comparison that matters is A′ against C.

### 2.2 A′ against C, on the same tasks

Both run on the movement form as the owner decided it (section 3.3): the quantity moved in `الكمية`, split by
`transaction`, and the opening and closing counts in a field of their own, `الجرد`, also split by `transaction` and not
added across `workday`.

| Task | A′ | C |
| --- | --- | --- |
| T1 ledger, 6 days | 6 lines, each holding the records count, IN, OUT, opening and closing, then the states | 6 lines × 4 type columns. The cells hold one field: `الكمية` fills IN and OUT and leaves opening and closing «—»; `الجرد` the reverse. The four never share a line [M] |
| T2 IN and OUT totals | the totals line: IN 9,500, OUT 21,550; both count columns «لا يُجمع», with the notice [M] | the same, one field at a time |
| T3 teams | by team, sorted by «الكمية: صادر» (4 taps); by day as level 2 (6) [M]. No filter is needed; the prototype's demo adds one to OUT, which narrows the table | as A′: 18 teams stay lines |
| T4 a number's records | 1 tap on its cell [M] | 1 tap on its cell |
| T5 villages × days, several measures | nested, every measure | nested: several measures need it |
| T6 (part 2) days × levels | day, then level: 6 header lines with the day's count, ≤ 12 level lines | 6 lines × 2 level columns and «الإجمالي» |
| Views to learn | one: today's table, with header lines | two |
| Build [R] | header lines, indent, fold, «إضافة مستوى», the record-level split, a tap per split cell, the notice line | A′, plus the band header, the measure chip, the 12-value check, the totals column, cell shapes and `summaryColumns` |
| Main risk | a sideways scroll for the ledger at text 1.3 and above | a second view, which under the decided form never shows the whole ledger on one line |

### 2.3 Measured fit at 360 dp [M]

The [prototype](prototype/index.html) sizes its columns by the app's rule (section 1.1), in the fonts a phone draws:
Roboto, and Noto Naskh Arabic for Arabic, because the app names Rubik without bundling it
([test/support/real_fonts.dart:15-19](https://github.com/DataRun-ye/data-run-mobile/blob/b9a1b292922d4d1b733c3ef1bcf94929f5da738f/test/support/real_fonts.dart#L15-L19)).
Measured in headless Chrome at 360 px, light theme, scrolled to the start. "In view" means wholly in view beside the
pinned label column:

| Text | Label column (with its margin) | A′, the default: value columns in view | C: value columns in view |
| --- | --- | --- | --- |
| 1.0 | 108 dp | 3: the records, «الكمية: وارد», «الكمية: صادر» (84 dp each) | 3: opening, IN, OUT (84 dp each) |
| 1.3 | 108 dp | 2: the records (93), «الكمية: وارد» (84) | 2: opening (89), IN (84) |
| 2.0 | 151 dp | 1: the records (124) | 2: opening (118), IN (84) |

The label column is today's fitted width: 96 dp at text 1.0 and 1.3, and 139 dp at 2.0, fitted to its widest label.
With two keys (day, then the movement type), the indent and the longer labels widen it to 154 dp at text 1.0 and 162
at 1.3 and 2.0, and two value columns are in view at 1.0 and 1.3, one at 2.0. The
first draft's claims ("≤ 6 fit at text 1.0", "most cases fit without scroll") were false; the review measured about
three columns at 1.0 and two at 2.0 with a wider label column, and this rule gives the same at 1.0. The app's own golden
screenshots at the build are the check (test plan item 13).

### 2.4 Recommendation: A′ for part 1 [R]

A′ does every part-1 task with one view, which is today's table with header lines. C's one advantage was the ledger on
one line in a cross-tab. Under the decided form the cells hold one field, so C never shows the four values together,
while A′'s line holds all four, one sideways scroll away at the larger text sizes. C adds a second view and its own
controls for no part-1 task.

**The columns view stays designed and deferred** ([section 12](#12-the-columns-view-designed-deferred)). It is built
when a task needs a cross-tab, with totals, of a key that nothing declares (a split covers every declared one).
`summaryColumns` is deferred with it. The prototype keeps it reachable from its panel only, marked «لاحقاً», so that
the try-out compares both.

**If the sideways scroll slows T1 in the try-out:** the established remedy is to let people choose the columns shown
[S: NN/g's mobile tables: letting people choose which rows or columns appear works]. It is not designed here. The try-out decides
whether it is needed.

## 3. The model

### 3.1 The grain, and how a row inherits

- **Record grain (part 1).** As today: each record counts once. Keys are the record's: place, team, entry day and its
  field keys. A number inside a repeat is the sum of the record's rows, as today.
- **Row grain (part 2, step 3).** The summary counts the rows of one repeat, chosen under «يُعدّ». The choices are
  «السجلات» and the label of each repeat that holds a marked field, outermost first. A nested repeat's rows are a grain
  of their own [R: the study left this open; one grain per repeat covers both, with no special case].
- **Inheritance (part 2).** At the row grain, each row carries its record's keys (place, team, entry day, the record's
  field keys and its state) and its parent rows' marked fields. The key list shows them in two titled groups: «من
  السجل» and «من {repeat}».
- **Grain rule (part 2).** At the row grain the measures come from the grain's repeat and the repeats inside it. A
  record-level number is not offered, because every row of a record would add it again [S: Kimball, "different grains
  must not be mixed"]. The measure list says so in one line.
- **Counts (part 2):** the grain's count (the repeat's label), and «السجلات» as the number of distinct records holding
  those rows. Records without a row of the repeat are not counted; a notice says how many there are.
- **Switching the grain (part 2)** keeps the keys and filters that exist at the new grain and drops the rest, saying
  which: «أُزيل من التجميع: {keys}.»
- **The same totals at both grains [R]:** a row number's grand total is the same at the record grain and at the row
  grain. The test plan checks it.

### 3.2 Keys, levels and subtotals

- **Two keys at most in part 1** [M, the review: T1-T7 need at most two keys, and at text 2.0 three keys truncate the
  labels and cut the quantity column; S: Notion offers one sub-group layer]. Level 1 is today's radio list. Level 2 is
  added from the row «إضافة مستوى» under it, which opens the list «ثم حسب». Once set, the row reads «ثم حسب: {key}» with
  ✕ to remove it [S: Airtable's "Add subgroup" and trash icon; Google Sheets' Add and Remove; the sheet's own «إضافة
  تصفية»].
  - *The trigger for a third level:* a task that needs three keys at once on one screen, checked at text 1.3 on 360 dp.
- **Order:** the level-1 key shows disabled in the level-2 list, with «المستوى 1». Choosing as level 1 the key that holds
  level 2 swaps the two [R].
- **Subtotals sit on each header line,** above its level-2 lines [S: Excel's compact form puts subtotals at the top;
  Airtable's summary bar at the top of every group; Numbers' summary row above each group]. The totals line stays
  pinned under the headers, as today. Every subtotal is computed from the group's records, never by adding the numbers
  shown, so ranges, yes shares and distinct counts are right at every level [R; S: Gray et al.].
- **Only groups that hold records show** [S: Notion's "Hide empty groups"]. One exception stays as today: grouped by
  place at level 1, the form's empty places show as empty lines after the places with records
  ([form_summary.dart:337-348](https://github.com/DataRun-ye/data-run-mobile/blob/b9a1b292922d4d1b733c3ef1bcf94929f5da738f/lib/features/form_summary/application/form_summary.dart#L337-L348)).
- **Sort:** a header's tap sorts the level-1 groups by that column, as today. Level-2 lines keep their key's order, so
  the days inside a team stay in order. A held-back or empty value sorts last.
- **Fold:** each header line has a chevron at its start. Folding hides its level-2 lines only; it changes no number
  and is not kept.
- **Search:** a search keeps the lines whose label, or whose header line's label, matches. Header subtotals and the
  totals line are then those of the lines kept, as today's totals are
  ([form_summary.dart:349-366](https://github.com/DataRun-ye/data-run-mobile/blob/b9a1b292922d4d1b733c3ef1bcf94929f5da738f/lib/features/form_summary/application/form_summary.dart#L349-L366)).
- **Paging:** at 25, 50 or 100 a page, as today, counting level-1 groups. A page holds whole groups, so a header line is
  always on the page with its lines.

### 3.3 Measures, and numbers that are not added across

**Measures:** the records count, each repeat's row count (at the record grain), and each marked number, age or date
range and yes share, as today.

**The rule, in one line:** a cell, subtotal or total of a sum whose records hold more than one value of a field that the
number is not added across shows «لا يُجمع», and the notice line says why [R; S: Kimball's semi-additive facts;
Analysis Services' semiadditive measures; dbt's `non_additive_dimension`]. Every tool cited declares this on the
measure, by the dimension it must not be summed over.

**Two declarations name those fields.** Both sit in the number field's free `properties` map, which the server keeps and
sends unchanged, as `summaryBy` and `aggregation` do today
([09-production-boundaries:417-436](https://github.com/DataRun-ye/data-run-mobile/blob/b9a1b292922d4d1b733c3ef1bcf94929f5da738f/docs/agent-context/09-production-boundaries-and-work-strategy.md?plain=1#L417-L436)).

1. **`summaryBy` (existing): not added across one choice field.** Its meaning is only that. When its choice field is not
   a key, the number shows as split columns, one per option the kept records hold, so that no cell mixes options. When
   the choice field is a key, the number has one column and the lines above that key's level hold it back.
   - *Part 1 extends it* to a record-level number whose choice field lies outside every repeat, in the number's section
     or a section that encloses it. A repeat number keeps today's rule: a choice field with the same parent section.
     A repeat number split by a choice field of its record belongs to part 2, through inherited keys.
2. **`summaryNonAdditive`† (new, generic): not added across named fields.** It lists fields (a choice field, a date or a
   date-time) across which the number is never added. It only holds back: it makes no split columns. It generalizes the
   part of `summaryBy` that stops a sum, to any field.

A split that adds up, such as nets by bale and loose net, needs no declaration: grouping by the choice field gives each
option's sum and their total. Only a number whose sum across a field means nothing declares that field. IN plus OUT is no
total of anything, so the quantity declares `summaryBy: transaction`; a quantity per net type adds up and declares
nothing [R].

**Values compared:** a choice field by its option code; a date or a date-time by its day, as grouping does
([form_summary.dart:441-446](https://github.com/DataRun-ye/data-run-mobile/blob/b9a1b292922d4d1b733c3ef1bcf94929f5da738f/lib/features/form_summary/application/form_summary.dart#L441-L446));
an empty value counts as one more value. A named field that the latest version does not hold, or holds as another type,
is ignored, as `summaryBy` is today. Only form fields can be named: the entry day cannot, because a count typed a day
late would fall on the wrong day; a form that records counts carries its own day field [R].

**The movement form, as the owner decided it (option A):** a form that records counts keeps them in a field of their
own, declared not added across its day field. The quantity moved keeps `summaryBy`:

```json
{ "itns_wh_quantity": { "summaryBy": "transaction" },
  "stock_count":      { "summaryBy": "transaction", "summaryNonAdditive": ["workday"] } }
```

The field names are placeholders: the real ones come from the form in the batched configuration pass. The form today
keeps its counts in the quantity field [R: the first draft's reading of the form, not measured here]. Moving them is a
form change in that pass; records typed before it keep their counts in the quantity field, where they show as
«الكمية: رصيد افتتاحي» columns whose totals add across days. The pass counts how many there are.

**What the supervisor sees** (grouped by day, the form's default; invented values from the prototype, two warehouses):

| اليوم | السجلات | الكمية: وارد | الكمية: صادر | الجرد: رصيد افتتاحي | الجرد: رصيد ختامي |
| --- | --- | --- | --- | --- | --- |
| **الإجمالي (6)** | **67** | **9500** | **21550** | لا يُجمع | لا يُجمع |
| اليوم 1 | 12 | 3000 | 3700 | 16000 | 15300 |
| اليوم 2 | 12 | 1500 | 3850 | 15300 | 12950 |
| اليوم 3 | 12 | 2500 | 3500 | 12950 | 11950 |
| … | | | | | |

Notice line above the table: «لا يُجمع عبر «اليوم»: الجرد». Each day's line adds both warehouses' counts; IN and OUT add
up across days; the counts do not.

**What goes wrong if it is misconfigured:**

- The setting names a field the form lacks, or one later renamed: it is ignored, and the totals line adds counts across
  days, a number with no signal. The configuration pass checks every named field.
- A count typed into the quantity field (a form rule that allows it, or records older than the change): it shows as a
  «الكمية: رصيد افتتاحي» column whose total adds across days.
- Renamed option codes do not touch the setting, which names fields. The split shows the options the records hold.

**How it is removed:** the property is dropped from the form's next version. The summary reads it from the latest
version (3.4), so every record follows at once. The data never changes.

### 3.4 Older versions

- The declarations (`summaryBy`, `summaryNonAdditive`†) are read from the form's latest version, as the columns already
  are ([summary_layout.dart:106-146](https://github.com/DataRun-ye/data-run-mobile/blob/b9a1b292922d4d1b733c3ef1bcf94929f5da738f/lib/features/form_summary/application/summary_layout.dart#L106-L146)).
- They apply to every record whose own version holds the number and the named fields at the same paths, whether or not
  that version carried the property. A form that publishes the setting on a new version therefore covers its earlier
  records too.
- A record whose version lacks a named field is held back: its number is added to no cell. It still counts as a record
  and opens in the drill-down, and the existing older-versions notice counts it
  ([summary_pass.dart:138-149](https://github.com/DataRun-ye/data-run-mobile/blob/b9a1b292922d4d1b733c3ef1bcf94929f5da738f/lib/features/form_summary/application/summary_pass.dart#L138-L149),
  [intl_ar.arb:526](https://github.com/DataRun-ye/data-run-mobile/blob/b9a1b292922d4d1b733c3ef1bcf94929f5da738f/lib/l10n/intl_ar.arb#L526)).
- This replaces, for the summary, today's per-version read of the split and its no-option column for older records. The
  records table keeps reading each record's own version, unchanged (section 10).

### 3.5 How a held-back cell shows

- The cell says «لا يُجمع», muted. It still opens its records: only its sum is held back.
- **One notice line, in every view, whenever any cell is held back**, like today's older-versions notice: «لا يُجمع عبر
  «{field}»: {numbers}», one clause per field, joined by «؛». It shows when the held-back cells are scrolled out of view
  [M: in the prototype's default view, the count columns sit off-screen at every text size while the notice shows].
- A long-press on a held-back cell gives the same reason for that cell, as an extra; the screen reader reads «لا يُجمع»
  and the reason.

### 3.6 Known limit: a missing report lowers a total

A count not yet typed makes its day's total lower, with no signal: with one warehouse's day-5 closing missing, day 5's
closing shows the other warehouse's count alone [M: the prototype's "known limit" switch]. The drill-down shows which
records are there, each with its place. The summary knows no expected reports. Stock semantics, with balances derived
from movements, belong to the core's movement model (DataRun-ye/datarun-work#23) and are out of scope here.

### 3.7 Considered and rejected

- **(B) A per-option declaration** (`summaryBalance`, naming the day field and the options that are counts, holding
  totals back only). It ties a platform rule to option codes, so a renamed code silently turns a count into a flow,
  and stock rules belong to the core's movement model. The owner chose (A) on 2026-12-29.
- **Per-place entities, missing-place detection, and the first or last count of a period per place** (Analysis
  Services' FirstNonEmpty and LastNonEmpty; dbt's `window_choice` with `window_groupings` [S]). They are stock-ledger
  rules that are easy to get wrong in a summary. In the ITN campaign a shared warehouse holds one pile per supervisor
  (an assignment each), so the place is the wrong entity (the coordinator, 2026-12-29).

## 4. The screen: flows and states

### 4.1 The flow

```text
Home card ──▶ Summary (the form's default view)
               ├─ tap a cell or a line's label ──▶ its records (the records table; part 2: a rows list)
               ├─ tap a column header ──▶ level-1 groups sorted by it
               ├─ «العرض والتصفية» ──▶ sheet: level 1, «إضافة مستوى» / «ثم حسب»; states, values
               │                         (part 2: «يُعدّ»); each change applies behind the sheet
               ├─ chevron on a header line ──▶ fold or unfold that group
               └─ «إعادة الضبط» ──▶ the form's default view; nothing kept, no filter
```

### 4.2 States

| # | State | What the user sees | What the user can do |
| --- | --- | --- | --- |
| G0 | Loading | the indeterminate progress indicator, as today | back |
| G1 | One key | today's table, with split columns for a declared number | as today; tap a split cell |
| G2 | Two keys | header lines (tinted, bold, chevron, subtotals); level-2 lines indented 16 dp | fold; tap a line or a cell; sort |
| G3 | Something held back | «لا يُجمع» in those cells; the notice line above the table | long-press for the reason |
| G4 | Empty cell | «—» for a value, «0» for a count | nothing: a «—» cell opens nothing; an empty place line keeps today's tap |
| G5 | Sheet | «العرض»: «تجميع حسب», then «إضافة مستوى» or «ثم حسب: {key}» ✕; «التصفية» as today | each change applies at once; «إعادة الضبط»; «تم» |
| G6 | Level-2 list | the keys; the level-1 key disabled with «المستوى 1» | pick one |
| G7 | Records | the records table on the tapped records, titled with the path, e.g. «اليوم 2 · صادر» | as the records table today |
| G8 | Filtered or searched | the chips line, filters first; under a filter, a tap on an empty place line says «لا سجل هنا يطابق…», as today | ✕ on a chip; reset |
| G9 | Nothing kept by the filters | the chips line, then «لا سجل يطابق التصفية أو البحث.», then the table's headers and its totals line: 0 records, «—» values | ✕ on a chip; reset |
| G10 | Paged | 25/50/100 level-1 groups a page, as today's pager | page |
| G11 | A kept key gone from the form | the key is dropped; with none left, the form's default | — |
| G12 | Unreadable or older records | today's notices, unchanged; records held back by 3.4 are counted in the older-versions notice | — |
| G13 | Part 2: row grain | the grain's count first; keys «من السجل» and «من {repeat}»; a notice when records have no rows | as G1-G6 |
| G14 | Part 2: rows list | the tapped rows, newest record first; each row's headline and its record's place and day | open a row's record |
| G15 | Part 2: grain switched | the snackbar «أُزيل من التجميع: {keys}.» when keys were dropped | — |

### 4.3 Drill-down

- **One rule:** a tap opens the records behind what was tapped [S: Excel's and Google Sheets' double-click on a value
  opens its source data; today's line tap]. A split cell opens its option's records, so T4 is one tap; any other cell
  opens its line's records; a line's label opens the line's records; a totals cell opens its column's records; the
  totals line's label opens every record kept.
- A held-back cell still opens its records. A cell showing «—» on a line with records opens nothing [R]. A form's empty
  place line keeps today's tap: it starts a record there or, under a filter, says that no record matches
  ([form_summary_screen.dart:957-973](https://github.com/DataRun-ye/data-run-mobile/blob/b9a1b292922d4d1b733c3ef1bcf94929f5da738f/lib/features/form_summary/presentation/form_summary_screen.dart#L957-L973)).
- A column header's tap sorts, as today; it opens no records.
- **The target:** the records table on those records (`SubmissionsFilter.recordIds`), titled with the path of key values
  and the option. At the row grain, a rows list across records (part 2): today's records table cannot show which rows
  matched.

### 4.4 The chips line

As today, in today's order: the filters that leave records out first (states, then values), each a chip with its ✕;
then the view, as one chip, only when it differs from the form's default: «تجميع: اليوم ثم الفريق»; then «إعادة الضبط»
at the line's end, outside the scroll, always whole
([form_summary_screen.dart:748-790](https://github.com/DataRun-ye/data-run-mobile/blob/b9a1b292922d4d1b733c3ef1bcf94929f5da738f/lib/features/form_summary/presentation/form_summary_screen.dart#L748-L790);
S: Baymard, applied filters above the results; Material's input chips, removed by their trailing icon). The view chip's
✕ returns the view to the form's default; its parts change in the sheet. One chip, not one per key, keeps the line short
at 360 dp and text 2.0 [R].

### 4.5 Empty cells and large numbers

- A count with no record shows 0. A value with no record holding it shows «—», as today
  ([form_summary_screen.dart:2061-2063](https://github.com/DataRun-ye/data-run-mobile/blob/b9a1b292922d4d1b733c3ef1bcf94929f5da738f/lib/features/form_summary/presentation/form_summary_screen.dart#L2061-L2063)).
- Numbers are never shortened ("12.5k"): the summary is checked against paper, digit by digit [R]. A column is as wide as
  its widest number, as today. Past the screen, the table scrolls sideways under the pinned label column, the next
  column cut at the edge as the cue [S: NN/g].

### 4.6 Text 2.0, right to left, copy

- **Text 2.0:** headers take two lines, then cut, with the whole text on long-press, as today. The label column stays
  within 45 % of the width; a label takes two lines, then cuts. The indent stays 16 dp and does not scale. The chips
  line scrolls; «إعادة الضبط» stays whole. The notice line wraps.
- **Right to left:** the label column is at the right; the indent grows from the right. A folded group's chevron points
  left, toward the reading direction's end; unfolded, it points down [S: Material, directional icons mirror in RTL;
  R: the directions are the disclosure triangle's usual ones, which the research does not state]. Numbers are left-to-right runs in Latin digits.
- **One left-to-right check:** the same screens in English mirror whole.
- **The "+" button** keeps today's room: the table scrolls its last line above it.
- **Copy:** what happened, then what to do. No "!", no internal names, no property names on screen. «لا يُجمع عبر
  «{field}»: {numbers}» needs no agreement with a field's gender: the cell's word leads.

## 5. Common patterns, and where the design departs

The owner asked that the effort saved by dropping stock rules go into making the grouping's design and UX common (the
coordinator, 2026-12-29). Every control below follows what people already know from spreadsheets on phones, Airtable
and Notion group-by, Material's lists and data tables, and today's summary. The sources are in the
[research](research/2026-12-29-grouping-patterns.md), sections 1-8.

| Our control | The common pattern it follows | Source |
| --- | --- | --- |
| Level 1: a radio list in the sheet | today's summary; a modal bottom sheet presents a set of choices | today ([:1587-1611](https://github.com/DataRun-ye/data-run-mobile/blob/b9a1b292922d4d1b733c3ef1bcf94929f5da738f/lib/features/form_summary/presentation/form_summary_screen.dart#L1587-L1611)); Material bottom sheets (§8) |
| «إضافة مستوى», then the key list | Airtable's "Add subgroup"; Google Sheets' Add next to Rows; the sheet's «إضافة تصفية» | §8; today |
| ✕ beside level 2 | Airtable's trash icon per level; Sheets' Remove; Material's input chip removed by its trailing icon | §8 |
| At most two levels | Notion's one sub-group layer (Airtable allows three) | §2, §8 |
| A header line with subtotals, above its lines | Excel's compact form, subtotals at the top; Airtable's summary bar at the top of every group; Numbers' summary row above each group | §1, §8 |
| The header line stays when folded | Numbers: "The summary row remains visible even when the group is collapsed" | §8 |
| The fold chevron at the line's start | Numbers' disclosure triangle "on the left end of the group's summary row"; Notion's toggle "to the left"; Excel's button next to the item | §8 |
| Indent per level | Excel's compact form | §1 |
| Sort by a header's tap, an arrow on the sorted column | Material data tables; today's summary | §8; today |
| Level-1 groups per page: 25, 50, 100 | Material data tables' rows-per-page menu; today's pager | §8; today |
| A tap on a value opens its records | Excel's and Sheets' double-click on a value; today's line tap | §8; today |
| Chips for filters, then the view, then reset | Baymard's applied filters with "Clear all"; Material input chips; today's order | §6, §8; today |
| Reset to the form's view | Power BI's revert to the author's definition | §3 |
| Empty groups hidden | Notion's "Hide empty groups"; Airtable's choice to hide them | §2, §8 |
| Loading | Material's indeterminate progress indicator; today | §8; today |
| Nothing kept by the filters | Material's empty state for "a search that returns no results"; today's `summaryRowNoMatch` wording | §8; today |
| The whole text, or a reason, on long-press | Material tooltips: "tap and hold the element on mobile"; Power BI's long tap on a value | §3, §8 |
| Pinned label column and headers, sideways scroll | NN/g mobile tables | §5 |
| A total that means nothing is held back | Analysis Services' `None` and semiadditive measures; dbt's `non_additive_dimension`; Kimball | §4, §8 |

**Departures, each with its reason:**

1. **The chevron sits at the line's start, not its end.** Material's expanding list puts its arrow on the trailing edge
   (Flutter's `ExpansionTile`). In a table the line's end is off-screen past a sideways scroll; the start sits in the
   pinned label column. Numbers, Notion and Excel put it there too [S].
2. **The chevron points toward the reading end when folded and down when open,** as a disclosure triangle usually does
   [R: the research names Numbers' triangle, not its directions], not down and up as Material 1's expansion panel [S].
   A header line is a group in a table, not a panel.
3. **The totals line is pinned at the top,** where spreadsheets put grand totals at the bottom. Today's summary pins it
   there; on a phone the bottom is pages away [M: today's app].
4. **Sorting orders level 1 only.** Excel sorts "all the cells at the same level" of the field sorted [S]; part 1 offers
   no sort inside a group, so a team's days stay in order. A sort for level 2 is added if a task needs it [R].
5. **One tap opens the records,** where spreadsheets use a double-click: a phone has no double-click, and today's line
   opens on one tap.
6. **The view's chip shares the filters' line.** Baymard's line holds filters only. Today's summary already shows its
   grouping there, after the filters, and one reset clears both [M: today's app].
7. **Empty places show when grouped by place,** where Notion and Airtable hide empty groups: today's summary shows a
   form's empty places so that a supervisor sees where no record exists yet [M: today's app].
8. **A held-back cell shows a word, not a blank.** Analysis Services' `None` performs no aggregation [S]. Here a blank
   would read as "no records", which «—» and 0 already say, so the cell names what happened and the notice line says
   why [R].
9. **Pages count level-1 groups,** not lines: a group never splits across pages, so no «(تابع)» header is needed [R].
10. **No "collapse all".** Airtable offers it [S]. With two levels, a person who wants only the level-1 subtotals removes
    level 2: one tap on its ✕ [R].

**Heuristics pass at 360 dp** [M: every prototype state rendered in light and dark at text 1.0, 1.3 and 2.0, right to
left; the guided tour run through with no script error]. Found and fixed in the prototype:

- The prototype's own "after step 3" and «لاحقاً» tags covered «إعادة الضبط» and a header: they now sit in their own
  strip above the chips.
- With filters that keep nothing, the prototype said «لا توجد سجلات», a cause it cannot know; it now says
  «لا سجل يطابق التصفية أو البحث.», today's wording, beside «إعادة الضبط».
- The held-back notice took three lines at text 2.0, one clause per number; grouped by field it takes one line at 1.0
  and 1.3, and at most two at 2.0.
- Level 2 was a «ثم حسب: لا شيء» row with «لا شيء» in its list; it is now the add row «إضافة مستوى», like «إضافة تصفية»,
  and a ✕ beside the set level.
- Line labels drew bold (the browser's default for header cells); child labels are now regular, as the app draws them.
- The loading state was missing; it is added. The "+" button no longer covers the last line once scrolled to the end.

Checked and kept: the filters come first and «إعادة الضبط» stays whole at every text size; the badge on «العرض
والتصفية» counts the filters; the subtitle names the place and the filters; the chevrons mirror; dark theme contrast
holds (section 9). Known and accepted: at text 2.0 the view chip's ✕ needs a sideways scroll of the chips line, as
today's grouping chip does, and the chip itself opens the sheet.

## 6. Defaults, keeping and reset

- **The form sets the default** with `summaryGroup`† on its field keys: 1 or 2.
  - A field with `summaryGroup` must be a field key (marked `showInSummary`, outside every repeat, a type that groups),
    as keys are today
    ([summary_layout.dart:116-118](https://github.com/DataRun-ye/data-run-mobile/blob/b9a1b292922d4d1b733c3ef1bcf94929f5da738f/lib/features/form_summary/application/summary_layout.dart#L116-L118));
    else it is ignored.
  - Two fields at one level: the first in form order wins.
  - Level 2 without level 1: level 1 is the default's place, so `summaryGroup: 2` alone gives "place, then this field"
    [R].
  - The phone stores no form-level properties: the template tables have no properties column, and `toTemplateModel`
    passes none [M: the review]. So a form's default can name only its fields at level 2, and the place as level 1
    only by leaving level 1 undeclared. The team and the entry day cannot be declared.
- **With nothing declared,** the default is today's: grouped by place.
- **The person changes it.** Each changed part is kept per form on this phone, apart from the others, as today: the
  level-1 key (today's `groupBy` preference, read unchanged), the level-2 key (a new preference), the sort and the
  width. A part never changed follows the form's current default, including after a configuration change [S: Power BI's
  revert to the author's definition]. Part 1 stores no grain: "absent means records" is added in part 2.
- **Never kept:** the filters, the search and the folds, as today.
- **Reset** forgets every kept part and opens the form's default. It does not open "by place" unless that is the
  default.
- **Compatibility:** 6.1.x's kept `groupBy` is the level-1 key as before. If the form declares a level 2, it applies,
  since the person never changed level 2. A kept key that the form no longer has is dropped (G11).

## 7. Scope of the data

**Assumed:** the summary reads this phone's stored records and their rows. The ⓘ keeps saying so. The design needs
nothing else.

**If records from other phones were present later** (a supervisor's team view, say), the model holds and four things
change [R]:

1. **Where it is computed.** A supervisor over 600 teams would hold far more than 2,009 records. The phone would ask the
   server for the result of the same request (grain, keys, filters, measures), computed by the server's row table
   (row-model step 4). The screen stays the same.
2. **One rule set on both sides.** The declarations live on the form, not in the app, so the server applies the same
   "not added across".
3. **Counting once.** A record held on this phone and also fetched counts once, by its id.
4. **What the ⓘ and the states say.** The ⓘ names the source and its time. The states column shows server states for
   other phones' records; their drill-down opens records the person may not edit, within the person's access scope.

## 8. Volumes and the test plan

### 8.1 What must stay fast

- **Opening** reads and decodes once, off the screen's isolate, as today. At the record grain it reads at most a few more
  fields per record: the choice fields of record-level splits and the fields `summaryNonAdditive`† names [R].
- **Every change** of keys, filter, sort or search groups again in memory from the decoded records, with no read.
- **The worst cases [M]:** 2,009 records (the measured maximum) with two keys; 3,000 records (the volume test's case); at
  step 3, 275 records × 201 rows (≈ 55,000 rows, the 99th percentiles) and 1,000 records × 200 rows (200,000 rows, the
  volume test's heaviest case).
- **Budget [R]:** on the lowest-end campaign phone, release build: opening at the 99th percentile within 1 s; any change
  within 100 ms. That is about 10 ms on the laptop, and today's one-key grouping already takes up to 12 ms there
  [M: summary_volume_test.dart:188-190]. So the volume test is extended to two keys first, its times read, and only then
  is a faster grouping (key values encoded as small numbers once at opening) built, if the times need it.
- **The device check** is the owner's, as the volume test already says
  ([summary_volume_test.dart:22-27](https://github.com/DataRun-ye/data-run-mobile/blob/b9a1b292922d4d1b733c3ef1bcf94929f5da738f/test/features/form_summary/summary_volume_test.dart#L22-L27)).

### 8.2 Test plan, in plain words

1. **The movement ledger.** An invented movement form at two warehouses over six days, its counts in their own field.
   Grouped by day: the quantity splits into IN and OUT, the count into opening and closing; each day's counts add both
   warehouses; the totals line adds IN and OUT and holds back both counts; the notice line names the count and the day
   field.
2. **One key stays as it is.** Every existing summary test runs unchanged. A form with `summaryBy` on a repeat number,
   grouped by place, gives today's split columns.
3. **A record-level `summaryBy`.** Grouped by day alone, the quantity splits per option; a choice field in an enclosing
   section works; a choice field inside a repeat, for a record-level number, is ignored.
4. **`summaryNonAdditive`†.** Within one value of the named field: summed. Across values: held back. An empty value with a
   filled one: held back. Date-times on one day: summed. A named field the form lacks: ignored.
5. **Older versions.** A record whose version holds the fields but not the property follows the latest declaration. A
   record whose version lacks a named field is held back and counted in the older-versions notice. The records table
   shows what it showed before.
6. **The known limit.** A count missing for one warehouse on one day: that day's cell is the sum of the records present,
   and its drill-down lists them, each with its place. The test pins the limit, so a change to it is seen.
7. **Subtotals.** For each measure, a header line equals that measure computed from the group's records: a sum's
   subtotal equals its lines' sum; a range's or a yes share's equals the combination over its records.
8. **The notice line.** It shows whenever any cell is held back, in each view; one clause per field; none otherwise.
9. **Keeping and reset.** Each part survives closing the summary and restarting the app; an unchanged part follows a
   new default; 6.1.x's kept `groupBy` opens as level 1; a key the form lost is dropped; reset opens the form's declared
   default, and by place when it declares none.
10. **Drill-down.** A split cell opens exactly its option's records; a line's label the line's; a totals cell its
    column's; a held-back cell its records; a «—» cell nothing; an empty place line as today; the title names the path.
11. **Search, sort, paging.** A search keeps lines whose label or header line matches, and the subtotals and totals are
    those of the lines kept; a sort orders level 1 only; a page holds whole level-1 groups.
12. **Volume,** the existing test extended, before any key encoding: 2,009 and 3,000 records with two keys, every total
    right, times printed, grouping under the test's generous 1 s limit. At step 3, the same at 275 × 201 and 1,000 × 200
    rows.
13. **Screens.** Golden screenshots at 360 dp, in light and dark, at text 1.0, 1.3 and 2.0, right to left plus one left
    to right: the default with split columns, two keys, a folded group, held-back cells with the notice, the sheet with
    «إضافة مستوى» and with a level set, nothing kept by the filters, the records title. The default's goldens show
    which columns are in view; they are compared with section 2.3.
14. **What a screen reader says.** A line reads its path, then each column's header and value; a held-back cell reads
    «لا يُجمع» and its reason; a chevron reads «طيّ {group}» or «فتح {group}».
15. **Part 2.** A row number's grand total is the same at both grains; «السجلات» counts distinct records; records
    without rows raise their notice; a switch of grain drops row keys and says so.
16. **Device check** (the owner, release build, the lowest-end campaign phone): the budgets of 8.1.

## 9. Visual rule sheet

**Type** (the app's scale; sizes in sp at text 1.0):

| Role | Style | Weight | Colour |
| --- | --- | --- | --- |
| A level-2 line's label, a cell's number | bodyMedium 14/20 | 400 | onSurface |
| A header line's label and subtotals | bodyMedium 14/20 | 600 | onSurface |
| The totals line | bodyMedium 14/20 | 700 | onSurface, on the totals shade |
| Column headers | titleSmall 14/20 | 500 | onSurface |
| «لا يُجمع», «—» | labelMedium 12/16 | 400 | onSurfaceVariant |
| A notice line | bodySmall 12/16 | 400 | onSurfaceVariant, with a 16 dp icon |

**Surfaces:** level-2 lines on surface; header lines on surfaceContainerHigh; the totals line on today's totals shade
([form_summary_screen.dart:1719-1720](https://github.com/DataRun-ye/data-run-mobile/blob/b9a1b292922d4d1b733c3ef1bcf94929f5da738f/lib/features/form_summary/presentation/form_summary_screen.dart#L1719-L1720));
the pinned labels on surfaceContainer, as today.

**Contrast as painted [M]** (the scheme `ColorScheme.fromSeed(Colors.blue, contrastLevel: 0.5)`, the values the
scan-flow design computed; blends worked out by a script; the review recomputed all seven and they match):

| Pair | Light | Dark |
| --- | --- | --- |
| A number: onSurface on surface | 18.0:1 | 18.5:1 |
| Muted «لا يُجمع» / «—»: onSurfaceVariant on surface | 11.5:1 | 13.5:1 |
| Muted on a header line (surfaceContainerHigh) | 8.9:1 | 9.3:1 |
| A header's number on surfaceContainerHigh | 13.9:1 | 12.7:1 |
| The totals line: onSurface on the totals shade (#BCC1CC / #3F4650) | 10.5:1 | 9.5:1 |
| Muted on the totals shade | 6.7:1 | 7.0:1 |
| A pinned label: onSurface on surfaceContainer | 15.4:1 | 14.8:1 |

Muted text is never the only difference: «لا يُجمع» is a word, and «—» and 0 keep their meaning.

**Lines and cells:**

- At least 48 dp a line (40 when compact), growing with the text, as today. A cell is the whole line's height and its
  column's width: a target of at least 48 × 84 dp (72 compact).
- A header line: the chevron (24 dp icon in a 48 dp target) at the start, then the label, then the subtotals.
- A level-2 line's label is indented 16 dp. The chevron's room is kept on level-2 lines and the totals line, so labels
  align.

**Spacing:** a 4 dp base; the chips line 4 dp under the bar; notices 2 dp apart; the table 10 dp under what is above
it, as today. **Motion:** folding animates the height in 200 ms, as the line above the table does.

**Export («مشاركة»):** with two keys, one column per key, as Excel's tabular form [S]; header lines become subtotal lines
labelled «{group} · الإجمالي». A held-back cell exports as «لا يُجمع».

## 10. The two parts

Part 2 adds a grain, key sources and a drill target. It adds no other concept [R].

| Piece | Part 1: a record's own fields (the release after the continuous scan flow) | Part 2: rows (with row-model step 3) |
| --- | --- | --- |
| Grain | records only; «يُعدّ» hidden; no grain kept | «يُعدّ» shows when a repeat holds marked fields; the grain is kept |
| Keys | place, team, entry day, field keys; two levels | plus the grain repeat's and its parent rows' fields; the record's inherited |
| Measures | records, repeat row counts, numbers (a repeat number summed per record), ranges, yes shares | the grain's count, distinct records, the repeat's numbers; record numbers not offered |
| `summaryBy` | record-level numbers by record-level choice fields (new); repeat numbers as today | a row number by an inherited choice field, through the keys |
| `summaryNonAdditive`† | over record fields | over record or row fields |
| Defaults | `summaryGroup`† on field keys | `summaryGrain`† on the repeat section; `summaryGroup`† on row fields |
| Drill-down | the records table on the records | a rows list across records, from step 3's tables |
| Volume test | 2,009 and 3,000 records, two keys | 55,000 and 200,000 rows |

**What part 1 touches [M: files read]:**

- `summary_layout.dart`: record-level `summaryBy`, `summaryNonAdditive`†, `summaryGroup`†, all from the latest version.
- `summary_pass.dart`: the record-level split, done here only; the values of the fields the declarations name; the
  latest declarations applied to each record whose version holds the fields; records lacking a named field marked.
- `form_summary.dart`: `build` over one or two keys, returning level-1 groups with their lines; the held-back markers in
  `combineValues`, with their fields for the notice; the sort of level 1; paging by level-1 groups.
- `summary_choices.dart` and `summary_preferences.dart`: the level-2 key, kept apart.
- `form_summary_screen.dart`: the sheet's «إضافة مستوى» row and level list; header lines and folding; the notice line; a
  tap per split cell; the empty copy under filters.
- `LazyTable`: a tap per cell, and a decoration per line.

**What part 1 leaves untouched:** the records table's resolver, `FormDataUtil.extractTemplateValue` with `splitByOf` and
`valueOf`
([form_data_util.dart:9-111](https://github.com/DataRun-ye/data-run-mobile/blob/b9a1b292922d4d1b733c3ef1bcf94929f5da738f/lib/core/data_instance/form_data_util.dart#L9-L111)),
which the records table reads through
([data_submissions_dao.dart:550-553](https://github.com/DataRun-ye/data-run-mobile/blob/b9a1b292922d4d1b733c3ef1bcf94929f5da738f/lib/database/dao/data_submissions_dao.dart#L550-L553)).
Widening `splitByOf` would put a repeat number split by an enclosing choice field into the no-option split, and the
records table would show "—: sum" [R: the review]. Storage and upload are untouched too [R].

**What part 2 needs from step 3:** the row reader with inherited dimensions (the study's rule 1), and `record_rows` to
read and page rows across records
([row-model target, step 3](https://github.com/DataRun-ye/data-run-mobile/blob/514062901a9d5fb574f8880058ece363c116f573/docs/features/repeats/research/2026-12-28-row-model-target.md#2-the-path)).

## 11. Names to confirm

The configuration keys are named before anything is built or configured. The design does not depend on the names.

**Established names** [S, research §2-4 and §8]:

- Kimball: the *grain*; *additive*, *semi-additive* and *non-additive* facts; the *periodic snapshot*.
- Analysis Services: a measure's *AggregateFunction*, with *Sum*, *None*, *FirstNonEmpty* and *LastNonEmpty*;
  *semiadditive behavior*; *ByAccount*.
- dbt: a measure's `non_additive_dimension`, naming the dimension the measure is not aggregated over.
- BI tools and spreadsheets: *Rows*, *Columns* and *Values* (Excel, Google Sheets, Numbers); *Group* and *Sub-group*
  (Notion); *grouping levels* and *subgroups* (Airtable).
- DataRun today: `showInSummary` (a field shows in the summary), `summaryBy` (a number is split by a choice field) and
  `aggregation` (how a number's rows add up).

**Proposed, each for the owner's yes or no:**

| Proposed | What it holds | Why this name | Considered |
| --- | --- | --- | --- |
| `summaryNonAdditive`† | on a number: a list of field names it is never added across | dbt's `non_additive_dimension` names exactly this; Kimball's and Analysis Services' word; the `summary*` prefix of `summaryBy` | `summaryNotAddedAcross` (plain, longer); `summarySemiAdditive` (names a class, not the fields) |
| `summaryGroup`† | on a field key: its level in the default view, 1 or 2 | "group" is the screen's «تجميع» and Notion's and Airtable's word | `summaryLevel`; `summaryRows` (the spreadsheets' Rows area) |
| `summaryGrain`† | part 2, on a repeat section: the default grain is its rows | Kimball's grain. It replaces the first draft's `summaryCount`, which sets the grain, not a count | `summaryCount`; `summaryUnit` (collides with org unit) |
| `summaryBy` (kept) | on a number: a choice field it is not added across, split into columns | shipped in 6.1.x; renaming it would break any form configured since | — |

`summaryColumns` waits for the columns view; its name is chosen when that view is built.

## 12. The columns view: designed, deferred

**Trigger to build it:** a task that needs a cross-tab, with totals, of a key that nothing declares. `summaryColumns`
is deferred with it.

**What it is.** With two keys, level 2 can be laid across: one column per value the kept records hold, in the key's
order, under a band naming the key; then «الإجمالي» when the measure adds up across the column key; then the states.
The cells show one measure, picked from the chip «القيمة: {measure} ▾»; date ranges are not offered there.

**Rules carried from the review:**

- The switch is offered only when the column key has at most 12 values among all the form's records, not the kept
  ones, so a filter never flips the view [R: the limit is invented; the measured fit is three columns at text 1.0].
- A split number goes in the cells only when its choice field is a key, so no table is made only of «لا يُجمع».
- The chips keep today's order: the filters first, then the view chip «تجميع: {key 1}، أعمدة: {key 2}», then the measure
  chip, then «إعادة الضبط».
- A cell opens its own records; a line's label the line's; a totals cell its column's.
- Under the decided form (counts in their own field), the cells hold one field, so a ledger never shares a line here
  [M: the prototype].

**Copy** (new ‡): «عرض «{key}» أعمدة» (the switch); «القيمة: {measure}» (the chip); «في الخلايا» (its list's title);
«لـ«{key}» أكثر من 12 قيمة، فلا يُعرض أعمدة.» (the switch's reason).

## 13. Decisions and where they came from

| Decision | Origin |
| --- | --- |
| Design once for records and rows; part 1 after the continuous scan flow, part 2 with row-model step 3 | the owner, 2026-12-29, relayed in the coordinator's brief |
| Option (A): the generic "not added across" setting; no stock rules in the summary; counts in a field of their own | the owner, 2026-12-29, relayed by the coordinator |
| Spend the effort saved on common patterns and UX | the owner, 2026-12-29, relayed by the coordinator |
| A′ for part 1; the columns view deferred with its trigger | the coordinator, on review finding 1; confirmed by the comparison (2.4) |
| Declarations from the latest version; records lacking a field held back and counted | the coordinator, on finding 2 |
| Per-place entities, missing places and first/last out of scope; finding 4 kept as a known limit | the coordinator, 2026-12-29 |
| `summaryBy` means only "not added across"; two keys at most; today's chip order; the notice line; the split in `summary_pass.dart` only | the coordinator, on findings 5, 7, 8, 9 and 10 |
| Everything marked [R] | the designer's reasoning, open to review |
