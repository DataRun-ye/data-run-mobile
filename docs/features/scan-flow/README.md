# Scan flow

Status: DRAFT, designed 2026-12-28, not tried out. This is subject 1 of
[data-run-mobile#38](https://github.com/DataRun-ye/data-run-mobile/issues/38), the receipt scan flow of the
scanned-code field. It has been through steps 1-6 of that issue's process: context and tasks, flows and states,
pattern research, concepts, a rule sheet and a prototype. Next come the try-out with the owner (step 7) and the spec
with acceptance criteria (step 8).

The design serves the scanned-code data design in data-run-api, whose direction the owner accepted on 2026-12-28:
[spec.md](https://github.com/DataRun-ye/data-run-api/blob/b19cc7174ad8e838ee87d3af4131e213d76e9a8a/docs/features/scanned-code/spec.md),
its [glossary](https://github.com/DataRun-ye/data-run-api/blob/b19cc7174ad8e838ee87d3af4131e213d76e9a8a/docs/features/scanned-code/CONTEXT.md),
and [what the field does today](https://github.com/DataRun-ye/data-run-api/blob/b19cc7174ad8e838ee87d3af4131e213d76e9a8a/docs/features/scanned-code/research/2026-12-28-current-state.md).

| Part | Built by |
| --- | --- |
| Release A pieces: refusal reasons, hints, typed entry, the field's text, row text | [data-run-mobile#39](https://github.com/DataRun-ye/data-run-mobile/issues/39), inside today's per-row flow |
| The continuous scan flow | the release after [#39](https://github.com/DataRun-ye/data-run-mobile/issues/39); its build issue is opened once the spec is written |

## Files

| File | Role |
| --- | --- |
| [design.md](design.md) | The design: words; Release A pieces with their Arabic copy; tasks and targets; every state; three concepts compared, and the recommendation; the visual rule sheet; open questions. |
| [research/2026-12-28-scanning-ux-patterns.md](research/2026-12-28-scanning-ux-patterns.md) | How SparkScan, MatrixScan Count, Label Capture, the D365 warehouse app, Odoo Barcode and Material 3 handle this task, with sources. |
| [prototype/index.html](prototype/index.html) | A clickable prototype of the recommended concept: 360 dp, Arabic right to left, invented values, no network. To try it on a phone, open the file in the phone's browser. On a wide screen the simulator panel sits beside the phone; on a phone it is under it. To open one state directly, add `?demo=` and a state name from the end of its script, e.g. `?demo=sheet&theme=dark&ts=2`. |

Research is evidence, not authority. The words marked † in [design.md](design.md#0-words) wait for operations to
confirm them.
