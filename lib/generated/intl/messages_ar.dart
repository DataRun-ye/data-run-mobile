// DO NOT EDIT. This is code generated via package:intl/generate_localized.dart
// This is a library that provides messages for a ar locale. All the
// messages from the main program should be duplicated here with the same
// function name.

// Ignore issues from commonly used lints in this file.
// ignore_for_file:unnecessary_brace_in_string_interps, unnecessary_new
// ignore_for_file:prefer_single_quotes,comment_references, directives_ordering
// ignore_for_file:annotate_overrides,prefer_generic_function_type_aliases
// ignore_for_file:unused_import, file_names, avoid_escaping_inner_quotes
// ignore_for_file:unnecessary_string_interpolations, unnecessary_string_escapes

import 'package:intl/intl.dart';
import 'package:intl/message_lookup_by_library.dart';

final messages = new MessageLookup();

typedef String MessageIfAbsent(String messageStr, List<dynamic> args);

class MessageLookup extends MessageLookupByLibrary {
  String get localeName => 'ar';

  static String m0(count) =>
      "${Intl.plural(count, one: 'يوم', two: 'يومين', few: '${count} أيام', many: '${count} يومًا', other: '${count} يوم')}";

  static String m1(count) =>
      "${Intl.plural(count, one: 'ساعة', two: 'ساعتين', few: '${count} ساعات', many: '${count} ساعةً', other: '${count} ساعة')}";

  static String m2(version, build) => "⁦${version} (${build})⁩";

  static String m3(value) => "${value} · فيه خطأ";

  static String m4(seed) =>
      "${Intl.select(seed, {'baseColor': 'الأساسي', 'indigo': 'نيلي', 'blue': 'أزرق', 'teal': 'أزرق مخضر', 'green': 'أخضر', 'yellow': 'أصفر', 'orange': 'برتقالي', 'deepOrange': 'برتقالي داكن', 'other': '${seed}'})}";

  static String m5(count) => "سيتم حذف ${count} عنصر، هل أنت متأكد؟";

  static String m6(value) => "نُسخ: ⁨${value}⁩";

  static String m7(date) => "تاريخ الميلاد: ${date}";

  static String m8(count) => "حذف (${count})";

  static String m9(count) =>
      "${Intl.plural(count, one: 'لم تُرسل مسودة واحدة. افتحها واضغط «بيانات نهائية».', two: 'لم تُرسل مسودتان. افتح كلًّا منهما واضغط «بيانات نهائية».', few: 'لم تُرسل ${count} مسودات. افتح كلًّا منها واضغط «بيانات نهائية».', many: 'لم تُرسل ${count} مسودةً. افتح كلًّا منها واضغط «بيانات نهائية».', other: 'لم تُرسل ${count} مسودة. افتح كلًّا منها واضغط «بيانات نهائية».')}";

  static String m10(row) => "تعديل: ⁨${row}⁩";

  static String m11(reason) => "تعذّر فتح الاستمارة: ${reason}";

  static String m12(text) => "تنبيه: ${text}";

  static String m13(count) =>
      "${Intl.plural(count, zero: 'لا تتوفر استمارات لهذا العنصر', one: 'تتوفر استمارة واحدة', two: 'تتوفر استمارتان', other: 'تتوفر ${count} استمارات')}";

  static String m14(count) => "غير مرسلة ${count}";

  static String m15(element, names) =>
      "⁨${element}⁩ يعتمد على حقول غير موجودة: ⁨${names}⁩";

  static String m16(count) => "اليوم ${count}";

  static String m17(number) => "نسخة ${number}";

  static String m18(count) =>
      "${Intl.plural(count, one: 'استمارة واحدة غير متاحة على هذا الهاتف', two: 'استمارتان غير متاحتين على هذا الهاتف', few: '${count} استمارات غير متاحة على هذا الهاتف', many: '${count} استمارةً غير متاحة على هذا الهاتف', other: '${count} استمارة غير متاحة على هذا الهاتف')}";

  static String m19(names) => "بسبب إجابة: ${names}";

  static String m20(count) =>
      "${Intl.plural(count, one: 'في صف واحد', two: 'في صفّين', few: 'في ${count} صفوف', many: 'في ${count} صفًا', other: 'في ${count} صف')}";

  static String m21(count) =>
      "${Intl.plural(count, one: 'صف واحد', two: 'صفّان', few: '${count} صفوف', many: '${count} صفًا', other: '${count} صف')}";

  static String m22(time) => "آخر مزامنة: ${time}";

  static String m23(name) => "أُضيف على هذا الهاتف: ${name}";

  static String m24(name) => "في القائمة: ${name}";

  static String m25(place) =>
      "لهذه العناصر أسماء موجودة في قائمة ⁨${place}⁩. اختر لكل منها «من القائمة» أو «عنصر جديد».";

  static String m26(error) => "الحد الأقصى للطول المسموح به هو ${error}.";

  static String m27(repeat) => "صفوف من «${repeat}»";

  static String m28(phoneTime, serverTime) =>
      "الهاتف يعرض ${phoneTime}، والوقت الصحيح ${serverTime}.";

  static String m29(age) => "لم تُحدَّث بيانات الهاتف منذ ${age}";

  static String m30(age) => "لم يكتمل تحديث بيانات الهاتف منذ ${age}";

  static String m31(place) => "أنت تسجّل في: ${place}. صحيح؟";

  static String m32(count) =>
      "${Intl.plural(count, one: 'عنصر ليس على هذا الهاتف', two: 'عنصران ليسا على هذا الهاتف', few: '${count} عناصر ليست على هذا الهاتف', many: '${count} عنصرًا ليست على هذا الهاتف', other: '${count} عنصر ليست على هذا الهاتف')}";

  static String m33(place) => "من: ${place}";

  static String m34(names) =>
      "فيه عناصر من قائمة مكانه لا تنتقل: ⁨${names}⁩. إن كان لمكان آخر، فاطلب من مسؤول النظام تصحيحه.";

  static String m35(names) =>
      "فيه عناصر من قائمة مكانه لا تنتقل: ⁨${names}⁩. يمكنك نقل الصفوف المضافة على الهاتف وحدها.";

  static String m36(names) =>
      "قد تختفي هذه الصفوف في سجل جديد، لأن ظهورها يعتمد على ⁨${names}⁩. انقل السجل كله إن كان للمكان الآخر، وإلا فاطلب من مسؤول النظام.";

  static String m37(names) =>
      "فيه عناصر أُضيفت على الهاتف ويستعملها سجل آخر: ⁨${names}⁩. العنصر لمكان واحد فقط: أزله من أحدهما.";

  static String m38(names) =>
      "فيه عناصر أُضيفت على الهاتف يستعملها صف يبقى هنا: ⁨${names}⁩. العنصر لمكان واحد فقط: خذ معه الصفوف التي تستعمله، أو أزله من أحدهما.";

  static String m39(count) =>
      "عناصر تُؤخذ من قائمة المكان الجديد بدل المضافة على هذا الهاتف: ${count}.";

  static String m40(count) =>
      "تنتقل معه عناصر أُضيفت على الهاتف ولا يستعملها غيره: ${count}.";

  static String m41(place) => "إلى: ${place}";

  static String m42(place) => "نُقل السجل إلى ${place}.";

  static String m43(count) =>
      "${Intl.plural(count, zero: 'لم يُختر أي سجل', one: 'سجل واحد مختار', two: 'سجلان مختاران', few: '${count} سجلات مختارة', many: '${count} سجلًا مختارًا', other: '${count} سجل مختار')}";

  static String m44(name) =>
      "⁨${name}⁩ موجود في القائمة. هل تريد استخدامه بدلًا من إضافة عنصر جديد؟";

  static String m45(name) =>
      "⁨${name}⁩ مختار من قبل في هذا السجل. هل تريد إضافة عنصر جديد بالاسم نفسه؟";

  static String m46(name, date) =>
      "سُجّل ⁨${name}⁩ بتاريخ ${date} في سجل آخر. هل تريد تسجيله مرة أخرى؟";

  static String m47(date) => "سُجّل بتاريخ ${date}";

  static String m48(row) =>
      "رُفض رمز الملصق في الصف ${row}. امسح الملصق الصحيح أو احذف الصف، ثم اضغط «بيانات نهائية».";

  static String m49(field) =>
      "رُفض رمز الملصق في «${field}». امسح الملصق الصحيح، ثم اضغط «بيانات نهائية».";

  static String m50(row, field) =>
      "رُفض رمز الملصق في الصف ${row} (${field}). امسح الملصق الصحيح أو احذف الصف، ثم اضغط «بيانات نهائية».";

  static String m51(name) =>
      "«${name}» فارغ. أضف صفًا، أو تابع إن كان فارغًا فعلًا.";

