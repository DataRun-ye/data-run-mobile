# Summary grouping: design

Status: DRAFT, revised 2026-12-29 after an [independent review](research/2026-12-29-design-review.md), and again the same
day after an [independent check](research/2026-12-29-design-check.md) of that revision. The owner tried the prototype on 2026-12-29: "it looks great", though quick use
cannot confirm a judgement; it is judged in use, across forms, by the owner and the users.
Nothing here is built. The owner decided on 2026-12-29 to design once for a record's own fields and for the rows of a
repeat. Part 1 (a record's own fields) is built in the app release after the continuous scan flow. Part 2 (rows) is
built with row-model step 3, once the phone has row tables.

> **Origin:** written by an agent on 2026-12-29 and revised twice the same day by agents applying the coordinator's
> decisions on [the review's findings](research/2026-12-29-design-review.md#important-findings) and on [a check of the first revision](research/2026-12-29-design-check.md), and the owner's later decisions as the
> coordinator relayed them ([section 13](#13-decisions-and-where-they-came-from)). The code was read at app
> [`b9a1b292`](https://github.com/DataRun-ye/data-run-mobile/commit/b9a1b292922d4d1b733c3ef1bcf94929f5da738f) (develop).
> The summary's code is unchanged from there to this branch. The volumes come from the summary's [volume test](https://github.com/DataRun-ye/data-run-mobile/blob/b9a1b292922d4d1b733c3ef1bcf94929f5da738f/test/features/form_summary/summary_volume_test.dart) and the
> row-model studies on
> [`docs/repeat-model-study`](https://github.com/DataRun-ye/data-run-mobile/blob/514062901a9d5fb574f8880058ece363c116f573/docs/features/repeats/research/2026-12-28-row-model-target.md).
> The server was read, not run, at data-run-api `main`
> [`292f379d`](https://github.com/DataRun-ye/data-run-api/commit/292f379dfb55a0f7deff582be3af9eeb52443920), whose form
> template code is the same as the deployed [v6.5.13](https://github.com/DataRun-ye/data-run-api/releases/tag/v6.5.13). The one production measurement (`summaryBy`'s use, [1.1](#11-what-the-summary-does-today-m)) is the
> coordinator's. No device was used. The words quoted in [1.2](#12-the-need) are the owner's own, from the chat of 2026-12-28, which no
> repository holds; they state the need, not the design.

Labels: **[S]** a source says it, and the [pattern research](research/2026-12-29-grouping-patterns.md) holds the source;
**[M]** measured, read in the code, or rendered in the [prototype](prototype/index.html) at 360 dp (640 and 740 dp in
landscape) in the fonts a phone draws ([section 2.3](#23-measured-fit-m)); **[R]** the designer's reasoning. Names marked † were confirmed
by the owner on 2026-12-29 ([section 11](#11-names-to-confirm)). Copy marked ‡ waits for operations to confirm it.

## 0. Words

The words are defined in the feature's glossary, [CONTEXT.md](CONTEXT.md): grain, record, row and line; key, level,
header line, subtotal and totals line; choice field and option; not added across, held back, «لا يُجمع» and not counted;
fail safe; the cut column and the thumb; view, kept and reset; the grouped table and the cross-tab. Field names here are
the forms' names in English (`workday`, `transaction`). The screens show each form's own labels. The prototype's labels
and values are invented.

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
| The notice for a declaration the summary cannot apply ([3.3](#33-measures-and-numbers-that-are-not-added-across)) | «إعداد الاستمارة ناقص، فلا يُجمع: {numbers}» (the form's setting is incomplete) | new ‡ |
| The totals line | «الإجمالي ({groups})» | existing |
| No record kept by the filters | «لا سجل يطابق التصفية أو البحث.», from today's `summaryRowNoMatch` | new ‡ |
| The fold chevron, read aloud | «طيّ {group}» · «فتح {group}» | new ‡ |
| Part 2 | «يُعدّ» (counted), «من السجل», «من {repeat}», «سجلات بلا صفوف لا تظهر هنا: {count}», «أُزيل من التجميع: {keys}.» | new ‡, step 3 |

The cross-tab's copy is in [section 12](#12-the-cross-tab-designed-deferred).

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
  The horizontal thumb shows only while the table scrolls
  ([lazy_table.dart:566-588](https://github.com/DataRun-ye/data-run-mobile/blob/b9a1b292922d4d1b733c3ef1bcf94929f5da738f/lib/commons/custom_widgets/lazy_table.dart#L566-L588): no `thumbVisibility`).
  At text 1.0 the minimums end exactly at the screen's edge, so nothing at rest says that the line goes on ([4.5](#45-empty-cells-and-large-numbers)).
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
- **`summaryBy` in production: 9 live forms.** Measured by the coordinator on 2026-12-29, read only, on staging's
  fresh copy of production: the latest version of 9 forms carries it, on 10 fields. Each is a number inside the repeat
  `invoice.invoiceDetails`, split by a choice field of the same row: `wh_quantity` by `wh_category` in KyX2QVNHAy5 v7,
  PBPpagrcHRm v8, QBVcGxiko2q v13, TL8aYAW2SkP v11, c8cIacTgINs v2, liQui5RJ2Lh v2, m47cGQCkrKC v14 and z0xxGWenaov v11;
  `wh_quantity` and `consumed_quantity` by `wh_category_hf` in eKCIxhng48k v5. The line "No production form carries it
  yet"
  ([09-production-boundaries:417-426](https://github.com/DataRun-ye/data-run-mobile/blob/b9a1b292922d4d1b733c3ef1bcf94929f5da738f/docs/agent-context/09-production-boundaries-and-work-strategy.md?plain=1#L417-L426)),
  written when the property was added ([ca92808c](https://github.com/DataRun-ye/data-run-mobile/commit/ca92808cd23afb06c339fb66dede6ad095de490c), 2026-12-20), was out of date; this branch corrects it ([d747a053](https://github.com/DataRun-ye/data-run-mobile/commit/d747a053a323763a38191164d1fa8a78707c5b68)). **What those forms show does not change
  in part 1** ([3.3](#33-measures-and-numbers-that-are-not-added-across), [3.4](#34-older-versions)).

### 1.2 The need

In the owner's words (owner, chat, 2026-12-28), the summary "touches first level elements". To summarize what a repeat
holds, the owner would have to "remove the repeats and make each repeat's elements inside the root parent forms, and
each repeat become a single submission", and then "it becomes hard ux for user to submit multiple rows having to select
other sibling elements"; the owner asks for ideas "even across repeats". On grouping: "it groups by single element at a
time"; the owner asks whether it can "group by multiple elements like a pivot" and stay "easy to use for a user".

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
| T1 | Read the ledger: each day's opening, IN, OUT and closing | The form's default, no setup. Each day on one line holding all four. **Landscape is the way to read a whole line:** at 640 and 740 dp all four show at text 1.0 and 1.3 (two and three at 2.0); the app locks no orientation [M: prototype, [section 2.3](#23-measured-fit-m); no `screenOrientation` or `setPreferredOrientations` in the app]. In portrait at 360 dp the day column stays pinned and the line scrolls sideways, which the cut column at the edge and the thumb show ([4.5](#45-empty-cells-and-large-numbers)): at rest, beside the records count, IN shows whole and OUT cut at text 1.0 and 1.3, and IN cut at 2.0 [M]. |
| T2 | The campaign's IN and OUT totals | In the totals line. A count's total across days shows «لا يُجمع», and the notice line says why. |
| T3 | Which teams received how many nets | Grouped by team, sorted by «الكمية: صادر»; then by day as level 2. ≤ 6 taps from the default [M: 6 in the prototype]. |
| T4 | See the records behind one number | 1 tap on the number, a split cell included [M] |
| T5 | A team leader: households and nets per village per day | Two keys, several measures, every subtotal right |
| T6 | After step 3: bales and loose nets received per day | The grain switched to the barcode rows; day from the record, level from the row |
| T7 | Change the view, close the summary, come back; then return to the form's default | The change is kept; one tap («إعادة الضبط») returns to the form's default |
| T8 | A supervisor with 2,009 records groups by two keys | Each change shows within 100 ms on the lowest-end campaign phone [R] |

## 2. Concepts compared

### 2.1 The concepts

The concepts share the model of [section 3](#3-the-model): a grain, keys and measures, and numbers that are not added across declared
fields. They differ in how two keys and a split number sit on 360 dp.

- **A. Nested groups.** The keys stack downwards: each level-1 group is a header line with its subtotals, its level-2
  lines indented under it, a chevron to fold it. The columns stay the measures, as today [S: Excel's compact form;
  Airtable's subgroups; Numbers' summary rows]. The first draft offered three levels.
- **A′. One key, a split, and one more level.** Today's table, grouped by one key. A number declared not added across a
  choice field (`summaryBy`) shows as split columns when that choice field is not a key, now for a record-level number
  too. One optional level 2 («ثم حسب») nests under it, as in A, with subtotals. Two keys at most.
- **B. One key per screen.** A tap on a line opens the next key's summary of that line's records, with a path at the
  top. The records open at the last level [S: Power BI's "show next level"; Hoober, the detail page].
- **C. A pivot.** A′, and the last key may be laid across as columns, the cross-tab, while the cells show one measure
  picked from a chip [S: Gray et al., group-by, cross-tab and subtotals are one aggregation].

A is A′ without the split and with a third level, so A′ replaces it. B gives no overview: nothing is side by side, and
[T1](#14-tasks-and-targets) takes six openings. The comparison that matters is A′ against C.

### 2.2 A′ against C, on the same tasks

Both run on the movement form as the owner decided it ([section 3.3](#33-measures-and-numbers-that-are-not-added-across)): the quantity moved in `الكمية`, split by
`transaction`, and the opening and closing counts in a field of their own, `الجرد`, also split by `transaction` and not
added across `workday`.

| Task | A′ | C |
| --- | --- | --- |
| T1 ledger, 6 days | 6 lines, each holding the records count, IN, OUT, opening and closing, then the states; in landscape all four show at text 1.0 and 1.3, in portrait part of the line is a sideways scroll away ([2.3](#23-measured-fit-m)) | 6 lines × 4 type columns. The cells hold one field: `الكمية` fills IN and OUT and leaves opening and closing «—»; `الجرد` the reverse. The four never share a line [M] |
| T2 IN and OUT totals | the totals line: IN 9,500, OUT 21,550; both count columns «لا يُجمع», with the notice [M] | the same, one field at a time |
| T3 teams | by team, sorted by «الكمية: صادر» (4 taps); by day as level 2 (6) [M]. No filter is needed. The split columns come from every record, as today ([3.3](#33-measures-and-numbers-that-are-not-added-across)), so the prototype's filter to OUT keeps the IN and count columns, their cells «—»; at 360 dp the sorted column is a sideways scroll away from text 1.3 [M] | as A′: 18 teams stay lines |
| T4 a number's records | 1 tap on its cell [M] | 1 tap on its cell |
| T5 villages × days, several measures | nested, every measure | nested: several measures need it |
| T6 (part 2) days × levels | day, then level: 6 header lines with the day's count, ≤ 12 level lines | 6 lines × 2 level columns and «الإجمالي» |
| Tables to learn | one: today's table, with header lines (the grouped table) | two: the grouped table and the cross-tab |
| Build [R] | header lines, indent, fold, «إضافة مستوى», the record-level split, a tap per split cell, the notice line | A′, plus the band header, the measure chip, the 12-value check, the totals column, the cross-tab's cells with one measure, and `summaryColumns` |
| Main risk | in portrait the ledger's line is wider than the screen at every text size; landscape shows it whole at text 1.0 and 1.3 | a second table to learn, which under the decided form never shows the whole ledger on one line |

### 2.3 Measured fit [M]

The [prototype](prototype/index.html) sizes its columns by the app's rule ([section 1.1](#11-what-the-summary-does-today-m)) and the edge rule ([4.5](#45-empty-cells-and-large-numbers)).
Measured in headless Chrome 159, 1 CSS px to 1 dp, light theme, scrolled to the start, in the fonts a phone draws:
Roboto from the Flutter SDK's `material_fonts` ([3.44.8](https://github.com/flutter/flutter/tree/058e0af2c2b57e369d905a03ac9748b0ebf543c6), the files the app's real-font tests load) and Noto Naskh Arabic
from the system's `fonts-noto-core`, because the app names Rubik without bundling it
([test/support/real_fonts.dart:15-19](https://github.com/DataRun-ye/data-run-mobile/blob/b9a1b292922d4d1b733c3ef1bcf94929f5da738f/test/support/real_fonts.dart#L15-L19)).
Chrome's own report (`CSS.getPlatformFontsForNode`) confirmed Roboto for the numbers and Noto Naskh Arabic for the
Arabic. A browser without Roboto installed draws the digits in Noto Naskh Arabic, and its widths differ a little.
"Whole" means wholly on screen beside the pinned label column; "cut" is the column at the edge and the share of it shown.

The default (grouped by day), the four values IN, OUT, opening and closing:

| Text | Label column (with its margin) | Portrait 360 dp | Landscape 640 dp | Landscape 740 dp |
| --- | --- | --- | --- | --- |
| 1.0 | 108 dp | IN whole; OUT cut, half shown | all four whole; the states column cut | all four, and the states: nothing scrolls |
| 1.3 | 108 dp | IN whole; OUT cut, half | all four whole; the states cut at 37 of 143 dp | all four whole; the states cut, half |
| 2.0 | 151 dp | IN cut, half (the records count whole) | IN and OUT whole; opening cut, half | IN, OUT and opening whole; closing cut, half |

Without the edge rule the same layout ends exactly at the edge at text 1.0 (108 + 3 × 84 = 360): the records, IN and
OUT whole and nothing cut, so nothing at rest shows that the line goes on. At 1.3, OUT shows 75 of its 84 dp, and at
2.0, IN shows 85 of 103: both look whole. The rule moves the edge to the middle of a column ([4.5](#45-empty-cells-and-large-numbers)), which at 360 dp
costs OUT at text 1.0 and costs nothing at 1.3 and 2.0 that was whole before. In landscape at 640 dp text 1.3, the
states column shows 37 dp, within the rule's band, so all four values stay whole.

With two keys (day, then the movement type), the indent and the longer labels widen the label column to 154 dp at
text 1.0 and 162 at 1.3 and 2.0; the records and «الكمية» are whole at 1.0 and 1.3 and the records alone at 2.0.

The cross-tab (C), in portrait: opening and IN whole and OUT cut at text 1.0 and 1.3; opening whole and IN cut at 2.0.

The first draft's claims ("≤ 6 fit at text 1.0", "most cases fit without scroll") were false; [the review](research/2026-12-29-design-review.md#important-findings) measured
about three columns at 1.0 and two at 2.0 with a wider label column. The app's own golden screenshots at the build are
the check ([test plan item 16](#82-test-plan-in-plain-words)).

### 2.4 Recommendation: A′ for part 1 [R]

A′ does every part-1 task with one table, today's table with header lines. C's one advantage was the ledger on one
line in a cross-tab. Under the decided form the cells hold one field, so C never shows the four values together. A′'s
line holds all four: in landscape they show together at text 1.0 and 1.3; in portrait at 360 dp part of the line is
a sideways scroll away at every text size, and the cut column and the thumb say so ([2.3](#23-measured-fit-m), [4.5](#45-empty-cells-and-large-numbers)). C adds a second table
and its own controls for no part-1 task.

**The cross-tab stays designed and deferred** ([section 12](#12-the-cross-tab-designed-deferred)). It is built
when a task needs a cross-tab, with totals, of a key that nothing declares (a split covers every declared one).
`summaryColumns` is deferred with it. The prototype keeps it reachable from its panel only, marked «لاحقاً», so that
the try-out compares both.

**No column chooser and no cards in part 1.** The try-out times [T1](#14-tasks-and-targets) in portrait at text 1.0, 1.3 and 2.0 and once in
landscape ([8.2](#82-test-plan-in-plain-words)). If [T1](#14-tasks-and-targets) fails at text 1.3 or above, the response is cards: each line as a card listing its values
under their headers, so a line's four values sit together at any text size [R; S: Hoober's detail page, the nearest
source]. A column chooser [S: NN/g: letting people choose which columns appear] is not the response: the ledger needs
all four values, and choosing them costs taps every time.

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

- **Two keys at most in part 1** [M, [the review](research/2026-12-29-design-review.md#important-findings): [T1-T7](#14-tasks-and-targets) need at most two keys, and at text 2.0 three keys truncate the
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
number is not added across shows «لا يُجمع», and the notice line says why. **Where the declaration sits is common; what
the cell shows is this design's own rule [R].** Kimball, Analysis Services and dbt all declare it on the measure, by
the dimension it must not be summed over [S: Kimball's semi-additive facts; Analysis Services' semiadditive measures;
dbt's `non_additive_dimension`]. None of them blanks a cell where values mix: Analysis Services' semiadditive
functions and dbt's `non_additive_dimension` return a first or last value, and only Analysis Services' `None` performs
no aggregation, on every dimension [S: research [§8](research/2026-12-29-grouping-patterns.md#8-added-during-the-designs-revision-2026-12-29), [§9](research/2026-12-29-grouping-patterns.md#9-added-in-the-second-revision-2026-12-29)]. The first or last value needs an entity this summary cannot
trust ([3.7](#37-considered-and-rejected)), so the cell is held back instead ([section 5, departure 11](#5-common-patterns-and-where-the-design-departs)).

**Two declarations name those fields.** Both sit in the number field's free `properties` map, which the server keeps and
sends unchanged, as `summaryBy` and `aggregation` do today
([09-production-boundaries:417-436](https://github.com/DataRun-ye/data-run-mobile/blob/b9a1b292922d4d1b733c3ef1bcf94929f5da738f/docs/agent-context/09-production-boundaries-and-work-strategy.md?plain=1#L417-L436)).

1. **`summaryBy` (existing): not added across one choice field.** Its meaning is only that. When its choice field is not
   a key, the number shows as split columns, one per option that the form's records hold: all of them, not only those
   the filters keep, as today
   ([form_summary.dart:275-284](https://github.com/DataRun-ye/data-run-mobile/blob/b9a1b292922d4d1b733c3ef1bcf94929f5da738f/lib/features/form_summary/application/form_summary.dart#L275-L284)), so a filter
   never changes the columns. No cell mixes options. When the choice field is a key, the number has one column and the
   lines above that key's level hold it back.
   - **A repeat number split by a choice of its own row stays exactly as today:** the same columns, the same totals,
     the same records-table cell, and today's per-version read for older records ([3.4](#34-older-versions)). It is the only shape the 9
     live forms use ([1.1](#11-what-the-summary-does-today-m)). The choice field is found as today: a select-one with the same parent section
     ([form_data_util.dart:68-83](https://github.com/DataRun-ye/data-run-mobile/blob/b9a1b292922d4d1b733c3ef1bcf94929f5da738f/lib/core/data_instance/form_data_util.dart#L68-L83)).
   - *Part 1 extends it* to a record-level number whose choice field lies outside every repeat, in the number's
     section or a section that encloses it, found by name from the number's own section outward, the nearest first.
     A repeat number split by a choice field of its record belongs to part 2, through inherited keys; part 1 holds
     it back (the fail safe, below).
2. **`summaryNotAddedAcross`† (new, generic): not added across named fields.** On a number: a list of field names (a
   choice field, a date or a date-time) across which the number is never added. It only holds back: it makes no split
   columns. It generalizes the part of `summaryBy` that stops a sum, to any field. Each name is looked up from the
   number's own section outward through the sections that enclose it, and the nearest field of that name is the one
   meant, as a name resolves in nested scopes [R]. In part 1 only fields outside every repeat can be named, for a
   record-level number and for a repeat number alike: at the record grain a record has one value of such a field. A
   field of a repeat number's own row cannot be named there, because one record's rows can mix its values; that is
   `summaryBy`'s split, and part 2 adds row fields at the row grain.

A split that adds up, such as nets by bale and loose net, needs no declaration: grouping by the choice field gives each
option's sum and their total. Only a number whose sum across a field means nothing declares that field. IN plus OUT is no
total of anything, so the quantity declares `summaryBy: transaction`; a quantity per net type adds up and declares
nothing [R].

**Values compared:** a choice field by its option code; a date or a date-time by its day, as grouping does
([form_summary.dart:441-446](https://github.com/DataRun-ye/data-run-mobile/blob/b9a1b292922d4d1b733c3ef1bcf94929f5da738f/lib/features/form_summary/application/form_summary.dart#L441-L446));
an empty value counts as one more value. Only form fields can be named: the entry day cannot, because a count typed a
day late would fall on the wrong day; a form that records counts carries its own day field [R].

**A declaration the summary cannot apply fails safe [R].** If the latest version lacks a field a declaration names,
holds it as a type the declaration cannot use, or holds it where the declaration cannot reach it (a record-level
number's `summaryBy` choice inside a repeat; in part 1, a repeat number's `summaryBy` choice in its record, and a field
inside a repeat named by `summaryNotAddedAcross`†), the number is held back in every cell, subtotal and total, and one
notice says «إعداد الاستمارة ناقص، فلا يُجمع: {numbers}» ‡, with no property name on screen. It is never ignored: an
ignored declaration adds what must not be added, with no signal. Today a `summaryBy` the app cannot resolve is ignored;
the 10 live ones each name a choice of the number's own row ([1.1](#11-what-the-summary-does-today-m)), so the change touches none of them.

**The movement form, as the owner decided it (option A):** a form that records counts keeps them in a field of their
own, declared not added across its day field. The quantity moved keeps `summaryBy`:

```json
{ "itns_wh_quantity": { "summaryBy": "transaction" },
  "stock_count":      { "summaryBy": "transaction", "summaryNotAddedAcross": ["workday"] } }
```

The field names are placeholders: the real ones come from the form in the batched configuration pass. The form today
keeps its counts in the quantity field [R: the first draft's reading of the form, not measured here]. Moving them is a
form change in that pass; records typed before it keep their counts in the quantity field, where they show as
«الكمية: رصيد افتتاحي» columns whose totals add across days. The pass counts how many there are, and the count ends in
a decision for the owner: re-type them (move each count into the count field), accept them as they show, or hide them
from the summary (how is settled with that choice).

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

- The setting names a field the form lacks, or one later renamed: the number is held back everywhere, with the
  incomplete-setting notice (the fail safe, above). The numbers are never wrong; the configuration is fixed.
- A count field without `summaryBy`: every day line adds opening and closing together, a number with no signal. No
  rule in the summary can see it; only the configuration pass catches it ([3.8](#38-what-the-configuration-pass-checks)).
- A count typed into the quantity field (a form rule that allows it, or records older than the change): it shows as a
  «الكمية: رصيد افتتاحي» column whose total adds across days.
- Renamed option codes do not touch the setting, which names fields. The split shows the options the records hold.

**How it is removed:** the property is dropped from the form's next version. The summary reads it from the latest
version ([3.4](#34-older-versions)), so every record follows at once. The data never changes.

### 3.4 Older versions

- The declarations part 1 adds, a record-level `summaryBy` and `summaryNotAddedAcross`†, are read from the form's
  latest version, as the columns already are
  ([summary_layout.dart:106-146](https://github.com/DataRun-ye/data-run-mobile/blob/b9a1b292922d4d1b733c3ef1bcf94929f5da738f/lib/features/form_summary/application/summary_layout.dart#L106-L146)).
- They apply to every record whose own version holds the number and the named fields at the same paths, with the same
  types, whether or not that version carried the property. A form that publishes the setting on a new version
  therefore covers its earlier records too.
- A record whose version lacks a named field, or holds it as another type, is **not counted** for that number: its
  number is added to no cell. It still counts as a record and opens in the drill-down, and the existing older-versions
  notice, «… على نسخة أقدم من الاستمارة: بعض أعمدتها فارغة», counts it
  ([summary_pass.dart:138-149](https://github.com/DataRun-ye/data-run-mobile/blob/b9a1b292922d4d1b733c3ef1bcf94929f5da738f/lib/features/form_summary/application/summary_pass.dart#L138-L149),
  [intl_ar.arb:526](https://github.com/DataRun-ye/data-run-mobile/blob/b9a1b292922d4d1b733c3ef1bcf94929f5da738f/lib/l10n/intl_ar.arb#L526)). A value read as another type is never
  compared; the number itself does not fail safe ([3.3](#33-measures-and-numbers-that-are-not-added-across)), only that record is not counted.
- **A repeat number split by a choice of its own row keeps today's read:** each record's split comes from its own
  version ([summary_pass.dart:264-271](https://github.com/DataRun-ye/data-run-mobile/blob/b9a1b292922d4d1b733c3ef1bcf94929f5da738f/lib/features/form_summary/application/summary_pass.dart#L264-L271)), and a
  record on a version without it adds its plain sum to the no-option column
  ([form_summary.dart:504-531](https://github.com/DataRun-ye/data-run-mobile/blob/b9a1b292922d4d1b733c3ef1bcf94929f5da738f/lib/features/form_summary/application/form_summary.dart#L504-L531)). The 9 live
  forms show what they show today ([1.1](#11-what-the-summary-does-today-m)).
- The records table keeps reading each record's own version, unchanged ([section 10](#10-the-two-parts)).

### 3.5 How a held-back cell shows

- The cell says «لا يُجمع», muted. It still opens its records: only its sum is held back.
- **One notice line, whatever the keys, whenever any cell is held back**, like today's older-versions notice: «لا يُجمع
  عبر «{field}»: {numbers}», one clause per field, joined by «؛». A number held back by the fail safe ([3.3](#33-measures-and-numbers-that-are-not-added-across)) has its own
  notice, «إعداد الاستمارة ناقص، فلا يُجمع: {numbers}» ‡. The notice lines show even when the held-back cells are
  scrolled off the screen [M: in the prototype's default, the count columns sit off-screen at every text size while the
  notice shows].
- A long-press on a held-back cell gives the same reason for that cell, as an extra; the screen reader reads «لا يُجمع»
  and the reason.

### 3.6 Known limit: a missing report lowers a total, a doubled one raises it

A count not yet typed makes its day's total lower, with no signal: with one warehouse's day-5 closing missing, day 5's
closing shows the other warehouse's count alone [M: the prototype's "known limit" switch]. The mirror case raises it:
a count typed twice for one place and day, for example a correction entered as a new record, doubles that day's count,
with no signal [R]. In both, the drill-down shows which records are there, each with its place. The summary knows no
expected reports and no correction of one record by another. Stock semantics, with balances derived
from movements, belong to the core's movement model ([DataRun-ye/datarun-work#23](https://github.com/DataRun-ye/datarun-work/issues/23)) and are out of scope here.

### 3.7 Considered and rejected

- **A level number on each field for the form's default** (`summaryGroup`: 1 or 2, the first revision's). It forces
  invented rules: two fields at one level (the first in form order wins), level 2 alone (the place goes first), and
  the team and the entry day can never be the default. Every common tool stores a grouping as an ordered list of keys
  instead [S: Numbers' Rows section, Airtable's levels, Sheets' Rows, a `ROLLUP`'s list; research [§1](research/2026-12-29-grouping-patterns.md#1-spreadsheets-on-phones), [§2](research/2026-12-29-grouping-patterns.md#2-database-apps), [§4](research/2026-12-29-grouping-patterns.md#4-data-practice-one-aggregation-and-totals-that-mean-something), [§8](research/2026-12-29-grouping-patterns.md#8-added-during-the-designs-revision-2026-12-29)].
  [Section 6](#6-defaults-keeping-and-reset) does.
- **The default on a section's `properties`**, which the server sends and the phone stores today: free on both sides,
  but a form's setting on a section is a misleading owner, and a form has several top-level sections [R].
- **The default grain as a flag on a repeat section** (`summaryGrain: true`, the first revision's): two repeats could
  declare it, which needs one more invented rule; the form version holds it as one value ([section 6](#6-defaults-keeping-and-reset)) [R].
- **Renaming `summaryBy` to `summarySplitBy`:** the latest versions of 9 live forms carry it ([1.1](#11-what-the-summary-does-today-m)).
- **(B) A per-option declaration** (`summaryBalance`, naming the day field and the options that are counts, holding
  totals back only). It ties a platform rule to option codes, so a renamed code silently turns a count into a flow,
  and stock rules belong to the core's movement model. The owner chose (A) on 2026-12-29.
- **Per-place entities, missing-place detection, and the first or last count of a period per place** (Analysis
  Services' FirstNonEmpty and LastNonEmpty; dbt's `window_choice` with `window_groupings` [S]). They are stock-ledger
  rules that are easy to get wrong in a summary. In the ITN campaign a shared warehouse holds one pile per supervisor
  (an assignment each), so the place is the wrong entity (the coordinator, 2026-12-29).

### 3.8 What the configuration pass checks

The batched configuration pass checks these before any form carries the new settings. It no longer needs to look for
forms that use `summaryBy`: the coordinator measured them ([1.1](#11-what-the-summary-does-today-m)).

1. **Record-level numbers with `summaryBy`,** and the choice fields they name: in the number's section or one that
   encloses it, outside every repeat.
2. **Repeat numbers whose `summaryBy` names a choice of their record** (an enclosing choice): part 2's shape, held back
   in part 1 by the fail safe.
3. **Every field a declaration names** exists in the latest version, with a type the declaration can use, and a name
   found in more than one section resolves to the field meant (the nearest, [3.3](#33-measures-and-numbers-that-are-not-added-across)).
4. **A count field carries `summaryBy` as well as `summaryNotAddedAcross`†.** Without `summaryBy`, every day line adds
   opening and closing together, with no signal ([3.3](#33-measures-and-numbers-that-are-not-added-across)).
5. **The count field is declared not added across its day field,** and the quantity moved is not.
6. **The form's `summaryGroupBy`†** names at most two keys that exist; a name that matches two keys names none ([6](#6-defaults-keeping-and-reset)).
7. **Old records that keep counts in the quantity field:** counted, then the owner decides: re-type them, accept them,
   or hide them ([3.3](#33-measures-and-numbers-that-are-not-added-across)).

## 4. The screen: flows and states

### 4.1 The flow

```text
Home card ──▶ Summary (the form's default)
               ├─ tap a cell or a line's label ──▶ its records (the records table; part 2: a rows list)
               ├─ tap a column header ──▶ level-1 groups sorted by it
               ├─ «العرض والتصفية» ──▶ sheet: level 1, «إضافة مستوى» / «ثم حسب»; states, values
               │                         (part 2: «يُعدّ»); each change applies behind the sheet
               ├─ chevron on a header line ──▶ fold or unfold that group
               └─ «إعادة الضبط» ──▶ the form's default; nothing kept, no filter
```

### 4.2 States

| # | State | What the user sees | What the user can do |
| --- | --- | --- | --- |
| G0 | Loading | the indeterminate progress indicator, as today | back |
| G1 | One key | today's table, with split columns for a declared number; when wider than the screen, the edge cuts a column and the thumb shows ([4.5](#45-empty-cells-and-large-numbers)) | as today; tap a split cell; scroll sideways |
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
| G12 | Unreadable or older records | today's notices, unchanged; records not counted by [3.4](#34-older-versions) are counted in the older-versions notice | — |
| G13 | Part 2: row grain | the grain's count first; keys «من السجل» and «من {repeat}»; a notice when records have no rows | as G1-G6 |
| G14 | Part 2: rows list | the tapped rows, newest record first; each row's headline and its record's place and day | open a row's record |
| G15 | Part 2: grain switched | the snackbar «أُزيل من التجميع: {keys}.» when keys were dropped | — |
| G16 | A declaration the summary cannot apply | that number «لا يُجمع» in every cell; the notice «إعداد الاستمارة ناقص، فلا يُجمع: {numbers}» ([3.3](#33-measures-and-numbers-that-are-not-added-across)) | nothing: the configuration is fixed |
| G17 | Landscape | the same table, wider: at 640 and 740 dp the ledger's four values on screen at text 1.0 and 1.3 ([2.3](#23-measured-fit-m)) | as G1 |

### 4.3 Drill-down

- **One rule:** a tap opens the records behind what was tapped [S: Excel's and Google Sheets' double-click on a value
  opens its source data; today's line tap]. A split cell opens its option's records, so [T4](#14-tasks-and-targets) is one tap; any other cell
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
  its widest number, as today.

**Wider than the screen.** The table scrolls sideways under the pinned label column, and the overflow must be
apparent: "it must be apparent that there is more data beyond the horizontal fold", and a cut-off column is a better
cue than dots [S: NN/g, research [§5](research/2026-12-29-grouping-patterns.md#5-tables-on-small-screens)]. Today it is not [M]: at text 1.0 on 360 dp the minimums end exactly at the edge
([2.3](#23-measured-fit-m)), so no column is cut, and the thumb shows only while the table scrolls ([1.1](#11-what-the-summary-does-today-m)). Two cues, the common ones:

1. **The thumb stays visible whenever the table overflows:** `thumbVisibility: true` on LazyTable's horizontal
   `Scrollbar`
   ([lazy_table.dart:581-587](https://github.com/DataRun-ye/data-run-mobile/blob/b9a1b292922d4d1b733c3ef1bcf94929f5da738f/lib/commons/custom_widgets/lazy_table.dart#L581-L587)). Flutter paints no thumb
   when nothing scrolls, so a table that fits shows none [M: Flutter 3.44.8, [`widgets/scrollbar.dart`](https://github.com/flutter/flutter/blob/058e0af2c2b57e369d905a03ac9748b0ebf543c6/packages/flutter/lib/src/widgets/scrollbar.dart#L1947), "Hide the bar
   when the Scrollable widget has no space to scroll"]. LazyTable is shared, so the records table and the repeat
   table get it too: every wide table then follows the same pattern [R]. Its colour: Android's default resting thumb
   is 4 dp of `highlightColor` made opaque, #BCBCBC on the light theme [M: Flutter 3.44.8, [`material/scrollbar.dart`](https://github.com/flutter/flutter/blob/058e0af2c2b57e369d905a03ac9748b0ebf543c6/packages/flutter/lib/src/material/scrollbar.dart#L241-L247)
   and [`theme_data.dart`](https://github.com/flutter/flutter/blob/058e0af2c2b57e369d905a03ac9748b0ebf543c6/packages/flutter/lib/src/material/theme_data.dart#L501)], 1.8:1 on the surface, under the 3:1 that WCAG asks of what identifies a component and its
   state [S: research [§9](research/2026-12-29-grouping-patterns.md#9-added-in-the-second-revision-2026-12-29)]. The design sets it to `outline`: 7.4:1 light, 8.7:1 dark ([section 9](#9-visual-rule-sheet)) [R].
2. **At the scroll's start, the screen's edge cuts a column, never a boundary:** at least 48 dp and at most half of
   that column shows, or just 48 dp where half is less [R]. 48 dp is the far edge's 32 dp fade (3) and 16 dp clear of
   it: a column shown under the fade alone reads as a shade, not as another column [M: the build's renders]. When the minimums leave more than half of it on screen, the columns before it widen together,
   sharing the difference, until it shows half. When they leave less than 48 dp, or nothing, the edge moves into the
   column before, which then shows its most. With no column before it to widen, the widths stay (English, text 2.0,
   320 dp then shows 37 dp [M]). Half, because numbers
   are centred: a column cut near its end shows a number almost whole, and in Arabic the hidden side is a number's
   start, so 13700 can read 3700; a cut at the middle slices it visibly [M: the prototype, first tried at two thirds,
   showed numbers that looked whole].
3. **The edges say what lies beyond them, and a scroll rests on a column's edge** (2026-12-29, from the build) [M]:
   - the far edge fades over 32 dp while columns lie beyond it, as Android's `View` fading edges do;
   - scrolled from its start, the pinned columns' edge is a 1 dp line in `outlineVariant` with a 6 dp shadow beside
     it, as spreadsheets mark frozen columns; the line keeps it visible in the dark theme, where the shadow alone
     measured 1.03:1. With nothing pinned, the start edge casts the same shadow, without the line, while columns lie
     before it. The start edge never fades: a column rests with its edge there, and in Arabic its words and numbers
     start at that edge (a fade there read «Quantity» as «Quanti») [M]; the shadow lies over the column's padding;
   - where a sideways scroll comes to rest, a column's edge meets the pinned edge, as spreadsheets scroll by whole
     columns: a drag, a jump or new widths settle on the nearest edge, a fling exactly on the edge nearest its stop
     in its direction, at any pixel ratio, a mouse wheel's notch on the next edge; the scroll settles again whenever
     the column edges move; the end of the scroll is an edge too, with blank room after the last column. Without it
     a column rested half under the pinned one, and «لا يُجمع» read «يُجمع» [M: the build's renders].
   The records and repeat tables share all three, through `LazyTable`. A limit [M]: past the scroll's start, about
   32 dp of a column can rest wholly under the far fade; rule 2 holds only at the scroll's start.

What it costs [M, [2.3](#23-measured-fit-m)]: in portrait, OUT at text 1.0 goes from whole to half, and nothing that was whole goes at 1.3
or 2.0. In landscape it costs none of the ledger's four values at text 1.0 and 1.3; at 2.0 on 640 dp it costs the
opening count, which showed 159 of its 160 dp. The rule runs in the
summary's width rule, after the label column is fitted or dragged
([form_summary_screen.dart:1038-1155](https://github.com/DataRun-ye/data-run-mobile/blob/b9a1b292922d4d1b733c3ef1bcf94929f5da738f/lib/features/form_summary/presentation/form_summary_screen.dart#L1038-L1155)).

**Landscape** is the way to read a whole line ([T1](#14-tasks-and-targets)): the app locks no orientation, and the same rule gives the table
the wider screen.

### 4.6 Text 2.0, right to left, copy

- **Text 2.0:** headers take two lines, then cut, with the whole text on long-press, as today. The label column stays
  within 45 % of the width; a label takes two lines, then cuts. The indent stays 16 dp and does not scale. The chips
  line scrolls; «إعادة الضبط» stays whole. The notice line wraps.
- **Right to left:** the label column is at the right; the indent grows from the right. A folded group's chevron points
  left, toward the reading direction's end; unfolded, it points down [S: Material, directional icons mirror in RTL; R:
  the directions are the disclosure triangle's usual ones, which the research does not state]. Numbers are left-to-right
  runs in Latin digits.
- **One left-to-right check:** the same screens in English mirror whole.
- **The "+" button** keeps today's room: the table scrolls its last line above it.
- **Copy:** what happened, then what to do. No "!", no internal names, no property names on screen. «لا يُجمع عبر
  «{field}»: {numbers}» needs no agreement with a field's gender: the cell's word leads.

## 5. Common patterns, and where the design departs

The owner asked that the effort saved by dropping stock rules go into making the grouping's design and UX common (the
coordinator, 2026-12-29). Every control below follows what people already know from spreadsheets on phones, Airtable
and Notion group-by, Material's lists and data tables, and today's summary. The sources are in the
[research](research/2026-12-29-grouping-patterns.md), [sections 1-8](research/2026-12-29-grouping-patterns.md#1-spreadsheets-on-phones).

| Our control | The common pattern it follows | Source |
| --- | --- | --- |
| Level 1: a radio list in the sheet | today's summary; a modal bottom sheet presents a set of choices | today ([:1587-1611](https://github.com/DataRun-ye/data-run-mobile/blob/b9a1b292922d4d1b733c3ef1bcf94929f5da738f/lib/features/form_summary/presentation/form_summary_screen.dart#L1587-L1611)); Material bottom sheets ([§8](research/2026-12-29-grouping-patterns.md#8-added-during-the-designs-revision-2026-12-29)) |
| «إضافة مستوى», then the key list | Airtable's "Add subgroup"; Google Sheets' Add next to Rows; the sheet's «إضافة تصفية» | [§8](research/2026-12-29-grouping-patterns.md#8-added-during-the-designs-revision-2026-12-29); today |
| ✕ beside level 2 | Airtable's trash icon per level; Sheets' Remove; Material's input chip removed by its trailing icon | [§8](research/2026-12-29-grouping-patterns.md#8-added-during-the-designs-revision-2026-12-29) |
| At most two levels | Notion's one sub-group layer (Airtable allows three) | [§2](research/2026-12-29-grouping-patterns.md#2-database-apps), [§8](research/2026-12-29-grouping-patterns.md#8-added-during-the-designs-revision-2026-12-29) |
| A header line with subtotals, above its lines | Excel's compact form, subtotals at the top; Airtable's summary bar at the top of every group; Numbers' summary row above each group | [§1](research/2026-12-29-grouping-patterns.md#1-spreadsheets-on-phones), [§8](research/2026-12-29-grouping-patterns.md#8-added-during-the-designs-revision-2026-12-29) |
| The header line stays when folded | Numbers: "The summary row remains visible even when the group is collapsed" | [§8](research/2026-12-29-grouping-patterns.md#8-added-during-the-designs-revision-2026-12-29) |
| The fold chevron at the line's start | Numbers' disclosure triangle "on the left end of the group's summary row"; Notion's toggle "to the left"; Excel's button next to the item | [§8](research/2026-12-29-grouping-patterns.md#8-added-during-the-designs-revision-2026-12-29) |
| Indent per level | Excel's compact form | [§1](research/2026-12-29-grouping-patterns.md#1-spreadsheets-on-phones) |
| Sort by a header's tap, an arrow on the sorted column | Material data tables; today's summary | [§8](research/2026-12-29-grouping-patterns.md#8-added-during-the-designs-revision-2026-12-29); today |
| Level-1 groups per page: 25, 50, 100 | Material data tables' rows-per-page menu; today's pager | [§8](research/2026-12-29-grouping-patterns.md#8-added-during-the-designs-revision-2026-12-29); today |
| A tap on a value opens its records | Excel's and Sheets' double-click on a value; today's line tap | [§8](research/2026-12-29-grouping-patterns.md#8-added-during-the-designs-revision-2026-12-29); today |
| Chips for filters, then the view, then reset | Baymard's applied filters with "Clear all"; Material input chips; today's order | [§6](research/2026-12-29-grouping-patterns.md#6-filters), [§8](research/2026-12-29-grouping-patterns.md#8-added-during-the-designs-revision-2026-12-29); today |
| Reset to the form's default | Power BI's revert to the author's definition | [§3](research/2026-12-29-grouping-patterns.md#3-analytics-apps-on-phones-power-bi) |
| Empty groups hidden | Notion's "Hide empty groups"; Airtable's choice to hide them | [§2](research/2026-12-29-grouping-patterns.md#2-database-apps), [§8](research/2026-12-29-grouping-patterns.md#8-added-during-the-designs-revision-2026-12-29) |
| Loading | Material's indeterminate progress indicator; today | [§8](research/2026-12-29-grouping-patterns.md#8-added-during-the-designs-revision-2026-12-29); today |
| Nothing kept by the filters | Material's empty state for "a search that returns no results"; today's `summaryRowNoMatch` wording | [§8](research/2026-12-29-grouping-patterns.md#8-added-during-the-designs-revision-2026-12-29); today |
| The whole text, or a reason, on long-press | Material tooltips: "tap and hold the element on mobile"; Power BI's long tap on a value | [§3](research/2026-12-29-grouping-patterns.md#3-analytics-apps-on-phones-power-bi), [§8](research/2026-12-29-grouping-patterns.md#8-added-during-the-designs-revision-2026-12-29) |
| Pinned label column and headers, sideways scroll, the overflow always apparent: a cut column at the edge and the thumb shown | NN/g mobile tables; a scrollbar's thumb shown at rest (Flutter's `thumbVisibility` [M]); WCAG's 3:1 for it | [§5](research/2026-12-29-grouping-patterns.md#5-tables-on-small-screens), [§9](research/2026-12-29-grouping-patterns.md#9-added-in-the-second-revision-2026-12-29) |
| The form's default as an ordered list of keys | Numbers' Rows section, Airtable's levels, Sheets' Rows; a `ROLLUP`'s list | [§1](research/2026-12-29-grouping-patterns.md#1-spreadsheets-on-phones), [§2](research/2026-12-29-grouping-patterns.md#2-database-apps), [§4](research/2026-12-29-grouping-patterns.md#4-data-practice-one-aggregation-and-totals-that-mean-something), [§8](research/2026-12-29-grouping-patterns.md#8-added-during-the-designs-revision-2026-12-29) |
| A number declares the field it is not added across | Kimball's semi-additive facts; Analysis Services' semiadditive measures; dbt's `non_additive_dimension`: all declare it on the measure, naming the dimension | [§4](research/2026-12-29-grouping-patterns.md#4-data-practice-one-aggregation-and-totals-that-mean-something), [§8](research/2026-12-29-grouping-patterns.md#8-added-during-the-designs-revision-2026-12-29) |
| What a cell shows when values mix: «لا يُجمع» | no common pattern: this design's own rule [R]. Analysis Services' semiadditive functions and dbt's `non_additive_dimension` return a first or last value and blank no cell; only Analysis Services' `None` leaves a cell empty, where the fact table holds no value for it, and it does so on every dimension (departure 11) | [§8](research/2026-12-29-grouping-patterns.md#8-added-during-the-designs-revision-2026-12-29), [§9](research/2026-12-29-grouping-patterns.md#9-added-in-the-second-revision-2026-12-29) |

**Departures, each with its reason:**

1. **The chevron sits at the line's start, not its end.** Material's expanding list puts its arrow on the trailing edge
   (Flutter's `ExpansionTile`). In a table the line's end is off-screen past a sideways scroll; the start sits in the
   pinned label column. Numbers, Notion and Excel put it there too [S].
2. **The chevron points toward the reading end when folded and down when open,** as a disclosure triangle usually does
   [R: the research names Numbers' triangle, not its directions], not down and up as Material 1's expansion panel [S].
   A header line is a group in a table, not a panel.
3. **The totals line is pinned at the top,** where spreadsheets put grand totals at the bottom. Today's summary pins it
   there; on a phone the bottom is pages away [M: today's app].
4. **Sorting orders level 1 only.** Excel sorts "all the cells at the same level" of the field sorted [S]. Airtable
   keeps the groups in their own order and sorts the records inside them [S: research [§9](research/2026-12-29-grouping-patterns.md#9-added-in-the-second-revision-2026-12-29), its groups' own sort order;
   the inference is marked there]. Part 1 does the reverse of Airtable: a header's tap orders the level-1 groups, the
   things compared, and offers no sort inside a group, so a team's days stay in day order. A sort for level 2 is added
   if a task needs it [R].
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
11. **The hold-back is cell by cell,** so one column can mix sums and «لا يُجمع»: each day's line adds its count across
    the warehouses, and the totals line, which spans days, holds it back. Analysis Services' `None` aggregates on no
    dimension, so every cell the fact table holds no value for is empty, and its semiadditive functions and dbt's
    `non_additive_dimension` return the first or last value along the dimension [S: research [§8](research/2026-12-29-grouping-patterns.md#8-added-during-the-designs-revision-2026-12-29), [§9](research/2026-12-29-grouping-patterns.md#9-added-in-the-second-revision-2026-12-29)]. Blanking every
    cell would lose the day lines' sums, which add up; a first or last value needs an entity the summary cannot trust
    ([3.7](#37-considered-and-rejected)). The cell names what happened, and the notice line says why [R].
12. **The default grouping is the form's.** Airtable and Notion keep a grouping in a view that people make and save
    (their word); Power BI keeps it in the report its author made, which the person explores and reverts to
    [S: research [§2](research/2026-12-29-grouping-patterns.md#2-database-apps), [§3](research/2026-12-29-grouping-patterns.md#3-analytics-apps-on-phones-power-bi), [§8](research/2026-12-29-grouping-patterns.md#8-added-during-the-designs-revision-2026-12-29)]. Here the form version carries it as an ordered list (`summaryGroupBy`†, [section 6](#6-defaults-keeping-and-reset)), and
    the person's changes are kept on this phone part by part, an unchanged part following the form's current default.
    The configurer is the only author and the form version is what every phone receives, so the form plays Power BI's
    author; the phone saves nothing for others [R].
13. **Split columns come from a number's setting,** not from a choice made in the view. In a spreadsheet's pivot the
    person puts a field in Columns [S: research [§1](research/2026-12-29-grouping-patterns.md#1-spreadsheets-on-phones), [§8](research/2026-12-29-grouping-patterns.md#8-added-during-the-designs-revision-2026-12-29)]; here `summaryBy` splits the number wherever its choice field is
    not a key, because the split is what keeps IN from being added to OUT, not a way to lay the table out: no person
    ever sees the mixed sum. Laying a key across by choice is the cross-tab, deferred ([section 12](#12-the-cross-tab-designed-deferred)) [R].

**Heuristics pass at 360 dp** [M: every prototype state rendered in light and dark at text 1.0, 1.3 and 2.0, right to
left, at 360 × 780 with a phone's touch, and the default states at 640 and 740 dp in landscape; the guided tour run
through by taps on the phone's bar, with no script error]. Found and fixed in the prototype:

- **The second revision's pass:**
  - At text 1.0 the table ended exactly at the edge and showed no sign that it scrolls sideways; the edge rule and the
    thumb now show it in every state that overflows ([4.5](#45-empty-cells-and-large-numbers)).
  - On a phone, the page did not scroll over the table: the table's `overscroll-behavior: contain` kept every vertical
    swipe, so the simulator's panel under it could not be reached (the prototype only; a swipe now passes to the page
    at the table's end).
  - On a phone, the tour's controls sat under the phone frame; a slim fixed bar now holds the step's text (a tap shows
    all of it), back, next and the text size.
  - A phone turned on its side took the desktop layout; below 520 px of height it now takes the phone's.
  - Each tour step kept the previous step's sideways scroll; each state now opens at the scroll's start.
- **The first revision's pass:**
  - The prototype's own "after step 3" and «لاحقاً» tags covered «إعادة الضبط» and a header: they now sit in their own
    strip above the chips.
  - With filters that keep nothing, the prototype said «لا توجد سجلات», a cause it cannot know; it now says
    «لا سجل يطابق التصفية أو البحث.», today's wording, beside «إعادة الضبط».
  - The held-back notice took three lines at text 2.0, one clause per number; grouped by field it takes one line at
    1.0 and 1.3, and at most two at 2.0.
  - Level 2 was a «ثم حسب: لا شيء» row with «لا شيء» in its list; it is now the add row «إضافة مستوى», like
    «إضافة تصفية», and a ✕ beside the set level.
  - Line labels drew bold (the browser's default for header cells); child labels are now regular, as the app draws
    them.
  - The loading state was missing; it is added. The "+" button no longer covers the last line once scrolled to the end.

Checked and kept: the filters come first and «إعادة الضبط» stays whole at every text size; the badge on «العرض
والتصفية» counts the filters; the subtitle names the place and the filters; the chevrons mirror; dark theme contrast
holds ([section 9](#9-visual-rule-sheet)). Known and accepted: at text 2.0 the view chip's ✕ needs a sideways scroll of the chips line, as
today's grouping chip does, and the chip itself opens the sheet.

**Try-out observations** (not changed; the owner's try-out decides):

- **The ledger's column order.** The default shows the records, IN, OUT, opening, closing, in the fields' form order;
  a ledger reads opening, IN, OUT, closing. Left as it is.
- **A cut number read as a value: settled in the build (2026-12-29).** The build's renders showed that at text 2.0
  the cut falls between glyphs, so 21960 reads «960» [M]. The edge rule alone does not prevent it. `LazyTable` fades
  the edge where more columns lie, marks the pinned edge, and rests a scroll on a column's edge ([4.5, rule 3](#45-empty-cells-and-large-numbers)).
- **[T3](#14-tasks-and-targets) under a filter.** Because the split columns come from every record, a filter to OUT keeps the IN and count
  columns, their cells «—», before the sorted column ([2.2](#22-a-against-c-on-the-same-tasks)).

## 6. Defaults, keeping and reset

- **The form sets the default** with `summaryGroupBy`† on the form version: an ordered list of at most two keys,
  level 1 first, as every common tool stores a grouping [S: Numbers' Rows section, Airtable's levels, Sheets' Rows, a
  `ROLLUP`'s list; research [§1](research/2026-12-29-grouping-patterns.md#1-spreadsheets-on-phones), [§2](research/2026-12-29-grouping-patterns.md#2-database-apps), [§4](research/2026-12-29-grouping-patterns.md#4-data-practice-one-aggregation-and-totals-that-mean-something), [§8](research/2026-12-29-grouping-patterns.md#8-added-during-the-designs-revision-2026-12-29)].
  - A field key is named by its field name. The built-in keys are named by the ids the summary already gives them:
    `orgUnit` (the place), `team` and `entryDay`
    ([form_summary.dart:39-46](https://github.com/DataRun-ye/data-run-mobile/blob/b9a1b292922d4d1b733c3ef1bcf94929f5da738f/lib/features/form_summary/application/form_summary.dart#L39-L46)).
    The movement form: `"summaryGroupBy": ["workday"]`; a team leader's form might declare `["orgUnit", "entryDay"]`.
  - A named field must be a field key (marked `showInSummary`, outside every repeat, a type that groups), as keys are
    today
    ([summary_layout.dart:116-118](https://github.com/DataRun-ye/data-run-mobile/blob/b9a1b292922d4d1b733c3ef1bcf94929f5da738f/lib/features/form_summary/application/summary_layout.dart#L116-L118)).
  - An entry that names no key the summary offers is skipped: a name the form lacks, a field that is not a key, the
    team when the records come from one team. A name that matches field keys in two sections names none, since the
    form's own order cannot say which was meant. A third entry and a repeated one are skipped [R].
  - With nothing left, or nothing declared, the default is today's: grouped by place.
- **Part 2: `summaryGrain`†** on the form version, a string naming the repeat section whose rows the summary counts by
  default. Absent, or naming no repeat that holds a marked field, the grain is the records. It is one value, so no rule
  is needed for two repeats that both claim it [R].
- **Where they live:** a `properties` map on the form version, as fields and sections carry one:
  `{ "summaryGroupBy": ["workday"] }`. Today neither side has one: the server stores and sends none, and the phone
  stores none ([section 10](#10-the-two-parts) measures both and states the cost). Until both carry it, every form's default is by place,
  as today.
- **The person changes it.** Each changed part is kept per form on this phone, apart from the others, as today: the
  level-1 key (today's `groupBy` preference, read unchanged), the level-2 key (a new preference), the sort and the
  width. A part never changed follows the form's current default, including after a configuration change [S: Power BI's
  revert to the author's definition]. Part 1 stores no grain: "absent means records" is added in part 2.
- **Never kept:** the filters, the search and the folds, as today.
- **Reset** forgets every kept part and opens the form's default. It does not open "by place" unless that is the
  default.
- **Compatibility:** 6.1.x's kept `groupBy` is the level-1 key as before. If the form declares a level 2, it applies,
  since the person never changed level 2, unless it is the person's level-1 key: then there is no level 2 [R]. A kept
  key that the form no longer has is dropped ([G11](#42-states)).

## 7. Scope of the data

**Assumed:** the summary reads this phone's stored records and their rows. The ⓘ keeps saying so. The design needs
nothing else.

**If records from other phones were present later** (a supervisor's summary of a team's phones, say), the model holds
and four things change [R]:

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
  fields per record: the choice fields of record-level splits and the fields `summaryNotAddedAcross`† names [R].
- **Every change** of keys, filter, sort or search groups again in memory from the decoded records, with no read.
- **The worst cases [M]:** 2,009 records (the measured maximum) with two keys; 3,000 records (the volume test's case); at
  step 3, 275 records × 201 rows (≈ 55,000 rows, the 99th percentiles) and 1,000 records × 200 rows (200,000 rows, the
  volume test's heaviest case).
- **Budget [R]:** on the lowest-end campaign phone, release build: opening at the 99th percentile within 1 s; any change
  within 100 ms. That is about 10 ms on the laptop, and today's one-key grouping already takes up to 12 ms there
  [M: [summary_volume_test.dart:188-190](https://github.com/DataRun-ye/data-run-mobile/blob/b9a1b292922d4d1b733c3ef1bcf94929f5da738f/test/features/form_summary/summary_volume_test.dart#L188-L190)]. So the volume test is extended to two keys first, its times read, and only then
  is a faster grouping (key values encoded as small numbers once at opening) built, if the times need it.
- **The device check** is the owner's, as the volume test already says
  ([summary_volume_test.dart:22-27](https://github.com/DataRun-ye/data-run-mobile/blob/b9a1b292922d4d1b733c3ef1bcf94929f5da738f/test/features/form_summary/summary_volume_test.dart#L22-L27)).

### 8.2 Test plan, in plain words

1. **The movement ledger.** An invented movement form at two warehouses over six days, its counts in their own field.
   Grouped by day: the quantity splits into IN and OUT, the count into opening and closing; each day's counts add both
   warehouses; the totals line adds IN and OUT and holds back both counts; the notice line names the count and the day
   field.
2. **What the live forms show stays as it is.** Every existing summary test runs unchanged. Fixtures in the 9 live
   forms' shapes ([1.1](#11-what-the-summary-does-today-m)), grouped by place, by team and by entry day, render exactly as today: the same columns, the same
   totals, the same records-table cell.
   - A repeat number split by a choice of its own row (`wh_quantity` by `wh_category`).
   - One form with two numbers on one choice (`wh_quantity` and `consumed_quantity` by `wh_category_hf`).
   - Each of them with records on an older version that lacks the split: their plain sum in the no-option column, as
     today.
3. **A record-level `summaryBy`.** Grouped by day alone, the quantity splits per option; a choice field in an enclosing
   section works; the split columns are the options of every record, so a filter never changes them. A record-level
   number whose `summaryBy` names a choice inside a repeat, and a repeat number whose `summaryBy` names a choice of its
   record, fail safe (item 5).
4. **`summaryNotAddedAcross`†.** Within one value of the named field: summed. Across values: held back. An empty value
   with a filled one: held back. Date-times on one day: summed. A name found in two enclosing sections: the nearest is
   meant. A field inside a repeat named in part 1: fails safe.
5. **Fail safe.** A declaration naming a field the latest version lacks, or holding it as a type the declaration cannot
   use: that number is «لا يُجمع» in every cell, subtotal and total; the notice «إعداد الاستمارة ناقص…» names it; no
   property name shows.
6. **Older versions.** A record whose version holds the fields but not the property follows the latest declaration. A
   record whose version lacks a named field, or holds it as another type, is not counted for that number and is counted
   in the older-versions notice. A repeat number split by a choice of its own row keeps today's per-version read. The
   records table shows what it showed before.
7. **The known limit, from both sides.** A count missing for one warehouse on one day: that day's cell is the sum of the
   records present. A count typed twice for one place and day: that day's cell doubles, with no signal. In both, the
   drill-down lists the records, each with its place. The test pins the limit, so a change to it is seen.
8. **Subtotals.** For each measure, a header line equals that measure computed from the group's records: a sum's
   subtotal equals its lines' sum; a range's or a yes share's equals the combination over its records.
9. **The summary matches the records table,** today's rule
   ([summary_matches_table_test.dart](https://github.com/DataRun-ye/data-run-mobile/blob/b9a1b292922d4d1b733c3ef1bcf94929f5da738f/test/features/form_summary/summary_matches_table_test.dart)),
   restated: every summed cell, subtotal and total equals the records table's column for that number, summed over the
   records its tap opens, less the records not counted ([3.4](#34-older-versions)); a split cell's records are its option's. The test adds a
   record-level split and a form with an older version.
10. **The notice lines.** The held-back notice shows whenever any cell is held back, whatever the keys; one clause per
    field; none otherwise. The incomplete-setting notice shows whenever a declaration fails safe.
11. **Keeping and reset.** Each part survives closing the summary and restarting the app; an unchanged part follows a
    new default; 6.1.x's kept `groupBy` opens as level 1; a key the form lost is dropped; reset opens the form's
    `summaryGroupBy`†, and by place when it declares none or none of its entries names a key; an ambiguous name names
    none.
12. **Drill-down.** A split cell opens exactly its option's records; a line's label the line's; a totals cell its
    column's; a held-back cell its records; a «—» cell nothing; an empty place line as today; the title names the path.
13. **Search, sort, paging.** A search keeps lines whose label or header line matches, and the subtotals and totals are
    those of the lines kept; a sort orders level 1 only; a page holds whole level-1 groups.
14. **Wider than the screen.** At the scroll's start the edge cuts a column, showing 48 dp to half of it; a scroll
    rests on a column's edge, and no column rests half under the pinned ones; the thumb
    shows at rest whenever the table overflows, in the summary, the records table and the repeat table; a table that
    fits (landscape 740 dp, text 1.0) shows none.
15. **Volume,** the existing test extended, before any key encoding: 2,009 and 3,000 records with two keys, every total
    right, times printed, grouping under the test's generous 1 s limit. At step 3, the same at 275 × 201 and 1,000 × 200
    rows.
16. **Screens.** Golden screenshots at 360 dp, in light and dark, at text 1.0, 1.3 and 2.0, right to left plus one left
    to right: the default with split columns, two keys, a folded group, held-back cells with the notice, a declaration
    that fails safe, the sheet with «إضافة مستوى» and with a level set, nothing kept by the filters, the records title;
    and the default in landscape at 640 and 740 dp. The default's goldens show which columns are on screen and the cut
    column; they are compared with [section 2.3](#23-measured-fit-m).
17. **What a screen reader says.** A line reads its path, then each column's header and value; a held-back cell reads
    «لا يُجمع» and its reason; a chevron reads «طيّ {group}» or «فتح {group}».
18. **Part 2.** A row number's grand total is the same at both grains; «السجلات» counts distinct records; records
    without rows raise their notice; a switch of grain drops row keys and says so; `summaryGrain`† naming no repeat
    gives the records.
19. **Device check** (the owner, release build, the lowest-end campaign phone): the budgets of [8.1](#81-what-must-stay-fast).
20. **The try-out** (the owner, before the build): [T1](#14-tasks-and-targets) timed on a phone in portrait at text 1.0, 1.3 and 2.0, and once in
    landscape. If [T1](#14-tasks-and-targets) fails at text 1.3 or above, the response is cards ([2.4](#24-recommendation-a-for-part-1-r)). The observations of [section 5](#5-common-patterns-and-where-the-design-departs) are
    watched: the ledger's column order, a cut number read as a value, [T3](#14-tasks-and-targets)'s sorted column off-screen.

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
[scan-flow design](https://github.com/DataRun-ye/data-run-mobile/blob/79b4b7bca4088f3f5163f9c2da24c1b1989e6e05/docs/features/scan-flow/design.md?plain=1#L358-L373) computed; blends worked out by a script; the review recomputed all seven and they match):

| Pair | Light | Dark |
| --- | --- | --- |
| A number: onSurface on surface | 18.0:1 | 18.5:1 |
| Muted «لا يُجمع» / «—»: onSurfaceVariant on surface | 11.5:1 | 13.5:1 |
| Muted on a header line (surfaceContainerHigh) | 8.9:1 | 9.3:1 |
| A header's number on surfaceContainerHigh | 13.9:1 | 12.7:1 |
| The totals line: onSurface on the totals shade (#BCC1CC / #3F4650) | 10.5:1 | 9.5:1 |
| Muted on the totals shade | 6.7:1 | 7.0:1 |
| A pinned label: onSurface on surfaceContainer | 15.4:1 | 14.8:1 |
| The thumb: outline (#4E535A / #AEB2BA) on surface | 7.4:1 | 8.7:1 |
| The thumb on a header line (surfaceContainerHigh) | 5.7:1 | 6.0:1 |
| For comparison, Android's default resting thumb (#BCBCBC / #CCCCCC) on surface | 1.8:1 | 11.5:1 |

The three thumb rows were computed in this revision by the same WCAG formula from the prototype's colours [M]. The
thumb identifies a component's state, so it needs 3:1 [S: WCAG 2.2, 1.4.11, research [§9](research/2026-12-29-grouping-patterns.md#9-added-in-the-second-revision-2026-12-29)].

Muted text is never the only difference: «لا يُجمع» is a word, and «—» and 0 keep their meaning.

**Lines and cells:**

- At least 48 dp a line (40 when compact), growing with the text, as today. A cell is the whole line's height and its
  column's width: a target of at least 48 × 84 dp (72 compact).
- A header line: the chevron (24 dp icon in a 48 dp target) at the start, then the label, then the subtotals.
- A level-2 line's label is indented 16 dp. The chevron's room is kept on level-2 lines and the totals line, so labels
  align.

**The thumb:** Flutter's Material scrollbar on Android, 4 dp thick and at least 48 dp long, along the table's bottom
edge [M: [Flutter 3.44.8](https://github.com/flutter/flutter/blob/058e0af2c2b57e369d905a03ac9748b0ebf543c6/packages/flutter/lib/src/material/scrollbar.dart#L12-L15)]; shown at rest whenever the table overflows (`thumbVisibility: true`); coloured `outline`
through a `ScrollbarTheme` around LazyTable's scrollbars (Material's `Scrollbar` takes no colour of its own [M: [Flutter
3.44.8](https://github.com/flutter/flutter/blob/058e0af2c2b57e369d905a03ac9748b0ebf543c6/packages/flutter/lib/src/material/scrollbar.dart#L86-L96)]), so every wide table gets it. The prototype draws it 4 px thick, 2 px above the edge.

**Spacing:** a 4 dp base; the chips line 4 dp under the bar; notices 2 dp apart; the table 10 dp under what is above
it, as today. **Motion:** folding is instant, as in spreadsheets; the table's rows have fixed heights, so a height animation
would cost a relayout per frame [R, from the build].

**Export («مشاركة»):** with two keys, one column per key, as Excel's tabular form [S]; header lines become subtotal lines
labelled «{group} · الإجمالي». A form's empty place, which has no lines under it, exports as its own line, as the
screen shows it. A held-back cell exports as «لا يُجمع». A spreadsheet's column headings are a label's plain words,
with no direction marks, so a sheet can look one up; the shared text keeps the marks that order labels joined in one
line.

## 10. The two parts

Part 2 adds a grain, key sources and a drill target. It adds no other concept [R].

| Piece | Part 1: a record's own fields (the release after the continuous scan flow) | Part 2: rows (with row-model step 3) |
| --- | --- | --- |
| Grain | records only; «يُعدّ» hidden; no grain kept | «يُعدّ» shows when a repeat holds marked fields; the grain is kept |
| Keys | place, team, entry day, field keys; two levels | plus the grain repeat's and its parent rows' fields; the record's inherited |
| Measures | records, repeat row counts, numbers (a repeat number summed per record), ranges, yes shares | the grain's count, distinct records, the repeat's numbers; record numbers not offered |
| `summaryBy` | record-level numbers by a choice outside every repeat, in the number's section or one enclosing it (new); repeat numbers by a choice of their own row, exactly as today | a row number by an inherited choice field, through the keys |
| `summaryNotAddedAcross`† | fields outside every repeat | also row fields, at the row grain |
| Defaults | `summaryGroupBy`† on the form version: place, team, entry day or field keys | plus `summaryGrain`† on the form version; `summaryGroupBy`† may name row fields |
| Wider than the screen | the thumb at rest and the edge rule ([4.5](#45-empty-cells-and-large-numbers)) | the same, on the rows list |
| Drill-down | the records table on the records | a rows list across records, from step 3's tables |
| Volume test | 2,009 and 3,000 records, two keys | 55,000 and 200,000 rows |

**What part 1 touches [M: files read]:**

- [`summary_layout.dart`](https://github.com/DataRun-ye/data-run-mobile/blob/b9a1b292922d4d1b733c3ef1bcf94929f5da738f/lib/features/form_summary/application/summary_layout.dart): record-level `summaryBy`, `summaryNotAddedAcross`†, both from the latest version, and the
  declarations that fail safe; the form's `summaryGroupBy`† resolved to keys.
- [`summary_pass.dart`](https://github.com/DataRun-ye/data-run-mobile/blob/b9a1b292922d4d1b733c3ef1bcf94929f5da738f/lib/features/form_summary/application/summary_pass.dart): the record-level split, done here only; the values of the fields the declarations name; the
  latest declarations applied to each record whose version holds the fields; records lacking a named field marked.
- [`form_summary.dart`](https://github.com/DataRun-ye/data-run-mobile/blob/b9a1b292922d4d1b733c3ef1bcf94929f5da738f/lib/features/form_summary/application/form_summary.dart): `build` over one or two keys, returning level-1 groups with their lines; the held-back markers in
  `combineValues`, with their fields for the notice; the sort of level 1; paging by level-1 groups.
- [`summary_choices.dart`](https://github.com/DataRun-ye/data-run-mobile/blob/b9a1b292922d4d1b733c3ef1bcf94929f5da738f/lib/features/form_summary/application/summary_choices.dart) and [`summary_preferences.dart`](https://github.com/DataRun-ye/data-run-mobile/blob/b9a1b292922d4d1b733c3ef1bcf94929f5da738f/lib/features/form_summary/application/summary_preferences.dart): the level-2 key, kept apart; the form's default from
  `summaryGroupBy`†.
- [`form_summary_screen.dart`](https://github.com/DataRun-ye/data-run-mobile/blob/b9a1b292922d4d1b733c3ef1bcf94929f5da738f/lib/features/form_summary/presentation/form_summary_screen.dart): the sheet's «إضافة مستوى» row and level list; header lines and folding; the notice lines;
  a tap per split cell; the empty copy under filters; the edge rule in the width rule
  ([:1038-1155](https://github.com/DataRun-ye/data-run-mobile/blob/b9a1b292922d4d1b733c3ef1bcf94929f5da738f/lib/features/form_summary/presentation/form_summary_screen.dart#L1038-L1155)).
- `LazyTable`: a tap per cell, a decoration per line, and the thumb: `thumbVisibility` and its colour on the
  horizontal `Scrollbar`
  ([lazy_table.dart:581-587](https://github.com/DataRun-ye/data-run-mobile/blob/b9a1b292922d4d1b733c3ef1bcf94929f5da738f/lib/commons/custom_widgets/lazy_table.dart#L581-L587)). The records table and
  the repeat table share it, so they get the thumb too.
- The form version's `properties`, on the server and the phone: below.

**What the form-level list costs [M: read, not run].** Fields and sections carry a free `properties` map on both sides,
which is why `summaryBy` and `summaryNotAddedAcross`† need no storage change. The form version carries none.

- **Server today** (data-run-api, read at [`292f379d`](https://github.com/DataRun-ye/data-run-api/commit/292f379dfb55a0f7deff582be3af9eeb52443920); the files below and the Liquibase changelogs are unchanged in
  `main` up to [`ebc39a12`](https://github.com/DataRun-ye/data-run-api/commit/ebc39a123742da695aa2b6541e304da94547cc1f), the 6.6.0 candidate):
  - `data_template_version` holds the version's uid, number, release notes, `fields`, `sections` and `options`, a list
    of options, not a map
    ([TemplateVersion.java:45-75](https://github.com/DataRun-ye/data-run-api/blob/292f379dfb55a0f7deff582be3af9eeb52443920/src/main/java/org/nmcpye/datarun/jpa/datatemplate/TemplateVersion.java#L45-L75)).
    `data_template` holds the form's names, description and translations.
  - The authoring payload, `DataTemplateInstanceDto`, carries the form's names, label, fields and sections
    ([DataTemplateInstanceDto.java:33-66](https://github.com/DataRun-ye/data-run-api/blob/292f379dfb55a0f7deff582be3af9eeb52443920/src/main/java/org/nmcpye/datarun/jpa/datatemplate/dto/DataTemplateInstanceDto.java#L33-L66)),
    and a MapStruct mapper copies it into the new version
    ([FormJpaTemplateVersionMapper.java:9-20](https://github.com/DataRun-ye/data-run-api/blob/292f379dfb55a0f7deff582be3af9eeb52443920/src/main/java/org/nmcpye/datarun/jpa/datatemplate/mapper/FormJpaTemplateVersionMapper.java#L9-L20)).
  - Only fields and sections have `properties`
    ([AbstractElement.java:40](https://github.com/DataRun-ye/data-run-api/blob/292f379dfb55a0f7deff582be3af9eeb52443920/src/main/java/org/nmcpye/datarun/datatemplateelement/AbstractElement.java#L40)).
    Phones read versions from `formTemplateVersions`, which serializes the entity
    ([TemplateVersionResource.java:19-39](https://github.com/DataRun-ye/data-run-api/blob/292f379dfb55a0f7deff582be3af9eeb52443920/src/main/java/org/nmcpye/datarun/web/rest/v1/formtemplate/TemplateVersionResource.java#L19-L39)).
- **Server change:** a nullable jsonb `properties` column on `data_template_version`, in one Liquibase changeset, as
  `options` was added
  ([2025-12-28-template-version-options-add.xml](https://github.com/DataRun-ye/data-run-api/blob/292f379dfb55a0f7deff582be3af9eeb52443920/src/main/resources/config/liquibase/changelog/data-template-version/2025-12-28-template-version-options-add.xml));
  the field on `TemplateVersion` and on `DataTemplateInstanceDto`, which the mapper copies by name. No backfill: a
  version without it declares nothing. The served versions carry the key with no new endpoint. Phones up to this
  release read named keys only, so they ignore it
  ([form_template_versions_reader.dart:49-58](https://github.com/DataRun-ye/data-run-mobile/blob/b9a1b292922d4d1b733c3ef1bcf94929f5da738f/lib/datasource/readers/form_template_versions_reader.dart#L49-L58)).
  It ships in a server release before the app reads it. Rolling back leaves an unused column, or drops it.
- **Phone today:** the `FormTemplateVersions` table holds the id, the form, the version number, the fields and the
  sections
  ([form_template_versions.table.dart:8-22](https://github.com/DataRun-ye/data-run-mobile/blob/b9a1b292922d4d1b733c3ef1bcf94929f5da738f/lib/database/tables/form_template_versions.table.dart#L8-L22)),
  at schema 11 ([app_database.dart:40](https://github.com/DataRun-ye/data-run-mobile/blob/b9a1b292922d4d1b733c3ef1bcf94929f5da738f/lib/database/app_database.dart#L40)); the reader copies those five;
  `toTemplateModel` passes no properties, though `FormTemplateModel` takes them
  ([form_template_version.extension.dart:8-15](https://github.com/DataRun-ye/data-run-mobile/blob/b9a1b292922d4d1b733c3ef1bcf94929f5da738f/lib/database/extensions/form_template_version.extension.dart#L8-L15)).
- **Phone change:** a nullable `properties` column and a Drift migration from schema 11 to 12; the reader copies
  `properties`; `toTemplateModel` passes them. Versions stored before the upgrade have none until fetched again. The
  scanner release adds the mechanism for that: a stored format number for the versions, `storedFormat` (2 since
  `scan`), whose rise makes the next sync fetch every version again ([`0a7bfcaf`](https://github.com/DataRun-ye/data-run-mobile/commit/0a7bfcafabd4ef049d0a47301e04996befad1067) on the scanner release's branch;
  [DataRun-ye/datarun-work#67](https://github.com/DataRun-ye/datarun-work/issues/67)). This change raises it by one. [#67](https://github.com/DataRun-ye/datarun-work/issues/67)'s proposed fix, keeping the server's version
  JSON as received, would make this and every later form-level key free; if it lands first, the column is not needed.
- **Until both sides carry it,** every form's default is by place, as today. The rest of part 1 does not wait for it.

**What part 1 leaves untouched:** the records table's resolver, `FormDataUtil.extractTemplateValue` with `splitByOf` and
`valueOf`
([form_data_util.dart:9-111](https://github.com/DataRun-ye/data-run-mobile/blob/b9a1b292922d4d1b733c3ef1bcf94929f5da738f/lib/core/data_instance/form_data_util.dart#L9-L111)),
which the records table reads through
([data_submissions_dao.dart:550-553](https://github.com/DataRun-ye/data-run-mobile/blob/b9a1b292922d4d1b733c3ef1bcf94929f5da738f/lib/database/dao/data_submissions_dao.dart#L550-L553)).
Widening `splitByOf` would put a repeat number split by an enclosing choice field into the no-option split, and the
records table would show "—: sum" [R: [the review](research/2026-12-29-design-review.md#important-findings)]. Storage and upload are untouched too [R].

**What part 2 needs from step 3:** the row reader with inherited dimensions ([the study's rule 1](https://github.com/DataRun-ye/data-run-mobile/blob/514062901a9d5fb574f8880058ece363c116f573/docs/features/repeats/research/2026-12-28-repeat-model-options.md?plain=1#L250-L251)), and `record_rows` to
read and page rows across records
([row-model target, step 3](https://github.com/DataRun-ye/data-run-mobile/blob/514062901a9d5fb574f8880058ece363c116f573/docs/features/repeats/research/2026-12-28-row-model-target.md#2-the-path)).

## 11. Names to confirm

The configuration keys are named before anything is built or configured. The design does not depend on the names.

**Established names** [S, research [§2-4](research/2026-12-29-grouping-patterns.md#2-database-apps), [§8](research/2026-12-29-grouping-patterns.md#8-added-during-the-designs-revision-2026-12-29) and [§9](research/2026-12-29-grouping-patterns.md#9-added-in-the-second-revision-2026-12-29)]:

- Kimball: the *grain*; *additive*, *semi-additive* and *non-additive* facts. *Non-additive* means never added on any
  dimension ("completely non-additive, such as ratios"); *semi-additive* means added on some dimensions only.
- Analysis Services: a measure's *AggregateFunction*, with *Sum*, *None*, *FirstNonEmpty* and *LastNonEmpty*;
  *semiadditive behavior*; *ByAccount*. *Nonadditive* is `None`'s class: "cannot be aggregated along any dimension".
- dbt: a measure's `non_additive_dimension`, naming the dimension the measure is not aggregated over.
- BI tools and spreadsheets: *Rows*, *Columns* and *Values* (Excel, Google Sheets, Numbers); *Group* and *Sub-group*
  (Notion); *grouping levels* and *subgroups* (Airtable).
- DataRun today: `showInSummary` (a field shows in the summary), `summaryBy` (a number is split by a choice field) and
  `aggregation` (how a number's rows add up).

**Confirmed by the owner on 2026-12-29:**

| Proposed | Where, and what it holds | Why this name | Considered |
| --- | --- | --- | --- |
| `summaryNotAddedAcross`† | on a number: a list of field names it is never added across | says what it does, in the screen's own words («لا يُجمع عبر»); the `summary*` prefix of `summaryBy` | `summaryNonAdditive`: in Kimball and Analysis Services *non-additive* means never added on any dimension, and this number adds across everything else; `summarySemiAdditive`: names a class, not the fields |
| `summaryGroupBy`† | on the form version: an ordered list of at most two keys, by field name or `orgUnit`, `team`, `entryDay` | "group by" is the screen's «تجميع حسب», SQL's `GROUP BY` and today's kept `groupBy` preference | `summaryGrouping`; `summaryKeys` (an internal word); `summaryRows` (the spreadsheets' Rows area, but a line is not a row here); a level on each field, `summaryGroup` ([3.7](#37-considered-and-rejected)) |
| `summaryGrain`† | part 2, on the form version: the name of the repeat whose rows the summary counts by default | Kimball's grain. It replaces the first draft's `summaryCount`, which sets the grain, not a count | `summaryCount`; `summaryUnit` (collides with the org unit); a flag on the repeat section ([3.7](#37-considered-and-rejected)) |
| `summaryBy` (kept) | on a number: a choice field it is not added across, split into columns | shipped in 6.1.x and carried by the latest versions of 9 live forms ([1.1](#11-what-the-summary-does-today-m)) | `summarySplitBy`, clearer about the split, weighed and dropped: renaming would break those 9 forms or need both names read |

`summaryColumns` waits for the cross-tab; its name is chosen when the cross-tab is built.

## 12. The cross-tab: designed, deferred

**Trigger to build it:** a task that needs a cross-tab, with totals, of a key that nothing declares. `summaryColumns`
is deferred with it.

**What it is.** With two keys, level 2 can be laid across: one column per value the kept records hold (unlike split
columns, which come from every record: here the columns are a key's values, which a filter on that key narrows [R]), in
the key's order, under a band naming the key; then «الإجمالي» when the measure adds up across the column key; then the
states. The cells show one measure, picked from the chip «القيمة: {measure} ▾»; date ranges are not offered there.

**Rules carried from [the review](research/2026-12-29-design-review.md):**

- The switch is offered only when the column key has at most 12 values among all the form's records, not the kept
  ones, so a filter never flips the table [R: the limit is invented; the measured fit is three columns at text 1.0].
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
| Design once for records and rows; part 1 after the continuous scan flow, part 2 with row-model step 3 | the owner, 2026-12-29, choosing the coordinator's option 2 (design now for both, build part 1 right after the continuous flow, rows plug in with step 3): "if 2 will be done as you stated then 2" (owner, chat, 2026-12-29) |
| Option (A): the generic "not added across" setting; no stock rules in the summary; counts in a field of their own | the owner, 2026-12-29, on the coordinator's recommendation of (A) without stock rules: "yes i agree" (owner, chat, 2026-12-29) |
| Spend the effort saved on common patterns and UX | the owner, in the same reply: "it would reserve effort to make grouping design and ux (the common part) perfectly common" (owner, chat, 2026-12-29) |
| A′ for part 1; the cross-tab deferred with its trigger | the coordinator, on [review finding 1](research/2026-12-29-design-review.md#important-findings); confirmed by the comparison ([2.4](#24-recommendation-a-for-part-1-r)) |
| Declarations from the latest version; records lacking a named field not counted, and counted in the older-versions notice | the coordinator, on [finding 2](research/2026-12-29-design-review.md#important-findings) |
| Per-place entities, missing places and first/last out of scope; [finding 4](research/2026-12-29-design-review.md#important-findings) kept as a known limit | the coordinator, 2026-12-29 |
| `summaryBy` means only "not added across"; two keys at most; today's chip order; the notice line; the split in [`summary_pass.dart`](https://github.com/DataRun-ye/data-run-mobile/blob/b9a1b292922d4d1b733c3ef1bcf94929f5da738f/lib/features/form_summary/application/summary_pass.dart) only | the coordinator, on [findings 5, 7, 8, 9 and 10](research/2026-12-29-design-review.md#important-findings) |
| The thumb at rest when a table overflows; a column always cut at the edge; landscape named for [T1](#14-tasks-and-targets); no column chooser and no cards in part 1, cards only if [T1](#14-tasks-and-targets) fails at text 1.3 or above | the coordinator, on the check's [finding 1](research/2026-12-29-design-check.md#finding-1) and its [fit on a phone](research/2026-12-29-design-check.md#2-fit-on-a-phone), where the check measured the landscape fit |
| The edge cut at 16 dp to half a column, not "the next column"; the thumb coloured `outline` | the designer [R], from the prototype ([4.5](#45-empty-cells-and-large-numbers)): a cut near a column's end hid a number's leading digits |
| The edge cut raised to 48 dp, clear of the fade; the fading edges, the pinned edge's line and shadow, and a scroll resting on a column's edge, in `LazyTable` for every table; export headings without direction marks | the coordinator, 2026-12-29, from the build's renders and its review ([4.5, rule 3](#45-empty-cells-and-large-numbers)): a cut number read as a value, and «لا يُجمع» read «يُجمع» |
| The hold-back named as this design's own rule; departures 11-13 | the coordinator, on the check's [finding 2](research/2026-12-29-design-check.md#finding-2) |
| The form's default as an ordered key list on the form version, the built-in keys included; the per-field level rejected | the coordinator, on the check's [finding 3](research/2026-12-29-design-check.md#finding-3); the server and phone measured by the designer ([10](#10-the-two-parts)) |
| `summaryGrain`† moved to the form version, as one value | the designer [R], to match the default's place and drop the two-repeats rule |
| `summaryNotAddedAcross`† proposed first | the coordinator, on the check's [finding 4](research/2026-12-29-design-check.md#finding-4) |
| `summaryNotAddedAcross`, `summaryGroupBy` and `summaryGrain` confirmed | the owner, 2026-12-29 |
| `summaryBy` kept, no rename | the coordinator, 2026-12-29, after measuring it on the latest versions of 9 live forms |
| What those 9 forms show does not change in part 1; their shapes are fixtures | the coordinator, 2026-12-29 |
| A repeat number split by a choice of its record held back in part 1 | the designer [R]: today's read finds no such choice, and part 2 reaches it through inherited keys |
| One word per idea (not counted, held back; view as the person's settings) | the coordinator, on the check's [finding 5](research/2026-12-29-design-check.md#finding-5) |
| A declaration the summary cannot apply fails safe; the configuration pass's checklist | the coordinator, on the check's [finding 6](research/2026-12-29-design-check.md#finding-6) and its [nit](research/2026-12-29-design-check.md#nits) on records typed before the form change |
| The doubled count named as the known limit's other side | the coordinator, on the check's [finding 7](research/2026-12-29-design-check.md#finding-7) |
| The prototype's phone bar, page scroll and zoom note | the coordinator, on the check's [finding 8](research/2026-12-29-design-check.md#finding-8) |
| Everything marked [R] | the designer's reasoning, open to review |
