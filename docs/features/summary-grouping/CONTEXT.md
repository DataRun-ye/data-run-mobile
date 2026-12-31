# Summary grouping: glossary

> **Origin:** written by an agent on 2026-12-29, from the [design](design.md) and its
> [independent review](research/2026-12-29-design-review.md), whose vocabulary section listed these terms, and revised
> twice the same day with the design. Each term has one meaning here, and each idea one term. The feature's new docs
> and code use these words: the rule comes from data-run-api's
> [AGENTS.md:51-53](https://github.com/DataRun-ye/data-run-api/blob/26645b2ff674a7becac8e1a2cbad76abb933d9ee/AGENTS.md?plain=1#L51-L53)
> (this repository's [AGENTS.md](../../../AGENTS.md) has no such line). The Arabic shown to people is listed in the design's
> [screen copy](design.md#screen-copy) and is separate.

## Records, rows and lines

| Term | Meaning | Not |
| --- | --- | --- |
| record | One stored submission of a form on this phone. | — |
| row | One entry of a repeat inside a record. | never a table line |
| line | One horizontal line of the summary's table: a group's line, a header line or the totals line. | not "row" |
| grain | What the summary counts one of: the record (part 1), or the row of one repeat (part 2). Kimball's word for "what a single fact table row represents" ([research §4](research/2026-12-29-grouping-patterns.md#4-data-practice-one-aggregation-and-totals-that-mean-something)). | replaces "unit", which collides with org unit |
| place | The org unit of a record's assignment, a built-in key. "Org unit" is kept for the code's `orgUnit`. | — |
| scope | The records the summary reads: this phone's stored records only. | — |

## Keys and levels

| Term | Meaning |
| --- | --- |
| key | What sorts records into groups. |
| built-in key | The place, the team (when the records span teams) and the entry day. |
| field key | A field marked `showInSummary`, outside every repeat, of a type whose value groups records (select-one, yes/no, date, date-time, team, org unit, progress). |
| level | A key's position: level 1 («تجميع حسب»), level 2 («ثم حسب»). Part 1 has at most two levels. |
| group | The records that share a key's value at a level, within their level-1 group. |
| header line | A level-1 group's line when a level 2 is set. It carries the group's subtotals and the fold chevron. |
| subtotal | A measure over all of a group's records, shown on its header line. |
| totals line | The line pinned under the column headers: every kept record's measures, «الإجمالي ({groups})». |
| fold | Hiding a level-1 group's lines under its header line. It changes no number and is not kept. |
| inherited key | Part 2: a key of the record (place, team, entry day, its field keys, its state) that each of its rows carries at the row grain. |

## Measures and what is not added

| Term | Meaning | Not |
| --- | --- | --- |
| measure | What a column shows for a line's records: the records count, a repeat's row count, a sum, an age or date range, or a yes share. | — |
| choice field | A select-one field. | — |
| option | One value of a choice field: its code, as stored, and its label. | never "choice" alone |
| split columns | A number with `summaryBy` shown as one column per option of its choice field, when that choice field is not a key. The options are those the form's records hold, all of them, not only the kept ones, so a filter never changes the columns. | — |
| additive | A number that adds up across every key: the nets a team received. | not a quantity moved, which adds up within IN or within OUT but not across them |
| snapshot count | A number that states a level at one moment: a stock count at opening or closing. A form keeps it in a field of its own, declared not added across its day field. | — |
| not added across | A number's declared property: its sums are never taken over records that hold different values of the named fields. `summaryBy`'s choice field is one such field; `summaryNotAddedAcross`† names others. Kimball and Analysis Services call such a measure semi-additive (research [§4](research/2026-12-29-grouping-patterns.md#4-data-practice-one-aggregation-and-totals-that-mean-something), [§8](research/2026-12-29-grouping-patterns.md#8-added-during-the-designs-revision-2026-12-29), [§9](research/2026-12-29-grouping-patterns.md#9-added-in-the-second-revision-2026-12-29)). | not "non-additive", which there means added across nothing |
| held back | What one cell, subtotal or total does when its sum would mean nothing: its records mix values of a field the number is not added across, or the number's declaration fails safe. It shows «لا يُجمع», not a sum. Only that cell; where values do not mix, the number's other cells keep their sums. | not "not counted" |
| «لا يُجمع» | The one word on screen for a held-back cell, on every screen and in the export. | — |
| not counted | A record whose own version lacks a field a declaration names, or holds it as another type: its number is added to no cell. It still counts as a record, opens in the drill-down, and is counted in the older-versions notice, which says its columns are empty. | not "held back" |
| fail safe | What the summary does with a declaration it cannot apply: the latest version lacks the field it names, holds it as a type it cannot use, or holds it where it cannot reach. The number is held back in every cell, and the incomplete-setting notice names it. Never ignored. | — |
| notice line | A line above the table that says why: held back, the form's setting incomplete, older versions, unreadable records, a search's totals. | — |
| older version | A version of the form earlier than the latest, on which a record was stored. | — |
| declaration | A property on a field or on the form version, read by the summary from the form's latest version. | — |

## Wider than the screen

| Term | Meaning |
| --- | --- |
| cut column | The column the screen's edge cuts at the scroll's start: at least 16 dp and at most half of it shows, so the line visibly goes on. |
| thumb | The scrollbar's handle along the table's bottom edge, shown at rest whenever the table is wider than the screen. |

## The view, and the tables

| Term | Meaning | Not |
| --- | --- | --- |
| view | What the person sets on the summary: the keys, the sort and the label column's width; at part 2, the grain. The person's settings only. | not "layout" or "shape"; never a way the table is drawn |
| the form's default | What the form declares for the view (`summaryGroupBy`† on the form version; part 2 `summaryGrain`†), else grouped by place. | — |
| kept | A part of the view that the person changed, stored per form on this phone, each part apart. | — |
| reset | «إعادة الضبط»: forgets every kept part and every filter, and opens the form's default. | — |
| filters | What leaves records out: the **state filter** (the states kept) and **value filters** (one value of a key each). They are never kept. | — |
| drill-down | A tap on a cell or a line's label that opens the records behind it in the records table. | — |
| path | The key values and the option that name what was tapped: the records table's title. | — |
| the grouped table | The summary's table: a line per group, header lines when a level 2 is set, the measures as columns. Part 1's only table. | not "view" |
| the cross-tab | Deferred: the grouped table with its last key laid across as columns, one measure in the cells. Its key is the **column key**. | replaces "the columns view" |

## Properties, and the part that reads them

The names marked † were confirmed by the owner on 2026-12-29 ([naming study](design.md#11-names-to-confirm)).

| Property | On | Meaning | Read in |
| --- | --- | --- | --- |
| `showInSummary` (existing) | a field | The summary shows the field: as a key outside repeats, as a measure when it adds up. | today, part 1, part 2 |
| `aggregation` (existing) | a number | How its rows add up; `none` keeps it out of the summary. | today |
| `summaryBy` (existing, kept) | a number | Names a choice field: never added across its options; split columns when it is not a key. | today, for repeat numbers by a choice of their own row: the latest versions of 9 live forms carry it (measured 2026-12-29); part 1 extends it to record-level numbers |
| `summaryNotAddedAcross`† | a number | Names the fields it is never added across, each looked up from the number's own section outward, the nearest first. Held back only, no split. | part 1 |
| `summaryGroupBy`† | the form version | The form's default grouping: an ordered list of at most two keys, by field name or as `orgUnit`, `team`, `entryDay`. | part 1, once the server and the phone keep the form version's properties |
| `summaryGrain`† | the form version | The name of the repeat whose rows the summary counts by default. | part 2 |
| `summaryColumns` | — | The default column key. | deferred with the cross-tab |

## Code names that differ

Evidence for the build, not renamed here (docs only):

- `SummaryRow` ([form_summary.dart:131-173](https://github.com/DataRun-ye/data-run-mobile/blob/b9a1b292922d4d1b733c3ef1bcf94929f5da738f/lib/features/form_summary/application/form_summary.dart#L131-L173))
  is a **line**. Part 2 makes "row" a grain, so the rename belongs to that build at the latest.
- `SummaryLayout` ([summary_layout.dart:97-187](https://github.com/DataRun-ye/data-run-mobile/blob/b9a1b292922d4d1b733c3ef1bcf94929f5da738f/lib/features/form_summary/application/summary_layout.dart#L97-L187))
  is what the form declares for its summary (keys, measures, repeats), not the **view**.
- `SummaryColumn.value(path, choice:)` and `SplitSums` key their sums by **option** code under the name "choice"
  ([form_summary.dart:206-209](https://github.com/DataRun-ye/data-run-mobile/blob/b9a1b292922d4d1b733c3ef1bcf94929f5da738f/lib/features/form_summary/application/form_summary.dart#L206-L209)).
- `SummaryValueField.splitBy`'s comment says "the choice of its repeat"; the code requires a choice field with the same
  parent section ([form_data_util.dart:68-83](https://github.com/DataRun-ye/data-run-mobile/blob/b9a1b292922d4d1b733c3ef1bcf94929f5da738f/lib/core/data_instance/form_data_util.dart#L68-L83)).
