# Independent check of the summary-grouping design's first revision ([`f4202cba..3f7a3ad6`](https://github.com/DataRun-ye/data-run-mobile/compare/f4202cba0d81711422c27ced7c0753eda949aa96...3f7a3ad6c8fb224ab3968cc9feed7852eed21cb0))

> **Origin:** an independent check by an agent, 2026-12-29, of the design's first revision: the commits after the
> [review](2026-12-29-design-review.md), [`289a346a`](https://github.com/DataRun-ye/data-run-mobile/commit/289a346aa8a6fb23780aa1d126ddbbc97c097acc) (research),
> [`19797c05`](https://github.com/DataRun-ye/data-run-mobile/commit/19797c056fe83473160d79416c5164114a6e9f66) (prototype) and
> [`3f7a3ad6`](https://github.com/DataRun-ye/data-run-mobile/commit/3f7a3ad6c8fb224ab3968cc9feed7852eed21cb0) (design, glossary and README). It was read-only. Evidence, not authority. The coordinator's
> decision on each finding is in [the design's section 13](../design.md#13-decisions-and-where-they-came-from), not here.
>
> Saved on 2026-12-30 from the coordinator's session record, where it is the check's final report. "You" in it is the
> coordinator, who set its six questions; its sections 1-6 answer them, so "question 2" is [section 2](#2-fit-on-a-phone).
> Its line numbers are those of the files at [`3f7a3ad6`](https://github.com/DataRun-ye/data-run-mobile/commit/3f7a3ad6c8fb224ab3968cc9feed7852eed21cb0); the design has changed since. The words are the report's,
> verbatim, with three changes:
> - its file and line citations are links, at [`3f7a3ad6`](https://github.com/DataRun-ye/data-run-mobile/commit/3f7a3ad6c8fb224ab3968cc9feed7852eed21cb0) (data-run-api's
>   [`AGENTS.md`](https://github.com/DataRun-ye/data-run-api/blob/292f379dfb55a0f7deff582be3af9eeb52443920/AGENTS.md?plain=1#L51) at `main`,
>   [`292f379d`](https://github.com/DataRun-ye/data-run-api/commit/292f379dfb55a0f7deff582be3af9eeb52443920)); one,
>   [`summary_matches_table_test.dart:1-3`](https://github.com/DataRun-ye/data-run-mobile/blob/3f7a3ad6c8fb224ab3968cc9feed7852eed21cb0/test/features/form_summary/summary_matches_table_test.dart#L1-L3), links
>   the lines it means, [21-23](https://github.com/DataRun-ye/data-run-mobile/blob/3f7a3ad6c8fb224ab3968cc9feed7852eed21cb0/test/features/form_summary/summary_matches_table_test.dart#L21-L23), since lines 1-3
>   are imports;
> - an anchor before each finding and before the nits, so the design can link them;
> - its Files section named paths on the checking machine: the repository files are links, and the shots and scripts,
>   which were not kept, are marked so.

## Summary-grouping design: independent check (commits [f4202cba..3f7a3ad6](https://github.com/DataRun-ye/data-run-mobile/compare/f4202cba0d81711422c27ced7c0753eda949aa96...3f7a3ad6c8fb224ab3968cc9feed7852eed21cb0))

**Verdict: fix two small things before the owner's try-out.**
- The model holds. I ran every case you asked for through the prototype's own engine, and each cell shows the right sum or holds it back.
- The eleven review findings are mostly closed.
- Two things would spoil the try-out:
  - **The ledger's main screen has no sign that it scrolls sideways.** At text 1.0 the columns end exactly at the screen's edge.
  - **The guided tour cannot really be used on a phone.**
- Four paper fixes should land before the owner says yes or no to the names. They are findings 2, 4, 5 and 6 below.

Tags: [M] means I measured it (headless Chrome at 360 px, mobile mode, using the Flutter SDK's Roboto through a scratch font setup, or read it in code). [R] means it is my reasoning. "Not fetched" means I am citing a tool's behaviour from memory.

### Findings, most severe first

<a id="finding-1"></a>
**1. Important: the default view gives no sign that it scrolls sideways, and no portrait layout fits the four values.** [design.md §1.4 T1 (:133)](https://github.com/DataRun-ye/data-run-mobile/blob/3f7a3ad6c8fb224ab3968cc9feed7852eed21cb0/docs/features/summary-grouping/design.md?plain=1#L133), [§2.4 (:204-207)](https://github.com/DataRun-ye/data-run-mobile/blob/3f7a3ad6c8fb224ab3968cc9feed7852eed21cb0/docs/features/summary-grouping/design.md?plain=1#L204-L207), [§4.5 (:442-444)](https://github.com/DataRun-ye/data-run-mobile/blob/3f7a3ad6c8fb224ab3968cc9feed7852eed21cb0/docs/features/summary-grouping/design.md?plain=1#L442-L444); prototype `fitColumns`.
- At text 1.0 the label column plus three value columns fill exactly 360 dp (12 + 96 + 3 × 84). Nothing of the next column shows [M].
- The app's scrollbars appear only while the table scrolls ([lazy_table.dart:566-568](https://github.com/DataRun-ye/data-run-mobile/blob/3f7a3ad6c8fb224ab3968cc9feed7852eed21cb0/lib/commons/custom_widgets/lazy_table.dart#L566-L568)) [M]. So nothing shows that the opening and closing columns exist.
- Meanwhile the notice line above the table names «الجرد», a column that is not on screen [M, default_light_ts1.png].
- §4.5's claim, "the next column cut at the edge as the cue [S: NN/g]", is false in the design's own main case.
- §2.4's argument also needs rewording. It says C never shows the four values together while A′'s line holds all four. But A′ never has all four in view either: at most three after one scroll at 1.0 [M, totals-tip state].
- **Change:** my answer to question 2 below.

<a id="finding-2"></a>
**2. Important: §5 credits the hold-back to tools that do not hold back, and leaves out three departures.** [design.md:486](https://github.com/DataRun-ye/data-run-mobile/blob/3f7a3ad6c8fb224ab3968cc9feed7852eed21cb0/docs/features/summary-grouping/design.md?plain=1#L486), departures at [:488-511](https://github.com/DataRun-ye/data-run-mobile/blob/3f7a3ad6c8fb224ab3968cc9feed7852eed21cb0/docs/features/summary-grouping/design.md?plain=1#L488-L511).
- Analysis Services' semiadditive functions and dbt's `non_additive_dimension` return the first or last value along the dimension. They do not blank the cell. The design's own research says so ([research:100-107](https://github.com/DataRun-ye/data-run-mobile/blob/3f7a3ad6c8fb224ab3968cc9feed7852eed21cb0/docs/features/summary-grouping/research/2026-12-29-grouping-patterns.md?plain=1#L100-L107), [175-178](https://github.com/DataRun-ye/data-run-mobile/blob/3f7a3ad6c8fb224ab3968cc9feed7852eed21cb0/docs/features/summary-grouping/research/2026-12-29-grouping-patterns.md?plain=1#L175-L178)).
- Only Analysis Services' `None` blanks a cell, and it does so on every dimension, not only named ones. So the hold-back is the design's own rule [R].
- Departures missing from the list, each a pattern no cited tool uses:
  - a. **The hold-back is decided cell by cell, by the values each cell's records hold.** So one column can mix numbers and «لا يُجمع». Grouped by entry day, 22/12 shows a closing of 9700 while 23/12 shows «لا يُجمع» [M].
  - b. **The form's default grouping is declared as a level number on each field** (`summaryGroup`: 1 or 2). Every cited tool stores the view's ordered list of keys instead. Finding 3 covers this.
  - c. **Split columns come from a setting on a number** (`summaryBy`). In the tools, putting a field across as columns is a choice made in the view.
- Departure 4 also cites Excel only. Airtable does the opposite: groups keep their order and the sort applies inside each group (not fetched).
- **Change:** correct the §5 row, and add departures 11 to 13 with their reasons.

<a id="finding-3"></a>
**3. Important: `summaryGroup` is a level number on each field, chosen because of a phone storage limit.** [design.md §6 :534-544](https://github.com/DataRun-ye/data-run-mobile/blob/3f7a3ad6c8fb224ab3968cc9feed7852eed21cb0/docs/features/summary-grouping/design.md?plain=1#L534-L544).
- The design says itself that the phone stores no form-level properties.
- That limit forces three invented rules:
  - "the first in form order wins";
  - "level 2 alone means place first";
  - the team and entry day can never be the default.
- Once forms carry the key, removing it means migrating every form that uses it.
- **Change:** before naming it, check in data-run-api whether the server already sends form-level properties.
  - If it does, a form-level ordered key list is the common pattern, and it costs one column on the phone.
  - If it does not, keep the per-field level and list it as a departure.

<a id="finding-4"></a>
**4. Important: the reason given for the name `summaryNonAdditive` is wrong.** [design.md §11 :733-734](https://github.com/DataRun-ye/data-run-mobile/blob/3f7a3ad6c8fb224ab3968cc9feed7852eed21cb0/docs/features/summary-grouping/design.md?plain=1#L733-L734); [CONTEXT.md:44](https://github.com/DataRun-ye/data-run-mobile/blob/3f7a3ad6c8fb224ab3968cc9feed7852eed21cb0/docs/features/summary-grouping/CONTEXT.md?plain=1#L44), [:73](https://github.com/DataRun-ye/data-run-mobile/blob/3f7a3ad6c8fb224ab3968cc9feed7852eed21cb0/docs/features/summary-grouping/CONTEXT.md?plain=1#L73).
- In Kimball and in Analysis Services, "non-additive" means a number that is never added on any dimension: Kimball's ratios, Analysis Services' `None`.
- A count that adds up across warehouses is "semi-additive" in both. dbt's `non_additive_dimension` names the dimension, not the number.
- So `summaryNonAdditive: ["workday"]` tells anyone who knows those terms "this number never adds up" [R].
- **Change:** propose `summaryNotAddedAcross` first. It is the glossary's own term, so one word stays one idea.
- Also, `summaryBy` will be read as the grouping key once it sits beside `summaryGroup`. The claim that no production form carries it was written on 2026-12-20 and has not been checked since ([design.md:102-105](https://github.com/DataRun-ye/data-run-mobile/blob/3f7a3ad6c8fb224ab3968cc9feed7852eed21cb0/docs/features/summary-grouping/design.md?plain=1#L102-L105)). If the configuration pass finds none, renaming it now (for example `summarySplitBy`) is free; later it is a migration.

<a id="finding-5"></a>
**5. Important: the glossary still uses one word for two ideas.**
- "Held back" ([CONTEXT.md:45](https://github.com/DataRun-ye/data-run-mobile/blob/3f7a3ad6c8fb224ab3968cc9feed7852eed21cb0/docs/features/summary-grouping/CONTEXT.md?plain=1#L45)) covers two behaviours:
  - a cell that shows «لا يُجمع»;
  - a record on an older version that is "added to no cell". The cell still shows a lower sum, and a different notice counts it.
- "Additive" ([CONTEXT.md:42](https://github.com/DataRun-ye/data-run-mobile/blob/3f7a3ad6c8fb224ab3968cc9feed7852eed21cb0/docs/features/summary-grouping/CONTEXT.md?plain=1#L42)) gives "a quantity moved in or out" as its example. But that quantity is declared `summaryBy: transaction`, so by the glossary's own definition it is not additive.
- "View" means both the person's settings ([CONTEXT.md:55](https://github.com/DataRun-ye/data-run-mobile/blob/3f7a3ad6c8fb224ab3968cc9feed7852eed21cb0/docs/features/summary-grouping/CONTEXT.md?plain=1#L55)) and a presentation: "the columns view", and "in every view" at [design.md:356](https://github.com/DataRun-ye/data-run-mobile/blob/3f7a3ad6c8fb224ab3968cc9feed7852eed21cb0/docs/features/summary-grouping/design.md?plain=1#L356).
- "cell shapes" is left over at [design.md:178](https://github.com/DataRun-ye/data-run-mobile/blob/3f7a3ad6c8fb224ab3968cc9feed7852eed21cb0/docs/features/summary-grouping/design.md?plain=1#L178).
- **Change:** call the version case "not counted", which matches the notice's «بعض أعمدتها فارغة»; give "additive" a different example, such as nets received; and keep "view" for the person's settings only.

<a id="finding-6"></a>
**6. Important: a misconfigured setting fails silently, which is the very failure the setting exists to stop.** [design.md §3.3 :296-300](https://github.com/DataRun-ye/data-run-mobile/blob/3f7a3ad6c8fb224ab3968cc9feed7852eed21cb0/docs/features/summary-grouping/design.md?plain=1#L296-L300), [:328-334](https://github.com/DataRun-ye/data-run-mobile/blob/3f7a3ad6c8fb224ab3968cc9feed7852eed21cb0/docs/features/summary-grouping/design.md?plain=1#L328-L334).
- If a declaration names a field the latest version lacks, it is ignored, and the totals line sums the counts across days "with no signal". The only guard is a manual configuration pass.
- The misconfiguration list also leaves out one case. A count field without `summaryBy: transaction` adds opening and closing together on every day line, in the form's default view [R].
- **Change:** fail safe. Hold that number back everywhere, and have the notice say the form's setting is incomplete, with no property names on screen. Add the missing `summaryBy` case to the configuration pass's checklist.

<a id="finding-7"></a>
**7. Important: the known limit is described from one side only.** [§3.6 :362-367](https://github.com/DataRun-ye/data-run-mobile/blob/3f7a3ad6c8fb224ab3968cc9feed7852eed21cb0/docs/features/summary-grouping/design.md?plain=1#L362-L367); test plan item 6.
- With no entity behind the counts, a count typed twice for one place and day doubles that day's opening or closing with no signal. This happens when a correction is typed as a new record instead of an edit. It is the mirror of a missing report [R].
- **Change:** add this case to §3.6 and pin it in test 6.

<a id="finding-8"></a>
**8. Important: the prototype is awkward to use on a phone** ([README](https://github.com/DataRun-ye/data-run-mobile/blob/3f7a3ad6c8fb224ab3968cc9feed7852eed21cb0/docs/features/summary-grouping/README.md?plain=1#L36): "open it in the phone's browser").
- At 360 × 780 the tour's text and its «التالي» button sit at page y 1034, below a phone screen that fills the viewport [M].
- The table has `overscroll-behavior: contain` ([index.html:99](https://github.com/DataRun-ye/data-run-mobile/blob/3f7a3ad6c8fb224ab3968cc9feed7852eed21cb0/docs/features/summary-grouping/prototype/index.html#L99)), so swiping on it never scrolls the page. Reaching the panel for every step or text-size change means swiping on the app bar.
- Chrome on Android may also zoom the page to match the phone's own font size, which would shrink the 360 px the fit was measured at [R, not checked on a device].
- **Change:** on narrow screens, add a slim fixed bar with the step text, back and next, and the text size. Or run the tour on a desktop, use the phone only for free tries, and set Chrome's zoom to 100 %.

<a id="nits"></a>
**Nits**
- **Split columns now change with filters.** The design says split columns follow the kept records (§3.3, CONTEXT, prototype [index.html:548](https://github.com/DataRun-ye/data-run-mobile/blob/3f7a3ad6c8fb224ab3968cc9feed7852eed21cb0/docs/features/summary-grouping/prototype/index.html#L548)). Today they follow every record (`splitChoices`, [form_summary.dart:275-284](https://github.com/DataRun-ye/data-run-mobile/blob/3f7a3ad6c8fb224ab3968cc9feed7852eed21cb0/lib/features/form_summary/application/form_summary.dart#L275-L284), over all facts; [form_summary_screen.dart:241](https://github.com/DataRun-ye/data-run-mobile/blob/3f7a3ad6c8fb224ab3968cc9feed7852eed21cb0/lib/features/form_summary/presentation/form_summary_screen.dart#L241)) [M]. With a «رصيد ختامي» filter, «الكمية: وارد/صادر» collapse into one «الكمية» column of «—» [M], and a kept sort on a vanished column is lost. This contradicts §12's own rule that a filter never flips the view. Keep today's rule, or state the change.
- **The rule that the summary matches the records table** ([summary_matches_table_test.dart:1-3](https://github.com/DataRun-ye/data-run-mobile/blob/3f7a3ad6c8fb224ab3968cc9feed7852eed21cb0/test/features/form_summary/summary_matches_table_test.dart#L21-L23)) no longer holds as written. Under §3.4, record-level splits and records not counted on older versions break it. Restate it for the summed cells and their drill-down records, and add a record-level split and an older version to that test. "Every existing test unchanged" is true only for single-version cases.
- **The `missing` demo** ([index.html:1055](https://github.com/DataRun-ye/data-run-mobile/blob/3f7a3ad6c8fb224ab3968cc9feed7852eed21cb0/docs/features/summary-grouping/prototype/index.html#L1055)) does not scroll to the closing column. At 1.0 the tour's step 10 shows nothing; only the records count changes from 12 to 11 [M]. Scroll to it, as `totals-tip` does.
- **Ledger order.** The columns read IN, OUT, opening, closing, but the panel's task 1 ([index.html:278](https://github.com/DataRun-ye/data-run-mobile/blob/3f7a3ad6c8fb224ab3968cc9feed7852eed21cb0/docs/features/summary-grouping/prototype/index.html#L278)) reads opening + IN − OUT = closing. Ordering split columns by option (Excel's layout once a second value field is added) would follow the ledger, but it costs one whole column at 1.0: the records and opening fit, and IN is cut [M]. Observe it in the try-out; do not change it now.
- **Fonts.** §2.3 says the fit was measured "in the fonts a phone draws: Roboto", but this machine has no Roboto installed (`fc-match Roboto` gives Noto Sans) [M]. With and without Roboto the counts are identical; the label column differs by 2 px at 2.0. Say which fonts were used.
- **Unstated details:**
  - the value type of `summaryGrain`, and which repeat wins if two declare it;
  - how `summaryNonAdditive` finds a field by name, and in which section;
  - an older version that holds a named field as another type. It fails safe under the cell-by-cell rule, but the design should say so.
- **Records typed before the form change** keep their counts in the quantity field. The design states that they show «الكمية: رصيد افتتاحي» columns whose totals add across days, in the default view ([:311-313](https://github.com/DataRun-ye/data-run-mobile/blob/3f7a3ad6c8fb224ab3968cc9feed7852eed21cb0/docs/features/summary-grouping/design.md?plain=1#L311-L313)). The configuration pass's count of such records should end in a decision: re-type them, accept it, or hide them.
- **The glossary rule** (a CONTEXT.md per feature) exists only in data-run-api's [AGENTS.md](https://github.com/DataRun-ye/data-run-api/blob/292f379dfb55a0f7deff582be3af9eeb52443920/AGENTS.md?plain=1#L51); the mobile [AGENTS.md](https://github.com/DataRun-ye/data-run-mobile/blob/3f7a3ad6c8fb224ab3968cc9feed7852eed21cb0/AGENTS.md) has none [M].
- **No instruction-shaped text** is in any file; the `claude:search` meta tag is gone [M].

### 1. The first review's findings

| # | Status |
| --- | --- |
| 1 | Resolved. A′ is recommended, and the prototype's default is the one-key split view; the columns view is reachable from the panel only. |
| 2 | Resolved on paper only (§3.4, test 5). The prototype has one version, so nothing can show it. See the nit on the summary-vs-table rule. |
| 3 | Partly. §3.3 marks the rule as reasoning, and "as the owner described" is gone [M]. But §5 credits the hold-back to tools again (finding 2). |
| 4 | Resolved as a decision: a known limit, with a panel switch and test 6. But the demo does not show the cell, and the duplicate case is missing (finding 7). |
| 5 | Resolved. |
| 6 | The numbers are resolved: my measurements match §2.3 exactly [M]. But T1's target was lowered to match the measurement, and the edge cue is false (finding 1). |
| 7 | Resolved and moot. In the `later` state the view chip comes first, then the value chip. |
| 8 | Resolved. A notice shows in every state that holds cells back, and it takes at most two lines at 2.0 (68 px) [M]. |
| 9 | Resolved on paper. By reading the code, the records table is unaffected for record-level numbers: `_splitSums` returns null when the parent is not a repeat ([form_data_util.dart:90-94](https://github.com/DataRun-ye/data-run-mobile/blob/3f7a3ad6c8fb224ab3968cc9feed7852eed21cb0/lib/core/data_instance/form_data_util.dart#L90-L94)). `summary_layout` needs its own resolver, because `splitByOf` requires the same parent; §10 lists that file. |
| 10, 11 | Resolved (`cellMeasures`, [index.html:533-536](https://github.com/DataRun-ye/data-run-mobile/blob/3f7a3ad6c8fb224ab3968cc9feed7852eed21cb0/docs/features/summary-grouping/prototype/index.html#L533-L536)). |
| Nits | All resolved. Paging and the speed budget are on paper only. The pointer at the old line 69 is fixed in the design but the code comment remains, as [CONTEXT.md notes](https://github.com/DataRun-ye/data-run-mobile/blob/3f7a3ad6c8fb224ab3968cc9feed7852eed21cb0/docs/features/summary-grouping/CONTEXT.md?plain=1#L88). |

### 2. Fit on a phone

Showing 2, 1 and 0 of the four values at text 1.0, 1.3 and 2.0 is **not acceptable as T1 is written.**
- At 1.0, both counts are hidden with no cue, while the notice names them.
- At 1.3 and 2.0, reading one day takes two to four sideways positions.
- In portrait at 360 dp, none of the listed options brings all four into view.

Ledger values wholly in view at text 1.0 / 1.3 / 2.0 [M, the prototype changed at runtime; the file was not edited]:

| Option | 1.0 | 1.3 | 2.0 | Notes |
| --- | --- | --- | --- | --- |
| As designed | 2 | 1 | 0 | |
| Records count beside the label | 2 | 2 | 1 | The label column widens to 141 and 162 dp. It changes every form's table. The count is also the only on-screen sign of the known limit. |
| Records column hidden (what a column chooser would do) | 2 | 2 | 2 | |
| Option-only headers under a field band | 2 | 1 | 1 | |
| The app's existing compact mode | 2 | 2 | 0 | |
| All three combined | 3 | 3 | 2 | |
| **Landscape, 640 dp** | **4** | **4** | 2 | |
| **Landscape, 740 dp** | **4** | **4** | 3 | |
| Card per line | 4 | 4 | 4 | By construction [R]; not built. |

**Recommendation: the smallest change that follows a common pattern.**
- Keep the sideways scroll under a pinned label column. Material tables scroll sideways, phone spreadsheets freeze the first column, and NN/g calls it "somewhat acceptable" if the overflow is apparent.
- Fix what makes it fail that pattern: make the overflow always visible. The cheapest way is to keep the horizontal scrollbar thumb visible while the table overflows (`thumbVisibility` in LazyTable). NN/g prefers a partly visible column; guaranteeing one takes a small change to the width rule.
- Name landscape in T1 as the way to read a whole line. It needs no build: the app has no orientation lock in lib/ or the manifest [M].

The prototype should show both for the try-out: the cue, plus a tour step or panel note saying "rotate the phone" (on a desktop, a landscape frame). Time T1 in portrait at 1.0, 1.3 and 2.0, and once in landscape.
- Do not add a column chooser for part 1: hiding columns cannot reach four of four in portrait.
- Design cards at large text only if T1 fails at 1.3 or above in portrait. Cards are a second presentation, and they lose reading closings down the days.

### 3. Common patterns
- The mappings are faithful except the hold-back row (finding 2).
- Smaller stretches:
  - Notion's sub-group is a board feature;
  - the ✕ beside level 2 is not a Material chip.
- None of the ten departures is cheaply avoidable. Departures 1 and 5 are really the common pattern for tables on touch screens.
- Patterns no tool uses: the cell-by-cell hold-back, the per-field default level, split columns that come from a number's setting, and older-version records left out of the sums (counted in a notice).

### 4. The "not added across" setting
I set this up as `الجرد` with `summaryBy: transaction` and `summaryNonAdditive: [workday]`, and `الكمية` with `summaryBy: transaction` [M, prototype engine]:
- **By day:** each day's line adds both warehouses; the totals add IN and OUT and hold both counts back.
- **By type:** every type line holds the count back; the totals hold back both numbers; the notice has two clauses.
- **By place:** counts held back; IN and OUT summed.
- **Day, then place:** the header lines sum across places; the lines below are correct.
- **Place, then day:** the header lines hold the counts back.
- **Filtered to one day:** everything is summed, including the totals.
- **By entry day:** the line holding a closing typed a day late holds it back, which is the right signal.
- **No grouping:** this does not exist in the app; the totals line plays that part and holds the counts back.

The rule is correct. It is not sufficient on its own, because of findings 6 and 7.

With older versions it is sound:
- Reading the declarations from the latest version covers earlier records.
- A type change fails safe.
- The weak points are the silent "ignored" case (finding 6), the old quantity-held counts, and the summary-vs-table rule (nit).

### 5. Glossary and names
- **Glossary:** complete against the review's list, but it breaks "one word per idea" (finding 5).
- **Names:**
  - `summaryNonAdditive`: rename it (finding 4).
  - `summaryGroup`: if it stays per field, `summaryGroupLevel` says what its value is (finding 3).
  - `summaryGrain`: a good name; state its value.
  - `summaryBy`: consider renaming it while that is still free.

### 6. The prototype
- **Renders:** 87 shots, covering all 20 states at 1.0, 1.3 and 2.0 in light, and 9 states in dark. There were no script errors and no clipping faults. The "+" button does not cover the last line once scrolled to the end [M].
- **Tour:** all 16 steps run, wrap round, and step back with no errors [M].
- **Long-press:** with emulated touch it shows the reason and does not open the records [M].
- **Ready:** after findings 1, 8 and the `missing` demo are fixed in the prototype.

### Files
- Shots: not kept (they were in the checking session's scratch folder; default_light_ts1.png among them showed the missing edge cue)
- Measurements and scripts: not kept (the same scratch folder)
- Design: [docs/features/summary-grouping/design.md](https://github.com/DataRun-ye/data-run-mobile/blob/3f7a3ad6c8fb224ab3968cc9feed7852eed21cb0/docs/features/summary-grouping/design.md)
- Glossary: [docs/features/summary-grouping/CONTEXT.md](https://github.com/DataRun-ye/data-run-mobile/blob/3f7a3ad6c8fb224ab3968cc9feed7852eed21cb0/docs/features/summary-grouping/CONTEXT.md)
- Prototype: [docs/features/summary-grouping/prototype/index.html](https://github.com/DataRun-ye/data-run-mobile/blob/3f7a3ad6c8fb224ab3968cc9feed7852eed21cb0/docs/features/summary-grouping/prototype/index.html)

If I could only change one thing, it would be to make the ledger's sideways overflow visible and to name landscape in T1. As it stands, the supervisor's default screen hides the counts, gives no sign that they exist, and shows a notice about a column he cannot see. That would make the try-out measure a width coincidence instead of the design.
