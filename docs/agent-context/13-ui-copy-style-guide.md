# DataRun mobile: UI copy style guide

Role: policy for every text the app shows, in Arabic and English, released or pending

Status: DRAFT for review. Decisions D1-D5 and the terms in §4 were made on 2026-12-29 (§7). Not yet applied to
`lib/l10n`: the string audit (`docs/features/ui-copy/research/2026-12-29-string-audit.csv`, with its summary) lists
each change.

Each rule names its source in brackets. **[R]** marks the author's reasoning, and the reason follows it.
Sources are listed at the end. **[M]** marks a measurement.

## 1. Who reads it, and the voice

Readers are team leaders, supervisors and warehouse staff in Yemen. They work in Arabic on low-end phones, often
standing and often at text size 1.3 or larger. The English build exists for checking and support.

- **Write Arabic first, as if nothing was ever in English.** Understand the intent, then rewrite it the way an Arabic
  writer would put it. Split or shorten sentences, and drop what is not needed [MS 2.1.1, 2.1.4]. The English says the
  same thing in its own words.
- **Use one register: plain Modern Standard Arabic, close to how people talk, never official.** Avoid formulas such as
  «يرجى» (please), «قم بـ» + masdar, «يتسنى لك», «كذلك» and «الخاص بك» [MS 2.1, 2.1.2, 2.1.3]. Do not build sentences
  on «تم» + masdar (`تم حذف`). Use the passive verb with its ḍamma (`حُذف`), or name who acts [MS 4.1.16; PL: active voice].
- **Address the person directly, in the second person singular** («لا يمكنك…», «هل تريد…؟») [MS 2.2.1; MatC §3].
  Use the possessive only where it tells things apart («مشرفك»), and the article otherwise [MS 2.1.3, 4.1.13; Apple
  Writing]. Never write "we" [Apple Writing].
- **Stay calm and neutral.** Do not blame the person. Use no "!", no "oops", no apology [NNg; Apple Writing; M1 Writing].
- **Use no internal names.** Never show API, HTTP, endpoint, database, session, controller, credentials, uid, entity,
  JSON or a raw `{error}`, in either language [NNg: human-readable language, no jargon; PL: write for your audience].
- **English uses sentence case** for every element. Title Case is not used [Apple Writing: choose one style per element
  type and keep it; R: most newer strings already use sentence case].

## 2. Messages: what happened, then what to do

| Part | Rule | Source |
| --- | --- | --- |
| Shape | One sentence says what happened. The next names the one step. At most two short sentences, one idea each. | NNg; PL: one idea per sentence; MatC §3 |
| Only what acts | Keep only the details the person needs to act: a row number, a field's name. Do not restate what the screen already shows: a dialog about a record says «هذا السجل» once. A chain of steps ("edit the record, scan again, make final, send again") becomes the one action plus «ثم أرسل السجل». | NNg: concise, precise; PL: omit unnecessary words; Apple Writing: be brief |
| From the person's side | Say what happened to the person's work: «رُفض هذا السجل…», «لم يُرسل…», «لم يُستلم…». Never name the server («السيرفر», «الخادم», "the server") in a message; the person cannot act on it. No current text needs to; a text where the person must act on the server itself would be listed here. | NNg: no internals; [R] the person's view |
| Refused | A refusal is «رُفض» / «مرفوض» ("refused"), never «لم يقبل». | [R] one word per thing; reviewer's decision 2026-12-29 |
| The fix | An error names the fix, or whom to tell. A message that blocks the person always gives a way on. | NNg: constructive advice; Apple Writing |
| Next step | The step uses the imperative, second person singular («زامن»، «افتح السجل»، «حاول مرة أخرى»). See D2. | MS 2.1.3 (imperative, not «قم بـ») |
| Could not | Could not / cannot → «تعذّر…». Failed → «فشل…», only for a status. | MS 5.4.1 standard phrases |
| A button named in text | Quote the button's own label: «اضغط «مزامنة الآن»» / "Tap Sync now". Making a record final is «اضغط «بيانات نهائية»», never «اجعله نهائيًا» (D3). | MatC §6: refer to a control by its label; MS 4.1.5 |
| Whom to tell | A technical problem goes to «مسؤول النظام» ("your system administrator"), scan problems included (D5). A work or data decision goes to «مشرفك» ("your supervisor"). Never write «المشرف», «المسؤول» alone or «الدعم». | 09-production-boundaries (UI glossary) |
| Repeats | Add «وإن تكرر، فأبلغ …» / "if it keeps happening, tell …" only when the step may not fix it: an unknown failure, or a sync that may not bring access back. When the step is the fix (sync, then send), stop at the step. One wording everywhere. | [R] one pattern per job; the length rule above |
| Again | Use «مرة أخرى» everywhere, never «من جديد». | [R] one word per thing |
| Questions | A confirmation asks a question with «؟» and offers the action's own verb on its button, never «موافق» or «نعم». | Apple Alerts; NNg UI copy |
| Progress | «جارٍ + masdar…» with the ellipsis character «…» («جارٍ الإرسال…»). | MS 4.1.14 (ellipsis); [R] the app's form |

