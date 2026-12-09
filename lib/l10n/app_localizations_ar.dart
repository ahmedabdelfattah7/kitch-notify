// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Arabic (`ar`).
class AppLocalizationsAr extends AppLocalizations {
  AppLocalizationsAr([String locale = 'ar']) : super(locale);

  @override
  String get appTitle => 'إشعارات كيتش';

  @override
  String get brandName => 'كيتش';

  @override
  String get brandTagline => 'لوحة إرسال الإشعارات';

  @override
  String get panelSubtitle => 'التسويق';

  @override
  String get navOverviewSection => 'نظرة عامة';

  @override
  String get navNotificationsSection => 'الإشعارات';

  @override
  String get navSystemSection => 'النظام';

  @override
  String get navOverview => 'نظرة عامة';

  @override
  String get navCompose => 'إشعار جديد';

  @override
  String get navScheduled => 'المجدولة';

  @override
  String get navHistory => 'السجل';

  @override
  String get navTemplates => 'القوالب';

  @override
  String get navTeam => 'الفريق';

  @override
  String get menuTooltip => 'إظهار القائمة أو إخفاؤها';

  @override
  String get languageEnglish => 'الإنجليزية';

  @override
  String get languageArabic => 'العربية';

  @override
  String get logout => 'تسجيل الخروج';

  @override
  String get roleAdmin => 'مسؤول';

  @override
  String get roleSender => 'مُرسِل';

  @override
  String get welcomeBack => 'أهلًا بك في إشعارات كيتش';

  @override
  String get signInSubtitle =>
      'أرسل الإشعارات لمستخدمي تطبيق كيتش بخطوات بسيطة.';

  @override
  String get loginTitle => 'تسجيل الدخول';

  @override
  String get loginSubtitle =>
      'استخدم حساب Google الخاص بالعمل. يمكن فقط لأعضاء قائمة الفريق تسجيل الدخول.';

  @override
  String get signInWithGoogle => 'المتابعة باستخدام Google';

  @override
  String get checkingAccess => 'جارٍ التحقق من صلاحيتك…';

  @override
  String get noAccessTitle => 'لا تملك صلاحية الوصول بعد';

  @override
  String noAccessMessage(String email) {
    return 'الحساب $email غير موجود في قائمة فريق إشعارات كيتش. اطلب من أحد المسؤولين إضافتك ثم حاول مرة أخرى.';
  }

  @override
  String get accessCheckFailedTitle => 'تعذّر التحقق من صلاحيتك';

  @override
  String get retry => 'حاول مرة أخرى';

  @override
  String get useAnotherAccount => 'استخدام حساب آخر';

  @override
  String get errorNetwork =>
      'تعذّر الوصول إلى الخادم. تحقق من اتصالك وحاول مرة أخرى.';

  @override
  String get errorUnauthorized => 'انتهت جلستك. يرجى تسجيل الدخول مرة أخرى.';

  @override
  String get errorForbidden => 'ليست لديك صلاحية للقيام بذلك.';

  @override
  String get errorServer => 'حدث خطأ من جهتنا. حاول مرة أخرى بعد قليل.';

  @override
  String get errorUnknown => 'حدث خطأ ما. حاول مرة أخرى.';

  @override
  String get errorPopupBlocked =>
      'منع المتصفح نافذة تسجيل الدخول. اسمح بالنوافذ المنبثقة لهذا الموقع وحاول مرة أخرى.';

  @override
  String overviewGreeting(String name) {
    return 'مرحبًا، $name';
  }

  @override
  String get overviewIntro =>
      'أنشئ إشعارات تطبيق كيتش وجدولها وتابعها من مكان واحد.';

  @override
  String get overviewComposeTitle => 'أرسل إشعارًا';

  @override
  String get overviewComposeBody =>
      'اكتب الرسالة، واختر ما يفتحه الإشعار ومن يستلمه.';

  @override
  String get overviewScheduledTitle => 'المجدولة';

  @override
  String get overviewScheduledBody =>
      'اطّلع على الإشعارات التي تنتظر الإرسال، وألغِها إذا تغيّرت الخطة.';

  @override
  String get overviewHistoryTitle => 'السجل';

