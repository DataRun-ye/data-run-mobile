# Summary grouping

Status: DRAFT, designed 2026-12-29 and revised the same day after an
[independent review](research/2026-12-29-design-review.md); not tried out. It designs a form's summary grouped by up to
two keys, in a way that stays usable on a phone. It also adds a generic setting that keeps a number from being added
across a field where its sum means nothing, such as a stock count added across days. It has been through context and
tasks, pattern research, two concepts compared on the same tasks, the model, flows and states, a comparison with the
common patterns, a heuristics pass at 360 dp, a rule sheet and a prototype. Next come the try-out with the owner, the
owner's yes or no on the names, and the spec with acceptance criteria.

The owner decided on 2026-12-29 to design once, for a record's own fields and for the rows of a repeat, and to build
it in two parts:

| Part | Built |
| --- | --- |
| 1. A record's own fields: one key, or two with subtotals; a record-level number split by its choice field; a number not added across named fields | in the app release after the continuous scan flow |
| 2. Rows: the summary counts the rows of one repeat, each row inheriting its record's keys | with row-model step 3, when the phone has row tables ([row-model target](https://github.com/DataRun-ye/data-run-mobile/blob/514062901a9d5fb574f8880058ece363c116f573/docs/features/repeats/research/2026-12-28-row-model-target.md#2-the-path)) |

Part 2 adds a grain, key sources and a drill target to part 1; it adds no other concept
([design.md, section 10](design.md#10-the-two-parts)). Stock rules (balances, missing reports, first or last counts)
are not in the summary: they belong to the core's movement model. A missing report lowers a total, and the drill-down
shows which records are there; the design states this as a known limit.

## Files

| File | Role |
| --- | --- |
| [CONTEXT.md](CONTEXT.md) | The glossary: one word per idea (grain, record, row and line; key and level; choice field and option; not added across and held back; view). The feature's docs and code use these words. |
| [design.md](design.md) | The design: screen copy; what the summary does today; tasks and targets; the concepts compared, with the fit measured at 360 dp, and the recommendation; the model (grain, keys and levels, `summaryBy` extended, `summaryNonAdditive`†, older versions, the notice line, the known limit, what was rejected); flows and states; the common patterns each control follows and the departures; defaults, keeping and reset; scope of the data; volumes and the test plan; the visual rule sheet; the two parts; the names to confirm; the columns view, designed and deferred. |
| [research/2026-12-29-grouping-patterns.md](research/2026-12-29-grouping-patterns.md) | How spreadsheets on phones, database apps, Power BI on phones, data-warehouse practice and Material group, total, fold, sort and drill, with sources. |
| [research/2026-12-29-design-review.md](research/2026-12-29-design-review.md) | The independent review of the first draft, whose findings the revision applied. |
| [prototype/index.html](prototype/index.html) | A clickable prototype of the recommended concept: 360 dp, Arabic right to left, invented values, no network. See below. |

## The prototype

Open the file in a browser; to try it on a phone, open it in the phone's browser. On a wide screen the simulator
panel, with the guided tour, sits beside the phone; on a phone it is under it.

- **What the phone shows is part 1 only:** the movement form grouped by day, its quantity split into IN and OUT, its
  counts in a field of their own split into opening and closing and not added across the day. The sheet adds a level
  with «إضافة مستوى».
- **Marked as not part 1:** the receipt form counted by its barcode readings (part 2, marked «بعد الخطوة 3»), and the
  columns view, reachable only from the simulator panel and marked «لاحقاً».
- **Simulator switches:** the known limit (one closing count not yet typed), the loading state, the theme and the text
  size.
- **One state directly:** add `?demo=` and a state name, with `theme` and `ts` if wanted, e.g.
  `?demo=then-by&theme=dark&ts=2`. The states: `default`, `totals-tip`, `drill`, `sheet`, `then-pick`, `then-by`,
  `nested-folded`, `team`, `place`, `filtered`, `missing`, `missing-drill`, `empty`, `loading`, `later`, `later-count`,
  `rows`, `rows-sheet`, `rows-drill`, `rows-records`.
- Its columns are sized by the app's width rule, in the fonts a phone draws (Roboto, and Noto Naskh Arabic for Arabic)
  when the machine has them.

Research is evidence, not authority. The names marked † in [design.md](design.md#11-names-to-confirm) wait for the
owner's yes or no; the copy marked ‡ waits for operations to confirm it.
