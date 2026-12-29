# UI copy audit: summary (2026-12-29)

Role: research, the evidence behind `docs/agent-context/13-ui-copy-style-guide.md`

Status: SNAPSHOT AT develop `b9a1b292`, `feat/scan-continuous` `3e9fbd6e`, `feat/summary-grouping-part1` `961fdc1b`

Scope: the audit has 689 rows (`2026-12-29-string-audit.csv`):
- 566 develop keys;
- 92 keys pending on `feat/scan-continuous`, a local branch at 3e9fbd6e;
- 14 keys pending on `origin/feat/summary-grouping-part1`, at 961fdc1b;
- 17 hard-coded strings.

The rules and issue codes are in `docs/agent-context/13-ui-copy-style-guide.md`. This summary includes round 2: the
reviewer's decisions D1-D5 and the terms, and a length pass over every message.

**401 rows have an issue; 288 are fine as they stand.**
- 256 rows have a rewrite.
- 138 keys are dead: they have no reachable use and are not looked up by name, so they get no rewrite.
- Live rows with an issue: 241 on develop, 19 on the scan branch, 3 on the grouping branch.

| Code | Rows | Code | Rows | Code | Rows |
| --- | --- | --- | --- | --- | --- |
| DEAD | 138 | REG | 27 | MSG-NOSTEP | 10 |
| EN | 91 | CALQUE | 25 | MSG-TONE | 9 |
| TERM | 66 | COMPOSE | 20 | BTN-SAME | 8 |
| SPELL | 49 | DIR | 18 | AGREE | 7 |
| MSG-LONG | 48 | BTN-FORM, HINT, HARD | 16 each | PLURAL | 6 |
| MSG-INTERNAL | 31 | CHECK | 14 | BTN-SUFFIX | 3 |
| MISMATCH | 28 | | | BTN-VAGUE, MSG-WHO, LEN | 2, 2, 1 |

**Length, in words.** The count covers 190 messages: every live text of five or more words. A plural counts its longest
branch, and a placeholder counts as one word. "After" means the rewrite where there is one, else the current text.

| | Median, all | Longest | 90th percentile | Over 15 words | Median of the rewritten |
| --- | --- | --- | --- | --- | --- |
| Arabic, before → after | 8 → 8 | 32 → 23 | 20 → 13 | 36 → 7 | 11 → 10 (123 texts) |
| English, before → after | 10 → 10 | 42 → 29 | 28 → 17 | 54 → 33 | 14 → 13 (111 texts) |

The median of all messages stays put for two reasons. Most short texts were already right. And ten messages that
named no step now name one. The cut is in the long tail.

## The 20 worst, before → after

1. `generalErrorMessage`: the Arabic file holds English ("The application has encountered an unknown error…") → «تعذّر إكمال العملية. حاول مرة أخرى، وإن تكرر، فأبلغ مسؤول النظام.»
2. `trueOnlyFieldHint`, `progressFieldHint`: the English hint shows the key name "fieldHintText" → "Tick to confirm", "Choose the status"
3. `makeFormFinalOrSaveBody`: «قم بتعيين الاستمار كنهائية حتى يتسنى لك إرسالها، أو اختر (ليس الآن) لحفظها كمسودة إلى وقت لاحق!» → «اضغط «بيانات نهائية» ليُرسل السجل، أو «ليس الآن» ليبقى مسودة.»
4. `refusedScannedCodeAtRow` (31 → 15 words): «لم يقبل السيرفر هذا السجل: رمز الملصق في الصف {row} غير مقبول. عدّل السجل وامسح الملصق الصحيح في ذلك الصف من جديد، أو احذف الصف، ثم اجعله نهائياً وأرسله من جديد.» → «رُفض رمز الملصق في الصف {row}. امسح الملصق الصحيح أو احذف الصف، ثم أرسل السجل.»
5. `noAuthenticatedUser`: «بيانات الاعتماد المقدمة لا تطابق مستخدمًا سبق وأن سجل. لا يمكن تسجيل الدخول في وضع عدم الاتصال بالإنترنت.» → «أول دخول على هذا الهاتف يحتاج إلى الإنترنت. اتصل، ثم حاول مرة أخرى.»
6. `submissionHouseholdUnknown` (24 → 16): «لم يقبل السيرفر هذا السجل: فيه عنصر قائمة لا يعرفه السيرفر. عدّل السجل واختره من القائمة أو أضفه من جديد، ثم اجعله نهائياً وأرسله.» → «رُفض هذا السجل: فيه عنصر غير معروف. اختره من القائمة أو أضفه مرة أخرى، ثم أرسله.»
7. `generalErrorTitle`: «حدث خطأ ما» is the whole message for 12 error codes → a title, plus the message in item 1
8. `signingOutWarning` (21 → 11): «يبقى عملك على هذا الهاتف، بما فيه ما لم يُرسل بعد، وتجده عند تسجيل الدخول مرة أخرى. هل تريد تسجيل الخروج؟» → «يبقى عملك على الهاتف، حتى ما لم يُرسل. هل تسجّل الخروج؟»
9. `placementRowsVisibility` (32 → 23): «…ولا يمكن أخذ ذلك إلى سجل جديد: قد تختفي فيه وتضيع عند حفظه…» → «قد تختفي هذه الصفوف في سجل جديد، لأن ظهورها يعتمد على ⁨{names}⁩. انقل السجل كله إن كان للمكان الآخر، وإلا فاطلب من مشرفك.»
10. `databaseConnectionFailed`: «فشل في الاتصال بقاعدة البيانات. يرجى المحاولة مرة أخرى أو الاتصال بمسؤول النظام.» → «تعذّر فتح بيانات الهاتف. أعد فتح التطبيق، وإن تكرر، فأبلغ مسؤول النظام.»
11. `networkConnectionFailed`: «فشل في الاتصال بالشبكة. يرجى التحقق من الاتصال والمحاولة مرة أخرى.» → «تعذّر الاتصال. تأكد من الإنترنت، ثم حاول مرة أخرى.»
12. `confirmDeleteItemsSelected`: «سيتم حذف {count} عنصر، هل أنت متأكد؟» → in full plural forms, e.g. «تُحذف 3 سجلات من هذا الهاتف.»
13. `closeWithoutSaving`: «إغلاق وحذف؟» (the English says "Close without saving?") → «هل تخرج دون حفظ؟»
14. `home`: «الرئيسة» (a typo) → «الرئيسية»
15. `reassigned`: «إعادة تعيين فريق آخر» ("re-assign another team") → «أُسند لفريق آخر»
16. `rescheduled`: «جدولة» ("scheduling") → «مؤجَّل»
17. `booleanFieldHint`: «أدخل قيمة منطقية» / "Enter a Boolean" → «نعم أو لا» / "Yes or no"
18. `splitOpenNew`: «افتحه» → «فتح السجل»
19. `syncFailed`: «فشل مزامنة», on a record that failed to send → «فشل الإرسال»
20. `copiedToClipboard`: «تم نسخ {value} للحافظة» / "{value} is Copied To Clipboard" → «نُسخ: ⁨{value}⁩» / "Copied: {value}"