Messages about a record follow the existing test rule: a record the server answers about is «هذا السجل», never «هذه
الاستمارة» (`generic_wording_test`).

## 3. Buttons and other controls

- **Buttons, menu items, tooltips and spoken labels use the masdar (verbal noun), never the imperative.** The masdar is
  short and has no gender, and Microsoft asks for it in tooltips. The imperative is masculine, so a label in that form
  addresses only men [MS 3.1]. Most of the app's buttons already use it («حفظ»، «حذف»، «نقل»، «إضافة»، «إلغاء»), and the
  scan-flow design chose it (§0). English uses the bare verb [NNg UI copy: lead with verbs; Apple Writing, Buttons].
  One deliberate exception: the finalize button keeps «بيانات نهائية» (D3).
- **Never attach a pronoun suffix to a button.** «افتحه» becomes «فتح السجل» and «احذفها واحفظ» becomes «حذف وحفظ» [R: a
  suffix needs the sentence it came from, and the button has none].
- **Add an object only when the verb alone is ambiguous:** «حذف الصف» beside «حفظ», «مسح الباركود» (because «مسح» alone also
  means "erase"). Use 2 to 4 words at most [NNg UI copy; scan design §0].
- **The same action has the same label everywhere, and different actions have different labels** [NNg UI copy;
  MatC §6]. Use «موافق» only to close a purely informational dialog [Apple Alerts]. Cancelling is always «إلغاء».
- **Titles and prompts are not buttons.** A sheet or dialog title names its task with a noun or masdar («نقل السجل»،
  «تأكيد المكان»). A prompt that asks for a choice is an instruction, in the imperative («اختر المكان») [R: it is a
  sentence addressed to the person].
- **Hints describe the value or give an example.** They never name a data type («قيمة منطقية»، «عدد صحيح موجب») [Apple
  Writing: hints in text fields].

**The app's verb list** (D1 lists the forms that change):

