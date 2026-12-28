# Summary grouping

Status: DRAFT, designed 2026-12-29, not tried out. It designs grouping by several keys in a form's summary, like a
pivot table that stays usable on a phone, and a way for a form to stop totals that mean nothing (a stock balance added
across days, quantities added across movement types). It has been through context and tasks, flows and states,
pattern research, three concepts compared, a rule sheet and a prototype. Next come the try-out with the owner and the
spec with acceptance criteria.

The owner decided on 2026-12-29 to design once, for a record's own fields and for the fields inside a repeat, and to
build it in two parts:

| Part | Built |
| --- | --- |
| 1. A record's own fields: several keys, columns for the last key, totals held back where adding means nothing | in the app release right after the continuous scan flow |
| 2. Rows: the summary counts the rows of one repeat, each row inheriting its record's fields | with row-model step 3, when the phone has row tables ([row-model target](https://github.com/DataRun-ye/data-run-mobile/blob/514062901a9d5fb574f8880058ece363c116f573/docs/features/repeats/research/2026-12-28-row-model-target.md#2-the-path)) |

Part 2 adds a unit value, key sources and a drill target to part 1; it adds no other concept
([design.md, section 9](design.md#9-the-two-parts)).

## Files

| File | Role |
| --- | --- |
| [design.md](design.md) | The design: words; what the summary does today; tasks; three concepts compared and the recommendation; the model (unit, keys, measures, `summaryBy` kept and extended, `summaryBalance`†); every state; defaults, keeping and reset; scope of the data; volumes and the test plan; the visual rule sheet; the two parts; open questions. |
| [research/2026-12-29-grouping-patterns.md](research/2026-12-29-grouping-patterns.md) | How spreadsheets on phones, database apps, Power BI on phones and data-warehouse practice group, total and drill, with sources. |
| [prototype/index.html](prototype/index.html) | A clickable prototype of the recommended concept: 360 dp, Arabic right to left, invented values, no network. It holds the movement form (part 1) and a receipt form counted by barcode readings (part 2, marked as after step 3). To try it on a phone, open the file in the phone's browser. On a wide screen the simulator panel, with the guided tour, sits beside the phone; on a phone it is under it. To open one state directly, add `?demo=` and a state name from the end of its script, e.g. `?demo=nested&theme=dark&ts=2`. |

Research is evidence, not authority. The names marked † in [design.md](design.md#0-words) wait for the owner's choice
(question Q3); the copy marked ‡ waits for operations to confirm it.
