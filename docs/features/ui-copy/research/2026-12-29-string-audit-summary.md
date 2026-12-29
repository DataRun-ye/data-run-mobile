# UI copy audit: summary (2026-12-29)

Role: research, the evidence behind [`docs/agent-context/13-ui-copy-style-guide.md`](../../../agent-context/13-ui-copy-style-guide.md)

Status: SNAPSHOT AT develop [`b9a1b292`](https://github.com/DataRun-ye/data-run-mobile/commit/b9a1b292922d4d1b733c3ef1bcf94929f5da738f), `feat/scan-continuous` [`1872d6ff`](https://github.com/DataRun-ye/data-run-mobile/commit/1872d6ff1797a371764419f86d5b96dc9fd13b6e) (its strings unchanged since [`3e9fbd6e`](https://github.com/DataRun-ye/data-run-mobile/commit/3e9fbd6e1e2e9c2417b8857a56e4793224ceed39)),
`feat/summary-grouping-part1` [`961fdc1b`](https://github.com/DataRun-ye/data-run-mobile/commit/961fdc1b54b6405f5d80464948109f83ee26c25f). Round 3 applies an independent review; each finding was checked against the
code before it was taken.

Scope: the audit has 697 rows ([`2026-12-29-string-audit.csv`](2026-12-29-string-audit.csv)):
- 566 develop keys;
- 92 keys pending on [`feat/scan-continuous`](https://github.com/DataRun-ye/data-run-mobile/tree/1872d6ff1797a371764419f86d5b96dc9fd13b6e), the scan branch (PR [#49](https://github.com/DataRun-ye/data-run-mobile/pull/49));
- 14 keys pending on [`origin/feat/summary-grouping-part1`](https://github.com/DataRun-ye/data-run-mobile/tree/961fdc1b54b6405f5d80464948109f83ee26c25f);
- 21 hard-coded strings;
- 4 rows for a key's second use, split from its row: `generalErrorTitle (fallback)`, `permissionDenied (camera)`,
  `keepEditing (new)` and the dead `syncFailed (syncError path)`.

**417 rows have an issue; 280 are fine as they stand.** (Counts of the whole audit; the pass is scoped below.)
- 259 rows have a rewrite, and each carries at least one issue code.
- 146 rows are dead: no reachable use, and not looked up by name ([guide §8](../../../agent-context/13-ui-copy-style-guide.md#8-keys-looked-up-by-name)). They get no rewrite.
- Live rows with an issue: 248 on develop, 20 on the scan branch, 3 on the grouping branch.

## Scope of the pass (owner, 2026-12-29)

After seeing the audit, the owner narrowed the pass to what worried them: button names, and the strings of the latest
versions and of the pending branches. The `scope` column marks each row:
- `in`: created in 6.1.2 or later: a key new since v6.1.1, a key whose Arabic changed since v6.1.1 (its wording is
  6.1.2's or 6.1.3's), a pending branch's key, or a hard-coded string new since v6.1.1. Where it shows does not matter:
  the form, its save sheet and field errors included.
- `in-button`: an older string shown on a button, a dialog or sheet action, a menu item or an icon button's tooltip.
  Only its label is corrected (`finalData`: the button's English only; the sheet's title stays).
- `in-pick`: an older string whose rewrite the owner kept, one by one, from the page.
- `left`: an older string. It stays as it is, the form's strings, its save sheet and its field errors included; its
  rewrite stays here as evidence for later.
- `dead`: removed in its own commit, with the evidence (`syncSummaryTitle` joined: its only use is commented out).

| Scope | Rows | With a rewrite |
| --- | --- | --- |
| in | 337 | 109 |
| in-button | 24 | 24 |
| in-pick | 53 | 52 |
| left | 136 | 72 |
| dead | 147 | — |

Two rows are retired by a code change rather than reworded (checked on the code, 2026-12-30): `validationError`
(the record shows `submissionServerError`'s text, other requests `generalErrorMessage`'s) and `configurationReady` (the
sync ring shows its n/m counter until the run completes). Each one's text was false where it shows.

Whom to tell: every such step now names «مسؤول النظام» / "your system admin" ([guide D5](../../../agent-context/13-ui-copy-style-guide.md#7-decisions), widened by the owner): a
supervisor is a role in one activity and can change none of what these messages report. 32 rewrites changed with it.

`generalErrorMessage` held English in the Arabic file, so every unknown error showed Arabic readers an English
sentence; the owner kept its rewrite (in-pick).

## Issue codes

| Code | Meaning | Rule | Rows |
| --- | --- | --- | --- |
| DEAD | No reachable use: remove it in its own commit, with the evidence | [R] an unused key misleads the next translator | 146 |
| EN | The English: Title Case, grammar, a placeholder name shown, or unclear wording | [§1](../../../agent-context/13-ui-copy-style-guide.md#1-readers-and-voice) | 92 |
| TERM | A word off the glossary, the server named, «لم يقبل», or «رُفض» for a failure that is sent again | [§2](../../../agent-context/13-ui-copy-style-guide.md#2-messages-what-happened-then-what-to-do), [§4](../../../agent-context/13-ui-copy-style-guide.md#4-terms-one-word-per-thing) | 71 |
| SPELL | Spelling, hamza, tanwīn placement, a typo | [§5](../../../agent-context/13-ui-copy-style-guide.md#5-numbers-plurals-direction-spelling) | 48 |
| MSG-LONG | More than two sentences, more than one idea in a sentence, or over its slot | [§2](../../../agent-context/13-ui-copy-style-guide.md#2-messages-what-happened-then-what-to-do), [§6](../../../agent-context/13-ui-copy-style-guide.md#6-length-at-360-dp) | 46 |
| MSG-INTERNAL | Internals or jargon, or a raw `{error}` | [§1](../../../agent-context/13-ui-copy-style-guide.md#1-readers-and-voice) | 31 |
| MISMATCH | The Arabic and the English say different things | [§1](../../../agent-context/13-ui-copy-style-guide.md#1-readers-and-voice) | 28 |
| CALQUE | English structure or word-for-word translation, a bare masdar question («تسجيل الخروج؟») included | [§1](../../../agent-context/13-ui-copy-style-guide.md#1-readers-and-voice), [§2](../../../agent-context/13-ui-copy-style-guide.md#2-messages-what-happened-then-what-to-do) | 26 |
| REG | Formal, stiff or purist register («يرجى»، «قم بـ»، «تم» + masdar، «الخاص بك»، «الرئيسة») | [§1](../../../agent-context/13-ui-copy-style-guide.md#1-readers-and-voice) | 26 |
| DIR | A code, number, Latin text or placeholder not isolated in an Arabic line | [§5](../../../agent-context/13-ui-copy-style-guide.md#5-numbers-plurals-direction-spelling) | 23 |
| COMPOSE | A sentence assembled in code from pieces | [§5](../../../agent-context/13-ui-copy-style-guide.md#5-numbers-plurals-direction-spelling) | 21 |
| HARD | Hard-coded in Dart, not in the arb | [§5](../../../agent-context/13-ui-copy-style-guide.md#5-numbers-plurals-direction-spelling) | 20 |
| HINT | A field hint that names a data type or gives an order instead of describing the value | [§3](../../../agent-context/13-ui-copy-style-guide.md#3-buttons-and-other-controls) | 17 |
| BTN-FORM | A button that is not a masdar; in English, not a verb | [§3](../../../agent-context/13-ui-copy-style-guide.md#3-buttons-and-other-controls) | 15 |
| MSG-NOSTEP | Says neither what to do nor whom to tell | [§2](../../../agent-context/13-ui-copy-style-guide.md#2-messages-what-happened-then-what-to-do) | 11 |
| CHECK | Meaning or screen unsure: needs a look at the screen | — | 10 |
| MSG-TONE | "!", «يرجى» / "please", blame, apology, or a vague "something went wrong" | [§1](../../../agent-context/13-ui-copy-style-guide.md#1-readers-and-voice), [§2](../../../agent-context/13-ui-copy-style-guide.md#2-messages-what-happened-then-what-to-do) | 10 |
| BTN-SAME | One action with two labels, or one label for two actions | [§3](../../../agent-context/13-ui-copy-style-guide.md#3-buttons-and-other-controls) | 9 |
| AGREE | Gender or number agreement outside counts | [§4](../../../agent-context/13-ui-copy-style-guide.md#4-terms-one-word-per-thing), [§5](../../../agent-context/13-ui-copy-style-guide.md#5-numbers-plurals-direction-spelling) | 7 |
| PLURAL | A count read wrongly (0, 1, 2, few, many) | [§5](../../../agent-context/13-ui-copy-style-guide.md#5-numbers-plurals-direction-spelling) | 6 |
| BTN-SUFFIX | A pronoun suffix on a button | [§3](../../../agent-context/13-ui-copy-style-guide.md#3-buttons-and-other-controls) | 3 |
| BTN-VAGUE · MSG-WHO · LEN | «موافق» / «تأكيد» / «نعم» where the action's verb fits · the wrong person to tell · a label over its slot | [§3](../../../agent-context/13-ui-copy-style-guide.md#3-buttons-and-other-controls) · [§2](../../../agent-context/13-ui-copy-style-guide.md#2-messages-what-happened-then-what-to-do) · [§6](../../../agent-context/13-ui-copy-style-guide.md#6-length-at-360-dp) | 2 · 2 · 1 |

**Length, in words.** It covers 187 live texts whose current wording has five or more words in either language; hard
coded strings and rows holding several texts are left out. A plural counts its longest branch, and a placeholder one
word. "After" is the rewrite where there is one, else the current text.

| | Median, all | Longest | 90th percentile | Over 15 words | Median of the rewritten |
| --- | --- | --- | --- | --- | --- |
| Arabic, before → after | 7 → 8 | 32 → 23 | 20 → 14 | 36 → 14 | 12 → 10 (113 texts) |
| English, before → after | 10 → 9 | 42 → 31 | 27 → 19 | 52 → 35 | 14 → 13 (101 texts) |

The cut is in the long tail. The Arabic median gains a word: messages that named no step now name one, and round 3
put back facts the first cut dropped and the «بيانات نهائية» step. Every message keeps to two sentences.

## The 20 worst, before → after

1. `generalErrorMessage`: the Arabic file holds English ("The application has encountered an unknown error…") → «تعذّر إكمال العملية. حاول مرة أخرى، وإن تكرر، فأبلغ مسؤول النظام.»
2. `trueOnlyFieldHint`, `progressFieldHint`: the English hint shows the key name "fieldHintText" → "Tick to confirm", "Choose the status"
3. `makeFormFinalOrSaveBody`: «قم بتعيين الاستمار كنهائية حتى يتسنى لك إرسالها، أو اختر (ليس الآن) لحفظها كمسودة إلى وقت لاحق!» → «اضغط «بيانات نهائية» ليصبح السجل جاهزًا للإرسال، أو «ليس الآن» ليبقى مسودة.»
4. `refusedScannedCodeAtRow` (31 → 16 words): «لم يقبل السيرفر هذا السجل: … ثم اجعله نهائياً وأرسله من جديد.» → «رُفض رمز الملصق في الصف {row}. امسح الملصق الصحيح أو احذف الصف، ثم اضغط «بيانات نهائية».»
5. `noAuthenticatedUser`: «بيانات الاعتماد المقدمة لا تطابق مستخدمًا سبق وأن سجل…», for a stored login that is gone → «لم يعد تسجيل دخولك محفوظًا على هذا الهاتف. سجّل الدخول مرة أخرى.»
6. `submissionHouseholdUnknown` (24 → 19): «لم يقبل السيرفر هذا السجل: فيه عنصر قائمة لا يعرفه السيرفر…», though the phone sends it again → «لم يُرسل هذا السجل: فيه عنصر غير معروف. اختره من القائمة أو أضفه مرة أخرى، ثم اضغط «بيانات نهائية».»
7. `generalErrorTitle`: «حدث خطأ ما» is the whole message for 12 error codes → the panel's title «تعذّر العرض», with item 1 as the message
8. `signingOutWarning` (21 → 8): the body asked again what the title asks → «يبقى عملك على الهاتف، حتى ما لم يُرسل.» under «هل تريد تسجيل الخروج؟»
9. `placementRowsVisibility` (32 → 23): «…ولا يمكن أخذ ذلك إلى سجل جديد: قد تختفي فيه وتضيع عند حفظه…» → «قد تختفي هذه الصفوف في سجل جديد، لأن ظهورها يعتمد على ⁨{names}⁩. انقل السجل كله إن كان للمكان الآخر، وإلا فاطلب من مشرفك.»
10. `submissionHouseholdNotInVillage` (26 → 18): «… زامن الإعدادات، ثم عدّل السجل واختره من القائمة، ثم اجعله نهائياً وأرسله من جديد.» → «لم يُرسل هذا السجل: فيه عنصر ليس من قائمة مكانه. زامن واختره من القائمة، ثم اضغط «بيانات نهائية».»
11. `networkConnectionFailed`: «فشل في الاتصال بالشبكة. يرجى التحقق من الاتصال والمحاولة مرة أخرى.» → «تعذّر الاتصال. تأكد من الإنترنت، ثم حاول مرة أخرى.»
12. `confirmDeleteItemsSelected`: «سيتم حذف {count} عنصر، هل أنت متأكد؟» → in full plural forms, e.g. «تُحذف 3 سجلات من هذا الهاتف.»
13. `closeWithoutSaving`: «إغلاق وحذف؟» (the English says "Close without saving?") → «هل تريد الخروج دون حفظ؟»
14. `home`: «الرئيسة», the purist form few field readers expect → «الرئيسية»
15. `reassigned`: «إعادة تعيين فريق آخر» ("re-assign another team") → «مُسنَد لفريق آخر»
16. `rescheduled`: «جدولة» ("scheduling") → «مؤجَّل»
17. `booleanFieldHint`: «أدخل قيمة منطقية» / "Enter a Boolean" → «نعم أو لا» / "Yes or no"
18. `splitOpenNew`: «افتحه» → «فتح السجل»
19. `syncFailed`: «فشل مزامنة», on a record that failed to send → «فشل الإرسال»
20. `copiedToClipboard`: «تم نسخ {value} للحافظة» / "{value} is Copied To Clipboard" → «نُسخ: ⁨{value}⁩» / "Copied: {value}"

## Decided

**Round 2:** [D1-D5](../../../agent-context/13-ui-copy-style-guide.md#7-decisions) and the terms ([guide §7](../../../agent-context/13-ui-copy-style-guide.md#7-decisions)).

**Round 3, from the review, each checked in code** (guide [§2](../../../agent-context/13-ui-copy-style-guide.md#2-messages-what-happened-then-what-to-do)-[§4](../../../agent-context/13-ui-copy-style-guide.md#4-terms-one-word-per-thing), [§8](../../../agent-context/13-ui-copy-style-guide.md#8-keys-looked-up-by-name)):
- «رُفض» only for the codes the phone treats as final (E4117, E4118, E4123, E4127; E4130 on the scan branch); every
  other failure is «لم يُرسل…». `submissionRejected` (E4110), `submissionHousehold*`, `submissionFormVersionNotOnServer`
  and `submissionServerError` change with it.
- After an edit, the step is «ثم اضغط «بيانات نهائية»». Ten rows now end with it: the four `refusedScannedCode*`,
  `refusedInvalidHousehold`, `refusedHouseholdRepeated`, `notSentInvalidHousehold`, `submissionHouseholdNotInVillage`,
  `submissionHouseholdUnknown` and `splitLeftEmpty`. `makeFormFinalOrSaveBody` no longer says finalizing sends
  («ليُرسل»): sending is the records table's «إرسال».
- A label is quoted only where the button is; a confirmation asks «هل تريد…؟» once; «إعدادات الهاتف» where
  «الإعدادات» alone is unclear; the by-name lookups are listed.

**Not taken from the review, and why** (each in its row's note):
- `submissionRejected`: no «بيانات نهائية». E4110 is raised only for the record's place, so an edit cannot help; the
  step is sync.
- `generalErrorTitle (fallback)`: no new key. `generalErrorMessage` already holds the text.
- `keepEditing`: one shared key for both dialogs, not a second key for one label.
- `signingOutWarning`: no «هل تريد…؟» in the body, because the dialog's title asks it.
- `hiddenDropLeaveNote`: kept as it is, not «تعديلاتك الأخيرة»: "latest" can read as the last saved edits.
- `referenceUidInvalid`: «العنصر المختار», not «القيمة المختارة», the glossary's word for a list entry.
- `refusedScannedCodeInRow`: the arb adds no isolation marks, because the code passes `{row}` and `{field}` isolated.

## Dead paths, for one removal commit

- The E4111-E4116 mappings ([`d_error_localization.dart:100-105`](../../../../lib/commons/errors_management/d_error_localization.dart#L100-L105)) and the keys `submissionNotFound`,
  `submissionFormMissing`, `submissionTeamMissing` and `submissionFormVersionConflict`. data-run-api never raised these
  codes ([`e9a9e8d9`](https://github.com/DataRun-ye/data-run-api/commit/e9a9e8d9e75a5087db2c38841fc0f8cc583d9820)) and does not declare them on main or on [v6.5.12](https://github.com/DataRun-ye/data-run-api/releases/tag/v6.5.12), [v6.5.13](https://github.com/DataRun-ye/data-run-api/releases/tag/v6.5.13) or [v6.6.0](https://github.com/DataRun-ye/data-run-api/releases/tag/v6.6.0), so no stored answer holds
  them. The comment at [`:85-87`](../../../../lib/commons/errors_management/d_error_localization.dart#L85-L87) ("older answers") is wrong. Removing them edits [`generic_wording_test`](../../../../test/core/generic_wording_test.dart)'s [`aboutARecord`](../../../../test/core/generic_wording_test.dart#L73).
- `accountDisabled`, `databaseConnectionFailed`, `databaseQueryFailed`, and the mappings of `syncError`,
  `noActiveDatabaseInstance` and `noLoggedInUser`. No file in `lib/` raises these codes, and none has since
  `FailureSnapshot` began ([`c328713c`](https://github.com/DataRun-ye/data-run-mobile/commit/c328713c9179e7dc4f784a6d618402fdb0dfdb7f), [v6.0.0](https://github.com/DataRun-ye/data-run-mobile/releases/tag/v6.0.0)).
- Of the 146 dead rows, none is looked up by name. `atLeastErrorItemMustBeProvided` is in [`generic_wording_test`](../../../../test/core/generic_wording_test.dart)'s
  [`entering`](../../../../test/core/generic_wording_test.dart#L109) set, so removing it edits the test.

## Still open

- **Brand spelling.** The screens write "Datarun" ([`app_identity.dart`](../../../../lib/core/app_identity.dart#L4), [`88fc7a62`](https://github.com/DataRun-ye/data-run-mobile/commit/88fc7a62d447e28b9c667fb1e3a20d3096449ffb)), the docs "DataRun".
- **The scan design's [R7a](https://github.com/DataRun-ye/data-run-mobile/blob/79b4b7bca4088f3f5163f9c2da24c1b1989e6e05/docs/features/scan-flow/design.md?plain=1#L88).** Typed entry goes through the same reader ([`typed_entry_dialog.dart:203`](https://github.com/DataRun-ye/data-run-mobile/blob/1872d6ff1797a371764419f86d5b96dc9fd13b6e/lib/features/scanned_code/presentation/typed_entry_dialog.dart#L203), [`:288`](https://github.com/DataRun-ye/data-run-mobile/blob/1872d6ff1797a371764419f86d5b96dc9fd13b6e/lib/features/scanned_code/presentation/typed_entry_dialog.dart#L288)), so its
  step "type the code" needs correcting there.
- **Where the guide lives after review.** [09's UI glossary](../../../agent-context/09-production-boundaries-and-work-strategy.md?plain=1#L178-L212), which still lists «زامن الآن», moves into the guide, with
  pointers in [`AGENTS.md`](../../../../AGENTS.md) and the onboarding list and [`generic_wording_test`](../../../../test/core/generic_wording_test.dart)'s reference. This is tracker work.
- **Code follow-ups found:**
  - the zero-or-positive field's second `number()` validator shadows `min`'s text;
  - `validationError` and `configurationReady` are retired by code (see the [scope table](#scope-of-the-pass-owner-2026-12-29));
  - a 400, 406 or 409 that carries text shows the server's English text as it is (`serverFailure.detail`,
    [`d_error_localization.dart:55-57`](../../../../lib/commons/errors_management/d_error_localization.dart#L55-L57)), against [§2](../../../agent-context/13-ui-copy-style-guide.md#2-messages-what-happened-then-what-to-do);
  - the failure dialog shows «فشل الإرسال» twice when a stored failure cannot be read.
- **The pass's checks are settled** (2026-12-30, on the code; `reassigned` measured on its chip: it fits). Four unsure
  meanings remain among the rows left as they are: `error` (the error dialog's title), `synced` (a column heading),
  `trueOnlyFieldHint`, `fixedTableColumns` (a stray kasra in "ِActions").
- **The English labels** "Final data" and "Expand / Collapse" follow the Arabic decisions. They were not decided on
  their own.

## Hard-coded strings to move into the arb

**Sentences built in code** each become one arb message with placeholders:
- the cell error `'$value! …'` and the reference error `'$text! …'`, which also drop the "!";
- the field warning;
- the team and its code, at five sites: the place card and four data-layer joins ([`teams.provider.dart:72`](../../../../lib/data/teams.provider.dart#L72), [`:116`](../../../../lib/data/teams.provider.dart#L116),
  [`display_value_lookup.dart:38`](../../../../lib/core/element_instance/display_value_lookup.dart#L38), [`record_placement.dart:1787`](../../../../lib/data/record_placement.dart#L1787)), with the code isolated;
- `errorOpeningForm` with its reason;
- the version badge `'v${n}'`, which becomes «نسخة», isolated;
- the week and year compositions, and the week picker;
- `lastSync` with its time;
- the date of birth with its date;
- the row editor's title.

**Other strings:**
- The brand: [`main.dart`](../../../../lib/main.dart#L74)'s own `'Datarun'` reads the constant in [`app_identity.dart`](../../../../lib/core/app_identity.dart#L4), which stays Latin in every
  language.
- The drawer's version line is not isolated ([`app_drawer_version_item.dart:20`](../../../../lib/features/home/presentation/drawer/app_drawer_version_item.dart#L20)); the About page's is.
- The color menu shows English enum names ("M3 Baseline", "indigo"…) in every language ([`main_constants.dart:4-11`](../../../../lib/core/main_constants.dart#L4-L11)).
- `'Try Again'` ([`exception_indicator`](../../../../lib/commons/custom_widgets/exception_indicators/exception_indicator.dart#L98)) is dead: no caller passes `onTryAgain`.
- The server's English `detail` reaches the screen raw for badRequest and invalidData answers with no known code. Map it
  on the phone.
- The delete count, the About line and the language names stay as they are.