| Action | Arabic | English | Replaces |
| --- | --- | --- | --- |
| save · save and check | حفظ · حفظ وتحقق | Save · Save and check | |
| make the record final | بيانات نهائية (D3: the exception to D1) | Final data | «جعل السجل نهائيًا»; "Finalize the Data" |
| delete · delete row · delete and save | حذف · حذف الصف · حذف وحفظ | Delete · Delete row · Delete and save | «احذفها واحفظ»; «تأكيد» on delete dialogs |
| leave without saving | خروج دون حفظ | Leave without saving | «اخرج دون حفظ», «تجاهل», «إغلاق وحذف» |
| keep editing | متابعة التعديل | Keep editing | |
| cancel · close · done · OK | إلغاء · إغلاق · تم · موافق | Cancel · Close · Done · OK | |
| open · open the record | فتح · فتح السجل | Open · Open record | «افتحه», «استعراض», «عرض» (for a record) |
| expand · collapse a group (summary) | توسيع · طيّ | Expand · Collapse | «فتح» (for a group); "Unfold", "Fold" |
| edit | تعديل | Edit | |
| add · add a row · add a record | إضافة · إضافة صف · إضافة سجل | Add · Add row · Add record | «جديد», «استمارة جديدة» as a button |
| send · share · move | إرسال · مشاركة · نقل | Send · Share · Move | |
| continue · back · try again | متابعة · رجوع · إعادة المحاولة | Continue · Back · Try again | «أعد المحاولة» on a button |
| sync now · stop | مزامنة الآن · إيقاف | Sync now · Stop | «زامن الآن», «إيقاف والمزامنة لاحقًا» |
| start · choose another place | بدء · اختيار مكان آخر | Start · Choose another place | «ابدأ», «اختر مكانًا آخر» |
| update · restart | تحديث · إعادة التشغيل | Update · Restart | |
| log in · log out · leave practice | تسجيل الدخول · تسجيل الخروج · إنهاء التدريب | Log in · Log out · Leave practice | "Login", "LOG OUT" |
| reset · add a filter · add a level | إعادة الضبط · إضافة تصفية · إضافة مستوى | Reset · Add a filter · Add a level | |
| copy | نسخ | Copy | «نسخ للحافظة» |
| scan · type the code · type the count · use the code | مسح الباركود · كتابة الرمز · كتابة العدد · استخدام الرمز | Scan barcodes · Type the code · Type the count · Use the code | «إدخال يدوي» |
| finish · resume scanning · undo · open settings | إنهاء · متابعة المسح · تراجع · فتح الإعدادات | Finish · Resume scanning · Undo · Open settings | |
| use existing · add anyway · record again | استخدام الموجود · إضافة على أي حال · تسجيل مرة أخرى | Use existing · Add anyway · Record again | |
| not now (leave the record a draft) | ليس الآن | Not now | |

## 4. Terms: one word per thing