  @override
  String get overviewHistoryBody =>
      'كل الإشعارات التي أرسلها الفريق، مع اسم المُرسِل ووقت الإرسال.';

  @override
  String get comingSoonTitle => 'قريبًا';

  @override
  String get comingSoonMessage =>
      'هذه الشاشة قيد الإنشاء وستتوفر في إصدار قادم.';

  @override
  String get notFoundTitle => 'الصفحة غير موجودة';

  @override
  String get notFoundMessage => 'الصفحة التي فتحتها غير موجودة أو تم نقلها.';

  @override
  String get backToOverview => 'العودة إلى النظرة العامة';

  @override
  String get startupFailedTitle => 'تعذّر تشغيل Kitch Notify';

  @override
  String get startupFailedMessage =>
      'منعه شيء من التحميل، مثل إضافة في المتصفح أو مرشّح للشبكة. أعد تحميل الصفحة، وإن تكرر ذلك فأخبر الفريق.';

  @override
  String get setupNeededTitle => 'الإعداد مطلوب';

  @override
  String setupNeededMessage(String env) {
    return 'لم يتم إعداد Firebase لهذا الإصدار. املأ الملف config/$env.json ثم أعد البناء.';
  }

  @override
  String environmentBadge(String env) {
    return 'بيئة $env';
  }

  @override
  String get composeIntro => 'ما يفتحه الإشعار، وما يقوله، ومن يستلمه، ومتى.';

  @override
  String get tapTargetTitle => 'عند الضغط، افتح';

  @override
  String get tapTargetSubtitle =>
      'الشاشة التي تظهر للمستخدم عند الضغط على الإشعار.';

  @override
  String get destinationHome => 'الرئيسية';

  @override
  String get destinationRecipe => 'وصفة';

  @override
  String get destinationCategory => 'تصنيف';

  @override
  String get destinationChef => 'شيف';

  @override
  String get destinationBrand => 'علامة تجارية';

  @override
  String get destinationFavourites => 'المفضلة';

  @override
  String get destinationHomeHelp => 'يفتح الشاشة الرئيسية للتطبيق.';

  @override
  String get destinationFavouritesHelp => 'يفتح الوصفات المحفوظة لدى المستخدم.';

  @override
  String get specificRecipe => 'وصفة محددة';

  @override
  String get specificCategory => 'تصنيف محدد';

  @override
  String get specificChef => 'شيف محدد';

  @override
  String get specificBrand => 'علامة تجارية محددة';

  @override
  String get allRecipes => 'كل الوصفات';

  @override
  String get allCategories => 'كل التصنيفات';

  @override
  String get allChefs => 'كل الشيفات';

  @override
  String get allBrands => 'كل العلامات التجارية';

  @override
  String get allRecipesHelp => 'يفتح قائمة كل الوصفات.';

  @override
  String get allCategoriesHelp => 'يفتح قائمة كل التصنيفات.';

  @override
  String get allChefsHelp => 'يفتح قائمة كل الشيفات.';

  @override
  String get allBrandsHelp => 'يفتح قائمة كل العلامات التجارية.';

  @override
  String get searchRecipes => 'ابحث في الوصفات';

  @override
  String get searchCategories => 'ابحث في التصنيفات';

  @override
  String get searchChefs => 'ابحث عن شيف';

  @override
  String get searchBrands => 'ابحث في العلامات التجارية';

  @override
  String get searchLanguage => 'لغة البحث';

  @override
  String get searchTypeMore => 'اكتب حرفين على الأقل من اسم الوصفة.';

  @override
  String get searchNoResults =>
      'لا توجد نتائج. جرّب كلمة أخرى أو ابحث باللغة الأخرى.';

  @override
  String get searchPopular => 'اقتراحات';

  @override
  String get kitchLoginMissing =>
      'هذه القائمة تأتي من واجهة تطبيق كيتش، وبيانات الدخول إليها غير مضافة بعد. يحتاج المسؤول إلى إضافتها على الخادم.';

  @override
  String get kitchLoginRejected =>
      'رفض موقع gokitch.com بيانات دخول Kitch API. يحتاج المسؤول إلى مراجعتها على الخادم.';

  @override
  String get contentUnavailable =>
      'تعذّر الوصول إلى gokitch.com. حاول مرة أخرى بعد قليل.';

