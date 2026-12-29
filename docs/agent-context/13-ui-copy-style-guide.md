# DataRun mobile: UI copy style guide

Role: policy for every text the app shows, in Arabic and English, released or pending

Status: DRAFT for review. Decisions D1-D5 and the terms in §4 were made on 2026-12-29 (§7). Not yet applied to
`lib/l10n`: the string audit (`docs/features/ui-copy/research/2026-12-29-string-audit.csv`) lists each change, and its
summary holds the issue codes. The first pass covers what the owner scoped on 2026-12-29: strings created in 6.1.2 or
later, and the button labels of older ones; the audit's `scope` column marks each row. New strings follow the whole
guide.

Each rule names its source in brackets (listed at the end). **[R]** marks the author's reasoning, and the reason
follows it. **[M]** marks a measurement in code.

## 1. Readers and voice

Readers are the people who fill an activity's forms, in Yemen, in Arabic, on low-end phones, often standing and at
text size 1.3 or larger. The app names no activity's roles: those are an activity's words, not the product's. The English build is for checking and support.

- **Write Arabic first.** Understand the intent, then write it as an Arabic writer would: split, shorten, drop what is
  not needed [MS 2.1.1, 2.1.4]. The English says the same thing in its own words.
- **One register: plain Modern Standard Arabic, close to speech, never official.** No «يرجى», «قم بـ» + masdar,
  «يتسنى لك», «كذلك» or «الخاص بك» [MS 2.1, 2.1.2, 2.1.3]. No «تم» + masdar: use the passive with its ḍamma (`حُذف`), or
  name who acts [MS 4.1.16; PL: active voice].
- **Address the person in the second person singular** («لا يمكنك…») [MS 2.2.1; MatC §3]. The possessive only where it
  tells things apart («فريقك») [MS 2.1.3, 4.1.13; Apple Writing]. Never "we" [Apple Writing].
- **Stay calm.** No blame, no "!", no "oops", no apology [NNg; Apple Writing; M1 Writing].
- **No internal names**: API, HTTP, endpoint, database, session, controller, credentials, uid, entity, JSON or a raw
  `{error}`, in either language [NNg; PL: write for your audience].
- **English uses sentence case** everywhere [Apple Writing; R: most newer strings already do].

## 2. Messages: what happened, then what to do

| Part | Rule | Source |
| --- | --- | --- |
| Shape | One sentence says what happened, the next names the one step: at most two short sentences, one idea each. | NNg; PL; MatC §3 |
| Only what acts | Keep only what the person needs to act: a row number, a field's name. Do not restate what the screen shows: say «هذا السجل» once. A chain of steps becomes the one fix. When the fix edits the record, end with «ثم اضغط «بيانات نهائية»»: an edit makes the record a draft, and a draft is not sent. When it does not (sync, then send), end with «ثم أرسله». | NNg; PL; Apple Writing; [M] `data_submissions_dao.dart:271`, `final_refusal.dart:16`, `table_screen.dart:176` |
| From the person's side | Say what happened to the person's work. Never name the server («السيرفر», «الخادم», "the server"): the person cannot act on it. | NNg; [R] |
| Refused or not sent | «رُفض» / «مرفوض» ("refused") only for the codes the phone treats as final: E4117, E4118, E4123, E4127, and E4130 on the scan branch. Every other failure is sent again and the record shows «فشل الإرسال», so its message says «لم يُرسل…». Never «لم يقبل». | [M] `final_refusal.dart:38` (`:43-48` on `feat/scan-continuous`), `submission_failure_dialog.dart:21`; D4; reviewer's decision 2026-12-29 |
| The fix | An error names the fix, or whom to tell. A message that blocks always gives a way on. | NNg; Apple Writing |
| Next step | The imperative, second person singular («زامن»، «افتح السجل»), D2. | MS 2.1.3 |
| Could not | «تعذّر…». «فشل…» only for a status. | MS 5.4.1 |
| A button named in text | Quote a label only if the button is on the same screen, or on the record's form that the step opens: «اضغط «مزامنة الآن»», "Tap Sync now". The finalize step is always «اضغط «بيانات نهائية»», never «اجعله نهائيًا» (D3). Otherwise name the act in the imperative («اخرج دون حفظ»). | MatC §6; MS 4.1.5; [M] `hidden_content_save_guard.dart:58` |
| Whom to tell | Always «مسؤول النظام» / "your system admin" (D5): the one who can act on what the app reports. Never an activity's role («مشرفك»), «المشرف», «المسؤول» alone or «الدعم». | Owner (2026-12-29) |
| Repeats | Add «وإن تكرر، فأبلغ …» / "if it keeps happening, tell …" only when the step may not fix it: an unknown failure, or a sync that may not bring something back. When a sync should make something appear: «وإن لم تظهر، فأبلغ …». | [R] one pattern per job |
| Again | «مرة أخرى», never «من جديد». | [R] |
| Questions | A confirmation asks «هل تريد + masdar…؟» once, in the title or the body, and its button carries the action's verb, never «موافق» or «نعم». | MS 2.2.1; Apple Alerts; NNg UI copy |
| Progress | «جارٍ + masdar…», with the character «…». | MS 4.1.14; [R] |

