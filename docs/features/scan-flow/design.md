# Scan flow: design

Status: DRAFT, 2026-12-28. Tried out by the owner on the prototype, 2026-12-29. **The owner skipped Release A on
2026-12-29: the first release ships the full flow (part 2).** Part 1's pieces are built as its components; their
single-field flow serves a scanned-code field outside a repeat and a re-scan from the row editor. Steps 1-6 of
[data-run-mobile#38](https://github.com/DataRun-ye/data-run-mobile/issues/38), first subject. Step 7 (the try-out) and
step 8 (the spec with acceptance criteria) come next.

It designs for the [scanned-code data design](https://github.com/DataRun-ye/data-run-api/blob/b19cc7174ad8e838ee87d3af4131e213d76e9a8a/docs/features/scanned-code/spec.md)
and uses its [glossary](https://github.com/DataRun-ye/data-run-api/blob/b19cc7174ad8e838ee87d3af4131e213d76e9a8a/docs/features/scanned-code/CONTEXT.md).
The pieces in part 1 are built by [data-run-mobile#39](https://github.com/DataRun-ye/data-run-mobile/issues/39). Part 2
is the flow for the release after it.

Labels: **[S]** a source says it ([pattern research](research/2026-12-28-scanning-ux-patterns.md), or the scanned-code
research), **[M]** measured, **[R]** the designer's reasoning.

## 0. Words

Each thing has one Arabic word. The copy below uses only these. Words marked † are proposed and need confirming with
operations, as the [glossary](https://github.com/DataRun-ye/data-run-api/blob/b19cc7174ad8e838ee87d3af4131e213d76e9a8a/docs/features/scanned-code/CONTEXT.md)
asks.

| Thing | Arabic | Why |
| --- | --- | --- |
| Label (everything on one sticker) | ملصق | It is what the user points at. |
| One printed symbol | باركود (two: الباركودان) | The app's word ([intl_ar.arb:186-187](https://github.com/DataRun-ye/data-run-mobile/blob/b9a1b292922d4d1b733c3ef1bcf94929f5da738f/lib/l10n/intl_ar.arb#L186-L187)). |
| The code, scanned or typed | الرمز | The field's hint already says «امسح الرمز» ([intl_ar.arb:377](https://github.com/DataRun-ye/data-run-mobile/blob/b9a1b292922d4d1b733c3ef1bcf94929f5da738f/lib/l10n/intl_ar.arb#L377)). |
| Bale | بندل, plural بنادل† | The form's word («بندل 50 ناموسية»). |
| A bale's SSCC `(00)` | رقم البندل | Plain words. "SSCC" never shows. |
| Net | ناموسية, plural ناموسيات | |
| Loose net | ناموسية منفردة† | |
| Batch `(10)` | تشغيلة | The app's «رقم التشغيلة». |
| Production date `(11)` | تاريخ الإنتاج | The app writes «الانتاج»; the hamza is fixed here. |
| Nets in a row | العدد | Nets are counted. The details table's «الكمية» goes along with that table ([1.4](#14-accepted-no-accept-screen-proposed-addition)). |
| Entry method values | ممسوح / مكتوب | One adjective for the row mark and the field's two options. |
| Duplicate | مكرر | |

Buttons use the verbal noun (مصدر), as most of the app's buttons do («حفظ», «حذف», «نقل», «إضافة»), and never carry a
pronoun suffix. «مسح» on its own also means "wipe" or "erase", so the scan button always says what it scans:
«مسح الباركود».

**Counts beside a level word.** The level words come from the form ([Q1](#3-questions-settled)), one singular form per language. So no text puts a
number before a level word, which would need Arabic agreement («بندلان», «3 بنادل», «12 بندلًا»). A count follows a label
and a colon: «بندل: 12 · ناموسية: 7 · المجموع: 607», and a row's count reads «العدد: 50». Tiles and column headings use
the singular word as a heading. App-owned words with numbers («الصف 3», «يوم 2») stay as they are. The prototype follows this rule,
and a switch in its panel shows the counter with and without an expected count ([Q2](#3-questions-settled)).

## 1. The pieces, and the single-field flow

> Release A, which would have shipped this part alone inside today's row-by-row flow, was skipped by the owner on
> 2026-12-29. These pieces are built first as the full flow's components. Where this part says "Release A", read **the
> single-field flow**: a scanned-code field outside a repeat, or a re-scan from the row editor, where accepting a label
> closes the camera.

These ship first, inside today's flow, where each row is added in the row editor and the camera opens for one row
([repeat_table.widget.dart:295-317](https://github.com/DataRun-ye/data-run-mobile/blob/b9a1b292922d4d1b733c3ef1bcf94929f5da738f/lib/features/form_submission/presentation/section/repeat_table.widget.dart#L295-L317),
[reactive_code_scan_field.dart:49-68](https://github.com/DataRun-ye/data-run-mobile/blob/b9a1b292922d4d1b733c3ef1bcf94929f5da738f/lib/features/form_submission/presentation/field/code_scanner/reactive_code_scan_field.dart#L49-L68)).
They are written so that part 2 reuses them unchanged: the same messages, typed entry and row text.

### 1.1 Where they appear

| Surface | Today | Release A |
| --- | --- | --- |
| Camera screen ([barcode_scanner_widget.dart](https://github.com/DataRun-ye/data-run-mobile/blob/b9a1b292922d4d1b733c3ef1bcf94929f5da738f/lib/features/form_submission/presentation/field/code_scanner/barcode_scanner_widget.dart)) | Title «قارئ باركود». 200 × 200 square window ([:126-131](https://github.com/DataRun-ye/data-run-mobile/blob/b9a1b292922d4d1b733c3ef1bcf94929f5da738f/lib/features/form_submission/presentation/field/code_scanner/barcode_scanner_widget.dart#L126-L131)). A red banner «باركود غير صالح!» for 2 s near the bottom ([:159-173](https://github.com/DataRun-ye/data-run-mobile/blob/b9a1b292922d4d1b733c3ef1bcf94929f5da738f/lib/features/form_submission/presentation/field/code_scanner/barcode_scanner_widget.dart#L159-L173)). Torch and switch-camera icons ([:174-189](https://github.com/DataRun-ye/data-run-mobile/blob/b9a1b292922d4d1b733c3ef1bcf94929f5da738f/lib/features/form_submission/presentation/field/code_scanner/barcode_scanner_widget.dart#L174-L189)). | Title «مسح الملصق», with the torch as the bar's action. A wide frame. A message strip right under the frame, where the eyes are. A bottom bar with «كتابة الرمز». |
| Accept screen ([scanned_items_table.dart:18-38](https://github.com/DataRun-ye/data-run-mobile/blob/b9a1b292922d4d1b733c3ef1bcf94929f5da738f/lib/features/form_submission/presentation/field/code_scanner/scanned_items_table.dart#L18-L38)) | A table of GTIN, batch, serial, date and count, with «قبول» and «إعادة مسح». | Removed (1.4). |
| The field in the row editor ([reactive_code_scan_field.dart:69-89](https://github.com/DataRun-ye/data-run-mobile/blob/b9a1b292922d4d1b733c3ef1bcf94929f5da738f/lib/features/form_submission/presentation/field/code_scanner/reactive_code_scan_field.dart#L69-L89)) | The raw camera value, e.g. `]C1001…`. | What was read, in two lines, and «كتابة الرمز» under it (1.6). |
| The repeat table cell ([repeat_table_rows_source.dart:257-271](https://github.com/DataRun-ye/data-run-mobile/blob/b9a1b292922d4d1b733c3ef1bcf94929f5da738f/lib/features/form_submission/presentation/section/repeat_table_rows_source.dart#L257-L271)) | A scanner icon and the first 10 characters, the same on every bale. | «بندل …8274», with a typed row's mark (1.7). |

### 1.2 Refusals and failures

Every refusal says what happened, then what to do. The camera keeps scanning under a refusal: the strip stays 3 s, or
until a different code is read. One code's message repeats at most once every 5 s while that code stays in view
[S: SparkScan's short error pause lets users keep scanning; R]. Signals: **refused** = one low tone (about 300 Hz,
250 ms) and one long vibration (Android `REJECT`); **duplicate** = two short low tones and two short pulses. Neither
plays on a muted phone [S], so the colour, icon and words carry the meaning on their own.

| # | State | When (the check that fails) | Arabic: title · body · action | English gloss | Strip |
| --- | --- | --- | --- | --- | --- |
| R1 | Wrong product | The label is valid, but its GTIN is not in the field's `products`. | **صنف آخر** · ليس من أصناف هذه الاستمارة. ضعه جانبًا. | Another product · Not one of this form's products. Set it aside. | error, ✕ |
| R2 | Not a bale or net | A GS1 code whose level the field does not accept: a GTIN without a serial, a code with no `(00)`/`(01)`, an AI the field does not know; or a non-GS1 barcode alone in the frame for 2 s. | **ليس ملصق بندل أو ناموسية** · وجّه الكاميرا إلى ملصق بندل أو ناموسية. | Not a bale or net label · Point the camera at a bale's or a net's label. | error, ✕ |
| R2a | The same, when the field accepts one level | E.g. `accepts: [bale]` and a net is read. | **ليس ملصق بندل** · المقبول في هذه الاستمارة: بندل. | Not a bale label · Accepted in this form: bale. | error, ✕ |
| R3 | A check digit failed (scanned) | The engine rejects a check digit. | **تعذّرت قراءة الملصق** · جرّب مرة أخرى، أو اكتب الرمز. · [كتابة الرمز] | The label could not be read · Try again, or type the code. | error, ✕ |
| R3t | A check digit failed (typed) | At the last digit of a typed number. | Under the field: في الرقم خطأ. قارنه بالمطبوع رقمًا رقمًا. | The number has a mistake. Compare it with the print, digit by digit. | field error |
| R4 | Bale label incomplete: no `(00)` | The content barcode `(02)…(37)` has been in the frame for 3 s with no bale number. Before 3 s this is hint H1, not a refusal. | **لم يُقرأ رقم البندل** · اجعل الباركودين معًا داخل الإطار، أو اكتب الرمز. · [كتابة الرمز] | The bale number was not read · Get both barcodes inside the frame, or type the code. | neutral, no sound |
| R4b | Bale label incomplete: no count | Only the bale number has been in the frame for 3 s. | **لم يُقرأ عدد البندل** · اجعل الباركودين معًا داخل الإطار، أو اكتب العدد. · [كتابة العدد] | The bale's count was not read · Get both barcodes inside the frame, or type the count. | neutral, no sound |
| R5 | Not readable | The engine cannot parse a code that carries the GS1 marker (a damaged or partial read). | Same words as R3: the user's next step is the same. | | error, ✕ |
| R6 | Duplicate in this record | The label's identity is already in another row of the open record ([2.5](#25-how-the-flow-meets-the-record-rules-from-the-repeat-study)). Re-scanning the row's own code is not a duplicate. | **مكرر** · هذا الملصق مُضاف من قبل في الصف 3. | Duplicate · This label is already in row 3. | duplicate, ↻ |
| R7a | The reader failed to load | The GS1 engine did not load ([#39](https://github.com/DataRun-ye/data-run-mobile/issues/39), Verify). Typed entry reads a code with the same engine, so it fails too [M: [`typed_entry_dialog.dart`](https://github.com/DataRun-ye/data-run-mobile/blob/e22ccd220c1c7a86fe16b88d0530f9726471c81a/lib/features/scanned_code/presentation/typed_entry_dialog.dart)]. | **تعذّر تشغيل القارئ** · المسح وكتابة الرمز غير متاحين على هذا الهاتف. أبلغ مسؤول النظام. · no action | The reader could not start · Scanning and typing a code are unavailable on this phone. Tell your system administrator. | full panel |
| R7b | No camera permission | `permissionDenied`. | **لم يُسمح بالكاميرا** · اسمح للتطبيق باستخدام الكاميرا من الإعدادات، أو اكتب الرمز. · [فتح الإعدادات] [كتابة الرمز] | Camera not allowed · Allow the app to use the camera in Settings, or type the code. | full panel |
| R7c | Camera unavailable | `unsupported`, `controllerUninitialized`, or any other camera error. | **الكاميرا غير متاحة** · أغلق أي تطبيق يستخدمها ثم أعد المحاولة، أو اكتب الرمز. · [إعادة المحاولة] [كتابة الرمز] | Camera unavailable · Close any app using it and try again, or type the code. | full panel |

Notes:

- R1-R6 keep the user on the scanner. R7b and R7c replace the camera with a panel whose primary action is typed entry, so
  failing hardware never blocks the work. R7a cannot offer it: typed entry reads the code with the engine that failed. R7 replaces today's «المتحكم غير جاهز.» and «خطأ غير محدد»
  ([scanner_error_widget.dart:14-24](https://github.com/DataRun-ye/data-run-mobile/blob/b9a1b292922d4d1b733c3ef1bcf94929f5da738f/lib/features/form_submission/presentation/field/code_scanner/scanner_error_widget.dart#L14-L24)).
- The words never name GTIN, AI, SSCC or check digits. The only GS1 marks shown are the bracketed AIs in typed entry,
  because they are printed on the label.
- R1 and R2 do not say "invalid": the label is fine, it just does not belong here.
- Bale and net words come from the field's level labels ([Q1](#3-questions-settled), settled). The examples use «بندل» and «ناموسية».
  Messages stay correct for any noun: «هذا الملصق مُضاف» agrees with «الملصق», never with the level's word.
- **R8, duplicate in another record on this phone:** **مكرر** · مُضاف من قبل في سجل آخر على هذا الهاتف (يوم 2).
  ("Already in another record on this phone (day 2).") It has the duplicate's signal and strip. [#39](https://github.com/DataRun-ye/data-run-mobile/issues/39)'s scope held this
  check back for the repeat-model research. That research has now finished: the phone's other records are read once per
  scan session and kept in memory, at 0.1-20 ms on the laptop
  ([repeat study, rule 2](https://github.com/DataRun-ye/data-run-mobile/blob/4ff6b6f5790961ec8838e0983d323df16346a84b/docs/features/repeats/research/2026-12-28-repeat-model-options.md#rules-for-the-scanned-code-work-now-so-the-options-stay-open)).
  So R8 can ship with Release A if [#39](https://github.com/DataRun-ye/data-run-mobile/issues/39) takes it in; the copy does not change. It covers the activity, per movement kind
  ([spec D5](https://github.com/DataRun-ye/data-run-api/blob/b19cc7174ad8e838ee87d3af4131e213d76e9a8a/docs/features/scanned-code/spec.md#decisions)).

### 1.3 Hints while reading

Hints are not events. They have no sound and no vibration, appear in a neutral pill under the frame, and leave as soon
as their cause does [S: Label Capture gives feedback only once a label is complete].

| # | When | Arabic | English gloss |
| --- | --- | --- | --- |
| H0 | Nothing in view (the resting text under the frame) | وجّه الكاميرا إلى الملصق | Point the camera at the label |
| H1 | One barcode of a bale label in the frame, the other not | اجعل الباركودين معًا داخل الإطار | Get both barcodes inside the frame |
| H2 | Two bale numbers in the frame at once | يظهر أكثر من ملصق. قرّب الكاميرا من ملصق واحد. | More than one label shows. Bring the camera closer to one label. |
| H3 | Nothing read for 8 s while the camera runs | لا يُقرأ الملصق؟ جرّب الإضاءة، أو اكتب الرمز. | Label not reading? Try the light, or type the code. |

H1 does not say "closer" or "farther": both can be the cause [R]. If the long content barcode is too small to read,
moving closer helps. If part of the label is outside the frame, moving back helps. The frame's shape shows what fits.
After 3 s, H1 becomes R4 or R4b, which add a way out.

### 1.4 Accepted: no accept screen (proposed addition)

Today a good read stops the camera and shows a details table with «قبول» and «إعادة مسح»
([barcode_scanner_widget.dart:52-60](https://github.com/DataRun-ye/data-run-mobile/blob/b9a1b292922d4d1b733c3ef1bcf94929f5da738f/lib/features/form_submission/presentation/field/code_scanner/barcode_scanner_widget.dart#L52-L60)).
Proposed: once a whole label passes every check, the frame flashes its border in the accept colour (300 ms), one
short high tone plays (about 1.5 kHz, 80 ms) with a short vibration (`CONFIRM`), and the screen closes by itself. The
row editor then shows what was read ([1.6](#16-the-field-in-the-row-editor)), and the user still saves the row. That is the check the accept screen gave,
without a tap [S: D365 receiving adds items "without having to make a confirmation at each step"]. It saves one tap per
label, plus one per mistaken read.

[#39](https://github.com/DataRun-ye/data-run-mobile/issues/39)'s scope does not list it. It is here because it is the largest gain Release A can make inside today's flow. If the
owner keeps the accept screen, the rest of part 1 is unchanged.

### 1.5 Typed entry

**How it is reached:** the camera screen's bottom bar, «كتابة الرمز»; a text button under the empty or filled field in
the row editor; R3, R4 and R7; and R4b's «كتابة العدد», which opens it with the bale number already filled from the
scan.

**The input** is a full-screen dialog [S: Material 3 uses one for a task with several inputs on a phone; R: the
keyboard leaves no room for a sheet at text 2.0 on 360 dp].

- Top bar: close (✕), title «كتابة الرمز», and the primary action at the end: «استخدام الرمز» in Release A (it fills
  the field, and the row is still saved after) or «إضافة» in part 2 (it adds the row).
- Choice: a segmented button «بندل | ناموسية». It shows only when the field accepts both, and starts on the level last
  accepted in this record (bale if none).
- One text box per printed element, labelled with what the user sees on the label, so they copy and never translate:

| Level | Box | Keyboard | Required | Inline feedback |
| --- | --- | --- | --- | --- |
| Bale | **رقم البندل**, helper «الأرقام بعد (00)، 18 رقمًا» | numbers | yes | a counter «12 من 18»; at 18: ✓ «الرقم سليم», or R3t, or R6 |
| Bale | **العدد**, helper «المطبوع بعد (37)، أو ما عددته» | numbers | yes | a whole number |
| Net | **رقم الصنف**, helper «الأرقام بعد (01)، 14 رقمًا» | numbers | yes | a counter; at 14: ✓, R3t, or R1 under the box |
| Net | **الرقم التسلسلي**, helper «بعد (21)» | text, upper case | yes | R6 when complete and already in the record |
| Net | **التشغيلة**, helper «بعد (10)، اختياري» | text, upper case | no | |
| Net | **تاريخ الإنتاج**, helper «بعد (11)، 6 أرقام، اختياري» | numbers | no | shows the month it means: «12/2025» |

- All boxes are left to right and shown in a monospace style, with the digits grouped as the label prints them
  (display only).
- The primary action stays enabled. Pressing it with something missing or wrong moves focus to the first problem and
  shows its message. A disabled button would not say why.
- The app builds the element string from the boxes, e.g. `(00)069733253918768274`, and runs it through the same parser
  and checks as a scan ([spec, item 5](https://github.com/DataRun-ye/data-run-api/blob/b19cc7174ad8e838ee87d3af4131e213d76e9a8a/docs/features/scanned-code/spec.md#what-practice-settles)).
  A typed bale carries `(00)` only: `(37)` is valid only with `(02)`, so the count goes to the row's count field. The
  row's entry method is «مكتوب».
- **Feedback:** on success, the same accept signal as a scan, then the dialog closes. Release A returns to the row
  editor with the field filled. Part 2 returns to the scan screen with the accepted strip, marked typed.

### 1.6 The field in the row editor

| State | Line 1 (titleMedium, onSurface) | Line 2 (bodyMedium, onSurfaceVariant) | Under the field |
| --- | --- | --- | --- |
| Empty | Hint «اضغط لمسح الملصق», with the scanner icon | | text button «كتابة الرمز» |
| Bale, scanned | «بندل …8274» | «العدد: 50 · تشغيلة YE522545 · إنتاج 12/2025» | «كتابة الرمز» |
| Net, scanned | «ناموسية …61AD7» | «تشغيلة YE522545 · إنتاج 12/2025» | «كتابة الرمز» |
| Typed | the keyboard icon in place of the scanner icon | «مكتوب · …» first | «كتابة الرمز» |

A tap on the field opens the camera to scan again, as today. When the row's count field is filled from the code, it
gets a helper line: «من الملصق: 50» while it matches, and «على الملصق: 50» in the tertiary colour once it is changed, as
for an opened bale.

### 1.7 How a row reads in the repeat table

- **The code cell:** the level word, then the tail of the code: «بندل …8274», «ناموسية …61AD7». The tail is the last 4
  digits of a bale number, or the last 5 characters of a net's serial. If two rows of the record share a tail, both
  show more characters until they differ. The full code stays in the data.
- **The count:** when the row has its own count field, that column shows the number. When it has none, the cell adds the
  label's count: «بندل …8274 · العدد: 50».
- **A typed row's mark:** the cell's leading icon is the keyboard (`Icons.keyboard`) in place of the scanner icon it
  shows today ([:261](https://github.com/DataRun-ye/data-run-mobile/blob/b9a1b292922d4d1b733c3ef1bcf94929f5da738f/lib/features/form_submission/presentation/section/repeat_table_rows_source.dart#L261)).
  The screen reader says «مكتوب». The entry-method column, if the form shows it, spells it out.
- **Dates:** the table shows none. Wherever a date shows ([1.6](#16-the-field-in-the-row-editor), part 2's row sheet), day `00` reads as its month:
  `251200` → «12/2025». A full date reads «15/12/2025». Digits are always Latin.
- **Direction:** the tail and every code are a left-to-right run inside the Arabic line, with the «…» to their left:
  «بندل …8274».
- **Spoken row:** «الصف 3، بندل ينتهي بـ 8274، العدد 50، ممسوح».

### 1.8 Camera screen layout in Release A (360 dp)

- The frame is the screen width less 16 dp on each side and 150 dp tall (328 × 150 dp at 360 dp), the same frame as
  part 2's, centred at 40 % of the preview's height. Its border is 3 dp white with 24 dp corner marks, over a 60 % black scrim
  [S: D365 makes its marker thicker for sunlight]. It holds the bale label's two stacked barcodes and a net's square
  DataMatrix alike. What the frame holds is what is read ([2.2](#22-the-flow-and-every-state), rules across states).
- The strip sits 8 dp under the frame, full width less 16 dp on each side, opaque and never translucent ([2.4](#24-visual-rule-sheet),
  contrast).
- The torch is the app bar's action: the flash icon, crossed out while off, with the tooltip and spoken label
  «الإضاءة». It stays on for the session and hides when the camera fails. It is the one control without a visible word:
  camera apps put it there, it is set once a session, and it keeps the bottom bar to one row at text 2.0.
- Bottom bar: at least 72 dp tall, solid, holding «كتابة الرمز» at the start (right): an outlined button with the
  keyboard icon.
- Proposed: the switch-camera button goes. The front camera cannot read a label held in the same hand, and a switched
  camera looks like a broken scanner [R].
- At text 2.0 the strip grows to three lines. The frame keeps its size.

## 2. The full flow: the first release

### 2.1 Context and tasks

- **Who:** a team leader at a warehouse, sometimes a supervisor. **Where:** standing among stacked bales, indoors or
  outdoors, light from dim to direct sun. **With:** a low-end Android phone, 360 dp wide, often at text 1.3 or larger,
  Arabic right to left, held in one hand while the other steadies a bale or a net's fabric label.
- **How often:** one receipt a day or less per team, often 10-20 bales and a few loose nets
  ([spec walk-through](https://github.com/DataRun-ye/data-run-api/blob/b19cc7174ad8e838ee87d3af4131e213d76e9a8a/docs/features/scanned-code/spec.md#walk-through-invented-values):
  12 bales and 7 nets). Returns at the end of the campaign follow the same flow.
- **What went wrong before** ([#38](https://github.com/DataRun-ye/data-run-mobile/issues/38),
  [current state](https://github.com/DataRun-ye/data-run-api/blob/b19cc7174ad8e838ee87d3af4131e213d76e9a8a/docs/features/scanned-code/research/2026-12-28-current-state.md)):
  having to tilt the phone, a refusal without a reason, about 8 taps and one camera start per item [M: add row, field,
  accept, unit ×2, type ×2, save], identical rows, long messages, weak hierarchy between labels and values.

| Task | What the user does |
| --- | --- |
| T1 | Receive 12 bales and 7 loose nets on one record |
| T2 | Bale 9 was opened and holds 46 nets: record 46 |
| T3 | Bale 4 is scanned a second time |
| T4 | One bale's label is stained: enter it by typing |
| T5 | A carton of another product is in the stack |
| T6 | Check the count against the delivery note before leaving |
| T7 | Remove a row added by mistake |

**Targets** (checked in the try-out, step 7 of [#38](https://github.com/DataRun-ye/data-run-mobile/issues/38), on the owner's phone and one low-end phone):

| Measure | Today [M] | Release A | Full flow |
| --- | --- | --- | --- |
| Taps per label (T1) | 8 (4 once the form drops the unit and moves the type to the header) | 2 on the new form shape: the field, then «إضافة» | 0 |
| Camera starts per receipt (T1) | one per label | one per label | 1 |
| From the label in the frame to the accept signal | not measured; tilting reported | median ≤ 1 s, 9 in 10 within 2 s, at 15-30 cm, held flat, no tilting | same |
| A whole receipt, labels within reach (T1) | ~19 × 25 s ≈ 8 min [R] | ≤ 4 min | ≤ 2 min |
| Duplicates, wrong products, unit contradicting the code, stored | possible | 0 | 0 |
| Typed codes check-digit checked | no typed entry | 100 % | 100 % |
| Opened bale corrected (T2) | not possible (no count field) | the row's count field, once the form has one | ≤ 2 taps plus the digits |
| A wrong row removed (T7) | 2 taps (delete, confirm) | 2 taps | 1 tap (undo) right after, else 2 |
| Each refusal understood | no reason given | the user says what to do next after one reading | same |
| Count in view while scanning (T6) | no | no | always |

### 2.2 The flow and every state

```
Record ──[مسح الباركود]──▶ Scan screen ──[إنهاء] or back──▶ Record (rows in its table)
                             │  ▲
                             │  └─ each label read: accepted / duplicate / refused, scanning goes on
                             ├─[كتابة الرمز]──▶ Typed entry ──[إضافة]──▶ accepted (typed)
                             └─ tap a row ──▶ Row sheet ──[حفظ] count changed / [حذف الصف] removed + undo
```

| # | State | What the user sees | What the user can do | Signal |
| --- | --- | --- | --- | --- |
| S0 | Starting | The camera band: «جارٍ تشغيل الكاميرا…». The list and counter are already live. | Back; «كتابة الرمز» | — |
| S1 | Scanning | The frame, H0 under it, the counter, the list (newest first), or «لم يُضف شيء بعد.» when empty | Point; tap a row; «كتابة الرمز»; the torch; «إنهاء» | — |
| S2 | Label incomplete | H1 (or H2). After 3 s, R4 or R4b with its action | Fit both barcodes; type | none |
| S3 | Accepted | The frame flashes. The strip: ✓ «أُضيف: بندل …8274 · 50» with «تراجع». The row slides in at the top, tinted for 1 s. The counter moves. | Undo, while the strip shows (5 s, or until the next event) | high tone, short pulse |
| S4 | Duplicate | The strip: ↻ «مكرر: مُضاف من قبل في الصف 3». The list scrolls to row 3 and tints it for 1 s. | Nothing needed; scanning goes on | two low tones, two pulses |
| S5 | Refused | The strip in the error colour: R1, R2, R3 or R5 with its action | Nothing needed, or the action | low tone, long pulse |
| S6 | Typed entry | The dialog of [1.5](#15-typed-entry). The camera pauses. | «إضافة» → S3 (typed mark); ✕ → S1 | as S3 |
| S7 | Row sheet | A bottom sheet: the row's headline; batch, date and the label's count as label/value pairs; «العدد الموجود» (bales only); «حفظ»; «حذف الصف». The camera pauses. | Change the count (an opened bale), or remove the row. A removal shows the snackbar «حُذف بندل …8274» with «تراجع». | — |
| S8 | Paused | After 30 s without a read, or on return from the background: the preview dims; «المسح متوقف لتوفير البطارية.» with «متابعة المسح» | Tap anywhere in the band | — |
| S9 | Offline | Nothing changes. Every check above runs on the phone. Duplicates across phones are listed by the server after upload and never shown here ([spec D5](https://github.com/DataRun-ye/data-run-api/blob/b19cc7174ad8e838ee87d3af4131e213d76e9a8a/docs/features/scanned-code/spec.md#decisions)). | — | — |
| S10 | Reader or camera failed | R7a, R7b or R7c in the band. The list, counter and row sheet still work; typed entry works under R7b and R7c, not R7a. | The panel's actions | — |
| S11 | Done | «إنهاء» and back do the same: return to the record. Its repeat table shows the rows. A line above the table gives the totals: «بندل: 12 · ناموسية: 7 · المجموع: 607». | Make the record final, as today | — |

Rules across states:

- The frame decides what is read: each barcode whose centre is inside it, so a label may stick out of it. When the
  frame holds only one of a bale's two barcodes, the nearest barcode of the other kind is read with it from outside
  the frame, if it lies within the longer barcode's length [R: the next label lies farther].
- A code just accepted is ignored while it stays in view and for 3 s after it leaves. Moving from one bale to the next
  never reads the last one again.
- Each accepted label becomes a row at once and is saved at once ([2.5](#25-how-the-flow-meets-the-record-rules-from-the-repeat-study)). Leaving the scan screen keeps the rows, with
  no "discard?" dialog. Any row can be removed in the list or the table.
- A count typed in the row sheet and not saved, or anything typed in typed entry, never goes without a question, as in
  the row editor [S: Material 3 full-screen dialogs ask before a discard; Apple's sheets before a swipe takes changes].
  Every way out (✕ or «إغلاق», back, the scrim, a drag down) asks «تغييرات غير محفوظة» «هل تريد الخروج دون حفظ؟», with
  «متابعة التعديل» and «خروج دون حفظ». «حذف الصف» with a count typed asks «هل تريد حذف الصف دون حفظ التغييرات؟». With
  nothing changed, each closes at once.
- If the repeat has other required fields the scan cannot fill, a scanned row shows «ناقص: {field}» in the error colour
  and opens in the row editor. The record's existing checks stop it from being made final.
- A row's count is at most the count its label gives it: a bale's `(37)`, as an opened bale holds fewer nets, never
  more; 1 for a net, whose code names one net. The record owns the rule, so the row sheet's «حفظ», the row editor and
  the record's completion refuse more under the count: «العدد أكثر مما على الملصق: 50. اكتب 50 أو أقل.», and for a
  net, whose label prints no count, «العدد أكثر من 1: هذا الملصق يُعدّ واحدًا. اكتب 1.» A bale typed as its number
  (R4b's «كتابة العدد» too) bounds nothing: the count typed is the only one. A GTIN without a serial names a kind, not
  one net, so it bounds nothing either; the field refuses it (R2).
- One snackbar or strip at a time. A new event replaces the strip [S: Material 3 snackbar].
- Rows are added on the scan screen. Where every row needs a code, the record's table offers «مسح الباركود» and no
  «إضافة صف» (owner, 2027-01-01); a row's «تعديل» still opens the row editor. Every row needs a code when the repeat's
  scan field is mandatory and no rule can hide it. Otherwise «إضافة صف» stays, as the only way to add a row without a
  code [R].

### 2.3 Three concepts

**C1, continuous scan above the list.** One screen. A camera band at the top (224 dp, fixed) holds the frame
(328 × 150 dp) and, under it, the hint or strip. Under the band are the counter, the record's rows as a list (newest
first), and a bottom bar: «كتابة الرمز» and «إنهاء». The torch is the app bar's action, as in Release A. The camera
reads all the time and rests after 30 s without a read. The [prototype](prototype/index.html) draws it.

**C2, hold to scan.** The SparkScan pattern [S]. The record's list fills the screen, with the counter on top. A large
floating trigger near the thumb opens a small preview (about 200 × 120 dp) above itself and reads while held. The camera
runs only while the trigger is held.

**C3, row by row, the camera opening itself.** Release A plus one change: a new row's editor opens the camera at once,
and «إضافة» saves the row and opens the next row's camera.

| Task / measure | C1 continuous | C2 hold to scan | C3 row by row |
| --- | --- | --- | --- |
| T1 taps for 19 labels | 2 (start, finish) | 19 presses + 2 | 20 (one «إضافة» per label) |
| T1 camera starts | 1 | 19, short ones | 19 (about 0.7-1.5 s each on low-end phones [R]) |
| Fits the bale label at a resolution it can be read | yes: the 328 dp frame spans about 980 of the camera image's 1080 px (portrait, 1920 × 1080 analysis), so a content barcode of ~300 modules that fills it gets about 3 px per module, over ML Kit's 2 px minimum [S; R] | no: a 200 dp preview spans about 600 px, 2 px per module, at the limit [R] | yes |
| T2 opened bale | tap the row, type 46, «حفظ» | same | the count field before «إضافة» |
| T3 duplicate | blocked; the existing row is shown (recognition) | blocked; shown if the list is in view | blocked; "row 3" only (recall) |
| T4 typed | «كتابة الرمز», type, «إضافة» | same | «كتابة الرمز», type, «استخدام الرمز», «إضافة» |
| T5 wrong product | refused, scanning goes on | refused | refused; the camera stays open |
| T6 count against expected | always in view | always in view | only after leaving the editor |
| T7 remove a wrong row | «تراجع» (1 tap) or the row sheet (2) | same | the table's delete and its confirm (2) |
| Stray reads | the frame, and the content barcode reads only close up; undo; the visible list | none: reads only while held | none |
| Battery and heat | the 30 s rest | lowest | a camera start per label |
| Build size [R] | a new screen: band, list, counter, row sheet | a new screen plus press-and-hold camera handling | the smallest: Release A plus auto-open |

**Recommendation: C1.** It needs no tap per label and one camera start per receipt. Its frame is wide enough to read
the long bale label without tilting. The count and the rows stay in view, so a duplicate is shown, not described, and
the total can be checked against the delivery note before leaving. It works on one surface, without chained screens.
C2's small preview is at the resolution limit for the bale label, the problem behind the tilting. C3 keeps a tap and a
camera start per label and hides the list.

C1's risks and their answers:
- **Stray reads:** a neighbouring bale's label would have to fill most of the frame to read at all. The visible list,
  «تراجع» and the count against the delivery note catch the rest.
- **Battery and heat:** the camera rests after 30 s without a read.
- **Generic forms:** the counter and level words come from the field's settings ([Q1](#3-questions-settled)). Rows needing more than the scan
  are marked «ناقص».

### 2.4 Visual rule sheet

**Type** (Material 2021 scale, the app's Rubik; sizes in sp at text 1.0):

| Role | Style | Size/line | Weight | Colour |
| --- | --- | --- | --- | --- |
| Row headline, field value | titleMedium | 16/24 | 500 | onSurface |
| Supporting line, a label above its value | bodyMedium | 14/20 | 400 | onSurfaceVariant |
| Small label (counter tiles, field captions) | labelMedium | 12/16 | 500 | onSurfaceVariant |
| A row's count (trailing) | titleLarge | 22/28 | 500 | onSurface; tertiary when it differs from the label |
| Counter number | headlineSmall | 24/32 | 500 | onSurface |
| Strip title / body | titleSmall / bodyMedium | 14/20 | 500 / 400 | the strip's "on" colour |
| Buttons | labelLarge | 14/20 | 500 | the variant's |

**Labels and values.**
- A value is always one step larger or heavier than its label, never the same style.
- A label sits above its value in details, not run in as "label: value".
- A label is not repeated in every row when a column or tile already names it.
- Colour is never the only difference: the label is smaller as well as muted.

**Contrast** as painted [M]: the scheme `ColorScheme.fromSeed(Colors.blue, contrastLevel: 0.5)` from
[main.dart:130-131](https://github.com/DataRun-ye/data-run-mobile/blob/b9a1b292922d4d1b733c3ef1bcf94929f5da738f/lib/main.dart#L130-L131),
blue being the default seed. Computed with material_color_utilities 0.13.0, the version the app locks.

| Pair | Light | Dark |
| --- | --- | --- |
| Value: onSurface on surface | #0E1116 on #F8F9FF, 18.0:1 | #FFFFFF on #111418, 18.5:1 |
| Label: onSurfaceVariant on surface | #32363D on #F8F9FF, 11.6:1 | #D9DCE5 on #111418, 13.5:1 |
| Label on a card: onSurfaceVariant on surfaceContainerLow | 11.0:1 | 12.2:1 |
| Accept strip: onPrimaryContainer on primaryContainer | #FFFFFF on #46709E, 5.2:1 | #000000 on #6A94C4, 6.7:1 |
| Duplicate strip: onTertiaryContainer on tertiaryContainer | #FFFFFF on #7A6587, 5.2:1 | #000000 on #9F89AD, 6.7:1 |
| Refusal strip: onErrorContainer on errorContainer | #FFFFFF on #CF2C27, 5.2:1 | #000000 on #FF5449, 6.6:1 |
| Hint pill: inverseOnSurface on inverseSurface | #EFF0F7 on #2E3135, 11.5:1 | #272A2F on #E1E2E8, 11.1:1 |
| "Differs from the label": tertiary on surfaceContainerLow | #412F4E, 10.9:1 | #EDD3FB, 12.2:1 |
| Not used for text: the app's Warning orange on surfaceContainerLow | #EF6C00, 2.8:1 (fails) | 5.4:1 |
| Not used: white text on a 50 % black scrim over a white scene | 3.95:1 (fails) | same |

The three strips measure alike, so their icons (✓ ↻ ✕) and first words carry the difference, not the hue alone.

**Row anatomy** (Material 3 two-line list item, 72 dp minimum, growing with the text):
- Leading, at the right: the row number in a 40 dp circle (surfaceContainerHighest, labelLarge). It is the table's `#`,
  so «الصف 3» can be found.
- Headline: the level word and the code's tail, «بندل …8274».
- Supporting line: «تشغيلة YE522545». It adds «· مكتوب» for a typed row, and «· على الملصق 50» (tertiary) when the count
  differs from the label.
- Trailing, at the left: the count in titleLarge. The counts line up in one column, so a 46 among 50s stands out.
- A tap opens the row sheet. No swipe and no icon buttons in the row [S: Material 3 asks for an alternative to swipe].

**Spacing:** a 4 dp base; 16 dp side margins; 12 dp vertical padding in a row and 16 dp between its leading part and
its text; strips padded 12 × 16 dp; groups 24 dp apart.

**Touch targets** at least 48 × 48 dp. Primary actions sit in the bottom bar, within the thumb's reach. «حذف الصف» is a
text button in the error colour inside the row sheet, never next to «حفظ».

**Text 2.0 on 360 dp** (checked in the prototype):
- The camera band keeps its height. A strip of three lines overlaps the counter's labels until it goes. The counter's
  tiles grow to three lines.
- The list then shows about two rows. The newest row is first, so the last result stays in view, and the strip carries
  each event.
- The row number's circle grows with its digits. Codes never break inside: «…L1C4S» moves to the next line whole.
- The app bar's title is clamped at 1.34, as the app's bars are.

**Right to left:**
- The layout mirrors: leading at the right, trailing at the left, and the primary action at the end, which is the left.
- Every code, number with brackets and tail is a left-to-right isolate (U+2066…U+2069, or a `TextSpan` with its own
  direction), so `(00)` never shows as `)00(`.
- Only directional icons mirror: back. The scanner, keyboard and torch icons do not.

**Digits:** always Latin. Long numbers are grouped only for display, as the label prints them. A full code, where it
shows (the row sheet), wraps only between its element strings: `(00)…` `(02)…` `(10)…`, never inside one.

**Copy:**
- What happened, then what to do, in at most two short sentences.
- No "!", no "please", no internal names.
- One word per thing ([section 0](#0-words)), and one verbal-noun form for every button.
- The same name for the same action on every screen: «كتابة الرمز» is never «إدخال يدوي» anywhere.

**Out of scope here:** the app's other buttons that use the imperative («زامن الآن», «ابدأ», «افتحه»). They are a finding
for subject 2 of [#38](https://github.com/DataRun-ye/data-run-mobile/issues/38), not changed here.

### 2.5 How the flow meets the record (rules from the repeat study)

The [repeat-model study](https://github.com/DataRun-ye/data-run-mobile/blob/4ff6b6f5790961ec8838e0983d323df16346a84b/docs/features/repeats/research/2026-12-28-repeat-model-options.md#rules-for-the-scanned-code-work-now-so-the-options-stay-open)
(rules 2-5) sets what the screens above may ask of the form engine:

- **No row editor per label.** The scan screen never builds row controls and never opens the row editor for an accepted
  label. A label becomes a row through `FormInstance.appendRow(repeat, values)` (a working name, still to be added): the
  code, the count (`(37)`, or 1 for a net) and the entry method. The record is then saved through the save path the row
  editor already uses, `saveFormData(within: row)`
  ([form_instance.dart:145](https://github.com/DataRun-ye/data-run-mobile/blob/b9a1b292922d4d1b733c3ef1bcf94929f5da738f/lib/features/form_submission/application/element/form_instance.dart#L145),
  [repeat_row_edit_session.dart:58](https://github.com/DataRun-ye/data-run-mobile/blob/b9a1b292922d4d1b733c3ef1bcf94929f5da738f/lib/features/form_submission/application/repeat_row_edit_session.dart#L58)).
  Saving after each label works today. Its cost grows with the number of rows, so the build measures it on a low-end
  phone at a receipt's size. The row editor still opens when the user taps a row that needs it («ناقص»).
- **The within-record check (R6)** reads a code set that `FormInstance` keeps up to date as rows are added, removed,
  restored or changed. It never walks the element graph per scan: `warnIfRepeated` did, cost 44 ms per digit at 500
  rows, and was removed in 6.1.1.
- **The check against the phone's other records (R8)** reads them once per scan session and keeps the result in memory,
  so the design treats it as instant.
- **A duplicate is the same code, never the same row.** Row ids change on a split and across re-sends. A row's position
  shows only in words the user reads, such as «الصف 3».
- **The key is the identity part of the normalized code:** `(00)` for a bale, `(01)` + `(21)` for a net. A bale typed as
  `(00)…` alone, or read without its count barcode (R4b), and the same bale scanned whole later have different full
  strings but the same `(00)`. They are one bale, so the key is the identity part, not the whole string [R:
  [spec, item 1](https://github.com/DataRun-ye/data-run-api/blob/b19cc7174ad8e838ee87d3af4131e213d76e9a8a/docs/features/scanned-code/spec.md#what-practice-settles),
  "a second read of the same identity is a duplicate"].

## 3. Questions: settled

All settled by 2026-12-29. The owner may still overrule any of them.

- **Q1, where the level words come from:** the field's settings carry one word per accepted level (`levelLabels`), in
  the element labels' shape (locale to text), singular only (the counts rule in [section 0](#0-words)). When a level has none, the
  app falls back to «وحدة شحن» and «قطعة». Built in [data-run-api#48](https://github.com/DataRun-ye/data-run-api/issues/48).
- **Q2, the expected count (owner, 2026-12-29):** it is shown when the form links one. The field's settings name a
  number field in the header, so the counter reads «603 من 607» and the finish line flags a shortfall. When the form has
  no such link, or the field is left empty, the counter shows totals only. A shortfall never blocks finishing. The ITN
  receipt form links `expected_nets`
  ([accepted proposal](https://github.com/DataRun-ye/datarun-activity-ops/issues/4#issuecomment-8164714720)).
- **Q3, the accept screen:** it goes. In the full flow, each label adds its row with undo. In the single-field flow
  ([1.4](#14-accepted-no-accept-screen-proposed-addition)), accepting closes the camera, and the field shows what was read.
- **Q4, the words (owner, 2026-12-29):** «بندل» and «ناموسية». They are the ITN receipt form's `levelLabels` in the
  accepted proposal. Another form sets its own.
- **Q5, a typed bale's count from `(02)` + `(37)`:** no. A typed bale carries `(00)` only, and its count is typed as a
  number. On the server, `gtins` judge only a code that carries a GTIN, so a bare `(00)` passes the product check; its
  level and check digit are still checked, and the row is marked typed.
- **Q6, the 30 s rest:** 30 s is the starting value, tuned by the owner's check on the phones in use.