  @override
  String get contentNotFound =>
      'هذا العنصر لم يعد موجودًا على gokitch.com. اختر عنصرًا آخر.';

  @override
  String get findingTranslation => 'جارٍ البحث عن النسخة باللغة الأخرى…';

  @override
  String get translationLookupFailed =>
      'تعذّر البحث عن النسخة باللغة الأخرى تلقائيًا.';

  @override
  String get missingArabic =>
      'لم نجد نسخة عربية. سيفتح مستخدمو التطبيق بالعربية النسخة الإنجليزية.';

  @override
  String get missingEnglish =>
      'لم نجد نسخة إنجليزية. سيفتح مستخدمو التطبيق بالإنجليزية النسخة العربية.';

  @override
  String get findInArabic => 'ابحث عنها بالعربية';

  @override
  String get findInEnglish => 'ابحث عنها بالإنجليزية';

  @override
  String get changeSelection => 'تغيير';

  @override
  String contentId(String id) {
    return 'المعرّف $id';
  }

  @override
  String get taxonomyOccasion => 'مناسبة';

  @override
  String get taxonomyCourse => 'نوع الطبق';

  @override
  String get taxonomyCuisine => 'المطبخ';

  @override
  String get taxonomyDietary => 'نظام غذائي';

  @override
  String get taxonomyCookingMethod => 'طريقة الطهي';

  @override
  String get payloadTitle => 'ما يستلمه التطبيق';

  @override
  String get payloadSubtitle =>
      'البيانات المخصصة للإشعار. للتجربة، الصق هذه المفاتيح والقيم في Firebase Console.';

  @override
  String get payloadEmpty =>
      'لا توجد بيانات مخصصة، لذا يفتح التطبيق الشاشة الرئيسية.';

  @override
  String get payloadPickFirst => 'اختر عنصرًا لرؤية بياناته.';

  @override
  String get copyData => 'نسخ';

  @override
  String get dataCopied => 'تم النسخ';

  @override
  String get audienceAll => 'الجميع';

  @override
  String get audienceAndroid => 'Android';

  @override
  String get audienceIos => 'iPhone';

  @override
  String get audienceTitle => 'الجمهور والتوقيت';

  @override
  String get audienceSubtitle => 'من يستلمه، ومتى.';

  @override
  String get audienceAllHelp => 'كل من لديه تطبيق Kitch على Android وiPhone.';

  @override
  String get audienceAndroidHelp => 'هواتف Android فقط. تظهر الصورة هنا.';

  @override
  String get audienceIosHelp =>
      'أجهزة iPhone فقط. لا تعرض إشعارات iPhone الصورة.';

  @override
  String get timingTitle => 'متى';

  @override
  String get timingNow => 'الآن';

  @override
  String get timingSchedule => 'لاحقًا';

  @override
  String yourTimeZone(String offset) {
    return 'بتوقيتك ($offset)';
  }

  @override
  String get sendAtMissing => 'اختر تاريخًا ووقتًا.';

  @override
  String get sendAtTooSoon => 'اختر وقتًا بعد 5 دقائق على الأقل من الآن.';

  @override
  String get sendAtTooFar => 'اختر وقتًا خلال الأيام الستين القادمة.';

  @override
  String get messageTitle => 'العنوان والرسالة';

  @override
  String get messageSubtitle => 'ما يراه الناس على هواتفهم.';

  @override
  String get fieldTitle => 'العنوان';

  @override
  String get fieldTitleHint => 'مثال: وصفات جديدة هذا الأسبوع';

  @override
  String get fieldBody => 'الرسالة';

  @override
  String get fieldBodyHint => 'ماذا تريد أن تقول للناس؟';

  @override
  String get fieldImage => 'رابط الصورة (اختياري)';

  @override
  String get fieldImageHelp =>
      'رابط https لصورة JPG أو PNG. تظهر على Android فقط.';

  @override
  String get fieldRequired => 'مطلوب';

  @override
  String get fieldTooLong => 'طويل جدًا';

  @override
  String get titleLongWarning => 'تُقطع العناوين الطويلة على معظم الهواتف.';

  @override
  String get bodyLongWarning => 'تُقطع الرسائل الطويلة على شاشة القفل.';

  @override
  String get imageNotHttps => 'استخدم رابطًا يبدأ بـ ⁨https://⁩';