## Decided in round 2 (applied in the guide and the audit)

**Decisions:**
- D1: buttons take the masdar.
- D2: the next step takes the imperative.
- D3: «بيانات نهائية» stays the finalize button, as the exception to D1. Messages say «اضغط «بيانات نهائية»».
- D4: record states agree with «السجل».
- D5: scan problems go to «مسؤول النظام».

**Terms:**
- «زامن», with no object.
- «الإجمالي» everywhere.
- «فتح» opens a record; «توسيع / طيّ» opens and closes a group.
- «سطر / أسطر» for the summary's lines.
- "Entry method" in English.
- «أبلغ», «اختر», «مرة أخرى», «كلمة المرور», and «رُفض / مرفوض» for a refusal.

**The server:** no message names it any more. The rewrites leave no case where the person must act on the server.

## Still open

- **The scan design's R7a.** Typed entry goes through the same reader (`typed_entry_dialog.dart:203`, `:288`), so it
  fails when the reader fails. The design's step "type the code" needs correcting. The string is already right.
- **09's UI glossary.** It still lists «زامن الآن». It moves into the guide after review, and changes then.
- **Unsure meanings (CHECK, 14), to look at on a screen:**
  - `submissionNotFound`: does the server mean the record was deleted, or never stored?
  - `validationError`: which requests reach it?
  - `configurationReady`; `error`, the error dialog's title; `toggleBrightness`; `selectASeedColor`; `loginUsername`;
    `synced`, a column heading.
  - `trueOnlyFieldHint`; `referenceUidInvalid`; `referenceAlreadySelected`, which applies to the record or the row?
  - `fixedTableColumns`, which has a stray kasra in "ِActions"; `moveAddedRowsOnly`, a button or a prompt?
  - `HARD:dob`: the date format has no locale.
- **The English labels:** "Final data", and "Expand / Collapse" for "Unfold / Fold". These are derived from the Arabic
  decisions, not decided on their own.

## Hard-coded strings to move into the arb

**Sentences built in code** each become one arb message with placeholders:
- the cell error `'$value! …'` and the reference error `'$text! …'`, which also drop the "!";
- the field warning;
- the team and its code, with the code isolated;
- `errorOpeningForm` with its reason;
- the version badge `'v${n}'`, which becomes «نسخة», isolated;
- the week and year compositions, and the week picker;
- `lastSync` with its time;
- the date of birth with its date;
- the row editor's title.

**Other strings:**
- `'Datarun'` in `main.dart` should use `appName`.
- `'Try Again'` (`exception_indicator`) is dead, because no caller passes `onTryAgain`.
- The server's English `detail` reaches the screen raw for badRequest and invalidData answers with no known code. Map
  it on the phone.
- The delete count, the About line and the language names stay as they are.