  static String m52(count) =>
      "${Intl.plural(count, one: 'صف واحد', two: 'صفّان', few: '${count} صفوف', many: '${count} صفًا', other: '${count} صف')}";

  static String m53(row) => "أُضيف: ${row}";

  static String m54(row) => "مكرر: مُضاف من قبل في الصف ${row}";

  static String m55(bale) => "رقم ${bale}";

  static String m56(count) => "من الملصق: ${count}";

  static String m57(bale) => "لم يُقرأ عدد ${bale}";

  static String m58(count) => "على الملصق: ${count}";

  static String m59(count) =>
      "العدد أكثر مما على الملصق: ${count}. اكتب ${count} أو أقل.";

  static String m60(date) => "أي ${date}";

  static String m61(batch) => "تشغيلة ${batch}";

  static String m62(count) => "العدد: ${count}";

  static String m63(date) => "إنتاج ${date}";

  static String m64(typed, max) => "${typed} من ${max}";

  static String m65(typed, max) => "ناقص: كُتب ${typed} من ${max} رقمًا.";

  static String m66(row) => "هذا الملصق مُضاف من قبل في الصف ${row}.";

  static String m67(row) =>
      "هذا الملصق مُضاف أيضًا في الصف ${row}. امسح الملصق الصحيح، أو احذف الصف.";

  static String m68(field) => "ناقص: ${field}";

  static String m69(logisticUnit, tradeItem) =>
      "وجّه الكاميرا إلى ملصق ${logisticUnit} أو ${tradeItem}.";

  static String m70(logisticUnit, tradeItem) =>
      "ليس ملصق ${logisticUnit} أو ${tradeItem}";

  static String m71(level) => "المقبول في هذه الاستمارة: ${level}.";

  static String m72(level) => "ليس ملصق ${level}";

  static String m73(bale) => "لم يُقرأ رقم ${bale}";

  static String m74(expected) => "من ${expected}";

  static String m75(count) => "يزيد ${count}";

  static String m76(label, value) => "${label}: ${value}";

  static String m77(row) => "حُذف ${row}";

  static String m78(count) => "ينقص ${count}";

  static String m79(level, tail) => "${level} ينتهي بـ ${tail}";

  static String m80(chosen, total) => "${chosen} من ${total}";

  static String m81(place) => "أُنشئ سجل جديد في ${place}. السجلان مسودتان.";

  static String m82(count) =>
      "${Intl.plural(count, one: 'ومعه صف داخلي واحد', two: 'ومعه صفّان داخليان', few: 'ومعه ${count} صفوف داخلية', many: 'ومعه ${count} صفًا داخليًا', other: 'ومعه ${count} صف داخلي')}";

  static String m83(fields) =>
      "حقول تبقى فارغة في السجل الجديد: ${fields}. املأها قبل الضغط على «بيانات نهائية».";

  static String m84(count) =>
      "${Intl.plural(count, one: 'يبقى صف واحد في هذا السجل.', two: 'يبقى صفّان في هذا السجل.', few: 'تبقى ${count} صفوف في هذا السجل.', many: 'يبقى ${count} صفًا في هذا السجل.', other: 'يبقى ${count} صف في هذا السجل.')}";

  static String m85(repeats) => "تبقى في هذا السجل صفوف ${repeats}.";

  static String m86(index) => "الصف ${index}";

  static String m87(count, place) =>
      "${Intl.plural(count, one: 'ينتقل صف واحد إلى سجل جديد في: ${place}.', two: 'ينتقل صفّان إلى سجل جديد في: ${place}.', few: 'تنتقل ${count} صفوف إلى سجل جديد في: ${place}.', many: 'ينتقل ${count} صفًا إلى سجل جديد في: ${place}.', other: 'ينتقل ${count} صف إلى سجل جديد في: ${place}.')}";

  static String m88(states) => "الكل عدا ${states}";

  static String m89(group) => "طيّ ⁨${group}⁩";

  static String m90(first, second) => "⁨${first}⁩ ثم ⁨${second}⁩";

  static String m91(field, numbers) => "لا يُجمع عبر «⁨${field}⁩»: ${numbers}";

  static String m92(count) =>
      "${count} من السجلات على نسخة أقدم من الاستمارة: بعض أعمدتها فارغة";

  static String m93(numbers) => "إعداد الاستمارة ناقص، فلا يُجمع: ${numbers}";

  static String m94(group) => "⁨${group}⁩ · الإجمالي";

  static String m95(key) => "ثم حسب: ⁨${key}⁩";

  static String m96(groups) => "الإجمالي (${groups})";

  static String m97(group) => "توسيع ⁨${group}⁩";

  static String m98(count) => "تعذّرت قراءة ${count} من السجلات";

  static String m99(first, second) => "تجميع: ⁨${first}⁩ ثم ⁨${second}⁩";

  static String m100(names) => "تعذّر تحديث: ${names}.";

  static String m101(done, total) => "حُدّث ${done} من ${total}";

  static String m102(code) => "الفريق ⁦${code}⁩";

  static String m103(error) => "يجب أن تكون القيمة أكبر من أو تساوي ${error}.";

  static String m104(error) => "يجب أن تكون القيمة أقل من أو تساوي ${error}.";

  static String m105(year, week) => "${year}، الأسبوع ${week}";

  static String m106(week, year) => "الأسبوع ${week} من عام ${year}";