  @override
  String get imageTooLong => 'هذا الرابط طويل جدًا.';

  @override
  String get previewTitle => 'معاينة';

  @override
  String get previewTitlePlaceholder => 'عنوانك';

  @override
  String get previewBodyPlaceholder => 'تظهر رسالتك هنا.';

  @override
  String get previewNow => 'الآن';

  @override
  String get previewNoImageOnIos => 'لا تعرض أجهزة iPhone الصورة.';

  @override
  String get previewImageFailed => 'تعذّر تحميل الصورة';

  @override
  String get platformAndroid => 'Android';

  @override
  String get platformIos => 'iPhone';

  @override
  String get testModeBanner =>
      'وضع الاختبار: يتحقق Firebase من كل إشعار دون أن يسلّمه، فلا يصل شيء إلى الهواتف. يُفعَّل الإرسال الفعلي من إعدادات الخادم.';

  @override
  String get pushNotReadyBanner =>
      'الإرسال غير مُعدّ على الخادم بعد، فلا يمكن إرسال الإشعارات أو جدولتها. لا يزال بإمكانك كتابتها وحفظ القوالب.';

  @override
  String get composeLoadFailed =>
      'تعذّر تحميل الإشعار أو القالب. يمكنك البدء بنموذج فارغ.';

  @override
  String get problemsIntro => 'قبل الإرسال:';

  @override
  String get problemTarget => 'اختر ما يفتحه الإشعار.';

  @override
  String get problemTitle => 'أضف عنوانًا.';

  @override
  String get problemBody => 'اكتب الرسالة.';

  @override
  String get problemImage => 'صحّح رابط الصورة أو امسحه.';

  @override
  String get problemSendAt =>
      'اختر وقت إرسال بعد 5 دقائق على الأقل وخلال 60 يومًا.';

  @override
  String get sendNow => 'إرسال الآن';

  @override
  String get schedule => 'جدولة';

  @override
  String get sendTest => 'إرسال تجريبي';

  @override
  String get saveAsTemplate => 'حفظ كقالب';

  @override
  String get saveTemplate => 'حفظ القالب';

  @override
  String get cancel => 'إلغاء';

  @override
  String get save => 'حفظ';

  @override
  String get delete => 'حذف';

  @override
  String get remove => 'إزالة';

  @override
  String removeNamed(String name) {
    return 'إزالة $name';
  }

  @override
  String deleteNamed(String name) {
    return 'حذف $name';
  }

  @override
  String get memberRole => 'الدور';

  @override
  String memberRoleOf(String name) {
    return 'دور $name';
  }

  @override
  String get refresh => 'تحديث';

  @override
  String get loadMore => 'تحميل المزيد';

  @override
  String get seeAll => 'عرض الكل';

  @override
  String get seeDetails => 'عرض التفاصيل';

  @override
  String get confirmSendTitle => 'إرسال هذا الإشعار الآن؟';

  @override
  String get confirmScheduleTitle => 'جدولة هذا الإشعار؟';

  @override
  String get confirmLiveWarning =>
      'سيصل هذا إلى هواتف المستخدمين الحقيقيين، ولا يمكن استرجاعه بعد الإرسال.';

  @override
  String get confirmDryRunNote =>
      'وضع الاختبار: يتحقق Firebase من الإشعار دون أن يسلّمه. لن يظهر على أي هاتف.';

  @override
  String get summaryAudience => 'الجمهور';

  @override
  String get summaryOpens => 'يفتح';

  @override
  String get summaryWhen => 'الموعد';

  @override
  String get testSendTitle => 'إرسال تجريبي';

  @override
  String get testToDebugBuilds => 'نسخ التطوير من تطبيق Kitch';

  @override
  String get testToDebugBuildsHelp =>
      'يصل إلى كل هاتف يشغّل نسخة تطوير (موضوع kitch-testing).';

  @override
  String get testToDevice => 'جهاز واحد';

  @override
  String get testToDeviceHelp => 'الصق رمز FCM الخاص بالهاتف.';

  @override
  String get deviceTokenLabel => 'رمز FCM للجهاز';

  @override
  String get deviceTokenInvalid => 'لا يبدو هذا رمز FCM صالحًا.';

