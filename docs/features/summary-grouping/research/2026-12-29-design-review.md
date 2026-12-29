# Independent review of the summary-grouping design ([edc9d371](https://github.com/DataRun-ye/data-run-mobile/commit/edc9d37158cb0dd24ee081dcd5aadbbd6e9aeb41))

> **Origin:** an independent review by an agent, 2026-12-29. It was read-only: no edits, builds or device. Evidence,
> not authority. [M] marks what it measured (read, ran or rendered the prototype at 360 dp); [R] marks its
> reasoning. "Not fetched" marks a source named from memory. The coordinator's decision on each finding is in
> [the design's revision](../design.md#13-decisions-and-where-they-came-from), not here.

**Verdict: fix before the owner's try-out.** The model is mostly sound: unit, keys and measures; subtotals
computed from units; declarations kept on the form; and the default, kept and reset rules. But the recommended
concept rests on a comparison that leaves out the design's own simplest option. The totals rule shows a wrong
number in two cases. Several claims about fit and phone use are false when rendered.

## Important findings

1. **The comparison omits the simplest option, which already delivers [T1](https://github.com/DataRun-ye/data-run-mobile/blob/edc9d37158cb0dd24ee081dcd5aadbbd6e9aeb41/docs/features/summary-grouping/design.md#14-tasks-and-targets) and [T2](https://github.com/DataRun-ye/data-run-mobile/blob/edc9d37158cb0dd24ee081dcd5aadbbd6e9aeb41/docs/features/summary-grouping/design.md#14-tasks-and-targets)** ([design.md §2](https://github.com/DataRun-ye/data-run-mobile/blob/edc9d37158cb0dd24ee081dcd5aadbbd6e9aeb41/docs/features/summary-grouping/design.md#2-concepts-compared), [lines 142-157](https://github.com/DataRun-ye/data-run-mobile/blob/edc9d37158cb0dd24ee081dcd5aadbbd6e9aeb41/docs/features/summary-grouping/design.md?plain=1#L142-L157) and
   [286-287](https://github.com/DataRun-ye/data-run-mobile/blob/edc9d37158cb0dd24ee081dcd5aadbbd6e9aeb41/docs/features/summary-grouping/design.md?plain=1#L286-L287)).
   - The design says that a record-level `summaryBy` alone fixes the meaningless day total at one key.
   - Grouped by day alone, split by `transaction`, the table shows the same six-day × four-type ledger as the
     recommended columns view, with identical numbers, and the totals line holds back opening and closing [M].
   - Concept A's [T1](https://github.com/DataRun-ye/data-run-mobile/blob/edc9d37158cb0dd24ee081dcd5aadbbd6e9aeb41/docs/features/summary-grouping/design.md#14-tasks-and-targets) cell ("30 lines") assumes day-then-type nesting and ignores that split. So "C is the only concept
     that shows the ledger on one screen" is false within the design itself.
   - The columns switch adds:
     - the measure chip, the 12-value limit, the spanning band and cell-level shapes;
     - `summaryColumns`;
     - a second shape to learn;
     - a dead-end state (finding 11).

     It serves no part-1 task alone.
   - **Change:** compare A′ (one key, plus a record-level `summaryBy` split, plus one «ثم حسب» level with subtotals)
     against C on the same tasks, and recommend A′ for part 1. Design the columns switch, but build it only when a
     task needs a cross-tab, with totals, of a key nothing declares. In the prototype, make the one-key split view a
     selectable default, so that the try-out measures both.
2. **Records on a version without the declaration add up to a meaningless total** ([design.md:296-297](https://github.com/DataRun-ye/data-run-mobile/blob/edc9d37158cb0dd24ee081dcd5aadbbd6e9aeb41/docs/features/summary-grouping/design.md?plain=1#L296-L297);
   [summary_pass.dart:264-271](https://github.com/DataRun-ye/data-run-mobile/blob/b9a1b292922d4d1b733c3ef1bcf94929f5da738f/lib/features/form_summary/application/summary_pass.dart#L264-L271); [form_summary.dart:518-520](https://github.com/DataRun-ye/data-run-mobile/blob/b9a1b292922d4d1b733c3ef1bcf94929f5da738f/lib/features/form_summary/application/form_summary.dart#L518-L520)).
   - Declarations are read per record version [M]. A record whose version lacks `summaryBy` adds its plain sum to
     the no-choice (`''`) column.
   - If the property is published on a new version of the movement form, every earlier movement lands in that
     column, as opening + IN + OUT + closing [R].
   - **Change:** read the additivity declarations from the latest version, as `SummaryLayout.of` already does for
     the columns. Apply them to every record whose own version holds the named fields at the same path. A record
     whose version lacks the choice field is held back, never added in, and counted in the existing older-versions
     notice.
3. **The hold-back rule is labelled as sourced and as the owner's, but it is invented.**
   - [design.md:250](https://github.com/DataRun-ye/data-run-mobile/blob/edc9d37158cb0dd24ee081dcd5aadbbd6e9aeb41/docs/features/summary-grouping/design.md?plain=1#L250) cites Kimball, Analysis Services and SQLBI for it. None of them holds a balance back. The
     research records FirstNonEmpty/LastNonEmpty and "the last date that holds data" ([research:100-107](https://github.com/DataRun-ye/data-run-mobile/blob/edc9d37158cb0dd24ee081dcd5aadbbd6e9aeb41/docs/features/summary-grouping/research/2026-12-29-grouping-patterns.md?plain=1#L100-L107)).
   - [design.md:554-555](https://github.com/DataRun-ye/data-run-mobile/blob/edc9d37158cb0dd24ee081dcd5aadbbd6e9aeb41/docs/features/summary-grouping/design.md?plain=1#L554-L555) says "as the owner described". The owner's words ([design.md:96-98](https://github.com/DataRun-ye/data-run-mobile/blob/edc9d37158cb0dd24ee081dcd5aadbbd6e9aeb41/docs/features/summary-grouping/design.md?plain=1#L96-L98)) say that summing across
     days means nothing; they do not say "show nothing".
   - **Change:** relabel the rule [R], name its nearest established relative, and make the choice in the design.
4. **A balance summed across warehouses on a day one of them has not reported shows a lower stock, without a
   signal** [R].
   - Example: warehouse B's day-2 closing is typed a day late. Until then, day 2's closing shows only A's closing,
     presented as the day's total stock. The prototype itself models this case ([index.html:341-342](https://github.com/DataRun-ye/data-run-mobile/blob/edc9d37158cb0dd24ee081dcd5aadbbd6e9aeb41/docs/features/summary-grouping/prototype/index.html#L341-L342)).
   - This is SQLBI's "different dates per entity" trap. dbt MetricFlow handles it with `window_groupings` (not
     fetched).
   - **Change:** take the record's place as the balance's entity by default. Hold back, or mark, a balance cell when
     a place that holds the balance on another `over` value among the kept units is missing from it. Add the case
     to [test-plan item 5](https://github.com/DataRun-ye/data-run-mobile/blob/edc9d37158cb0dd24ee081dcd5aadbbd6e9aeb41/docs/features/summary-grouping/design.md#72-test-plan-in-plain-words).
5. **`summaryBy` would hide meaningful totals in the design's own example** ([design.md:235-236](https://github.com/DataRun-ye/data-run-mobile/blob/edc9d37158cb0dd24ee081dcd5aadbbd6e9aeb41/docs/features/summary-grouping/design.md?plain=1#L235-L236) vs [280](https://github.com/DataRun-ye/data-run-mobile/blob/edc9d37158cb0dd24ee081dcd5aadbbd6e9aeb41/docs/features/summary-grouping/design.md?plain=1#L280)).
   - "A quantity per net type is split but is no balance": quantities of net types do add up [R].
   - Under "never added across", every subtotal that mixes net types becomes «لا يُجمع».
   - The step-3 receipt in the prototype sums levels in «الإجمالي» [M], so the design itself treats "split" and "not
     additive" as different things.
   - **Change:** `summaryBy` means only "not additive across this choice". Replace the example. A split that adds
     up, with a total, is the columns shape's job and comes later.
6. **The fit claims are false at 360 dp** ([design.md:164](https://github.com/DataRun-ye/data-run-mobile/blob/edc9d37158cb0dd24ee081dcd5aadbbd6e9aeb41/docs/features/summary-grouping/design.md?plain=1#L164) and [173](https://github.com/DataRun-ye/data-run-mobile/blob/edc9d37158cb0dd24ee081dcd5aadbbd6e9aeb41/docs/features/summary-grouping/design.md?plain=1#L173)).
   - At text 1.0 the closing column is cut at the edge; at 1.3 it is off-screen; at 2.0 only opening and IN show [M].
   - **Change:** state the measured fit, about 3 value columns at 1.0 and 2 at 2.0 with the prototype's label width,
     and set [T1](https://github.com/DataRun-ye/data-run-mobile/blob/edc9d37158cb0dd24ee081dcd5aadbbd6e9aeb41/docs/features/summary-grouping/design.md#14-tasks-and-targets)'s target to match. Check whether today's narrower fitted group column recovers one; the app's
     goldens will show it.
7. **In the columns shape, the measure chip comes first and pushes the filters off-screen at text 2.0**
   ([design.md:353-354](https://github.com/DataRun-ye/data-run-mobile/blob/edc9d37158cb0dd24ee081dcd5aadbbd6e9aeb41/docs/features/summary-grouping/design.md?plain=1#L353-L354)) [M].
   - This breaks today's order, where the chips that leave records out come first ([form_summary_screen.dart:749-756](https://github.com/DataRun-ye/data-run-mobile/blob/b9a1b292922d4d1b733c3ef1bcf94929f5da738f/lib/features/form_summary/presentation/form_summary_screen.dart#L749-L756)).
   - **Change:** keep today's order: filters, then layout. Moot if the switch is deferred.
8. **The reason for a held-back balance is reachable only by long-press** ([design.md:268-270](https://github.com/DataRun-ye/data-run-mobile/blob/edc9d37158cb0dd24ee081dcd5aadbbd6e9aeb41/docs/features/summary-grouping/design.md?plain=1#L268-L270)) [M].
   - **Change:** whenever a cell is held back, in every shape, show one notice line, like today's older-versions
     notice.
9. **The `summaryBy` extension must not go through the resolver the records table shares.**
   - The records table reads values through `FormDataUtil.extractTemplateValue`, which calls `splitByOf` and
     `valueOf` ([data_submissions_dao.dart:550](https://github.com/DataRun-ye/data-run-mobile/blob/b9a1b292922d4d1b733c3ef1bcf94929f5da738f/lib/database/dao/data_submissions_dao.dart#L550); [form_data_util.dart:16](https://github.com/DataRun-ye/data-run-mobile/blob/b9a1b292922d4d1b733c3ef1bcf94929f5da738f/lib/core/data_instance/form_data_util.dart#L16), [37-48](https://github.com/DataRun-ye/data-run-mobile/blob/b9a1b292922d4d1b733c3ef1bcf94929f5da738f/lib/core/data_instance/form_data_util.dart#L37-L48), [100](https://github.com/DataRun-ye/data-run-mobile/blob/b9a1b292922d4d1b733c3ef1bcf94929f5da738f/lib/core/data_instance/form_data_util.dart#L100)) [M].
   - Widening `splitByOf` would put a repeat number split by an enclosing choice into the `''` choice, and the
     records table would show "—: sum" [R].
   - **Change:** in part 1, do the record-level split in [`summary_pass.dart`](https://github.com/DataRun-ye/data-run-mobile/blob/b9a1b292922d4d1b733c3ef1bcf94929f5da738f/lib/features/form_summary/application/summary_pass.dart) only, and limit "enclosing section" to
     record-level numbers. Repeat numbers split by inherited choices belong to part 2.
10. **A nesting depth of 3 has no task behind it, and does not hold at text 2.0** [M].
    - [T1-T7](https://github.com/DataRun-ye/data-run-mobile/blob/edc9d37158cb0dd24ee081dcd5aadbbd6e9aeb41/docs/features/summary-grouping/design.md#14-tasks-and-targets) need at most two keys.
    - At 2.0 with three keys, the first-level label truncates, child labels are clipped mid-word and the quantity
      column is cut.
    - Airtable's 3 is a product maximum, not advice; Notion offers one sub-group layer.
    - **Change:** cap part 1 at two keys.
11. **The columns shape can reach a table made only of «لا يُجمع»**, two taps from the default [M].
    - **Change:** offer a split number in the cells only when its choice is a key, or defer the switch (finding 1).

## Nits

- **Search with nesting:** say that header subtotals follow the kept units, as today's totals do
  ([form_summary.dart:319-322](https://github.com/DataRun-ye/data-run-mobile/blob/b9a1b292922d4d1b733c3ef1bcf94929f5da738f/lib/features/form_summary/application/form_summary.dart#L319-L322), [356-366](https://github.com/DataRun-ye/data-run-mobile/blob/b9a1b292922d4d1b733c3ef1bcf94929f5da738f/lib/features/form_summary/application/form_summary.dart#L356-L366)).
- **Sorting:**
  - Sorting at every level puts days out of order [M].
  - Sort the first level only, and keep key order inside.
- **Paging:** pages hold whole first-level groups. Then the «(تابع)» headers and folding while paged go away.
- **The 12-value check** runs on the kept units, so a filter change can flip the shape. Check against all units
  when the layout is set.
- **The kept layout:**
  - It is one snapshot in the prototype ([index.html:755](https://github.com/DataRun-ye/data-run-mobile/blob/edc9d37158cb0dd24ee081dcd5aadbbd6e9aeb41/docs/features/summary-grouping/prototype/index.html#L755)). Today the app keeps each part separately
    ([summary_preferences.dart:30-61](https://github.com/DataRun-ye/data-run-mobile/blob/b9a1b292922d4d1b733c3ef1bcf94929f5da738f/lib/features/form_summary/application/summary_preferences.dart#L30-L61)): keep only the changed parts.
  - Storing `unit` in part 1's kept layout is premature: "absent means records" is cheap to add later.
- **`over` values:**
  - Compare date-time values by the day, as `_fieldValue` does ([form_summary.dart:441-446](https://github.com/DataRun-ye/data-run-mobile/blob/b9a1b292922d4d1b733c3ef1bcf94929f5da738f/lib/features/form_summary/application/form_summary.dart#L441-L446)).
  - `over` cannot name the entry day. Allow its built-in id, or state the limit.
- **Design text that disagrees with the app or the prototype:**
  - The Power BI "never from headers" citation contradicts the line labels that open records; drop the [S].
  - [§4.3](https://github.com/DataRun-ye/data-run-mobile/blob/edc9d37158cb0dd24ee081dcd5aadbbd6e9aeb41/docs/features/summary-grouping/design.md#43-drill-down) says a nested line opens as a whole, while the prototype opens each split cell on its own units. [T4](https://github.com/DataRun-ye/data-run-mobile/blob/edc9d37158cb0dd24ee081dcd5aadbbd6e9aeb41/docs/features/summary-grouping/design.md#14-tasks-and-targets)
    needs the latter.
  - Keep today's room for the floating add button ([form_summary_screen.dart:287](https://github.com/DataRun-ye/data-run-mobile/blob/b9a1b292922d4d1b733c3ef1bcf94929f5da738f/lib/features/form_summary/presentation/form_summary_screen.dart#L287)). At text 2.0 the prototype's
    button covers the last line.
  - [design.md:69](https://github.com/DataRun-ye/data-run-mobile/blob/edc9d37158cb0dd24ee081dcd5aadbbd6e9aeb41/docs/features/summary-grouping/design.md?plain=1#L69) says "a choice of its repeat", but the code requires the same parent section
    ([form_data_util.dart:76](https://github.com/DataRun-ye/data-run-mobile/blob/b9a1b292922d4d1b733c3ef1bcf94929f5da738f/lib/core/data_instance/form_data_util.dart#L76)).
- **The `<meta name="claude:search">` tag** at [index.html:7](https://github.com/DataRun-ye/data-run-mobile/blob/edc9d37158cb0dd24ee081dcd5aadbbd6e9aeb41/docs/features/summary-grouping/prototype/index.html#L7) is tool metadata in a committed file: drop it.
- **"No production form carries it"** ([09 doc:424-425](https://github.com/DataRun-ye/data-run-mobile/blob/b9a1b292922d4d1b733c3ef1bcf94929f5da738f/docs/agent-context/09-production-boundaries-and-work-strategy.md?plain=1#L424-L425)) was written when the property was added ([ca92808c](https://github.com/DataRun-ye/data-run-mobile/commit/ca92808cd23afb06c339fb66dede6ad095de490c), 2026-12-20)
  and has not been re-measured. The configuration pass must check record-level numbers and enclosing choices.
- **The speed budget:**
  - 100 ms on the phone means about 10 ms on the laptop, and today's one-key grouping already takes up to 12 ms
    ([summary_volume_test.dart:188-190](https://github.com/DataRun-ye/data-run-mobile/blob/b9a1b292922d4d1b733c3ef1bcf94929f5da738f/test/features/form_summary/summary_volume_test.dart#L188-L190)).
  - Extend the volume test to two keys before building the key encoding.
- **Contrast:** all seven pairs were recomputed, and they match [M].

## Mechanisms: invented or established

| Mechanism | Verdict | Practice |
| --- | --- | --- |
| `summaryBy` kept and extended | Established in kind | Analysis Services ByAccount; Kimball's rule against adding facts of different meaning. Keep the meaning narrow (finding 5). |
| `summaryBalance` | Declaration established; hold-back invented | Kimball's semi-additive fact; dbt `non_additive_dimension`. The hold-back is not one of Analysis Services' semi-additive functions; its nearest relative is AggregateFunction `None`. |
| «لا يُجمع» | Intent established, rendering acceptable | Blank non-additive totals; Excel's "for empty cells show". Its reason must be visible (finding 8). |
| Columns switch, 12-value limit | Cross-tab established, limit invented | The measured fit is about 3 columns (finding 6). |
| Nesting depth 3 | Product cap, not advice | No task needs it (finding 10). |
| Layout kept per phone | Established | Today's app ([summary_preferences.dart:6-12](https://github.com/DataRun-ye/data-run-mobile/blob/b9a1b292922d4d1b733c3ef1bcf94929f5da738f/lib/features/form_summary/application/summary_preferences.dart#L6-L12)); Power BI's revert to the author's definition. |

The established practice for a balance over time is opening = FirstNonEmpty and closing = LastNonEmpty along time,
computed per entity and then summed. The hold-back is an invented but safe subset of it.

## Settings: read in part 1?

| Setting | Read in part 1 | Recommendation |
| --- | --- | --- |
| `summaryBalance` | yes | Build. |
| `summaryGroup` | yes, by the form's default view | Build, for the levels part 1 ships. Specify: two fields at one level, gaps, and whether `showInSummary` is required (today keys require it, [summary_layout.dart:116-118](https://github.com/DataRun-ye/data-run-mobile/blob/b9a1b292922d4d1b733c3ef1bcf94929f5da738f/lib/features/form_summary/application/summary_layout.dart#L116-L118)). |
| `summaryColumns` | only by the columns switch | Defer with the switch. |
| `summaryCount` | only in part 2 | Design it, don't build it. Rename it: it sets the grain, not a count; `summaryGrain` matches Kimball. |

## The design's questions

- **[Q1](https://github.com/DataRun-ye/data-run-mobile/blob/edc9d37158cb0dd24ee081dcd5aadbbd6e9aeb41/docs/features/summary-grouping/design.md#10-open-questions) is an engineering call.** Hold back in part 1, labelled invented and conservative.
  - In the by-day ledger, the first and last lines already carry the period's balance.
  - First/last has two traps: a place with no balance on the last day, and flows after the last balance record.
    In the prototype, day 6 has OUT but no closing.
  - Record first/last per place as the upgrade, triggered by per-place views over a period.
- **[Q2](https://github.com/DataRun-ye/data-run-mobile/blob/edc9d37158cb0dd24ee081dcd5aadbbd6e9aeb41/docs/features/summary-grouping/design.md#10-open-questions) is not a question for part 1.**
  - No part-1 task needs it.
  - The phone stores no form-level properties: the template tables have no properties column, and
    `toTemplateModel` passes none [M].
  - State the limit and drop the question.
- **[Q3](https://github.com/DataRun-ye/data-run-mobile/blob/edc9d37158cb0dd24ee081dcd5aadbbd6e9aeb41/docs/features/summary-grouping/design.md#10-open-questions) is an engineering naming decision.** A short study of established names and the glossary, then the owner's
  yes or no.

## Vocabulary

**Slips:**
- "unit" collides with org unit, and "grain" is used for the same idea.
- "choice" means both the field and its option.
- "layout", "view" and "shape" overlap.
- "row" is used for a table line, though rows are a repeat's.
- "time field" is used though `over` may be a select-one.
- "held back" is used for what is established as "non-additive".
- The additive counterpart of a balance (Kimball's "flow") is never named.
- The feature-folder rule (a CONTEXT.md glossary) is in [data-run-api's AGENTS.md](https://github.com/DataRun-ye/data-run-api/blob/26645b2ff674a7becac8e1a2cbad76abb933d9ee/AGENTS.md?plain=1#L51-L53), not [the mobile one](../../../../AGENTS.md) [M].

**[CONTEXT.md](../CONTEXT.md) must define:**
- grain; record; row (repeat) vs line (table);
- key, built-in keys and field keys; level; split columns;
- measure kinds; subtotal; header line; totals line;
- non-additive, «لا يُجمع», balance, flow and `over`;
- view; the form's default; kept; reset; drill-down and path;
- value filter vs state filter; choice field vs option; inherited key;
- scope (this phone's records);
- each property, with the part that reads it.
