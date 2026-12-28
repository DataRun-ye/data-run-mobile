# Summary grouping: design

Status: DRAFT, 2026-12-29. Not tried out. Designed for the owner's decision of 2026-12-29: one design for a record's
own fields and for the fields inside a repeat. The record part is built in the app release right after the continuous
scan flow. The row part plugs into the same design once the phone has row tables (row-model step 3). Nothing here is
built.

> **Origin:** written by an agent on 2026-12-29. Code read at app
> [`b9a1b292`](https://github.com/DataRun-ye/data-run-mobile/commit/b9a1b292922d4d1b733c3ef1bcf94929f5da738f) (develop).
> The volumes come from the summary's volume test and the row-model studies on
> [`docs/repeat-model-study`](https://github.com/DataRun-ye/data-run-mobile/blob/514062901a9d5fb574f8880058ece363c116f573/docs/features/repeats/research/2026-12-28-row-model-target.md).
> No server, database or device was used. The owner's words quoted here are the owner's notes of 2026-12-28 and 2026-12-29;
> they state the need, not the design.

Labels: **[S]** a source says it ([pattern research](research/2026-12-29-grouping-patterns.md)), **[M]** measured or read
in the code, **[R]** the designer's reasoning. Words marked † are proposed and wait for the owner's choice (section 10,
Q3); copy marked ‡ waits for operations to confirm it.

## 0. Words

**Design words.** These are used in this document and proposed for the code. Each has one meaning.

| Word | Meaning |
| --- | --- |
| unit | What the summary counts: a record, or a row of one repeat. Today it is always a record. |
| key | A value that sorts units into groups: the place, the team, the entry day, or a marked field. The code already has `SummaryKey` ([form_summary.dart:31-53](https://github.com/DataRun-ye/data-run-mobile/blob/b9a1b292922d4d1b733c3ef1bcf94929f5da738f/lib/features/form_summary/application/form_summary.dart#L31-L53)). |
| group keys | The keys in order, one level each: the first makes the outer groups, the next splits each of them. |
| column key | At most one key, the last one, laid across the table: one column per value. |
| measure | What a cell shows for its units: a count, a sum, a range or a yes share. |
| subtotal | A group's measures over all of its units, shown on the group's header line. |
| held back | A total the summary does not show because adding it up would mean nothing. Its cell says «لا يُجمع». |
| balance | A number that holds a level at a moment (stock at opening or closing), not a flow. It adds up across places, never across days. |
| inherited key | A key of the record (place, day, a record field) that each of its rows carries at the row unit. |

**Screen words** (Arabic; a gloss in English). Existing words are kept as they are in
[intl_ar.arb:512-554](https://github.com/DataRun-ye/data-run-mobile/blob/b9a1b292922d4d1b733c3ef1bcf94929f5da738f/lib/l10n/intl_ar.arb#L512-L554).

| Thing | Arabic | Status |
| --- | --- | --- |
| The sheet and its sections | «العرض والتصفية» · «العرض» · «التصفية» | existing |
| The first key | «تجميع حسب» (group by) | existing |
| The next keys | «ثم حسب» (then by); its empty value «لا شيء» (none) | new ‡ |
| The column key switch | «عرض «{key}» أعمدة» (show {key} as columns) | new ‡ |
| The measure in the cells | «في الخلايا» in the sheet; the chip «القيمة: {measure}» | new ‡ |
| The layout, when not the form's | the chip «تجميع: {keys joined by ثم}، أعمدة: {key}» | new ‡ |
| The unit | «يُعدّ» (counted), with «السجلات» or the repeat's own label | new ‡, step 3 |
| A held-back total | «لا يُجمع» (not added up) | new ‡ |
| The row total in columns | «الإجمالي» | as the totals row's «الإجمالي ({groups})» |
| A continued group at the top of a page | «{group} (تابع)» | new ‡ |

Field names in this document are the forms' names in English (`workday`, `transaction`). The screens show each form's
own labels. The prototype's labels are invented.

## 1. Context and tasks

### 1.1 What the summary does today [M]

- **One key.** Rows group records by the place, the team (when the records span teams), the entry day, or a field
  marked `showInSummary` that lies outside every repeat
  ([summary_layout.dart:115-125](https://github.com/DataRun-ye/data-run-mobile/blob/b9a1b292922d4d1b733c3ef1bcf94929f5da738f/lib/features/form_summary/application/summary_layout.dart#L115-L125),
  [form_summary.dart:262-271](https://github.com/DataRun-ye/data-run-mobile/blob/b9a1b292922d4d1b733c3ef1bcf94929f5da738f/lib/features/form_summary/application/form_summary.dart#L262-L271)).
  The sheet picks it from one radio list
  ([form_summary_screen.dart:1587-1611](https://github.com/DataRun-ye/data-run-mobile/blob/b9a1b292922d4d1b733c3ef1bcf94929f5da738f/lib/features/form_summary/presentation/form_summary_screen.dart#L1587-L1611)).
- **Filters.** The states, and one value for each of any number of keys (`SummaryFilter.keyValues`,
  [form_summary.dart:101-129](https://github.com/DataRun-ye/data-run-mobile/blob/b9a1b292922d4d1b733c3ef1bcf94929f5da738f/lib/features/form_summary/application/form_summary.dart#L101-L129)).
  They show as chips with «إعادة الضبط» at the line's end
  ([:748-819](https://github.com/DataRun-ye/data-run-mobile/blob/b9a1b292922d4d1b733c3ef1bcf94929f5da738f/lib/features/form_summary/presentation/form_summary_screen.dart#L748-L819)).
- **Columns.** The records; each repeat's row count; each marked number, range or yes share; and the states. A number
  inside a repeat whose `summaryBy` names a choice of its repeat becomes one column per choice
  ([form_summary_screen.dart:898-906](https://github.com/DataRun-ye/data-run-mobile/blob/b9a1b292922d4d1b733c3ef1bcf94929f5da738f/lib/features/form_summary/presentation/form_summary_screen.dart#L898-L906),
  [form_data_util.dart:57-111](https://github.com/DataRun-ye/data-run-mobile/blob/b9a1b292922d4d1b733c3ef1bcf94929f5da738f/lib/core/data_instance/form_data_util.dart#L57-L111)).
  A record-level number's `summaryBy` is ignored: the layout reads it only inside a repeat
  ([summary_layout.dart:129-131](https://github.com/DataRun-ye/data-run-mobile/blob/b9a1b292922d4d1b733c3ef1bcf94929f5da738f/lib/features/form_summary/application/summary_layout.dart#L129-L131)).
- **Drill-down.** A tap on a row opens the records table on exactly that row's records
  ([:957-973](https://github.com/DataRun-ye/data-run-mobile/blob/b9a1b292922d4d1b733c3ef1bcf94929f5da738f/lib/features/form_summary/presentation/form_summary_screen.dart#L957-L973),
  [:1348-1368](https://github.com/DataRun-ye/data-run-mobile/blob/b9a1b292922d4d1b733c3ef1bcf94929f5da738f/lib/features/form_summary/presentation/form_summary_screen.dart#L1348-L1368)).
- **Kept.** The grouping, the sort and the group column's width, per form, on this phone. Never what leaves records
  out ([summary_preferences.dart:6-12](https://github.com/DataRun-ye/data-run-mobile/blob/b9a1b292922d4d1b733c3ef1bcf94929f5da738f/lib/features/form_summary/application/summary_preferences.dart#L6-L12)).
  Reset forgets them all
  ([form_summary_screen.dart:596-608](https://github.com/DataRun-ye/data-run-mobile/blob/b9a1b292922d4d1b733c3ef1bcf94929f5da738f/lib/features/form_summary/presentation/form_summary_screen.dart#L596-L608)).
- **Scope.** This phone's records only
  ([:60-62](https://github.com/DataRun-ye/data-run-mobile/blob/b9a1b292922d4d1b733c3ef1bcf94929f5da738f/lib/features/form_summary/presentation/form_summary_screen.dart#L60-L62),
  [intl_ar.arb:554](https://github.com/DataRun-ye/data-run-mobile/blob/b9a1b292922d4d1b733c3ef1bcf94929f5da738f/lib/l10n/intl_ar.arb#L554)).
- **Cost.** One pass decodes each record off the screen's isolate
  ([summary_pass.dart:99-100](https://github.com/DataRun-ye/data-run-mobile/blob/b9a1b292922d4d1b733c3ef1bcf94929f5da738f/lib/features/form_summary/application/summary_pass.dart#L99-L100)).
  Grouping, filtering and sorting then run in memory and take 1-12 ms at 1,000-3,000 records on a laptop
  ([summary_volume_test.dart:188-190](https://github.com/DataRun-ye/data-run-mobile/blob/b9a1b292922d4d1b733c3ef1bcf94929f5da738f/test/features/form_summary/summary_volume_test.dart#L188-L190)).

### 1.2 The need

The owner, 2026-12-28: "the summary only groups by first-level fields"; patterns for summarizing what repeats hold
"without flattening forms"; a "multi-key group-by (pivot-like) that stays intuitive on a phone".

The case today is the supervisor's warehouse movement form (`A3Ao5Dsxyac`, live version 4). Each record is one
movement. Its main section holds `workday`, `transaction` (opening, IN, OUT, closing), `from_to`, `team`,
`othersideinfo` and `itns_wh_quantity`. Grouped by day, the summary adds every movement type into one number. IN and OUT
add up over any period. Opening and closing are balances: they add up within one day, across warehouses, but summed
across days they mean nothing [S: Kimball, "balances are additive across all dimensions except time"].

### 1.3 Who and where

- **Who:** a supervisor checking a warehouse ledger; a team leader checking a day's work against the paper report
  ([form_summary_screen.dart:60-62](https://github.com/DataRun-ye/data-run-mobile/blob/b9a1b292922d4d1b733c3ef1bcf94929f5da738f/lib/features/form_summary/presentation/form_summary_screen.dart#L60-L62)).
  Not analysts.
- **With:** a low-end Android phone, 360 dp wide, often at text 1.3 or larger, Arabic right to left.
- **Volumes [M]:** records per user per form: median 8, 90th percentile 48, 99th 275, maximum 2,009
  ([summary_volume_test.dart:18-20](https://github.com/DataRun-ye/data-run-mobile/blob/b9a1b292922d4d1b733c3ef1bcf94929f5da738f/test/features/form_summary/summary_volume_test.dart#L18-L20)).
  Rows per record: median 1, 99th percentile 52, maximum 270; the largest form has a median of 47 and a 99th percentile
  of 201 ([row-model study](https://github.com/DataRun-ye/data-run-mobile/blob/514062901a9d5fb574f8880058ece363c116f573/docs/features/repeats/research/2026-12-28-row-model-target.md#what-the-data-holds-m)).

### 1.4 Tasks and targets

| Task | What the user does | Target |
| --- | --- | --- |
| T1 | Read the ledger: each day's opening, IN, OUT and closing, side by side | One screen, no setup: the form's default view. Each day on one line. |
| T2 | The campaign's IN and OUT totals | In the totals line. Opening and closing are never summed across days. |
| T3 | Which teams received how many nets | Two keys (team, then day) with a filter on OUT; ≤ 6 taps from the default |
| T4 | See the records behind one number | 1 tap on the number |
| T5 | A team leader: households and nets per village per day | Two keys, several measures, every subtotal right |
| T6 | After step 3: bales and loose nets received per day | The unit switched to the barcode rows; day from the record, level from the row |
| T7 | Change the view, close the summary, come back; then return to the form's view | The change is kept; one tap («إعادة الضبط») returns to the form's default |
| T8 | A supervisor with 2,009 records groups by three keys | Each change shows within 100 ms on the lowest-end campaign phone [R] |

## 2. Concepts compared

The three concepts share the model of section 3: a unit, keys and measures, and the rule that holds back meaningless
totals. They differ in how several keys are laid out on 360 dp.

**A. Nested groups (an outline).** The keys stack downwards. Each group is a header line with its subtotals, and its
children follow, indented. A chevron folds a group. The columns stay the measures, as today. This is Excel's compact
form [S], Airtable's subgroups (three levels at most) [S] and the several row fields of Numbers on iPhone [S].

**B. One key per screen (drill-down levels).** The summary stays as it is today. A tap on a row opens the next key's
summary of that row's records, with a path at the top («اليوم 2 ◂ نوع الحركة»). The records open at the last level.
This is Power BI's "show next level" on phones [S] and the usual mobile master-detail list [S: Hoober].

**C. A pivot: nested groups, and the last key optionally across (recommended).** A's outline, and one more choice: the
last key can be laid across as columns when it has few values. Then the cells show one measure, picked from a chip.
The unit, keys, measures and held-back totals are the same in both shapes. Only the layout of the last key changes
[S: Gray et al.: group-by, cross-tab and subtotals are one aggregation].

| Task / measure | A. Nested | B. One key per screen | C. Pivot |
| --- | --- | --- | --- |
| T1 ledger, 6 days × 4 types | 30 lines (6 headers, 24 children). A day reads down 5 lines; one type across days is scanned. | One day at a time: open each day (6 taps, and back each time). | 6 lines × 4 columns. A day reads along one line: opening + IN − OUT = closing. |
| T2 IN and OUT totals | Regroup type first, then day: the type headers carry them. | Group by type: one line each. | In the totals line, under their columns. |
| T3 teams × days, 18 teams | team, then day: 18 headers; sort by subtotal | team, then tap each team | as A (18 values stay as lines) |
| T4 a number's records | tap its line | tap at the last level | tap its cell |
| T5 villages × days, 4 measures | fits: the columns are the measures | fits | as A (several measures need the nested shape) |
| T6 after step 3, days × levels | as T1 in A | as T1 in B | as T1 in C |
| Several measures visible | all, as today | all, as today | all when nested; one when the last key is across |
| On 360 dp at text 2.0 | as today's table, plus 16 dp of indent per level | as today | nested as A; across, 2-3 value columns in view, the rest by sideways scroll under the pinned labels [S: NN/g] |
| Build [R] | header lines, indent, fold, levels in the sheet | a stack of summaries, a path, a back stack | A, plus cell taps, a spanning header and the measure chip |
| Main risk | T1's table, the one the owner names, never appears | no overview: nothing is side by side | the most to build, and two shapes to learn |

**Recommendation: C.** It is the only concept that shows the ledger the owner asked for (T1) on one screen and keeps
the nested shape for keys with many values and for several measures (T3, T5). Its two shapes are two views of one
computed result, so a change of shape or of the cell's measure needs no new grouping [R; S: Gray et al.]. B suits a
person who looks at one group at a time; C covers that with today's value filter.

C's risks and their answers:
- **Two shapes to learn:** the form's default opens on the right one (section 5). The columns shape is one switch on
  the last key, and its chip says what the cells hold.
- **Sideways scroll:** columns are allowed only for a key with at most 12 values among the kept units. The labels and
  the header stay pinned [S: NN/g]. Most cases fit without scroll: 4 movement types, 2 levels, yes/no.
- **Build size:** the record part needs no new screen. The sheet gains two rows and the table gains header lines and cell
  taps.

**Which shape fits which case:**

| Case | Shape |
| --- | --- |
| One key, any number of values | today's table |
| Two keys; the last has few values (≤ 6 fit at text 1.0, ≤ 12 with scroll); one measure matters | columns: day × type, village × yes/no, day × level |
| Two or three keys; the last has many values, or several measures matter | nested: team then day, village then day |
| One group at a time | one key plus a value filter (today) |

## 3. The model

### 3.1 The unit, and how a row inherits (settles 1)

- **Record unit (part 1).** As today: each record counts once. Keys are the record's: place, team, entry day, and its
  marked fields outside repeats. A number inside a repeat is the sum of the record's rows, as today.
- **Row unit (part 2, step 3).** The units are the rows of one repeat, chosen in the sheet under «يُعدّ». The choices
  are «السجلات» and the label of each repeat that holds a marked field, outermost first. A nested repeat's rows flatten
  into their own unit [R: the study left this choice open; a unit per repeat covers both, with no special case].
- **Inheritance.** At the row unit, each row carries its record's keys (place, team, entry day, the record's marked
  fields and the record's state) and its parent rows' marked fields. The key lists show them in two titled groups:
  «من السجل» (from the record) and «من {repeat}» (from the row).
- **Grain rule.** At the row unit the measures come from the unit's repeat and the repeats inside it. A record-level
  number is not offered, because every row of a record would add it again [S: Kimball, "different grains must not be
  mixed"]. The measure list says so in one line: «أرقام رأس السجل تظهر حين يُعدّ «السجلات».»
- **Counts at the row unit:** the unit's count (the repeat's label), and «السجلات» as the number of distinct records
  holding those rows. Records without any row of the repeat are not units. When the kept records hold some, a notice
  says how many: «سجلات بلا صفوف لا تظهر هنا: {count}».
- **Switching the unit** keeps the keys and filters that exist at the new unit and drops the rest, saying which:
  «أُزيل من التجميع: {keys}.»
- **The same totals at both units [R]:** a row number's grand total is the same at the record unit and at the row unit.
  The test plan checks it.

### 3.2 Keys, groups and subtotals (settles 2)

- **Up to three keys**, in order [S: Airtable caps grouping at three levels]. The first is picked from today's radio
  list. Each next key comes from a «ثم حسب» line, with «لا شيء» to remove it.
- **Order:** choosing for the first level a key already used at a later level swaps the two. The «ثم حسب» list shows the
  keys already in use as disabled, with the level they hold.
- **Subtotals sit on each group's header line,** above its children [S: Excel's compact form puts subtotals at the top
  of each group]. The grand total stays pinned under the header, as today. Every subtotal is computed from the group's
  units, never by adding the numbers shown, so ranges, yes shares and distinct record counts are right at every level
  [R; S: Gray et al.].
- **Only groups that hold units show** [S: Notion and Airtable hide empty groups]. One exception stays as today: grouped
  first by place, the form's empty places show as empty first-level lines, after the places with records.
- **Sort** applies at each level: first-level groups by their subtotals, and the children within each group. A held-back
  or missing value sorts last.
- **Fold:** each header line has a chevron at its start to fold its group. Folding hides lines only; it changes no total.
  It is not kept.
- **Columns:** the last key alone may go across: «عرض «{key}» أعمدة». It is offered when there are two keys or more, and
  only when the key has at most 12 values among the kept units. Otherwise the switch is off and says why: «لـ«{key}» أكثر
  من 12 قيمة، فلا يُعرض أعمدة.» The columns are the values the kept units hold, in the key's order, as the split columns
  are today
  ([form_summary.dart:273-297](https://github.com/DataRun-ye/data-run-mobile/blob/b9a1b292922d4d1b733c3ef1bcf94929f5da738f/lib/features/form_summary/application/form_summary.dart#L273-L297)).
  After them come «الإجمالي» when the measure adds up across the column key (3.3), and the states column.
- **One measure in the cells** while the last key is across, picked from the chip «القيمة: {measure} ▾». Date ranges are
  not offered there: they do not fit a cell [R].

### 3.3 Measures, and how a meaningless total is stopped (settles 3)

**Measures:** the unit count, the records, each repeat's row count (at the record unit), and each marked number, age or
date range and yes share, as today. Sums and counts are the measures the owner named. Ranges and yes shares keep
today's rules.

**Two declarations stop a meaningless total.** Both sit in the number field's free `properties` map, which the server
keeps and sends unchanged, as `summaryBy` and `aggregation` do today
([09-production-boundaries:417-436](https://github.com/DataRun-ye/data-run-mobile/blob/b9a1b292922d4d1b733c3ef1bcf94929f5da738f/docs/agent-context/09-production-boundaries-and-work-strategy.md?plain=1#L417-L436)).

1. **`summaryBy`: never added across a choice.** It names a select-one field. The number's sum is never added across
   that choice's values.
2. **`summaryBalance`†: added only within one time value.** It names the time field (`over`) and, when the number also
   has `summaryBy`, which of that choice's values are balances (`values`). Without `values` the whole number is a
   balance. The movement form would carry:

```json
{
  "summaryBy": "transaction",
  "summaryBalance": { "over": "workday", "values": ["opening", "closing"] }
}
```

The option codes here are placeholders. The real ones come from the form in the batched configuration pass.

**The rule, for every cell, subtotal and total of a sum** [R; S: the semi-additive practice of Kimball, Analysis
Services and SQLBI]:

- If the cell's units hold more than one value of the `summaryBy` choice, the sum is held back.
- Else, if that value is a balance (or the whole number is one), and the units hold more than one value of `over`, the
  sum is held back.
- Else the sum shows.

A balance still adds up across warehouses and teams within one day, which is what the owner described.

**How the rule shows in each layout:**

| The `summaryBy` choice is… | Nested shape | Columns shape |
| --- | --- | --- |
| a group key | one column for the number; header lines above that key's level show «لا يُجمع» | as nested, for the lines |
| the column key | — | one column per value; no «الإجمالي» column. The chip's line says why: «{measure}: لا تُجمع قيمها عبر «{choice}»». |
| not a key | one column per choice, as today | every cell mixes the choice, so each says «لا يُجمع». The chip's line offers «إضافة «{choice}» إلى التجميع». |

A balance across days shows «لا يُجمع» in its totals cell. The day lines show the balance, and the IN and OUT totals
show. A long-press on «لا يُجمع» says why: «{values}: أرصدة لا تُجمع عبر «{over}»» or
«{measure}: لا تُجمع قيمها عبر «{choice}»». The screen reader says the same.

**What happens to `summaryBy`: kept and extended.**

- **Kept,** because only a declaration stops a meaningless total when the person groups without the type. Grouping can
  show each type's sum, but nothing in the data says that the types must not be added [R]. Analysis Services keeps the
  same knowledge on the account dimension ("ByAccount") [S].
- **Extended** in two ways. The choice may sit in the number's own section or in any section that encloses it, so a
  record-level number can be split by a record-level choice. And the rule above applies at every level of the groups.
- **Not merged with `summaryBalance`,** because the two are independent: a stock count is a balance with no split; a
  quantity per net type is split but is no balance.
- **Forms already using it:** at 6.1.3, "No production form carries it yet"
  ([09:417-425](https://github.com/DataRun-ye/data-run-mobile/blob/b9a1b292922d4d1b733c3ef1bcf94929f5da738f/docs/agent-context/09-production-boundaries-and-work-strategy.md?plain=1#L417-L425));
  the configuration pass checks it again. A repeat number with `summaryBy` behaves exactly as before at one key: the
  same split columns, and the records table's «choice: sum · choice: sum» cell is untouched. The only visible change is
  for a record-level number with `summaryBy`, which the summary ignores today and then splits. Setting it on version 4
  of the movement form now changes nothing until this build ships, and then gives the split. That alone fixes the
  meaningless day total at one key.

**Rules for the declarations:**

- Names follow `summaryBy`'s convention: a field's name, resolved in the number's section or the sections enclosing it.
- `over` names a select-one, a date or a date-time. The pass reads it even when it is not marked for the summary.
- Records whose value of `over` is empty count as one more value ("no day"), so mixing them with a day holds the balance
  back.
- A declaration that names no such field, or `values` without `summaryBy`, is ignored, as `summaryBy` is today.
- A record on an older version without the declaration adds its plain sum, as today: its sum goes to the no-choice
  column.

## 4. The screen: flows and states (settles 2 and 4)

### 4.1 The flow

```
Home card ──▶ Summary (the form's default view)
               ├─ tap a cell or a line ──▶ its records (a records table; at the row unit, a rows list)
               ├─ chip «القيمة: …» ──▶ measure sheet ──▶ cells change; nothing is grouped again
               ├─ «العرض والتصفية» ──▶ sheet: unit, keys, columns, measure; states, values
               │                         each change applies behind the sheet
               ├─ chevron on a header ──▶ fold / unfold that group
               └─ «إعادة الضبط» ──▶ the form's default view; nothing kept
```

### 4.2 States

| # | State | What the user sees | What the user can do |
| --- | --- | --- | --- |
| G0 | Loading | the progress indicator, as today | back |
| G1 | One key | today's table | as today |
| G2 | Nested, 2-3 keys | header lines (tinted, bold, chevron, subtotals); children indented 16 dp a level | fold; tap a line; sort by a header |
| G3 | Columns | a header band naming the column key; one column per value; «الإجمالي» when it adds up; the states column; the chip «القيمة: …» above | tap a cell, a line's label, a totals cell; change the measure |
| G4 | Something held back | «لا يُجمع» in those cells; the chip's line gives the reason when a whole column is missing | long-press for the reason |
| G5 | Empty cell | «—» for a value, «0» for a count, both muted | nothing: an empty cell opens nothing |
| G6 | Sheet | «العرض»: «يُعدّ» (step 3), «تجميع حسب», «ثم حسب» ×2, the columns switch, «في الخلايا»; «التصفية» as today | each change applies at once; «إعادة الضبط»; «تم» |
| G7 | Columns not possible | the switch off and disabled, with its reason under it | pick another last key |
| G8 | Records | the records table on the tapped units; its title the path, e.g. «اليوم 3 · وارد» | as the records table today |
| G9 | Row unit (step 3) | the unit's count first; keys «من السجل» and «من {repeat}»; a notice when records have no rows | as G1-G7 |
| G10 | Rows list (step 3) | the tapped rows, newest record first; each row's headline and its record's place and day | open a row's record |
| G11 | Unit switched | the snackbar «أُزيل من التجميع: {keys}.» when keys were dropped | — |
| G12 | Filtered or searched | the chips line, as today; under a filter or search, an empty place line says «لا سجل هنا يطابق التصفية أو البحث…», as today | ✕ on a chip; reset |
| G13 | Paged | at 25/50/100 lines a page, as today; a page that starts inside a group repeats its header, «{group} (تابع)» | page |
| G14 | A kept key gone from the form | the key is dropped; with none left, the form's default | — |
| G15 | No records | «لا توجد سجلات», as today | «+» |
| G16 | Unreadable or older records | today's notices, unchanged | — |

### 4.3 Drill-down

- **One rule:** a tap opens the units behind what was tapped. In the nested shape every cell of a line has the line's
  units, so the whole line is the target, as today. In the columns shape, a cell opens its own units, a line's label
  opens the whole line's, a totals cell opens its column's, and the totals line's label opens every unit kept.
- A held-back cell still opens its units: only its sum is held back.
- The header's tap sorts, as today. It never opens records [S: Power BI on phones drills from cell values only, never
  from headers].
- **The target:** the records table on those records (`SubmissionsFilter.recordIds`), titled with the path of key
  values. At the row unit, a rows list across records (step 3): today's records table cannot show which rows matched.

### 4.4 Filters

As today: states, and a value for any key, each a chip with its ✕, and «إعادة الضبط» at the line's end [S: Baymard,
applied filters above the results]. At the row unit a value filter on a row key keeps those rows. The layout shows as
one chip, only when it differs from the form's default in any part (unit, keys, columns, measure). The chip names the
whole layout: «تجميع: اليوم ثم نوع الحركة», or with the column key «تجميع: اليوم، أعمدة: نوع الحركة», and at the row
unit it starts «يُعدّ: …». Its ✕ returns the layout to the form's default; the parts are changed in the sheet. One chip,
not one per part, keeps the line short at 360 dp and text 2.0 [R]. In the columns shape the measure chip always shows,
first in the line.

### 4.5 Empty cells and large numbers

- A count with no unit shows 0. A value with no unit holding it shows «—», as today
  ([form_summary_screen.dart:2061-2063](https://github.com/DataRun-ye/data-run-mobile/blob/b9a1b292922d4d1b733c3ef1bcf94929f5da738f/lib/features/form_summary/presentation/form_summary_screen.dart#L2061-L2063)).
  In the columns shape both are drawn muted, so the filled cells stand out [S: Excel lets empty cells show blank; R:
  the app's 0 and «—» keep their meaning].
- Numbers are never shortened ("12.5k"). The summary is checked against paper, digit by digit [R]. A column is as wide
  as its widest number, as today. Past the screen, the table scrolls sideways under the pinned labels, with the next
  column cut at the edge as the cue [S: NN/g].

### 4.6 Text 2.0, right to left, copy

- **Text 2.0:** headers take two lines, then cut, with the whole text on long-press, as today. The pinned column stays
  within 45 % of the width. The column key's band takes up to two lines. The indent stays 16 dp a level and does not
  scale. The chips line scrolls. The sheet scrolls, and the columns switch's reason wraps under it.
- **Right to left:** the labels column is at the right. Columns run in the key's order from right to left, and
  «الإجمالي» and the states come last, at the left. The indent grows from the right. A folded group's chevron points
  left, toward the reading direction; unfolded, it points down. Numbers are left-to-right runs in Latin digits.
- **One left-to-right check:** the same screens in English mirror whole.
- **Copy:** what happened, then what to do. No "!", no internal names, no property names on screen. Words agree with
  whatever label a form gives: «قيمها» (its values) carries the agreement, never the field's label.

## 5. Defaults, keeping and reset (settles 2)

- **The form sets the default** with properties on the elements it concerns, which phones and the server already carry
  unchanged [R]:
  - `summaryGroup`† on a key field: its place in the default grouping (1, 2 or 3);
  - `summaryColumns`† on one key field: the default column key (it must also be the last group key);
  - `summaryCount`† on a repeat section (step 3): the default unit is its rows.

  The cell's default measure is the unit's first marked number in form order, else the unit's count.
- **With nothing declared,** the default is today's: grouped by place.
- **The person changes it.** A change is kept per form on this phone, as the grouping is today: the unit, the keys, the
  columns, the cell's measure, the sort and the width. Filters, the search and folds are never kept, as today.
- **Kept only once changed:** a person who never changed the view gets the form's current default, including after a
  configuration change [S: Power BI on phones, "Revert … to the definition set when the report was created"].
- **Reset** forgets everything kept for the form and opens the form's default. It does not open "by place".
- **Compatibility:** the kept `groupBy` of 6.1.x is read once as a one-key layout. A kept key that the form no longer
  has is dropped (G14).

## 6. Scope of the data (settles 5)

**Assumed:** the units are this phone's stored records and their rows. The ⓘ keeps saying so. The design needs nothing
else.

**If records from other phones were present later** (a supervisor's team view, say), the model holds and four things
change [R]:

1. **Where it is computed.** A supervisor over 600 teams would hold far more than 2,009 records. The phone would ask
   the server for the result of the same request (unit, keys, filters, measures), computed by the server's row table
   (row-model step 4). The screen stays the same.
2. **One rule set on both sides.** The declarations live on the form, not in the app, so the server applies the same
   additivity. A balance would still add up across warehouses, and never across days.
3. **Counting once.** A record held on this phone and also fetched counts once, by its id.
4. **What the ⓘ and states say.** The ⓘ names the source and its time («حتى آخر مزامنة {time}»). The states column shows
   server states for records of other phones. Their drill-down opens records the person may not edit, within the
   person's access scope.

## 7. Volumes and the test plan (settles 6)

### 7.1 What must stay fast

- **Opening** reads and decodes once, off the screen's isolate, as today. At the record unit it reads at most two more
  fields per record (`over` and a record-level `summaryBy` choice) [R].
- **Every change** of keys, column key, filter, sort or search groups again in memory from the decoded units, with no
  read. A change of shape or of the cell's measure only lays out again: the grouped result is the same.
- **The worst cases to hold [M]:** 2,009 records (the measured maximum) with three keys; 3,000 records (the volume
  test's case); at step 3, 275 records × 201 rows (≈ 55,000 rows, the 99th percentiles) and 1,000 records × 200 rows
  (200,000 rows, the volume test's heaviest case).
- **Budget [R]:** on the lowest-end campaign phone, release build: opening at the 99th percentile within 1 s; any
  change within 100 ms. On the laptop, about a tenth of that. The device check is the owner's, as the volume test already
  says ([summary_volume_test.dart:22-27](https://github.com/DataRun-ye/data-run-mobile/blob/b9a1b292922d4d1b733c3ef1bcf94929f5da738f/test/features/form_summary/summary_volume_test.dart#L22-L27)).
- **How [R]:** each unit's key values are turned into small numbers once at opening, so grouping compares numbers.
  The leaves are grouped in one pass, and each level above them is built from the units once. Only the lines and
  columns in view are built, as `LazyTable` does today. At 200,000 rows that is about 17 MB of numbers (5 keys and 8
  measures a row), which a low-end phone holds.

### 7.2 Test plan, in plain words

1. **The movement ledger.** An invented movement form at two warehouses over six days. Grouped by day with type across:
   each day's opening and closing add up both warehouses; the totals line adds IN and OUT and says «لا يُجمع» under
   opening and closing; there is no «الإجمالي» column for the quantity; with the records count in the cells, the
   «الإجمالي» column shows.
2. **One key stays as it is.** Every existing summary test runs unchanged. A form with `summaryBy` on a repeat number,
   grouped by place, gives today's split columns.
3. **A record-level `summaryBy`.** Grouped by day alone, the quantity splits into one column per type.
4. **Subtotals.** For each measure, at each level, a header line equals that measure computed from the group's units:
   a sum's subtotal equals its children's sum, and a range's or a yes share's equals the combination over its units.
5. **Balances.** Within one day across warehouses: summed. Across days: held back. A record with no day mixed with a
   day: held back. An older version without the declaration: its plain sum, in the no-choice column.
6. **Keeping and reset.** The layout survives closing the summary and restarting the app; 6.1.x's kept `groupBy` opens
   as one key; a key the form lost is dropped; reset opens the form's declared default, and by place when it declares
   none.
7. **Columns.** Not offered for one key; disabled above 12 values, with its reason; the columns are the values held, in
   option order; date ranges are not offered in the cells.
8. **Drill-down.** A cell opens exactly its units; a line's label opens the line's; a totals cell its column's; a
   held-back cell its units; an empty cell nothing; the title names the path.
9. **Search, sort, paging.** A search keeps lines whose label, or a parent's, matches; a sort orders each level; a
   page that starts inside a group repeats its header with «(تابع)».
10. **Volume** (the existing test, extended): 2,009 and 3,000 records with three keys, with the column key on and off:
    every total right, and grouping under the test's generous 1 s limit, its times printed. At step 3, the same at
    275 × 201 and 1,000 × 200 rows.
11. **Screens.** Golden screenshots at 360 dp, in light and dark, at text 1.0, 1.3 and 2.0, right to left plus one
    left-to-right: nested, columns, held-back cells, the sheet with each switch state, the records title.
12. **What a screen reader says.** A line reads its path, then each column's header and value; a held-back cell reads
    «لا يُجمع» and its reason; a chevron reads «طيّ {group}» or «فتح {group}».
13. **The row unit (step 3).** A row number's grand total is the same at both units; «السجلات» counts distinct records;
    records without rows raise their notice; a switch of unit drops row keys and says so.
14. **Device check** (the owner, release build, the lowest-end campaign phone): the budgets of 7.1.

## 8. Visual rule sheet

**Type** (the app's scale; sizes in sp at text 1.0):

| Role | Style | Weight | Colour |
| --- | --- | --- | --- |
| A child line's label, a cell's number | bodyMedium 14/20 | 400 | onSurface |
| A header line's label and subtotals | bodyMedium 14/20 | 600 | onSurface |
| The totals line | bodyMedium 14/20 | 700 | onSurface, on the totals shade |
| Column headers | titleSmall 14/20 | 500 | onSurface |
| The column key's band | labelMedium 12/16 | 500 | onSurfaceVariant |
| «لا يُجمع», «—», a muted «0» | labelMedium 12/16 | 400 | onSurfaceVariant |
| The chip's line, a switch's reason | bodySmall 12/16 | 400 | onSurfaceVariant |

**Surfaces:** child lines on surface; header lines on surfaceContainerHigh at the first level and surfaceContainer at
the second; the totals line on today's totals shade
([form_summary_screen.dart:1714-1720](https://github.com/DataRun-ye/data-run-mobile/blob/b9a1b292922d4d1b733c3ef1bcf94929f5da738f/lib/features/form_summary/presentation/form_summary_screen.dart#L1714-L1720));
the pinned labels on surfaceContainer, as today.

**Contrast as painted [M]** (the scheme `ColorScheme.fromSeed(Colors.blue, contrastLevel: 0.5)`, the values the
scan-flow design computed; blends worked out by a script):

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
  column's width: a target of at least 48 × 72 dp.
- A header line: the chevron (24 dp icon in a 48 dp target) at the start, then the label, then the subtotals in the
  columns.
- A child line's label is indented 16 dp per level. The chevron's room is kept on child lines, so labels align.
- In the columns shape: the column key's band spans the value columns above their headers; «الإجمالي» is set off by a
  1 dp outline at its start.

**Spacing:** a 4 dp base; the chips line 4 dp under the bar; notices 2 dp apart; the table 10 dp under what is above
it, as today.

**Motion:** folding animates the height in 200 ms, as the line above the table does; no line jumps.

**Copy:** «لا يُجمع» is the one word for a held-back total, on every screen and in the export.

**Export («مشاركة»):** the nested shape exports one column per key, as Excel's tabular form [S], and header lines become
subtotal lines labelled «{group} · الإجمالي». The columns shape exports as shown. A held-back cell exports as
«لا يُجمع».

## 9. The two parts

The row part adds a unit value, key sources and a drill target. It adds no other concept. The kept layout carries the
unit from part 1 on, so its stored format does not change [R].

| Piece | Part 1: a record's own fields (the release after the continuous scan flow) | Part 2: rows (with row-model step 3) |
| --- | --- | --- |
| Unit | records only; «يُعدّ» hidden | «يُعدّ» shows when a repeat holds marked fields |
| Keys | place, team, entry day, record fields | plus the unit repeat's and its parent rows' fields; the record's inherited |
| Measures | records, repeat row counts, numbers (a repeat number summed per record), ranges, yes shares | the unit's count, distinct records, the repeat's numbers; record numbers not offered |
| `summaryBy` | record numbers by record choices (new); repeat numbers by their repeat's choice, split columns as today | a row number by a row choice or an inherited one, acting through the keys |
| `summaryBalance`† | over a record field | over a record field or a row field |
| Defaults | `summaryGroup`†, `summaryColumns`† on record fields | `summaryCount`† on the repeat section; `summaryGroup`† on row fields |
| Drill-down | the records table on the units' records | a rows list across records, from step 3's tables |
| Volume test | 2,009 and 3,000 records | 55,000 and 200,000 rows |

**What part 1 touches [M: files read]:**
- `summary_layout.dart`: record-level `summaryBy`, `summaryBalance`, the default view.
- `summary_pass.dart`: the `over` and choice values.
- `form_summary.dart`: `build` over a list of keys, returning groups with their levels; the held-back markers in
  `combineValues`; a sort per level.
- `summary_choices.dart` and `summary_preferences.dart`: the layout replaces `groupBy`.
- `form_summary_screen.dart`: the sheet's rows, the chips, header lines, columns, cell taps.
- `LazyTable`: a tap per cell, and a decoration per line.

None of it touches storage or upload [R].

**What part 2 needs from step 3:** the row reader with inherited dimensions (the study's rule 1), and `record_rows` to
read and page rows across records ([row-model target, step 3](https://github.com/DataRun-ye/data-run-mobile/blob/514062901a9d5fb574f8880058ece363c116f573/docs/features/repeats/research/2026-12-28-row-model-target.md#2-the-path)).

## 10. Open questions

Each answer changes something named. Nothing else needs asking.

- **Q1. A balance over several days: held back, or the period's first opening and last closing?** Recommended: held
  back, as the owner described. The other choice is established practice for stock [S: Analysis Services'
  FirstNonEmpty/LastNonEmpty; SQLBI]. It would let the totals line read opening on day 1, all IN, all OUT, closing on
  the last day. *Changes:* `summaryBalance`† gains one key (`take`), and the totals line shows two more numbers. It is
  not a new concept, so it can also come later.
- **Q2. Should a form's default use the place, the team or the entry day** together with fields (e.g., place, then
  `workday`)? *Changes:* those keys have no element to carry `summaryGroup`†, so it would need a form-level setting. The
  phone stores none today, so this means a server and a phone change. Without it, a form's declared default uses its
  fields only, and «by place» stays the default when nothing is declared.
- **Q3. The property names** `summaryBalance`, `summaryGroup`, `summaryColumns` and `summaryCount`. *Changes:* the
  configuration keys, before anything is built or configured. The design does not depend on the names.

To check in the batched configuration pass, not questions: the movement form's option codes for opening and closing,
and its `workday` field's name.