A record the server answers about is «هذا السجل», never «هذه الاستمارة» (`generic_wording_test`).

## 3. Buttons and other controls

- **Buttons, menu items, tooltips and spoken labels use the masdar**, never the imperative: it is short and has no
  gender, while the imperative addresses only men [MS 3.1]. English uses the bare verb [NNg UI copy; Apple Buttons].
  The one exception is «بيانات نهائية» (D3).
- **No pronoun suffix on a button**: «فتح السجل», not «افتحه» [R: a suffix needs the sentence it came from].
- **An object only when the verb alone is ambiguous** («حذف الصف»، «مسح الباركود»), 2 to 4 words [NNg UI copy; scan
  design §0].
- **One action, one label; different actions, different labels** [NNg UI copy; MatC §6]. «موافق» only closes a purely
  informational dialog [Apple Alerts]. «إلغاء» cancels; a dialog about unsaved work stays with «متابعة التعديل».
- **Titles name a task with a noun or masdar** («نقل السجل»); **a prompt that asks for a choice is an instruction**
  («اختر المكان») [R: it is a sentence to the person].
- **Hints describe the value or give an example**, never a data type («قيمة منطقية») [Apple Writing].

| Action | Arabic | English |
| --- | --- | --- |
| save · save and check | حفظ · حفظ وتحقق | Save · Save and check |
| make the record final | بيانات نهائية (D3) | Final data |
| delete · delete row · delete and save | حذف · حذف الصف · حذف وحفظ | Delete · Delete row · Delete and save |
| leave without saving · keep editing | خروج دون حفظ · متابعة التعديل | Leave without saving · Keep editing |
| cancel · close · done · OK | إلغاء · إغلاق · تم · موافق | Cancel · Close · Done · OK |
| open · open the record · expand · collapse (summary) | فتح · فتح السجل · توسيع · طيّ | Open · Open record · Expand · Collapse |
| edit · add · add row · add record | تعديل · إضافة · إضافة صف · إضافة سجل | Edit · Add · Add row · Add record |
| send · share · move | إرسال · مشاركة · نقل | Send · Share · Move |
| continue · back · try again | متابعة · رجوع · إعادة المحاولة | Continue · Back · Try again |
| sync now · stop | مزامنة الآن · إيقاف | Sync now · Stop |
| start · choose another place | بدء · اختيار مكان آخر | Start · Choose another place |
| update · restart | تحديث · إعادة التشغيل | Update · Restart |
| log in · log out · leave practice | تسجيل الدخول · تسجيل الخروج · إنهاء التدريب | Log in · Log out · Leave practice |
| reset · add a filter · add a level · copy | إعادة الضبط · إضافة تصفية · إضافة مستوى · نسخ | Reset · Add a filter · Add a level · Copy |
| scan · type the code · type the count · use the code | مسح الباركود · كتابة الرمز · كتابة العدد · استخدام الرمز | Scan barcodes · Type the code · Type the count · Use the code |
| finish · resume scanning · undo | إنهاء · متابعة المسح · تراجع | Finish · Resume scanning · Undo |
| open the phone's settings | فتح إعدادات الهاتف | Open phone settings |
| use existing · add new entry · record again | استخدام الموجود · إضافة عنصر جديد · تسجيل مرة أخرى | Use existing · Add new entry · Record again |
| not now (the record stays a draft) | ليس الآن | Not now |

## 4. Terms: one word per thing

This extends the UI glossary in `09-production-boundaries` (lines 178-212). The scan-flow design (§0) and the grouping
glossary (`CONTEXT.md`) define their feature words.

