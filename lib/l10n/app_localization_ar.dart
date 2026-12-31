// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localization.dart';

// ignore_for_file: type=lint

/// The translations for Arabic (`ar`).
class AppLocalizationsAr extends AppLocalizations {
  AppLocalizationsAr([String locale = 'ar']) : super(locale);

  @override
  String get networkTimeout => 'انتهت مهلة الطلب. يرجى المحاولة مرة أخرى.';

  @override
  String get networkConnectionFailed =>
      'فشل في الاتصال بالشبكة. يرجى التحقق من الاتصال والمحاولة مرة أخرى.';

  @override
  String get authInvalidCredentials => 'كلمة المرور أو اسم المستخدم غير صحيح';

  @override
  String get authSessionExpired =>
      'انتهت صلاحية الجلسة. يرجى تسجيل الدخول للمتابعة.';

  @override
  String get noAuthenticatedUser =>
      'بيانات الاعتماد المقدمة لا تطابق مستخدمًا سبق وأن سجل. لا يمكن تسجيل الدخول في وضع عدم الاتصال بالإنترنت.';

  @override
  String get noAuthenticatedUserOffline =>
      'لم يتم توثيق المستخدم مسبقاً. لا يمكن تسجيل الدخول في وضع عدم الاتصال.';

  @override
  String get differentOfflineUser =>
      'جلسة عدم الاتصال الحالية موثقة لمستخدم مختلف.';

  @override
  String get accountDisabled =>
      'تم تعطيل هذا الحساب. يرجى الاتصال بمسؤول النظام للمساعدة.';

  @override
  String get databaseConnectionFailed =>
      'فشل في الاتصال بقاعدة البيانات. يرجى المحاولة مرة أخرى أو الاتصال بمسؤول النظام.';

  @override
  String get databaseQueryFailed =>
      'حدث خطأ أثناء معالجة طلب قاعدة البيانات. يرجى المحاولة مرة أخرى.';

  @override
  String databaseInternalError(Object error) {
    return 'واجهت قاعدة البيانات خطأ: $error.';
  }

  @override
  String syncError(Object error) {
    return 'حدث خطأ أثناء مزامنة البيانات: $error. يرجى المحاولة مرة أخرى.';
  }

  @override
  String unexpected(Object error) {
    return 'حدث خطأ غير متوقع: $error. يرجى المحاولة مرة أخرى.';
  }

  @override
  String get validationError => 'يرجى تصحيح الأخطاء في الاستمارة قبل المتابعة.';

  @override
  String get submissionRejected =>
      'رفض السيرفر هذا السجل. راجع بياناته ثم أرسله مرة أخرى.';

  @override
  String get submissionFormMissing =>
      'لا يحمل هذا السجل استمارته أو نسخة استمارته. افتح السجل واحفظه مرة أخرى.';

  @override
  String get submissionTeamMissing =>
      'لا يحمل هذا السجل فريقه. افتح السجل واحفظه مرة أخرى.';

  @override
  String get submissionTeamUnavailable =>
      'لم يعد فريق هذا السجل متاحًا. زامن الإعدادات، وإن تكرر فأبلغ مشرفك.';

  @override
  String get submissionTeamAccessDenied =>
      'لم تعد لك صلاحية على فريق هذا السجل. زامن الإعدادات، وإن تكرر فأبلغ مشرفك.';

  @override
  String get submissionFormVersionConflict =>
      'أُنشئ هذا السجل بنسخة أخرى من الاستمارة، ولا يمكن تحديثه. أبلغ مسؤول النظام.';

  @override
  String get submissionNotFound =>
      'لم يعد هذا السجل موجودًا على السيرفر. أبلغ مسؤول النظام.';

  @override
  String get submissionFormVersionNotOnServer =>
      'لم يقبل السيرفر هذا السجل: نسخة الاستمارة التي أُدخل بها غير موجودة على السيرفر، فلن يفيد إرساله من جديد. أخبر مسؤول النظام.';

  @override
  String get submissionServerError =>
      'خطأ في السيرفر: لم يُحفظ هذا السجل. أرسله من جديد لاحقاً؛ وإن تكرر الفشل فأخبر مسؤول النظام.';

  @override
  String get submissionHouseholdNotInVillage =>
      'لم يقبل السيرفر هذا السجل: فيه عنصر ليس من قائمة هذا المكان. زامن الإعدادات، ثم عدّل السجل واختره من القائمة، ثم اجعله نهائياً وأرسله من جديد.';

  @override
  String get submissionHouseholdUnknown =>
      'لم يقبل السيرفر هذا السجل: فيه عنصر قائمة لا يعرفه السيرفر. عدّل السجل واختره من القائمة أو أضفه من جديد، ثم اجعله نهائياً وأرسله.';

  @override
  String get submissionHouseholdDataFault =>
      'لم يقبل السيرفر هذا السجل بسبب خلل في بيانات القائمة المرسلة معه. أرسله من جديد، وإن تكرر فأبلغ مسؤول النظام.';

  @override
  String get submissionFormNotAllowed =>
      'لا تملك صلاحية إرسال هذه الاستمارة في هذا المكان. زامن الإعدادات، وإن تكرر فأبلغ مشرفك.';

  @override
  String get submissionOutOfScope =>
      'لا يمكنك تعديل هذا السجل: لم يعد ضمن مكان واستمارة مسموح لك بهما. أبلغ مشرفك.';

  @override
  String get submissionDeleteNotAllowed =>
      'لا يمكنك حذف هذا السجل من السيرفر. أبلغ مشرفك.';

  @override
  String get submissionMadeByOtherUser =>
      'لا يمكنك تعديل هذا السجل: أدخله مستخدم آخر. أبلغ مشرفك.';

  @override
  String apiError(Object error) {
    return 'حدث خطأ أثناء التواصل API النظام: $error.';
  }

  @override
  String get appName => 'Datarun';

  @override
  String get showPassword => 'أظهر كلمة السر';

  @override
  String get hidePassword => 'اخفاء كلمة السر';

  @override
  String get syncingConfiguration => 'إعدادات المزامنة';

  @override
  String get login => 'تسجيل الدخول';

  @override
  String get configurationReady => 'اكتملت تهيئة التطبيق';

  @override
  String get syncingData => 'مزامنة بيانات';

  @override
  String get syncingEvents => 'مزامنة الإستمارات';

  @override
  String get password => 'كلمة المرور';

  @override
  String get user => 'مستخدم';

  @override
  String get username => 'اسم المستخدم';

  @override
  String get viewList => 'عرض القائمة';

  @override
  String get addNew => 'جديد';