  @override
  String get testSentTopic => 'أُرسل الاختبار إلى نسخ التطوير.';

  @override
  String get testSentDevice => 'أُرسل الاختبار إلى الجهاز.';

  @override
  String get testSentDryRun =>
      'قبل Firebase الاختبار، لكن وضع الاختبار مفعّل، فلم يصل إلى أي هاتف.';

  @override
  String get saveTemplateTitle => 'حفظ كقالب';

  @override
  String get templateNameLabel => 'اسم القالب';

  @override
  String get templateNameHint => 'مثال: وصفات الأسبوع';

  @override
  String templateOverwrite(String name) {
    return 'استبدال «$name»';
  }

  @override
  String templateSaved(String name) {
    return 'حُفظ القالب «$name».';
  }

  @override
  String get resultSentTitle => 'تم الإرسال';

  @override
  String get resultSentBody =>
      'في طريقه إلى الهواتف. قد يستغرق الوصول بضع دقائق.';

  @override
  String get resultDryRunTitle => 'تم التحقق (وضع الاختبار)';

  @override
  String get resultDryRunBody =>
      'قبله Firebase، لكن وضع الاختبار مفعّل، فلم يصل إلى أي هاتف. تجده في السجل.';

  @override
  String get resultScheduledTitle => 'تمت الجدولة';

  @override
  String resultScheduledBody(String time) {
    return 'سيُرسل في $time. حتى ذلك الحين يمكنك إلغاؤه من صفحة المجدولة.';
  }

  @override
  String get resultFailedTitle => 'لم يُرسل';

  @override
  String get writeAnother => 'كتابة إشعار آخر';

  @override
  String get backToEditing => 'العودة إلى التحرير';

  @override
  String get statusScheduled => 'مجدول';

  @override
  String get statusSending => 'جارٍ الإرسال';

  @override
  String get statusSent => 'أُرسل';

  @override
  String get statusFailed => 'فشل';

  @override
  String get statusCancelled => 'أُلغي';

  @override
  String get testModeShort => 'وضع الاختبار';

  @override
  String sendsAt(String time) {
    return 'يُرسل $time';
  }

  @override
  String byPerson(String name) {
    return 'بواسطة $name';
  }

  @override
  String get errorDuplicateCampaign => 'سُجّل هذا الإشعار من قبل. راجع السجل.';

  @override
  String get errorRateLimited =>
      'أرسلت 20 إشعارًا خلال الساعة الأخيرة. انتظر قليلًا ثم حاول مجددًا.';

  @override
  String get errorPushNotConfigured => 'الإرسال غير مُعدّ على الخادم بعد.';

  @override
  String get errorPayloadTooLarge =>
      'الإشعار كبير جدًا. اختصر العنوان أو الرسالة.';

  @override
  String get errorTokenNotRegistered =>
      'رمز الجهاز هذا لم يعد مسجّلًا. احصل على رمز جديد من التطبيق.';

  @override
  String get errorPushFailed =>
      'لم يقبل Firebase الإشعار. حاول مجددًا بعد دقيقة.';

  @override
  String get errorNotScheduled => 'لم يعد مجدولًا: أُرسل أو أُلغي بالفعل.';

  @override
  String get errorCannotRemoveSelf => 'لا يمكنك إزالة نفسك.';

  @override
  String get errorCannotChangeSelf =>
      'لا يمكنك تغيير دورك بنفسك. اطلب ذلك من مسؤول آخر.';

  @override
  String get errorInterrupted =>
      'توقف الإرسال قبل حفظ النتيجة، فربما وصل الإشعار وربما لم يصل. راجع تقارير المراسلة في Firebase قبل إرساله مجددًا.';

  @override
  String get errorBootstrapAdmin =>
      'هذا المشرف محدد في إعدادات الخادم ولا يمكن تغييره هنا.';

  @override
  String get errorNotFound => 'لم يعد موجودًا.';

  @override
  String get errorInvalidRequest =>
      'هناك حقل غير صالح. راجع الحقول وحاول مجددًا.';

  @override
  String get historyIntro =>
      'كل الإشعارات التي أرسلها الفريق أو جدولها، الأحدث أولًا.';

  @override
  String get historyEmpty => 'لا توجد إشعارات بعد.';