| Thing | Arabic | English | Not |
| --- | --- | --- | --- |
| place (org unit, any level) | المكان / الأماكن | place | وحدة تنظيمية، الكيان، قرية; org unit |
| a team's places (assignments) | أماكن العمل | work places | المهام، مهمة، تعيين; assignment |
| form · its version | الاستمارة · نسخة الاستمارة | form · form version | النموذج، الإستمارة، إصدار (for a form); form template |
| record | السجل / السجلات | record | مدخلات، بيانات مرسلة، الاستمارة (for a record); submission, entity, instance, item |
| row (of a repeat) · summary line | الصف / الصفوف · سطر / أسطر | row · line | عنصر، بند (for a row); صف (for a summary line) |
| list · list entry | القائمة · عنصر | list · entry | إدخال، مرجع; reference, item |
| field · value | الحقل · القيمة | field · value | عنصر بيانات; data element |
| phone | الهاتف | phone | الجهاز (except the desktop build's two texts), الموبايل; device |
| internet | الإنترنت; «اتصل بالإنترنت» | internet | «اتصل» alone (reads as "make a call") |
| sync | المزامنة · مزامنة الآن (button) · زامن (step, no object) | sync · Sync now · Sync | التحديث الآن، زامن الآن، زامن الإعدادات; Sync Now |
| settings | الإعدادات (the app's screen, as its title) · إعدادات التطبيق · إعدادات الهاتف (in text) | Settings · the app's settings · the phone's settings | «الإعدادات» alone in a message; التفضيلات |
| server | not named in a message (§2) | — | السيرفر، الخادم |
| system admin | مسؤول النظام | your system admin | مشرفك، المشرف، المسؤول، الدعم; supervisor, Administrator |
| team · activity · practice | الفريق · النشاط · التدريب | team · activity · practice | demo (on screen) |
| record states (D4) | مسودة · نهائي · جارٍ الإرسال · مُرسل · مرفوض · فشل الإرسال | Draft · Final · Sending · Sent · Refused · Send failed | نهائية، مرسلة (for one record), فشل مزامنة; Finalized, Sync Failed |
| refused · not sent (§2) | رُفض / مرفوض · لم يُرسل | refused · not sent | لم يقبل; did not accept |
| password · app version | كلمة المرور · الإصدار | password · version | كلمة السر; نسخة (for the app) |
| total | الإجمالي, everywhere | Total | المجموع |
| open a record · view (summary) · a group | فتح · العرض · توسيع / طيّ | Open · View · Expand / Collapse | استعراض، عرض (to open a record)، فتح (a group); Unfold, Fold |
| tell · choose · again | أبلغ · اختر · مرة أخرى | tell · choose · again | أخبر، حدد (a value)، من جديد; select |
| scan words | ملصق · باركود · الرمز · التشغيلة · تاريخ الإنتاج · العدد · ممسوح / مكتوب · مكرر · طريقة الإدخال | label · barcode · code · batch · production date · count · scanned / typed · duplicate · entry method | كود، الكمية، رقم التشغيلة، الانتاج; GTIN, SSCC |
| summary words | تجميع حسب · ثم حسب · لا يُجمع · الإجمالي · التصفية | Group by · Then by · Not added up · Total · Filter | |

The test's bans stay: no text names an activity's own concepts (منزل، قرية، ناموسية…), and «إدخال» means entering
data, never a list entry (`generic_wording_test`).

## 5. Numbers, plurals, direction, spelling

- **Latin digits (0-9)** [MS 4.1.12; scan design 1.7].
- **Counts read as Arabic counts them** [MS 4.1.11-4.1.12; `arabic_plurals_test`]: 0 is a sentence without the number
  («لا توجد سجلات»); 1 is the word («سجل واحد») and 2 the dual («سجلان»); 3-10 the plural (few, «3 صفوف»); 11-99 the
  singular with tanwīn (many, «11 صفًا»); 100-102 the plain singular (other, «100 صف»). Every `few{}` needs its
  `many{}`. A count beside a word the form supplies uses «label: N», never inflected (scan design §0).
- **Tanwīn on the alif** («نهائيًا», not «نهائياً») [MS 4.1.7]. **The hamza right**: «الاستمارة، الاسم، الاتصال», but
  «الأسبوع، الإنتاج، إخفاء» [MS 4.1.9].
- **Arabic punctuation** «،» «؛» «؟», no space before and one after [MS 4.1.14]. Quote labels and names in «…» [R: the
  app already does].
- **Isolate every code, bracketed number, Latin name, or placeholder that may hold one**, with FSI…PDI (U+2068…U+2069)
  or LRI…PDI, so `(00)`, `E4122` and `v3` keep their order in an Arabic line [scan design 2.4]. A placeholder the code
  already isolates needs no second pair.
- **No sentence joined in code** (`'${s.team} ${code}'`): the whole sentence lives in the arb with placeholders, so each
  language can order it [MS 5.4.1; R].

## 6. Length at 360 dp

The limits assume about 6 dp per Arabic letter and 7 dp per English letter at 14 sp [M], in Flutter's Material 3
slots at 360 dp [R]. They hold at text 1.3, the size field users often set (scan design 2.1).

| Slot | Width for text | Arabic max | English max | When over |
| --- | --- | --- | --- | --- |
| Dialog button, two in a row | ~88 dp | 11 | 9 | the row stacks; the row editor's three-button dialog stacks already |
| Full-width button | ~280 dp | 34 | 29 | wraps: shorten |
| Snackbar, with an action | ~250 dp × 2 lines | 60 | 54 | two lines at most [M1 Snackbars] |
| Snackbar, no action | ~328 dp × 2 lines | 80 | 72 | |
| Scan strip: title · body | ~296 dp: 1 · 2 lines | 36 · 72 | 32 · 64 | three lines at text 2.0 (scan design 1.8) |
| Badge, chip, column heading | — | 12 | 12 | |
| App bar title (22 sp, clamped at 1.34) | ~220 dp | 18 | 16 | |
| Dialog or sheet body | — | 2 sentences, ~140 | ~140 | split into steps or a second screen [Apple Writing] |

## 7. Decisions

Made on 2026-12-29 by the reviewer of this guide's first draft; the audit applies all of them.

- **D1. Every button uses the masdar** (§3). It changes «زامن الآن» (to «مزامنة الآن»), «ابدأ», «افتحه», «احذفها
  واحفظ», «اخرج دون حفظ» and «أبقها جديدة».
- **D2. The next step in a message uses the imperative** [MS 2.1.3, over «قم بـ»]: MS 3.1's gender-neutral «يمكنك +
  masdar» makes longer, more nominal sentences. Revisit if operations report that women in the teams find it off.
- **D3. The finalize button keeps «بيانات نهائية»**, the exception to D1: teams have pressed it since 6.1.x, and
  renaming it means retraining 600+ teams [NNg: match the users' language]. The completion sheet's title stays as it is in the first pass (an older string).
- **D4. Record states agree with «السجل»**: «نهائي»، «مُرسل»، «مرفوض». A count keeps the plural's agreement («سجلات غير
  مرسلة»).
- **D5. Every "tell someone" step goes to «مسؤول النظام»** ("your system admin"). First decided for scan problems;
  the owner widened it on 2026-12-29: a supervisor is a role in one activity, not a product word, and can change none
  of what the app reports (forms, places, access, a received record, the reader). Only the system admin can.
- **Terms**: §4's entries for sync, total, opening and expanding, summary lines, entry method, tell, choose, again,
  password and refused; the server unnamed in messages (§2).

## 8. Keys looked up by name

These keys are read through `Intl.message(name)`, so a search for their getter finds nothing and they look dead.
Rename or remove one only with its lookup [M]:

- the progress statuses, `Intl.message(status.name.toLowerCase())`: `planned`, `not_started`, `in_progress`, `done`,
  `rescheduled`, `expired`, `merged`, `reassigned`, `cancelled` (`build_status.dart:46`,
  `reactive_progress_select_chip.widget.dart:52`, `form_summary.dart:429`, `submission_table_cell.dart:48`, `:239`);
- the sync resources, `Intl.message(item.name)`: `activities`, `assignments`, `formTemplates`, `optionSets`, `orgUnits`,
  `referenceEntries`, `teams` (`sync_resources_view.dart:60`, `:366`);
- by literal name: `team`, `yes`, `no`, `listSeparator` (`teams.provider.dart`, `record_placement.dart`,
  `form_summary.dart:438`, `map_value_to_display.dart:29-30`).

## Sources

- **[MS]** Microsoft, *Arabic Localization Style Guide* (ara-sau), Microsoft Learn, "Localization style guides":
  https://learn.microsoft.com/en-us/globalization/reference/microsoft-style-guides
  (PDF: https://aka.ms/arabic-styleguide).
- **[Apple Writing]** https://developer.apple.com/design/human-interface-guidelines/writing · **[Apple Alerts]**
  …/alerts · **[Apple Buttons]** …/buttons
- **[MatC]** Google, *Material's Communication Principles: Intro to UX Writing*:
  https://codelabs.developers.google.com/codelabs/material-communication-guidance · **[M1 Writing]**
  https://m1.material.io/style/writing.html · **[M1 Snackbars]**
  https://m1.material.io/components/snackbars-toasts.html.
  The Material 3 pages render only in a browser and are not relied on.
- **[NNg]** *Error-Message Guidelines*: https://www.nngroup.com/articles/error-message-guidelines/ · **[NNg UI copy]**
  https://www.nngroup.com/articles/ui-copy/
- **[PL]** plainlanguage.gov, now https://digital.gov/guides/plain-language
- Repository: `09-production-boundaries-and-work-strategy.md:178-212` (UI glossary),
  `test/core/generic_wording_test.dart`, `test/core/arabic_plurals_test.dart`, the scan-flow design
  (`origin/docs/scan-flow-design`), and the grouping glossary (`origin/docs/summary-grouping-design`).