  @override
  String form(num count) {
    final intl.NumberFormat countNumberFormat = intl.NumberFormat.compact(
      locale: localeName,
    );
    final String countString = countNumberFormat.format(count);

    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'تتوفر $countString استمارات',
      two: 'تتوفر استمارتان',
      one: 'تتوفر استمارة واحدة',
      zero: 'لا تتوفر استمارات لهذا العنصر',
    );
    return '$_temp0';
  }

  @override
  String get viewAvailableForms => 'افتح لاستعرض الاستمارات المتاحة';

  @override
  String get dashboard => 'الرئيسية';

  @override
  String get enterYourUsername => 'من فضلك أدخل اسم المستخدم';

  @override
  String get syncFormData => 'مزامنة بيانات الاستمارة';

  @override
  String get confirmSyncFormData =>
      'هل أنت متأكد أنك تريد مزامنة البيانات المحددة؟';

  @override
  String get error => 'خطأ';

  @override
  String get cancel => 'إلغاء';

  @override
  String get confirm => 'تأكيد';

  @override
  String get ok => 'موافق';

  @override
  String get finalData => 'بيانات نهائية';

  @override
  String get discard => 'تجاهل';

  @override
  String get open => 'فتح';

  @override
  String get openNewForm => 'استمارة جديدة';

  @override
  String get errorOpeningNewForm => 'حدث خطأ أثناء فتح الإستمارة';

  @override
  String get markAsFinalData =>
      'حقول مكتملة، هل تبريد تعيين هذه البيانات كنهائية وجاهزة للإرسال؟';

  @override
  String get notNow => 'ليس الآن';

  @override
  String get send => 'إرسال';

  @override
  String get nmcpYemen => 'البرنامج الوطني لمكافحة الملاريا';

  @override
  String get objectAccessDenied => 'الوصول مرفوض لهذا الكائن';

  @override
  String get objectAccessClosed => 'الوصول مغلق لهذا الكائن';

  @override
  String get noFormsAvailable => 'لا تتوفر استمارات لهذا النشاط';

  @override
  String get months => 'أشهر';

  @override
  String get years => 'سنوات';

  @override
  String get and => 'و';

  @override
  String year(num count) {
    final intl.NumberFormat countNumberFormat = intl.NumberFormat.compact(
      locale: localeName,
    );
    final String countString = countNumberFormat.format(count);

    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$countString سنة',
      many: '$countString سنة',
      few: '$countString سنوات',
      two: 'سنتان',
      one: 'سنة',
      zero: '',
    );
    return '$_temp0';
  }

  @override
  String month(num count) {
    final intl.NumberFormat countNumberFormat = intl.NumberFormat.compact(
      locale: localeName,
    );
    final String countString = countNumberFormat.format(count);

    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$countString شهر',
      many: '$countString شهرًا',
      few: '$countString أشهر',
      two: 'شهران',
      one: 'شهر',
      zero: ' ',
    );
    return '$_temp0';
  }

  @override
  String get version => 'الإصدار';

  @override
  String get level => 'المستوى';

  @override
  String get orgUnitHelpText => 'اختر اسم المكان';

  @override
  String get orgUnitInputLabel => 'اختر اسم المكان';

  @override
  String get orgUnitDialogTitle => 'ابحث عن المكان';

  @override
  String get searchOrgUnitsHelpText => 'البحث عن مكان...';

  @override
  String get notifications => 'تنبيهات';

  @override
  String get fullName => 'الاسم الكامل';

  @override
  String get firstName => 'الاسم الأول';

  @override
  String get middleName => 'الاسم الأوسط';

  @override
  String get lastName => 'اللقب';

  @override
  String get home => 'الرئيسة';

  @override
  String get itemRemoved => 'تم الحذف';

  @override
  String get conformDeleteMsg => 'هل أنت متأكد أنك تريد إزالة هذا القسم؟';

  @override
  String get undo => 'تراجع';

  @override
  String get selected => 'عناصر محددة';

  @override
  String get thisFieldIsRequired => 'هذا الحقل مطلوب.';

  @override
  String get pleaseEnterAValidEmailAddress =>
      'يرجى إدخال عنوان بريد إلكتروني صالح.';

  @override
  String get enterAValidNumber => 'يرجى إدخال رقم صالح.';

  @override
  String valueMustBeGreaterThanOrEqualToError(Object error) {
    return 'يجب أن تكون القيمة أكبر من أو تساوي $error.';
  }

  @override
  String valueMustBeLessThanOrEqualToError(Object error) {
    return 'يجب أن تكون القيمة أقل من أو تساوي $error.';
  }

  @override
  String maximumAllowedLengthIsError(Object error) {
    return 'الحد الأقصى للطول المسموح به هو $error.';
  }

  @override
  String get logout => 'تسجيل الخروج';

  @override
  String get settings => 'إعدادات';

  @override
  String get fetchUpdates => 'مزامنة إعدادات';

  @override
  String get appearance => 'المظهر';

  @override
  String get userSettings => 'الحساب';

  @override
  String get toggleBrightness => 'تبديل الإضاءة';

  @override
  String get selectColorTheme => 'ثيم الألوان';

  @override
  String get selectImageForColorExtraction => 'حدد صورة لاستخلاص ثيم منها';

  @override
  String get selectASeedColor => 'حدد لون الأساس';

  @override
  String get selectAColorExtractionImage => 'حدد صورة لإستخلاص الألوان';

  @override
  String get organization => 'الوحدة التنظيمية';

  @override
  String get currentUsername => 'المستخدم الحالي';

  @override
  String get changePassword => 'تغيير كلمة السر';

  @override
  String get language => 'اللغة';

  @override
  String get logoutNote => 'تسجيل خروج المستخدم الحالي';

  @override
  String get formContainsSomeErrors => ' يوجد أخطاء في بعض الحقول';

  @override
  String get dismiss => 'حسنًا';

  @override
  String get fieldsWithErrorInfo =>
      'قم بالرجوع ومراجعة الإخطاء أو (ليس الآن) للحفظ والمراجعة في وقت لاحق! لن يتسنى لك تعيين الاستمارة كنهائية وإرسالها إلا بعد تصحيح الأخطاء: ';

  @override
  String get reviewFormData => 'مراجعة الأخطاء';

  @override
  String get checkFieldsLater => 'ليس الآن';

  @override
  String get makeFormFinalOrSaveBody =>
      'قم بتعيين الاستمار كنهائية حتى يتسنى لك إرسالها، أو اختر (ليس الآن) لحفظها كمسودة إلى وقت لاحق!';

  @override
  String get deleteConfirmationMessage => 'هل تريد بالتأكيد حذف هذا العنصر؟';

  @override
  String get formSummaryView => 'عرض خلاصة الاستمارة';

  @override
  String get edit => 'تعديل';

  @override
  String get noInternetAccess => 'غير متصل';

  @override
  String get online => 'متصل';

  @override
  String get empty => 'فارغ';

  @override
  String get saveAndCheck => 'حفظ وتحقق';

  @override
  String get save => 'حفظ';

  @override
  String get delete => 'حذف';

  @override
  String get fieldContainErrors => 'يحوي أخطاء';

  @override
  String get startingSync => 'بدء التحديث';

  @override
  String get serverUrl => 'رابط السيرفر';

  @override
  String get appVersion => 'إصدار التطبيق';

  @override
  String get personInformation => 'معلومات الشخص';

  @override
  String get loginUsername => 'حساب تسجيل الدخول';

  @override
  String get done => 'اكتمل';

  @override
  String get lastConfigurationSyncTime => 'آخر مزامنة';

  @override
  String get about => 'عن التطبيق';

  @override
  String get contact => 'للتواصل';

  @override
  String get development => 'التطوير';

  @override
  String get developerName => 'حمزة السادة';

  @override
  String get preferences => 'التفضيلات';

  @override
  String get accountInformation => 'معلومات الحساب';

  @override
  String get mobile => 'رقم الهاتف';

  @override
  String get openSettings => 'فتح الإعدادات';

  @override
  String get internetIsConnected => 'متصل بالإنترنت';

  @override
  String get noSyncYet => 'لم يحدث بعد';

  @override
  String get syncedJustNow => 'الآن';

  @override
  String get syncNow => 'زامن الآن';

  @override
  String get syncSettings => 'المزامنة';

  @override
  String get saveAndEditNext => 'حفظ ثم التالي';

  @override
  String get saveAndClose => 'حفظ';

  @override
  String get saveAndAddAnother => 'إضافة';

  @override
  String get newItem => 'إضافة';

  @override
  String get editItem => 'تعديل';

  @override
  String get unsavedChangesWarning => 'تغييرات غير محفوظة';

  @override
  String get closeWithoutSaving => 'إغلاق وحذف؟';

  @override
  String get scanYourCode => 'مسح كود';

  @override
  String get barcodeQrScan => 'Barcode/QR Code';

  @override
  String get permissionDenied => 'تم رفض الإذن';

  @override
  String get genericError => 'خطأ غير محدد';

  @override
  String get yes => 'نعم';

  @override
  String get no => 'لا';

  @override
  String get dueDate => 'تاريخ الاستحقاق';

  @override
  String get dueDay => 'يوم الاستحقاق';

  @override
  String get scope => 'المسؤلية';

  @override
  String get formsAssigned => 'إستمارات';

  @override
  String get viewDetails => 'تفاصيل';

  @override
  String get resources => 'الموارد';

  @override
  String get team => 'الفريق';

  @override
  String get not_started => 'لم يبدأ';

  @override
  String get planned => 'لم يبدأ';

  @override
  String get expired => 'انتهى وقته';

  @override
  String get in_progress => 'قيد التنفيذ';

  @override
  String get cancelled => 'ملغى';

  @override
  String get completed => 'مكتمل';

  @override
  String get rescheduled => 'جدولة';

  @override
  String get merged => 'مدمج';

  @override
  String get reassigned => 'إعادة تعيين فريق آخر';

  @override
  String get managed => 'إدارة';

  @override
  String get forms => 'استمارات';

  @override
  String get assignmentDetail => 'تفاصيل المكان';

  @override
  String get activity => 'النشاط';

  @override
  String get status => 'الحالة';

  @override
  String get allocatedResources => 'الموارد المخصصة';

  @override
  String get reportedResources => 'موارد المرسلة';

  @override
  String get errorOpeningForm => 'حدث خطأ أثناء فتح الاستمارة';

  @override
  String get noSubmissions => 'لا توجد بيانات';

  @override
  String get search => 'بحث...';

  @override
  String get day => 'اليوم';

  @override
  String get toggleListTableView => 'تحويل بين قائمة/جدول';

  @override
  String get clearFilters => 'إلغا التصفية';

  @override
  String syncSubmissions(num count) {
    final intl.NumberFormat countNumberFormat = intl.NumberFormat.compact(
      locale: localeName,
    );
    final String countString = countNumberFormat.format(count);

    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$countString استمارات للمزامنة',
      two: 'استمارتان للمزامنة',
      one: 'استمارة 1 للمزامنة',
      zero: 'لا تتوفر استمارات نهائية للمزامنة',
    );
    return '$_temp0';
  }

  @override
  String deleteSelected(num count) {
    final intl.NumberFormat countNumberFormat = intl.NumberFormat.compact(
      locale: localeName,
    );
    final String countString = countNumberFormat.format(count);

    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$countString حذف المحدد',
      two: '2 حذف عنصرين',
      one: '1 حذف',
      zero: 'No Elements selected',
    );
    return '$_temp0';
  }

  @override
  String get allSubmissions => 'كل المرسلات';

  @override
  String get createdDate => 'تاريخ الإنشاء';

  @override
  String get lastmodifiedDate => 'تاريخ آخر تعديل';

  @override
  String get population => 'سكان';

  @override
  String get selectForm => 'اختر استمارة';

  @override
  String get reported => 'مرسل';

  @override
  String get lastSync => 'وقت آخر مزامنة';

  @override
  String get syncRunning => 'جارٍ المزامنة…';

  @override
  String get syncStoppedByYou => 'أوقفتَ المزامنة';

  @override
  String get syncInBackground => 'متابعة في الخلفية';

  @override
  String get syncStop => 'إيقاف';

  @override
  String get lastSyncNotCompleted => 'لم تكتمل آخر مزامنة';

  @override
  String get lastSyncRetriesOrTap => 'تُعاد تلقائيًا، أو اضغط للمزامنة الآن';

  @override
  String get lastSyncRetries => 'تُعاد تلقائيًا';

  @override
  String phoneDataOld(String age) {
    return 'لم تُحدَّث بيانات الهاتف منذ $age';
  }

  @override
  String phoneDataPartlyOld(String age) {
    return 'لم يكتمل تحديث بيانات الهاتف منذ $age';
  }

  @override
  String ageDays(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count يوم',
      many: '$count يومًا',
      few: '$count أيام',
      two: 'يومين',
      one: 'يوم',
    );
    return '$_temp0';
  }

  @override
  String ageHours(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count ساعة',
      many: '$count ساعةً',
      few: '$count ساعات',
      two: 'ساعتين',
      one: 'ساعة',
    );
    return '$_temp0';
  }

  @override
  String get phoneClockWrongTitle => 'تاريخ أو وقت الهاتف غير صحيح';

  @override
  String phoneClockWrongTimes(String phoneTime, String serverTime) {
    return 'الهاتف يعرض $phoneTime والسيرفر $serverTime.';
  }

  @override
  String get phoneClockWrongStep =>
      'صحّحه من إعدادات الهاتف، وإلا ستُسجَّل تواريخ خاطئة في الاستمارات.';

  @override
  String get to_post => 'نهائية';

  @override
  String get to_update => 'مسودة';

  @override
  String get synced => 'مزامنة';

  @override
  String get toggleBetweenListAndCardView => 'تغيير بين قائمة/جدول';

  @override
  String get filters => 'تصفية';

  @override
  String get reset => 'إعادة الضبط';

  @override
  String get sheetDone => 'تم';

  @override
  String get teams => 'الفرق';

  @override
  String copiedToClipboard(Object value) {
    return 'تم نسخ $value للحافظة';
  }

  @override
  String get confirmationWarning =>
      'قد يؤدي تغيير الخيار إلى تفريغ أي بيانات تعتمد على إجابة هذا السؤال، تأكيد؟';

  @override
  String get restoreItem => 'استعادة العنصر';

  @override
  String get deleteRestore => 'حذف/استعادة';

  @override
  String get fieldIsMandatory => 'الحقل مطلوب';

  @override
  String get validationErrorMessage => 'خطأ تحقق';

  @override
  String get deleteItem => 'حذف العنصر';

  @override
  String get copyToClipboard => 'نسخ للحافظة';

  @override
  String get loading => 'تحميل ...';

  @override
  String get loadMore => 'تحميل المزيد';

  @override
  String get noMoreItems => 'لا توجد عناصر أخرى.';

  @override
  String get dateOfBirth => 'تاريخ الميلاد';

  @override
  String get yearsMonths => 'أشهر/سنوات';

  @override
  String get days => 'أيام';

  @override
  String get textHint => 'أدخل نصًا';

  @override
  String get longTextHint => 'أدخل نصًا لا يتجاوز 500 حرف';

  @override
  String get oneLetterFieldHint => 'أدخل حرفًا واحدًا';

  @override
  String get numberFieldHint => 'أدخل رقمًا';

  @override
  String get unitIntervalFieldHint => 'أدخل قيمة بين 0 و1';

  @override
  String get percentageFieldHint => 'أدخل نسبة مئوية';

  @override
  String get integerFieldHint => 'أدخل عددًا صحيحًا';

  @override
  String get positiveIntegerFieldHint => 'أدخل عددًا صحيحًا موجبًا';

  @override
  String get negativeIntegerFieldHint => 'أدخل عددًا صحيحًا سالبًا';

  @override
  String get integerOrZeroFieldHint => 'أدخل عددًا صحيحًا أو صفرًا';

  @override
  String get phoneNumberFieldHint => 'أدخل رقم هاتف';

  @override
  String get emailFieldHint => 'أدخل بريدًا إلكترونيًا';

  @override
  String get urlFieldHint => 'أدخل رابط URL';

  @override
  String get fileResourceFieldHint => 'اختر ملفًا';

  @override
  String get usernameFieldHint => 'أدخل اسم مستخدم';

  @override
  String get ageFieldHint => 'أدخل العمر';

  @override
  String get booleanFieldHint => 'أدخل قيمة منطقية';

  @override
  String get trueOnlyFieldHint => 'قيمة صحيحة فقط';

  @override
  String get orgunitFieldHint => 'اختر المكان';

  @override
  String get dataFieldHint => 'اختر تاريخًا';

  @override
  String get dataTimeFieldHint => 'أدخل تاريخًا ووقتًا';

  @override
  String get referenceFieldHint => 'اختر مرجعًا';

  @override
  String get referenceUidInvalid => 'المرجع المحدد غير صالح';

  @override
  String get referenceAlreadySelected => 'تم اختيار هذا المرجع مسبقًا';

  @override
  String get referenceNameUnavailable => 'الاسم غير متاح دون اتصال';

  @override
  String get referenceConfigurationUnavailable => 'إعدادات المرجع غير متاحة';

  @override
  String referenceRecordedOn(String date) {
    return 'سُجّل بتاريخ $date';
  }

  @override
  String get referenceRecordAgainTitle => 'مسجّل مسبقًا';

  @override
  String referenceRecordAgainMessage(String name, String date) {
    return 'تم تسجيل $name بتاريخ $date في استمارة أخرى. هل تريد تسجيله مرة أخرى؟';
  }

  @override
  String get referenceExistsTitle => 'موجود في القائمة';

  @override
  String referenceExistsMessage(String name) {
    return '$name موجود في القائمة. هل تريد استخدامه بدلاً من إضافة اسم جديد؟';
  }

  @override
  String referenceExistsSelectedMessage(String name) {
    return '$name موجود في القائمة ومختار مسبقًا في هذه الاستمارة. هل تريد إضافة اسم جديد بنفس الاسم؟';
  }

  @override
  String get referenceUseExisting => 'استخدام الموجود';

  @override
  String get referenceAddAnyway => 'إضافة على أي حال';

  @override
  String get referenceRecordAgain => 'تسجيل مرة أخرى';

  @override
  String get updateReadyToInstall => 'إصدار جديد من التطبيق جاهز للتثبيت';

  @override
  String get restartToUpdate => 'إعادة التشغيل';

  @override
  String get updateRequired =>
      'يجب تحديث التطبيق قبل متابعة العمل. اضغط «تحديث» لتثبيت الإصدار الجديد من Google Play. السجلات المحفوظة على الهاتف تبقى كما هي.';

  @override
  String get updateNow => 'تحديث';

  @override
  String get updatePlayNoAnswer =>
      'لم يردّ Google Play. تأكد من الاتصال، ثم اضغط «تحديث» مرة أخرى.';

  @override
  String get practice => 'تدريب';

  @override
  String get practiceHint =>
      'تدرّب دون التأثير على البيانات الفعلية: يُفحص ما ترسله ولا يُحتسب عملاً فعلياً';

  @override
  String get practiceBar => 'وضع التدريب — لا يُحتسب عملاً فعلياً';

  @override
  String get leavePractice => 'إنهاء التدريب';

  @override
  String get leavePracticeHint => 'يحذف بيانات التدريب من هذا الهاتف';

  @override
  String get leavePracticeConfirmTitle => 'إنهاء التدريب؟';

  @override
  String get leavePracticeConfirmBody =>
      'سيُحذف من هذا الهاتف كل ما سُجّل في التدريب، ولا يمكن استرجاعه. عملك الفعلي لا يتأثر.';

  @override
  String get practiceDayEnded =>
      'ينتهي التدريب عند منتصف الليل. سجّل الدخول للعمل الفعلي، أو شغّل «تدريب» لتتدرّب من جديد.';

  @override
  String get dateAfterToday => 'لا يمكن أن يكون التاريخ بعد اليوم';

  @override
  String get formSetupErrorTitle =>
      'في إعداد هذه الاستمارة خطأ: بعض التحققات أو الشروط لن تعمل. أبلغ مسؤول النظام.';

  @override
  String formSetupUnknownFields(String element, String names) {
    return '$element يستخدم حقولًا غير موجودة: $names';
  }

  @override
  String get timeFieldHint => 'اختر وقتًا';

  @override
  String get teamFieldHint => 'اختر فريقًا';

  @override
  String get fullNameFieldHint => 'أدخل الاسم الكامل';

  @override
  String get selectMultiFieldHint => 'اختر خيارات متعددة';

  @override
  String get selectOneFieldHint => 'اختر خيارًا واحدًا';

  @override
  String get yesOrNoFieldHint => 'اختر نعم أو لا';

  @override
  String get coordinatesFieldHint => 'اختر إحداثيات';

  @override
  String get imageFieldHint => 'اختر صورة';

  @override
  String get progressFieldHint => 'أدخل تقدمًا';

  @override
  String get unknownValueType => 'نوع غير معروف للقيمة';

  @override
  String get unsupportedValueType => 'نوع غير مدعوم للقيمة';

  @override
  String noActiveDatabaseFound(Object error) {
    return 'لم يتم العثور على قاعدة بيانات نشطة: $error.';
  }

  @override
  String sessionExpired(Object error) {
    return 'انتهت صلاحية الجلسة: $error.';
  }

  @override
  String badCertificate(Object error) {
    return 'شهادة غير صالحة: $error';
  }

  @override
  String invalidData(Object error) {
    return 'بيانات غير صالحة: $error.';
  }

  @override
  String badHttpRequest(Object error) {
    return 'طلب HTTP غير صحيح: $error.';
  }

  @override
  String badRequestToEndPoint(Object error) {
    return 'طلب غير صحيح: $error.';
  }

  @override
  String endPointNotFound(Object error) {
    return 'لم يتم العثور على نقطة المورد: $error.';
  }

  @override
  String serverError(Object error) {
    return 'خطأ في السيرفر: $error. حاول مرة أخرى بعد قليل.';
  }

  @override
  String unauthorizedAccessToEndPoint(Object error) {
    return 'خطأ في إسم المستخدم أو كلمة المرور: $error.';
  }

  @override
  String forbidden(Object error) {
    return 'ممنوع: $error.';
  }

  @override
  String noUserDetailsFetchedFromServer(Object error) {
    return 'لم يتمكن من مزامنة معلومات المستخدم من السيرفر: $error.';
  }

  @override
  String get noActivitiesYet =>
      'لا توجد لك أنشطة على هذا الهاتف. زامن الإعدادات، وإن لم تظهر فأخبر مشرفك.';

  @override
  String get materialVersion => 'Material Version';

  @override
  String get syncSummaryLoadError => 'خطأ في تحميل ملخص المزامنة';

  @override
  String get noSyncsYet => 'لم تتم أي مزامنة بعد';

  @override
  String get performFirstSync => 'قم بالمزامنة الأولى';

  @override
  String get successCount => 'عدد النجاحات';

  @override
  String get failureCount => 'عدد الإخفاقات';

  @override
  String get close => 'إغلاق';

  @override
  String get copyAll => 'نسخ الكل';

  @override
  String get errorSummary => 'ملخص الأخطاء';

  @override
  String get syncErrors => 'أخطاء المزامنة';

  @override
  String get viewErrors => 'عرض الأخطاء';

  @override
  String get syncSummaryTitle => 'ملخص المزامنة';

  @override
  String get activities => 'الأنشطة';

  @override
  String get formTemplates => 'الاستمارات';

  @override
  String get dataSubmissions => 'بيانات مرسلة';

  @override
  String get dataSubmission => 'بيانات مرسلة';

  @override
  String get assignments => 'أماكن العمل';

  @override
  String get optionSets => 'مجموعات الاختيار';

  @override
  String get options => 'خيارات';

  @override
  String get dataElements => 'عناصر البيانات';

  @override
  String get orgUnits => 'الأماكن';

  @override
  String get referenceEntries => 'قوائم الأماكن';

  @override
  String get downloaded => 'حفظ';

  @override
  String get currentOperations => 'العملية الحالية:';

  @override
  String get showLess => 'عرض أقل';

  @override
  String get showMore => 'عرض المزيد';

  @override
  String get syncProgressDashboard => 'مزامنة إعدادات المستخدم';

  @override
  String get checkingSession => 'ضبط جلسة المستخدم...';

  @override
  String get signingOutWarning =>
      'يبقى عملك على هذا الهاتف، بما فيه ما لم يُرسل بعد، وتجده عند تسجيل الدخول مرة أخرى. هل تريد تسجيل الخروج؟';

  @override
  String get logOutAnyway => 'تسجيل الخروج';

  @override
  String get logOut => 'تسجيل الخروج؟';

  @override
  String systemFilesAccessError(Object error) {
    return 'خطأ عند محاولة الوصول لملفات التخزين: $error';
  }

  @override
  String connectionTimeout(Object error) {
    return 'الإتصال بالسيرفر يستغرق وقتًا طويلًا، ابحث عن انترنت جيد وحاول مجدداً: $error';
  }

  @override
  String sendTimeout(Object error) {
    return 'الإتصال بالسيرفر يستغرق وقتًا طويلًا، حاول مرة أخرى: $error';
  }

  @override
  String receiveTimeout(Object error) {
    return 'الإتصال بالسيرفر يستغرق وقتًا طويلًا، حاول مرة أخرى: $error';
  }

  @override
  String badResponse(Object error) {
    return 'bad response: $error';
  }

  @override
  String connectionError(Object error) {
    return 'لم يتمكن من الإتصال بالسيرفر: $error';
  }

  @override
  String get requestCancelled => 'تم إلغاء الطلب';

  @override
  String get actionNeedsConfirmation => 'تأكيد الطلب';

  @override
  String get noConnection => 'لا يتوفر إنترنت';

  @override
  String get noConnectionMessage =>
      'يرجى التأكد من اتصال بالإنترنت والمحاولة مرة أخرى';

  @override
  String get generalErrorMessage =>
      'The application has encountered an unknown error, Please try again later.';

  @override
  String get generalErrorTitle => 'حدث خطأ ما';

  @override
  String submissionError(Object error) {
    return 'حدث خطأ أثناء محاولة الإرسال، حاول مرة أخرى:\n $error';
  }

  @override
  String get errorSubmittingForm => 'خطأ وقت الإرسال';

  @override
  String get draft => 'مسودة';

  @override
  String get finalized => 'نهائية';

  @override
  String get syncFailed => 'فشل مزامنة';

  @override
  String get refused => 'مرفوض';

  @override
  String get uploading => 'جارٍ الإرسال';

  @override
  String get notSentFormVersionMissing =>
      'لم يُرسل هذا السجل: نسخة الاستمارة التي أُدخل بها غير موجودة على الهاتف. زامن الإعدادات، ثم أرسله من جديد؛ وإن لم يُرسل فأخبر مسؤول النظام.';

  @override
  String get notSentInvalidHousehold =>
      'لم يُرسل هذا السجل: فيه عنصر من القائمة غير صالح. عدّل السجل واختره من القائمة من جديد، ثم اجعله نهائياً وأرسله من جديد.';

  @override
  String get notSentAssignmentMissing =>
      'لم يُرسل هذا السجل: مكانه غير موجود على الهاتف. زامن الإعدادات، ثم أرسله من جديد؛ وإن لم يُرسل فأخبر مشرفك.';

  @override
  String get notSentNoAssignment =>
      'لم يُرسل هذا السجل: لم يُحدَّد مكانه. أخبر مسؤول النظام.';

  @override
  String get refusedInvalidHousehold =>
      'لم يقبل السيرفر هذا السجل: فيه عنصر من القائمة غير صالح. عدّل السجل واختره من القائمة من جديد، ثم اجعله نهائياً وأرسله من جديد.';

  @override
  String get refusedHouseholdRepeated =>
      'لم يقبل السيرفر هذا السجل: العنصر نفسه من القائمة مكرر فيه. عدّل السجل واحذف التكرار، ثم اجعله نهائياً وأرسله من جديد.';

  @override
  String get refusedOtherForm =>
      'لم يقبل السيرفر هذا السجل: لدى السيرفر سجل آخر بالرقم نفسه في استمارة أخرى. أبلغ مسؤول النظام.';

  @override
  String get refusedChangeNotSaved =>
      'استُلم هذا السجل من قبل، ولم يُحفظ تعديلك. اطلب من مشرفك تصحيحه.';

  @override
  String get cancelSyncing => 'إيقاف والمزامنة لاحقًا';

  @override
  String get syncNotCompleted => 'لم تكتمل المزامنة';

  @override
  String syncNotCompletedWhat(String names) {
    return 'تعذّر تحديث: $names.';
  }

  @override
  String repeatEmpty(String name) {
    return '\"$name\" فارغ. أضف صفًا، أو تابع إن كان فارغًا فعلًا.';
  }

  @override
  String get syncNotCompletedNext =>
      'ما على الهاتف باقٍ، ويمكنك العمل به. اضغط «زامن الآن» للمحاولة مرة أخرى؛ وإن تكرر فأبلغ مسؤول النظام.';

  @override
  String get warning => 'تنبيه';

  @override
  String get selectMonth => 'اختر الشهر';

  @override
  String get selectWeek => 'اختر الإسبوع';

  @override
  String get selectYear => 'اختر السنة';

  @override
  String week(Object weekNum) {
    return 'الإسبوع $weekNum';
  }

  @override
  String ofYear(Object year) {
    return 'من عام $year';
  }

  @override
  String get created => 'الإنشاء';

  @override
  String get modified => 'التعديل';

  @override
  String get demoLogin => 'Demo Login';

  @override
  String get all => 'الكل';

  @override
  String get addAnItem => 'إضافة عنصر';

  @override
  String get includeDeleted => 'تضمين المحذوف';

  @override
  String get today => 'اليوم';

  @override
  String get lastThreeDays => 'آخر 3 أيام';

  @override
  String get thisWeek => 'هذا الأسبوع';

  @override
  String get thisMonth => 'هذا الشهر';

  @override
  String get lastThreeMonths => 'آخر 3 أشهر';

  @override
  String get thisYear => 'هذه السنة';

  @override
  String get editView => 'تعديل/عرض';

  @override
  String get view => 'استعراض';

  @override
  String get noItemsFound => 'لا يوجد أي عنصر';

  @override
  String confirmDeleteItemsSelected(Object count) {
    return 'سيتم حذف $count عنصر، هل أنت متأكد؟';
  }

  @override
  String get serverRetainedSubmissionsCannotBeDeleted =>
      'السجلات التي أُرسلت إلى السيرفر أو يجري إرسالها تبقى على هذا الهاتف. لم يُحذف أي سجل.';

  @override
  String draftsNotSent(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          'لم تُرسل $count مسودة: المسودة لا تُرسل حتى تفتحها وتجعلها نهائية.',
      many:
          'لم تُرسل $count مسودة: المسودة لا تُرسل حتى تفتحها وتجعلها نهائية.',
      few:
          'لم تُرسل $count مسودات: المسودة لا تُرسل حتى تفتحها وتجعلها نهائية.',
      two: 'لم تُرسل مسودتان: المسودة لا تُرسل حتى تفتحها وتجعلها نهائية.',
      one: 'لم تُرسل مسودة واحدة: المسودة لا تُرسل حتى تفتحها وتجعلها نهائية.',
    );
    return '$_temp0';
  }

  @override
  String get fixedTableColumns => 'تثبيت أعمدة التفاعل';

  @override
  String get tableAppearance => 'المظهر';

  @override
  String get tableControl => 'إعدادات جدول';

  @override
  String get compactTable => 'جدول مضموم';

  @override
  String get hideSyncedRows => 'إخفاء دائم للمزامن';

  @override
  String get fullNameIsRequired => 'مطلوب إدخال إسم رُباعي صحيح.';

  @override
  String get pleaseUseLettersOnly => 'مسموح إدخال حروف فقط';

  @override
  String get pleaseEnterAtLeastFourNameParts => 'ادخل الإسم الرباعي على الأقل';

  @override
  String get place => 'المكان';

  @override
  String get allPlaces => 'كل الأماكن';

  @override
  String get summary => 'ملخص';

  @override
  String get groupBy => 'تجميع حسب';

  @override
  String get entryDay => 'يوم الإدخال';

  @override
  String get records => 'السجلات';

  @override
  String get notSent => 'غير مرسلة';

  @override
  String get sent => 'مرسلة';

  @override
  String get filterBy => 'تصفية حسب';

  @override
  String get noValue => 'بلا قيمة';

  @override
  String get anyDay => 'أي يوم';

  @override
  String summaryTotal(Object groups) {
    return 'الإجمالي ($groups)';
  }

  @override
  String get summaryThisPhoneOnly => 'سجلات هذا الهاتف فقط';

  @override
  String summaryUnreadable(Object count) {
    return 'تعذرت قراءة $count من السجلات';
  }

  @override
  String summaryOlderVersions(Object count) {
    return '$count من السجلات على نسخة أقدم من الاستمارة: بعض أعمدتها فارغة';
  }

  @override
  String get summaryNoMarkedFields =>
      'لا يوجد حقل في هذه الاستمارة محدد للملخص. إذا حُدّث التطبيق للتو، زامن الإعدادات لتظهر أعمدة الاستمارة.';

  @override
  String get summaryNoRecords => 'لا توجد سجلات';

  @override
  String get summaryCouldNotLoad => 'تعذر عرض الملخص';

  @override
  String get summaryOfRecords => 'ملخص السجلات';

  @override
  String get chooseForm => 'اختر الاستمارة';

  @override
  String summaryAllBut(Object states) {
    return 'الكل عدا $states';
  }

  @override
  String get summaryResizeColumn =>
      'اسحب لتغيير عرض العمود؛ انقر مرتين لملاءمته';

  @override
  String get nothingMatches => 'لا شيء يطابق البحث';

  @override
  String get summaryCannotAddHere =>
      'لا يمكنك إضافة سجل جديد من هذه الاستمارة في هذا المكان';

  @override
  String get summaryRowNoMatch =>
      'لا سجل هنا يطابق التصفية أو البحث. لسجل جديد اضغط +.';

  @override
  String get summaryNoRecordMatches => 'لا سجل يطابق التصفية أو البحث.';

  @override
  String get summarySearchTotals => 'بحث: الإجمالي يجمع الصفوف المطابقة فقط';

  @override
  String get summaryNotAddedUp => 'لا يُجمع';

  @override
  String summaryNotAddedUpAcross(Object field, Object numbers) {
    return 'لا يُجمع عبر «⁨$field⁩»: $numbers';
  }

  @override
  String get summaryClauseSeparator => '؛ ';

  @override
  String summarySettingIncomplete(Object numbers) {
    return 'إعداد الاستمارة ناقص، فلا يُجمع: $numbers';
  }

  @override
  String summaryFold(Object group) {
    return 'طيّ ⁨$group⁩';
  }

  @override
  String summaryUnfold(Object group) {
    return 'فتح ⁨$group⁩';
  }

  @override
  String get summaryAddLevel => 'إضافة مستوى';

  @override
  String get summaryThenBy => 'ثم حسب';

  @override
  String summaryThenByKey(Object key) {
    return 'ثم حسب: ⁨$key⁩';
  }

  @override
  String get summaryLevelOne => 'المستوى 1';

  @override
  String summaryViewChip(Object first, Object second) {
    return 'تجميع: ⁨$first⁩ ثم ⁨$second⁩';
  }

  @override
  String summaryKeysPath(Object first, Object second) {
    return '⁨$first⁩ ثم ⁨$second⁩';
  }

  @override
  String summarySubtotalLine(Object group) {
    return '$group · الإجمالي';
  }

  @override
  String get recordId => 'رقم السجل';

  @override
  String get lastSendAttempt => 'آخر محاولة إرسال';

  @override
  String get share => 'مشاركة';

  @override
  String get shareFailed => 'تعذرت المشاركة. حاول مرة أخرى.';

  @override
  String get shareUnavailable =>
      'لا تتاح المشاركة على هذا الجهاز. شارك من الهاتف.';

  @override
  String get shareForm => 'الاستمارة';

  @override
  String get sharedAt => 'وقت المشاركة';

  @override
  String get shareAs => 'مشاركة كـ';

  @override
  String get shareExcel => 'ملف Excel';

  @override
  String get shareExcelDetail => 'جدول يفتح في Excel وGoogle Sheets';

  @override
  String get shareCsv => 'ملف CSV';

  @override
  String get shareCsvDetail => 'نص بسيط تقرؤه برامج أخرى';

  @override
  String get summaryViewAndFilter => 'العرض والتصفية';

  @override
  String get summaryView => 'العرض';

  @override
  String get summaryFilter => 'التصفية';

  @override
  String get summaryAddFilter => 'إضافة تصفية';

  @override
  String get summaryThisPhoneOnlyDetail =>
      'يجمع الملخص السجلات المحفوظة على هذا الهاتف فقط. سجلات الهواتف الأخرى لا تظهر هنا، حتى بعد إرسالها.';

  @override
  String get listSeparator => '، ';

  @override
  String get openingForm => 'جارٍ فتح الاستمارة…';

  @override
  String get openingFormFailed =>
      'تعذّر فتح الاستمارة. ارجع، ثم حاول مرة أخرى.';

  @override
  String get goBack => 'رجوع';

  @override
  String get placeCheckTitle => 'تأكيد المكان';

  @override
  String placeCheckRecordingIn(String place) {
    return 'أنت تسجّل في: $place. صحيح؟';
  }

  @override
  String get placeCheckNoList =>
      'لا توجد على هذا الهاتف قائمة من السيرفر لهذا المكان. إن كانت له قائمة، زامن أولًا.';

  @override
  String get placeCheckStart => 'ابدأ';

  @override
  String get placeCheckChooseAnother => 'اختر مكانًا آخر';

  @override
  String get placeCheckNoOther =>
      'لا يوجد مكان آخر يمكن إضافة سجل من هذه الاستمارة فيه.';

  @override
  String get recordMove => 'نقل إلى مكان آخر';

  @override
  String get moveWholeRecord => 'السجل كله';

  @override
  String get moveWholeRecordHint => 'ينتقل بكل صفوفه';

  @override
  String moveRowsOf(String repeat) {
    return 'صفوف من \"$repeat\"';
  }

  @override
  String get moveRowsHint =>
      'تنتقل إلى سجل جديد في المكان الآخر، ويبقى الباقي هنا';

  @override
  String get moveAddedRowsOnly => 'انقل الصفوف المضافة على الهاتف فقط';

  @override
  String placementListEntriesRows(String names) {
    return 'فيه عناصر من قائمة مكانه لا تنتقل إلى مكان آخر: $names. يمكنك نقل الصفوف المضافة على الهاتف فقط: تنتقل إلى المكان الجديد في سجل جديد، وتبقى صفوف القائمة في هذا السجل.';
  }

  @override
  String get recordMoveAll => 'ينتقل السجل كله، بكل صفوفه.';

  @override
  String get moveContinue => 'متابعة';

  @override
  String get recordMoveTitle => 'نقل السجل';

  @override
  String placementFrom(String place) {
    return 'من: $place';
  }

  @override
  String recordMoveTo(String place) {
    return 'إلى: $place';
  }

  @override
  String recordEntriesGo(int count) {
    return 'عناصر القائمة التي أُضيفت على هذا الهاتف ولا يستعملها غيره تنتقل معه: $count.';
  }

  @override
  String get listMatchTitle => 'أسماء موجودة في قائمة المكان الجديد';

  @override
  String listMatchIntro(String place) {
    return 'هذه عناصر أُضيفت على هذا الهاتف، وفي قائمة $place عنصر بالاسم نفسه. اختر لكل منها: «من القائمة» أو «أبقها جديدة».';
  }

  @override
  String listMatchAdded(String name) {
    return 'أُضيف على هذا الهاتف: $name';
  }

  @override
  String listMatchInList(String name) {
    return 'في القائمة: $name';
  }

  @override
  String get listMatchUseList => 'من القائمة';

  @override
  String get listMatchKeepNew => 'أبقها جديدة';

  @override
  String get listMatchAllFromList => 'من القائمة للجميع';

  @override
  String get listMatchContinue => 'متابعة';

  @override
  String recordEntriesFromList(int count) {
    return 'عناصر تُؤخذ من قائمة المكان الجديد بدل المضافة على هذا الهاتف: $count.';
  }

  @override
  String get recordMoveAction => 'نقل';

  @override
  String recordMoved(String place) {
    return 'نُقل السجل إلى $place.';
  }

  @override
  String get placementChecking => 'جارٍ التحقق…';

  @override
  String get placementBlockedTitle => 'غير ممكن الآن';

  @override
  String get placementNotAllowed =>
      'يمكن نقل السجل، كله أو صفوف منه، قبل أول إرسال له فقط. هذا السجل أُرسل أو يُرسل الآن، وقد يكون عند السيرفر: اطلب من مشرفك تصحيح مكانه.';

  @override
  String get placementFailed => 'لم يتغير شيء. حاول مرة أخرى.';

  @override
  String get placementUnreadable =>
      'تعذرت قراءة هذا السجل أو نسخة استمارته أو مكانه على هذا الهاتف. زامن ثم حاول مرة أخرى.';

  @override
  String get placementNotOffered =>
      'لا يمكن إضافة سجل من هذه الاستمارة في ذلك المكان. اختر مكانًا آخر.';

  @override
  String placementListEntries(String names) {
    return 'فيه عناصر من قائمة مكانه لا تنتقل إلى مكان آخر: $names. إن كان السجل لمكان آخر فاطلب من مشرفك تصحيحه.';
  }

  @override
  String placementSharedEntries(String names) {
    return 'فيه عناصر قائمة أُضيفت على هذا الهاتف يستعملها سجل آخر: $names. العنصر في مكان واحد فقط: أزله من أحدهما.';
  }

  @override
  String placementSharedEntriesRows(String names) {
    return 'فيه عناصر قائمة أُضيفت على هذا الهاتف يستعملها صف يبقى في هذا السجل: $names. العنصر في مكان واحد فقط: خذ معه الصفوف التي تستعمله، أو أزله من أحدهما.';
  }

  @override
  String placementEntriesNotOnPhone(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count عنصر ليست على هذا الهاتف',
      many: '$count عنصرًا ليست على هذا الهاتف',
      few: '$count عناصر ليست على هذا الهاتف',
      two: 'عنصران ليسا على هذا الهاتف',
      one: 'عنصر ليس على هذا الهاتف',
    );
    return '$_temp0';
  }

  @override
  String get placementListChanged =>
      'تغيّرت قائمة المكان الجديد للتو، فلم يتغير شيء. حاول مرة أخرى.';

  @override
  String get placementRowsChoice =>
      'اختر صفًا واحدًا على الأقل، واترك صفًا واحدًا على الأقل.';

  @override
  String placementRowsVisibility(String names) {
    return 'ظهور هذه الصفوف يعتمد على $names، ولا يمكن أخذ ذلك إلى سجل جديد: قد تختفي فيه وتضيع عند حفظه. انقل السجل كله إن كانت كل صفوفه للمكان الآخر، وإلا فاطلب من مشرفك.';
  }

  @override
  String get hiddenDropTitle => 'الحفظ سيحذف بيانات مخفية';

  @override
  String get hiddenDropIntro =>
      'إجابةٌ تُخفي الآن ما يلي، وهو محفوظ في هذا السجل. الحفظ الآن يحذفه:';

  @override
  String hiddenDropRows(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count صف',
      many: '$count صفًا',
      few: '$count صفوف',
      two: 'صفّان',
      one: 'صف واحد',
    );
    return '$_temp0';
  }

  @override
  String hiddenDropInRows(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'في $count صف',
      many: 'في $count صفًا',
      few: 'في $count صفوف',
      two: 'في صفّين',
      one: 'في صف واحد',
    );
    return '$_temp0';
  }

  @override
  String hiddenDropBecause(String names) {
    return 'بسبب إجابة: $names';
  }

  @override
  String get hiddenDropKeepEditing => 'متابعة التعديل';

  @override
  String get hiddenDropDeleteAndSave => 'احذفها واحفظ';

  @override
  String get hiddenDropKeepHow => 'لإبقائها، أعِد الإجابة كما كانت ثم احفظ.';

  @override
  String get hiddenDropLeave => 'اخرج دون حفظ';

  @override
  String get hiddenDropLeaveNote =>
      'الخروج دون حفظ يُبقي السجل كما حُفظ آخر مرة، وتضيع تعديلاتك التي لم تُحفظ.';

  @override
  String get hiddenCheckFailedTitle => 'تعذّر التحقق قبل الحفظ';

  @override
  String get hiddenCheckFailedBody =>
      'لم يُحفظ شيء: تعذّر معرفة ما سيحذفه الحفظ من هذا السجل. اخرج دون حفظ ثم افتح السجل مرة أخرى، وإن تكرر ذلك فأبلغ مسؤول النظام.';

  @override
  String get placementOneRecord => 'حدد سجلًا واحدًا لنقله.';

  @override
  String get recordSplit => 'نقل صفوف من السجل';

  @override
  String get splitChooseRows =>
      'اختر الصفوف التي تنتقل إلى سجل جديد في مكان آخر. يبقى الباقي في هذا السجل.';

  @override
  String splitChosen(int chosen, int total) {
    return '$chosen من $total';
  }

  @override
  String splitRow(int index) {
    return 'الصف $index';
  }

  @override
  String splitInnerRows(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'ومعه $count صف داخلي',
      many: 'ومعه $count صفًا داخليًا',
      few: 'ومعه $count صفوف داخلية',
      two: 'ومعه صفّان داخليان',
      one: 'ومعه صف داخلي واحد',
    );
    return '$_temp0';
  }

  @override
  String recordsSelected(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'تم اختيار $count سجل',
      many: 'تم اختيار $count سجلًا',
      few: 'تم اختيار $count سجلات',
      two: 'تم اختيار سجلين',
      one: 'تم اختيار سجل واحد',
      zero: 'لم يتم اختيار أي سجل',
    );
    return '$_temp0';
  }

  @override
  String get choosePlace => 'اختر المكان';

  @override
  String splitTo(int count, String place) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'ينتقل $count صف إلى سجل جديد في: $place.',
      many: 'ينتقل $count صفًا إلى سجل جديد في: $place.',
      few: 'تنتقل $count صفوف إلى سجل جديد في: $place.',
      two: 'ينتقل صفّان إلى سجل جديد في: $place.',
      one: 'ينتقل صف واحد إلى سجل جديد في: $place.',
    );
    return '$_temp0';
  }

  @override
  String get splitCannotUndo => 'لا يمكن التراجع عن نقل الصفوف.';

  @override
  String splitRest(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'يبقى $count صف في هذا السجل.',
      many: 'يبقى $count صفًا في هذا السجل.',
      few: 'تبقى $count صفوف في هذا السجل.',
      two: 'يبقى صفّان في هذا السجل.',
      one: 'يبقى صف واحد في هذا السجل.',
    );
    return '$_temp0';
  }

  @override
  String get splitDraftsNext =>
      'يصبح السجلان مسودتين: افتح كلًّا منهما واجعله نهائيًا ليُرسل.';

  @override
  String get splitOpenNew => 'افتحه';

  @override
  String splitLeftEmpty(String fields) {
    return 'تُترك فارغة في السجل الجديد، فاملأها قبل جعله نهائيًا: $fields.';
  }

  @override
  String get splitAction => 'نقل';

  @override
  String splitDone(String place) {
    return 'أُنشئ سجل جديد في $place. السجلان مسودتان.';
  }

  @override
  String get summaryOneStateStays => 'تبقى حالة واحدة على الأقل.';

  @override
  String get referenceClearChoice => 'إزالة الاختيار';

  @override
  String get clearSearch => 'إفراغ البحث';

  @override
  String get summaryAction => 'الملخص';

  @override
  String get placesList => 'الأماكن';

  @override
  String get newRecord => 'سجل جديد';

  @override
  String formNotSentCount(int count) {
    return 'غير مرسلة $count';
  }

  @override
  String formTodayCount(int count) {
    return 'اليوم $count';
  }

  @override
  String formsNotOnPhone(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count استمارة غير متاحة على هذا الهاتف',
      many: '$count استمارةً غير متاحة على هذا الهاتف',
      few: '$count استمارات غير متاحة على هذا الهاتف',
      two: 'استمارتان غير متاحتين على هذا الهاتف',
      one: 'استمارة واحدة غير متاحة على هذا الهاتف',
    );
    return '$_temp0';
  }

  @override
  String get formNotOnPhoneNext => 'زامن للحصول عليها';

  @override
  String get activityNoForms =>
      'لا توجد لك استمارات في هذا النشاط. زامن الإعدادات، وإن لم تظهر فأخبر مشرفك.';

  @override
  String get activityFormsCouldNotLoad =>
      'تعذّر عرض الاستمارات. حاول مرة أخرى، وإن تكرر ذلك فأخبر مسؤول النظام.';

  @override
  String get retry => 'إعادة المحاولة';

  @override
  String get switchActivity => 'تغيير النشاط';

  @override
  String get otherActivitiesNotSent => 'سجلات غير مرسلة في نشاط آخر';

  @override
  String get newRecordNowhere =>
      'لا يوجد مكان تضيف فيه سجلاً من هذه الاستمارة. زامن الإعدادات، وإن تكرر ذلك فأخبر مشرفك.';

  @override
  String get unsupportedField => 'حقل غير مدعوم';

  @override
  String get unsupportedFieldDetail =>
      'لا يستطيع هذا الإصدار من التطبيق عرض هذا الحقل، وقيمته محفوظة. حدّث التطبيق لعرضه.';

  @override
  String rowsAPage(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count صف',
      many: '$count صفًا',
      few: '$count صفوف',
      two: 'صفّان',
      one: 'صف واحد',
    );
    return '$_temp0';
  }

  @override
  String get aboutTapToCopy => 'اضغط على البريد أو الرقم لنسخه';

  @override
  String get syncTitle => 'المزامنة';

  @override
  String syncProgressCount(int done, int total) {
    return 'حُدّث $done من $total';
  }

  @override
  String get syncCompleted => 'اكتملت المزامنة';

  @override
  String get syncResourceWaiting => 'بالانتظار';

  @override
  String get syncResourceRunning => 'جارٍ التحديث…';

  @override
  String get syncResourceUpdated => 'حُدّث';

  @override
  String get syncResourceNotUpdated => 'لم يُحدَّث';

  @override
  String get syncResourceStopped => 'أُوقف';

  @override
  String get syncStarted => 'بدأت المزامنة';

  @override
  String get syncAlreadyRunning => 'المزامنة جارية';

  @override
  String get syncDetails => 'التفاصيل';

  @override
  String splitRestOthers(String repeats) {
    return 'تبقى في هذا السجل صفوف $repeats.';
  }

  @override
  String get splitChooseAllIsWhole => 'إن اخترتها كلها انتقل السجل كله.';

  @override
  String get splitRowFromList => 'من قائمة المكان: يبقى في هذا السجل';

  @override
  String get scanLabelTitle => 'مسح الملصق';

  @override
  String get scanLight => 'الإضاءة';

  @override
  String get scanTapToScan => 'اضغط لمسح الملصق';

  @override
  String get scanHintAim => 'وجّه الكاميرا إلى الملصق';

  @override
  String get scanHintBothBarcodes => 'اجعل الباركودين معًا داخل الإطار';

  @override
  String get scanHintMoreThanOneLabel =>
      'يظهر أكثر من ملصق. قرّب الكاميرا من ملصق واحد.';

  @override
  String get scanHintNotReading =>
      'لا يُقرأ الملصق؟ جرّب الإضاءة، أو اكتب الرمز.';

  @override
  String get scanOtherProductTitle => 'صنف آخر';

  @override
  String get scanOtherProductBody => 'ليس من أصناف هذه الاستمارة. ضعه جانبًا.';

  @override
  String scanNotALabelTitle(String logisticUnit, String tradeItem) {
    return 'ليس ملصق $logisticUnit أو $tradeItem';
  }

  @override
  String scanNotALabelBody(String logisticUnit, String tradeItem) {
    return 'وجّه الكاميرا إلى ملصق $logisticUnit أو $tradeItem.';
  }

  @override
  String scanNotLevelTitle(String level) {
    return 'ليس ملصق $level';
  }

  @override
  String scanNotLevelBody(String level) {
    return 'المقبول في هذه الاستمارة: $level.';
  }

  @override
  String get scanUnreadableTitle => 'تعذّرت قراءة الملصق';

  @override
  String get scanUnreadableBody => 'جرّب مرة أخرى، أو اكتب الرمز.';

  @override
  String scanNumberMissingTitle(String bale) {
    return 'لم يُقرأ رقم $bale';
  }

  @override
  String get scanNumberMissingBody =>
      'اجعل الباركودين معًا داخل الإطار، أو اكتب الرمز.';

  @override
  String scanCountMissingTitle(String bale) {
    return 'لم يُقرأ عدد $bale';
  }

  @override
  String get scanCountMissingBody =>
      'اجعل الباركودين معًا داخل الإطار، أو اكتب العدد.';

  @override
  String get scanDuplicateTitle => 'مكرر';

  @override
  String scanDuplicateBody(String row) {
    return 'هذا الملصق مُضاف من قبل في الصف $row.';
  }

  @override
  String get scanReaderFailedTitle => 'تعذّر تشغيل القارئ';

  @override
  String get scanReaderFailedBody =>
      'المسح وكتابة الرمز غير متاحين على هذا الهاتف. أبلغ مشرفك.';

  @override
  String get scanCameraNotAllowedTitle => 'لم يُسمح بالكاميرا';

  @override
  String get scanCameraNotAllowedBody =>
      'اسمح للتطبيق باستخدام الكاميرا من الإعدادات، أو اكتب الرمز.';

  @override
  String get scanCameraUnavailableTitle => 'الكاميرا غير متاحة';

  @override
  String get scanCameraUnavailableBody =>
      'أغلق أي تطبيق يستخدمها ثم أعد المحاولة، أو اكتب الرمز.';

  @override
  String get scanLogisticUnit => 'وحدة شحن';

  @override
  String get scanTradeItem => 'قطعة';

  @override
  String scanCountFromLabel(String count) {
    return 'من الملصق: $count';
  }

  @override
  String scanCountOnLabel(String count) {
    return 'على الملصق: $count';
  }

  @override
  String get scanSettingsRefused =>
      'لا يعمل المسح في هذا الحقل: إعداداته في الاستمارة غير صحيحة. أبلغ مشرفك.';

  @override
  String get scanStoredCodeRefused =>
      'رمز هذا الملصق غير مقبول. امسح الملصق من جديد، أو اكتب الرمز.';

  @override
  String get scanStoredCodeRefusedInRow =>
      'رمز هذا الملصق غير مقبول. امسح الملصق من جديد، أو اكتب الرمز، أو احذف الصف.';

  @override
  String get refusedScannedCode =>
      'لم يقبل السيرفر هذا السجل: فيه رمز ملصق غير مقبول. عدّل السجل وامسح الملصق الصحيح من جديد، ثم اجعله نهائياً وأرسله من جديد.';

  @override
  String refusedScannedCodeIn(String field) {
    return 'لم يقبل السيرفر هذا السجل: رمز الملصق في \"$field\" غير مقبول. عدّل السجل وامسح الملصق الصحيح من جديد، ثم اجعله نهائياً وأرسله من جديد.';
  }

  @override
  String refusedScannedCodeInRow(String row, String field) {
    return 'لم يقبل السيرفر هذا السجل: رمز الملصق في الصف $row ($field) غير مقبول. عدّل السجل وامسح الملصق الصحيح في ذلك الصف من جديد، أو احذف الصف، ثم اجعله نهائياً وأرسله من جديد.';
  }

  @override
  String refusedScannedCodeAtRow(String row) {
    return 'لم يقبل السيرفر هذا السجل: رمز الملصق في الصف $row غير مقبول. عدّل السجل وامسح الملصق الصحيح في ذلك الصف من جديد، أو احذف الصف، ثم اجعله نهائياً وأرسله من جديد.';
  }

  @override
  String get scanTypeCode => 'كتابة الرمز';

  @override
  String get scanTypeCount => 'كتابة العدد';

  @override
  String get scanUseCode => 'استخدام الرمز';

  @override
  String get scanAdd => 'إضافة';

  @override
  String get scanCloseWithoutAdding => 'إغلاق دون إضافة';

  @override
  String get scanLabelKind => 'نوع الملصق';

  @override
  String scanBaleNumber(String bale) {
    return 'رقم $bale';
  }

  @override
  String get scanBaleNumberHelp => 'الأرقام بعد (00)، 18 رقمًا';

  @override
  String get scanCount => 'العدد';

  @override
  String get scanCountHelp => 'المطبوع بعد (37)، أو ما عددته';

  @override
  String get scanGtin => 'رقم الصنف';

  @override
  String get scanGtinHelp => 'الأرقام بعد (01)، 14 رقمًا';

  @override
  String get scanSerial => 'الرقم التسلسلي';

  @override
  String get scanSerialHelp => 'بعد (21)';

  @override
  String get scanBatch => 'التشغيلة';

  @override
  String get scanBatchHelp => 'بعد (10)، اختياري';

  @override
  String get scanProductionDate => 'تاريخ الإنتاج';

  @override
  String get scanProductionDateHelp => 'بعد (11)، 6 أرقام، اختياري';

  @override
  String scanDigitsOf(String typed, String max) {
    return '$typed من $max';
  }

  @override
  String get scanNumberSound => 'الرقم سليم';

  @override
  String get scanNumberWrong => 'في الرقم خطأ. قارنه بالمطبوع رقمًا رقمًا.';

  @override
  String get scanRequired => 'هذا مطلوب.';

  @override
  String scanDigitsShort(String typed, String max) {
    return 'ناقص: كُتب $typed من $max رقمًا.';
  }

  @override
  String get scanCountRequired => 'اكتب العدد.';

  @override
  String get scanDateShort => 'التاريخ 6 أرقام كما هو مطبوع.';

  @override
  String get scanDateImpossible => 'تاريخ غير ممكن. قارنه بالمطبوع.';

  @override
  String scanDateMeans(String date) {
    return 'أي $date';
  }

  @override
  String scanSpokenTail(String level, String tail) {
    return '$level ينتهي بـ $tail';
  }

  @override
  String get scanTyped => 'مكتوب';

  @override
  String get scanScanned => 'ممسوح';

  @override
  String scanDetailCount(String count) {
    return 'العدد: $count';
  }

  @override
  String scanDetailBatch(String batch) {
    return 'تشغيلة $batch';
  }

  @override
  String scanDetailDate(String date) {
    return 'إنتاج $date';
  }

  @override
  String get scanRows => 'مسح الباركود';

  @override
  String scanAdded(String row) {
    return 'أُضيف: $row';
  }

  @override
  String get scanNothingAdded => 'لم يُضف شيء بعد.';

  @override
  String get scanCameraStarting => 'جارٍ تشغيل الكاميرا…';

  @override
  String get scanResting => 'المسح متوقف لتوفير البطارية.';

  @override
  String get scanResume => 'متابعة المسح';

  @override
  String get scanFinish => 'إنهاء';

  @override
  String get scanCountFound => 'العدد الموجود';

  @override
  String get scanDeleteRow => 'حذف الصف';

  @override
  String scanRowDeleted(String row) {
    return 'حُذف $row';
  }

  @override
  String scanMissing(String field) {
    return 'ناقص: $field';
  }

  @override
  String get scanTotal => 'المجموع';

  @override
  String scanOfExpected(String expected) {
    return 'من $expected';
  }

  @override
  String scanShortBy(String count) {
    return 'ينقص $count';
  }

  @override
  String scanOverBy(String count) {
    return 'يزيد $count';
  }

  @override
  String scanPair(String label, String value) {
    return '$label: $value';
  }

  @override
  String get scanOnLabel => 'على الملصق';

  @override
  String get scanNotRead => 'لم يُقرأ';

  @override
  String get scanEntryMethod => 'الإدخال';

  @override
  String get scanCode => 'الرمز';

  @override
  String scanAlreadyInRow(String row) {
    return 'مكرر: مُضاف من قبل في الصف $row';
  }
}
