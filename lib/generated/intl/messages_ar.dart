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

  static String m2(error) => "حدث خطأ أثناء التواصل API النظام: ${error}.";

  static String m3(error) => "شهادة غير صالحة: ${error}";

  static String m4(error) => "طلب HTTP غير صحيح: ${error}.";

  static String m5(error) => "طلب غير صحيح: ${error}.";

  static String m6(error) => "bad response: ${error}";

  static String m7(count) => "سيتم حذف ${count} عنصر، هل أنت متأكد؟";

  static String m8(error) => "لم يتمكن من الإتصال بالسيرفر: ${error}";

  static String m9(error) =>
      "الإتصال بالسيرفر يستغرق وقتًا طويلًا، ابحث عن انترنت جيد وحاول مجدداً: ${error}";

  static String m10(value) => "تم نسخ ${value} للحافظة";

  static String m11(error) => "واجهت قاعدة البيانات خطأ: ${error}.";

  static String m12(count) =>
      "${Intl.plural(count, zero: 'No Elements selected', one: '1 حذف', two: '2 حذف عنصرين', other: '${count} حذف المحدد')}";

  static String m13(count) =>
      "${Intl.plural(count, one: 'لم تُرسل مسودة واحدة: المسودة لا تُرسل حتى تفتحها وتجعلها نهائية.', two: 'لم تُرسل مسودتان: المسودة لا تُرسل حتى تفتحها وتجعلها نهائية.', few: 'لم تُرسل ${count} مسودات: المسودة لا تُرسل حتى تفتحها وتجعلها نهائية.', many: 'لم تُرسل ${count} مسودة: المسودة لا تُرسل حتى تفتحها وتجعلها نهائية.', other: 'لم تُرسل ${count} مسودة: المسودة لا تُرسل حتى تفتحها وتجعلها نهائية.')}";

  static String m14(error) => "لم يتم العثور على نقطة المورد: ${error}.";

  static String m15(error) => "ممنوع: ${error}.";

  static String m16(count) =>
      "${Intl.plural(count, zero: 'لا تتوفر استمارات لهذا العنصر', one: 'تتوفر استمارة واحدة', two: 'تتوفر استمارتان', other: 'تتوفر ${count} استمارات')}";

  static String m17(count) => "غير مرسلة ${count}";

  static String m18(element, names) =>
      "${element} يستخدم حقولًا غير موجودة: ${names}";

  static String m19(count) => "اليوم ${count}";

  static String m20(count) =>
      "${Intl.plural(count, one: 'استمارة واحدة غير متاحة على هذا الهاتف', two: 'استمارتان غير متاحتين على هذا الهاتف', few: '${count} استمارات غير متاحة على هذا الهاتف', many: '${count} استمارةً غير متاحة على هذا الهاتف', other: '${count} استمارة غير متاحة على هذا الهاتف')}";

  static String m21(names) => "بسبب إجابة: ${names}";

  static String m22(count) =>
      "${Intl.plural(count, one: 'في صف واحد', two: 'في صفّين', few: 'في ${count} صفوف', many: 'في ${count} صفًا', other: 'في ${count} صف')}";

  static String m23(count) =>
      "${Intl.plural(count, one: 'صف واحد', two: 'صفّان', few: '${count} صفوف', many: '${count} صفًا', other: '${count} صف')}";

  static String m24(error) => "بيانات غير صالحة: ${error}.";

  static String m25(name) => "أُضيف على هذا الهاتف: ${name}";

  static String m26(name) => "في القائمة: ${name}";

  static String m27(place) =>
      "هذه عناصر أُضيفت على هذا الهاتف، وفي قائمة ${place} عنصر بالاسم نفسه. اختر لكل منها: «من القائمة» أو «أبقها جديدة».";

  static String m28(error) => "الحد الأقصى للطول المسموح به هو ${error}.";

  static String m29(count) =>
      "${Intl.plural(count, zero: ' ', one: 'شهر', two: 'شهران', few: '${count} أشهر', many: '${count} شهرًا', other: '${count} شهر')}";

  static String m30(repeat) => "صفوف من \"${repeat}\"";

  static String m31(error) => "لم يتم العثور على قاعدة بيانات نشطة: ${error}.";

  static String m32(error) =>
      "لم يتمكن من مزامنة معلومات المستخدم من السيرفر: ${error}.";

  static String m33(year) => "من عام ${year}";

  static String m34(phoneTime, serverTime) =>
      "الهاتف يعرض ${phoneTime} والسيرفر ${serverTime}.";

  static String m35(age) => "لم تُحدَّث بيانات الهاتف منذ ${age}";

  static String m36(age) => "لم يكتمل تحديث بيانات الهاتف منذ ${age}";

  static String m37(place) => "أنت تسجّل في: ${place}. صحيح؟";

  static String m38(count) =>
      "${Intl.plural(count, one: 'عنصر ليس على هذا الهاتف', two: 'عنصران ليسا على هذا الهاتف', few: '${count} عناصر ليست على هذا الهاتف', many: '${count} عنصرًا ليست على هذا الهاتف', other: '${count} عنصر ليست على هذا الهاتف')}";

  static String m39(place) => "من: ${place}";

  static String m40(names) =>
      "فيه عناصر من قائمة مكانه لا تنتقل إلى مكان آخر: ${names}. إن كان السجل لمكان آخر فاطلب من مشرفك تصحيحه.";

  static String m41(names) =>
      "فيه عناصر من قائمة مكانه لا تنتقل إلى مكان آخر: ${names}. يمكنك نقل الصفوف المضافة على الهاتف فقط: تنتقل إلى المكان الجديد في سجل جديد، وتبقى صفوف القائمة في هذا السجل.";

  static String m42(names) =>
      "ظهور هذه الصفوف يعتمد على ${names}، ولا يمكن أخذ ذلك إلى سجل جديد: قد تختفي فيه وتضيع عند حفظه. انقل السجل كله إن كانت كل صفوفه للمكان الآخر، وإلا فاطلب من مشرفك.";

  static String m43(names) =>
      "فيه عناصر قائمة أُضيفت على هذا الهاتف يستعملها سجل آخر: ${names}. العنصر في مكان واحد فقط: أزله من أحدهما.";

  static String m44(names) =>
      "فيه عناصر قائمة أُضيفت على هذا الهاتف يستعملها صف يبقى في هذا السجل: ${names}. العنصر في مكان واحد فقط: خذ معه الصفوف التي تستعمله، أو أزله من أحدهما.";

  static String m45(error) =>
      "الإتصال بالسيرفر يستغرق وقتًا طويلًا، حاول مرة أخرى: ${error}";

  static String m46(count) =>
      "عناصر تُؤخذ من قائمة المكان الجديد بدل المضافة على هذا الهاتف: ${count}.";

  static String m47(count) =>
      "عناصر القائمة التي أُضيفت على هذا الهاتف ولا يستعملها غيره تنتقل معه: ${count}.";

  static String m48(place) => "إلى: ${place}";

  static String m49(place) => "نُقل السجل إلى ${place}.";

  static String m50(count) =>
      "${Intl.plural(count, zero: 'لم يتم اختيار أي سجل', one: 'تم اختيار سجل واحد', two: 'تم اختيار سجلين', few: 'تم اختيار ${count} سجلات', many: 'تم اختيار ${count} سجلًا', other: 'تم اختيار ${count} سجل')}";

  static String m51(name) =>
      "${name} موجود في القائمة. هل تريد استخدامه بدلاً من إضافة اسم جديد؟";

  static String m52(name) =>
      "${name} موجود في القائمة ومختار مسبقًا في هذه الاستمارة. هل تريد إضافة اسم جديد بنفس الاسم؟";

  static String m53(name, date) =>
      "تم تسجيل ${name} بتاريخ ${date} في استمارة أخرى. هل تريد تسجيله مرة أخرى؟";

  static String m54(date) => "سُجّل بتاريخ ${date}";

  static String m55(row) =>
      "لم يقبل السيرفر هذا السجل: رمز الملصق في الصف ${row} غير مقبول. عدّل السجل وامسح الملصق الصحيح في ذلك الصف من جديد، أو احذف الصف، ثم اجعله نهائياً وأرسله من جديد.";

  static String m56(field) =>
      "لم يقبل السيرفر هذا السجل: رمز الملصق في \"${field}\" غير مقبول. عدّل السجل وامسح الملصق الصحيح من جديد، ثم اجعله نهائياً وأرسله من جديد.";

  static String m57(row, field) =>
      "لم يقبل السيرفر هذا السجل: رمز الملصق في الصف ${row} (${field}) غير مقبول. عدّل السجل وامسح الملصق الصحيح في ذلك الصف من جديد، أو احذف الصف، ثم اجعله نهائياً وأرسله من جديد.";

  static String m58(name) =>
      "\"${name}\" فارغ. أضف صفًا، أو تابع إن كان فارغًا فعلًا.";

  static String m59(count) =>
      "${Intl.plural(count, one: 'صف واحد', two: 'صفّان', few: '${count} صفوف', many: '${count} صفًا', other: '${count} صف')}";

  static String m60(row) => "أُضيف: ${row}";

  static String m61(row) => "مكرر: مُضاف من قبل في الصف ${row}";

  static String m62(bale) => "رقم ${bale}";

  static String m63(count) => "من الملصق: ${count}";

  static String m64(bale) => "لم يُقرأ عدد ${bale}";

  static String m65(count) => "على الملصق: ${count}";

  static String m66(date) => "أي ${date}";

  static String m67(batch) => "تشغيلة ${batch}";

  static String m68(count) => "العدد: ${count}";

  static String m69(date) => "إنتاج ${date}";

  static String m70(typed, max) => "${typed} من ${max}";

  static String m71(typed, max) => "ناقص: كُتب ${typed} من ${max} رقمًا.";

  static String m72(row) => "هذا الملصق مُضاف من قبل في الصف ${row}.";

  static String m73(row) =>
      "هذا الملصق مُضاف أيضًا في الصف ${row}. امسح الملصق الصحيح، أو احذف الصف.";

  static String m74(field) => "ناقص: ${field}";

  static String m75(logisticUnit, tradeItem) =>
      "وجّه الكاميرا إلى ملصق ${logisticUnit} أو ${tradeItem}.";

  static String m76(logisticUnit, tradeItem) =>
      "ليس ملصق ${logisticUnit} أو ${tradeItem}";

  static String m77(level) => "المقبول في هذه الاستمارة: ${level}.";

  static String m78(level) => "ليس ملصق ${level}";

  static String m79(bale) => "لم يُقرأ رقم ${bale}";

  static String m80(expected) => "من ${expected}";

  static String m81(count) => "يزيد ${count}";

  static String m82(label, value) => "${label}: ${value}";

  static String m83(row) => "حُذف ${row}";

  static String m84(count) => "ينقص ${count}";

  static String m85(level, tail) => "${level} ينتهي بـ ${tail}";

  static String m86(error) =>
      "الإتصال بالسيرفر يستغرق وقتًا طويلًا، حاول مرة أخرى: ${error}";

  static String m87(error) =>
      "خطأ في السيرفر: ${error}. حاول مرة أخرى بعد قليل.";

  static String m88(error) => "انتهت صلاحية الجلسة: ${error}.";

  static String m89(chosen, total) => "${chosen} من ${total}";

  static String m90(place) => "أُنشئ سجل جديد في ${place}. السجلان مسودتان.";

  static String m91(count) =>
      "${Intl.plural(count, one: 'ومعه صف داخلي واحد', two: 'ومعه صفّان داخليان', few: 'ومعه ${count} صفوف داخلية', many: 'ومعه ${count} صفًا داخليًا', other: 'ومعه ${count} صف داخلي')}";

  static String m92(fields) =>
      "تُترك فارغة في السجل الجديد، فاملأها قبل جعله نهائيًا: ${fields}.";

  static String m93(count) =>
      "${Intl.plural(count, one: 'يبقى صف واحد في هذا السجل.', two: 'يبقى صفّان في هذا السجل.', few: 'تبقى ${count} صفوف في هذا السجل.', many: 'يبقى ${count} صفًا في هذا السجل.', other: 'يبقى ${count} صف في هذا السجل.')}";

  static String m94(repeats) => "تبقى في هذا السجل صفوف ${repeats}.";

  static String m95(index) => "الصف ${index}";

  static String m96(count, place) =>
      "${Intl.plural(count, one: 'ينتقل صف واحد إلى سجل جديد في: ${place}.', two: 'ينتقل صفّان إلى سجل جديد في: ${place}.', few: 'تنتقل ${count} صفوف إلى سجل جديد في: ${place}.', many: 'ينتقل ${count} صفًا إلى سجل جديد في: ${place}.', other: 'ينتقل ${count} صف إلى سجل جديد في: ${place}.')}";

  static String m97(error) =>
      "حدث خطأ أثناء محاولة الإرسال، حاول مرة أخرى:\n ${error}";

  static String m98(states) => "الكل عدا ${states}";

  static String m99(group) => "طيّ ⁨${group}⁩";

  static String m100(first, second) => "⁨${first}⁩ ثم ⁨${second}⁩";

  static String m101(field, numbers) => "لا يُجمع عبر «⁨${field}⁩»: ${numbers}";

  static String m102(count) =>
      "${count} من السجلات على نسخة أقدم من الاستمارة: بعض أعمدتها فارغة";

  static String m103(numbers) => "إعداد الاستمارة ناقص، فلا يُجمع: ${numbers}";

  static String m104(group) => "${group} · الإجمالي";

  static String m105(key) => "ثم حسب: ⁨${key}⁩";

  static String m106(groups) => "الإجمالي (${groups})";

  static String m107(group) => "فتح ⁨${group}⁩";

  static String m108(count) => "تعذرت قراءة ${count} من السجلات";

  static String m109(first, second) => "تجميع: ⁨${first}⁩ ثم ⁨${second}⁩";

  static String m110(error) =>
      "حدث خطأ أثناء مزامنة البيانات: ${error}. يرجى المحاولة مرة أخرى.";

  static String m111(names) => "تعذّر تحديث: ${names}.";

  static String m112(done, total) => "حُدّث ${done} من ${total}";

  static String m113(count) =>
      "${Intl.plural(count, zero: 'لا تتوفر استمارات نهائية للمزامنة', one: 'استمارة 1 للمزامنة', two: 'استمارتان للمزامنة', other: '${count} استمارات للمزامنة')}";

  static String m114(error) => "خطأ عند محاولة الوصول لملفات التخزين: ${error}";

  static String m115(error) => "خطأ في إسم المستخدم أو كلمة المرور: ${error}.";

  static String m116(error) =>
      "حدث خطأ غير متوقع: ${error}. يرجى المحاولة مرة أخرى.";

  static String m117(error) => "يجب أن تكون القيمة أكبر من أو تساوي ${error}.";

  static String m118(error) => "يجب أن تكون القيمة أقل من أو تساوي ${error}.";

  static String m119(weekNum) => "الإسبوع ${weekNum}";

  static String m120(count) =>
      "${Intl.plural(count, zero: '', one: 'سنة', two: 'سنتان', few: '${count} سنوات', many: '${count} سنة', other: '${count} سنة')}";

  final messages = _notInlinedMessages(_notInlinedMessages);
  static Map<String, Function> _notInlinedMessages(_) => <String, Function>{
    "about": MessageLookupByLibrary.simpleMessage("عن التطبيق"),
    "aboutTapToCopy": MessageLookupByLibrary.simpleMessage(
      "اضغط على البريد أو الرقم لنسخه",
    ),
    "accountDisabled": MessageLookupByLibrary.simpleMessage(
      "تم تعطيل هذا الحساب. يرجى الاتصال بمسؤول النظام للمساعدة.",
    ),
    "accountInformation": MessageLookupByLibrary.simpleMessage(
      "معلومات الحساب",
    ),
    "actionNeedsConfirmation": MessageLookupByLibrary.simpleMessage(
      "تأكيد الطلب",
    ),
    "activities": MessageLookupByLibrary.simpleMessage("الأنشطة"),
    "activity": MessageLookupByLibrary.simpleMessage("النشاط"),
    "activityFormsCouldNotLoad": MessageLookupByLibrary.simpleMessage(
      "تعذّر عرض الاستمارات. حاول مرة أخرى، وإن تكرر ذلك فأخبر مسؤول النظام.",
    ),
    "activityNoForms": MessageLookupByLibrary.simpleMessage(
      "لا توجد لك استمارات في هذا النشاط. زامن الإعدادات، وإن لم تظهر فأخبر مشرفك.",
    ),
    "addAnItem": MessageLookupByLibrary.simpleMessage("إضافة عنصر"),
    "addNew": MessageLookupByLibrary.simpleMessage("جديد"),
    "ageDays": m0,
    "ageFieldHint": MessageLookupByLibrary.simpleMessage("أدخل العمر"),
    "ageHours": m1,
    "all": MessageLookupByLibrary.simpleMessage("الكل"),
    "allPlaces": MessageLookupByLibrary.simpleMessage("كل الأماكن"),
    "allSubmissions": MessageLookupByLibrary.simpleMessage("كل المرسلات"),
    "allocatedResources": MessageLookupByLibrary.simpleMessage(
      "الموارد المخصصة",
    ),
    "and": MessageLookupByLibrary.simpleMessage("و"),
    "anyDay": MessageLookupByLibrary.simpleMessage("أي يوم"),
    "apiError": m2,
    "appName": MessageLookupByLibrary.simpleMessage("Datarun"),
    "appVersion": MessageLookupByLibrary.simpleMessage("إصدار التطبيق"),
    "appearance": MessageLookupByLibrary.simpleMessage("المظهر"),
    "assignmentDetail": MessageLookupByLibrary.simpleMessage("تفاصيل المكان"),
    "assignments": MessageLookupByLibrary.simpleMessage("أماكن العمل"),
    "authInvalidCredentials": MessageLookupByLibrary.simpleMessage(
      "كلمة المرور أو اسم المستخدم غير صحيح",
    ),
    "authSessionExpired": MessageLookupByLibrary.simpleMessage(
      "انتهت صلاحية الجلسة. يرجى تسجيل الدخول للمتابعة.",
    ),
    "badCertificate": m3,
    "badHttpRequest": m4,
    "badRequestToEndPoint": m5,
    "badResponse": m6,
    "barcodeQrScan": MessageLookupByLibrary.simpleMessage("Barcode/QR Code"),
    "booleanFieldHint": MessageLookupByLibrary.simpleMessage(
      "أدخل قيمة منطقية",
    ),
    "cancel": MessageLookupByLibrary.simpleMessage("إلغاء"),
    "cancelSyncing": MessageLookupByLibrary.simpleMessage(
      "إيقاف والمزامنة لاحقًا",
    ),
    "cancelled": MessageLookupByLibrary.simpleMessage("ملغى"),
    "changePassword": MessageLookupByLibrary.simpleMessage("تغيير كلمة السر"),
    "checkFieldsLater": MessageLookupByLibrary.simpleMessage("ليس الآن"),
    "checkingSession": MessageLookupByLibrary.simpleMessage(
      "ضبط جلسة المستخدم...",
    ),
    "chooseForm": MessageLookupByLibrary.simpleMessage("اختر الاستمارة"),
    "choosePlace": MessageLookupByLibrary.simpleMessage("اختر المكان"),
    "clearFilters": MessageLookupByLibrary.simpleMessage("إلغا التصفية"),
    "clearSearch": MessageLookupByLibrary.simpleMessage("إفراغ البحث"),
    "close": MessageLookupByLibrary.simpleMessage("إغلاق"),
    "closeWithoutSaving": MessageLookupByLibrary.simpleMessage("إغلاق وحذف؟"),
    "compactTable": MessageLookupByLibrary.simpleMessage("جدول مضموم"),
    "completed": MessageLookupByLibrary.simpleMessage("مكتمل"),
    "configurationReady": MessageLookupByLibrary.simpleMessage(
      "اكتملت تهيئة التطبيق",
    ),
    "confirm": MessageLookupByLibrary.simpleMessage("تأكيد"),
    "confirmDeleteItemsSelected": m7,
    "confirmSyncFormData": MessageLookupByLibrary.simpleMessage(
      "هل أنت متأكد أنك تريد مزامنة البيانات المحددة؟",
    ),
    "confirmationWarning": MessageLookupByLibrary.simpleMessage(
      "قد يؤدي تغيير الخيار إلى تفريغ أي بيانات تعتمد على إجابة هذا السؤال، تأكيد؟",
    ),
    "conformDeleteMsg": MessageLookupByLibrary.simpleMessage(
      "هل أنت متأكد أنك تريد إزالة هذا القسم؟",
    ),
    "connectionError": m8,
    "connectionTimeout": m9,
    "contact": MessageLookupByLibrary.simpleMessage("للتواصل"),
    "coordinatesFieldHint": MessageLookupByLibrary.simpleMessage(
      "اختر إحداثيات",
    ),
    "copiedToClipboard": m10,
    "copyAll": MessageLookupByLibrary.simpleMessage("نسخ الكل"),
    "copyToClipboard": MessageLookupByLibrary.simpleMessage("نسخ للحافظة"),
    "created": MessageLookupByLibrary.simpleMessage("الإنشاء"),
    "createdDate": MessageLookupByLibrary.simpleMessage("تاريخ الإنشاء"),
    "currentOperations": MessageLookupByLibrary.simpleMessage(
      "العملية الحالية:",
    ),
    "currentUsername": MessageLookupByLibrary.simpleMessage("المستخدم الحالي"),
    "dashboard": MessageLookupByLibrary.simpleMessage("الرئيسية"),
    "dataElements": MessageLookupByLibrary.simpleMessage("عناصر البيانات"),
    "dataFieldHint": MessageLookupByLibrary.simpleMessage("اختر تاريخًا"),
    "dataSubmission": MessageLookupByLibrary.simpleMessage("بيانات مرسلة"),
    "dataSubmissions": MessageLookupByLibrary.simpleMessage("بيانات مرسلة"),
    "dataTimeFieldHint": MessageLookupByLibrary.simpleMessage(
      "أدخل تاريخًا ووقتًا",
    ),
    "databaseConnectionFailed": MessageLookupByLibrary.simpleMessage(
      "فشل في الاتصال بقاعدة البيانات. يرجى المحاولة مرة أخرى أو الاتصال بمسؤول النظام.",
    ),
    "databaseInternalError": m11,
    "databaseQueryFailed": MessageLookupByLibrary.simpleMessage(
      "حدث خطأ أثناء معالجة طلب قاعدة البيانات. يرجى المحاولة مرة أخرى.",
    ),
    "dateAfterToday": MessageLookupByLibrary.simpleMessage(
      "لا يمكن أن يكون التاريخ بعد اليوم",
    ),
    "dateOfBirth": MessageLookupByLibrary.simpleMessage("تاريخ الميلاد"),
    "day": MessageLookupByLibrary.simpleMessage("اليوم"),
    "days": MessageLookupByLibrary.simpleMessage("أيام"),
    "delete": MessageLookupByLibrary.simpleMessage("حذف"),
    "deleteConfirmationMessage": MessageLookupByLibrary.simpleMessage(
      "هل تريد بالتأكيد حذف هذا العنصر؟",
    ),
    "deleteItem": MessageLookupByLibrary.simpleMessage("حذف العنصر"),
    "deleteRestore": MessageLookupByLibrary.simpleMessage("حذف/استعادة"),
    "deleteRowWithoutSaving": MessageLookupByLibrary.simpleMessage(
      "هل تريد حذف الصف دون حفظ التغييرات؟",
    ),
    "deleteSelected": m12,
    "demoLogin": MessageLookupByLibrary.simpleMessage("Demo Login"),
    "developerName": MessageLookupByLibrary.simpleMessage("حمزة السادة"),
    "development": MessageLookupByLibrary.simpleMessage("التطوير"),
    "differentOfflineUser": MessageLookupByLibrary.simpleMessage(
      "جلسة عدم الاتصال الحالية موثقة لمستخدم مختلف.",
    ),
    "discard": MessageLookupByLibrary.simpleMessage("تجاهل"),
    "dismiss": MessageLookupByLibrary.simpleMessage("حسنًا"),
    "done": MessageLookupByLibrary.simpleMessage("اكتمل"),
    "downloaded": MessageLookupByLibrary.simpleMessage("حفظ"),
    "draft": MessageLookupByLibrary.simpleMessage("مسودة"),
    "draftsNotSent": m13,
    "dueDate": MessageLookupByLibrary.simpleMessage("تاريخ الاستحقاق"),
    "dueDay": MessageLookupByLibrary.simpleMessage("يوم الاستحقاق"),
    "edit": MessageLookupByLibrary.simpleMessage("تعديل"),
    "editItem": MessageLookupByLibrary.simpleMessage("تعديل"),
    "editView": MessageLookupByLibrary.simpleMessage("تعديل/عرض"),
    "emailFieldHint": MessageLookupByLibrary.simpleMessage(
      "أدخل بريدًا إلكترونيًا",
    ),
    "empty": MessageLookupByLibrary.simpleMessage("فارغ"),
    "endPointNotFound": m14,
    "enterAValidNumber": MessageLookupByLibrary.simpleMessage(
      "يرجى إدخال رقم صالح.",
    ),
    "enterYourUsername": MessageLookupByLibrary.simpleMessage(
      "من فضلك أدخل اسم المستخدم",
    ),
    "entryDay": MessageLookupByLibrary.simpleMessage("يوم الإدخال"),
    "error": MessageLookupByLibrary.simpleMessage("خطأ"),
    "errorOpeningForm": MessageLookupByLibrary.simpleMessage(
      "حدث خطأ أثناء فتح الاستمارة",
    ),
    "errorOpeningNewForm": MessageLookupByLibrary.simpleMessage(
      "حدث خطأ أثناء فتح الإستمارة",
    ),
    "errorSubmittingForm": MessageLookupByLibrary.simpleMessage(
      "خطأ وقت الإرسال",
    ),
    "errorSummary": MessageLookupByLibrary.simpleMessage("ملخص الأخطاء"),
    "expired": MessageLookupByLibrary.simpleMessage("انتهى وقته"),
    "failureCount": MessageLookupByLibrary.simpleMessage("عدد الإخفاقات"),
    "fetchUpdates": MessageLookupByLibrary.simpleMessage("مزامنة إعدادات"),
    "fieldContainErrors": MessageLookupByLibrary.simpleMessage("يحوي أخطاء"),
    "fieldIsMandatory": MessageLookupByLibrary.simpleMessage("الحقل مطلوب"),
    "fieldsWithErrorInfo": MessageLookupByLibrary.simpleMessage(
      "قم بالرجوع ومراجعة الإخطاء أو (ليس الآن) للحفظ والمراجعة في وقت لاحق! لن يتسنى لك تعيين الاستمارة كنهائية وإرسالها إلا بعد تصحيح الأخطاء: ",
    ),
    "fileResourceFieldHint": MessageLookupByLibrary.simpleMessage("اختر ملفًا"),
    "filterBy": MessageLookupByLibrary.simpleMessage("تصفية حسب"),
    "filters": MessageLookupByLibrary.simpleMessage("تصفية"),
    "finalData": MessageLookupByLibrary.simpleMessage("بيانات نهائية"),
    "finalized": MessageLookupByLibrary.simpleMessage("نهائية"),
    "firstName": MessageLookupByLibrary.simpleMessage("الاسم الأول"),
    "fixedTableColumns": MessageLookupByLibrary.simpleMessage(
      "تثبيت أعمدة التفاعل",
    ),
    "forbidden": m15,
    "form": m16,
    "formContainsSomeErrors": MessageLookupByLibrary.simpleMessage(
      " يوجد أخطاء في بعض الحقول",
    ),
    "formNotOnPhoneNext": MessageLookupByLibrary.simpleMessage(
      "زامن للحصول عليها",
    ),
    "formNotSentCount": m17,
    "formSetupErrorTitle": MessageLookupByLibrary.simpleMessage(
      "في إعداد هذه الاستمارة خطأ: بعض التحققات أو الشروط لن تعمل. أبلغ مسؤول النظام.",
    ),
    "formSetupUnknownFields": m18,
    "formSummaryView": MessageLookupByLibrary.simpleMessage(
      "عرض خلاصة الاستمارة",
    ),
    "formTemplates": MessageLookupByLibrary.simpleMessage("الاستمارات"),
    "formTodayCount": m19,
    "forms": MessageLookupByLibrary.simpleMessage("استمارات"),
    "formsAssigned": MessageLookupByLibrary.simpleMessage("إستمارات"),
    "formsNotOnPhone": m20,
    "fullName": MessageLookupByLibrary.simpleMessage("الاسم الكامل"),
    "fullNameFieldHint": MessageLookupByLibrary.simpleMessage(
      "أدخل الاسم الكامل",
    ),
    "fullNameIsRequired": MessageLookupByLibrary.simpleMessage(
      "مطلوب إدخال إسم رُباعي صحيح.",
    ),
    "generalErrorMessage": MessageLookupByLibrary.simpleMessage(
      "The application has encountered an unknown error, Please try again later.",
    ),
    "generalErrorTitle": MessageLookupByLibrary.simpleMessage("حدث خطأ ما"),
    "genericError": MessageLookupByLibrary.simpleMessage("خطأ غير محدد"),
    "goBack": MessageLookupByLibrary.simpleMessage("رجوع"),
    "groupBy": MessageLookupByLibrary.simpleMessage("تجميع حسب"),
    "hiddenCheckFailedBody": MessageLookupByLibrary.simpleMessage(
      "لم يُحفظ شيء: تعذّر معرفة ما سيحذفه الحفظ من هذا السجل. اخرج دون حفظ ثم افتح السجل مرة أخرى، وإن تكرر ذلك فأبلغ مسؤول النظام.",
    ),
    "hiddenCheckFailedTitle": MessageLookupByLibrary.simpleMessage(
      "تعذّر التحقق قبل الحفظ",
    ),
    "hiddenDropBecause": m21,
    "hiddenDropDeleteAndSave": MessageLookupByLibrary.simpleMessage(
      "احذفها واحفظ",
    ),
    "hiddenDropInRows": m22,
    "hiddenDropIntro": MessageLookupByLibrary.simpleMessage(
      "إجابةٌ تُخفي الآن ما يلي، وهو محفوظ في هذا السجل. الحفظ الآن يحذفه:",
    ),
    "hiddenDropKeepEditing": MessageLookupByLibrary.simpleMessage(
      "متابعة التعديل",
    ),
    "hiddenDropKeepHow": MessageLookupByLibrary.simpleMessage(
      "لإبقائها، أعِد الإجابة كما كانت ثم احفظ.",
    ),
    "hiddenDropLeave": MessageLookupByLibrary.simpleMessage("اخرج دون حفظ"),
    "hiddenDropLeaveNote": MessageLookupByLibrary.simpleMessage(
      "الخروج دون حفظ يُبقي السجل كما حُفظ آخر مرة، وتضيع تعديلاتك التي لم تُحفظ.",
    ),
    "hiddenDropRows": m23,
    "hiddenDropTitle": MessageLookupByLibrary.simpleMessage(
      "الحفظ سيحذف بيانات مخفية",
    ),
    "hidePassword": MessageLookupByLibrary.simpleMessage("اخفاء كلمة السر"),
    "hideSyncedRows": MessageLookupByLibrary.simpleMessage(
      "إخفاء دائم للمزامن",
    ),
    "home": MessageLookupByLibrary.simpleMessage("الرئيسة"),
    "imageFieldHint": MessageLookupByLibrary.simpleMessage("اختر صورة"),
    "in_progress": MessageLookupByLibrary.simpleMessage("قيد التنفيذ"),
    "includeDeleted": MessageLookupByLibrary.simpleMessage("تضمين المحذوف"),
    "integerFieldHint": MessageLookupByLibrary.simpleMessage(
      "أدخل عددًا صحيحًا",
    ),
    "integerOrZeroFieldHint": MessageLookupByLibrary.simpleMessage(
      "أدخل عددًا صحيحًا أو صفرًا",
    ),
    "internetIsConnected": MessageLookupByLibrary.simpleMessage(
      "متصل بالإنترنت",
    ),
    "invalidData": m24,
    "itemRemoved": MessageLookupByLibrary.simpleMessage("تم الحذف"),
    "language": MessageLookupByLibrary.simpleMessage("اللغة"),
    "lastConfigurationSyncTime": MessageLookupByLibrary.simpleMessage(
      "آخر مزامنة",
    ),
    "lastName": MessageLookupByLibrary.simpleMessage("اللقب"),
    "lastSendAttempt": MessageLookupByLibrary.simpleMessage("آخر محاولة إرسال"),
    "lastSync": MessageLookupByLibrary.simpleMessage("وقت آخر مزامنة"),
    "lastSyncNotCompleted": MessageLookupByLibrary.simpleMessage(
      "لم تكتمل آخر مزامنة",
    ),
    "lastSyncRetries": MessageLookupByLibrary.simpleMessage("تُعاد تلقائيًا"),
    "lastSyncRetriesOrTap": MessageLookupByLibrary.simpleMessage(
      "تُعاد تلقائيًا، أو اضغط للمزامنة الآن",
    ),
    "lastThreeDays": MessageLookupByLibrary.simpleMessage("آخر 3 أيام"),
    "lastThreeMonths": MessageLookupByLibrary.simpleMessage("آخر 3 أشهر"),
    "lastmodifiedDate": MessageLookupByLibrary.simpleMessage("تاريخ آخر تعديل"),
    "leavePractice": MessageLookupByLibrary.simpleMessage("إنهاء التدريب"),
    "leavePracticeConfirmBody": MessageLookupByLibrary.simpleMessage(
      "سيُحذف من هذا الهاتف كل ما سُجّل في التدريب، ولا يمكن استرجاعه. عملك الفعلي لا يتأثر.",
    ),
    "leavePracticeConfirmTitle": MessageLookupByLibrary.simpleMessage(
      "إنهاء التدريب؟",
    ),
    "leavePracticeHint": MessageLookupByLibrary.simpleMessage(
      "يحذف بيانات التدريب من هذا الهاتف",
    ),
    "level": MessageLookupByLibrary.simpleMessage("المستوى"),
    "listMatchAdded": m25,
    "listMatchAllFromList": MessageLookupByLibrary.simpleMessage(
      "من القائمة للجميع",
    ),
    "listMatchContinue": MessageLookupByLibrary.simpleMessage("متابعة"),
    "listMatchInList": m26,
    "listMatchIntro": m27,
    "listMatchKeepNew": MessageLookupByLibrary.simpleMessage("أبقها جديدة"),
    "listMatchTitle": MessageLookupByLibrary.simpleMessage(
      "أسماء موجودة في قائمة المكان الجديد",
    ),
    "listMatchUseList": MessageLookupByLibrary.simpleMessage("من القائمة"),
    "listSeparator": MessageLookupByLibrary.simpleMessage("، "),
    "loadMore": MessageLookupByLibrary.simpleMessage("تحميل المزيد"),
    "loading": MessageLookupByLibrary.simpleMessage("تحميل ..."),
    "logOut": MessageLookupByLibrary.simpleMessage("تسجيل الخروج؟"),
    "logOutAnyway": MessageLookupByLibrary.simpleMessage("تسجيل الخروج"),
    "login": MessageLookupByLibrary.simpleMessage("تسجيل الدخول"),
    "loginUsername": MessageLookupByLibrary.simpleMessage("حساب تسجيل الدخول"),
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
    "managed": MessageLookupByLibrary.simpleMessage("إدارة"),
    "markAsFinalData": MessageLookupByLibrary.simpleMessage(
      "حقول مكتملة، هل تبريد تعيين هذه البيانات كنهائية وجاهزة للإرسال؟",
    ),
    "materialVersion": MessageLookupByLibrary.simpleMessage("Material Version"),
    "maximumAllowedLengthIsError": m28,
    "merged": MessageLookupByLibrary.simpleMessage("مدمج"),
    "middleName": MessageLookupByLibrary.simpleMessage("الاسم الأوسط"),
    "mobile": MessageLookupByLibrary.simpleMessage("رقم الهاتف"),
    "modified": MessageLookupByLibrary.simpleMessage("التعديل"),
    "month": m29,
    "months": MessageLookupByLibrary.simpleMessage("أشهر"),
    "moveAddedRowsOnly": MessageLookupByLibrary.simpleMessage(
      "انقل الصفوف المضافة على الهاتف فقط",
    ),
    "moveContinue": MessageLookupByLibrary.simpleMessage("متابعة"),
    "moveRowsHint": MessageLookupByLibrary.simpleMessage(
      "تنتقل إلى سجل جديد في المكان الآخر، ويبقى الباقي هنا",
    ),
    "moveRowsOf": m30,
    "moveWholeRecord": MessageLookupByLibrary.simpleMessage("السجل كله"),
    "moveWholeRecordHint": MessageLookupByLibrary.simpleMessage(
      "ينتقل بكل صفوفه",
    ),
    "negativeIntegerFieldHint": MessageLookupByLibrary.simpleMessage(
      "أدخل عددًا صحيحًا سالبًا",
    ),
    "networkConnectionFailed": MessageLookupByLibrary.simpleMessage(
      "فشل في الاتصال بالشبكة. يرجى التحقق من الاتصال والمحاولة مرة أخرى.",
    ),
    "networkTimeout": MessageLookupByLibrary.simpleMessage(
      "انتهت مهلة الطلب. يرجى المحاولة مرة أخرى.",
    ),
    "newItem": MessageLookupByLibrary.simpleMessage("إضافة"),
    "newRecord": MessageLookupByLibrary.simpleMessage("سجل جديد"),
    "newRecordNowhere": MessageLookupByLibrary.simpleMessage(
      "لا يوجد مكان تضيف فيه سجلاً من هذه الاستمارة. زامن الإعدادات، وإن تكرر ذلك فأخبر مشرفك.",
    ),
    "nmcpYemen": MessageLookupByLibrary.simpleMessage(
      "البرنامج الوطني لمكافحة الملاريا",
    ),
    "no": MessageLookupByLibrary.simpleMessage("لا"),
    "noActiveDatabaseFound": m31,
    "noActivitiesYet": MessageLookupByLibrary.simpleMessage(
      "لا توجد لك أنشطة على هذا الهاتف. زامن الإعدادات، وإن لم تظهر فأخبر مشرفك.",
    ),
    "noAuthenticatedUser": MessageLookupByLibrary.simpleMessage(
      "بيانات الاعتماد المقدمة لا تطابق مستخدمًا سبق وأن سجل. لا يمكن تسجيل الدخول في وضع عدم الاتصال بالإنترنت.",
    ),
    "noAuthenticatedUserOffline": MessageLookupByLibrary.simpleMessage(
      "لم يتم توثيق المستخدم مسبقاً. لا يمكن تسجيل الدخول في وضع عدم الاتصال.",
    ),
    "noConnection": MessageLookupByLibrary.simpleMessage("لا يتوفر إنترنت"),
    "noConnectionMessage": MessageLookupByLibrary.simpleMessage(
      "يرجى التأكد من اتصال بالإنترنت والمحاولة مرة أخرى",
    ),
    "noFormsAvailable": MessageLookupByLibrary.simpleMessage(
      "لا تتوفر استمارات لهذا النشاط",
    ),
    "noInternetAccess": MessageLookupByLibrary.simpleMessage("غير متصل"),
    "noItemsFound": MessageLookupByLibrary.simpleMessage("لا يوجد أي عنصر"),
    "noMoreItems": MessageLookupByLibrary.simpleMessage("لا توجد عناصر أخرى."),
    "noSubmissions": MessageLookupByLibrary.simpleMessage("لا توجد بيانات"),
    "noSyncYet": MessageLookupByLibrary.simpleMessage("لم يحدث بعد"),
    "noSyncsYet": MessageLookupByLibrary.simpleMessage("لم تتم أي مزامنة بعد"),
    "noUserDetailsFetchedFromServer": m32,
    "noValue": MessageLookupByLibrary.simpleMessage("بلا قيمة"),
    "notNow": MessageLookupByLibrary.simpleMessage("ليس الآن"),
    "notSent": MessageLookupByLibrary.simpleMessage("غير مرسلة"),
    "notSentAssignmentMissing": MessageLookupByLibrary.simpleMessage(
      "لم يُرسل هذا السجل: مكانه غير موجود على الهاتف. زامن الإعدادات، ثم أرسله من جديد؛ وإن لم يُرسل فأخبر مشرفك.",
    ),
    "notSentFormVersionMissing": MessageLookupByLibrary.simpleMessage(
      "لم يُرسل هذا السجل: نسخة الاستمارة التي أُدخل بها غير موجودة على الهاتف. زامن الإعدادات، ثم أرسله من جديد؛ وإن لم يُرسل فأخبر مسؤول النظام.",
    ),
    "notSentInvalidHousehold": MessageLookupByLibrary.simpleMessage(
      "لم يُرسل هذا السجل: فيه عنصر من القائمة غير صالح. عدّل السجل واختره من القائمة من جديد، ثم اجعله نهائياً وأرسله من جديد.",
    ),
    "notSentNoAssignment": MessageLookupByLibrary.simpleMessage(
      "لم يُرسل هذا السجل: لم يُحدَّد مكانه. أخبر مسؤول النظام.",
    ),
    "not_started": MessageLookupByLibrary.simpleMessage("لم يبدأ"),
    "nothingMatches": MessageLookupByLibrary.simpleMessage(
      "لا شيء يطابق البحث",
    ),
    "notifications": MessageLookupByLibrary.simpleMessage("تنبيهات"),
    "numberFieldHint": MessageLookupByLibrary.simpleMessage("أدخل رقمًا"),
    "objectAccessClosed": MessageLookupByLibrary.simpleMessage(
      "الوصول مغلق لهذا الكائن",
    ),
    "objectAccessDenied": MessageLookupByLibrary.simpleMessage(
      "الوصول مرفوض لهذا الكائن",
    ),
    "ofYear": m33,
    "ok": MessageLookupByLibrary.simpleMessage("موافق"),
    "oneLetterFieldHint": MessageLookupByLibrary.simpleMessage(
      "أدخل حرفًا واحدًا",
    ),
    "online": MessageLookupByLibrary.simpleMessage("متصل"),
    "open": MessageLookupByLibrary.simpleMessage("فتح"),
    "openNewForm": MessageLookupByLibrary.simpleMessage("استمارة جديدة"),
    "openSettings": MessageLookupByLibrary.simpleMessage("فتح الإعدادات"),
    "openingForm": MessageLookupByLibrary.simpleMessage("جارٍ فتح الاستمارة…"),
    "openingFormFailed": MessageLookupByLibrary.simpleMessage(
      "تعذّر فتح الاستمارة. ارجع، ثم حاول مرة أخرى.",
    ),
    "optionSets": MessageLookupByLibrary.simpleMessage("مجموعات الاختيار"),
    "options": MessageLookupByLibrary.simpleMessage("خيارات"),
    "orgUnitDialogTitle": MessageLookupByLibrary.simpleMessage(
      "ابحث عن المكان",
    ),
    "orgUnitHelpText": MessageLookupByLibrary.simpleMessage("اختر اسم المكان"),
    "orgUnitInputLabel": MessageLookupByLibrary.simpleMessage(
      "اختر اسم المكان",
    ),
    "orgUnits": MessageLookupByLibrary.simpleMessage("الأماكن"),
    "organization": MessageLookupByLibrary.simpleMessage("الوحدة التنظيمية"),
    "orgunitFieldHint": MessageLookupByLibrary.simpleMessage("اختر المكان"),
    "otherActivitiesNotSent": MessageLookupByLibrary.simpleMessage(
      "سجلات غير مرسلة في نشاط آخر",
    ),
    "password": MessageLookupByLibrary.simpleMessage("كلمة المرور"),
    "percentageFieldHint": MessageLookupByLibrary.simpleMessage(
      "أدخل نسبة مئوية",
    ),
    "performFirstSync": MessageLookupByLibrary.simpleMessage(
      "قم بالمزامنة الأولى",
    ),
    "permissionDenied": MessageLookupByLibrary.simpleMessage("تم رفض الإذن"),
    "personInformation": MessageLookupByLibrary.simpleMessage("معلومات الشخص"),
    "phoneClockWrongStep": MessageLookupByLibrary.simpleMessage(
      "صحّحه من إعدادات الهاتف، وإلا ستُسجَّل تواريخ خاطئة في الاستمارات.",
    ),
    "phoneClockWrongTimes": m34,
    "phoneClockWrongTitle": MessageLookupByLibrary.simpleMessage(
      "تاريخ أو وقت الهاتف غير صحيح",
    ),
    "phoneDataOld": m35,
    "phoneDataPartlyOld": m36,
    "phoneNumberFieldHint": MessageLookupByLibrary.simpleMessage(
      "أدخل رقم هاتف",
    ),
    "place": MessageLookupByLibrary.simpleMessage("المكان"),
    "placeCheckChooseAnother": MessageLookupByLibrary.simpleMessage(
      "اختر مكانًا آخر",
    ),
    "placeCheckNoList": MessageLookupByLibrary.simpleMessage(
      "لا توجد على هذا الهاتف قائمة من السيرفر لهذا المكان. إن كانت له قائمة، زامن أولًا.",
    ),
    "placeCheckNoOther": MessageLookupByLibrary.simpleMessage(
      "لا يوجد مكان آخر يمكن إضافة سجل من هذه الاستمارة فيه.",
    ),
    "placeCheckRecordingIn": m37,
    "placeCheckStart": MessageLookupByLibrary.simpleMessage("ابدأ"),
    "placeCheckTitle": MessageLookupByLibrary.simpleMessage("تأكيد المكان"),
    "placementBlockedTitle": MessageLookupByLibrary.simpleMessage(
      "غير ممكن الآن",
    ),
    "placementChecking": MessageLookupByLibrary.simpleMessage("جارٍ التحقق…"),
    "placementEntriesNotOnPhone": m38,
    "placementFailed": MessageLookupByLibrary.simpleMessage(
      "لم يتغير شيء. حاول مرة أخرى.",
    ),
    "placementFrom": m39,
    "placementListChanged": MessageLookupByLibrary.simpleMessage(
      "تغيّرت قائمة المكان الجديد للتو، فلم يتغير شيء. حاول مرة أخرى.",
    ),
    "placementListEntries": m40,
    "placementListEntriesRows": m41,
    "placementNotAllowed": MessageLookupByLibrary.simpleMessage(
      "يمكن نقل السجل، كله أو صفوف منه، قبل أول إرسال له فقط. هذا السجل أُرسل أو يُرسل الآن، وقد يكون عند السيرفر: اطلب من مشرفك تصحيح مكانه.",
    ),
    "placementNotOffered": MessageLookupByLibrary.simpleMessage(
      "لا يمكن إضافة سجل من هذه الاستمارة في ذلك المكان. اختر مكانًا آخر.",
    ),
    "placementOneRecord": MessageLookupByLibrary.simpleMessage(
      "حدد سجلًا واحدًا لنقله.",
    ),
    "placementRowsChoice": MessageLookupByLibrary.simpleMessage(
      "اختر صفًا واحدًا على الأقل، واترك صفًا واحدًا على الأقل.",
    ),
    "placementRowsVisibility": m42,
    "placementSharedEntries": m43,
    "placementSharedEntriesRows": m44,
    "placementUnreadable": MessageLookupByLibrary.simpleMessage(
      "تعذرت قراءة هذا السجل أو نسخة استمارته أو مكانه على هذا الهاتف. زامن ثم حاول مرة أخرى.",
    ),
    "placesList": MessageLookupByLibrary.simpleMessage("الأماكن"),
    "planned": MessageLookupByLibrary.simpleMessage("لم يبدأ"),
    "pleaseEnterAValidEmailAddress": MessageLookupByLibrary.simpleMessage(
      "يرجى إدخال عنوان بريد إلكتروني صالح.",
    ),
    "pleaseEnterAtLeastFourNameParts": MessageLookupByLibrary.simpleMessage(
      "ادخل الإسم الرباعي على الأقل",
    ),
    "pleaseUseLettersOnly": MessageLookupByLibrary.simpleMessage(
      "مسموح إدخال حروف فقط",
    ),
    "population": MessageLookupByLibrary.simpleMessage("سكان"),
    "positiveIntegerFieldHint": MessageLookupByLibrary.simpleMessage(
      "أدخل عددًا صحيحًا موجبًا",
    ),
    "practice": MessageLookupByLibrary.simpleMessage("تدريب"),
    "practiceBar": MessageLookupByLibrary.simpleMessage(
      "وضع التدريب — لا يُحتسب عملاً فعلياً",
    ),
    "practiceDayEnded": MessageLookupByLibrary.simpleMessage(
      "ينتهي التدريب عند منتصف الليل. سجّل الدخول للعمل الفعلي، أو شغّل «تدريب» لتتدرّب من جديد.",
    ),
    "practiceHint": MessageLookupByLibrary.simpleMessage(
      "تدرّب دون التأثير على البيانات الفعلية: يُفحص ما ترسله ولا يُحتسب عملاً فعلياً",
    ),
    "preferences": MessageLookupByLibrary.simpleMessage("التفضيلات"),
    "progressFieldHint": MessageLookupByLibrary.simpleMessage("أدخل تقدمًا"),
    "reassigned": MessageLookupByLibrary.simpleMessage("إعادة تعيين فريق آخر"),
    "receiveTimeout": m45,
    "recordEntriesFromList": m46,
    "recordEntriesGo": m47,
    "recordId": MessageLookupByLibrary.simpleMessage("رقم السجل"),
    "recordMove": MessageLookupByLibrary.simpleMessage("نقل إلى مكان آخر"),
    "recordMoveAction": MessageLookupByLibrary.simpleMessage("نقل"),
    "recordMoveAll": MessageLookupByLibrary.simpleMessage(
      "ينتقل السجل كله، بكل صفوفه.",
    ),
    "recordMoveTitle": MessageLookupByLibrary.simpleMessage("نقل السجل"),
    "recordMoveTo": m48,
    "recordMoved": m49,
    "recordSplit": MessageLookupByLibrary.simpleMessage("نقل صفوف من السجل"),
    "records": MessageLookupByLibrary.simpleMessage("السجلات"),
    "recordsSelected": m50,
    "referenceAddAnyway": MessageLookupByLibrary.simpleMessage(
      "إضافة على أي حال",
    ),
    "referenceAlreadySelected": MessageLookupByLibrary.simpleMessage(
      "تم اختيار هذا المرجع مسبقًا",
    ),
    "referenceClearChoice": MessageLookupByLibrary.simpleMessage(
      "إزالة الاختيار",
    ),
    "referenceConfigurationUnavailable": MessageLookupByLibrary.simpleMessage(
      "إعدادات المرجع غير متاحة",
    ),
    "referenceEntries": MessageLookupByLibrary.simpleMessage("قوائم الأماكن"),
    "referenceExistsMessage": m51,
    "referenceExistsSelectedMessage": m52,
    "referenceExistsTitle": MessageLookupByLibrary.simpleMessage(
      "موجود في القائمة",
    ),
    "referenceFieldHint": MessageLookupByLibrary.simpleMessage("اختر مرجعًا"),
    "referenceNameUnavailable": MessageLookupByLibrary.simpleMessage(
      "الاسم غير متاح دون اتصال",
    ),
    "referenceRecordAgain": MessageLookupByLibrary.simpleMessage(
      "تسجيل مرة أخرى",
    ),
    "referenceRecordAgainMessage": m53,
    "referenceRecordAgainTitle": MessageLookupByLibrary.simpleMessage(
      "مسجّل مسبقًا",
    ),
    "referenceRecordedOn": m54,
    "referenceUidInvalid": MessageLookupByLibrary.simpleMessage(
      "المرجع المحدد غير صالح",
    ),
    "referenceUseExisting": MessageLookupByLibrary.simpleMessage(
      "استخدام الموجود",
    ),
    "refused": MessageLookupByLibrary.simpleMessage("مرفوض"),
    "refusedChangeNotSaved": MessageLookupByLibrary.simpleMessage(
      "استُلم هذا السجل من قبل، ولم يُحفظ تعديلك. اطلب من مشرفك تصحيحه.",
    ),
    "refusedHouseholdRepeated": MessageLookupByLibrary.simpleMessage(
      "لم يقبل السيرفر هذا السجل: العنصر نفسه من القائمة مكرر فيه. عدّل السجل واحذف التكرار، ثم اجعله نهائياً وأرسله من جديد.",
    ),
    "refusedInvalidHousehold": MessageLookupByLibrary.simpleMessage(
      "لم يقبل السيرفر هذا السجل: فيه عنصر من القائمة غير صالح. عدّل السجل واختره من القائمة من جديد، ثم اجعله نهائياً وأرسله من جديد.",
    ),
    "refusedOtherForm": MessageLookupByLibrary.simpleMessage(
      "لم يقبل السيرفر هذا السجل: لدى السيرفر سجل آخر بالرقم نفسه في استمارة أخرى. أبلغ مسؤول النظام.",
    ),
    "refusedScannedCode": MessageLookupByLibrary.simpleMessage(
      "لم يقبل السيرفر هذا السجل: فيه رمز ملصق غير مقبول. عدّل السجل وامسح الملصق الصحيح من جديد، ثم اجعله نهائياً وأرسله من جديد.",
    ),
    "refusedScannedCodeAtRow": m55,
    "refusedScannedCodeIn": m56,
    "refusedScannedCodeInRow": m57,
    "repeatEmpty": m58,
    "reported": MessageLookupByLibrary.simpleMessage("مرسل"),
    "reportedResources": MessageLookupByLibrary.simpleMessage("موارد المرسلة"),
    "requestCancelled": MessageLookupByLibrary.simpleMessage("تم إلغاء الطلب"),
    "rescheduled": MessageLookupByLibrary.simpleMessage("جدولة"),
    "reset": MessageLookupByLibrary.simpleMessage("إعادة الضبط"),
    "resources": MessageLookupByLibrary.simpleMessage("الموارد"),
    "restartToUpdate": MessageLookupByLibrary.simpleMessage("إعادة التشغيل"),
    "restoreItem": MessageLookupByLibrary.simpleMessage("استعادة العنصر"),
    "retry": MessageLookupByLibrary.simpleMessage("إعادة المحاولة"),
    "reviewFormData": MessageLookupByLibrary.simpleMessage("مراجعة الأخطاء"),
    "rowsAPage": m59,
    "save": MessageLookupByLibrary.simpleMessage("حفظ"),
    "saveAndAddAnother": MessageLookupByLibrary.simpleMessage("إضافة"),
    "saveAndCheck": MessageLookupByLibrary.simpleMessage("حفظ وتحقق"),
    "saveAndClose": MessageLookupByLibrary.simpleMessage("حفظ"),
    "saveAndEditNext": MessageLookupByLibrary.simpleMessage("حفظ ثم التالي"),
    "scanAdd": MessageLookupByLibrary.simpleMessage("إضافة"),
    "scanAdded": m60,
    "scanAlreadyInRow": m61,
    "scanBaleNumber": m62,
    "scanBaleNumberHelp": MessageLookupByLibrary.simpleMessage(
      "الأرقام بعد (00)، 18 رقمًا",
    ),
    "scanBatch": MessageLookupByLibrary.simpleMessage("التشغيلة"),
    "scanBatchHelp": MessageLookupByLibrary.simpleMessage("بعد (10)، اختياري"),
    "scanCameraNotAllowedBody": MessageLookupByLibrary.simpleMessage(
      "اسمح للتطبيق باستخدام الكاميرا من الإعدادات، أو اكتب الرمز.",
    ),
    "scanCameraNotAllowedTitle": MessageLookupByLibrary.simpleMessage(
      "لم يُسمح بالكاميرا",
    ),
    "scanCameraStarting": MessageLookupByLibrary.simpleMessage(
      "جارٍ تشغيل الكاميرا…",
    ),
    "scanCameraUnavailableBody": MessageLookupByLibrary.simpleMessage(
      "أغلق أي تطبيق يستخدمها ثم أعد المحاولة، أو اكتب الرمز.",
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
    "scanCountFromLabel": m63,
    "scanCountHelp": MessageLookupByLibrary.simpleMessage(
      "المطبوع بعد (37)، أو ما عددته",
    ),
    "scanCountMissingBody": MessageLookupByLibrary.simpleMessage(
      "اجعل الباركودين معًا داخل الإطار، أو اكتب العدد.",
    ),
    "scanCountMissingTitle": m64,
    "scanCountOnLabel": m65,
    "scanCountRequired": MessageLookupByLibrary.simpleMessage("اكتب العدد."),
    "scanDateImpossible": MessageLookupByLibrary.simpleMessage(
      "تاريخ غير ممكن. قارنه بالمطبوع.",
    ),
    "scanDateMeans": m66,
    "scanDateShort": MessageLookupByLibrary.simpleMessage(
      "التاريخ 6 أرقام كما هو مطبوع.",
    ),
    "scanDeleteRow": MessageLookupByLibrary.simpleMessage("حذف الصف"),
    "scanDetailBatch": m67,
    "scanDetailCount": m68,
    "scanDetailDate": m69,
    "scanDigitsOf": m70,
    "scanDigitsShort": m71,
    "scanDuplicateBody": m72,
    "scanDuplicateInRow": m73,
    "scanDuplicateTitle": MessageLookupByLibrary.simpleMessage("مكرر"),
    "scanEntryMethod": MessageLookupByLibrary.simpleMessage("الإدخال"),
    "scanFinish": MessageLookupByLibrary.simpleMessage("إنهاء"),
    "scanGtin": MessageLookupByLibrary.simpleMessage("رقم الصنف"),
    "scanGtinHelp": MessageLookupByLibrary.simpleMessage(
      "الأرقام بعد (01)، 14 رقمًا",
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
    "scanMissing": m74,
    "scanNotALabelBody": m75,
    "scanNotALabelTitle": m76,
    "scanNotLevelBody": m77,
    "scanNotLevelTitle": m78,
    "scanNotRead": MessageLookupByLibrary.simpleMessage("لم يُقرأ"),
    "scanNothingAdded": MessageLookupByLibrary.simpleMessage(
      "لم يُضف شيء بعد.",
    ),
    "scanNumberMissingBody": MessageLookupByLibrary.simpleMessage(
      "اجعل الباركودين معًا داخل الإطار، أو اكتب الرمز.",
    ),
    "scanNumberMissingTitle": m79,
    "scanNumberSound": MessageLookupByLibrary.simpleMessage("الرقم سليم"),
    "scanNumberWrong": MessageLookupByLibrary.simpleMessage(
      "في الرقم خطأ. قارنه بالمطبوع رقمًا رقمًا.",
    ),
    "scanOfExpected": m80,
    "scanOnLabel": MessageLookupByLibrary.simpleMessage("على الملصق"),
    "scanOtherProductBody": MessageLookupByLibrary.simpleMessage(
      "ليس من أصناف هذه الاستمارة. ضعه جانبًا.",
    ),
    "scanOtherProductTitle": MessageLookupByLibrary.simpleMessage("صنف آخر"),
    "scanOverBy": m81,
    "scanPair": m82,
    "scanProductionDate": MessageLookupByLibrary.simpleMessage("تاريخ الإنتاج"),
    "scanProductionDateHelp": MessageLookupByLibrary.simpleMessage(
      "بعد (11)، 6 أرقام، اختياري",
    ),
    "scanReaderFailedBody": MessageLookupByLibrary.simpleMessage(
      "المسح وكتابة الرمز غير متاحين على هذا الهاتف. أبلغ مشرفك.",
    ),
    "scanReaderFailedTitle": MessageLookupByLibrary.simpleMessage(
      "تعذّر تشغيل القارئ",
    ),
    "scanRequired": MessageLookupByLibrary.simpleMessage("هذا مطلوب."),
    "scanResting": MessageLookupByLibrary.simpleMessage(
      "المسح متوقف لتوفير البطارية.",
    ),
    "scanResume": MessageLookupByLibrary.simpleMessage("متابعة المسح"),
    "scanRowDeleted": m83,
    "scanRows": MessageLookupByLibrary.simpleMessage("مسح الباركود"),
    "scanScanned": MessageLookupByLibrary.simpleMessage("ممسوح"),
    "scanSerial": MessageLookupByLibrary.simpleMessage("الرقم التسلسلي"),
    "scanSerialHelp": MessageLookupByLibrary.simpleMessage("بعد (21)"),
    "scanSettingsRefused": MessageLookupByLibrary.simpleMessage(
      "لا يعمل المسح في هذا الحقل: إعداداته في الاستمارة غير صحيحة. أبلغ مشرفك.",
    ),
    "scanShortBy": m84,
    "scanSpokenTail": m85,
    "scanStoredCodeRefused": MessageLookupByLibrary.simpleMessage(
      "رمز هذا الملصق غير مقبول. امسح الملصق من جديد، أو اكتب الرمز.",
    ),
    "scanStoredCodeRefusedInRow": MessageLookupByLibrary.simpleMessage(
      "رمز هذا الملصق غير مقبول. امسح الملصق من جديد، أو اكتب الرمز، أو احذف الصف.",
    ),
    "scanTapToScan": MessageLookupByLibrary.simpleMessage("اضغط لمسح الملصق"),
    "scanTotal": MessageLookupByLibrary.simpleMessage("المجموع"),
    "scanTradeItem": MessageLookupByLibrary.simpleMessage("قطعة"),
    "scanTypeCode": MessageLookupByLibrary.simpleMessage("كتابة الرمز"),
    "scanTypeCount": MessageLookupByLibrary.simpleMessage("كتابة العدد"),
    "scanTyped": MessageLookupByLibrary.simpleMessage("مكتوب"),
    "scanUnreadableBody": MessageLookupByLibrary.simpleMessage(
      "جرّب مرة أخرى، أو اكتب الرمز.",
    ),
    "scanUnreadableTitle": MessageLookupByLibrary.simpleMessage(
      "تعذّرت قراءة الملصق",
    ),
    "scanUseCode": MessageLookupByLibrary.simpleMessage("استخدام الرمز"),
    "scanYourCode": MessageLookupByLibrary.simpleMessage("مسح كود"),
    "scope": MessageLookupByLibrary.simpleMessage("المسؤلية"),
    "search": MessageLookupByLibrary.simpleMessage("بحث..."),
    "searchOrgUnitsHelpText": MessageLookupByLibrary.simpleMessage(
      "البحث عن مكان...",
    ),
    "selectAColorExtractionImage": MessageLookupByLibrary.simpleMessage(
      "حدد صورة لإستخلاص الألوان",
    ),
    "selectASeedColor": MessageLookupByLibrary.simpleMessage("حدد لون الأساس"),
    "selectColorTheme": MessageLookupByLibrary.simpleMessage("ثيم الألوان"),
    "selectForm": MessageLookupByLibrary.simpleMessage("اختر استمارة"),
    "selectImageForColorExtraction": MessageLookupByLibrary.simpleMessage(
      "حدد صورة لاستخلاص ثيم منها",
    ),
    "selectMonth": MessageLookupByLibrary.simpleMessage("اختر الشهر"),
    "selectMultiFieldHint": MessageLookupByLibrary.simpleMessage(
      "اختر خيارات متعددة",
    ),
    "selectOneFieldHint": MessageLookupByLibrary.simpleMessage(
      "اختر خيارًا واحدًا",
    ),
    "selectWeek": MessageLookupByLibrary.simpleMessage("اختر الإسبوع"),
    "selectYear": MessageLookupByLibrary.simpleMessage("اختر السنة"),
    "selected": MessageLookupByLibrary.simpleMessage("عناصر محددة"),
    "send": MessageLookupByLibrary.simpleMessage("إرسال"),
    "sendTimeout": m86,
    "sent": MessageLookupByLibrary.simpleMessage("مرسلة"),
    "serverError": m87,
    "serverRetainedSubmissionsCannotBeDeleted":
        MessageLookupByLibrary.simpleMessage(
          "السجلات التي أُرسلت إلى السيرفر أو يجري إرسالها تبقى على هذا الهاتف. لم يُحذف أي سجل.",
        ),
    "serverUrl": MessageLookupByLibrary.simpleMessage("رابط السيرفر"),
    "sessionExpired": m88,
    "settings": MessageLookupByLibrary.simpleMessage("إعدادات"),
    "share": MessageLookupByLibrary.simpleMessage("مشاركة"),
    "shareAs": MessageLookupByLibrary.simpleMessage("مشاركة كـ"),
    "shareCsv": MessageLookupByLibrary.simpleMessage("ملف CSV"),
    "shareCsvDetail": MessageLookupByLibrary.simpleMessage(
      "نص بسيط تقرؤه برامج أخرى",
    ),
    "shareExcel": MessageLookupByLibrary.simpleMessage("ملف Excel"),
    "shareExcelDetail": MessageLookupByLibrary.simpleMessage(
      "جدول يفتح في Excel وGoogle Sheets",
    ),
    "shareFailed": MessageLookupByLibrary.simpleMessage(
      "تعذرت المشاركة. حاول مرة أخرى.",
    ),
    "shareForm": MessageLookupByLibrary.simpleMessage("الاستمارة"),
    "shareUnavailable": MessageLookupByLibrary.simpleMessage(
      "لا تتاح المشاركة على هذا الجهاز. شارك من الهاتف.",
    ),
    "sharedAt": MessageLookupByLibrary.simpleMessage("وقت المشاركة"),
    "sheetDone": MessageLookupByLibrary.simpleMessage("تم"),
    "showLess": MessageLookupByLibrary.simpleMessage("عرض أقل"),
    "showMore": MessageLookupByLibrary.simpleMessage("عرض المزيد"),
    "showPassword": MessageLookupByLibrary.simpleMessage("أظهر كلمة السر"),
    "signingOutWarning": MessageLookupByLibrary.simpleMessage(
      "يبقى عملك على هذا الهاتف، بما فيه ما لم يُرسل بعد، وتجده عند تسجيل الدخول مرة أخرى. هل تريد تسجيل الخروج؟",
    ),
    "splitAction": MessageLookupByLibrary.simpleMessage("نقل"),
    "splitCannotUndo": MessageLookupByLibrary.simpleMessage(
      "لا يمكن التراجع عن نقل الصفوف.",
    ),
    "splitChooseAllIsWhole": MessageLookupByLibrary.simpleMessage(
      "إن اخترتها كلها انتقل السجل كله.",
    ),
    "splitChooseRows": MessageLookupByLibrary.simpleMessage(
      "اختر الصفوف التي تنتقل إلى سجل جديد في مكان آخر. يبقى الباقي في هذا السجل.",
    ),
    "splitChosen": m89,
    "splitDone": m90,
    "splitDraftsNext": MessageLookupByLibrary.simpleMessage(
      "يصبح السجلان مسودتين: افتح كلًّا منهما واجعله نهائيًا ليُرسل.",
    ),
    "splitInnerRows": m91,
    "splitLeftEmpty": m92,
    "splitOpenNew": MessageLookupByLibrary.simpleMessage("افتحه"),
    "splitRest": m93,
    "splitRestOthers": m94,
    "splitRow": m95,
    "splitRowFromList": MessageLookupByLibrary.simpleMessage(
      "من قائمة المكان: يبقى في هذا السجل",
    ),
    "splitTo": m96,
    "startingSync": MessageLookupByLibrary.simpleMessage("بدء التحديث"),
    "status": MessageLookupByLibrary.simpleMessage("الحالة"),
    "submissionDeleteNotAllowed": MessageLookupByLibrary.simpleMessage(
      "لا يمكنك حذف هذا السجل من السيرفر. أبلغ مشرفك.",
    ),
    "submissionError": m97,
    "submissionFormMissing": MessageLookupByLibrary.simpleMessage(
      "لا يحمل هذا السجل استمارته أو نسخة استمارته. افتح السجل واحفظه مرة أخرى.",
    ),
    "submissionFormNotAllowed": MessageLookupByLibrary.simpleMessage(
      "لا تملك صلاحية إرسال هذه الاستمارة في هذا المكان. زامن الإعدادات، وإن تكرر فأبلغ مشرفك.",
    ),
    "submissionFormVersionConflict": MessageLookupByLibrary.simpleMessage(
      "أُنشئ هذا السجل بنسخة أخرى من الاستمارة، ولا يمكن تحديثه. أبلغ مسؤول النظام.",
    ),
    "submissionFormVersionNotOnServer": MessageLookupByLibrary.simpleMessage(
      "لم يقبل السيرفر هذا السجل: نسخة الاستمارة التي أُدخل بها غير موجودة على السيرفر، فلن يفيد إرساله من جديد. أخبر مسؤول النظام.",
    ),
    "submissionHouseholdDataFault": MessageLookupByLibrary.simpleMessage(
      "لم يقبل السيرفر هذا السجل بسبب خلل في بيانات القائمة المرسلة معه. أرسله من جديد، وإن تكرر فأبلغ مسؤول النظام.",
    ),
    "submissionHouseholdNotInVillage": MessageLookupByLibrary.simpleMessage(
      "لم يقبل السيرفر هذا السجل: فيه عنصر ليس من قائمة هذا المكان. زامن الإعدادات، ثم عدّل السجل واختره من القائمة، ثم اجعله نهائياً وأرسله من جديد.",
    ),
    "submissionHouseholdUnknown": MessageLookupByLibrary.simpleMessage(
      "لم يقبل السيرفر هذا السجل: فيه عنصر قائمة لا يعرفه السيرفر. عدّل السجل واختره من القائمة أو أضفه من جديد، ثم اجعله نهائياً وأرسله.",
    ),
    "submissionMadeByOtherUser": MessageLookupByLibrary.simpleMessage(
      "لا يمكنك تعديل هذا السجل: أدخله مستخدم آخر. أبلغ مشرفك.",
    ),
    "submissionNotFound": MessageLookupByLibrary.simpleMessage(
      "لم يعد هذا السجل موجودًا على السيرفر. أبلغ مسؤول النظام.",
    ),
    "submissionOutOfScope": MessageLookupByLibrary.simpleMessage(
      "لا يمكنك تعديل هذا السجل: لم يعد ضمن مكان واستمارة مسموح لك بهما. أبلغ مشرفك.",
    ),
    "submissionRejected": MessageLookupByLibrary.simpleMessage(
      "رفض السيرفر هذا السجل. راجع بياناته ثم أرسله مرة أخرى.",
    ),
    "submissionServerError": MessageLookupByLibrary.simpleMessage(
      "خطأ في السيرفر: لم يُحفظ هذا السجل. أرسله من جديد لاحقاً؛ وإن تكرر الفشل فأخبر مسؤول النظام.",
    ),
    "submissionTeamAccessDenied": MessageLookupByLibrary.simpleMessage(
      "لم تعد لك صلاحية على فريق هذا السجل. زامن الإعدادات، وإن تكرر فأبلغ مشرفك.",
    ),
    "submissionTeamMissing": MessageLookupByLibrary.simpleMessage(
      "لا يحمل هذا السجل فريقه. افتح السجل واحفظه مرة أخرى.",
    ),
    "submissionTeamUnavailable": MessageLookupByLibrary.simpleMessage(
      "لم يعد فريق هذا السجل متاحًا. زامن الإعدادات، وإن تكرر فأبلغ مشرفك.",
    ),
    "successCount": MessageLookupByLibrary.simpleMessage("عدد النجاحات"),
    "summary": MessageLookupByLibrary.simpleMessage("ملخص"),
    "summaryAction": MessageLookupByLibrary.simpleMessage("الملخص"),
    "summaryAddFilter": MessageLookupByLibrary.simpleMessage("إضافة تصفية"),
    "summaryAddLevel": MessageLookupByLibrary.simpleMessage("إضافة مستوى"),
    "summaryAllBut": m98,
    "summaryCannotAddHere": MessageLookupByLibrary.simpleMessage(
      "لا يمكنك إضافة سجل جديد من هذه الاستمارة في هذا المكان",
    ),
    "summaryClauseSeparator": MessageLookupByLibrary.simpleMessage("؛ "),
    "summaryCouldNotLoad": MessageLookupByLibrary.simpleMessage(
      "تعذر عرض الملخص",
    ),
    "summaryFilter": MessageLookupByLibrary.simpleMessage("التصفية"),
    "summaryFold": m99,
    "summaryKeysPath": m100,
    "summaryLevelOne": MessageLookupByLibrary.simpleMessage("المستوى 1"),
    "summaryNoMarkedFields": MessageLookupByLibrary.simpleMessage(
      "لا يوجد حقل في هذه الاستمارة محدد للملخص. إذا حُدّث التطبيق للتو، زامن الإعدادات لتظهر أعمدة الاستمارة.",
    ),
    "summaryNoRecordMatches": MessageLookupByLibrary.simpleMessage(
      "لا سجل يطابق التصفية أو البحث.",
    ),
    "summaryNoRecords": MessageLookupByLibrary.simpleMessage("لا توجد سجلات"),
    "summaryNotAddedUp": MessageLookupByLibrary.simpleMessage("لا يُجمع"),
    "summaryNotAddedUpAcross": m101,
    "summaryOfRecords": MessageLookupByLibrary.simpleMessage("ملخص السجلات"),
    "summaryOlderVersions": m102,
    "summaryOneStateStays": MessageLookupByLibrary.simpleMessage(
      "تبقى حالة واحدة على الأقل.",
    ),
    "summaryResizeColumn": MessageLookupByLibrary.simpleMessage(
      "اسحب لتغيير عرض العمود؛ انقر مرتين لملاءمته",
    ),
    "summaryRowNoMatch": MessageLookupByLibrary.simpleMessage(
      "لا سجل هنا يطابق التصفية أو البحث. لسجل جديد اضغط +.",
    ),
    "summarySearchTotals": MessageLookupByLibrary.simpleMessage(
      "بحث: الإجمالي يجمع الصفوف المطابقة فقط",
    ),
    "summarySettingIncomplete": m103,
    "summarySubtotalLine": m104,
    "summaryThenBy": MessageLookupByLibrary.simpleMessage("ثم حسب"),
    "summaryThenByKey": m105,
    "summaryThisPhoneOnly": MessageLookupByLibrary.simpleMessage(
      "سجلات هذا الهاتف فقط",
    ),
    "summaryThisPhoneOnlyDetail": MessageLookupByLibrary.simpleMessage(
      "يجمع الملخص السجلات المحفوظة على هذا الهاتف فقط. سجلات الهواتف الأخرى لا تظهر هنا، حتى بعد إرسالها.",
    ),
    "summaryTotal": m106,
    "summaryUnfold": m107,
    "summaryUnreadable": m108,
    "summaryView": MessageLookupByLibrary.simpleMessage("العرض"),
    "summaryViewAndFilter": MessageLookupByLibrary.simpleMessage(
      "العرض والتصفية",
    ),
    "summaryViewChip": m109,
    "switchActivity": MessageLookupByLibrary.simpleMessage("تغيير النشاط"),
    "syncAlreadyRunning": MessageLookupByLibrary.simpleMessage(
      "المزامنة جارية",
    ),
    "syncCompleted": MessageLookupByLibrary.simpleMessage("اكتملت المزامنة"),
    "syncDetails": MessageLookupByLibrary.simpleMessage("التفاصيل"),
    "syncError": m110,
    "syncErrors": MessageLookupByLibrary.simpleMessage("أخطاء المزامنة"),
    "syncFailed": MessageLookupByLibrary.simpleMessage("فشل مزامنة"),
    "syncFormData": MessageLookupByLibrary.simpleMessage(
      "مزامنة بيانات الاستمارة",
    ),
    "syncInBackground": MessageLookupByLibrary.simpleMessage(
      "متابعة في الخلفية",
    ),
    "syncNotCompleted": MessageLookupByLibrary.simpleMessage(
      "لم تكتمل المزامنة",
    ),
    "syncNotCompletedNext": MessageLookupByLibrary.simpleMessage(
      "ما على الهاتف باقٍ، ويمكنك العمل به. اضغط «زامن الآن» للمحاولة مرة أخرى؛ وإن تكرر فأبلغ مسؤول النظام.",
    ),
    "syncNotCompletedWhat": m111,
    "syncNow": MessageLookupByLibrary.simpleMessage("زامن الآن"),
    "syncProgressCount": m112,
    "syncProgressDashboard": MessageLookupByLibrary.simpleMessage(
      "مزامنة إعدادات المستخدم",
    ),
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
    "syncSubmissions": m113,
    "syncSummaryLoadError": MessageLookupByLibrary.simpleMessage(
      "خطأ في تحميل ملخص المزامنة",
    ),
    "syncSummaryTitle": MessageLookupByLibrary.simpleMessage("ملخص المزامنة"),
    "syncTitle": MessageLookupByLibrary.simpleMessage("المزامنة"),
    "synced": MessageLookupByLibrary.simpleMessage("مزامنة"),
    "syncedJustNow": MessageLookupByLibrary.simpleMessage("الآن"),
    "syncingConfiguration": MessageLookupByLibrary.simpleMessage(
      "إعدادات المزامنة",
    ),
    "syncingData": MessageLookupByLibrary.simpleMessage("مزامنة بيانات"),
    "syncingEvents": MessageLookupByLibrary.simpleMessage("مزامنة الإستمارات"),
    "systemFilesAccessError": m114,
    "tableAppearance": MessageLookupByLibrary.simpleMessage("المظهر"),
    "tableControl": MessageLookupByLibrary.simpleMessage("إعدادات جدول"),
    "team": MessageLookupByLibrary.simpleMessage("الفريق"),
    "teamFieldHint": MessageLookupByLibrary.simpleMessage("اختر فريقًا"),
    "teams": MessageLookupByLibrary.simpleMessage("الفرق"),
    "textHint": MessageLookupByLibrary.simpleMessage("أدخل نصًا"),
    "thisFieldIsRequired": MessageLookupByLibrary.simpleMessage(
      "هذا الحقل مطلوب.",
    ),
    "thisMonth": MessageLookupByLibrary.simpleMessage("هذا الشهر"),
    "thisWeek": MessageLookupByLibrary.simpleMessage("هذا الأسبوع"),
    "thisYear": MessageLookupByLibrary.simpleMessage("هذه السنة"),
    "timeFieldHint": MessageLookupByLibrary.simpleMessage("اختر وقتًا"),
    "to_post": MessageLookupByLibrary.simpleMessage("نهائية"),
    "to_update": MessageLookupByLibrary.simpleMessage("مسودة"),
    "today": MessageLookupByLibrary.simpleMessage("اليوم"),
    "toggleBetweenListAndCardView": MessageLookupByLibrary.simpleMessage(
      "تغيير بين قائمة/جدول",
    ),
    "toggleBrightness": MessageLookupByLibrary.simpleMessage("تبديل الإضاءة"),
    "toggleListTableView": MessageLookupByLibrary.simpleMessage(
      "تحويل بين قائمة/جدول",
    ),
    "trueOnlyFieldHint": MessageLookupByLibrary.simpleMessage("قيمة صحيحة فقط"),
    "unauthorizedAccessToEndPoint": m115,
    "undo": MessageLookupByLibrary.simpleMessage("تراجع"),
    "unexpected": m116,
    "unitIntervalFieldHint": MessageLookupByLibrary.simpleMessage(
      "أدخل قيمة بين 0 و1",
    ),
    "unknownValueType": MessageLookupByLibrary.simpleMessage(
      "نوع غير معروف للقيمة",
    ),
    "unsavedChangesWarning": MessageLookupByLibrary.simpleMessage(
      "تغييرات غير محفوظة",
    ),
    "unsupportedField": MessageLookupByLibrary.simpleMessage("حقل غير مدعوم"),
    "unsupportedFieldDetail": MessageLookupByLibrary.simpleMessage(
      "لا يستطيع هذا الإصدار من التطبيق عرض هذا الحقل، وقيمته محفوظة. حدّث التطبيق لعرضه.",
    ),
    "unsupportedValueType": MessageLookupByLibrary.simpleMessage(
      "نوع غير مدعوم للقيمة",
    ),
    "updateNow": MessageLookupByLibrary.simpleMessage("تحديث"),
    "updatePlayNoAnswer": MessageLookupByLibrary.simpleMessage(
      "لم يردّ Google Play. تأكد من الاتصال، ثم اضغط «تحديث» مرة أخرى.",
    ),
    "updateReadyToInstall": MessageLookupByLibrary.simpleMessage(
      "إصدار جديد من التطبيق جاهز للتثبيت",
    ),
    "updateRequired": MessageLookupByLibrary.simpleMessage(
      "يجب تحديث التطبيق قبل متابعة العمل. اضغط «تحديث» لتثبيت الإصدار الجديد من Google Play. السجلات المحفوظة على الهاتف تبقى كما هي.",
    ),
    "uploading": MessageLookupByLibrary.simpleMessage("جارٍ الإرسال"),
    "urlFieldHint": MessageLookupByLibrary.simpleMessage("أدخل رابط URL"),
    "user": MessageLookupByLibrary.simpleMessage("مستخدم"),
    "userSettings": MessageLookupByLibrary.simpleMessage("الحساب"),
    "username": MessageLookupByLibrary.simpleMessage("اسم المستخدم"),
    "usernameFieldHint": MessageLookupByLibrary.simpleMessage(
      "أدخل اسم مستخدم",
    ),
    "validationError": MessageLookupByLibrary.simpleMessage(
      "يرجى تصحيح الأخطاء في الاستمارة قبل المتابعة.",
    ),
    "validationErrorMessage": MessageLookupByLibrary.simpleMessage("خطأ تحقق"),
    "valueMustBeGreaterThanOrEqualToError": m117,
    "valueMustBeLessThanOrEqualToError": m118,
    "version": MessageLookupByLibrary.simpleMessage("الإصدار"),
    "view": MessageLookupByLibrary.simpleMessage("استعراض"),
    "viewAvailableForms": MessageLookupByLibrary.simpleMessage(
      "افتح لاستعرض الاستمارات المتاحة",
    ),
    "viewDetails": MessageLookupByLibrary.simpleMessage("تفاصيل"),
    "viewErrors": MessageLookupByLibrary.simpleMessage("عرض الأخطاء"),
    "viewList": MessageLookupByLibrary.simpleMessage("عرض القائمة"),
    "warning": MessageLookupByLibrary.simpleMessage("تنبيه"),
    "week": m119,
    "year": m120,
    "years": MessageLookupByLibrary.simpleMessage("سنوات"),
    "yearsMonths": MessageLookupByLibrary.simpleMessage("أشهر/سنوات"),
    "yes": MessageLookupByLibrary.simpleMessage("نعم"),
    "yesOrNoFieldHint": MessageLookupByLibrary.simpleMessage("اختر نعم أو لا"),
  };
}