This table extends the UI glossary in `09-production-boundaries` (lines 178-212). The scan-flow design (§0) and the
grouping glossary (`CONTEXT.md`, the design's screen copy) define their feature words. The terms that conflicted were
decided on 2026-12-29 (§7); none is open.

| Thing | Arabic | English | Not (Arabic) | Not (English) |
| --- | --- | --- | --- | --- |
| place (org unit, any level) | المكان / الأماكن | place | وحدة تنظيمية، الكيان، قرية | org unit, organisation unit |
| a team's places (assignments) | أماكن العمل | work places | المهام، مهمة، تعيين | assignment |
| form · its version | الاستمارة · نسخة الاستمارة | form · form version | النموذج، الإستمارة، إصدار (for a form) | form template |
| record | السجل / السجلات | record | مدخلات، بيانات مرسلة، الاستمارة (for a record) | submission, entity, instance, item |
| row (of a repeat) | الصف / الصفوف | row | عنصر (for a row), بند | item |
| list · list entry | القائمة · عنصر | list · entry | إدخال، مرجع (on screen) | reference, item |
| field · value | الحقل · القيمة | field · value | عنصر بيانات | data element |
| phone | الهاتف | phone | الجهاز (except the desktop build's two messages), الموبايل | device |
| sync · start one · the step | المزامنة · مزامنة الآن (button) · زامن (in a message, with no object) | sync · Sync now · Sync | التحديث الآن، زامن الآن (button)، زامن الإعدادات | Sync Now, Sync the settings |
| the app's Settings screen | الإعدادات | Settings | التفضيلات (for the screen) | Preferences |
| server | not named in a message (§2) | — | السيرفر، الخادم (in a message) | the server (in a message) |
| supervisor · system administrator | مشرفك · مسؤول النظام | your supervisor · your system administrator | المشرف، المسؤول، الدعم | Administrator, support |
| team · activity | الفريق · النشاط | team · activity | | |
| record states (one record, D4) | مسودة · نهائي · جارٍ الإرسال · مُرسل · مرفوض · فشل الإرسال | Draft · Final · Sending · Sent · Refused · Send failed | نهائية، مرسلة (for one record), فشل مزامنة | Finalized, Sync Failed |
| refused (by the server) | رُفض · مرفوض | refused | لم يقبل | did not accept |
| password | كلمة المرور | password | كلمة السر | |
| app version | الإصدار | version | نسخة (for the app) | |
| total | الإجمالي, everywhere («الإجمالي: 201 من 607» on the scan counter) | Total | المجموع | |
| open (a record) · view (summary settings) · a group | فتح · العرض · توسيع / طيّ | Open · View · Expand / Collapse | استعراض، عرض (for opening a record)، فتح (for a group) | Unfold, Fold |
| a summary line | سطر / أسطر | line | صف (for a summary line) | row (for a summary line) |
| tell · choose · again | أبلغ · اختر · مرة أخرى | tell · choose · again | أخبر · حدد (to choose a value) · من جديد | select (to choose a value) |
| scan words | ملصق · باركود · الرمز · التشغيلة · تاريخ الإنتاج · العدد · ممسوح / مكتوب · مكرر | label · barcode · code · batch · production date · count · scanned / typed · duplicate · entry method («طريقة الإدخال») | كود، الكمية، رقم التشغيلة، الانتاج | GTIN, SSCC (on screen) |
| summary words | تجميع حسب · ثم حسب · لا يُجمع · الإجمالي · التصفية | Group by · Then by · Not added up · Total · Filter | | |
| practice | التدريب | practice | | demo (on screen) |

The test's bans stay. No text names an activity's own concepts (منزل، قرية، ناموسية…). «إدخال» means entering data,
never a list entry (`generic_wording_test`).

## 5. Numbers, plurals, direction, spelling

- **Use Latin digits (0-9)** [MS 4.1.12; scan design 1.7].
- **Counts read as Arabic counts them** [MS 4.1.11-4.1.12; `arabic_plurals_test`]:
  - 0 is a sentence without the number («لا توجد سجلات»).
  - 1 is the word («سجل واحد»), and 2 is the dual («سجلان»).
  - 3-10 take the plural (few, «3 صفوف»).
  - 11-99 take the singular with tanwīn (many, «11 صفًا»), and 100-102 the plain singular (other, «100 صف»).
  - Every `few{}` needs its `many{}`. A count beside a word the form supplies uses «label: N» and is never inflected
    (scan design §0).
- **Write tanwīn on the alif:** «نهائيًا», not «نهائياً» [MS 4.1.7].
- **Write the hamza right:** «الاستمارة، الاسم، الاتصال» (hamzat al-waṣl), but «الأسبوع، الإنتاج، إخفاء» (hamzat al-qaṭʿ)
  [MS 4.1.9].
- **Use Arabic punctuation:** «،» «؛» «؟», with no space before and one after [MS 4.1.14]. Quote UI labels and names in
  «…». MS uses straight quotes, but the app already uses «» throughout [R: change one thing at a time].
- **Isolate every code, number with brackets, Latin name, or placeholder that may hold one**, with FSI…PDI (U+2068…U+2069)
  or LRI…PDI. This keeps `(00)`, `E4122` and `v3` in order inside an Arabic line [scan design 2.4; the grouping strings
  already do it].
- **Build no sentence by joining strings in code** (`'$value! ${…}'`, `'${s.team} ${code}'`). A whole sentence lives
  in the arb with placeholders, so each language can order it [MS 5.4.1: placeholders; R].

## 6. Length at 360 dp

Width per character over the app's own strings at 14 sp [M]: Arabic 5.6 dp (Noto Naskh Arabic) to 6.2 dp (Noto Sans
Arabic), English 7.0 dp (Noto Sans). The app declares Rubik but bundles no font file, so Android draws its system
font. The slots below are Flutter's Material 3 defaults at 360 dp [R]. The limits hold at text 1.3, the size field
users often set (scan design 2.1).

| Slot | Width for text | Arabic max | English max | When over |
| --- | --- | --- | --- | --- |
| Dialog button, two in a row | ~88 dp | 11 | 9 | the row stacks (Flutter's OverflowBar); the row editor's three-button dialog stacks already, so keep its labels short |
| Full-width button (sheet, bottom bar) | ~280 dp | 34 | 29 | wraps: shorten |
| Snackbar text, with an action | ~250 dp × 2 lines | 60 | 54 | two lines at most [M1 Snackbars: 80 dp multi-line] |
| Snackbar text, no action | ~328 dp × 2 lines | 80 | 72 | |
| Scan strip: title · body | ~296 dp: 1 line · 2 lines | 36 · 72 | 32 · 64 | three lines at text 2.0 (scan design 1.8) |
| Badge, chip, column heading | — | 12 | 12 | |
| App bar title (22 sp, clamped at 1.34) | ~220 dp | 18 | 16 | |
| Dialog or sheet body | — | 2 sentences, ~140 | ~140 | split into steps or a second screen [Apple Writing] |

## 7. Decisions

Made on 2026-12-29 by the reviewer of this guide's first draft. The audit applies all of them.

- **D1. Every button uses the masdar.** Accepted, for the reasons in §3. It changes «زامن الآن» (to «مزامنة الآن»),
  «ابدأ», «افتحه», «احذفها واحفظ», «اخرج دون حفظ» and «أبقها جديدة». 09's glossary still lists «زامن الآن»; it changes
  when the glossary moves into this guide. One test phrase changes (§8).
- **D2. The next step in a message uses the imperative.** Accepted. MS 2.1.3 asks for the imperative over «قم بـ».
  MS 3.1 asks new content to be gender-neutral, which would mean «يمكنك + masdar» and longer, more nominal sentences,
  the translated feel this pass removes. Revisit if operations report that women in the teams find it off.
- **D3. The finalize button keeps «بيانات نهائية»: a deliberate exception to D1.** It is the users' learned word. Teams
  have pressed it since 6.1.x, and renaming a known command means retraining 600+ teams [NNg: match the users'
  language]. Messages name it by its label: «ثم اضغط «بيانات نهائية»», never «اجعله نهائيًا». The completion sheet's
  title is «هل السجل جاهز للإرسال؟».
- **D4. Record states agree with «السجل».** Accepted. A state shown for one record is masculine: «نهائي»، «مُرسل»،
  «مرفوض». A count of records keeps the plural's agreement («سجلات غير مرسلة»).
- **D5. Scan problems go to «مسؤول النظام».** Supervisors cannot change a form's scan settings, and a reader that fails
  is a technical problem. This covers `scanReaderFailedBody` and `scanSettingsRefused`. Measured on the scan branch:
  typed entry goes through the same reader (`typed_entry_dialog.dart:203`, `:288`), so when the reader fails, typing
  fails too. The branch's text is right that both fail. The scan design's R7a step, "type the code", needs correcting.
- **Terms.** These are in §4:
  - «زامن», with no object.
  - «الإجمالي» everywhere.
  - «فتح» opens a record, and «توسيع / طيّ» opens and closes a group.
  - «سطر / أسطر» for the summary's lines.
  - "Entry method" in English.
  - «أبلغ», «اختر», «مرة أخرى», «كلمة المرور», and «رُفض / مرفوض» for a refusal.
- **The server is not named in messages** (§2).

## 8. Tests this guide touches

- `generic_wording_test`: every rule holds, and one fixed phrase changes. `hiddenCheckFailedBody` must contain «اخرج
  دون حفظ ثم افتح السجل». Under D1 the message names the button by its label instead («لم يُحفظ شيء. اضغط «خروج دون
  حفظ»، ثم افتح السجل مرة أخرى.»), so the expected phrase becomes «خروج دون حفظ»، ثم افتح السجل». The English stays
  "Leave without saving, then open". The other fixed phrases are kept in the shortened texts.
- `arabic_plurals_test`: every rule holds. The proposed plurals keep few and many. The pinned outputs of
  `hiddenDropRows`, `hiddenDropInRows`, `splitRest`, `splitTo`, `splitInnerRows` and `placementEntriesNotOnPhone` do
  not change.

## 9. Issue codes (used in audit.csv)

| Code | Meaning | Rule |
| --- | --- | --- |
| MSG-LONG | More than two sentences, more than one idea in a sentence, or over its slot (§6) | §2, §6 |
| MSG-INTERNAL | Names internals or jargon, or shows a raw `{error}` | §1 |
| MSG-NOSTEP | Does not say what to do or whom to tell | §2 |
| MSG-TONE | "!", «يرجى» / "please", blame, apology, or a vague "something went wrong" | §1, §2 |
| MSG-WHO | Sends the person to the wrong one: supervisor or system administrator | §2 |
| LEN | A label over its slot (§6) | §6 |
| BTN-FORM | A button that is not a masdar (imperative or plain noun); in English, not a verb | §3 |
| BTN-SUFFIX | A pronoun suffix on a button | §3 |
| BTN-SAME | One action with two labels, or one label for two actions | §3 |
| BTN-VAGUE | «موافق» / «تأكيد» / «نعم» where the action's own verb fits | §3 |
| TERM | A word off the glossary, the server named in a message, or «لم يقبل» for a refusal | §2, §4 |
| REG | Formal or stiff register («يرجى»، «قم بـ»، «يتسنى»، «تم» + masdar، «الخاص بك»، «من فضلك») | §1 |
| CALQUE | English structure or a word-for-word translation | §1 |
| SPELL | Spelling, hamza, tanwīn placement, a typo | §5 |
| PLURAL | A count read wrongly (0, 1, 2, few, many) | §5 |
| AGREE | Gender or number agreement outside counts | §4, §5 |
| DIR | A code, number or Latin text not isolated in an Arabic line | §5 |
| COMPOSE | A sentence assembled in code from pieces | §5 |
| EN | The English: Title Case, grammar, a placeholder name shown, or unclear wording | §1 |
| MISMATCH | The Arabic and the English say different things | §1 |
| HINT | A field hint that names a data type instead of describing the value | §3 |
| DEAD | No reachable use: remove it in its own commit, with the evidence | [R]: an unused key misleads the next translator; remove it in its own commit |
| HARD | Hard-coded in Dart, not in the arb | §5 |
| CHECK | Meaning or screen unsure: needs a look at the screen | — |

## Sources

- **[MS]** Microsoft, *Arabic Localization Style Guide* (ara-sau), from Microsoft Learn, "Localization style guides":
  https://learn.microsoft.com/en-us/globalization/reference/microsoft-style-guides (PDF: https://aka.ms/arabic-styleguide).
  The sections cited are 2.1-2.2.4 (voice, flexibility, words to avoid, imperative over «قم بـ», possessives,
  addressing the user), 3.1 (gender-neutral masdar; verbal nouns in tooltips), 4.1.5, 4.1.7, 4.1.9, 4.1.11-4.1.16 and
  5.4.1 (standard error phrases, placeholders).
- **[Apple Writing]** https://developer.apple.com/design/human-interface-guidelines/writing ·
  **[Apple Alerts]** …/alerts · **[Apple Buttons]** …/buttons
- **[MatC]** Google, *Material's Communication Principles: Intro to UX Writing* (codelab):
  https://codelabs.developers.google.com/codelabs/material-communication-guidance ·
  **[M1 Writing]** https://m1.material.io/style/writing.html · **[M1 Snackbars]**
  https://m1.material.io/components/snackbars-toasts.html. The Material 3 pages (m3.material.io) render only in a
  browser and could not be read, so none of their text is relied on here.
- **[NNg]** Nielsen Norman Group, *Error-Message Guidelines*: https://www.nngroup.com/articles/error-message-guidelines/ ·
  **[NNg UI copy]** *UI Copy: UX Guidelines for Command Names and Keyboard Shortcuts*: https://www.nngroup.com/articles/ui-copy/
- **[PL]** plainlanguage.gov, now https://digital.gov/guides/plain-language (principles: write for your audience;
  writing: active voice, present tense, hidden verbs; clear and short: one idea per sentence; style: positive
  language).
- Repository: `docs/agent-context/09-production-boundaries-and-work-strategy.md:178-212` (UI glossary),
  `test/core/generic_wording_test.dart`, `test/core/arabic_plurals_test.dart`, the scan-flow design §0 and 2.4
  (`origin/docs/scan-flow-design`), and the grouping glossary and screen copy (`origin/docs/summary-grouping-design`).

**Where this guide lives.** This file is `docs/agent-context/13-ui-copy-style-guide.md`. After review:
- move 09's UI glossary (lines 178-212) into §4, so the topic has one owner, and leave a link in 09;
- add one pointer in `AGENTS.md`'s "UI changes" item, and one in `agents-onboarding.md`'s reading list;
- rename the reference in `generic_wording_test`'s test name from "09-production-boundaries" to this file.