  @override
  String get scheduledIntro => 'إشعارات تنتظر الإرسال، الأقرب أولًا.';

  @override
  String get scheduledEmpty => 'لا شيء مجدول.';

  @override
  String get cancelCampaign => 'إلغاء الإرسال';

  @override
  String get cancelCampaignTitle => 'إلغاء هذا الإشعار؟';

  @override
  String cancelCampaignBody(String title, String time) {
    return 'لن يُرسل «$title» في $time. لا يمكن التراجع عن ذلك، لكن يمكنك نسخه لاحقًا.';
  }

  @override
  String get keepScheduled => 'إبقاؤه';

  @override
  String get campaignCancelled => 'أُلغي ولن يُرسل.';

  @override
  String get backToHistory => 'السجل';

  @override
  String get duplicate => 'نسخ';

  @override
  String get detailCreated => 'أُنشئ في';

  @override
  String get detailCreatedBy => 'أنشأه';

  @override
  String get detailScheduledFor => 'موعد الإرسال';

  @override
  String get detailSentAt => 'أُرسل في';

  @override
  String get detailCancelledAt => 'أُلغي في';

  @override
  String get detailCancelledBy => 'ألغاه';

  @override
  String get detailMode => 'الوضع';

  @override
  String get detailMessageId => 'معرّف رسالة Firebase';

  @override
  String get detailReportsLabel => 'تصنيف تقارير Firebase';

  @override
  String get modeLive => 'مباشر: يصل إلى الهواتف';

  @override
  String get modeDryRun => 'وضع الاختبار: تم التحقق دون تسليم';

  @override
  String get templatesIntro => 'إشعارات محفوظة يبدأ منها الفريق.';

  @override
  String get templatesEmpty =>
      'لا توجد قوالب بعد. احفظ واحدًا من صفحة إشعار جديد.';

  @override
  String get templateNoText => 'بلا عنوان بعد';

  @override
  String get useTemplate => 'استخدام';

  @override
  String updatedBy(String name, String time) {
    return '$name، $time';
  }

  @override
  String get deleteTemplateTitle => 'حذف هذا القالب؟';

  @override
  String deleteTemplateBody(String name) {
    return 'سيُحذف «$name» لكل أعضاء الفريق.';
  }

  @override
  String get templateDeleted => 'حُذف القالب.';

  @override
  String get teamIntro =>
      'من يمكنه تسجيل الدخول إلى Kitch Notify. هذه الصفحة للمشرفين فقط.';

  @override
  String get addMemberTitle => 'إضافة عضو';

  @override
  String get addMemberHelp =>
      'يسجّل الدخول بحساب Google هذا. يرسل المرسِل الإشعارات، ويدير المشرف هذه القائمة أيضًا.';

  @override
  String get memberEmail => 'بريد حساب Google';

  @override
  String get memberEmailInvalid => 'أدخل عنوان بريد إلكتروني.';

  @override
  String get memberNameOptional => 'الاسم (اختياري)';

  @override
  String get addMember => 'إضافة';

  @override
  String get memberSaved => 'تم الحفظ. يمكنه تسجيل الدخول الآن.';

  @override
  String get memberRoleChanged => 'تغيّر الدور.';

  @override
  String get memberRemoved => 'أُزيل من الفريق.';

  @override
  String memberYou(String name) {
    return '$name (أنت)';
  }

  @override
  String get memberBootstrap => 'مشرف من إعدادات الخادم، ولا يمكن تغييره هنا.';

  @override
  String get removeMemberTitle => 'إزالة من الفريق؟';

  @override
  String removeMemberBody(String email) {
    return 'لن يتمكن $email من تسجيل الدخول بعد الآن.';
  }

  @override
  String get statSentThisWeek => 'أُرسلت خلال آخر 7 أيام';

  @override
  String get statScheduled => 'مجدولة';

  @override
  String get statNext => 'التالي في الإرسال';

  @override
  String get statNothingScheduled => 'لا شيء مجدول';

  @override
  String get overviewRecentTitle => 'أحدث الإشعارات';

  @override
  String get overviewTemplatesTitle => 'القوالب';

  @override
  String get overviewTemplatesBody =>
      'ابدأ من إشعار محفوظ بدلًا من إشعار فارغ.';
}
