# Summary grouping

Status: DRAFT, designed 2026-12-29, revised the same day after an
[independent review](research/2026-12-29-design-review.md), and revised again after [a check of that revision](research/2026-12-29-design-check.md); not tried
out. It designs a form's summary grouped by up to
two keys, in a way that stays usable on a phone. It also adds a generic setting that keeps a number from being added
across a field where its sum means nothing, such as a stock count added across days. It has been through context and
tasks, pattern research, two concepts compared on the same tasks, the model, flows and states, a comparison with the
common patterns, a heuristics pass at 360 dp, a rule sheet and a prototype. The owner confirmed the names and tried the prototype on 2026-12-29; real use across forms is the
judgement. Next comes the build, with [the design's test plan](design.md#82-test-plan-in-plain-words) as its acceptance criteria. The form's default grouping also needs the
form version to carry properties on the server and the phone ([design.md, section 10](design.md#10-the-two-parts)).

The owner decided on 2026-12-29 to design once, for a record's own fields and for the rows of a repeat, and to build
it in two parts:

| Part | Built |
| --- | --- |
| 1. A record's own fields: one key, or two with subtotals; a record-level number split by its choice field; a number not added across named fields | in the app release after the continuous scan flow |
| 2. Rows: the summary counts the rows of one repeat, each row inheriting its record's keys | with row-model step 3, when the phone has row tables ([row-model target](https://github.com/DataRun-ye/data-run-mobile/blob/514062901a9d5fb574f8880058ece363c116f573/docs/features/repeats/research/2026-12-28-row-model-target.md#2-the-path)) |

Part 2 adds a grain, key sources and a drill target to part 1; it adds no other concept
([design.md, section 10](design.md#10-the-two-parts)). Stock rules (balances, missing reports, first or last counts)
are not in the summary: they belong to the core's movement model. A missing report lowers a total and a report typed
twice raises it, and the drill-down shows which records are there; the design states this as a known limit. The 9
live forms that split a repeat number with `summaryBy` show exactly what they show today.

## Files

| File | Role |
| --- | --- |
| [CONTEXT.md](CONTEXT.md) | The glossary: one word per idea (grain, record, row and line; key and level; choice field and option; not added across, held back and not counted; fail safe; the cut column and the thumb; view; the grouped table and the cross-tab). The feature's docs and code use these words. |
| [design.md](design.md) | The design: screen copy; what the summary does today, `summaryBy`'s live use included; tasks and targets; the concepts compared, with the fit measured at 360 dp portrait and 640 and 740 dp landscape, and the recommendation; the model (grain, keys and levels, `summaryBy` extended, `summaryNotAddedAcross`†, the fail safe, older versions, the notice lines, the known limit, what was rejected, what the configuration pass checks); flows and states, the overflow cues included; the common patterns each control follows and the departures; defaults (`summaryGroupBy`† on the form version), keeping and reset; scope of the data; volumes and the test plan; the visual rule sheet; the two parts, with what the form-level list costs; the names to confirm; the cross-tab, designed and deferred. |
| [research/2026-12-29-grouping-patterns.md](research/2026-12-29-grouping-patterns.md) | How spreadsheets on phones, database apps, Power BI on phones, data-warehouse practice, Material and WCAG group, total, fold, sort, drill and show a scroll, with sources. |
| [research/2026-12-29-design-review.md](research/2026-12-29-design-review.md) | The independent review of the first draft, whose findings the first revision applied. |
| [research/2026-12-29-design-check.md](research/2026-12-29-design-check.md) | The independent check of the first revision, whose findings the second revision applied. |
| [prototype/index.html](prototype/index.html) | A clickable prototype of the recommended concept: 360 dp, Arabic right to left, invented values, no network. See below. |

## The prototype

Open the file in a browser, with the browser's zoom at 100 %: the columns are sized in CSS pixels, one to a dp, and
another zoom changes what fits. On a wide screen the simulator panel, with the guided tour, sits beside the phone. To
try it on a phone, open it in the phone's browser: the phone frame fills the screen, the page scrolls past the table
to the panel, and a slim bar at the bottom holds the tour's step (a tap shows all of it), back, next and the text size.

- **What the phone shows is part 1 only:** the movement form grouped by day, its quantity split into IN and OUT, its
  counts in a field of their own split into opening and closing and not added across the day. The sheet adds a level
  with «إضافة مستوى».
- **Marked as not part 1:** the receipt form counted by its barcode readings (part 2, marked «بعد الخطوة 3»), and the
  cross-tab, reachable only from the simulator panel and marked «لاحقاً».
- **Wider than the screen:** in every state the table overflows, a column is cut at the edge and the thumb shows under
  the table. **Landscape:** on a phone, turn the phone itself; the app locks no orientation. On a computer, the panel's
  «أفقي 640» and «أفقي 740» turn the frame.
- **Simulator switches:** the known limit (one closing count not yet typed), the loading state, the theme, the text
  size and the orientation.
- **One state directly:** add `?demo=` and a state name, with `theme`, `ts` and `land` if wanted, e.g.
  `?demo=then-by&theme=dark&ts=2` or `?demo=default&land=740`. The states: `default`, `landscape`, `totals-tip`,
  `drill`, `sheet`, `then-pick`, `then-by`, `nested-folded`, `team`, `place`, `filtered`, `missing`, `missing-drill`,
  `empty`, `loading`, `later`, `later-count`, `rows`, `rows-sheet`, `rows-drill`, `rows-records`.
- **Fonts:** its columns are sized by the app's width rule, in the fonts the browser has. The measured fit ([design
  section 2.3](design.md#23-measured-fit-m)) used Roboto for the numbers and Noto Naskh Arabic for the Arabic, as a phone draws them; a computer
  without Roboto draws the digits in Noto Naskh Arabic, and its widths differ a little.

Research is evidence, not authority. The names marked † in [design.md](design.md#11-names-to-confirm) were confirmed
by the owner on 2026-12-29; the copy marked ‡ waits for operations to confirm it.