  final messages = _notInlinedMessages(_notInlinedMessages);
  static Map<String, Function> _notInlinedMessages(_) => <String, Function>{
    "about": MessageLookupByLibrary.simpleMessage("عن التطبيق"),
    "aboutTapToCopy": MessageLookupByLibrary.simpleMessage(
      "اضغط على البريد أو الرقم لنسخه",
    ),
    "accountInformation": MessageLookupByLibrary.simpleMessage(
      "معلومات الحساب",
    ),
    "activities": MessageLookupByLibrary.simpleMessage("الأنشطة"),
    "activity": MessageLookupByLibrary.simpleMessage("النشاط"),
    "activityFormsCouldNotLoad": MessageLookupByLibrary.simpleMessage(
      "تعذّر عرض الاستمارات. حاول مرة أخرى، وإن تكرر، فأبلغ مسؤول النظام.",
    ),
    "activityNoForms": MessageLookupByLibrary.simpleMessage(
      "لا توجد لك استمارات في هذا النشاط. زامن، وإن لم تظهر، فأبلغ مسؤول النظام.",
    ),
    "addRow": MessageLookupByLibrary.simpleMessage("إضافة صف"),
    "ageDays": m0,
    "ageFieldHint": MessageLookupByLibrary.simpleMessage("أدخل العمر"),
    "ageHours": m1,
    "all": MessageLookupByLibrary.simpleMessage("الكل"),
    "allPlaces": MessageLookupByLibrary.simpleMessage("كل الأماكن"),
    "anyDay": MessageLookupByLibrary.simpleMessage("أي يوم"),
    "appVersion": MessageLookupByLibrary.simpleMessage("إصدار التطبيق"),
    "appVersionLine": m2,
    "appearance": MessageLookupByLibrary.simpleMessage("المظهر"),
    "assignmentDetail": MessageLookupByLibrary.simpleMessage("تفاصيل المكان"),
    "assignments": MessageLookupByLibrary.simpleMessage("أماكن العمل"),
    "authInvalidCredentials": MessageLookupByLibrary.simpleMessage(
      "اسم المستخدم أو كلمة المرور غير صحيحة. حاول مرة أخرى.",
    ),
    "authSessionExpired": MessageLookupByLibrary.simpleMessage(
      "انتهت مدة تسجيل الدخول. سجّل الدخول مرة أخرى.",
    ),
    "booleanFieldHint": MessageLookupByLibrary.simpleMessage(
      "أدخل قيمة منطقية",
    ),
    "cancel": MessageLookupByLibrary.simpleMessage("إلغاء"),
    "cancelSyncing": MessageLookupByLibrary.simpleMessage("إيقاف"),
    "cancelled": MessageLookupByLibrary.simpleMessage("ملغى"),
    "cellError": m3,
    "changePassword": MessageLookupByLibrary.simpleMessage("تغيير كلمة السر"),
    "checkFieldsLater": MessageLookupByLibrary.simpleMessage("ليس الآن"),
    "checkingSession": MessageLookupByLibrary.simpleMessage("جارٍ الفتح…"),
    "chooseForm": MessageLookupByLibrary.simpleMessage("اختر الاستمارة"),
    "choosePlace": MessageLookupByLibrary.simpleMessage("اختر المكان"),
    "clearSearch": MessageLookupByLibrary.simpleMessage("إفراغ البحث"),
    "close": MessageLookupByLibrary.simpleMessage("إغلاق"),
    "closeWithoutSaving": MessageLookupByLibrary.simpleMessage(
      "هل تريد الخروج دون حفظ؟",
    ),
    "colorSeedName": m4,
    "compactTable": MessageLookupByLibrary.simpleMessage("جدول مضموم"),
    "confirm": MessageLookupByLibrary.simpleMessage("تأكيد"),
    "confirmDeleteItemsSelected": m5,
    "contact": MessageLookupByLibrary.simpleMessage("للتواصل"),
    "coordinatesFieldHint": MessageLookupByLibrary.simpleMessage(
      "اختر الإحداثيات",
    ),
    "copiedToClipboard": m6,
    "copyToClipboard": MessageLookupByLibrary.simpleMessage("نسخ"),
    "created": MessageLookupByLibrary.simpleMessage("الإنشاء"),
    "dataFieldHint": MessageLookupByLibrary.simpleMessage("اختر تاريخًا"),
    "dataTimeFieldHint": MessageLookupByLibrary.simpleMessage(
      "أدخل تاريخًا ووقتًا",
    ),
    "dateAfterToday": MessageLookupByLibrary.simpleMessage(
      "لا يمكن أن يكون التاريخ بعد اليوم",
    ),
    "dateOfBirthIs": m7,
    "days": MessageLookupByLibrary.simpleMessage("أيام"),
    "delete": MessageLookupByLibrary.simpleMessage("حذف"),
    "deleteCount": m8,
    "deleteRowWithoutSaving": MessageLookupByLibrary.simpleMessage(
      "هل تريد حذف الصف دون حفظ التغييرات؟",
    ),
    "demoLogin": MessageLookupByLibrary.simpleMessage("دخول تجريبي"),
    "developerName": MessageLookupByLibrary.simpleMessage("حمزة السادة"),
    "development": MessageLookupByLibrary.simpleMessage("التطوير"),
    "discard": MessageLookupByLibrary.simpleMessage("خروج دون حفظ"),
    "done": MessageLookupByLibrary.simpleMessage("اكتمل"),
    "draft": MessageLookupByLibrary.simpleMessage("مسودة"),
    "draftsNotSent": m9,
    "edit": MessageLookupByLibrary.simpleMessage("تعديل"),
    "editRowTitle": m10,
    "editView": MessageLookupByLibrary.simpleMessage("فتح"),
    "emailFieldHint": MessageLookupByLibrary.simpleMessage(
      "أدخل بريدًا إلكترونيًا",
    ),
    "enterAValidNumber": MessageLookupByLibrary.simpleMessage(
      "يرجى إدخال رقم صالح.",
    ),
    "entryDay": MessageLookupByLibrary.simpleMessage("يوم الإدخال"),
    "error": MessageLookupByLibrary.simpleMessage("خطأ"),
    "errorOpeningForm": m11,
    "expired": MessageLookupByLibrary.simpleMessage("انتهى وقته"),
    "fieldContainErrors": MessageLookupByLibrary.simpleMessage("يحوي أخطاء"),
    "fieldWarning": m12,
    "fileResourceFieldHint": MessageLookupByLibrary.simpleMessage("اختر ملفًا"),
    "filterBy": MessageLookupByLibrary.simpleMessage("تصفية حسب"),
    "filters": MessageLookupByLibrary.simpleMessage("تصفية"),
    "finalData": MessageLookupByLibrary.simpleMessage("بيانات نهائية"),
    "finalDataSheetTitle": MessageLookupByLibrary.simpleMessage(
      "بيانات نهائية",
    ),
    "finalized": MessageLookupByLibrary.simpleMessage("نهائي"),
    "fixedTableColumns": MessageLookupByLibrary.simpleMessage(
      "تثبيت أعمدة التفاعل",
    ),
    "form": m13,
    "formContainsSomeErrors": MessageLookupByLibrary.simpleMessage(
      " يوجد أخطاء في بعض الحقول",
    ),
    "formNotOnPhoneNext": MessageLookupByLibrary.simpleMessage(
      "زامن للحصول عليها",
    ),
    "formNotSentCount": m14,
    "formSetupErrorTitle": MessageLookupByLibrary.simpleMessage(
      "في إعداد هذه الاستمارة خطأ، فبعض الفحوص والشروط لن تعمل. أبلغ مسؤول النظام.",
    ),
    "formSetupUnknownFields": m15,
    "formTemplates": MessageLookupByLibrary.simpleMessage("الاستمارات"),
    "formTodayCount": m16,
    "formVersionBadge": m17,
    "formsNotOnPhone": m18,
    "fullNameFieldHint": MessageLookupByLibrary.simpleMessage("الاسم الرباعي"),
    "fullNameIsRequired": MessageLookupByLibrary.simpleMessage(
      "اكتب الاسم الرباعي.",
    ),
    "generalErrorMessage": MessageLookupByLibrary.simpleMessage(
      "تعذّر إكمال العملية. حاول مرة أخرى، وإن تكرر، فأبلغ مسؤول النظام.",
    ),
    "generalErrorTitle": MessageLookupByLibrary.simpleMessage("حدث خطأ ما"),
    "goBack": MessageLookupByLibrary.simpleMessage("رجوع"),
    "groupBy": MessageLookupByLibrary.simpleMessage("تجميع حسب"),
    "hiddenCheckFailedBody": MessageLookupByLibrary.simpleMessage(
      "لم يُحفظ شيء. اخرج دون حفظ ثم افتح السجل مرة أخرى، وإن تكرر، فأبلغ مسؤول النظام.",
    ),
    "hiddenCheckFailedTitle": MessageLookupByLibrary.simpleMessage(
      "تعذّر التحقق قبل الحفظ",
    ),
    "hiddenDropBecause": m19,
    "hiddenDropDeleteAndSave": MessageLookupByLibrary.simpleMessage("حذف وحفظ"),
    "hiddenDropInRows": m20,
    "hiddenDropIntro": MessageLookupByLibrary.simpleMessage(
      "إجابة تُخفي الآن ما يلي، والحفظ يحذفه:",
    ),
    "hiddenDropKeepHow": MessageLookupByLibrary.simpleMessage(
      "لإبقائها، أعِد الإجابة كما كانت ثم احفظ.",
    ),
    "hiddenDropLeave": MessageLookupByLibrary.simpleMessage("خروج دون حفظ"),
    "hiddenDropLeaveNote": MessageLookupByLibrary.simpleMessage(
      "الخروج دون حفظ يُبقي السجل كما حُفظ آخر مرة، وتضيع تعديلاتك التي لم تُحفظ.",
    ),
    "hiddenDropRows": m21,
    "hiddenDropTitle": MessageLookupByLibrary.simpleMessage(
      "الحفظ سيحذف بيانات مخفية",
    ),
    "home": MessageLookupByLibrary.simpleMessage("الرئيسية"),
    "imageFieldHint": MessageLookupByLibrary.simpleMessage("اختر صورة"),
    "in_progress": MessageLookupByLibrary.simpleMessage("قيد التنفيذ"),
    "includeDeleted": MessageLookupByLibrary.simpleMessage("إظهار المحذوف"),
    "integerFieldHint": MessageLookupByLibrary.simpleMessage(
      "أدخل عددًا صحيحًا",
    ),
    "integerOrZeroFieldHint": MessageLookupByLibrary.simpleMessage(
      "أدخل عددًا صحيحًا أو صفرًا",
    ),
    "keepEditing": MessageLookupByLibrary.simpleMessage("متابعة التعديل"),
    "language": MessageLookupByLibrary.simpleMessage("اللغة"),
    "lastSendAttempt": MessageLookupByLibrary.simpleMessage("آخر محاولة إرسال"),
    "lastSync": MessageLookupByLibrary.simpleMessage("آخر مزامنة"),
    "lastSyncAt": m22,
    "lastSyncNotCompleted": MessageLookupByLibrary.simpleMessage(
      "لم تكتمل آخر مزامنة",
    ),
    "lastSyncRetries": MessageLookupByLibrary.simpleMessage("تُعاد تلقائيًا"),
    "lastSyncRetriesOrTap": MessageLookupByLibrary.simpleMessage(
      "تُعاد تلقائيًا، أو اضغط للمزامنة الآن",
    ),
    "lastThreeDays": MessageLookupByLibrary.simpleMessage("آخر 3 أيام"),
    "lastThreeMonths": MessageLookupByLibrary.simpleMessage("آخر 3 أشهر"),
    "leavePractice": MessageLookupByLibrary.simpleMessage("إنهاء التدريب"),
    "leavePracticeConfirmBody": MessageLookupByLibrary.simpleMessage(
      "يُحذف كل ما سُجّل في التدريب، ولا يُسترجع. عملك الفعلي لا يتأثر.",
    ),
    "leavePracticeConfirmTitle": MessageLookupByLibrary.simpleMessage(
      "هل تريد إنهاء التدريب؟",
    ),
    "leavePracticeHint": MessageLookupByLibrary.simpleMessage(
      "يحذف بيانات التدريب من هذا الهاتف",
    ),
    "listMatchAdded": m23,
    "listMatchAllFromList": MessageLookupByLibrary.simpleMessage(
      "من القائمة للجميع",
    ),
    "listMatchContinue": MessageLookupByLibrary.simpleMessage("متابعة"),
    "listMatchInList": m24,
    "listMatchIntro": m25,
    "listMatchKeepNew": MessageLookupByLibrary.simpleMessage("عنصر جديد"),
    "listMatchTitle": MessageLookupByLibrary.simpleMessage(
      "أسماء موجودة في قائمة المكان الجديد",
    ),
    "listMatchUseList": MessageLookupByLibrary.simpleMessage("من القائمة"),
    "listSeparator": MessageLookupByLibrary.simpleMessage("، "),
    "loading": MessageLookupByLibrary.simpleMessage("جارٍ التحميل…"),
    "logOut": MessageLookupByLibrary.simpleMessage("هل تريد تسجيل الخروج؟"),
    "logOutAnyway": MessageLookupByLibrary.simpleMessage("تسجيل الخروج"),
    "login": MessageLookupByLibrary.simpleMessage("تسجيل الدخول"),
    "logout": MessageLookupByLibrary.simpleMessage("تسجيل الخروج"),
    "logoutNote": MessageLookupByLibrary.simpleMessage(
      "تسجيل خروج المستخدم الحالي",
    ),
    "longTextHint": MessageLookupByLibrary.simpleMessage(
      "أدخل نصًا لا يتجاوز 500 حرف",
    ),
    "makeFormFinalOrSaveBody": MessageLookupByLibrary.simpleMessage(
      "قم بتعيين الاستمار كنهائية حتى يتسنى لك إرسالها، أو اختر (ليس الآن) لحفظها كمسودة إلى وقت لاحق!",
    ),
    "maximumAllowedLengthIsError": m26,
    "merged": MessageLookupByLibrary.simpleMessage("مدمج"),
    "mobile": MessageLookupByLibrary.simpleMessage("رقم الهاتف"),
    "modified": MessageLookupByLibrary.simpleMessage("التعديل"),
    "months": MessageLookupByLibrary.simpleMessage("أشهر"),
    "moveAddedRowsOnly": MessageLookupByLibrary.simpleMessage(
      "نقل الصفوف المضافة على الهاتف فقط",
    ),
    "moveContinue": MessageLookupByLibrary.simpleMessage("متابعة"),
    "moveRowsHint": MessageLookupByLibrary.simpleMessage(
      "تنتقل إلى سجل جديد في المكان الآخر، ويبقى الباقي هنا",
    ),
    "moveRowsOf": m27,
    "moveWholeRecord": MessageLookupByLibrary.simpleMessage("السجل كله"),
    "moveWholeRecordHint": MessageLookupByLibrary.simpleMessage(
      "ينتقل بكل صفوفه",
    ),
    "negativeIntegerFieldHint": MessageLookupByLibrary.simpleMessage(
      "أدخل عددًا صحيحًا سالبًا",
    ),
    "networkConnectionFailed": MessageLookupByLibrary.simpleMessage(
      "تعذّر الاتصال. تأكد من الإنترنت، ثم حاول مرة أخرى.",
    ),
    "networkTimeout": MessageLookupByLibrary.simpleMessage(
      "استغرق الاتصال وقتًا طويلًا. تأكد من الإنترنت، ثم حاول مرة أخرى.",
    ),
    "newRecord": MessageLookupByLibrary.simpleMessage("إضافة سجل"),
    "newRecordNowhere": MessageLookupByLibrary.simpleMessage(
      "لا مكان تضيف فيه سجلًا من هذه الاستمارة. زامن، وإن تكرر، فأبلغ مسؤول النظام.",
    ),
    "nmcpYemen": MessageLookupByLibrary.simpleMessage(
      "البرنامج الوطني لمكافحة الملاريا",
    ),
    "no": MessageLookupByLibrary.simpleMessage("لا"),
    "noActivitiesYet": MessageLookupByLibrary.simpleMessage(
      "لا توجد لك أنشطة على هذا الهاتف. زامن، وإن لم تظهر، فأبلغ مسؤول النظام.",
    ),
    "noAuthenticatedUser": MessageLookupByLibrary.simpleMessage(
      "لم يعد تسجيل دخولك محفوظًا على هذا الهاتف. سجّل الدخول مرة أخرى.",
    ),
    "noConnection": MessageLookupByLibrary.simpleMessage("لا اتصال بالإنترنت"),
    "noConnectionMessage": MessageLookupByLibrary.simpleMessage(
      "اتصل بالإنترنت، ثم حاول مرة أخرى.",
    ),
    "noInternetAccess": MessageLookupByLibrary.simpleMessage("غير متصل"),
    "noItemsFound": MessageLookupByLibrary.simpleMessage("لا يوجد أي عنصر"),
    "noSyncYet": MessageLookupByLibrary.simpleMessage("لم يحدث بعد"),
    "noValue": MessageLookupByLibrary.simpleMessage("بلا قيمة"),
    "notNow": MessageLookupByLibrary.simpleMessage("ليس الآن"),
    "notSentAssignmentMissing": MessageLookupByLibrary.simpleMessage(
      "لم يُرسل هذا السجل: مكانه ليس على الهاتف. زامن، ثم أرسله، وإن تكرر، فأبلغ مسؤول النظام.",
    ),
    "notSentFormVersionMissing": MessageLookupByLibrary.simpleMessage(
      "لم يُرسل هذا السجل: نسخة استمارته ليست على الهاتف. زامن، ثم أرسله، وإن تكرر، فأبلغ مسؤول النظام.",
    ),
    "notSentInvalidHousehold": MessageLookupByLibrary.simpleMessage(
      "لم يُرسل هذا السجل: فيه عنصر قائمة غير صالح. اختره من القائمة مرة أخرى، ثم اضغط «بيانات نهائية».",
    ),
    "notSentNoAssignment": MessageLookupByLibrary.simpleMessage(
      "لم يُرسل هذا السجل: لم يُحدَّد مكانه. أبلغ مسؤول النظام.",
    ),
    "not_started": MessageLookupByLibrary.simpleMessage("لم يبدأ"),
    "nothingMatches": MessageLookupByLibrary.simpleMessage(
      "لا شيء يطابق البحث",
    ),
    "numberFieldHint": MessageLookupByLibrary.simpleMessage("أدخل رقمًا"),
    "ok": MessageLookupByLibrary.simpleMessage("موافق"),
    "oneLetterFieldHint": MessageLookupByLibrary.simpleMessage(
      "أدخل حرفًا واحدًا",
    ),
    "openNewForm": MessageLookupByLibrary.simpleMessage("إضافة سجل"),
    "openSettings": MessageLookupByLibrary.simpleMessage("فتح إعدادات الهاتف"),
    "openingForm": MessageLookupByLibrary.simpleMessage("جارٍ فتح الاستمارة…"),
    "openingFormFailed": MessageLookupByLibrary.simpleMessage(
      "تعذّر فتح الاستمارة. ارجع، ثم حاول مرة أخرى.",
    ),
    "optionSets": MessageLookupByLibrary.simpleMessage("مجموعات الاختيار"),
    "orgUnits": MessageLookupByLibrary.simpleMessage("الأماكن"),
    "orgunitFieldHint": MessageLookupByLibrary.simpleMessage("اختر المكان"),
    "otherActivitiesNotSent": MessageLookupByLibrary.simpleMessage(
      "سجلات غير مرسلة في نشاط آخر",
    ),
    "password": MessageLookupByLibrary.simpleMessage("كلمة المرور"),
    "percentageFieldHint": MessageLookupByLibrary.simpleMessage(
      "أدخل نسبة مئوية",
    ),
    "permissionDenied": MessageLookupByLibrary.simpleMessage("تم رفض الإذن"),
    "personInformation": MessageLookupByLibrary.simpleMessage("معلومات الشخص"),
    "phoneClockWrongStep": MessageLookupByLibrary.simpleMessage(
      "صحّحه من إعدادات الهاتف، وإلا ستُسجَّل تواريخ خاطئة في السجلات.",
    ),
    "phoneClockWrongTimes": m28,
    "phoneClockWrongTitle": MessageLookupByLibrary.simpleMessage(
      "تاريخ أو وقت الهاتف غير صحيح",
    ),
    "phoneDataOld": m29,
    "phoneDataPartlyOld": m30,
    "phoneNumberFieldHint": MessageLookupByLibrary.simpleMessage(
      "أدخل رقم هاتف",
    ),
    "place": MessageLookupByLibrary.simpleMessage("المكان"),
    "placeCheckChooseAnother": MessageLookupByLibrary.simpleMessage(
      "اختيار مكان آخر",
    ),
    "placeCheckNoList": MessageLookupByLibrary.simpleMessage(
      "لا قائمة لهذا المكان على الهاتف. إن كانت له قائمة، زامن أولًا.",
    ),
    "placeCheckNoOther": MessageLookupByLibrary.simpleMessage(
      "لا مكان آخر تُضاف فيه سجلات هذه الاستمارة.",
    ),
    "placeCheckRecordingIn": m31,
    "placeCheckStart": MessageLookupByLibrary.simpleMessage("بدء"),
    "placeCheckTitle": MessageLookupByLibrary.simpleMessage("تأكيد المكان"),
    "placementBlockedTitle": MessageLookupByLibrary.simpleMessage(
      "غير ممكن الآن",
    ),
    "placementChecking": MessageLookupByLibrary.simpleMessage("جارٍ التحقق…"),
    "placementEntriesNotOnPhone": m32,
    "placementFailed": MessageLookupByLibrary.simpleMessage(
      "لم يتغير شيء. حاول مرة أخرى.",
    ),
    "placementFrom": m33,
    "placementListChanged": MessageLookupByLibrary.simpleMessage(
      "تغيّرت قائمة المكان الجديد للتو. حاول مرة أخرى.",
    ),
    "placementListEntries": m34,
    "placementListEntriesRows": m35,
    "placementNotAllowed": MessageLookupByLibrary.simpleMessage(
      "أُرسل هذا السجل أو يُرسل الآن، فلا يمكن نقله. اطلب من مسؤول النظام تصحيح مكانه.",
    ),
    "placementNotOffered": MessageLookupByLibrary.simpleMessage(
      "لا تُضاف سجلات هذه الاستمارة في ذلك المكان. اختر مكانًا آخر.",
    ),
    "placementOneRecord": MessageLookupByLibrary.simpleMessage(
      "اختر سجلًا واحدًا لنقله.",
    ),
    "placementRowsChoice": MessageLookupByLibrary.simpleMessage(
      "اختر صفًا واحدًا على الأقل، واترك صفًا واحدًا على الأقل.",
    ),
    "placementRowsVisibility": m36,
    "placementSharedEntries": m37,
    "placementSharedEntriesRows": m38,
    "placementUnreadable": MessageLookupByLibrary.simpleMessage(
      "تعذّرت قراءة بيانات هذا السجل على الهاتف. زامن، ثم حاول مرة أخرى.",
    ),
    "placesList": MessageLookupByLibrary.simpleMessage("الأماكن"),
    "planned": MessageLookupByLibrary.simpleMessage("لم يبدأ"),
    "pleaseEnterAValidEmailAddress": MessageLookupByLibrary.simpleMessage(
      "يرجى إدخال عنوان بريد إلكتروني صالح.",
    ),
    "pleaseEnterAtLeastFourNameParts": MessageLookupByLibrary.simpleMessage(
      "اكتب الاسم الرباعي على الأقل.",
    ),
    "pleaseUseLettersOnly": MessageLookupByLibrary.simpleMessage(
      "استخدم الحروف فقط.",
    ),
    "positiveIntegerFieldHint": MessageLookupByLibrary.simpleMessage(
      "أدخل عددًا صحيحًا موجبًا",
    ),
    "practice": MessageLookupByLibrary.simpleMessage("تدريب"),
    "practiceBar": MessageLookupByLibrary.simpleMessage(
      "وضع التدريب: لا يُحتسب عملًا فعليًا",
    ),
    "practiceDayEnded": MessageLookupByLibrary.simpleMessage(
      "ينتهي التدريب عند منتصف الليل. سجّل الدخول للعمل الفعلي، أو شغّل «تدريب» لتتدرّب من جديد.",
    ),
    "practiceHint": MessageLookupByLibrary.simpleMessage(
      "تدرّب دون التأثير على البيانات الفعلية: يُفحص ما ترسله ولا يُحتسب عملاً فعلياً",
    ),
    "preferences": MessageLookupByLibrary.simpleMessage("التفضيلات"),
    "progressFieldHint": MessageLookupByLibrary.simpleMessage("أدخل تقدمًا"),
    "reassigned": MessageLookupByLibrary.simpleMessage("مُسنَد لفريق آخر"),
    "recordEntriesFromList": m39,
    "recordEntriesGo": m40,
    "recordId": MessageLookupByLibrary.simpleMessage("رقم السجل"),
    "recordMove": MessageLookupByLibrary.simpleMessage("نقل إلى مكان آخر"),
    "recordMoveAction": MessageLookupByLibrary.simpleMessage("نقل"),
    "recordMoveAll": MessageLookupByLibrary.simpleMessage(
      "ينتقل السجل كله، بكل صفوفه.",
    ),
    "recordMoveTitle": MessageLookupByLibrary.simpleMessage("نقل السجل"),
    "recordMoveTo": m41,
    "recordMoved": m42,
    "recordSplit": MessageLookupByLibrary.simpleMessage("نقل صفوف من السجل"),
    "records": MessageLookupByLibrary.simpleMessage("السجلات"),
    "recordsSelected": m43,
    "referenceAddNew": MessageLookupByLibrary.simpleMessage("إضافة عنصر جديد"),
    "referenceAlreadySelected": MessageLookupByLibrary.simpleMessage(
      "هذا العنصر مختار من قبل في هذا السجل.",
    ),
    "referenceClearChoice": MessageLookupByLibrary.simpleMessage(
      "إزالة الاختيار",
    ),
    "referenceConfigurationUnavailable": MessageLookupByLibrary.simpleMessage(
      "تعذّر عرض القائمة. زامن، وإن تكرر، فأبلغ مسؤول النظام.",
    ),
    "referenceEntries": MessageLookupByLibrary.simpleMessage("قوائم الأماكن"),
    "referenceExistsMessage": m44,
    "referenceExistsSelectedMessage": m45,
    "referenceExistsTitle": MessageLookupByLibrary.simpleMessage(
      "موجود في القائمة",
    ),
    "referenceFieldHint": MessageLookupByLibrary.simpleMessage(
      "اختر من القائمة",
    ),
    "referenceNameUnavailable": MessageLookupByLibrary.simpleMessage(
      "الاسم غير متاح دون اتصال",
    ),
    "referenceRecordAgain": MessageLookupByLibrary.simpleMessage(
      "تسجيل مرة أخرى",
    ),
    "referenceRecordAgainMessage": m46,
    "referenceRecordAgainTitle": MessageLookupByLibrary.simpleMessage(
      "مسجّل مسبقًا",
    ),
    "referenceRecordedOn": m47,
    "referenceUidInvalid": MessageLookupByLibrary.simpleMessage(
      "العنصر المختار غير صالح. اختر من القائمة مرة أخرى.",
    ),
    "referenceUseExisting": MessageLookupByLibrary.simpleMessage(
      "استخدام الموجود",
    ),
    "refused": MessageLookupByLibrary.simpleMessage("مرفوض"),
    "refusedChangeNotSaved": MessageLookupByLibrary.simpleMessage(
      "استُلم هذا السجل من قبل، فلم يُحفظ تعديلك. اطلب من مسؤول النظام تصحيحه.",
    ),
    "refusedHouseholdRepeated": MessageLookupByLibrary.simpleMessage(
      "رُفض هذا السجل: فيه عنصر قائمة مكرر. احذف التكرار، ثم اضغط «بيانات نهائية».",
    ),
    "refusedInvalidHousehold": MessageLookupByLibrary.simpleMessage(
      "رُفض هذا السجل: فيه عنصر قائمة غير صالح. اختره من القائمة مرة أخرى، ثم اضغط «بيانات نهائية».",
    ),
    "refusedOtherForm": MessageLookupByLibrary.simpleMessage(
      "رُفض هذا السجل: رقمه مستعمل في استمارة أخرى. أبلغ مسؤول النظام.",
    ),
    "refusedScannedCode": MessageLookupByLibrary.simpleMessage(
      "رُفض رمز ملصق في هذا السجل. امسح الملصق الصحيح، ثم اضغط «بيانات نهائية».",
    ),
    "refusedScannedCodeAtRow": m48,
    "refusedScannedCodeIn": m49,
    "refusedScannedCodeInRow": m50,
    "repeatEmpty": m51,
    "rescheduled": MessageLookupByLibrary.simpleMessage("جدولة"),
    "reset": MessageLookupByLibrary.simpleMessage("إعادة الضبط"),
    "restartToUpdate": MessageLookupByLibrary.simpleMessage("إعادة التشغيل"),
    "retry": MessageLookupByLibrary.simpleMessage("إعادة المحاولة"),
    "reviewFormData": MessageLookupByLibrary.simpleMessage("مراجعة الأخطاء"),
    "rowsAPage": m52,
    "save": MessageLookupByLibrary.simpleMessage("حفظ"),
    "saveAndAddRow": MessageLookupByLibrary.simpleMessage("حفظ وإضافة صف"),
    "saveAndCheck": MessageLookupByLibrary.simpleMessage("حفظ وتحقق"),
    "saveAndClose": MessageLookupByLibrary.simpleMessage("حفظ"),
    "scanAdd": MessageLookupByLibrary.simpleMessage("إضافة"),
    "scanAdded": m53,
    "scanAlreadyInRow": m54,
    "scanBaleNumber": m55,
    "scanBaleNumberHelp": MessageLookupByLibrary.simpleMessage(
      "الأرقام بعد ⁦(00)⁩، 18 رقمًا",
    ),
    "scanBatch": MessageLookupByLibrary.simpleMessage("التشغيلة"),
    "scanBatchHelp": MessageLookupByLibrary.simpleMessage(
      "بعد ⁦(10)⁩، اختياري",
    ),
    "scanCameraNotAllowedBody": MessageLookupByLibrary.simpleMessage(
      "اسمح للتطبيق باستخدام الكاميرا من إعدادات الهاتف، أو اكتب الرمز.",
    ),
    "scanCameraNotAllowedTitle": MessageLookupByLibrary.simpleMessage(
      "لم يُسمح بالكاميرا",
    ),
    "scanCameraStarting": MessageLookupByLibrary.simpleMessage(
      "جارٍ تشغيل الكاميرا…",
    ),
    "scanCameraUnavailableBody": MessageLookupByLibrary.simpleMessage(
      "أغلق أي تطبيق يستخدمها، ثم حاول مرة أخرى، أو اكتب الرمز.",
    ),
    "scanCameraUnavailableTitle": MessageLookupByLibrary.simpleMessage(
      "الكاميرا غير متاحة",
    ),
    "scanCloseWithoutAdding": MessageLookupByLibrary.simpleMessage(
      "إغلاق دون إضافة",
    ),
    "scanCode": MessageLookupByLibrary.simpleMessage("الرمز"),
    "scanCount": MessageLookupByLibrary.simpleMessage("العدد"),
    "scanCountFound": MessageLookupByLibrary.simpleMessage("العدد الموجود"),
    "scanCountFromLabel": m56,
    "scanCountHelp": MessageLookupByLibrary.simpleMessage(
      "المطبوع بعد ⁦(37)⁩، أو ما عددته",
    ),
    "scanCountMissingBody": MessageLookupByLibrary.simpleMessage(
      "اجعل الباركودين معًا داخل الإطار، أو اكتب العدد.",
    ),
    "scanCountMissingTitle": m57,
    "scanCountOnLabel": m58,
    "scanCountOverLabel": m59,
    "scanCountOverOne": MessageLookupByLibrary.simpleMessage(
      "العدد أكثر من 1: هذا الملصق يُعدّ واحدًا. اكتب 1.",
    ),
    "scanCountRequired": MessageLookupByLibrary.simpleMessage("اكتب العدد."),
    "scanDateImpossible": MessageLookupByLibrary.simpleMessage(
      "تاريخ غير ممكن. قارنه بالمطبوع.",
    ),
    "scanDateMeans": m60,
    "scanDateShort": MessageLookupByLibrary.simpleMessage(
      "التاريخ 6 أرقام كما هو مطبوع.",
    ),
    "scanDeleteRow": MessageLookupByLibrary.simpleMessage("حذف الصف"),
    "scanDetailBatch": m61,
    "scanDetailCount": m62,
    "scanDetailDate": m63,
    "scanDigitsOf": m64,
    "scanDigitsShort": m65,
    "scanDuplicateBody": m66,
    "scanDuplicateInRow": m67,
    "scanDuplicateTitle": MessageLookupByLibrary.simpleMessage("مكرر"),
    "scanEntryMethod": MessageLookupByLibrary.simpleMessage("طريقة الإدخال"),
    "scanFinish": MessageLookupByLibrary.simpleMessage("إنهاء"),
    "scanGtin": MessageLookupByLibrary.simpleMessage("رقم الصنف"),
    "scanGtinHelp": MessageLookupByLibrary.simpleMessage(
      "الأرقام بعد ⁦(01)⁩، 14 رقمًا",
    ),
    "scanHintAim": MessageLookupByLibrary.simpleMessage(
      "وجّه الكاميرا إلى الملصق",
    ),
    "scanHintBothBarcodes": MessageLookupByLibrary.simpleMessage(
      "اجعل الباركودين معًا داخل الإطار",
    ),
    "scanHintMoreThanOneLabel": MessageLookupByLibrary.simpleMessage(
      "يظهر أكثر من ملصق. قرّب الكاميرا من ملصق واحد.",
    ),
    "scanHintNotReading": MessageLookupByLibrary.simpleMessage(
      "لا يُقرأ الملصق؟ جرّب الإضاءة، أو اكتب الرمز.",
    ),
    "scanLabelKind": MessageLookupByLibrary.simpleMessage("نوع الملصق"),
    "scanLabelTitle": MessageLookupByLibrary.simpleMessage("مسح الملصق"),
    "scanLight": MessageLookupByLibrary.simpleMessage("الإضاءة"),
    "scanLogisticUnit": MessageLookupByLibrary.simpleMessage("وحدة شحن"),
    "scanMissing": m68,
    "scanNotALabelBody": m69,
    "scanNotALabelTitle": m70,
    "scanNotLevelBody": m71,
    "scanNotLevelTitle": m72,
    "scanNotRead": MessageLookupByLibrary.simpleMessage("لم يُقرأ"),
    "scanNothingAdded": MessageLookupByLibrary.simpleMessage(
      "لم يُضف شيء بعد.",
    ),
    "scanNumberMissingBody": MessageLookupByLibrary.simpleMessage(
      "اجعل الباركودين معًا داخل الإطار، أو اكتب الرمز.",
    ),
    "scanNumberMissingTitle": m73,
    "scanNumberSound": MessageLookupByLibrary.simpleMessage("الرقم سليم"),
    "scanNumberWrong": MessageLookupByLibrary.simpleMessage(
      "في الرقم خطأ. قارنه بالمطبوع رقمًا رقمًا.",
    ),
    "scanOfExpected": m74,
    "scanOnLabel": MessageLookupByLibrary.simpleMessage("على الملصق"),
    "scanOtherProductBody": MessageLookupByLibrary.simpleMessage(
      "ليس من أصناف هذه الاستمارة. ضعه جانبًا.",
    ),
    "scanOtherProductTitle": MessageLookupByLibrary.simpleMessage("صنف آخر"),
    "scanOverBy": m75,
    "scanPair": m76,
    "scanProductionDate": MessageLookupByLibrary.simpleMessage("تاريخ الإنتاج"),
    "scanProductionDateHelp": MessageLookupByLibrary.simpleMessage(
      "بعد ⁦(11)⁩، 6 أرقام، اختياري",
    ),
    "scanReaderFailedBody": MessageLookupByLibrary.simpleMessage(
      "لا يعمل المسح ولا كتابة الرمز على هذا الهاتف. أبلغ مسؤول النظام.",
    ),
    "scanReaderFailedTitle": MessageLookupByLibrary.simpleMessage(
      "تعذّر تشغيل القارئ",
    ),
    "scanRequired": MessageLookupByLibrary.simpleMessage("هذا مطلوب."),
    "scanResting": MessageLookupByLibrary.simpleMessage(
      "المسح متوقف لتوفير البطارية.",
    ),
    "scanResume": MessageLookupByLibrary.simpleMessage("متابعة المسح"),
    "scanRowDeleted": m77,
    "scanRows": MessageLookupByLibrary.simpleMessage("مسح الباركود"),
    "scanScanned": MessageLookupByLibrary.simpleMessage("ممسوح"),
    "scanSerial": MessageLookupByLibrary.simpleMessage("الرقم التسلسلي"),
    "scanSerialHelp": MessageLookupByLibrary.simpleMessage("بعد ⁦(21)⁩"),
    "scanSettingsRefused": MessageLookupByLibrary.simpleMessage(
      "إعداد المسح في هذا الحقل غير صحيح. أبلغ مسؤول النظام.",
    ),
    "scanShortBy": m78,
    "scanSpokenTail": m79,
    "scanStoredCodeRefused": MessageLookupByLibrary.simpleMessage(
      "رمز هذا الملصق غير مقبول. امسح الملصق مرة أخرى، أو اكتب الرمز.",
    ),
    "scanStoredCodeRefusedInRow": MessageLookupByLibrary.simpleMessage(
      "رمز هذا الملصق غير مقبول. امسحه مرة أخرى، أو اكتب الرمز، أو احذف الصف.",
    ),
    "scanTapToScan": MessageLookupByLibrary.simpleMessage("اضغط لمسح الملصق"),
    "scanTotal": MessageLookupByLibrary.simpleMessage("الإجمالي"),
    "scanTradeItem": MessageLookupByLibrary.simpleMessage("قطعة"),
    "scanTypeCode": MessageLookupByLibrary.simpleMessage("كتابة الرمز"),
    "scanTypeCount": MessageLookupByLibrary.simpleMessage("كتابة العدد"),
    "scanTyped": MessageLookupByLibrary.simpleMessage("مكتوب"),
    "scanUnreadableBody": MessageLookupByLibrary.simpleMessage(
      "حاول مرة أخرى، أو اكتب الرمز.",
    ),
    "scanUnreadableTitle": MessageLookupByLibrary.simpleMessage(
      "تعذّرت قراءة الملصق",
    ),
    "scanUseCode": MessageLookupByLibrary.simpleMessage("استخدام الرمز"),
    "search": MessageLookupByLibrary.simpleMessage("بحث..."),
    "selectASeedColor": MessageLookupByLibrary.simpleMessage(
      "اختيار اللون الأساسي",
    ),
    "selectColorTheme": MessageLookupByLibrary.simpleMessage("ثيم الألوان"),
    "selectForm": MessageLookupByLibrary.simpleMessage("اختر الاستمارة"),
    "selectMonth": MessageLookupByLibrary.simpleMessage("اختر الشهر"),
    "selectMultiFieldHint": MessageLookupByLibrary.simpleMessage(
      "اختر واحدًا أو أكثر",
    ),
    "selectOneFieldHint": MessageLookupByLibrary.simpleMessage("اختر واحدًا"),
    "selectWeek": MessageLookupByLibrary.simpleMessage("اختر الأسبوع"),
    "selectYear": MessageLookupByLibrary.simpleMessage("اختر السنة"),
    "send": MessageLookupByLibrary.simpleMessage("إرسال"),
    "sent": MessageLookupByLibrary.simpleMessage("مُرسل"),
    "serverRetainedSubmissionsCannotBeDeleted":
        MessageLookupByLibrary.simpleMessage(
          "السجلات المرسلة أو الجاري إرسالها لا تُحذف. لم يُحذف شيء.",
        ),
    "settings": MessageLookupByLibrary.simpleMessage("الإعدادات"),
    "share": MessageLookupByLibrary.simpleMessage("مشاركة"),
    "shareAs": MessageLookupByLibrary.simpleMessage("المشاركة بصيغة"),
    "shareCsv": MessageLookupByLibrary.simpleMessage("ملف CSV"),
    "shareCsvDetail": MessageLookupByLibrary.simpleMessage(
      "نص بسيط تقرؤه برامج أخرى",
    ),
    "shareExcel": MessageLookupByLibrary.simpleMessage("ملف Excel"),
    "shareExcelDetail": MessageLookupByLibrary.simpleMessage(
      "جدول يفتح في Excel وGoogle Sheets",
    ),
    "shareFailed": MessageLookupByLibrary.simpleMessage(
      "تعذّرت المشاركة. حاول مرة أخرى.",
    ),
    "shareForm": MessageLookupByLibrary.simpleMessage("الاستمارة"),
    "shareUnavailable": MessageLookupByLibrary.simpleMessage(
      "لا تتاح المشاركة على هذا الجهاز. شارك من الهاتف.",
    ),
    "sharedAt": MessageLookupByLibrary.simpleMessage("وقت المشاركة"),
    "sheetDone": MessageLookupByLibrary.simpleMessage("تم"),
    "signingOutWarning": MessageLookupByLibrary.simpleMessage(
      "يبقى عملك على الهاتف، حتى ما لم يُرسل.",
    ),
    "splitAction": MessageLookupByLibrary.simpleMessage("نقل"),
    "splitCannotUndo": MessageLookupByLibrary.simpleMessage(
      "لا يمكن التراجع عن نقل الصفوف.",
    ),
    "splitChooseAllIsWhole": MessageLookupByLibrary.simpleMessage(
      "إن اخترتها كلها انتقل السجل كله.",
    ),
    "splitChooseRows": MessageLookupByLibrary.simpleMessage(
      "اختر الصفوف التي تنتقل إلى سجل جديد في مكان آخر.",
    ),
    "splitChosen": m80,
    "splitDone": m81,
    "splitDraftsNext": MessageLookupByLibrary.simpleMessage(
      "يصبح السجلان مسودتين. افتح كلًّا منهما واضغط «بيانات نهائية».",
    ),
    "splitInnerRows": m82,
    "splitLeftEmpty": m83,
    "splitOpenNew": MessageLookupByLibrary.simpleMessage("فتح السجل"),
    "splitRest": m84,
    "splitRestOthers": m85,
    "splitRow": m86,
    "splitRowFromList": MessageLookupByLibrary.simpleMessage(
      "من قائمة المكان: يبقى في هذا السجل",
    ),
    "splitTo": m87,
    "status": MessageLookupByLibrary.simpleMessage("الحالة"),
    "submissionDeleteNotAllowed": MessageLookupByLibrary.simpleMessage(
      "لا يمكنك حذف هذا السجل بعد إرساله. أبلغ مسؤول النظام.",
    ),
    "submissionFormNotAllowed": MessageLookupByLibrary.simpleMessage(
      "لا يُسمح لك بإرسال هذه الاستمارة في هذا المكان. زامن، وإن تكرر، فأبلغ مسؤول النظام.",
    ),
    "submissionFormVersionNotOnServer": MessageLookupByLibrary.simpleMessage(
      "لم يُرسل هذا السجل: نسخة استمارته غير متاحة. أبلغ مسؤول النظام.",
    ),
    "submissionHouseholdDataFault": MessageLookupByLibrary.simpleMessage(
      "لم يُرسل هذا السجل: في عناصر قائمته خلل. أرسله مرة أخرى، وإن تكرر، فأبلغ مسؤول النظام.",
    ),
    "submissionHouseholdNotInVillage": MessageLookupByLibrary.simpleMessage(
      "لم يُرسل هذا السجل: فيه عنصر ليس من قائمة مكانه. زامن واختره من القائمة، ثم اضغط «بيانات نهائية».",
    ),
    "submissionHouseholdUnknown": MessageLookupByLibrary.simpleMessage(
      "لم يُرسل هذا السجل: فيه عنصر غير معروف. اختره من القائمة أو أضفه مرة أخرى، ثم اضغط «بيانات نهائية».",
    ),
    "submissionMadeByOtherUser": MessageLookupByLibrary.simpleMessage(
      "لا يمكنك تعديل هذا السجل: أدخله مستخدم آخر. أبلغ مسؤول النظام.",
    ),
    "submissionOutOfScope": MessageLookupByLibrary.simpleMessage(
      "لا يمكنك تعديل هذا السجل: لم يعد ضمن عملك. أبلغ مسؤول النظام.",
    ),
    "submissionRejected": MessageLookupByLibrary.simpleMessage(
      "لم يُرسل هذا السجل: مكانه غير معروف. زامن، ثم أرسله، وإن تكرر، فأبلغ مسؤول النظام.",
    ),
    "submissionServerError": MessageLookupByLibrary.simpleMessage(
      "لم يُرسل هذا السجل. أرسله لاحقًا، وإن تكرر، فأبلغ مسؤول النظام.",
    ),
    "submissionTeamAccessDenied": MessageLookupByLibrary.simpleMessage(
      "لم تعد لك صلاحية على فريق هذا السجل. زامن، وإن تكرر، فأبلغ مسؤول النظام.",
    ),
    "submissionTeamUnavailable": MessageLookupByLibrary.simpleMessage(
      "لم يعد فريق هذا السجل متاحًا. زامن، وإن تكرر، فأبلغ مسؤول النظام.",
    ),
    "summary": MessageLookupByLibrary.simpleMessage("ملخص"),
    "summaryAction": MessageLookupByLibrary.simpleMessage("الملخص"),
    "summaryAddFilter": MessageLookupByLibrary.simpleMessage("إضافة تصفية"),
    "summaryAddLevel": MessageLookupByLibrary.simpleMessage("إضافة مستوى"),
    "summaryAllBut": m88,
    "summaryCannotAddHere": MessageLookupByLibrary.simpleMessage(
      "لا يمكنك إضافة سجل من هذه الاستمارة هنا",
    ),
    "summaryClauseSeparator": MessageLookupByLibrary.simpleMessage("؛ "),
    "summaryCouldNotLoad": MessageLookupByLibrary.simpleMessage(
      "تعذّر عرض الملخص. ارجع، ثم حاول مرة أخرى.",
    ),
    "summaryFilter": MessageLookupByLibrary.simpleMessage("التصفية"),
    "summaryFold": m89,
    "summaryKeysPath": m90,
    "summaryLevelOne": MessageLookupByLibrary.simpleMessage("المستوى 1"),
    "summaryNoMarkedFields": MessageLookupByLibrary.simpleMessage(
      "لا حقل من هذه الاستمارة في الملخص. زامن، وإن لم تظهر أعمدتها، فأبلغ مسؤول النظام.",
    ),
    "summaryNoRecordMatches": MessageLookupByLibrary.simpleMessage(
      "لا سجل يطابق التصفية أو البحث.",
    ),
    "summaryNoRecords": MessageLookupByLibrary.simpleMessage("لا توجد سجلات"),
    "summaryNotAddedUp": MessageLookupByLibrary.simpleMessage("لا يُجمع"),
    "summaryNotAddedUpAcross": m91,
    "summaryOfRecords": MessageLookupByLibrary.simpleMessage("ملخص السجلات"),
    "summaryOlderVersions": m92,
    "summaryOneStateStays": MessageLookupByLibrary.simpleMessage(
      "تبقى حالة واحدة على الأقل.",
    ),
    "summaryResizeColumn": MessageLookupByLibrary.simpleMessage(
      "اسحب لتغيير عرض العمود، واضغط مرتين لملاءمته",
    ),
    "summaryRowNoMatch": MessageLookupByLibrary.simpleMessage(
      "لا سجل هنا يطابق التصفية أو البحث. لسجل جديد اضغط +.",
    ),
    "summarySearchTotals": MessageLookupByLibrary.simpleMessage(
      "بحث: الإجمالي للأسطر المطابقة فقط",
    ),
    "summarySettingIncomplete": m93,
    "summarySubtotalLine": m94,
    "summaryThenBy": MessageLookupByLibrary.simpleMessage("ثم حسب"),
    "summaryThenByKey": m95,
    "summaryThisPhoneOnly": MessageLookupByLibrary.simpleMessage(
      "سجلات هذا الهاتف فقط",
    ),
    "summaryThisPhoneOnlyDetail": MessageLookupByLibrary.simpleMessage(
      "يجمع الملخص سجلات هذا الهاتف فقط، لا سجلات الهواتف الأخرى.",
    ),
    "summaryTotal": m96,
    "summaryUnfold": m97,
    "summaryUnreadable": m98,
    "summaryView": MessageLookupByLibrary.simpleMessage("العرض"),
    "summaryViewAndFilter": MessageLookupByLibrary.simpleMessage(
      "العرض والتصفية",
    ),
    "summaryViewChip": m99,
    "switchActivity": MessageLookupByLibrary.simpleMessage("تغيير النشاط"),
    "syncAlreadyRunning": MessageLookupByLibrary.simpleMessage(
      "المزامنة جارية",
    ),
    "syncCompleted": MessageLookupByLibrary.simpleMessage("اكتملت المزامنة"),
    "syncDetails": MessageLookupByLibrary.simpleMessage("التفاصيل"),
    "syncFailed": MessageLookupByLibrary.simpleMessage("فشل الإرسال"),
    "syncInBackground": MessageLookupByLibrary.simpleMessage(
      "متابعة في الخلفية",
    ),
    "syncNotCompleted": MessageLookupByLibrary.simpleMessage(
      "لم تكتمل المزامنة",
    ),
    "syncNotCompletedNext": MessageLookupByLibrary.simpleMessage(
      "ما على الهاتف باقٍ، ويمكنك العمل به. اضغط «مزامنة الآن» مرة أخرى، وإن تكرر، فأبلغ مسؤول النظام.",
    ),
    "syncNotCompletedWhat": m100,
    "syncNow": MessageLookupByLibrary.simpleMessage("مزامنة الآن"),
    "syncProgressCount": m101,
    "syncResourceNotUpdated": MessageLookupByLibrary.simpleMessage(
      "لم يُحدَّث",
    ),
    "syncResourceRunning": MessageLookupByLibrary.simpleMessage(
      "جارٍ التحديث…",
    ),
    "syncResourceStopped": MessageLookupByLibrary.simpleMessage("أُوقف"),
    "syncResourceUpdated": MessageLookupByLibrary.simpleMessage("حُدّث"),
    "syncResourceWaiting": MessageLookupByLibrary.simpleMessage("بالانتظار"),
    "syncRunning": MessageLookupByLibrary.simpleMessage("جارٍ المزامنة…"),
    "syncSettings": MessageLookupByLibrary.simpleMessage("المزامنة"),
    "syncStarted": MessageLookupByLibrary.simpleMessage("بدأت المزامنة"),
    "syncStop": MessageLookupByLibrary.simpleMessage("إيقاف"),
    "syncStoppedByYou": MessageLookupByLibrary.simpleMessage("أوقفتَ المزامنة"),
    "syncTitle": MessageLookupByLibrary.simpleMessage("المزامنة"),
    "synced": MessageLookupByLibrary.simpleMessage("مزامنة"),
    "syncedJustNow": MessageLookupByLibrary.simpleMessage("الآن"),
    "tableAppearance": MessageLookupByLibrary.simpleMessage("المظهر"),
    "tableControl": MessageLookupByLibrary.simpleMessage("إعدادات جدول"),
    "team": MessageLookupByLibrary.simpleMessage("الفريق"),
    "teamFieldHint": MessageLookupByLibrary.simpleMessage("اختر فريقًا"),
    "teamWithCode": m102,
    "teams": MessageLookupByLibrary.simpleMessage("الفرق"),
    "textHint": MessageLookupByLibrary.simpleMessage("أدخل نصًا"),
    "thisFieldIsRequired": MessageLookupByLibrary.simpleMessage(
      "هذا الحقل مطلوب.",
    ),
    "thisMonth": MessageLookupByLibrary.simpleMessage("هذا الشهر"),
    "thisWeek": MessageLookupByLibrary.simpleMessage("هذا الأسبوع"),
    "thisYear": MessageLookupByLibrary.simpleMessage("هذه السنة"),
    "timeFieldHint": MessageLookupByLibrary.simpleMessage("اختر وقتًا"),
    "today": MessageLookupByLibrary.simpleMessage("اليوم"),
    "toggleBetweenListAndCardView": MessageLookupByLibrary.simpleMessage(
      "التبديل بين الجدول والبطاقات",
    ),
    "toggleBrightness": MessageLookupByLibrary.simpleMessage("الوضع الفاتح"),
    "trueOnlyFieldHint": MessageLookupByLibrary.simpleMessage("قيمة صحيحة فقط"),
    "undo": MessageLookupByLibrary.simpleMessage("تراجع"),
    "unitIntervalFieldHint": MessageLookupByLibrary.simpleMessage(
      "أدخل قيمة بين 0 و1",
    ),
    "unsavedChangesWarning": MessageLookupByLibrary.simpleMessage(
      "تغييرات غير محفوظة",
    ),
    "unsupportedField": MessageLookupByLibrary.simpleMessage("حقل غير مدعوم"),
    "unsupportedFieldDetail": MessageLookupByLibrary.simpleMessage(
      "قيمة هذا الحقل محفوظة، لكن عرضه يحتاج إلى إصدار أحدث. حدّث التطبيق.",
    ),
    "updateNow": MessageLookupByLibrary.simpleMessage("تحديث"),
    "updatePlayNoAnswer": MessageLookupByLibrary.simpleMessage(
      "لم يردّ Google Play. تأكد من الاتصال، ثم اضغط «تحديث» مرة أخرى.",
    ),
    "updateReadyToInstall": MessageLookupByLibrary.simpleMessage(
      "إصدار جديد من التطبيق جاهز للتثبيت",
    ),
    "updateRequired": MessageLookupByLibrary.simpleMessage(
      "حدّث التطبيق لمتابعة العمل، وتبقى سجلاتك كما هي.",
    ),
    "uploading": MessageLookupByLibrary.simpleMessage("جارٍ الإرسال"),
    "urlFieldHint": MessageLookupByLibrary.simpleMessage(
      "رابط يبدأ بـ ⁦https://⁩",
    ),
    "userSettings": MessageLookupByLibrary.simpleMessage("الحساب"),
    "username": MessageLookupByLibrary.simpleMessage("اسم المستخدم"),
    "usernameFieldHint": MessageLookupByLibrary.simpleMessage(
      "أدخل اسم مستخدم",
    ),
    "valueMustBeGreaterThanOrEqualToError": m103,
    "valueMustBeLessThanOrEqualToError": m104,
    "view": MessageLookupByLibrary.simpleMessage("فتح"),
    "viewDetails": MessageLookupByLibrary.simpleMessage("تفاصيل"),
    "weekOfYear": m105,
    "weekOfYearPicker": m106,
    "years": MessageLookupByLibrary.simpleMessage("سنوات"),
    "yes": MessageLookupByLibrary.simpleMessage("نعم"),
    "yesOrNoFieldHint": MessageLookupByLibrary.simpleMessage("نعم أو لا"),
  };
}
