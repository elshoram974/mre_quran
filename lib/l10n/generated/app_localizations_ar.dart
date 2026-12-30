// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Arabic (`ar`).
class AppLocalizationsAr extends AppLocalizations {
  AppLocalizationsAr([String locale = 'ar']) : super(locale);

  @override
  String get appTitle => 'مصحفي';

  @override
  String get reader => 'المصحف';

  @override
  String get prayerTab => 'الأذان';

  @override
  String get listenTab => 'استماع';

  @override
  String get bookmarks => 'العلامات';

  @override
  String get settings => 'الإعدادات';

  @override
  String get search => 'بحث';

  @override
  String get noBookmarksTitle => 'لا توجد علامات بعد';

  @override
  String get noBookmarksBody =>
      'اضغط مطولًا على أي آية في المصحف لإضافة علامة.';

  @override
  String get appearance => 'المظهر';

  @override
  String get theme => 'السمة';

  @override
  String get themeSystem => 'حسب الجهاز';

  @override
  String get themeLight => 'كريمي';

  @override
  String get themeDark => 'كحلي';

  @override
  String get themeSepia => 'ورقي';

  @override
  String get themeWhite => 'أبيض';

  @override
  String get themeGreen => 'أخضر';

  @override
  String get themeBlack => 'أسود';

  @override
  String get pageTheme => 'لون الصفحة';

  @override
  String get accentColor => 'اللون المميّز';

  @override
  String get accentColorHint => 'لأرقام الآيات والتظليل والأزرار';

  @override
  String get accentGold => 'ذهبي';

  @override
  String get accentEmerald => 'زمردي';

  @override
  String get accentTeal => 'فيروزي';

  @override
  String get accentBlue => 'أزرق';

  @override
  String get accentIndigo => 'نيلي';

  @override
  String get accentRose => 'وردي';

  @override
  String get accentCrimson => 'قرمزي';

  @override
  String get accentBrown => 'بني';

  @override
  String get language => 'اللغة';

  @override
  String get languageArabic => 'العربية';

  @override
  String get languageEnglish => 'English';

  @override
  String get reduceMotion => 'تقليل الحركة';

  @override
  String get reduceMotionDescription => 'استخدم أقل قدر من الحركة في الواجهة.';

  @override
  String get arabicDigits => 'الأرقام العربية';

  @override
  String get arabicDigitsDescription =>
      'اعرض الأرقام العربية حيث تظهر العربية، في التطبيق وأدواته. الإنجليزية تُكتب دائمًا بالأرقام الغربية.';

  @override
  String get privacy => 'الخصوصية';

  @override
  String get privacyPolicy => 'سياسة الخصوصية';

  @override
  String get privacyPolicyDescription => 'ما يحفظه التطبيق، وما يرسله، ولماذا';

  @override
  String get crashReports => 'تقارير الأعطال';

  @override
  String get crashReportsDescription =>
      'تُرسَل تقارير أعطال تقنية لا تحتوي على بياناتك الشخصية، لنصلح الأخطاء بسرعة. يمكنك إيقافها.';

  @override
  String get pushAnnouncements => 'إشعارات أخبار التطبيق';

  @override
  String get pushAnnouncementsDescription =>
      'رسائل قليلة عن التطبيق والمناسبات، ولا تغيّر تنبيهات الصلاة والأذكار. تظهر فقط إذا كانت الإشعارات مسموحة.';

  @override
  String get pushChannelName => 'أخبار التطبيق';

  @override
  String get retry => 'إعادة المحاولة';

  @override
  String get settingsLoadError => 'تعذّر تحميل الإعدادات. حاول مرة أخرى.';

  @override
  String get contactUs => 'تواصل معنا';

  @override
  String get contactWhatsApp => 'واتساب';

  @override
  String get contactEmail => 'البريد الإلكتروني';

  @override
  String get contactFailed => 'لا يوجد على جهازك ما يفتح هذا.';

  @override
  String appVersion(String app, String version) {
    return '$app · الإصدار $version';
  }

  @override
  String get hintNever => 'لا تذكرني مرة أخرى';

  @override
  String get hintLater => 'لاحقًا';

  @override
  String get hintPermissionsTitle => 'سنطلب إذنين';

  @override
  String get hintPermissionsBody =>
      'لننبّهك بالأذان نحتاج إذن الإشعارات، ولحساب المواقيت نحتاج موقعك. يمكنك اختيار موقع تقريبي أو دقيق، أو تحديده على الخريطة. تُحسب المواقيت على جهازك.';

  @override
  String get hintPermissionsAction => 'متابعة';

  @override
  String get notificationsOffNote =>
      'الإشعارات مغلقة لهذا التطبيق، فلن يصلك ما فعّلته.';

  @override
  String get notificationsAllow => 'السماح بالإشعارات';

  @override
  String get notificationsOpenSettings => 'فتح إعدادات التطبيق';

  @override
  String get hintAlertsTitle => 'تنبيه وقت الصلاة';

  @override
  String get hintAlertsBody =>
      'لننبّهك بالأذان عند كل صلاة نحتاج إذن الإشعارات. ويمكنك إيقاف أي صلاة من الجرس بجانبها.';

  @override
  String get hintAlertsAction => 'تفعيل التنبيهات';

  @override
  String get hintTryAdhanTitle => 'جرّب الأذان الآن';

  @override
  String get hintTryAdhanBody =>
      'اسمع التنبيه كما سيأتي وقت الصلاة، وتأكد أن الصوت مسموع، قبل أول صلاة.';

  @override
  String get hintTryAdhanAction => 'جرّب الآن';

  @override
  String get hintWidgetsTitle => 'المواقيت على شاشتك الرئيسية';

  @override
  String get hintWidgetsBody =>
      'ضع مواقيت الصلاة أو المسبحة أو ذكرًا على شاشتك الرئيسية، لتراها دون أن تفتح التطبيق.';

  @override
  String get hintWidgetsAction => 'اختر أداة';

  @override
  String get hintWidgetsManual =>
      'اضغط مطولًا على الشاشة الرئيسية، ثم «الأدوات»، وابحث عن «مصحفي».';

  @override
  String get widgetsTitle => 'أدوات الشاشة الرئيسية';

  @override
  String get widgetsIntro =>
      'اعرض مواقيت الصلاة، وعُدّ تسبيحك، وتابع الأذكار من الشاشة الرئيسية.';

  @override
  String get widgetsPreviewHint =>
      'المعاينات تعرض التصميم الافتراضي. اختياراتك تُطبّق على الأدوات في الشاشة الرئيسية.';

  @override
  String get widgetAppearance => 'ألوان الأدوات';

  @override
  String get widgetDefaultStyle => 'ألوان كل أداة الأصلية';

  @override
  String get widgetStyleSaveFailed => 'تعذّر حفظ لون الأداة. حاول مرة أخرى.';

  @override
  String get widgetSizeSmall => 'أصغر مقاس على أندرويد: خليتان عرضًا وصف واحد.';

  @override
  String get widgetSizeTall =>
      'المقاس المقترح على أندرويد: خليتان عرضًا وصفان؛ ويمكن تغيير حجمه.';

  @override
  String get widgetSizeWide => 'أصغر مقاس على أندرويد: ثلاث خلايا عرضًا وصفان.';

  @override
  String get widgetIosTasbihHint => 'العد من الأداة يتطلب iOS 17 أو أحدث.';

  @override
  String get widgetsAdd => 'إضافة';

  @override
  String get widgetsAddAsked =>
      'أكّد الإضافة في النافذة التي تظهر لتوضع الأداة على شاشتك.';

  @override
  String get widgetsStepsIos =>
      'لإضافة أداة: اضغط مطولًا على مكان فارغ في الشاشة الرئيسية، ثم «+» في الأعلى، وابحث عن «مصحفي»، واختر الأداة ومقاسها، ثم «إضافة أداة».';

  @override
  String get widgetPrayerCard => 'بطاقة الصلاة';

  @override
  String get widgetPrayerCardDescription =>
      'الصلاة القادمة والوقت المتبقي، وصلوات اليوم والشروق والتاريخ.';

  @override
  String get widgetNextPrayer => 'الصلاة القادمة';

  @override
  String get widgetNextPrayerDescription =>
      'الصلاة القادمة ووقتها والمدة المتبقية عليها.';

  @override
  String get widgetPrayerSchedule => 'مواقيت اليوم';

  @override
  String get widgetPrayerScheduleDescription =>
      'صلوات اليوم والشروق والوقت المتبقي للصلاة القادمة. عند تصغير الأداة تظهر الصلوات القادمة. لو احتاج الوقت تحديثًا، اضغط للتحديث ثم اضغط لفتح المواقيت.';

  @override
  String get widgetScheduleSettings => 'إعدادات أداة المواقيت';

  @override
  String get widgetScheduleSettingsHint =>
      'تُطبّق على كل نسخ أداة مواقيت اليوم. يتكيّف المحتوى مع المساحة.';

  @override
  String get widgetScheduleLayout => 'المواقيت المعروضة';

  @override
  String get widgetScheduleAll => 'الجدول الكامل';

  @override
  String get widgetScheduleUpcoming => 'الصلوات الثلاث القادمة';

  @override
  String get widgetScheduleSunrise => 'إظهار الشروق';

  @override
  String get widgetScheduleSunriseHint =>
      'يظهر الشروق في جدول مواقيت اليوم الكامل.';

  @override
  String get widgetScheduleDate => 'إظهار التاريخ الميلادي والهجري';

  @override
  String get widgetScheduleCountdown => 'الوقت المتبقي للصلاة القادمة';

  @override
  String get widgetScheduleLargeText => 'خط أكبر';

  @override
  String get widgetScheduleLargeTextHint =>
      'قد تظهر صلوات أقل عندما لا تكفي المساحة.';

  @override
  String get widgetScheduleSaveFailed =>
      'تعذر حفظ إعدادات الأداة. حاول مرة أخرى.';

  @override
  String get widgetPreviewAdhkarTitle => 'أذكار الصباح';

  @override
  String get widgetsGeneral => 'إعدادات عامة لكل الأدوات';

  @override
  String get widgetsEach => 'كل أداة وإعداداتها';

  @override
  String get widgetLanguage => 'لغة الأدوات';

  @override
  String get widgetLanguageSameAsApp => 'مثل لغة التطبيق';

  @override
  String get widgetLanguageHint =>
      'تؤثر على كلام الأدوات وتواريخها وساعتها، وتُحدَّث على الشاشة الرئيسية فورًا.';

  @override
  String get widgetTasbih => 'المسبحة';

  @override
  String get widgetTasbihReset => 'تصفير';

  @override
  String get widgetTasbihCount => 'أضف واحدة إلى عدّاد المسبحة';

  @override
  String get widgetTasbihDescription =>
      'اضغط على الرقم لإضافة تسبيحة، وعلى زر التصفير للبدء من جديد.';

  @override
  String get widgetDhikr => 'ذكر مقترح';

  @override
  String get widgetDhikrDescription =>
      'قائمة أذكار مقترحة وتقدمك فيها؛ اضغط لفتحها.';

  @override
  String get printedReminderTitle => 'المصحف المطبوع يُحفظ صفحة بصفحة';

  @override
  String printedReminderBody(String name, String size) {
    return 'كل صفحة تفتحها والإنترنت متصل تُحفظ على هاتفك، وتفتح بعد ذلك دون إنترنت. أما الصفحة التي لم تُحفظ فلا تظهر مطبوعة دون إنترنت، ويحلّ محلها المصحف المكتوب. نزّل رواية $name كاملة ($size م.ب) لتبقى مطبوعة دائمًا.';
  }

  @override
  String printedReminderBodyOther(String name, String size) {
    return 'كل صفحة تفتحها والإنترنت متصل تُحفظ على هاتفك، وتفتح بعد ذلك دون إنترنت. أما الصفحة التي لم تُحفظ فلا تظهر دون إنترنت. نزّل رواية $name كاملة ($size م.ب) لتفتح كلها في أي وقت.';
  }

  @override
  String get printedReminderNoInternet =>
      'لا يوجد إنترنت الآن: اضغط «تنزيل الرواية»، وسيُحفظ طلبك وتتم إعادة المحاولة عند توفر الإنترنت.';

  @override
  String get packQueued =>
      'لا يوجد إنترنت الآن. طلبك محفوظ، وستتم إعادة المحاولة عند توفر الإنترنت.';

  @override
  String get packWaitingState => 'طلبك محفوظ · في انتظار الإنترنت';

  @override
  String get printedVsTyped =>
      'المصحف المطبوع مثل المصحف الحقيقي. أما المكتوب فسطوره ليست كسطور المصحف، ونهاية كل صفحة فيه لا تصل إلى آخر عرض الصفحة.';

  @override
  String get printedDownload => 'تنزيل الرواية';

  @override
  String get printedWarningTitle => 'دون التنزيل لن يعمل المصحف كله';

  @override
  String get printedWarningBody =>
      'لن تظهر مطبوعة دون إنترنت إلا الصفحات التي فتحتها والإنترنت متصل، وعند غيرها ينقلب المصحف إلى المكتوب ما لم تنزّل الرواية.';

  @override
  String get printedWarningBodyOther =>
      'لن تظهر دون إنترنت إلا الصفحات التي فتحتها والإنترنت متصل، وغيرها لا يظهر حتى يعود الإنترنت ما لم تنزّل الرواية.';

  @override
  String get printedWarningContinue => 'المتابعة دون تنزيل';

  @override
  String get licencesTitle => 'التراخيص والمصادر';

  @override
  String get licencesTileHint => 'من أين جاء كل نص وصفحة وصوت وخط، وبأي ترخيص';

  @override
  String get licencesLegend =>
      'يبيّن الوسم الرخصة المفتوحة للمصدر باسمها، أو «بشروط الناشر» لما يتيحه ناشره للاستخدام الرقمي مع ذكره.';

  @override
  String get licenceOpen => 'رخصة مفتوحة';

  @override
  String get licencePublisher => 'بشروط الناشر';

  @override
  String get licencePublicDomain => 'ملك عام';

  @override
  String get creditsLibraries => 'تراخيص المكتبات البرمجية';

  @override
  String get creditsIcons =>
      'الأيقونات: Material Icons من Google (رخصة Apache 2.0). أيقونة التطبيق ونجمة شاشة البدء من تصميم التطبيق نفسه.';

  @override
  String get creditsPrayer =>
      'تُحسب المواقيت على جهازك بمكتبة adhan (رخصة MIT)، والتاريخ الهجري بمكتبة hijri (رخصة BSD). البحث عن الأماكن من Google Maps حيث تعمل، ومن بيانات OpenStreetMap (© المساهمون في OpenStreetMap، رخصة ODbL) عبر Photon من komoot. ويُسمّى المكان من Google Maps ومن Nominatim التابعة لـ OpenStreetMap، وبخدمة نظام جهازك إن تعذّر الاثنان. والخريطة من Google Maps، أو من OpenStreetMap حيث لا تعمل خرائط Google. والمساجد القريبة من OpenStreetMap، ومن Google Maps أيضًا حيث تتوفر. لا يُرسل موقعك إلى أي خادم لنا.';

  @override
  String get creditsMagneticModel =>
      'الشمال الحقيقي في بوصلة القبلة من النموذج المغناطيسي العالمي 2025 (World Magnetic Model)، من إعداد المراكز الوطنية للمعلومات البيئية التابعة لـ NOAA الأمريكية وهيئة المسح الجيولوجي البريطانية، https://www.ncei.noaa.gov/products/world-magnetic-model. معاملاته مضمَّنة كما نُشرت ويُتحقق منها بالبصمة. وهي من مواد حكومة الولايات المتحدة، ملك عام لا تخضع لحماية حقوق النشر.';

  @override
  String creditsAudioVoicePlain(String title, String credit, String source) {
    return '$title: $credit. المصدر: $source.';
  }

  @override
  String creditsAudioVoice(
    String title,
    String credit,
    String source,
    String license,
  ) {
    return '$title: $credit. المصدر: $source. الترخيص: $license.';
  }

  @override
  String get creditsAudioDuaShaarawy =>
      'الدعاء بعد الأذان بصوت الشيخ محمد متولي الشعراوي: archive.org (أدعية الشيخ الشعراوي، الملف الأول).';

  @override
  String get creditsAudioIntro =>
      'أُخذت التسجيلات من أرشيف الإنترنت (archive.org) ومن مستودع abodehq/Athan-MP3 على GitHub، ونُظّفت (حذف السكوت وضبط الصوت) دون تغيير القراءة.';

  @override
  String get creditsAudioFailed => 'تعذّرت قراءة قائمة التسجيلات.';

  @override
  String get creditsRiwayat =>
      'نصوص روايات ورش وقالون والدوري وشعبة وخطوطها: مجمع الملك فهد لطباعة المصحف الشريف (ملفات المطوّرين، https://qurancomplex.gov.sa)، الإصدار 2.1 لورش وقالون و2.0 للدوري وشعبة. الملفات مضمّنة كما هي دون تعديل، ويُتحقق منها بالبصمة. يتيحها المجمع للاستخدام الرقمي مع ذكر المصدر، وجميع الحقوق محفوظة له.';

  @override
  String get sourcesDesign => 'الخطوط والأيقونات';

  @override
  String get sourcesPrayer => 'مواقيت الصلاة والقبلة';

  @override
  String get sourcesAudio => 'أصوات الأذان والدعاء';

  @override
  String get sourcesRecitation => 'التلاوات';

  @override
  String get creditsRecitation =>
      'تلاوات حفص وورش: EveryAyah (everyayah.com)، تسجيل لكل آية. تلاوات شعبة وقالون والدوري: mp3quran.net (https://mp3quran.net)، تسجيل لكل سورة مع وقت بداية كل آية، وقد ضبطه التطبيق على وقفات التلاوة دون تغيير الصوت.';

  @override
  String get creditsVideoFonts =>
      'خطوط الكتابة على الفيديو: Cairo وAmiri وReem Kufi وAref Ruqaa وLalezar وMarhey وEl Messiri وRakkas وLateef، من Google Fonts.';

  @override
  String get creditsVideo =>
      'فيديو الآيات: توقيت الكلمات من مشروع quran-align (رخصة CC BY 4.0، بعد تعديل صيغته). المشاهد وأصوات الطبيعة: خدمة المتنزهات الوطنية الأمريكية (National Park Service)، ملكية عامة.';

  @override
  String get sourcesAdhkar => 'الأذكار والأدعية';

  @override
  String get sourcesMushaf => 'المصحف المطبوع والروايات';

  @override
  String get sourcesQuran => 'القرآن الكريم';

  @override
  String get sourcesIntro =>
      'كل ما في التطبيق من نصوص وخطوط وصفحات وأصوات، ومن أين جاء. يُتحقق من كل ملف ببصمته قبل استخدامه.';

  @override
  String get creditsTanzil =>
      'نص القرآن وبيانات الفهرس (السور والأجزاء وبدايات الصفحات): مشروع تنزيل، رخصة CC BY 3.0، https://tanzil.net. الملفات مضمَّنة دون تعديل ومعها إشعار حقوقها، ويُتحقق منها بالبصمة.';

  @override
  String get creditsImages =>
      'صفحات المصحف المطبوع: رسومها من النسخة الرقمية لمصحف المدينة النبوية (حفص، 1441هـ) لمجمع الملك فهد لطباعة المصحف الشريف، https://qurancomplex.gov.sa، وجميع حقوقها محفوظة للمجمع. الصيغة المتجهة ومواضع الآيات: مشروع Quran.ws ‏(quran-svg)، رخصة CC BY 4.0، https://quran.ws. قورنت كل صفحة بملف المجمع الأصلي، وحُفظت ملفات المجمع المصدرية معها في https://github.com/elshoram974/mre_quran_mushaf. تُنزَّل الصفحات عند الحاجة، ويُتحقق من كل ملف بالمجموع الاختباري قبل عرضه.';

  @override
  String get done => 'تم';

  @override
  String get exitTitle => 'إغلاق التطبيق؟';

  @override
  String get exitBody => 'مكانك في المصحف وتقدّمك في الأذكار محفوظان.';

  @override
  String get exitStay => 'البقاء';

  @override
  String get exitClose => 'إغلاق';

  @override
  String get back => 'رجوع';

  @override
  String get loading => 'جارٍ التحميل…';

  @override
  String get searchOptions => 'ابحث في الخيارات';

  @override
  String get noResults => 'لا توجد نتائج';

  @override
  String get selectOption => 'اختيار';

  @override
  String get tools => 'أدوات';

  @override
  String get toolsPrayer => 'دليل الصلاة';

  @override
  String get toolsAdhkar => 'الأذكار';

  @override
  String get toolsDuas => 'الأدعية';

  @override
  String get toolsSearchHint => 'ابحث في الأذكار والأدعية والصلاة';

  @override
  String get toolsSearchPrompt =>
      'اكتب اسمًا، أو كلمات من ذكر أو دعاء أو من شرح الصلاة.';

  @override
  String get adhkarSuggested => 'المقترح الآن';

  @override
  String get adhkarSearchHint => 'ابحث في الأذكار بالاسم أو بالنص';

  @override
  String get adhkarSearchPrompt => 'اكتب اسمًا مثل «النوم» أو كلمات من الذكر.';

  @override
  String get duasSearchHint => 'ابحث في الأدعية بالاسم أو بالنص';

  @override
  String get duasSearchPrompt => 'اكتب اسمًا مثل «السفر» أو كلمات من الدعاء.';

  @override
  String get adhkarFavorites => 'المفضلة';

  @override
  String get adhkarSections => 'الأقسام';

  @override
  String get adhkarFavoriteEntries => 'أذكار وأدعية مفضلة';

  @override
  String adhkarFavoriteCount(int count, String number) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$number من الأذكار والأدعية',
      few: '$number أذكار وأدعية',
      two: 'اثنان',
      one: 'ذكر أو دعاء واحد',
    );
    return '$_temp0';
  }

  @override
  String get adhkarFavoriteNone => 'لا مفضلة بعد';

  @override
  String get adhkarFavoriteNoneHint =>
      'اضغط النجمة عند أي ذكر أو دعاء ليظهر هنا.';

  @override
  String get adhkarFavoriteAdd => 'أضِف إلى المفضلة';

  @override
  String get adhkarFavoriteRemove => 'أزِل من المفضلة';

  @override
  String adhkarListCount(int count, String formatted) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$formatted قائمة',
      many: '$formatted قائمة',
      few: '$formatted قوائم',
      two: 'قائمتان',
      one: 'قائمة واحدة',
    );
    return '$_temp0';
  }

  @override
  String get weeklyReminders => 'تذكيرات أسبوعية';

  @override
  String weeklyReminderWhen(String day, String time) {
    return 'كل $day · $time';
  }

  @override
  String get adhkarPrayerSection => 'بعد كل صلاة';

  @override
  String get adhkarPrayerSwitch => 'ذكّرني بعد كل صلاة';

  @override
  String get adhkarPrayerSwitchHint =>
      'تُحسب مواقيت الصلاة على هاتفك من مكانك المحفوظ.';

  @override
  String get adhkarPrayerMethod => 'طريقة الحساب';

  @override
  String get adhkarPrayerAfter => 'التذكير بعد الصلاة';

  @override
  String get adhkarPrayerAfterAuto => 'بعد الإقامة والصلاة تقريبًا';

  @override
  String get adhkarPrayerAfterAutoHint =>
      'تُحسب الإقامة التي ضبطتها، وإلا فمتوسط المساجد، مع مدة الصلاة. اختر عددًا من الدقائق لتضبطه بنفسك.';

  @override
  String adhkarPrayerAfterAutoRow(String minutes) {
    return 'بعد الأذان بنحو $minutes دقيقة';
  }

  @override
  String adhkarPrayerMinutes(String minutes) {
    return '$minutes دقيقة';
  }

  @override
  String reminderDelayMinutes(int count, String number) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$number دقيقة',
      few: '$number دقائق',
      two: 'دقيقتين',
      one: 'دقيقة',
    );
    return '$_temp0';
  }

  @override
  String reminderAtPrayer(String prayer) {
    return 'عند $prayer';
  }

  @override
  String reminderAfterPrayer(String prayer, String delay) {
    return 'بعد $prayer بـ $delay';
  }

  @override
  String reminderBeforePrayer(String prayer, String delay) {
    return 'قبل $prayer بـ $delay';
  }

  @override
  String reminderTimingDefault(String timing) {
    return '$timing · الافتراضي';
  }

  @override
  String get reminderOffsetAt => 'عند الصلاة';

  @override
  String reminderOffsetAfter(String delay) {
    return 'بعد $delay';
  }

  @override
  String reminderOffsetBefore(String delay) {
    return 'قبل $delay';
  }

  @override
  String get reminderModeLabel => 'وقت التذكير';

  @override
  String get reminderModePrayer => 'مرتبط بصلاة';

  @override
  String get reminderModeFixed => 'في وقت ثابت';

  @override
  String get reminderPrayerLabel => 'الصلاة';

  @override
  String get reminderOffsetLabel => 'المدة من الصلاة';

  @override
  String get adhkarLocationDenied =>
      'الموقع متوقف لهذا التطبيق فلا يمكن حساب مواقيت الصلاة. اسمح به من إعدادات الجهاز.';

  @override
  String get adhkarPrayerReminderTitle => 'حان وقت أذكار بعد الصلاة';

  @override
  String adhkarPrayerReminderBody(String prayer) {
    return 'بعد صلاة $prayer. اضغط للقراءة.';
  }

  @override
  String get prayerFajr => 'الفجر';

  @override
  String get prayerDhuhr => 'الظهر';

  @override
  String get prayerAsr => 'العصر';

  @override
  String get prayerMaghrib => 'المغرب';

  @override
  String get prayerIsha => 'العشاء';

  @override
  String get methodEgyptian => 'الهيئة المصرية العامة للمساحة';

  @override
  String get methodMuslimWorldLeague => 'رابطة العالم الإسلامي';

  @override
  String get methodUmmAlQura => 'أم القرى، مكة المكرمة';

  @override
  String get methodKarachi => 'جامعة العلوم الإسلامية، كراتشي';

  @override
  String get methodNorthAmerica => 'الجمعية الإسلامية لأمريكا الشمالية';

  @override
  String get methodDubai => 'دبي';

  @override
  String get methodKuwait => 'الكويت';

  @override
  String get methodQatar => 'قطر';

  @override
  String get methodTurkey => 'تركيا (الديانة)';

  @override
  String get methodSingapore => 'سنغافورة';

  @override
  String get prayerTimesTitle => 'مواقيت الصلاة';

  @override
  String get prayerCalendarTitle => 'تقويم الصلاة';

  @override
  String get prayerCalendarTileSubtitle => 'مواقيت كل يوم في الشهر الهجري';

  @override
  String get calendarToday => 'اليوم';

  @override
  String get calendarPreviousMonth => 'الشهر السابق';

  @override
  String get calendarNextMonth => 'الشهر التالي';

  @override
  String get calendarGoTo => 'انتقل لتاريخ';

  @override
  String get calendarHijri => 'هجري';

  @override
  String get calendarGregorian => 'ميلادي';

  @override
  String get calendarMonth => 'الشهر';

  @override
  String get calendarYear => 'السنة';

  @override
  String get calendarShowDay => 'اعرض مواقيت هذا اليوم';

  @override
  String get calendarChosen => 'المختار';

  @override
  String get prayerSunrise => 'الشروق';

  @override
  String get prayerNext => 'الصلاة القادمة';

  @override
  String get prayerTimeLeft => 'متبقٍ';

  @override
  String get prayerFajrEnds => 'ينتهي وقت الفجر';

  @override
  String prayerThenIn(String prayer, String left, String time) {
    return '$prayer بعد $left ($time)';
  }

  @override
  String prayerMidnightIn(String left, String time) {
    return 'منتصف الليل بعد $left ($time)';
  }

  @override
  String prayerLastThirdIn(String left, String time) {
    return 'الثلث الأخير من الليل بعد $left ($time)';
  }

  @override
  String prayerMidnightPassed(String time) {
    return 'انتصف الليل في $time';
  }

  @override
  String prayerLastThirdBegun(String time) {
    return 'بدأ الثلث الأخير من الليل في $time، ويمتد إلى الفجر';
  }

  @override
  String prayerIn(String duration) {
    return 'بعد $duration';
  }

  @override
  String prayerDuration(String hours, String minutes) {
    return '$hours س $minutes د';
  }

  @override
  String prayerDurationMinutes(String minutes) {
    return '$minutes د';
  }

  @override
  String get qiblaNoPlaceTitle => 'اعرف اتجاه القبلة';

  @override
  String get qiblaNoPlaceBody =>
      'استخدم موقعك، أو حدده على الخريطة، ليظهر اتجاه القبلة من مكانك. يُحسب على هاتفك.';

  @override
  String get calendarNoPlaceTitle => 'تقويم الصلاة';

  @override
  String get calendarNoPlaceBody =>
      'استخدم موقعك، أو حدده على الخريطة، لتظهر مواقيت كل يوم في الشهر.';

  @override
  String get prayerNoPlaceTitle => 'اعرف مواقيت الصلاة';

  @override
  String get prayerNoPlaceBody =>
      'اختر موقعك التقريبي أو الدقيق، أو حدده على الخريطة. تُحسب المواقيت على هاتفك.';

  @override
  String get prayerLoadError => 'تعذّر تحميل مواقيت الصلاة.';

  @override
  String get prayerLoadErrorBody => 'حدث خطأ أثناء قراءتها. حاول مرة أخرى.';

  @override
  String get prayerLocate => 'استخدم موقعي';

  @override
  String get prayerUpdateLocation => 'حدّث موقعي';

  @override
  String get prayerLocating => 'جارٍ تحديد موقعك…';

  @override
  String get prayerChooseMap => 'اختر موقعًا من الخريطة';

  @override
  String get prayerChooseMapHint =>
      'حدّد مكان مواقيت الصلاة والأذان على الخريطة';

  @override
  String get prayerMapTitle => 'اختر موقعك';

  @override
  String get prayerMapHint => 'حرّك الخريطة حتى يشير رأس العلامة إلى مكانك';

  @override
  String get prayerMapNameFailed =>
      'تعذّرت معرفة اسم المكان، ويمكنك استخدام هذه النقطة.';

  @override
  String get prayerMapOnline => 'الخريطة والبحث يحتاجان إلى الإنترنت.';

  @override
  String get prayerMapNoPlace => 'لم تختر مكانًا بعد';

  @override
  String get prayerMapNaming => 'جارٍ معرفة اسم المكان…';

  @override
  String get prayerMapCurrentLocation => 'استخدم موقعي الحالي';

  @override
  String get prayerMapSearchHint => 'ابحث عن مدينة أو عنوان';

  @override
  String get prayerMapSearch => 'ابحث عن المكان';

  @override
  String get prayerMapNoResults => 'لم نجد مكانًا بهذا الاسم.';

  @override
  String get placeSearching => 'جارٍ البحث…';

  @override
  String get placeSearchFailed => 'تعذّر البحث. تحقق من اتصالك بالإنترنت.';

  @override
  String get mapCreditTooltip => 'عن بيانات الخريطة';

  @override
  String get mapZoomIn => 'تكبير الخريطة';

  @override
  String get mapZoomOut => 'تصغير الخريطة';

  @override
  String get prayerLocationUnavailable =>
      'تعذّر تحديد موقعك. تأكد من تشغيل الموقع ومنح الإذن، أو اختر مكانك على الخريطة.';

  @override
  String get prayerMapSave => 'استخدم هذا الموقع';

  @override
  String get prayerMapSaving => 'جارٍ الحفظ…';

  @override
  String get locationOffMessage => 'الموقع مقفول على هاتفك. شغّله ثم ارجع هنا.';

  @override
  String get locationOffAction => 'تشغيل الموقع';

  @override
  String get locationDeniedMessage =>
      'لازم تسمح للتطبيق بمعرفة مكانك. اضغط الزر مرة أخرى واختر «السماح».';

  @override
  String get locationBlockedMessage =>
      'إذن الموقع مقفول للتطبيق. افتح الإعدادات واسمح به.';

  @override
  String get locationBlockedAction => 'فتح الإعدادات';

  @override
  String get locationNoFixMessage =>
      'لم يستطع هاتفك تحديد مكانك الآن. حاول مرة أخرى في مكان مكشوف أو قرب نافذة، أو اختر مكانك من الخريطة.';

  @override
  String prayerPlaceLine(String latitude, String longitude) {
    return 'الإحداثيات: $latitude، $longitude';
  }

  @override
  String prayerEstimatedNotice(String latitude) {
    return 'لا تشرق الشمس ولا تغرب في مكانك اليوم، فتُحسب هذه المواقيت على خط العرض $latitude مع خط طولك.';
  }

  @override
  String get prayerMethodAuto => 'تلقائي حسب مكانك';

  @override
  String prayerMethodAutoWith(String method) {
    return 'تلقائي: $method';
  }

  @override
  String get prayerAlertsAll => 'تنبيه للصلوات الخمس';

  @override
  String get prayerAlertsHint =>
      'إشعار عند دخول الوقت. إذا فعّلت إعدادات الأذان فسيُشغَّل الأذان تلقائيًا، وإلا فبصوت إشعارات هاتفك.';

  @override
  String prayerAlertOnFor(String prayer) {
    return 'تنبيه $prayer مفعّل';
  }

  @override
  String prayerAlertOffFor(String prayer) {
    return 'تنبيه $prayer متوقف';
  }

  @override
  String get prayerExactNote =>
      'قد يؤخّر أندرويد التنبيه، وقد يطول التأخير، ما لم يُسمح بالمنبّهات الدقيقة.';

  @override
  String get prayerExactAllow => 'السماح بالتوقيت الدقيق';

  @override
  String prayerAlertTitle(String prayer) {
    return 'حان وقت صلاة $prayer';
  }

  @override
  String get prayerAlertBody => 'اضغط لعرض مواقيت الصلاة.';

  @override
  String get prayerHadithSwitch => 'حديث عن الصلاة';

  @override
  String get prayerHadithHint =>
      'حديث من البخاري أو مسلم في وقته: عن الوضوء والمشي إلى المسجد في تذكير ما قبل الصلاة، وعن الصلاة مع الأذان، وعن الأذكار مع تذكير ما بعدها.';

  @override
  String prayerHadithNarrator(String name) {
    return 'الراوي: $name';
  }

  @override
  String prayerHadithSource(String books) {
    return 'رواه $books';
  }

  @override
  String prayerHadithBukhari(String number) {
    return 'البخاري ($number)';
  }

  @override
  String prayerHadithMuslim(String number) {
    return 'مسلم ($number)';
  }

  @override
  String prayerHadithTwoBooks(String first, String second) {
    return '$first و$second';
  }

  @override
  String get prayerHadithPageTitle => 'حديث عن الصلاة';

  @override
  String get prayerHadithCopy => 'نسخ الحديث';

  @override
  String get prayerHadithMissing => 'هذا الحديث ليس في القائمة.';

  @override
  String get sunnahBeforeFajr =>
      'سنة الفجر: ركعتان قبل الفريضة، وهما «خير من الدنيا وما فيها».';

  @override
  String get sunnahBeforeDhuhr => 'سنة الظهر القبلية: أربع ركعات قبل الفريضة.';

  @override
  String get sunnahAfterDhuhr => 'سنة الظهر البعدية: ركعتان بعد الفريضة.';

  @override
  String get sunnahAfterMaghrib => 'سنة المغرب البعدية: ركعتان بعد الفريضة.';

  @override
  String get sunnahAfterIsha => 'سنة العشاء البعدية: ركعتان بعد الفريضة.';

  @override
  String get sunnahAfterJumuah =>
      'سنة الجمعة البعدية: أربع ركعات في المسجد، أو ركعتان في البيت.';

  @override
  String get prayerRenewTitle => 'افتح التطبيق ليستمر تنبيه الصلاة';

  @override
  String get prayerRenewBody =>
      'هذا آخر تنبيه مجدول. افتح التطبيق ليجدّد تنبيهات الأيام القادمة.';

  @override
  String get eidFitr => 'عيد الفطر';

  @override
  String get eidAdha => 'عيد الأضحى';

  @override
  String eidPrayerName(String eid) {
    return 'صلاة $eid';
  }

  @override
  String eidPrayerAbout(String time) {
    return 'نحو $time';
  }

  @override
  String eidMorningBody(String eid, String time) {
    return 'اليوم $eid: تبدأ صلاة العيد بعد ارتفاع الشمس، نحو $time، وتختلف المساجد في وقتها. ويُسنّ التكبير حتى الصلاة.';
  }

  @override
  String get takbeerFitrEve =>
      'الليلة ليلة عيد الفطر: يُسنّ التكبير من غروب الشمس حتى صلاة العيد: «الله أكبر الله أكبر، لا إله إلا الله، والله أكبر الله أكبر، ولله الحمد».';

  @override
  String get takbeerAfterPrayer =>
      'التكبير بعد الصلاة من فجر يوم عرفة إلى عصر آخر أيام التشريق: «الله أكبر الله أكبر، لا إله إلا الله، والله أكبر الله أكبر، ولله الحمد».';

  @override
  String get takbeerTenDays =>
      'دخلت عشر ذي الحجة، أفضل أيام الدنيا: أكثروا فيها من التكبير والتهليل والتحميد.';

  @override
  String get alarmsTitle => 'منبهات الصلاة';

  @override
  String get alarmsTileSubtitle =>
      'منبه يرن قبل أي صلاة أو بعدها بالوقت الذي تختاره';

  @override
  String get alarmsIntro =>
      'يرن المنبه كمنبه الساعة قبل الصلاة أو بعدها بما تختاره من ساعات ودقائق، ويتبع مواقيت مكانك كل يوم، فإن تغيّر الوقت تغيّر معه.';

  @override
  String get alarmsIosNote =>
      'في هذا الآيفون (قبل iOS 26) لا يرن المنبه كمنبه الساعة، بل يأتي إشعارًا بصوت يتخطى وضع التركيز، ويُجهَّز ليومين فقط. افتح التطبيق كل يوم أو يومين ليستمر.';

  @override
  String get alarmsEmpty => 'لا منبهات بعد';

  @override
  String get alarmsEmptyHint =>
      'أضف منبهًا يوقظك قبل الفجر، أو يذكّرك بعد العشاء.';

  @override
  String get alarmAdd => 'إضافة منبه';

  @override
  String get alarmNewTitle => 'منبه جديد';

  @override
  String get alarmEditTitle => 'تعديل المنبه';

  @override
  String get alarmPrayerField => 'الصلاة';

  @override
  String get alarmBeforeOption => 'قبلها';

  @override
  String get alarmAfterOption => 'بعدها';

  @override
  String get alarmLengthLabel => 'كم قبلها أو بعدها؟';

  @override
  String alarmHoursLine(String number) {
    return 'الساعات: $number';
  }

  @override
  String alarmMinutesLine(String number) {
    return 'الدقائق: $number';
  }

  @override
  String get alarmLess => 'أقل';

  @override
  String get alarmMore => 'أكثر';

  @override
  String get alarmDaysLabel => 'الأيام';

  @override
  String get alarmDaysHint => 'دون اختيار يرن كل يوم.';

  @override
  String get alarmEveryDay => 'كل يوم';

  @override
  String get alarmLabelField => 'اسم المنبه (اختياري)';

  @override
  String get alarmSave => 'حفظ المنبه';

  @override
  String get alarmDelete => 'حذف المنبه';

  @override
  String get alarmDeleteConfirm => 'يُحذف هذا المنبه ولا يرن بعد.';

  @override
  String get alarmDeleteYes => 'حذف';

  @override
  String get alarmKeep => 'إبقاء';

  @override
  String alarmNextRing(String when) {
    return 'يرن بعد ذلك $when';
  }

  @override
  String alarmLimit(String count) {
    return 'بلغت أقصى عدد من المنبهات ($count).';
  }

  @override
  String get alarmPermissionDenied =>
      'لم يُسمح بالإشعارات، فحُفظ المنبه متوقفًا.';

  @override
  String get alarmNoPlace => 'اختر مكانك أولًا، لتُحسب أوقات المنبهات.';

  @override
  String get alarmJumuahOnly => 'يرن يوم الجمعة فقط.';

  @override
  String get alarmEidOnly => 'يرن في يومي العيد فقط.';

  @override
  String get alarmStopTitle => 'إيقاف المنبه';

  @override
  String get alarmStopOnce => 'المرة القادمة فقط';

  @override
  String alarmStopOnceHint(String when) {
    return 'لن يرن $when، ثم يرن بعدها كالمعتاد.';
  }

  @override
  String get alarmStopAlways => 'إيقافه نهائيًا';

  @override
  String get alarmStopAlwaysHint => 'يبقى متوقفًا حتى تشغّله من جديد.';

  @override
  String get alarmOff => 'متوقف';

  @override
  String get alarmAnchorEid => 'صلاة العيد';

  @override
  String alarmBefore(String prayer, String length) {
    return 'قبل $prayer بـ $length';
  }

  @override
  String alarmAfter(String prayer, String length) {
    return 'بعد $prayer بـ $length';
  }

  @override
  String alarmAt(String prayer) {
    return 'عند $prayer';
  }

  @override
  String get alarmAnd => ' و';

  @override
  String hoursCount(int count, String number) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$number ساعة',
      few: '$number ساعات',
      two: 'ساعتين',
      one: 'ساعة',
    );
    return '$_temp0';
  }

  @override
  String alarmRingBody(String prayer, String time) {
    return '$prayer $time';
  }

  @override
  String get alarmStop => 'إيقاف';

  @override
  String alarmSnoozeFor(String length) {
    return 'غفوة $length';
  }

  @override
  String alarmSnoozedUntil(String time) {
    return 'مؤجّل — سيرنّ الساعة $time';
  }

  @override
  String get alarmRingNow => 'رنّ الآن';

  @override
  String get alarmSnoozeDismiss => 'إلغاء الغفوة';

  @override
  String get alarmNotificationsOff =>
      'الإشعارات متوقفة للتطبيق، فلا يظهر المنبه حين يرن على الشاشة ولا زرّا الإيقاف والغفوة. اسمح بالإشعارات.';

  @override
  String get alarmNotificationsAllow => 'السماح بالإشعارات';

  @override
  String get alarmExactOff =>
      'من دون إذن المنبهات الدقيقة قد يرن المنبه متأخرًا، وربما بوقت طويل، وفي بعض الهواتف يأتي إشعارًا فقط. اسمح به ليرن المنبه في دقيقته مثل ساعة الهاتف.';

  @override
  String get alarmExactAllow => 'السماح بالمنبهات الدقيقة';

  @override
  String get alarmToneBeeps => 'صفير منبه';

  @override
  String get alarmToneSoft => 'نغمة هادئة';

  @override
  String get alarmToneFromFile => 'اختيار ملف صوت';

  @override
  String get alarmToneFile => 'ملف صوت';

  @override
  String get alarmToneBad =>
      'لم نتمكن من تشغيل هذا الملف. اختر ملفًا صوتيًا آخر.';

  @override
  String get alarmVolumeLabel => 'علو المنبه';

  @override
  String get alarmVolumeAsPhone => 'كما في الهاتف';

  @override
  String alarmVolumePercent(String percent) {
    return '$percent٪';
  }

  @override
  String get alarmRiseLabel => 'ارتفاع الصوت';

  @override
  String get alarmRiseNone => 'عالٍ من أوله';

  @override
  String alarmRiseOver(String seconds) {
    return 'يعلو تدريجيًا خلال $seconds ثانية';
  }

  @override
  String get alarmRingLengthLabel => 'مدة الرنين إن لم يرد أحد';

  @override
  String get alarmReset => 'استرجاع الإعدادات الافتراضية';

  @override
  String get alarmTryNow => 'جرّب المنبه الآن';

  @override
  String get alarmTryTitle => 'تجربة المنبه';

  @override
  String get alarmTryFailed => 'تعذّر تشغيل التجربة.';

  @override
  String get alarmToneLabel => 'صوت المنبه';

  @override
  String get alarmToneTakbir => 'التكبير (الافتراضي)';

  @override
  String get alarmTonePhoneDefault => 'نغمة المنبه في الهاتف';

  @override
  String get alarmTonePick => 'اختيار من نغمات الهاتف';

  @override
  String get alarmTonePhoneUnnamed => 'نغمة من الهاتف';

  @override
  String get alarmToneHint =>
      'التكبير صوت بلا موسيقى. ونغمات الهاتف هي منبهاته ورنّاته.';

  @override
  String get alarmToneListen => 'استماع';

  @override
  String get alarmToneStopListening => 'إيقاف';

  @override
  String get alarmOptionsTitle => 'إعدادات المنبه';

  @override
  String get alarmOptionsHint => 'لكل منبهات الصلاة.';

  @override
  String get alarmSnoozeLength => 'مدة الغفوة';

  @override
  String get alarmUpcomingLabel => 'إشعار قبل المنبه';

  @override
  String get alarmUpcomingHint =>
      'إشعار بأن المنبه القادم قريب، من غير نافذة منبثقة. فيه زر لإيقاف المنبه اليوم فقط. ولإزالة الإشعار مع بقاء المنبه: زر الإخفاء في أندرويد، أو سحبه في آيفون. والضغط عليه يفتح صفحة المنبهات.';

  @override
  String get alarmUpcomingOff => 'بدون';

  @override
  String get alarmUpcomingTitle => 'منبه قادم';

  @override
  String get alarmUpcomingSkip => 'إيقاف المنبه اليوم';

  @override
  String get alarmUpcomingDismiss => 'إخفاء الإشعار';

  @override
  String alarmUpcomingBody(String name, String time) {
    return 'منبه $name الساعة $time';
  }

  @override
  String alarmDismissed(String when) {
    return 'أُوقف: لن يرنّ $when';
  }

  @override
  String get alarmTurnBackOn => 'إعادة تشغيله';

  @override
  String get alarmVolumeKeysLabel => 'أزرار الصوت أثناء الرنين';

  @override
  String get alarmVolumeKeysSnooze => 'غفوة';

  @override
  String get alarmVolumeKeysStop => 'إيقاف';

  @override
  String get alarmVolumeKeysNone => 'تغيير مستوى الصوت';

  @override
  String get alarmVibrate => 'الاهتزاز';

  @override
  String get alarmVibrateHint => 'يهتز الهاتف أثناء رنين المنبه.';

  @override
  String get alarmFillScreenOff =>
      'لا يستطيع المنبه أن يملأ الشاشة حين يرن، فيأتي إشعارًا فقط. اسمح بذلك لتوقفه أو تؤجله من شاشة كاملة، حتى على شاشة القفل.';

  @override
  String get alarmFillScreenAllow => 'السماح';

  @override
  String get alarmChannelName => 'منبهات الصلاة';

  @override
  String get updateRequiredTitle => 'تحديث مطلوب';

  @override
  String get updateRequiredBody =>
      'هذه النسخة من التطبيق لم تعد مدعومة. حدّثه من المتجر لتكمل.';

  @override
  String updateRequiredByHand(String app) {
    return 'هذه النسخة من التطبيق لم تعد مدعومة. افتح متجر التطبيقات على هاتفك، وابحث عن «$app»، ثم اضغط «تحديث».';
  }

  @override
  String get updateAvailableTitle => 'تحديث جديد';

  @override
  String get updateAvailableBody => 'نسخة أحدث من التطبيق متاحة في المتجر.';

  @override
  String get updateNow => 'تحديث';

  @override
  String get updateLater => 'لاحقًا';

  @override
  String get prayerChannelName => 'تنبيهات وقت الصلاة';

  @override
  String get prayerJumuah => 'الجمعة';

  @override
  String get prayerGuideSearchHint => 'ابحث في دليل الصلاة';

  @override
  String get prayerGuideSearchPrompt =>
      'اكتب اسم صلاة مثل «الوتر»، أو كلمات من الشرح.';

  @override
  String get prayerGuideCompare => 'الصلوات الخمس في جدول';

  @override
  String get prayerGuideCompareHint =>
      'عدد الركعات، والجهر والإسرار، والسنن قبلها وبعدها';

  @override
  String get prayerGuideColumnPrayer => 'الصلاة';

  @override
  String get prayerGuideColumnRakat => 'الركعات';

  @override
  String get prayerGuideColumnRecitation => 'القراءة';

  @override
  String get prayerGuideColumnBefore => 'السنة قبلها';

  @override
  String get prayerGuideColumnAfter => 'السنة بعدها';

  @override
  String get prayerGuideAloud => 'جهرية';

  @override
  String get prayerGuideSilent => 'سرية';

  @override
  String get prayerGuideAloudFirstTwo => 'جهرية في الأوليين';

  @override
  String get prayerGuideConfirmed => 'مؤكدة';

  @override
  String get prayerGuideOptional => 'غير مؤكدة';

  @override
  String get prayerGuideNone => 'لا شيء';

  @override
  String prayerGuideCountOr(String first, String second) {
    return '$first أو $second';
  }

  @override
  String get prayerGuideRowHint => 'اضغط على صلاة لقراءة تفاصيلها.';

  @override
  String get prayerGuideNotes => 'ملاحظات';

  @override
  String get prayerGuideEvidence => 'الأدلة';

  @override
  String get prayerGuideRelated => 'أذكار وأدعية متصلة';

  @override
  String get prayerGuideLoadError => 'تعذّر تحميل دليل الصلاة. حاول مرة أخرى.';

  @override
  String get prayerGuideAbout =>
      'كُتب هذا الدليل للتطبيق من القرآن الكريم والأحاديث الصحيحة، ومع كل موضوع أدلته، وبيان ما اختلفت فيه المذاهب.';

  @override
  String get prayerGuideStartHere => 'ابدأ من هنا';

  @override
  String get prayerGuideStepByStep => 'ابدأ خطوة بخطوة';

  @override
  String get prayerGuideNextTopic => 'الموضوع التالي';

  @override
  String prayerGuideEvidenceCount(int count, String formatted) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$formatted دليل من القرآن والسنة',
      many: '$formatted دليلًا من القرآن والسنة',
      few: '$formatted أدلة من القرآن والسنة',
      two: 'دليلان من القرآن والسنة',
      one: 'دليل واحد من القرآن والسنة',
    );
    return '$_temp0';
  }

  @override
  String prayerSoonTitle(String prayer) {
    return 'اقتربت صلاة $prayer';
  }

  @override
  String prayerSoonBody(int count, String number) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'باقي $number دقيقة على الأذان',
      few: 'باقي $number دقائق على الأذان',
      two: 'باقي دقيقتان على الأذان',
      one: 'باقي دقيقة على الأذان',
    );
    return '$_temp0';
  }

  @override
  String prayerSoonChannelNamed(String prayer) {
    return 'تذكير قبل الصلاة · $prayer';
  }

  @override
  String get prayerSoonSwitch => 'تذكير قبل الصلاة';

  @override
  String get prayerSoonHint =>
      'إشعار قبل الأذان بوقت تختاره، للصلوات التي فعّلت تنبيهها.';

  @override
  String get prayerSoonMinutes => 'قبل الأذان بـ';

  @override
  String minutesCount(int count, String number) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$number دقيقة',
      few: '$number دقائق',
      two: 'دقيقتين',
      one: 'دقيقة',
    );
    return '$_temp0';
  }

  @override
  String get qiblaTitle => 'القبلة';

  @override
  String get shortcutPrayer => 'مواقيت الصلاة والأذان';

  @override
  String get shortcutReader => 'متابعة القراءة';

  @override
  String get qiblaTileSubtitle => 'بوصلة تشير إلى الكعبة';

  @override
  String qiblaDirectionLine(String degrees, String direction) {
    return 'القبلة: $degrees° · $direction';
  }

  @override
  String qiblaSemantics(String degrees, String direction) {
    return 'بوصلة القبلة. القبلة على $degrees درجة من الشمال، ناحية $direction.';
  }

  @override
  String get qiblaAligned => 'أنت تواجه القبلة';

  @override
  String qiblaTurnRight(String degrees) {
    return 'در يمينًا $degrees°';
  }

  @override
  String qiblaTurnLeft(String degrees) {
    return 'در يسارًا $degrees°';
  }

  @override
  String get qiblaHintFlat =>
      'أمسك الهاتف أفقيًا وبعيدًا عن المعادن والسماعات والأغطية المغناطيسية.';

  @override
  String get qiblaLevel =>
      'الهاتف مستوٍ. أبقِه بعيدًا عن المعادن والسماعات والأغطية المغناطيسية.';

  @override
  String get qiblaHoldFlat => 'أمسك الهاتف أفقيًا لتأكيد الاتجاه';

  @override
  String get qiblaUnconfirmed => 'لا يمكن تأكيد الاتجاه هنا';

  @override
  String get qiblaZoneCaution =>
      'أنت قريب من القطب المغناطيسي، حيث قد تنحرف البوصلة عدة درجات. تحقّق من الاتجاه بالشمس أو بخريطة.';

  @override
  String get qiblaZoneBlackout =>
      'على هذا القرب من القطب المغناطيسي لا تعمل أي بوصلة، ولا تستطيع هذه البوصلة إظهار القبلة. حدّد الشمال بالشمس أو من خريطة ثم در بالزاوية المذكورة أعلاه.';

  @override
  String get qiblaHintCalibrate =>
      'إن اضطربت البوصلة فحرّك الهاتف على هيئة رقم 8 لمعايرتها.';

  @override
  String get adhanSuggestionTitle => 'فعّل تنبيهات الصلاة والأذان';

  @override
  String get adhanSuggestionBody =>
      'اضبط موقعك والصلوات التي تريد التنبيه لها، واختر صوت الأذان المناسب لك.';

  @override
  String get adhanSuggestionAction => 'إعداد مواقيت الصلاة';

  @override
  String qiblaNoSensor(String degrees) {
    return 'لا يوجد في هذا الجهاز حساس بوصلة. تُظهر البوصلة زاوية القبلة من الشمال الحقيقي: حدّد الشمال بالشمس أو من خريطة ثم در بهذه الزاوية. وعلى البوصلة المغناطيسية تقع القبلة عند $degrees°.';
  }

  @override
  String get placeNow => 'موقعك الآن';

  @override
  String get placeSaved => 'آخر موقع محفوظ';

  @override
  String get placePicked => 'مكان اخترته على الخريطة';

  @override
  String get placeFromAdhan => 'موقع مواقيت الصلاة';

  @override
  String get placeFromQibla => 'موقع صفحة القبلة';

  @override
  String get placeFromMosques => 'موقع صفحة أقرب مسجد';

  @override
  String placeAccuracy(String meters) {
    return 'دقة الموقع نحو $meters م';
  }

  @override
  String placeTakenAt(String date, String time) {
    return 'حُدِّد يوم $date الساعة $time';
  }

  @override
  String get placeOpenMap => 'كبّر الخريطة واختر المكان';

  @override
  String get qiblaPlaceTitle => 'مكان القبلة';

  @override
  String get qiblaPlaceHint => 'حرّك الخريطة حتى يشير طرف الدبوس إلى مكانك';

  @override
  String get qiblaPlaceMapNote =>
      'لاتجاه القبلة وحدها. مكان مواقيت الصلاة يبقى كما هو.';

  @override
  String get qiblaPlaceUse => 'اعرض القبلة من هنا';

  @override
  String get qiblaNotHere =>
      'الاتجاه محسوب من مكان محفوظ أو مختار، لا من مكانك الآن. حدّث موقعك ليكون صحيحًا.';

  @override
  String get qiblaUpdatePlace => 'حدّث موقعي';

  @override
  String get qiblaNearKaaba =>
      'أنت قريب جدًا من الكعبة، وخطأ بسيط في تحديد الموقع يغيّر الاتجاه. إن رأيت الكعبة فاتجه إليها.';

  @override
  String get qiblaPlaceNote =>
      'الاتجاه يُحسب على هاتفك، والخريطة الصغيرة تُجلب من خدمة الخرائط.';

  @override
  String get compassNorth => 'الشمال';

  @override
  String get compassNorthEast => 'الشمال الشرقي';

  @override
  String get compassEast => 'الشرق';

  @override
  String get compassSouthEast => 'الجنوب الشرقي';

  @override
  String get compassSouth => 'الجنوب';

  @override
  String get compassSouthWest => 'الجنوب الغربي';

  @override
  String get compassWest => 'الغرب';

  @override
  String get compassNorthWest => 'الشمال الغربي';

  @override
  String get compassLetterNorth => 'ش';

  @override
  String get compassLetterEast => 'ق';

  @override
  String get compassLetterSouth => 'ج';

  @override
  String get compassLetterWest => 'غ';

  @override
  String get hijriMonth1 => 'محرم';

  @override
  String get hijriMonth2 => 'صفر';

  @override
  String get hijriMonth3 => 'ربيع الأول';

  @override
  String get hijriMonth4 => 'ربيع الآخر';

  @override
  String get hijriMonth5 => 'جمادى الأولى';

  @override
  String get hijriMonth6 => 'جمادى الآخرة';

  @override
  String get hijriMonth7 => 'رجب';

  @override
  String get hijriMonth8 => 'شعبان';

  @override
  String get hijriMonth9 => 'رمضان';

  @override
  String get hijriMonth10 => 'شوال';

  @override
  String get hijriMonth11 => 'ذو القعدة';

  @override
  String get hijriMonth12 => 'ذو الحجة';

  @override
  String hijriDateLine(String day, String month, String year) {
    return '$day $month $year هـ';
  }

  @override
  String hijriMonthYear(String month, String year) {
    return '$month $year هـ';
  }

  @override
  String calendarSpan(String from, String to) {
    return '$from – $to';
  }

  @override
  String get prayerWidgetEmpty => 'افتح مصحفي لتحديث مواقيت الصلاة';

  @override
  String get adhanTitle => 'صوت الأذان';

  @override
  String get adhanLoadError => 'تعذّر تحميل إعدادات الأذان.';

  @override
  String get adhanTileSubtitle => 'الصوت وطريقة عمل التنبيه';

  @override
  String get adhanSectionAlert => 'التنبيه';

  @override
  String get adhanPlaySwitch => 'تشغيل الأذان وقت الصلاة';

  @override
  String get adhanPlayHint =>
      'يبدأ من تلقاء نفسه مع إشعار يبقى ظاهرًا حتى توقفه، كأنه مكالمة.';

  @override
  String get adhanFlipSwitch => 'إيقاف الأذان عند قلب الهاتف';

  @override
  String get adhanFlipHint =>
      'ضع الشاشة على السطح ليسكت الأذان، وصوت تنبيه الإقامة واقتراب الصلاة كذلك.';

  @override
  String get adhanVolumeKeysSwitch => 'إيقاف الأذان بأزرار الصوت';

  @override
  String get adhanVolumeKeysHint =>
      'ضغطة على رفع الصوت أو خفضه توقف الأذان، وتُسكت صوت تنبيه الإقامة واقتراب الصلاة، كما تُسكت رنين المكالمة.';

  @override
  String get adhanAnnounceSwitch => 'إعلان الصلاة قبل الأذان';

  @override
  String get adhanAnnounceHint => '«حان الآن موعد أذان الظهر» ثم الأذان.';

  @override
  String get adhanDuaSwitch => 'الدعاء بعد الأذان';

  @override
  String get adhanDuaHint => '«اللهم رب هذه الدعوة التامة…» بعد انتهاء الأذان.';

  @override
  String get adhanDuaShaarawy => 'بصوت الشيخ محمد متولي الشعراوي';

  @override
  String get adhanDuaMishary => 'بصوت الشيخ مشاري العفاسي';

  @override
  String adhanDuaToDownload(String size) {
    return 'يُنزَّل عند اختياره ($size)';
  }

  @override
  String adhanDuaOnPhone(String size) {
    return 'على الهاتف ($size)';
  }

  @override
  String get adhanFajrVoices => 'أذان الفجر';

  @override
  String get adhanFajrVoicesHint =>
      'لصلاة الفجر أذانها الخاص، وفيه «الصلاة خير من النوم».';

  @override
  String get adhanTest => 'جرّب التنبيه الآن';

  @override
  String get adhanTestHint => 'يشغّل الصوت المختار ويُظهر الإشعار.';

  @override
  String get adhanTestDenied =>
      'الإشعارات متوقفة لهذا التطبيق، فلا يمكن تجربة التنبيه. اسمح بها من إعدادات النظام.';

  @override
  String get adhanTestTitle => 'تجربة: حان وقت الصلاة';

  @override
  String get adhanTestBody => 'هكذا سيظهر التنبيه. اضغط إيقاف لإنهائه.';

  @override
  String get adhanVoices => 'الأصوات';

  @override
  String get adhanVoicesHint =>
      'استمع قبل التنزيل. الصوت المنزَّل يعمل بدون إنترنت.';

  @override
  String get adhanListen => 'استماع';

  @override
  String get adhanPreviewFailed =>
      'تعذّر تشغيل الاستماع. تحقق من الاتصال، أو نزّل الصوت لتسمعه من هاتفك.';

  @override
  String get adhanStopListening => 'إيقاف الاستماع';

  @override
  String adhanDownload(String size) {
    return 'تنزيل ($size)';
  }

  @override
  String adhanDownloading(String percent) {
    return 'جارٍ التنزيل $percent٪';
  }

  @override
  String get adhanCancel => 'إلغاء';

  @override
  String get adhanDelete => 'حذف التنزيل';

  @override
  String get adhanDeleteTitle => 'حذف هذا الصوت؟';

  @override
  String get adhanDeleteMessage => 'يُحذف من هاتفك.';

  @override
  String get adhanDeleteOwnMessage =>
      'تُحذف النسخة التي في التطبيق، ويبقى ملفك الأصلي.';

  @override
  String get adhanUse => 'استخدام هذا الصوت';

  @override
  String get adhanInUse => 'قيد الاستخدام';

  @override
  String get adhanBuiltIn => 'مدمج';

  @override
  String adhanSizeMb(String size) {
    return '$size م.ب';
  }

  @override
  String get adhanInfo => 'عن التسجيل';

  @override
  String adhanCreditLine(String credit) {
    return 'النسبة: $credit';
  }

  @override
  String adhanLicenseLine(String license) {
    return 'الترخيص: $license';
  }

  @override
  String adhanSourceLine(String source) {
    return 'المصدر: $source';
  }

  @override
  String get adhanDownloadNetwork =>
      'تعذّر التنزيل. تحقق من الاتصال وأعد المحاولة.';

  @override
  String get adhanDownloadIntegrity => 'الملف ليس هو المتوقع فلم يُحفظ.';

  @override
  String get adhanDownloadBusy => 'الخادم مشغول الآن. أعد المحاولة بعد دقائق.';

  @override
  String get adhanCustomTitle => 'من هاتفك';

  @override
  String get adhanCustomHint =>
      'اختر تسجيل أذان لديك، كصوت مؤذن تحبه. يُنسخ داخل التطبيق ويبقى على هذا الهاتف. استخدم فقط تسجيلات يحق لك استخدامها.';

  @override
  String get adhanCustomChoose => 'اختيار ملف';

  @override
  String get adhanCustomReplace => 'اختيار ملف آخر';

  @override
  String adhanCustomTooLarge(String size) {
    return 'الملف كبير جدًا. اختر ملفًا أقل من $size م.ب.';
  }

  @override
  String get adhanUnsupported =>
      'على iPhone لا يسمح النظام لأي تطبيق بتشغيل صوت طويل من تلقاء نفسه. لذلك يرنّ مع إشعار وقت الصلاة أول ٣٠ ثانية من الأذان (وأذان الفجر في الفجر)، ويصل الإشعار حتى في وضع التركيز.';

  @override
  String get adhanStopAction => 'إيقاف الأذان';

  @override
  String get adhanWholeHint =>
      'الإشعار على iPhone يشغّل نحو ٣٠ ثانية فقط. اضغط عليه لتسمع الأذان كاملًا ثم الدعاء بعده، وإن كان التطبيق مفتوحًا فإنه يُرفع كاملًا من تلقاء نفسه.';

  @override
  String get adhanPlayingNow => 'الأذان يُرفع الآن';

  @override
  String get adhanPlayingStopHint => 'اضغط هنا لإيقافه';

  @override
  String get adhanChannelName => 'الأذان';

  @override
  String get settingsHaptics => 'الاهتزاز';

  @override
  String get settingsHapticsHint =>
      'نبضة خفيفة مع كل عدّة، وأقوى عند اكتمال الذكر.';

  @override
  String get settingsCountingSounds => 'أصوات العدّ';

  @override
  String get settingsCountingSoundsHint =>
      'نقرة خفيفة مع كل عدّة في الأذكار والأدعية والمسبحة، ونغمة عند الاكتمال. تتبع إعدادات الصامت وأصوات اللمس في الهاتف.';

  @override
  String get settingsWidgetSeconds => 'الثواني في أداة المواقيت';

  @override
  String get settingsWidgetSecondsHint =>
      'تعدّ الأداة على الشاشة الرئيسية الوقت المتبقي بالثواني. تستهلك قليلًا من البطارية وهي ظاهرة.';

  @override
  String adhkarOnlyAfter(String prayers) {
    return 'بعد $prayers فقط';
  }

  @override
  String adhkarAnd(String first, String second) {
    return '$first و$second';
  }

  @override
  String get listSeparator => '، ';

  @override
  String adhkarStep(String step, String total) {
    return 'الخطوة $step من $total';
  }

  @override
  String get adhkarStepPrevious => 'السابق';

  @override
  String get adhkarStepNext => 'التالي';

  @override
  String get adhkarShowList => 'عرض كقائمة';

  @override
  String get settingsOfflineHint => 'نزّل صفحات المصحف لتقرأ بلا إنترنت';

  @override
  String get settingsRemindersHint => 'الأذكار وسورة الكهف يوم الجمعة';

  @override
  String get settingsGroupQuran => 'المصحف والعرض';

  @override
  String get settingsGroupPrayer => 'الصلاة';

  @override
  String get settingsGroupGeneral => 'عام';

  @override
  String get settingsPrayerTimes => 'المواقيت والتنبيهات';

  @override
  String get settingsPrayerTimesHint => 'الموقع وطريقة الحساب وتنبيه كل صلاة';

  @override
  String get settingsViewHint => 'الألوان واللغة وحجم الخط وشكل المصحف';

  @override
  String get settingsFeel => 'الحركة واللمس';

  @override
  String get settingsPrivacyHint => 'تقارير الأعطال وسياسة الخصوصية والتراخيص';

  @override
  String get settingsHapticsUnsupported => 'هذا الجهاز لا يدعم الاهتزاز.';

  @override
  String get adhkarResume => 'أكمل من حيث توقفت';

  @override
  String adhkarNext(String title) {
    return 'التالي: $title';
  }

  @override
  String get adhkarStart => 'ابدأ';

  @override
  String get adhkarContinue => 'تابع';

  @override
  String get adhkarDoneToday => 'تمّ اليوم';

  @override
  String adhkarProgress(String done, String total) {
    return '$done من $total';
  }

  @override
  String adhkarCounterLabel(String done, String total) {
    return '$done من $total. اضغط للعدّ.';
  }

  @override
  String get adhkarUndo => 'تراجع عن مرة';

  @override
  String get adhkarResetEntry => 'إعادة هذا الذكر';

  @override
  String get adhkarEvidence => 'الدليل';

  @override
  String get adhkarSourceLabel => 'المصدر';

  @override
  String get adhkarQuranLabel => 'من القرآن';

  @override
  String get adhkarVirtueLabel => 'الفضل';

  @override
  String get adhkarForMan => 'مذكّر';

  @override
  String get adhkarForWoman => 'مؤنّث';

  @override
  String get adhkarHadithLabel => 'نص الحديث';

  @override
  String get adhkarVocabularyLabel => 'معاني الكلمات';

  @override
  String get adhkarCompleteTitle => 'تقبّل الله منك';

  @override
  String adhkarCompleteBody(String title) {
    return 'أتممت $title لليوم.';
  }

  @override
  String get adhkarRestart => 'ابدأ من جديد';

  @override
  String get adhkarFinish => 'اعتبارها مقروءة كلها';

  @override
  String get adhkarAllDoneToday => 'أتممت أذكار اليوم';

  @override
  String get adhkarAllDoneHint =>
      'لا شيء آخر لاقتراحه الآن. افتح الأذكار لتقرأ أي قائمة مرة أخرى.';

  @override
  String get adhkarLoadError => 'تعذّر تحميل الأذكار. حاول مرة أخرى.';

  @override
  String get adhkarReminders => 'التذكيرات';

  @override
  String get adhkarRemindersNone => 'لا يوجد تذكير مفعّل';

  @override
  String adhkarRemindersSome(String count) {
    return '$count مفعّل';
  }

  @override
  String get adhkarReminderTime => 'وقت التذكير';

  @override
  String get adhkarReminderBody => 'حان وقت أذكارك. اضغط للقراءة.';

  @override
  String get adhkarReminderChannel => 'تذكيرات الأذكار';

  @override
  String get adhkarPermissionDenied =>
      'الإشعارات متوقفة لهذا التطبيق. اسمح بها من إعدادات الجهاز لتصلك التذكيرات.';

  @override
  String get creditsAdhkar =>
      'الأذكار والأدعية: أذكار الصباح والمساء من قاعدة Seen Arabic (رخصة MIT)، https://github.com/Seen-Arabic/Morning-And-Evening-Adhkar-DB. باقي الأذكار مقتطعة من نصوص الأحاديث نفسها في نسخ hadith-api (المصدر مفتوح، The Unlicense)، https://github.com/fawazahmed0/hadith-api، مع تخريجها وحكم الألباني. ترتيب أبواب «حصن المسلم» للشيخ سعيد بن علي بن وهف القحطاني مأخوذ من فهرس rn0x/Adhkar-json، ولم يُنسخ نصه. الملفات مضمّنة ويُتحقق منها بالبصمة.';

  @override
  String get startup => 'عند فتح التطبيق';

  @override
  String get startupLastTab => 'آخر تبويب';

  @override
  String get startupMushaf => 'المصحف';

  @override
  String get quranIndex => 'الفهرس';

  @override
  String get indexSurahs => 'السور';

  @override
  String get indexJuz => 'الأجزاء';

  @override
  String get indexHizb => 'الأحزاب';

  @override
  String get indexSajda => 'السجدات';

  @override
  String get pinchLandscapeHint => 'لتكبير الخط أكثر، أدر الهاتف بالعرض';

  @override
  String get pinchLandscapeAction => 'تدوير';

  @override
  String get pinchTextHint => 'للقراءة بخط أكبر، اعرض الصفحة كنص';

  @override
  String get pinchTextAction => 'عرض النص';

  @override
  String get indexSearchHint => 'ابحث بالاسم أو الرقم';

  @override
  String get revelationMeccan => 'مكية';

  @override
  String get revelationMedinan => 'مدنية';

  @override
  String get indexYouAreHere => 'أنت هنا';

  @override
  String revelationOrderTag(String order) {
    return 'ترتيب النزول $order';
  }

  @override
  String surahInfo(String surah) {
    return 'عن سورة $surah';
  }

  @override
  String get indexFilterAll => 'الكل';

  @override
  String indexFilterCount(String label, String count) {
    return '$label $count';
  }

  @override
  String get indexSortRevelation => 'حسب النزول';

  @override
  String get surahInfoMushafOrder => 'ترتيبها في المصحف';

  @override
  String get surahInfoRevelationOrder => 'ترتيبها في النزول';

  @override
  String get surahInfoPlace => 'مكان النزول';

  @override
  String get surahInfoAyahs => 'عدد الآيات';

  @override
  String get surahInfoPages => 'الصفحات';

  @override
  String get surahInfoJuz => 'الجزء';

  @override
  String surahInfoRange(String from, String to) {
    return '$from – $to';
  }

  @override
  String get surahInfoAfter => 'نزلت بعد';

  @override
  String get surahInfoBefore => 'ونزلت بعدها';

  @override
  String get surahInfoFirst => 'أول ما نزل من القرآن';

  @override
  String get surahInfoLast => 'آخر سورة نزلت كاملة';

  @override
  String get surahInfoOpen => 'اقرأ السورة';

  @override
  String get surahInfoInMushaf => 'في المصحف';

  @override
  String get surahInfoRevelationGroup => 'نزولها';

  @override
  String get surahInfoOrderNote =>
      'ترتيب النزول كما يذكره ملف Tanzil (quran-data)، وهو ترتيب تقريبي اختلف فيه العلماء.';

  @override
  String ayahCount(int count, String formatted) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$formatted آية',
      few: '$formatted آيات',
      two: 'آيتان',
      one: 'آية واحدة',
    );
    return '$_temp0';
  }

  @override
  String pageNumber(String page) {
    return 'صفحة $page';
  }

  @override
  String juzTitle(String number) {
    return 'الجزء $number';
  }

  @override
  String sajdaTitle(String surah) {
    return 'سجدة $surah';
  }

  @override
  String sajdaAt(String ayah, String juz) {
    return 'الآية $ayah · الجزء $juz';
  }

  @override
  String juzStartsAt(String surah, String ayah) {
    return 'يبدأ من $surah، الآية $ayah';
  }

  @override
  String get indexLoadError => 'تعذّر تحميل الفهرس.';

  @override
  String get searchQuran => 'ابحث في القرآن';

  @override
  String get searchQuranHint => 'سورة أو آية أو كلمات';

  @override
  String get searchGoTo => 'انتقال مباشر';

  @override
  String get searchTextResults => 'نتائج النص';

  @override
  String searchTextCount(int count, String formatted) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$formatted نتيجة',
      few: '$formatted نتائج',
      two: 'نتيجتان',
      one: 'نتيجة واحدة',
    );
    return '$_temp0';
  }

  @override
  String searchShowingFirst(String shown, String total) {
    return 'عرض أول $shown من $total';
  }

  @override
  String get searchPromptTitle => 'ابحث عن سورة أو آية أو كلمات';

  @override
  String get searchPromptBody =>
      'جرّب «٢:٢٥٥» أو «البقرة ٢٥٥» أو كلمات بدون تشكيل مثل «الحمد لله».';

  @override
  String get searchNoResultsTitle => 'لا توجد نتائج';

  @override
  String get searchNoResultsBody => 'تحقق من الكتابة أو جرّب كلمات أقل.';

  @override
  String get searchLoadError => 'تعذّر تحميل نص القرآن.';

  @override
  String ayahNumber(String number) {
    return 'آية $number';
  }

  @override
  String surahTitle(String name) {
    return 'سورة $name';
  }

  @override
  String get readerMenu => 'الفهرس';

  @override
  String get displayOptions => 'العرض';

  @override
  String get textSize => 'حجم الخط';

  @override
  String get textSizeMushaf => 'حجم خط المصحف';

  @override
  String get textSizeAdhkar => 'حجم خط الأذكار والتفسير وصفة الصلاة';

  @override
  String get textSizeHint => 'يمكنك أيضًا تغييره بإصبعين على النص.';

  @override
  String textSizePercent(String percent) {
    return '$percent٪';
  }

  @override
  String get readerLoadError => 'تعذّر تحميل المصحف.';

  @override
  String get creditsQuranFont =>
      'خط القرآن: أميري قرآن، تصميم خالد حسني وسباستيان كوش، رخصة SIL المفتوحة للخطوط 1.1، https://github.com/aliftype/amiri.';

  @override
  String get creditsMushafScript =>
      'نص المصحف وخطه والتفسير الميسر: مجمع الملك فهد لطباعة المصحف الشريف بالمدينة المنورة (خط النص العثماني لرواية حفص، الإصدار 2.0، وبيانات التفسير الميسر، الإصدار 3)، https://qurancomplex.gov.sa. الملفات مضمّنة كما هي دون تعديل، ويُتحقق منها بالبصمة. يتيحها المجمع للاستخدام الرقمي مع ذكر المصدر، وجميع الحقوق محفوظة له.';

  @override
  String hizbTitle(String number) {
    return 'الحزب $number';
  }

  @override
  String hizbQuarter(String number) {
    return 'ربع الحزب $number';
  }

  @override
  String hizbHalf(String number) {
    return 'نصف الحزب $number';
  }

  @override
  String hizbThreeQuarters(String number) {
    return 'ثلاثة أرباع الحزب $number';
  }

  @override
  String hizbQuarterShort(String number) {
    return '¼ الحزب $number';
  }

  @override
  String hizbHalfShort(String number) {
    return '½ الحزب $number';
  }

  @override
  String hizbThreeQuartersShort(String number) {
    return '¾ الحزب $number';
  }

  @override
  String scrubberPlaceHizb(String surah, String juz, String hizb) {
    return '$surah · $juz · $hizb';
  }

  @override
  String get copyAyah => 'نسخ الآية';

  @override
  String basmalaOfSurah(String name) {
    return 'بسملة سورة $name';
  }

  @override
  String get tafsirAction => 'التفسير';

  @override
  String get tafsirTitle => 'التفسير الميسر';

  @override
  String get asbabAction => 'سبب النزول';

  @override
  String get asbabTitle => 'أسباب النزول';

  @override
  String get asbabNone => 'لا يوجد لدينا سبب نزول مسجَّل لهذه الآية.';

  @override
  String get tafsirNone => 'لا يوجد لدينا تفسير مسجَّل لهذه الآية.';

  @override
  String asbabAyah(String ayah) {
    return 'الآية $ayah';
  }

  @override
  String asbabAyahRange(String from, String to) {
    return 'الآيات $from–$to';
  }

  @override
  String asbabAyahList(String ayahs) {
    return 'الآيات $ayahs';
  }

  @override
  String asbabSource(String version) {
    return 'من كتاب «أسباب نزول القرآن» للإمام الواحدي، عن الموسوعة القرآنية (quranpedia.net)، نسخة ‎$version.';
  }

  @override
  String get surahAsbab => 'أسباب النزول';

  @override
  String surahAsbabCount(int count, String formatted) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'لـ$formatted آية منها',
      few: 'لـ$formatted آيات منها',
      two: 'لآيتين منها',
      one: 'لآية واحدة منها',
    );
    return '$_temp0';
  }

  @override
  String get creditsAsbab =>
      'أسباب النزول: كتاب «أسباب نزول القرآن» للإمام أبي الحسن الواحدي (ت 468هـ)، من بيانات الموسوعة القرآنية (quranpedia.net، نسخة ‎2026-08-10)، برخصة بياناتها: الاستعمال مجاني داخل التطبيقات. النص كما هو، حُذف منه التنسيق فقط، ويُتحقق منه بالبصمة.';

  @override
  String tafsirOfHafsAyah(String number) {
    return 'تفسير الآية $number بترقيم حفص';
  }

  @override
  String get tafsirCredit =>
      'التفسير الميسر لنخبة من أساتذة التفسير، من بيانات مجمع الملك فهد لطباعة المصحف الشريف (الإصدار 3). النص كما هو دون تعديل.';

  @override
  String get tafsirNameMuyassar => 'الميسر';

  @override
  String get tafsirNameTabari => 'الطبري';

  @override
  String get tafsirNameIbnKathir => 'ابن كثير';

  @override
  String get tafsirNameBaghawi => 'البغوي';

  @override
  String get tafsirNameQurtubi => 'القرطبي';

  @override
  String get tafsirNameJalalayn => 'الجلالين';

  @override
  String tafsirSharedAyahs(String from, String to) {
    return 'تفسير الآيات $from–$to معًا';
  }

  @override
  String get tafsirDownloading =>
      'يُنزَّل تفسير هذه السورة مرة واحدة، ثم يُقرأ دون إنترنت.';

  @override
  String get tafsirOffline =>
      'لا يوجد اتصال بالإنترنت. يُنزَّل تفسير كل سورة مرة واحدة، ثم يُقرأ دون إنترنت.';

  @override
  String get tafsirDownloadFailed =>
      'تعذّر تنزيل التفسير. حاول مرة أخرى بعد قليل.';

  @override
  String tafsirBookCredit(
    String title,
    String author,
    String edition,
    String version,
  ) {
    return '«$title»، $author. $edition. من بيانات موسوعة القرآن (quranpedia.net)، إصدار ‎$version. النص كما هو، دون مقدمات المحقق وحواشيه.';
  }

  @override
  String get tafsirOpenSource => 'موقع موسوعة القرآن';

  @override
  String creditsTafsirBooks(String books) {
    return 'تفاسير أئمة التفسير من بيانات موسوعة القرآن (quranpedia.net)، بموجب رخصة بياناتها التي تبيح استخدامها داخل التطبيقات. حُذفت مقدمات المحققين وحواشيهم، وتُنزَّل سورةً سورةً عند قراءتها وتُفحص ببصمتها.\n$books';
  }

  @override
  String get tafsirCopy => 'نسخ التفسير';

  @override
  String get tafsirCopied => 'تم نسخ التفسير';

  @override
  String get tafsirLoadError => 'تعذّر تحميل التفسير.';

  @override
  String get ayahCopied => 'تم نسخ الآية';

  @override
  String get shareAyah => 'مشاركة';

  @override
  String get shareAyahsTitle => 'مشاركة الآيات';

  @override
  String get shareAsText => 'مشاركة كنص';

  @override
  String get shareAsImage => 'مشاركة كصورة';

  @override
  String get printAyahs => 'طباعة الآيات';

  @override
  String get printFailed => 'تعذرت الطباعة. حاول مرة أخرى.';

  @override
  String get widgetPreviewIosHint =>
      'تعرض الصور التصميم الافتراضي. على iPhone تتبع الأداة إعداداتك ومظهر الشاشة الرئيسية.';

  @override
  String get rangeStart => 'البداية';

  @override
  String get rangeEnd => 'النهاية';

  @override
  String get rangeStartMore => 'آية قبلها';

  @override
  String get rangeStartLess => 'بدون أول آية';

  @override
  String get rangeEndMore => 'آية بعدها';

  @override
  String get rangeEndLess => 'بدون آخر آية';

  @override
  String get rangeOpen => 'اختر من النص';

  @override
  String get rangePickTitle => 'اختيار الآيات';

  @override
  String get rangeGoTo => 'اذهب إلى آية';

  @override
  String get rangePickHint => 'اضغط آيات متتالية';

  @override
  String get rangeApartTitle => 'الآيات لا بد أن تكون متتالية';

  @override
  String rangeApartBody(String surah, String ayah) {
    return 'سيُلغى اختيارك الحالي، وتُختار من سورة $surah الآية $ayah وحدها. يمكنك بعدها اختيار ما يليها.';
  }

  @override
  String rangeApartOnly(String ayah) {
    return 'اختيار الآية $ayah فقط';
  }

  @override
  String get rangeApartKeep => 'الإبقاء على اختياري';

  @override
  String get rangeDone => 'تم';

  @override
  String get shareTextShort => 'نص';

  @override
  String get printShort => 'طباعة';

  @override
  String get copyText => 'نسخ';

  @override
  String get ayahsCopied => 'تم النسخ';

  @override
  String get shareFailed => 'تعذّرت المشاركة';

  @override
  String shareGetApp(String app) {
    return 'حمّل تطبيق $app:';
  }

  @override
  String shareAppMessage(String app) {
    return 'أنصحك بتطبيق $app: المصحف والأذكار ومواقيت الصلاة في مكان واحد.';
  }

  @override
  String get shareApp => 'شارك التطبيق';

  @override
  String get shareAppHint => 'أرسل رابط التطبيق لمن تحب';

  @override
  String get rateApp => 'قيّم التطبيق';

  @override
  String get rateAppHint => 'شاركنا رأيك في صفحة التطبيق بالمتجر';

  @override
  String get ratePageFailed => 'تعذّر فتح صفحة المتجر';

  @override
  String ratePromptTitle(String app) {
    return 'هل أعجبك $app؟';
  }

  @override
  String get ratePromptBody =>
      'تقييمك في المتجر يساعد غيرك على الوصول إلى التطبيق.';

  @override
  String get ratePromptRate => 'قيّم';

  @override
  String get ratePromptLater => 'ليس الآن';

  @override
  String get ratePromptNever => 'لا تسأل مجددًا';

  @override
  String get tasbihTitle => 'المسبحة';

  @override
  String get tasbihTileSubtitle => 'عدّ أذكارك بأهداف ودورات وإجمالي اليوم';

  @override
  String get tasbihKeywords =>
      'تسبيح, مسبحة, سبحة, عداد, عد, ذكر, أذكار, استغفار, تسبيحات, تسابيح, عدّاد';

  @override
  String get tasbihFreeName => 'عدّ حر';

  @override
  String get tasbihChooseDhikr => 'اختر ذكرًا';

  @override
  String get tasbihChooseHint => 'المس لاختيار ذكر، أو لكتابة ذكرك';

  @override
  String tasbihCountLabel(String count) {
    return 'العدد $count. المس لتزيد واحدًا.';
  }

  @override
  String tasbihOutOf(String target) {
    return 'من $target';
  }

  @override
  String tasbihLapsDone(int count, String number) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$number دورة كاملة',
      few: '$number دورات كاملة',
      two: 'دورتان كاملتان',
      one: 'دورة كاملة',
      zero: 'لا دورة كاملة بعد',
    );
    return '$_temp0';
  }

  @override
  String get tasbihTodayLabel => 'اليوم';

  @override
  String tasbihToday(String count) {
    return 'اليوم: $count';
  }

  @override
  String get tasbihTargetFree => 'حر';

  @override
  String get tasbihTargetLabel => 'الهدف';

  @override
  String get tasbihUndo => 'تراجع عن آخر عدّة';

  @override
  String get tasbihReset => 'ابدأ من جديد';

  @override
  String get tasbihResetTitle => 'تبدأ هذا العدّ من جديد؟';

  @override
  String get tasbihResetMessage =>
      'يرجع عدّ هذا الذكر إلى الصفر، ويبقى إجمال اليوم.';

  @override
  String get tasbihResetKeep => 'أبقِ العدّ';

  @override
  String get tasbihShare => 'شارك العدّ';

  @override
  String tasbihShareMessage(String dhikr, String count) {
    return '$dhikr\nعددتُه $count مرة.';
  }

  @override
  String get tasbihStats => 'الإحصاءات والخيارات';

  @override
  String get tasbihStreak => 'أيام متتالية';

  @override
  String tasbihStreakDays(int count, String number) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$number يومًا',
      few: '$number أيام',
      two: 'يومان',
      one: 'يوم',
      zero: 'لا شيء بعد',
    );
    return '$_temp0';
  }

  @override
  String get tasbihGoal => 'الهدف اليومي';

  @override
  String get tasbihGoalOff => 'بلا هدف';

  @override
  String tasbihGoalValue(String count) {
    return '$count في اليوم';
  }

  @override
  String get tasbihGoalMore => 'ارفع الهدف';

  @override
  String get tasbihGoalLess => 'اخفض الهدف';

  @override
  String get tasbihGoalReached => 'بلغتَ هدف اليوم';

  @override
  String get tasbihLastWeek => 'آخر سبعة أيام';

  @override
  String get tasbihEachDhikr => 'عدّ كل ذكر';

  @override
  String get tasbihKeepAwake => 'أبقِ الشاشة مضاءة';

  @override
  String get tasbihKeepAwakeHint => 'ما دامت المسبحة مفتوحة';

  @override
  String get tasbihSound => 'نقرة عند كل عدّة';

  @override
  String get tasbihSoundHint =>
      'نقرة خفيفة، ونغمة عند اكتمال الدورة أو الهدف. تتبع إعدادات الصامت وأصوات اللمس في الهاتف';

  @override
  String get tasbihSoundFromSettings => 'مفعّلة لكل العدّ من إعدادات التطبيق';

  @override
  String get tasbihOnThisPhone => 'العدّ محفوظ على هذا الهاتف وحده.';

  @override
  String get tasbihFromAdhkar => 'من الأذكار';

  @override
  String get tasbihOwnHint => 'اكتب ذكرًا';

  @override
  String get tasbihUseOwn => 'استعمله';

  @override
  String get tasbihSearchHint => 'ابحث في الأذكار';

  @override
  String get tasbihNothingFound => 'لا نتيجة';

  @override
  String shareLimit(String count) {
    return 'حتى $count آية في المرة الواحدة';
  }

  @override
  String get shareSurah => 'السورة';

  @override
  String sharePicture(String index, String count) {
    return 'صورة $index من $count';
  }

  @override
  String get sharePicturesField => 'عدد الصور';

  @override
  String get sharePicturesFewer => 'صورة أقل';

  @override
  String get sharePicturesMore => 'صورة أكثر';

  @override
  String get sharePicturesAuto => 'تلقائي';

  @override
  String surahAyah(String surah, String ayah) {
    return '$surah $ayah';
  }

  @override
  String get readerListenFollow => 'تابِع التلاوة';

  @override
  String get readerFollowReciter => 'تتبّع القارئ';

  @override
  String get playerFollowInMushaf => 'تابِع في المصحف';

  @override
  String get ayahListenFromHere => 'استمع من هنا';

  @override
  String get readerListenAction => 'استمع';

  @override
  String get selectAyahs => 'تحديد أكثر من آية';

  @override
  String get selectionHint => 'اضغط على آخر آية تريدها، ولو في صفحة أخرى';

  @override
  String selectionCount(int count, String number) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$number آية',
      few: '$number آيات',
      two: 'آيتان',
      one: 'آية واحدة',
    );
    return '$_temp0';
  }

  @override
  String get cancelSelection => 'إلغاء التحديد';

  @override
  String selectionLimitReached(String count) {
    return 'هذا أقصى عدد في المرة الواحدة: $count آية';
  }

  @override
  String ayahRange(String first, String last) {
    return '$first–$last';
  }

  @override
  String pageRange(String first, String last) {
    return 'الصفحات $first–$last';
  }

  @override
  String ayahShareReference(String surah, String ayahs, String page) {
    return '[$surah: $ayahs · $page]';
  }

  @override
  String get previousAyah => 'الآية السابقة';

  @override
  String get nextAyah => 'الآية التالية';

  @override
  String get addBookmark => 'إضافة علامة';

  @override
  String get removeBookmark => 'إزالة العلامة';

  @override
  String get bookmarkAdded => 'تمت إضافة العلامة';

  @override
  String get bookmarkRemoved => 'تمت إزالة العلامة';

  @override
  String get undo => 'تراجع';

  @override
  String get nextPage => 'الصفحة التالية';

  @override
  String get previousPage => 'الصفحة السابقة';

  @override
  String get realisticPageTurn => 'تقليب واقعي للصفحات';

  @override
  String get pageTurnAuto => 'تلقائي';

  @override
  String get pageTurnAutoDescription =>
      'كالورق مع الصفحتين المتقابلتين وعلى الجهاز اللوحي، وانزلاق بسيط على الهاتف.';

  @override
  String get pageTurnOn => 'مفعّل';

  @override
  String get pageTurnOnDescription => 'تنثني الصفحة وتنقلب كالورق دائمًا.';

  @override
  String get pageTurnOff => 'متوقف';

  @override
  String get pageTurnOffDescription => 'تنزلق الصفحات ببساطة دائمًا.';

  @override
  String get readerMode => 'طريقة العرض';

  @override
  String get readerModeText => 'نص مكتوب';

  @override
  String get readerModePrinted => 'المصحف المطبوع';

  @override
  String get readerModeDescription =>
      'المصحف المطبوع يُنزَّل صفحة صفحة ويُحفظ على الجهاز، والنص المكتوب موجود في التطبيق بكل الروايات.';

  @override
  String get readerPageLayout => 'تخطيط الصفحات';

  @override
  String get readerPageLayoutAuto => 'تلقائي';

  @override
  String get readerPageLayoutSingle => 'صفحة واحدة';

  @override
  String get readerPageLayoutSpread => 'صفحتان متقابلتان';

  @override
  String get surahFrame => 'إطار اسم السورة';

  @override
  String get surahFrameCartouche => 'مُدبَّب';

  @override
  String get surahFrameClassic => 'كلاسيكي';

  @override
  String get surahFrameArch => 'مُقوَّس';

  @override
  String get surahFrameMinimal => 'بسيط';

  @override
  String get readerOrientation => 'اتجاه القراءة';

  @override
  String get readerOrientationAuto => 'تلقائي';

  @override
  String get readerOrientationPortrait => 'رأسي';

  @override
  String get readerOrientationLandscape => 'أفقي';

  @override
  String get readerOrientationDescription =>
      'في الوضع التلقائي يدور المصحف مع دوران الهاتف.';

  @override
  String get printedPageError =>
      'تعذّر تحميل الصفحة من الخادم. حاول مرة أخرى بعد قليل.';

  @override
  String get printedPageDownload => 'نزّل الرواية كلها';

  @override
  String get printedPageOffline =>
      'لا يوجد إنترنت الآن، وهذه الصفحة لم تُحفظ على هاتفك بعد. الصفحات التي فتحتها من قبل تعمل بلا إنترنت. اتصل بالإنترنت وحاول مرة أخرى، أو نزّل الرواية كلها.';

  @override
  String printedPageLabel(String number) {
    return 'الصفحة $number من المصحف المطبوع';
  }

  @override
  String get offlineMushaf => 'المصحف دون اتصال';

  @override
  String get offlineMushafIntro =>
      'نزّل صفحات المصحف المطبوع لتقرأه بلا إنترنت. يستمر التحميل حتى لو أغلقت التطبيق، ويُتحقق من كل صفحة قبل عرضها.';

  @override
  String packNotDownloaded(String size) {
    return 'غير محمّل · نحو $size ميجابايت';
  }

  @override
  String get packStateError => 'تعذّرت قراءة حالة التحميل';

  @override
  String get mushafEdition => 'الرواية';

  @override
  String get editionLimitedNote =>
      'العلامات والبحث على رواية حفص. وفي الروايات الأخرى تُنسخ الآية وتُشارك ويُقرأ تفسيرها.';

  @override
  String get editionInUse => 'تُقرأ الآن';

  @override
  String get offlinePickHint =>
      'اضغط على رواية لتقرأ بها. تعمل دون تحميل ما دام الإنترنت متاحًا.';

  @override
  String get packChecking => 'جارٍ التحقق مما على الجهاز…';

  @override
  String packDownloading(String percent) {
    return 'جارٍ التحميل · $percent٪';
  }

  @override
  String packPartial(String percent) {
    return 'تحميل جزئي · $percent٪';
  }

  @override
  String get packReady => 'جاهز دون اتصال';

  @override
  String get packDownload => 'تحميل';

  @override
  String get packResume => 'متابعة';

  @override
  String get packCancel => 'إلغاء';

  @override
  String get packPause => 'إيقاف مؤقت';

  @override
  String packPausedState(String percent, String size) {
    return 'متوقف مؤقتًا · $percent٪ · $size م.ب على الجهاز';
  }

  @override
  String packFailedState(String size) {
    return 'توقف التحميل · طلبك محفوظ · $size م.ب على الجهاز';
  }

  @override
  String packNoInternetState(String size) {
    return 'لا يوجد إنترنت · طلبك محفوظ · $size م.ب على الجهاز';
  }

  @override
  String packNoInternetMessage(String name) {
    return 'توقف تحميل $name بسبب الإنترنت. طلبك محفوظ، وستتم إعادة المحاولة عند توفر الإنترنت.';
  }

  @override
  String packStoppedMessage(String name) {
    return 'توقف تحميل $name. طلبك محفوظ، وستتم إعادة المحاولة.';
  }

  @override
  String packDownloadingSize(String percent, String size) {
    return 'جارٍ التحميل · $percent٪ من $size م.ب';
  }

  @override
  String packStopTitle(String name) {
    return 'إيقاف تحميل $name؟';
  }

  @override
  String packStopBody(String pages, String size) {
    return 'الملفات التي نزلت ($pages ملفًا، $size م.ب) تبقى محفوظة وتعمل دون اتصال. لا يُحذف شيء، ويمكنك المتابعة لاحقًا من حيث توقف التحميل.';
  }

  @override
  String get packStopConfirm => 'إيقاف التحميل';

  @override
  String get packStopKeep => 'متابعة التحميل';

  @override
  String packProgressLabel(String name, String state) {
    return '$name، $state';
  }

  @override
  String get packDelete => 'حذف';

  @override
  String packDownloadTitle(String name) {
    return 'تحميل $name؟';
  }

  @override
  String packDownloadBody(String size) {
    return 'يستهلك نحو $size ميجابايت من البيانات والتخزين. يكمل التحميل في الخلفية حتى بعد إغلاق التطبيق.';
  }

  @override
  String get packStartError =>
      'تعذّر بدء التحميل. تحقق من الاتصال وحاول مرة أخرى.';

  @override
  String packNotifyRunningTitle(String name) {
    return 'جارٍ تحميل $name';
  }

  @override
  String get packNotifyRunningBody =>
      'يُحفظ كل جزء فور وصوله، فتعمل صفحاته حتى لو توقف التحميل.';

  @override
  String packNotifyCompleteTitle(String name) {
    return 'تم تحميل $name';
  }

  @override
  String get packNotifyCompleteBody => 'يعمل الآن دون اتصال.';

  @override
  String packNotifyErrorTitle(String name) {
    return 'تعذّر إكمال $name';
  }

  @override
  String get packNotifyErrorBody =>
      'طلبك محفوظ، وستتم إعادة المحاولة عند توفر الإنترنت.';

  @override
  String packInstallingProgress(String percent) {
    return 'جارٍ تجهيز الصفحات والتحقق منها · $percent٪';
  }

  @override
  String get nextSurah => 'السورة التالية';

  @override
  String get goToPage => 'الانتقال إلى صفحة';

  @override
  String get goToPageAction => 'انتقال';

  @override
  String get goToPageAll => 'كل الصفحات';

  @override
  String get goToPageSaved => 'المحفوظة على الهاتف';

  @override
  String get fineScrub => 'تمرير دقيق';

  @override
  String get scrubCancelHint => 'اسحب لأعلى للإلغاء';

  @override
  String get scrubCancelNow => 'ارفع إصبعك للإلغاء';

  @override
  String get scrubberOpen => 'تصفّح الصفحات';

  @override
  String get scrubberClose => 'إغلاق شريط الصفحات';

  @override
  String scrubberPlace(String surah, String juz) {
    return '$surah · $juz';
  }

  @override
  String pageOfTotal(String page, String total) {
    return 'صفحة $page من $total';
  }

  @override
  String get bookmarkPage => 'إضافة علامة للصفحة';

  @override
  String get removePageBookmark => 'إزالة علامة الصفحة';

  @override
  String get packStorageInfo =>
      'تُحفظ المصاحف المحمّلة في مساحة التطبيق الخاصة وليست في الذاكرة المؤقتة، فلا يمسحها تنظيف الذاكرة المؤقتة. ولا تدخل في النسخ الاحتياطي، وتُزال عند حذفها من هنا أو عند حذف التطبيق.';

  @override
  String packOnDevice(String size) {
    return 'على الجهاز: $size ميجابايت';
  }

  @override
  String savedPagesOf(int count, String formatted, String total) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$formatted صفحة من $total على هاتفك',
      many: '$formatted صفحة من $total على هاتفك',
      few: '$formatted صفحات من $total على هاتفك',
      two: 'صفحتان من $total على هاتفك',
      one: 'صفحة واحدة من $total على هاتفك',
      zero: 'لا صفحات منها على هاتفك بعد',
    );
    return '$_temp0';
  }

  @override
  String get savedPagesWhole => 'كاملة على هاتفك';

  @override
  String get savedPagesWholeNote =>
      'كل صفحاتها على هاتفك، فتُقرأ كلها بلا إنترنت.';

  @override
  String savedPagesSize(String size) {
    return '$size ميجابايت';
  }

  @override
  String get savedPagesManage => 'إدارة التنزيل';

  @override
  String get savedPagesError => 'تعذّرت معرفة الصفحات المحفوظة على هاتفك.';

  @override
  String savedPagesNoneTitle(String reading) {
    return 'لا شيء من رواية $reading على هاتفك بعد';
  }

  @override
  String get savedPagesNoneBody =>
      'كل صفحة تفتحها تُحفظ على هاتفك لتقرأها بعد ذلك بلا إنترنت. ويمكنك أيضًا تنزيل الرواية كلها مرة واحدة.';

  @override
  String get savedPagesDownloadRest => 'نزّل باقي الرواية';

  @override
  String get savedPagesByJuz => 'حسب الأجزاء';

  @override
  String savedJuzLabel(String juz, String saved, String total) {
    return 'الجزء $juz، المحفوظ منه $saved من $total';
  }

  @override
  String get savedPagesRuns => 'الصفحات المحفوظة';

  @override
  String savedRunCount(int count, String formatted) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$formatted صفحة',
      many: '$formatted صفحة',
      few: '$formatted صفحات',
      two: 'صفحتان',
      one: 'صفحة واحدة',
    );
    return '$_temp0';
  }

  @override
  String get savedHere => 'أنت هنا';

  @override
  String packDeleteWarnTitle(String name) {
    return 'حذف $name من هذا الجهاز؟';
  }

  @override
  String packDeleteWarnBody(String pages, String size) {
    return 'سيُحذف $pages ملف ($size ميجابايت) نهائيًا. لن يعمل المصحف المطبوع دون إنترنت حتى تحمّله من جديد.';
  }

  @override
  String get packDeleteAck => 'أفهم ذلك وأريد الحذف';

  @override
  String get packDeletePermanently => 'حذف نهائي';

  @override
  String get printedFallbackNotice =>
      'تعذّر تحميل الصفحة المطبوعة، فيُعرض نصها.';

  @override
  String get printedBackOnline => 'عاد الإنترنت، وعاد المصحف المطبوع.';

  @override
  String get readerTextUntilOnline =>
      'يُعرض النص المكتوب لأن الصفحات المطبوعة تحتاج الإنترنت، ويعود المصحف المطبوع حين يعود الإنترنت. لتقرأه مطبوعًا دون إنترنت نزّله من «المصحف دون اتصال».';

  @override
  String get adhanExactNote =>
      'بدون «المنبّهات الدقيقة» لا يعمل الأذان، ويصل بدلًا منه إشعار عادي قد يتأخر كثيرًا.';

  @override
  String get adhanBatteryNote =>
      'قد يمنع توفير البطارية الأذان أو يؤخّره. افتح إعدادات التطبيق، ثم «البطارية»، واختر «غير مقيّد» (وفي بعض الهواتف: «بلا قيود»، أو فعّل «التشغيل التلقائي»).';

  @override
  String get adhanBatteryAction => 'فتح إعدادات التطبيق';

  @override
  String get adhanAutostartNote =>
      'في هواتف هواوي وشاومي وأوبو وفيفو وأمثالها: اسمح للتطبيق أيضًا بالتشغيل التلقائي وفي الخلفية، وإلا توقّف الأذان والتنبيهات بعد إعادة تشغيل الهاتف حتى تفتح التطبيق.';

  @override
  String get alarmsAutostartNote =>
      'في هواتف هواوي وشاومي وأوبو وفيفو وأمثالها: اسمح للتطبيق أيضًا بالتشغيل التلقائي وفي الخلفية، وإلا توقّف المنبه بعد إعادة تشغيل الهاتف حتى تفتح التطبيق.';

  @override
  String get adhanAutostartAction => 'السماح بالتشغيل التلقائي';

  @override
  String get prayerSoonCountdownSwitch => 'عدّ تنازلي حتى الأذان';

  @override
  String get prayerSoonCountdownHint =>
      'يبقى التذكير ظاهرًا وفيه عدّاد كبير للوقت الباقي بالثواني حتى الأذان، ثم يختفي وحده. وزر «إزالة» فيه يُخفيه فورًا.';

  @override
  String prayerSoonCountdownBody(String time) {
    return 'باقي على الأذان · الساعة $time';
  }

  @override
  String get prayerSoonDismiss => 'إزالة';

  @override
  String get fastingChannelName => 'صيام السنة';

  @override
  String get fastingReminderTitle => 'صيام سنة غدًا';

  @override
  String get fastingMonday => 'غدًا الاثنين، ومن السنة صيامه.';

  @override
  String get fastingThursday => 'غدًا الخميس، ومن السنة صيامه.';

  @override
  String fastingWhiteDay(String day) {
    return 'غدًا اليوم $day من الشهر الهجري، وهو من الأيام البيض التي يُسنّ صيامها.';
  }

  @override
  String get fastingArafah => 'غدًا يوم عرفة، ويُسنّ صيامه لغير الحاج.';

  @override
  String get fastingTasua =>
      'غدًا تاسوعاء، التاسع من محرم، ويُسنّ صيامه مع عاشوراء.';

  @override
  String get fastingAshura => 'غدًا عاشوراء، العاشر من محرم، ويُسنّ صيامه.';

  @override
  String get fastingShawwal =>
      'يُسنّ صيام ستة أيام من شوال بعد العيد، ويمكنك البدء من الغد.';

  @override
  String get fastingSection => 'صيام السنة';

  @override
  String get fastingSectionHint =>
      'تذكير مساء اليوم السابق. التواريخ الهجرية حسب تقويم أم القرى، وقد تختلف يومًا عن رؤية الهلال في بلدك، لذلك لا يأتي تذكير في يوم قد يكون عيدًا عندك.';

  @override
  String get fastingMondayThursday => 'الاثنين والخميس';

  @override
  String get fastingWhiteDays => 'الأيام البيض';

  @override
  String fastingWhiteDaysHint(String first, String second, String third) {
    return '$first و$second و$third من كل شهر هجري';
  }

  @override
  String get fastingArafahSwitch => 'يوم عرفة';

  @override
  String get fastingAshuraSwitch => 'تاسوعاء وعاشوراء';

  @override
  String get fastingShawwalSwitch => 'ست من شوال';

  @override
  String fastingNext(String date) {
    return 'القادم: $date';
  }

  @override
  String get notificationSettings => 'الإعدادات';

  @override
  String get printedBackSaved =>
      'صفحات المصحف المطبوع كلها على هاتفك الآن، فعاد العرض إليه، بإنترنت أو بدونه.';

  @override
  String get printedReadText => 'اقرأ النص المكتوب';

  @override
  String get printedSlowNotice => 'الصفحة المطبوعة تتأخر، فيُعرض نصها حتى تصل.';

  @override
  String get printedPageSlowTitle => 'الصفحة تتأخر';

  @override
  String get printedPageSlow =>
      'ما زالت في الطريق. انتظر قليلًا، أو حاول مرة أخرى.';

  @override
  String printedSavedIn(String reading) {
    return 'هذه الصفحة محفوظة برواية $reading، اعرضها';
  }

  @override
  String printedNearestSaved(String page) {
    return 'اذهب إلى أقرب صفحة محفوظة (صفحة $page)';
  }

  @override
  String get printedAllSaved => 'اعرض الصفحات المحفوظة';

  @override
  String printedShownIn(String reading) {
    return 'تُعرض الآن رواية $reading، وهذه الصفحة منها محفوظة على هاتفك.';
  }

  @override
  String printedPageSavedIn(String reading) {
    return 'هذه الصفحة محفوظة برواية $reading.';
  }

  @override
  String get printedShowSaved => 'اعرضها';

  @override
  String get prayerTuningTitle => 'ضبط المواقيت';

  @override
  String get prayerTuningTileSubtitle =>
      'تقديم أو تأخير كل صلاة، والتوقيت الصيفي، والارتفاع، والتاريخ الهجري';

  @override
  String get prayerTuningOffsetsTitle => 'تقديم وتأخير الصلوات';

  @override
  String get prayerTuningOffsetsHint =>
      'دقائق تُضاف إلى وقت كل صلاة أو تُنقص منه، وتتبعها التنبيهات والأذان والأدوات. الصفر هو الوقت المحسوب.';

  @override
  String get prayerTuningAsCalculated => 'كما هو محسوب';

  @override
  String prayerTuningEarlier(String minutes) {
    return 'تقديم $minutes';
  }

  @override
  String prayerTuningLater(String minutes) {
    return 'تأخير $minutes';
  }

  @override
  String get prayerTuningEarlierButton => 'تقديم دقيقة';

  @override
  String get prayerTuningLaterButton => 'تأخير دقيقة';

  @override
  String get prayerTuningResetAll => 'إعادة كل الصلوات للوقت المحسوب';

  @override
  String get prayerTuningDaylightTitle => 'التوقيت الصيفي';

  @override
  String get prayerTuningDaylightHint =>
      'الأوقات تتبع ساعة هاتفك. إن كانت ساعته على غير توقيت مكانك (صيفي وهو شتوي، أو العكس) فاختر هنا الصحيح.';

  @override
  String get prayerTuningDaylightAuto => 'حسب الهاتف';

  @override
  String get prayerTuningDaylightSummer => 'صيفي';

  @override
  String get prayerTuningDaylightWinter => 'شتوي';

  @override
  String get prayerTuningPhoneSummer => 'ساعة هاتفك الآن على التوقيت الصيفي.';

  @override
  String get prayerTuningPhoneWinter =>
      'ساعة هاتفك الآن على التوقيت الشتوي (القياسي).';

  @override
  String get prayerTuningDaylightShifted =>
      'الأوقات مُزاحة ساعة كاملة عن ساعة هاتفك.';

  @override
  String get prayerTuningElevationTitle => 'الارتفاع عن سطح البحر';

  @override
  String get prayerTuningElevationHint =>
      'يؤثر على الشروق والمغرب (والعشاء في أم القرى وقطر). المقصود ارتفاعك فوق الأفق الذي تراه لا فوق البحر، فاتركه بلا حساب إلا إن كنت ترى الأفق من مكان عالٍ كقمة أو برج.';

  @override
  String get prayerTuningElevationStatus => 'في الحساب';

  @override
  String get prayerTuningElevationOff => 'غير محسوب';

  @override
  String prayerTuningElevationAuto(String metres) {
    return 'تلقائي: $metres';
  }

  @override
  String get prayerTuningElevationAutoUnknown => 'تلقائي، بلا قراءة';

  @override
  String get prayerTuningElevationEdit => 'تعديل';

  @override
  String get prayerTuningElevationChoiceOff => 'لا يُحسب';

  @override
  String get prayerTuningElevationChoiceOffHint => 'مواقيت مستوى سطح البحر';

  @override
  String get prayerTuningElevationChoiceAuto => 'تلقائي من الهاتف';

  @override
  String get prayerTuningElevationChoiceManual => 'أكتب الارتفاع بنفسي';

  @override
  String get prayerTuningElevationField => 'الارتفاع بالمتر';

  @override
  String prayerTuningElevationDevice(String metres) {
    return 'قراءة GPS: $metres (تقريبية)';
  }

  @override
  String get prayerTuningElevationNone =>
      'لم يعطِ الهاتف ارتفاعًا، فيبقى الحساب عند مستوى سطح البحر.';

  @override
  String get prayerTuningElevationSave => 'حفظ';

  @override
  String prayerTuningElevationInvalid(String min, String max) {
    return 'اكتب رقمًا من $min إلى $max';
  }

  @override
  String prayerTuningElevationEffect(String minutes) {
    return 'الشروق أبكر والمغرب أبعد بنحو $minutes.';
  }

  @override
  String metersCount(String number) {
    return '$number م';
  }

  @override
  String get prayerTuningHijriTitle => 'تعديل التاريخ الهجري';

  @override
  String get prayerTuningHijriHint =>
      'التقويم المحسوب قد يختلف يومًا أو يومين عن رؤية الهلال في بلدك. التعديل يغيّر التاريخ المعروض وتذكيرات الصيام.';

  @override
  String prayerTuningHijriToday(String date) {
    return 'اليوم: $date';
  }

  @override
  String get prayerTuningHijriNone => 'كما في التقويم';

  @override
  String prayerTuningHijriForward(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count أيام للأمام',
      two: 'يومان للأمام',
      one: 'يوم للأمام',
    );
    return '$_temp0';
  }

  @override
  String prayerTuningHijriBack(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count أيام للخلف',
      two: 'يومان للخلف',
      one: 'يوم للخلف',
    );
    return '$_temp0';
  }

  @override
  String get prayerTuningHijriBackButton => 'يوم للخلف';

  @override
  String get prayerTuningHijriForwardButton => 'يوم للأمام';

  @override
  String get prayerTuningNeedsPlace =>
      'اختر مكانك أولًا، فالضبط يكون على مواقيت مكانك.';

  @override
  String get customReminderBody => 'تذكير أضفته بنفسك.';

  @override
  String get customReminderChannel => 'تذكيراتي';

  @override
  String get myRemindersTitle => 'تذكيراتي';

  @override
  String get myRemindersHint =>
      'تذكيرات تكتبها بنفسك: يومية أو أسبوعية أو شهرية، بوقت واحد أو أكثر.';

  @override
  String get myRemindersEmpty =>
      'لم تضف تذكيرًا بعد. أضف أول تذكير: دواء، أو ورد، أو موعد، أو صلة رحم.';

  @override
  String get reminderAdd => 'إضافة تذكير';

  @override
  String reminderLimit(String count) {
    return 'وصلت إلى الحد الأقصى ($count تذكيرًا). احذف تذكيرًا لتضيف غيره.';
  }

  @override
  String get remindersAdhkarSection => 'الأذكار اليومية';

  @override
  String get reminderEveryDay => 'كل يوم';

  @override
  String reminderWeeklyOn(String days) {
    return 'كل $days';
  }

  @override
  String reminderMonthlyOn(String day) {
    return 'يوم $day من كل شهر';
  }

  @override
  String reminderSummary(String when, String times) {
    return '$when · $times';
  }

  @override
  String get reminderNewTitle => 'تذكير جديد';

  @override
  String get reminderEditTitle => 'تعديل التذكير';

  @override
  String get reminderTitleField => 'عنوان التذكير';

  @override
  String get reminderTitleHint => 'مثال: الدواء، ورد القرآن، صلة الرحم';

  @override
  String get reminderNoteField => 'ما يظهر تحت العنوان (اختياري)';

  @override
  String get reminderRepeatLabel => 'كم مرة يتكرر؟';

  @override
  String get reminderRepeatDaily => 'يوميًا';

  @override
  String get reminderRepeatWeekly => 'أسبوعيًا';

  @override
  String get reminderRepeatMonthly => 'شهريًا';

  @override
  String get reminderDaysLabel => 'في أي الأيام؟';

  @override
  String get reminderMonthDayLabel => 'في أي يوم من الشهر؟';

  @override
  String reminderMonthDayHint(String max) {
    return 'الأيام حتى $max فقط، لأن كل الشهور فيها هذه الأيام.';
  }

  @override
  String get reminderTimesLabel => 'في أي وقت؟';

  @override
  String get reminderTimesHint => 'يمكنك إضافة أكثر من وقت في اليوم الواحد.';

  @override
  String get reminderAddTime => 'إضافة وقت';

  @override
  String get reminderRemoveTime => 'حذف هذا الوقت';

  @override
  String reminderTimesLimit(String count) {
    return 'الحد الأقصى $count أوقات في اليوم.';
  }

  @override
  String reminderFirstAt(String when) {
    return 'أول تذكير: $when';
  }

  @override
  String get reminderSave => 'حفظ التذكير';

  @override
  String get reminderAtTimes => 'أوقات محددة';

  @override
  String get reminderEverySoOften => 'كل فترة';

  @override
  String get reminderEveryLabel => 'كل';

  @override
  String get reminderEvery30 => 'نصف ساعة';

  @override
  String get reminderEvery60 => 'ساعة';

  @override
  String get reminderEvery120 => 'ساعتين';

  @override
  String get reminderEvery180 => 'ثلاث ساعات';

  @override
  String get reminderFrom => 'من';

  @override
  String get reminderUntil => 'إلى';

  @override
  String reminderRepeatsCount(String count) {
    return 'عدد المرات في اليوم: $count';
  }

  @override
  String reminderProblemRepeats(String count) {
    return 'كثير على الهاتف. قصّر المدة أو باعد بين المرات (الحد $count في اليوم).';
  }

  @override
  String reminderEveryRange(String every, String from, String until) {
    return 'كل $every، من $from إلى $until';
  }

  @override
  String reminderIphoneShare(String count) {
    return 'الآيفون يحتفظ بعدد محدود من الإشعارات: تذكيراتك كلها لا تزيد على $count مرة في اليوم.';
  }

  @override
  String get reminderSoundLabel => 'صوت التذكير';

  @override
  String get reminderSoundPhone => 'صوت الهاتف';

  @override
  String get reminderSoundSpoken => 'قراءة النص';

  @override
  String get reminderSoundFile => 'ملف صوتي';

  @override
  String get reminderSpokenField => 'النص المنطوق';

  @override
  String get reminderSpokenHint => 'شكّل الكلمات إن نُطقت خطأ.';

  @override
  String get reminderListen => 'استمع';

  @override
  String get reminderPickFile => 'اختر صوتًا من الهاتف';

  @override
  String get reminderSoundNoVoice =>
      'ليس في هاتفك صوت عربي للقراءة. اختر ملفًا صوتيًا بدلًا منه.';

  @override
  String get reminderSoundFailed => 'تعذّر تجهيز الصوت. جرّب غيره.';

  @override
  String get reminderSoundMissing => 'اختر الصوت أولًا.';

  @override
  String get reminderSoundIphoneLimit => 'يشغّل الآيفون أول ٣٠ ثانية فقط.';

  @override
  String get reminderDelete => 'حذف التذكير';

  @override
  String reminderDeleteConfirm(String title) {
    return 'تحذف تذكير «$title»؟';
  }

  @override
  String get reminderDeleteYes => 'نعم، احذفه';

  @override
  String get reminderProblemTitle => 'اكتب عنوانًا للتذكير.';

  @override
  String get reminderProblemTime => 'أضف وقتًا واحدًا على الأقل.';

  @override
  String get reminderProblemDay => 'اختر يومًا واحدًا على الأقل.';

  @override
  String reminderProblemMoments(String count) {
    return 'أوقات كثيرة في أيام كثيرة. قلّل منها (الحد $count مرة في الأسبوع أو الشهر).';
  }

  @override
  String get reminderOff => 'متوقف';

  @override
  String get reminderKeep => 'لا، أبقِه';

  @override
  String iqamaTitle(String prayer) {
    return 'إقامة صلاة $prayer';
  }

  @override
  String get iqamaBody => 'قد قامت الصلاة، قد قامت الصلاة';

  @override
  String get iqamaChannelName => 'إقامة الصلاة';

  @override
  String get iqamaPageTitle => 'الإقامة';

  @override
  String get iqamaTileSubtitle =>
      'تنبيه عند إقامة كل صلاة، تضبط وقته بعد الأذان';

  @override
  String get iqamaIntro =>
      'عند الإقامة يصلك تنبيه بعبارة «قد قامت الصلاة، قد قامت الصلاة»، لا الإقامة كاملة. تضبط هنا كم دقيقة بعد الأذان تقام كل صلاة في مسجدك، وتُحسب من وقت الأذان لا من انتهاء صوته.';

  @override
  String get iqamaSwitch => 'تنبيه الإقامة';

  @override
  String get iqamaSwitchHint => 'يأتيك عند إقامة الصلوات الخمس.';

  @override
  String get iqamaSoundSwitch => 'صوت التنبيه';

  @override
  String get iqamaSoundHint => 'أوقفه ليأتي التنبيه صامتًا.';

  @override
  String get iqamaCountdownSwitch => 'عدّ تنازلي حتى الإقامة';

  @override
  String get iqamaCountdownHint =>
      'من وقت الأذان يظهر إشعار صامت فيه الوقت الباقي على الإقامة بالثواني، ويختفي وحده عندها.';

  @override
  String get prayerSoonCountdownHintIos =>
      'عدّاد للأذان على شاشة القفل والجزيرة العلوية. افتح التطبيق كل يوم ليظل يظهر.';

  @override
  String get iqamaCountdownHintIos =>
      'من الأذان: الباقي على الإقامة على شاشة القفل والجزيرة العلوية. افتح التطبيق كل يوم ليظل يظهر.';

  @override
  String get prayerActivityOff =>
      '«الأنشطة المباشرة» متوقفة لهذا التطبيق في إعدادات الآيفون. شغّلها ليظهر العدّاد.';

  @override
  String iqamaCountdownTitle(String prayer) {
    return 'إقامة صلاة $prayer';
  }

  @override
  String iqamaCountdownBody(String time) {
    return 'باقي على الإقامة · الساعة $time';
  }

  @override
  String get iqamaCountdownChannelName => 'العدّ حتى الإقامة';

  @override
  String get iqamaTimesTitle => 'كم بعد الأذان؟';

  @override
  String get iqamaTimesHint =>
      'شغّل إقامة كل صلاة أو أوقفها بمفردها. المعتاد أطول بعد الفجر وأقصر بعد المغرب؛ اضبط كل صلاة على ما تقام به في مسجدك.';

  @override
  String iqamaAfterLine(String minutes) {
    return 'بعد الأذان بـ $minutes';
  }

  @override
  String iqamaAt(String time) {
    return 'الإقامة $time';
  }

  @override
  String get iqamaEarlierButton => 'تقليل دقيقة';

  @override
  String get iqamaLaterButton => 'زيادة دقيقة';

  @override
  String get iqamaPrayerOff => 'متوقفة لهذه الصلاة';

  @override
  String get iqamaNoneOnFriday =>
      'اليوم جمعة: لا تنبيه إقامة، فبعد الأذان الخطبة';

  @override
  String get iqamaResetAll => 'إعادة المعتاد لكل الصلوات';

  @override
  String get prayerSoonSoundSwitch => 'صوت التذكير';

  @override
  String get prayerSoonSoundHint => 'أوقفه ليأتي التذكير صامتًا.';

  @override
  String prayerTuningSummaryPlace(String place, String method) {
    return 'هذه مواقيت $place، محسوبة بطريقة $method.';
  }

  @override
  String get prayerTuningSummaryNone =>
      'لم تغيّر شيئًا: المواقيت كما حُسبت. غيّر هنا ما يخالف الواقع في مسجدك أو بلدك.';

  @override
  String get prayerTuningSummaryChanged => 'ما غيّرته عن الحساب:';

  @override
  String prayerTuningChipOffset(String prayer, String change) {
    return '$prayer: $change';
  }

  @override
  String prayerTuningChipDaylight(String value) {
    return 'التوقيت: $value';
  }

  @override
  String prayerTuningChipElevation(String metres) {
    return 'الارتفاع: $metres';
  }

  @override
  String prayerTuningChipHijri(String shift) {
    return 'الهجري: $shift';
  }

  @override
  String prayerTuningCalculated(String time) {
    return 'المحسوب $time';
  }

  @override
  String get creditsAudioIqama =>
      'صوت تنبيه الإقامة، عبارة «قد قامت الصلاة» مرتين: من إقامة صلاة العشاء بصوت الشيخ ماجد عباس في الحرم المكي، من تسجيل على archive.org (https://archive.org/details/IqamaMakkahIsha3111434SheikhMajedAbbas). قُصّ المقطع وضُبط صوته دون تغيير القراءة.';

  @override
  String get creditsAudioNear =>
      'صوت تذكير «اقتربت صلاة …»: مقاطع من نسخة على archive.org (https://archive.org/details/20260909_20260909_2244، «تنبيه قبل الصلاة») لا يُعرف صاحبها. قُصّت وضُبط صوتها.';

  @override
  String get creditsAudioSunrise =>
      'تغريد العصافير عند الشروق: تغريد بلبل (عندليب)، «Nachtigall.ogg» من تسجيل Membeth، برخصة CC0 (https://creativecommons.org/publicdomain/zero/1.0/)، من ويكيميديا كومنز (https://commons.wikimedia.org/wiki/File:Nachtigall.ogg). أُخذت منه جملة واحدة ونُقّيت وضُبط صوتها.';

  @override
  String get creditsAudioAppSounds =>
      'أصوات العدّ صُنعت خصيصًا لهذا التطبيق، مولَّدة ببرنامج من نغمات صافية، ليس فيها تسجيل ولا عيّنة من أحد.';

  @override
  String get iqamaCardLabel => 'الإقامة';

  @override
  String iqamaIn(String time) {
    return 'بعد $time';
  }

  @override
  String iqamaCardWhen(String time) {
    return 'الإقامة $time';
  }

  @override
  String iqamaCardSubtitle(String prayer, String left) {
    return '$prayer · الإقامة بعد $left';
  }

  @override
  String get alarmClockOffIos =>
      'لا يُسمح للتطبيق بضبط المنبهات، فتأتي إشعارات فقط. اسمح بذلك من الإعدادات ليرن كمنبه الساعة بزرّي الإيقاف والغفوة، حتى في الوضع الصامت.';

  @override
  String readerNextPrayerIn(String prayer, String left) {
    return '$prayer بعد $left';
  }

  @override
  String get sunriseTitle => 'أشرقت الشمس';

  @override
  String get sunriseBody => 'انتهى وقت صلاة الفجر.';

  @override
  String get sunriseChannelName => 'الشروق';

  @override
  String get sunriseBirdsSwitch => 'تغريد العصافير عند الشروق';

  @override
  String get sunriseBirdsHint =>
      'تنبيه بصوت العصافير حين تشرق الشمس وينتهي وقت الفجر، ما دام تنبيه الفجر مفعّلًا.';

  @override
  String get toolsFeatures => 'المزايا';

  @override
  String get mosquesTitle => 'أقرب مسجد';

  @override
  String get mosquesTileSubtitle => 'المساجد القريبة منك والطريق إليها';

  @override
  String get mosquesKeywords =>
      'مسجد، مساجد، جامع، جوامع، زاوية، قريب، خريطة، طريق، اتجاهات، وضوء، مصلى';

  @override
  String get qiblaKeywords => 'قبلة، بوصلة، اتجاه، كعبة، مكة';

  @override
  String get alarmsKeywords => 'منبه، منبهات، تنبيه، استيقاظ، صحيان، صلاة، فجر';

  @override
  String get prayerCalendarKeywords =>
      'تقويم، إمساكية، شهر، شهرية، هجري، جدول، مواقيت، رمضان';

  @override
  String get mosquesPrivacyNote =>
      'للبحث عن المساجد يُرسَل مكانك تقريبيًا (في حدود ١٠٠ متر) إلى خدمة OpenStreetMap المجانية، دون أي شيء يدل عليك.';

  @override
  String get mosquesPrivacyNoteGoogle =>
      'للبحث عن المساجد يُرسَل مكانك تقريبيًا (في حدود ١٠٠ متر) إلى OpenStreetMap وإلى Google Maps، دون أي شيء يدل عليك.\nوعند فتح مسجد موجود في Google Maps تُسأل عن مرافقه أيضًا.';

  @override
  String get mosquesLoadError => 'تعذّر جلب المساجد';

  @override
  String get mosquesOffline => 'تأكد من اتصالك بالإنترنت ثم حاول مرة أخرى.';

  @override
  String get mosquesServerBusy => 'خدمة الخرائط مشغولة الآن. حاول بعد قليل.';

  @override
  String get mosquesNoneTitle => 'لا يوجد مسجد على الخريطة قربك';

  @override
  String mosquesNoneBody(String distance) {
    return 'لم نجد مسجدًا في حدود $distance. إن كان قربك مسجد فأضِفه إلى الخريطة.';
  }

  @override
  String get mosquesAttribution =>
      'بيانات الخريطة © المساهمون في OpenStreetMap';

  @override
  String mosqueFromSource(String source) {
    return 'من $source';
  }

  @override
  String get mosqueUnnamed => 'مسجد';

  @override
  String mosqueDistanceMetres(String distance) {
    return '$distance م';
  }

  @override
  String mosqueDistanceKm(String distance) {
    return '$distance كم';
  }

  @override
  String mosqueAway(String distance) {
    return 'على بُعد $distance';
  }

  @override
  String get mosqueWalk => 'الطريق سيرًا على الأقدام';

  @override
  String get mosqueDrive => 'الطريق بالسيارة';

  @override
  String get mosqueOnMap => 'افتحه في تطبيق الخرائط';

  @override
  String get mosqueOnGoogleMaps => 'افتحه في خرائط Google';

  @override
  String get mosqueAddTitle => 'أضِف مسجدًا ناقصًا';

  @override
  String get mosqueAddTileSubtitle =>
      'مسجد قريب منك ليس في القائمة؟ أضِفه إلى الخريطة';

  @override
  String get mosqueAddHint =>
      'يصل ما ترسله كملاحظة عامة، دون اسمك، إلى متطوعي OpenStreetMap ليضيفوه إلى الخريطة، ويظهر هنا بعد إضافته.';

  @override
  String get mosqueAddNameHint => 'اسم المسجد';

  @override
  String get mosqueAddSend => 'أرسِل';

  @override
  String get mosqueAddSent =>
      'وصل، شكرًا لك. سيظهر المسجد هنا بعد أن يضيفه المتطوعون.';

  @override
  String get mosqueAddFailed =>
      'تعذّر الإرسال. يمكنك إضافته من موقع الخريطة مباشرة.';

  @override
  String get mosqueAddOnWeb => 'افتح موقع الخريطة';

  @override
  String get mosqueRadius => 'نطاق البحث';

  @override
  String get mosqueRadiusAuto => 'تلقائي';

  @override
  String get mosqueRadiusAutoHint => 'يبدأ بـ ٥٠٠ م ويتّسع حتى يجد ٣ مساجد';

  @override
  String get mosqueNotesTitle => 'بلاغات لم تُضَف بعد';

  @override
  String get mosqueNotesHint =>
      'ملاحظات عامة على الخريطة عن مساجد هنا، لم يضفها المتطوعون بعد.';

  @override
  String mosqueNoteLine(String distance, String date) {
    return '$distance · $date';
  }

  @override
  String get mosqueDetailsAdd => 'أضِف تفاصيل عن المسجد';

  @override
  String get mosqueDetailsHint =>
      'تصل التفاصيل كملاحظة عامة، دون اسمك، إلى متطوعي OpenStreetMap ليضيفوها إلى الخريطة، وتظهر هنا بعد إضافتها.';

  @override
  String get mosqueNoDetails =>
      'لا تفاصيل عنه على الخريطة بعد. إن كنت تعرفه فأضِفها.';

  @override
  String mosqueFacilityMissing(String facility) {
    return '$facility: لا';
  }

  @override
  String mosqueCapacity(String count) {
    return 'يسع $count مصلٍّ';
  }

  @override
  String get mosqueFacilitiesAsk => 'ما فيه (اختياري)';

  @override
  String get mosqueCommentHint => 'ملاحظة أخرى (اختياري)';

  @override
  String get mosqueFacilityWudu => 'مكان للوضوء';

  @override
  String get mosqueFacilityToilets => 'دورات مياه';

  @override
  String get mosqueFacilityDrinkingWater => 'مياه للشرب';

  @override
  String get mosqueFacilityWomen => 'مصلى للنساء';

  @override
  String get mosqueFacilityWheelchair => 'مدخل للكراسي المتحركة';

  @override
  String get mosqueFacilityParking => 'موقف سيارات';

  @override
  String get mosqueFacilityFriday => 'تُقام فيه الجمعة';

  @override
  String get mosqueAddPinHint => 'حرّك الخريطة حتى يقف الدبوس على المسجد';

  @override
  String mosquesWithin(String distance) {
    return 'في حدود $distance';
  }

  @override
  String mosquesCount(int count, String formatted) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$formatted مسجد',
      many: '$formatted مسجدًا',
      few: '$formatted مساجد',
      two: 'مسجدان',
      one: 'مسجد واحد',
      zero: 'لا مساجد',
    );
    return '$_temp0';
  }

  @override
  String get mosqueMyLocation => 'موقعي';

  @override
  String get mosqueLocationFailed => 'تعذّر قراءة موقعك. حرّك الخريطة بيدك.';

  @override
  String get mosqueMapExpand => 'افتح الخريطة في صفحة كاملة';

  @override
  String get mosqueMapTitle => 'اختر المكان';

  @override
  String get mosqueMapConfirm => 'استخدم هذا المكان';

  @override
  String get mosquesPlaceApart =>
      'هذا المكان للبحث عن المساجد فقط، ومواقيت الأذان لم تتغير.';

  @override
  String get mosquesPrayerPlace => 'غيّر مكان الأذان من «مواقيت الصلاة»';

  @override
  String get mosquesNoPlaceTitle => 'اعثر على أقرب مسجد';

  @override
  String get mosquesNoPlaceBody =>
      'حدّد أين تبحث: حيث أنت الآن، أو مكان على الخريطة. مواقيت الأذان لا تتغير.';

  @override
  String get mosquePlaceTitle => 'ابحث حول مكان آخر';

  @override
  String get mosquePlaceHint =>
      'حرّك الخريطة حتى يشير رأس العلامة إلى حيث تبحث';

  @override
  String get mosquePlaceNote =>
      'للبحث عن المساجد فقط، ومكان مواقيت الأذان يبقى كما هو.';

  @override
  String get mosquePlaceSearch => 'ابحث عن المساجد هنا';

  @override
  String get mosqueAddNameLabel => 'اسم المسجد';

  @override
  String get mosqueCommentLabel => 'كلمة للمتطوعين';

  @override
  String get mosqueAbout => 'عن المسجد';

  @override
  String mosquePhoto(String name) {
    return 'صورة $name';
  }

  @override
  String get mosquePhotoCommons => 'الصورة من ويكيميديا كومنز: صاحبها وترخيصها';

  @override
  String get mosquePhotoPanoramax => 'الصورة من Panoramax: صاحبها وترخيصها';

  @override
  String get recitationChannelName => 'تلاوة القرآن';

  @override
  String get recitationControlPrevious => 'السابق';

  @override
  String get recitationControlNext => 'التالي';

  @override
  String recitationSleepMinutesLeft(String minutes) {
    return '$minutes دقيقة متبقية';
  }

  @override
  String get recitationSleepEndOfSurah => 'حتى نهاية السورة';

  @override
  String get recitationSleepEndOfJuz => 'حتى نهاية الجزء';

  @override
  String get listenToolsTitle => 'الاستماع للقرآن';

  @override
  String get listenToolsTileSubtitle =>
      'سورة أو آية أو مقطع، بصوت القارئ الذي تختاره';

  @override
  String get listenToolsKeywords =>
      'استماع، الاستماع، تلاوة، قارئ، قراءة، صوت، سماع، سورة، قرآن';

  @override
  String listenRangeAyah(String number) {
    return 'الآية $number';
  }

  @override
  String listenRangeAyahs(String from, String to) {
    return 'الآيات $from–$to';
  }

  @override
  String get listenOnce => 'مرة';

  @override
  String get listenRepeatAyah => 'تكرار الآية';

  @override
  String get listenRepeatPassage => 'تكرار المقطع';

  @override
  String get listenSpeed => 'السرعة';

  @override
  String get listenPassage => 'مقطع';

  @override
  String get listenPassageLabel => 'تشغيل مقطع: اختر أول آية وآخر آية';

  @override
  String get listenRepeatForeverMark => '∞';

  @override
  String get listenRangeHafsNote => 'الترقيم هنا بترقيم حفص.';

  @override
  String playerTotalEstimated(String time) {
    return 'نحو $time';
  }

  @override
  String get listenSpanTitle => 'تشغيل مقطع';

  @override
  String get listenSpanFrom => 'من';

  @override
  String get listenSpanTo => 'إلى';

  @override
  String listenSpanSurahLabel(String which, String name) {
    return '$which: اختر السورة، الحالية $name';
  }

  @override
  String get listenSpanPickSurah => 'اختر السورة';

  @override
  String listenSpanFromTo(
    String fromName,
    String fromAyah,
    String toName,
    String toAyah,
  ) {
    return 'من $fromName $fromAyah إلى $toName $toAyah';
  }

  @override
  String get listenSpanAddToPlaylist => 'أضف إلى قائمة';

  @override
  String get listenCarResume => 'تابع من حيث توقفت';

  @override
  String get listenCarStart => 'ابدأ من الفاتحة';

  @override
  String listenCarBack(String seconds) {
    return '−$seconds ث';
  }

  @override
  String listenCarForward(String seconds) {
    return '+$seconds ث';
  }

  @override
  String listenCarBackSpoken(int count, String seconds) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'ارجع $seconds ثانية',
      few: 'ارجع $seconds ثوانٍ',
    );
    return '$_temp0';
  }

  @override
  String listenCarForwardSpoken(int count, String seconds) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'تقدم $seconds ثانية',
      few: 'تقدم $seconds ثوانٍ',
    );
    return '$_temp0';
  }

  @override
  String get listenCarExit => 'الخروج من وضع السيارة';

  @override
  String get listenModeCar => 'السيارة';

  @override
  String get listenModeSleep => 'النوم';

  @override
  String get listenModeCarLabel => 'وضع السيارة: أزرار كبيرة للقيادة';

  @override
  String get listenModeSleepLabel => 'وضع النوم: شغّل واضبط مؤقتًا';

  @override
  String get listenContinueTitle => 'تابع من حيث توقفت';

  @override
  String get listenNowPlaying => 'يُشغَّل الآن';

  @override
  String listenPlace(String surah, String ayah) {
    return '$surah · الآية $ayah';
  }

  @override
  String get listenResume => 'تابع الاستماع';

  @override
  String listenResumeLabel(String place) {
    return 'تابع الاستماع: $place';
  }

  @override
  String get listenInvite => 'اختر ما تسمعه الآن، وسنحفظ لك مكانك هنا.';

  @override
  String listenReadingLabel(String reading, String reciter) {
    return 'القراءة والقارئ: $reading، $reciter. اضغط للتغيير';
  }

  @override
  String get listenQuickTitle => 'ابدأ بسرعة';

  @override
  String get listenQuickBeginning => 'من البداية';

  @override
  String listenQuickSurah(String name) {
    return 'سورة $name';
  }

  @override
  String get listenQuickKursi => 'آية الكرسي';

  @override
  String listenQuickLabel(String what) {
    return 'استمع الآن: $what';
  }

  @override
  String get listenSurahsTitle => 'السور';

  @override
  String get listenSearchHint => 'ابحث عن سورة';

  @override
  String get listenNoMatch => 'لا توجد سورة بهذا الاسم.';

  @override
  String get listenSavedFull => 'محفوظة على الهاتف';

  @override
  String get listenSavedPartial => 'محفوظ جزئيًا';

  @override
  String listenPlaySurah(String name) {
    return 'استمع إلى $name';
  }

  @override
  String get listenFromAyah => 'تشغيل مقطع…';

  @override
  String get listenFromAyahPrevious => 'رقم الآية السابقة';

  @override
  String get listenFromAyahNext => 'رقم الآية التالية';

  @override
  String get listenStorage =>
      'ما تستمع إليه يُحفظ على هاتفك، فيعمل من جديد دون اتصال.';

  @override
  String get recBarListen => 'استمع';

  @override
  String get recBarAyahOnly => 'آية فقط';

  @override
  String get recBarToEnd => 'كمّل للآخر';

  @override
  String get recBarModeLabel => 'ما يُشغَّل';

  @override
  String get recBarReciterTooltip => 'تغيير القارئ';

  @override
  String recBarReciterLabel(String name) {
    return 'القارئ: $name';
  }

  @override
  String get recBarPlay => 'تشغيل';

  @override
  String get recBarPause => 'إيقاف مؤقت';

  @override
  String get recBarNext => 'الآية التالية';

  @override
  String get recBarPrevious => 'الآية السابقة';

  @override
  String get recBarStop => 'إيقاف';

  @override
  String get recBarLoading => 'جارٍ التحميل';

  @override
  String get recBarProgress => 'تقدّم هذه الآية';

  @override
  String get recBarRepeatTooltip => 'تكرار كل آية';

  @override
  String recBarRepeatLabel(String times) {
    return 'تكرار كل آية: $times';
  }

  @override
  String recBarRepeatTimes(String times) {
    return '×$times';
  }

  @override
  String get recBarRepeatForever => 'بلا نهاية';

  @override
  String get recBarSpeedTooltip => 'سرعة التلاوة';

  @override
  String recBarSpeedLabel(String speed) {
    return 'السرعة: $speed';
  }

  @override
  String recBarSpeedValue(String speed) {
    return '×$speed';
  }

  @override
  String get recBarErrorOffline => 'لا يوجد اتصال، هذه الآية غير محفوظة';

  @override
  String get recBarErrorNotFound => 'هذه التلاوة غير متوفرة لهذا القارئ';

  @override
  String get recBarErrorBusy => 'الخادم مشغول، حاول بعد قليل';

  @override
  String get recBarErrorOther => 'تعذّر تشغيل هذه الآية';

  @override
  String get recBarRetry => 'إعادة المحاولة';

  @override
  String get playerOpen => 'افتح المشغّل';

  @override
  String get playerSleep => 'مؤقت النوم';

  @override
  String playerSleepSet(String what) {
    return 'مؤقت النوم: $what';
  }

  @override
  String playerSleepMinutes(String minutes) {
    return '$minutes دقيقة';
  }

  @override
  String get playerSleepEndOfSurah => 'حتى نهاية السورة';

  @override
  String get playerSleepEndOfJuz => 'حتى نهاية الجزء';

  @override
  String playerSleepRemaining(String time) {
    return 'يتوقف بعد $time';
  }

  @override
  String playerSleepStopsAt(String time) {
    return 'يتوقف $time';
  }

  @override
  String playerSleepStopsAbout(String time) {
    return 'يتوقف نحو $time';
  }

  @override
  String get playerSleepLastAyah => 'يتوقف بعد هذه الآية';

  @override
  String playerSleepExtend(String minutes) {
    return '+$minutes دقائق';
  }

  @override
  String get playerSleepCancel => 'إلغاء المؤقت';

  @override
  String get playerSleepScreen => 'شاشة النوم';

  @override
  String get playerSleepChipSurah => 'نهاية السورة';

  @override
  String get playerSleepChipJuz => 'نهاية الجزء';

  @override
  String get playerSleepStop => 'إيقاف المؤقت';

  @override
  String get playerSleepTapHint => 'المس أي مكان لإظهار الأزرار';

  @override
  String get playerQueue => 'قائمة التشغيل';

  @override
  String playerAyahOf(String number, String count) {
    return 'آية $number من $count';
  }

  @override
  String get playerQueueAyahs => 'الآيات';

  @override
  String get playerQueueHideAyahs => 'إخفاء الآيات';

  @override
  String playerQueueNext(String surah) {
    return 'ثم $surah';
  }

  @override
  String get playerSleepStops => 'يتوقف';

  @override
  String get playerQueueCurrent => 'يُشغَّل الآن';

  @override
  String playerQueueJump(String title) {
    return 'شغّل $title';
  }

  @override
  String playerPlaylistName(String name) {
    return 'قائمة التشغيل: $name';
  }

  @override
  String get playerSeek => 'موضع التلاوة في السورة';

  @override
  String playerSeekValue(String position, String total) {
    return '$position من $total';
  }

  @override
  String get playerTimeUnknown => '--:--';

  @override
  String get recPickerTitle => 'القارئ';

  @override
  String get recPickerReadings => 'القراءة';

  @override
  String get recPickerAudioOnly => 'القراءة هنا للصوت فقط، المصحف كما هو';

  @override
  String get recPickerSearchHint => 'ابحث عن قارئ';

  @override
  String get recPickerNoMatch => 'لا يوجد قارئ بهذا الاسم.';

  @override
  String get recPickerFavourites => 'المفضلة';

  @override
  String get recPickerAll => 'كل القرّاء، الأكثر سماعًا أولًا';

  @override
  String get recPickerStyles => 'اختر طريقة التلاوة';

  @override
  String recPickerAddFavourite(String name) {
    return 'أضف $name إلى المفضلة';
  }

  @override
  String recPickerRemoveFavourite(String name) {
    return 'أزل $name من المفضلة';
  }

  @override
  String get recStyleMurattal => 'مرتّل';

  @override
  String get recStyleMujawwad => 'مجوَّد';

  @override
  String get recStyleMuallim => 'المعلّم مع وقفة للترديد';

  @override
  String get recStyleMuallimChildren => 'المعلّم مع ترديد الأطفال';

  @override
  String playlistPauseNamed(String name) {
    return 'أوقف $name مؤقتًا';
  }

  @override
  String get playlistFromStart => 'من البداية';

  @override
  String playlistLeftAt(String place) {
    return 'وقفت عند $place';
  }

  @override
  String get playlistResume => 'تابع';

  @override
  String playlistLength(String time) {
    return 'المدة $time';
  }

  @override
  String get playlistPaused => 'متوقف مؤقتًا';

  @override
  String playlistOpenNamed(String name) {
    return 'افتح قائمة $name';
  }

  @override
  String playlistEntryOf(String at, String count) {
    return 'المقطع $at من $count';
  }

  @override
  String playlistWholeLength(String time) {
    return 'القائمة كلها $time';
  }

  @override
  String playlistRepeatValue(String value) {
    return 'تكرار القائمة: $value';
  }

  @override
  String get playlistCopyEntry => 'انسخ إلى قائمة أخرى';

  @override
  String get playlistHolds => 'فيها بالفعل';

  @override
  String playlistIn(String names) {
    return 'في $names';
  }

  @override
  String playlistInMore(String names, String count) {
    return 'في $names و$count غيرها';
  }

  @override
  String get playlistsTitle => 'قوائمي';

  @override
  String get playlistNew => 'قائمة جديدة';

  @override
  String get playlistNewTitle => 'سمِّ القائمة';

  @override
  String get playlistNameLabel => 'الاسم';

  @override
  String get playlistCreate => 'إنشاء';

  @override
  String get playlistSave => 'حفظ';

  @override
  String get playlistCancel => 'إلغاء';

  @override
  String get playlistRenameTitle => 'غيّر اسم القائمة';

  @override
  String get playlistSeeAll => 'عرض الكل';

  @override
  String get playlistEmptyTitle => 'اصنع قائمة بما تحب سماعه';

  @override
  String get playlistEmptyMessage =>
      'اجمع مقاطع من أي سورة واسمعها دفعة واحدة.';

  @override
  String playlistPassages(int count, String formatted) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$formatted مقطعًا',
      few: '$formatted مقاطع',
      two: 'مقطعان',
      one: 'مقطع واحد',
      zero: 'فارغة',
    );
    return '$_temp0';
  }

  @override
  String get playlistPlay => 'تشغيل';

  @override
  String playlistPlayNamed(String name) {
    return 'شغّل $name';
  }

  @override
  String get playlistShuffle => 'عشوائي';

  @override
  String get playlistRepeatTitle => 'تكرار القائمة';

  @override
  String get playlistRename => 'تغيير الاسم';

  @override
  String get playlistDelete => 'حذف';

  @override
  String playlistDeleteTitle(String name) {
    return 'حذف «$name»؟';
  }

  @override
  String get playlistDeleteMessage =>
      'تُحذف القائمة من هاتفك، ولا يتأثر القرآن.';

  @override
  String playlistMore(String name) {
    return 'المزيد عن $name';
  }

  @override
  String playlistRangeOne(String surah, String ayah) {
    return '$surah $ayah';
  }

  @override
  String playlistRangeSame(String surah, String from, String to) {
    return '$surah $from–$to';
  }

  @override
  String playlistRangeCross(
    String fromSurah,
    String fromAyah,
    String toSurah,
    String toAyah,
  ) {
    return '$fromSurah $fromAyah ← $toSurah $toAyah';
  }

  @override
  String get playlistCurrentReciter => 'القارئ الحالي';

  @override
  String playlistPlayFrom(String name) {
    return 'شغّل من $name';
  }

  @override
  String get playlistChangeReciter => 'تغيير القارئ';

  @override
  String get playlistReciterTitle => 'قارئ هذا المقطع';

  @override
  String get playlistRemoveEntry => 'إزالة';

  @override
  String get playlistEntryRemoved => 'أُزيل المقطع';

  @override
  String get playlistMoveUp => 'انقل لأعلى';

  @override
  String get playlistMoveDown => 'انقل لأسفل';

  @override
  String get playlistDragHandle => 'اضغط مطولًا واسحب لإعادة الترتيب';

  @override
  String get playlistAddPassage => 'أضف مقطعًا';

  @override
  String get playlistDetailEmptyTitle => 'لا مقاطع بعد';

  @override
  String get playlistDetailEmptyMessage => 'أضف مقطعًا لتبدأ الاستماع.';

  @override
  String get playlistNotFound => 'لم تعد هذه القائمة موجودة';

  @override
  String get playlistAddTitle => 'أضف إلى قائمة';

  @override
  String get playlistFull => 'هذه القائمة ممتلئة';

  @override
  String get playlistLoadError => 'تعذّر تحميل قوائمك';

  @override
  String get playlistFailed => 'تعذّر حفظ التغيير';

  @override
  String get playlistDefaultPrefix => 'قائمة';

  @override
  String get recStorageTitle => 'تخزين التلاوة';

  @override
  String get recStorageTileSubtitle => 'ما حُفظ على هاتفك وكم يشغل من مساحة';

  @override
  String get recStorageLink => 'التخزين';

  @override
  String get recStorageTotalLabel => 'المساحة التي تشغلها التلاوة';

  @override
  String recStorageKb(String n) {
    return '$n كيلوبايت';
  }

  @override
  String recStorageMb(String n) {
    return '$n ميجا';
  }

  @override
  String recStorageGb(String n) {
    return '$n جيجا';
  }

  @override
  String get recStorageAgoNow => 'الآن';

  @override
  String recStorageAgoMinutes(int count, String formatted) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'منذ $formatted دقيقة',
      few: 'منذ $formatted دقائق',
      two: 'منذ دقيقتين',
      one: 'منذ دقيقة',
    );
    return '$_temp0';
  }

  @override
  String recStorageAgoHours(int count, String formatted) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'منذ $formatted ساعة',
      few: 'منذ $formatted ساعات',
      two: 'منذ ساعتين',
      one: 'منذ ساعة',
    );
    return '$_temp0';
  }

  @override
  String recStorageAgoDays(int count, String formatted) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'منذ $formatted يومًا',
      few: 'منذ $formatted أيام',
      two: 'منذ يومين',
      one: 'منذ يوم',
    );
    return '$_temp0';
  }

  @override
  String recStorageAgoMonths(int count, String formatted) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'منذ $formatted شهرًا',
      few: 'منذ $formatted أشهر',
      two: 'منذ شهرين',
      one: 'منذ شهر',
    );
    return '$_temp0';
  }

  @override
  String get basmalaName => 'البسملة';

  @override
  String get istiadhaName => 'الاستعاذة';

  @override
  String get recStorageSurahWhole => 'السورة كاملة، تسجيل واحد';

  @override
  String get recStorageEmptyTitle => 'لا توجد تلاوات محفوظة بعد';

  @override
  String get recStorageEmptyMessage => 'تُحفظ الآية تلقائيًا عند سماعها.';

  @override
  String get recStorageError => 'تعذّرت قراءة المحفوظ';

  @override
  String get recStorageLimitTitle => 'الحد الأقصى للمساحة';

  @override
  String get recStorageLimitHint =>
      'عند بلوغه يُحذف أقدم ما استمعت إليه أولًا، ويبقى القارئ الحالي. ما حمّلته لا يُحذف ولا يُحسب.';

  @override
  String get recStorageCapNone => 'بلا حد';

  @override
  String get recKeepShort => 'حفظ تلقائي';

  @override
  String get recKeepTitle => 'حفظ ما أستمع إليه';

  @override
  String get recKeepOn => 'يبقى على الهاتف ليُعاد بلا إنترنت';

  @override
  String get recKeepOff => 'استماع من الإنترنت فقط، ولا يُحفظ شيء جديد';

  @override
  String get recKeepOffTitle => 'إيقاف حفظ ما تستمع إليه؟';

  @override
  String get recKeepOffMessage =>
      'لن يُحفظ شيء جديد، وكل استماع سيحتاج إلى الإنترنت ويستهلك من باقتك.';

  @override
  String get recKeepOffStays => 'المحفوظ من قبل وما حمّلته يبقى كما هو.';

  @override
  String get recKeepOffConfirm => 'إيقاف الحفظ';

  @override
  String recHeardHintOff(String size) {
    return '$size · من استماع سابق، ولا يُضاف إليه';
  }

  @override
  String get recHeardTitle => 'ما استمعت إليه';

  @override
  String recHeardHint(String size) {
    return '$size · يُحفظ تلقائيًا ليُعاد بلا إنترنت';
  }

  @override
  String get recHeardClearTitle => 'حذف ما حُفظ من الاستماع؟';

  @override
  String get recHeardClearMessage =>
      'يُجلب من جديد عند الاستماع. ما حمّلته يبقى.';

  @override
  String recHeardPart(String from, String to) {
    return 'محفوظ من $from إلى $to';
  }

  @override
  String recHeardAyahs(String from, String to) {
    return 'من الآية $from إلى الآية $to';
  }

  @override
  String recHeardOneAyah(String ayah) {
    return 'الآية $ayah';
  }

  @override
  String recHeardWithin(String ayah) {
    return 'جزء من الآية $ayah';
  }

  @override
  String get recHeardInfo => 'الآيات المحفوظة';

  @override
  String get recHeardInUse => 'يعمل الآن، احذفه بعد إيقاف التلاوة.';

  @override
  String recHeardSurahClearTitle(String surah) {
    return 'حذف المحفوظ من $surah؟';
  }

  @override
  String get recLowSpace =>
      'مساحة الهاتف قليلة: التلاوة تعمل، لكن لا يُحفظ ما تستمع إليه.';

  @override
  String get recStorageCleanTitle => 'تنظيف القديم';

  @override
  String recStorageCleanHint(String days) {
    return 'يحذف ما لم تستمع إليه منذ $days يومًا';
  }

  @override
  String recStorageCleanFreed(String size) {
    return 'تحرّر $size';
  }

  @override
  String get recStorageCleanNothing => 'لا شيء قديم لحذفه';

  @override
  String get recStorageDangerTitle => 'الحذف';

  @override
  String recStorageDownloaded(String size) {
    return '$size · ما حمّلته بنفسك';
  }

  @override
  String recStorageVideos(String size) {
    return '$size · الفيديوهات وخلفياتها';
  }

  @override
  String get recStorageCleanAsk => 'حذف القديم؟';

  @override
  String get recStorageLimitAsk => 'تقليل الحد؟';

  @override
  String recStorageLimitAskMessage(String size) {
    return 'المحفوظ يشغل $size، وهو أكثر من الحد الجديد، فيُحذف أقدمه.';
  }

  @override
  String get recListenedSurahs => 'السور المحفوظة';

  @override
  String get videosEmptyTitle => 'لا توجد فيديوهات بعد';

  @override
  String get recStorageDeleteAll => 'حذف كل التلاوات المحفوظة';

  @override
  String get recStorageDeleteAllTitle => 'حذف كل التلاوات المحفوظة؟';

  @override
  String recStorageDeleteAllMessage(String size) {
    return 'سيتحرر $size، ومنه ما حمّلته. تُحفظ الآيات من جديد كلما استمعت إليها.';
  }

  @override
  String recStorageDeleteSurahMessage(String size) {
    return 'سيتحرر $size.';
  }

  @override
  String get recStorageDeleteConfirm => 'حذف';

  @override
  String get recStorageCancel => 'إلغاء';

  @override
  String recStorageDeleted(String size) {
    return 'تحرّر $size';
  }

  @override
  String get recStorageDeleteFailed => 'تعذّر الحذف';

  @override
  String get playlistAddAction => 'إضافة';

  @override
  String playlistAddedCount(String count) {
    return 'أُضيف ✓ ($count)';
  }

  @override
  String playlistReciterChip(String name) {
    return 'القارئ: $name';
  }

  @override
  String playlistSelectedCount(String count) {
    return '$count محدد';
  }

  @override
  String get selectAll => 'تحديد الكل';

  @override
  String deletePickedTitle(String count) {
    return 'حذف المحدد ($count)؟';
  }

  @override
  String get playlistSelect => 'تحديد';

  @override
  String get playlistAddCurrentTitle => 'أضف ما يُشغَّل الآن';

  @override
  String get playlistCurrentSurah => 'السورة الحالية';

  @override
  String get playlistCurrentAyah => 'الآية الحالية';

  @override
  String playlistCurrentPassage(String span) {
    return 'المقطع الجاري ($span)';
  }

  @override
  String get playlistAddCurrent => 'أضف ما يُشغَّل إلى قائمة';

  @override
  String get dlTitle => 'التحميلات';

  @override
  String get dlTileHint => 'للاستماع دون إنترنت';

  @override
  String dlTileActive(String percent) {
    return 'جارٍ التحميل… $percent٪';
  }

  @override
  String get dlComing => 'لم يكتمل بعد';

  @override
  String get dlOnPhone => 'على هاتفك';

  @override
  String get dlShowAll => 'الكل';

  @override
  String get dlShowSurahs => 'سور';

  @override
  String get dlShowJuz => 'أجزاء';

  @override
  String get dlShowAyahs => 'آيات';

  @override
  String get dlShowPlaylists => 'في قوائمي';

  @override
  String get dlPauseAll => 'إيقاف الكل';

  @override
  String get dlResumeAll => 'استئناف الكل';

  @override
  String get dlDeleteAll => 'حذف الكل';

  @override
  String get dlDeleteAllMessage =>
      'سيُحذف من الهاتف ما حمّلته بهذا الصوت، ويمكنك تحميله من جديد.';

  @override
  String get savedMore => 'عرض الكل';

  @override
  String get savedLess => 'عرض أقل';

  @override
  String savedCount(int count, String number) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$number تلاوة',
      few: '$number تلاوات',
      two: 'تلاوتان',
      one: 'تلاوة واحدة',
    );
    return '$_temp0';
  }

  @override
  String get dlNew => 'تحميل جديد';

  @override
  String get dlDownload => 'تحميل';

  @override
  String get dlDownloadPlaylist => 'حمّل القائمة';

  @override
  String get dlPlaylistSaved => 'القائمة محمّلة';

  @override
  String dlDownloadName(String name) {
    return 'تحميل $name';
  }

  @override
  String get dlSaved => 'محمّل';

  @override
  String get dlWhole => 'المصحف كامل';

  @override
  String dlJuz(String number) {
    return 'الجزء $number';
  }

  @override
  String get dlJuzPick => 'جزء';

  @override
  String get dlSurahs => 'سور أختارها';

  @override
  String get dlPassage => 'مقطع';

  @override
  String dlSurahsConfirm(String count) {
    return 'تحميل المختار ($count)';
  }

  @override
  String dlStarted(String size) {
    return 'جارٍ التحميل، نحو $size';
  }

  @override
  String get dlAlready => 'محمّل من قبل';

  @override
  String get dlOffline => 'لا يوجد اتصال بالإنترنت. اتصل ثم حمّل.';

  @override
  String dlNoSpace(String size, String free) {
    return 'مساحة الهاتف لا تكفي: التحميل نحو $size والمتاح $free.';
  }

  @override
  String dlConfirmTitle(String size) {
    return 'تحميل نحو $size؟';
  }

  @override
  String get dlConfirmMobile => 'أنت تستخدم بيانات الهاتف، وقد تُحتسب عليك.';

  @override
  String get dlConfirmLarge =>
      'هذا تحميل كبير، ويمكنك إيقافه مؤقتًا في أي وقت.';

  @override
  String dlStartedSurahs(String size) {
    return 'جارٍ التحميل، نحو $size. هذا الصوت محفوظ تسجيلًا واحدًا لكل سورة كاملة، فتُحمَّل السورة كلها.';
  }

  @override
  String get dlConfirmSurahs =>
      'هذا الصوت محفوظ تسجيلًا واحدًا لكل سورة كاملة، فتُحمَّل السورة كلها ولو طلبت آيات قليلة.';

  @override
  String dlStatusDownloading(String at, String of, String percent) {
    return 'جارٍ التحميل · سورة $at من $of · $percent٪';
  }

  @override
  String dlStatusWaiting(String percent) {
    return 'ينتظر دوره · $percent٪';
  }

  @override
  String dlStatusPaused(String percent) {
    return 'متوقف مؤقتًا · $percent٪';
  }

  @override
  String dlStatusFailed(String percent) {
    return 'لم يكتمل · $percent٪. تأكد من الإنترنت ثم أعد المحاولة.';
  }

  @override
  String dlStatusNoSpace(String percent) {
    return 'لم يكتمل · $percent٪. مساحة الهاتف امتلأت: أفرغ بعضها ثم أعد المحاولة.';
  }

  @override
  String get dlPause => 'إيقاف مؤقت';

  @override
  String get dlResume => 'استئناف';

  @override
  String get dlRetry => 'إعادة المحاولة';

  @override
  String get dlDelete => 'حذف التحميل';

  @override
  String dlDeleteTitle(String name) {
    return 'حذف $name؟';
  }

  @override
  String get dlDeleteMessage => 'سيُحذف صوته من الهاتف، ويمكنك تحميله من جديد.';

  @override
  String dlPlayName(String name) {
    return 'تشغيل $name';
  }

  @override
  String get dlEmptyTitle => 'لا يوجد تحميل بعد';

  @override
  String get dlEmptyMessage =>
      'حمّل سورًا أو جزءًا أو المصحف كاملًا لتستمع دون إنترنت.';

  @override
  String get voiceNoticeTitle => 'جارٍ تحميل صوت الأذان';

  @override
  String get tafsirNoticeTitle => 'جارٍ تحميل التفسير';

  @override
  String get fileNoticeFailedTitle => 'توقّف التحميل';

  @override
  String get dlBackgroundNote =>
      'يستمر التحميل بعد خروجك من التطبيق. وإذا أُغلق التطبيق إغلاقًا تامًّا أكمل عند فتحه.';

  @override
  String dlVoiceTitle(String name) {
    return 'تغيير القارئ إلى $name؟';
  }

  @override
  String dlVoiceMessage(String size) {
    return 'سيتغير الصوت. هذه الآيات غير محمّلة بصوته، فتحتاج إلى الإنترنت (نحو $size).';
  }

  @override
  String dlVoiceOffline(String name) {
    return 'هذه الآيات غير محمّلة بصوت $name ولا يوجد اتصال بالإنترنت، فلا يمكن تغيير القارئ الآن.';
  }

  @override
  String get dlVoiceChange => 'تغيير';

  @override
  String get dlVoiceChangeDownload => 'تغيير وتحميل';

  @override
  String get dlCancel => 'إلغاء';

  @override
  String get dlOk => 'حسنًا';

  @override
  String get dlNoticeTitle => 'تحميل التلاوة';

  @override
  String get dlNoticeBody => 'يستمر أثناء استخدامك للهاتف.';

  @override
  String get dlNoticeFailedTitle => 'توقف تحميل التلاوة';

  @override
  String get dlNoticeFailedBody => 'افتح التطبيق للمحاولة من جديد.';

  @override
  String get privacyPolicyOpenBrowser => 'الفتح في المتصفح';

  @override
  String get consentTitle => 'قبل أن تبدأ';

  @override
  String get consentIntro =>
      'اقرأ سياسة الخصوصية ووافق عليها لتستخدم التطبيق. لا يُرسَل شيء قبل موافقتك سوى طلب هذه الصفحة.';

  @override
  String get consentAgree => 'أوافق وأتابع';

  @override
  String get consentDecline => 'لا أوافق';

  @override
  String get consentDeclinedTitle => 'لا يمكن المتابعة دون موافقتك';

  @override
  String get consentDeclinedBody =>
      'لا يمكن استخدام التطبيق إلا بعد الموافقة على سياسة الخصوصية. يمكنك إغلاقه الآن والعودة متى شئت.';

  @override
  String get consentReadAgain => 'العودة إلى السياسة';

  @override
  String get consentCloseApp => 'إغلاق التطبيق';

  @override
  String get consentOtherLanguage => 'English';

  @override
  String get policyUpdatedTitle => 'حُدِّثت سياسة الخصوصية';

  @override
  String get policyUpdatedIntro => 'اقرأ النص الجديد ووافق عليه للمتابعة.';

  @override
  String dlPauseName(String name) {
    return 'إيقاف تحميل $name مؤقتًا';
  }

  @override
  String dlResumeName(String name) {
    return 'استئناف تحميل $name';
  }

  @override
  String dlPartOfName(String name) {
    return '$name ضمن تحميل أكبر';
  }

  @override
  String get playlistAddSurahs => 'أضف سورًا';

  @override
  String playlistAddSurahsConfirm(String count) {
    return 'أضف المختار ($count)';
  }

  @override
  String get teachingTitle => 'تحفيظ الصغار';

  @override
  String get teachingTileSubtitle =>
      'كل سور القرآن بالترديد وراء المعلّم، نبدأ بالفاتحة وجزء عمّ';

  @override
  String get teachingKeywords =>
      'طفل, أطفال, اطفال, صغار, تعليم, تحفيظ, حفظ, جزء عم, المعلم, ترديد, سور';

  @override
  String get teachingIntro =>
      'اسمعوا معًا، ودَع طفلك يردّد وراء المعلّم. القليل كل يوم خير.';

  @override
  String teachingMemorisedCount(String done, String total) {
    return 'المحفوظ $done من $total سورة';
  }

  @override
  String get teachingMemorised => 'محفوظة';

  @override
  String get teachingMarkMemorised => 'هذه السورة محفوظة';

  @override
  String get teachingPlay => 'اسمع وردّد';

  @override
  String get teachingPause => 'إيقاف مؤقت';

  @override
  String get teachingFromStart => 'من أول السورة';

  @override
  String teachingAyahOf(String ayah, String total) {
    return 'الآية $ayah من $total';
  }

  @override
  String get teachingRepeatTitle => 'عدد مرات تكرار كل آية';

  @override
  String get teachingTeacherTitle => 'المعلّم';

  @override
  String get teachingTeacherChildren => 'مع الأطفال';

  @override
  String get teachingTeacherPause => 'مع وقفة للترديد';

  @override
  String get teachingTeacherChildrenNote =>
      'الشيخ المنشاوي يقرأ ويردّد الأطفال وراءه.';

  @override
  String get teachingTeacherPauseNote =>
      'الشيخ الحصري يقرأ ثم يسكت ليردّد طفلك.';

  @override
  String get teachingOffline => 'نزّل السورة لتسمعها بدون إنترنت';

  @override
  String get teachingLoadError => 'تعذّر تحميل السور';

  @override
  String teachingContinue(String surah, String ayah) {
    return 'تابع: $surah، الآية $ayah';
  }

  @override
  String get teachingDoneTitle => 'أحسنت!';

  @override
  String teachingDoneMessage(String surah) {
    return 'انتهت سورة $surah.';
  }

  @override
  String get teachingDoneMemorised => 'علّمها محفوظة';

  @override
  String get teachingDoneAgain => 'اسمعها مرة أخرى';

  @override
  String teachingDoneNext(String surah) {
    return 'السورة التالية: $surah';
  }

  @override
  String get teachingSearchHint => 'ابحث عن سورة';

  @override
  String get teachingNoMatch => 'لا توجد سورة بهذا الاسم.';

  @override
  String get teachingStart => 'ابدأ بسورة الفاتحة';

  @override
  String get teachingGroupFirst => 'ابدأ من هنا';

  @override
  String get teachingGroupFirstNote => 'الفاتحة وجزء عمّ، من الناس إلى النبأ';

  @override
  String get teachingGroupRest => 'بقية السور';

  @override
  String get teachingGroupRestNote => 'من المرسلات رجوعًا إلى البقرة';

  @override
  String get teachingGroupFirstNotePages =>
      'الفاتحة وجزء عمّ، صفحة صفحة من آخر المصحف';

  @override
  String get teachingOrderTitle => 'ترتيب السور';

  @override
  String get teachingOrderBackwards => 'من الناس رجوعًا';

  @override
  String get teachingOrderByPage => 'من آخر صفحة';

  @override
  String get teachingOrderBackwardsNote =>
      'نبدأ بالفاتحة، ثم الناس فالفلق فالإخلاص، رجوعًا إلى النبأ.';

  @override
  String get teachingOrderByPageNote =>
      'نبدأ بالفاتحة، ثم صفحة الإخلاص (الإخلاص والفلق والناس)، ثم صفحة الكافرون (الكافرون والنصر والمسد)، وهكذا صفحة صفحة إلى الوراء.';

  @override
  String teachingGroupProgress(String note, String done, String total) {
    return '$note · محفوظ $done من $total';
  }

  @override
  String get offlineHubTitle => 'بدون إنترنت';

  @override
  String get offlineHubSubtitle =>
      'المصحف والتفاسير والتلاوات المحفوظة على هاتفك';

  @override
  String get offlineHubMushaf => 'المصحف المطبوع';

  @override
  String get offlineHubTafsir => 'التفاسير';

  @override
  String get offlineHubTafsirSubtitle =>
      'حمّل التفسير كاملًا ليُقرأ بلا إنترنت';

  @override
  String get tafsirDownloadsIntro =>
      'حمّل التفسير الذي تقرؤه فقط، فيفتح بلا إنترنت. «الميسر» داخل التطبيق دائمًا.';

  @override
  String tafsirDownloadSurahs(String done, String total) {
    return '$done من $total سورة على الهاتف';
  }

  @override
  String get tafsirDownloadOffline => 'لا يوجد إنترنت. ما نزل محفوظ.';

  @override
  String get tafsirDownloadStopped => 'توقف التحميل. حاول مرة أخرى.';

  @override
  String tafsirDeleteBody(String size) {
    return 'سيُحذف $size ميجابايت. يمكنك تحميله مرة أخرى في أي وقت.';
  }

  @override
  String get textFallbackBar => 'لا يوجد إنترنت · المصحف المكتوب';

  @override
  String get textFallbackPrinted => 'المطبوع';

  @override
  String get textFallbackStillOffline =>
      'الإنترنت ما زال مقطوعًا، وهذه الصفحة غير محفوظة على هاتفك.';

  @override
  String get arbaeenTitle => 'الأربعون النووية';

  @override
  String get arbaeenTileSubtitle =>
      'أحاديث هي أصول الدين: اقرأها واحفظها واختبر نفسك';

  @override
  String get arbaeenKeywords =>
      'الأربعين النووية، أربعين، النووي، نووية، حديث، أحاديث، سنة، حفظ، تحفيظ، النبي';

  @override
  String get arbaeenIntro =>
      'اثنان وأربعون حديثًا جمعها الإمام النووي، وكلٌّ منها أصل من أصول الدين. اقرأ الحديث، ثم احفظه، ثم اختبر حفظك.';

  @override
  String get arbaeenSearchHint => 'ابحث في الأحاديث';

  @override
  String get arbaeenNoMatch => 'لا حديث فيه هذه الكلمات';

  @override
  String get arbaeenStart => 'ابدأ بالحديث الأول';

  @override
  String arbaeenContinue(String number) {
    return 'أكمل من الحديث $number';
  }

  @override
  String arbaeenMemorisedCount(String done, String total) {
    return 'المحفوظ $done من $total حديثًا';
  }

  @override
  String get arbaeenTodayTitle => 'حديث اليوم';

  @override
  String get arbaeenListTitle => 'الأحاديث كلها';

  @override
  String arbaeenHadithTitle(String number) {
    return 'الحديث $number';
  }

  @override
  String get arbaeenLearnt => 'محفوظ';

  @override
  String get arbaeenTakhrij => 'تخريج الحديث';

  @override
  String get arbaeenCopied => 'نُسخ الحديث';

  @override
  String get arbaeenMarkLearnt => 'حفظته';

  @override
  String get arbaeenTest => 'اختبر حفظك';

  @override
  String get arbaeenTestEnd => 'إنهاء الاختبار';

  @override
  String get arbaeenTestHint => 'قل كل جزء من حفظك، ثم المسه لترى أصبتَ أم لا.';

  @override
  String get arbaeenRevealAll => 'أظهر الكل';

  @override
  String get arbaeenHideAll => 'أخفِ الكل';

  @override
  String get arbaeenHiddenPart => 'جزء تقوله، المسه ليظهر';

  @override
  String get arbaeenPrevious => 'الحديث السابق';

  @override
  String get arbaeenNext => 'الحديث التالي';

  @override
  String get arbaeenLoadError => 'تعذّر فتح الأحاديث';

  @override
  String get creditsArbaeen =>
      'الأربعون النووية للإمام النووي: النص العربي من نسخة hadith-api (المصدر مفتوح، The Unlicense)، https://github.com/fawazahmed0/hadith-api، كما هو، مقسومًا إلى من رواه والكلام ومن أخرجه. مضمَّن ويُتحقق منه بالبصمة.';

  @override
  String get creditsPrayerHadith =>
      'أحاديث تذكير الصلاة: نصوص أحاديث من صحيح البخاري وصحيح مسلم، مقتطعة من النسخ العربية في hadith-api (المصدر مفتوح، The Unlicense)، https://github.com/fawazahmed0/hadith-api، مع رواتها وأرقامها. مضمَّنة ويُتحقق منها بالبصمة.';

  @override
  String get permNotificationsTitle => 'الإشعارات مغلقة';

  @override
  String get permNotificationsPrayer =>
      'بدون إذن الإشعارات لن تصلك تنبيهات مواقيت الصلاة ولا «اقتربت الصلاة».';

  @override
  String get permNotificationsAdhan =>
      'بدون إذن الإشعارات لن يُرفع الأذان عند دخول وقت الصلاة.';

  @override
  String get permNotificationsIqama =>
      'بدون إذن الإشعارات لن يصلك تنبيه الإقامة.';

  @override
  String get permNotificationsAlarms =>
      'بدون إذن الإشعارات لا يعمل المنبه: لا شاشة ولا زرّا إيقاف وغفوة.';

  @override
  String get permNotificationsReminders =>
      'بدون إذن الإشعارات لن تصلك التذكيرات التي فعّلتها: الأذكار والورد والصيام وتذكيراتك.';

  @override
  String get permNotificationsHadith =>
      'بدون إذن الإشعارات لن يصلك تذكير الأحاديث.';

  @override
  String get permPrivacyPoint =>
      'لا يُرسل التطبيق إلا ما تفعّله أنت، ولا إعلانات.';

  @override
  String get permChangePoint => 'يمكنك إيقافه متى شئت من الإعدادات.';

  @override
  String get permExactTitle => 'التوقيت الدقيق غير مسموح';

  @override
  String get permExactBody =>
      'يحتاج أندرويد إلى إذن «المنبهات والتذكيرات» لتأتي التنبيهات في دقيقتها. بدونه قد تتأخر، خاصة والهاتف نائم.';

  @override
  String get permExactAlarmsPoint =>
      'المنبه الذي يتأخر أكثر من عشر دقائق لا يرنّ، بل يصلك إشعار بأنه فاتك.';

  @override
  String get permFullScreenTitle => 'المنبه لا يملأ الشاشة';

  @override
  String get permBatteryTitle => 'توفير البطارية قد يوقفه';

  @override
  String get permBatteryBody =>
      'قد يوقف هاتفك التطبيق ليوفّر البطارية، فلا يصلك التنبيه. اجعل استخدام التطبيق للبطارية «غير مقيَّد».';

  @override
  String get permVolumeTitle => 'صوت المنبه مكتوم';

  @override
  String get permVolumeBody =>
      'مستوى صوت المنبه في هاتفك صفر، فسيهتز المنبه أو يملأ الشاشة دون أن تسمعه.';

  @override
  String get permLocationTitle => 'تعذّر الوصول إلى الموقع';

  @override
  String get permLocationPrivacy =>
      'يُستخدم مكانك لحساب المواقيت والقبلة والمساجد القريبة.';

  @override
  String get permLocationRetry => 'حاول مرة أخرى';

  @override
  String get permAllow => 'السماح';

  @override
  String get permOpenSettings => 'فتح الإعدادات';

  @override
  String get permSoundSettings => 'فتح إعدادات الصوت';

  @override
  String get permHowTo => 'لا أعرف كيف أفعّله';

  @override
  String get guideTitle => 'كيف أفعّله؟';

  @override
  String get guideVersionNote =>
      'قد تختلف أسماء القوائم قليلًا من إصدار لآخر. إن لم تجد الخيار فابحث عن اسمه في بحث الإعدادات.';

  @override
  String get guideOpenNotifications => 'فتح إعدادات الإشعارات';

  @override
  String get guideOpenExact => 'فتح «المنبهات والتذكيرات»';

  @override
  String get guideOpenFullScreen => 'فتح إعدادات ملء الشاشة';

  @override
  String get guideOpenBattery => 'فتح إعدادات التطبيق والبطارية';

  @override
  String get guideOpenAutostart => 'فتح التشغيل التلقائي';

  @override
  String get guideThisPhone => 'هاتفك';

  @override
  String get guideAndroidGeneral => 'أندرويد (عام)';

  @override
  String get guideTopicNotifications => 'تفعيل الإشعارات';

  @override
  String get guideTopicExact => 'المنبهات والتذكيرات';

  @override
  String get guideTopicFullScreen => 'ملء الشاشة بالمنبه';

  @override
  String get guideTopicBackground => 'العمل في الخلفية';

  @override
  String get guideTopicLocation => 'السماح بالموقع';

  @override
  String get guideTopicVolume => 'رفع صوت المنبه';

  @override
  String guideNotificationsAndroid(String app) {
    return 'افتح الإعدادات ثم «التطبيقات» ثم $app.\nاضغط «الإشعارات» وفعّل «السماح بالإشعارات».\nتأكد أن فئات الإشعارات داخلها غير متوقفة.';
  }

  @override
  String guideNotificationsXiaomi(String app) {
    return 'افتح الإعدادات ثم «التطبيقات» ثم «إدارة التطبيقات» ثم $app ثم «الإشعارات».\nفعّل «إظهار الإشعارات».\nفي «أذونات أخرى» (Other permissions) فعّل «الظهور على شاشة القفل» و«النوافذ المنبثقة أثناء العمل في الخلفية».';
  }

  @override
  String guideNotificationsIphone(String app) {
    return 'افتح الإعدادات ثم «الإشعارات» ثم $app.\nفعّل «السماح بالإشعارات»، وأبقِ «الأصوات» و«اللافتات» مفعّلة.';
  }

  @override
  String guideExactAndroid(String app) {
    return 'افتح الإعدادات ثم «التطبيقات» ثم «الوصول الخاص للتطبيقات» (Special app access).\nاضغط «المنبهات والتذكيرات» (Alarms & reminders).\nفعّل $app.';
  }

  @override
  String guideExactSamsung(String app) {
    return 'افتح الإعدادات ثم «التطبيقات».\nاضغط القائمة (⋮) ثم «وصول خاص» (Special access) ثم «المنبهات والتذكيرات».\nفعّل $app.';
  }

  @override
  String guideFullScreenAndroid(String app) {
    return 'افتح الإعدادات ثم «التطبيقات» ثم «الوصول الخاص للتطبيقات» (Special app access).\nاضغط «إشعارات ملء الشاشة» (Full screen notifications).\nفعّل $app.';
  }

  @override
  String guideFullScreenXiaomi(String app) {
    return 'افتح الإعدادات ثم «التطبيقات» ثم «إدارة التطبيقات» ثم $app.\nاضغط «أذونات أخرى» (Other permissions).\nفعّل «الظهور على شاشة القفل» (Show on Lock screen)، و«عرض النوافذ المنبثقة أثناء العمل في الخلفية» (Display pop-up windows while running in the background).';
  }

  @override
  String guideFullScreenIphone(String app) {
    return 'افتح الإعدادات ثم «التطبيقات» ثم $app.\nفعّل «المنبهات» (Alarms).';
  }

  @override
  String guideBackgroundSamsung(String app) {
    return 'افتح الإعدادات ثم «التطبيقات» ثم $app ثم «البطارية»، واختر «غير مقيَّد» (Unrestricted).\nارجع إلى الإعدادات ثم «البطارية» ثم «حدود الاستخدام في الخلفية» (Background usage limits).\nتأكد أن $app ليس في «التطبيقات النائمة» ولا «في سبات عميق»، وأضفه إلى «التطبيقات التي لا تنام أبدًا» (Never sleeping apps).';
  }

  @override
  String guideBackgroundXiaomi(String app) {
    return 'افتح الإعدادات ثم «التطبيقات» ثم «إدارة التطبيقات» ثم $app.\nفعّل «التشغيل التلقائي» (Autostart).\nاضغط «توفير البطارية» (Battery saver) واختر «بلا قيود» (No restrictions).\nافتح التطبيقات الأخيرة، واضغط مطولًا على $app ثم على رمز القفل حتى لا يُغلق.';
  }

  @override
  String guideBackgroundHuawei(String app) {
    return 'افتح الإعدادات ثم «البطارية» ثم «تشغيل التطبيقات» (App launch).\nابحث عن $app وأوقف «الإدارة التلقائية» (Manage automatically).\nفي النافذة التي تظهر فعّل «التشغيل التلقائي» و«التشغيل الثانوي» و«التشغيل في الخلفية»، ثم وافق.';
  }

  @override
  String guideBackgroundHonor(String app) {
    return 'افتح الإعدادات وابحث عن «تشغيل التطبيقات» (App launch).\nأوقف مفتاح $app.\nفي النافذة التي تظهر اختر «الإدارة يدويًا» وفعّل «التشغيل التلقائي» و«التشغيل في الخلفية».';
  }

  @override
  String guideBackgroundOppo(String app) {
    return 'افتح الإعدادات ثم «التطبيقات» ثم «إدارة التطبيقات» ثم $app.\nاضغط «استخدام البطارية» وفعّل «السماح بالنشاط في الخلفية» (Allow background activity) و«السماح بالتشغيل التلقائي» (Allow auto launch).\nفي هواتف Realme قد تجدها في «البطارية» ثم «إدارة بطارية التطبيقات» (App battery management).';
  }

  @override
  String guideBackgroundOneplus(String app) {
    return 'افتح الإعدادات ثم «التطبيقات» ثم «إدارة التطبيقات» ثم $app ثم «استخدام البطارية»، وفعّل «السماح بالنشاط في الخلفية».\nثم «البطارية» ثم «تحسين البطارية» (Battery optimization): اختر $app ثم «عدم التحسين» (Don\'t optimize).\nإن وجدت «التشغيل التلقائي» (Auto-launch) ففعّله.';
  }

  @override
  String guideBackgroundVivo(String app) {
    return 'افتح الإعدادات ثم «التطبيقات» ثم «الوصول الخاص للتطبيقات» ثم «التشغيل التلقائي» (Autostart)، وفعّله لـ $app.\nثم «البطارية» ثم «إدارة استهلاك الطاقة في الخلفية» (Background power consumption management) واسمح لـ $app.\nفي بعض الإصدارات تجدها في تطبيق i Manager.';
  }

  @override
  String guideBackgroundPixel(String app) {
    return 'افتح الإعدادات ثم «التطبيقات» ثم $app.\nاضغط «استخدام التطبيق للبطارية» (App battery usage).\nفعّل «السماح بالاستخدام في الخلفية» واختر «غير مقيَّد» (Unrestricted).';
  }

  @override
  String guideBackgroundAndroid(String app) {
    return 'افتح الإعدادات ثم «التطبيقات» ثم $app ثم «البطارية»، واختر «غير مقيَّد» أو «بلا قيود».\nإن وجدت «التشغيل التلقائي» أو «تحسين البطارية» فاسمح لـ $app.';
  }

  @override
  String guideBackgroundIphone(String app) {
    return 'افتح الإعدادات ثم «عام» ثم «تحديث التطبيقات في الخلفية» (Background App Refresh)، وفعّله لـ $app.\nلا تُغلق $app بسحبه من قائمة التطبيقات، وافتحه كل يوم أو يومين.';
  }

  @override
  String guideLocationAndroid(String app) {
    return 'افتح الإعدادات ثم «التطبيقات» ثم $app ثم «الأذونات» ثم «الموقع».\nاختر «السماح أثناء استخدام التطبيق».\nوتأكد أن «الموقع» مفعّل في الهاتف.';
  }

  @override
  String guideLocationIphone(String app) {
    return 'افتح الإعدادات ثم «الخصوصية والأمن» ثم «خدمات الموقع» وتأكد أنها مفعّلة.\nاختر $app ثم «أثناء استخدام التطبيق».';
  }

  @override
  String get guideVolumeAndroid =>
      'اضغط زر رفع الصوت، ثم وسّع أشرطة الصوت وارفع «المنبه».\nأو من الإعدادات ثم «الصوت» ثم «صوت المنبه» (Alarm volume).';

  @override
  String get guideVolumeIphone =>
      'افتح الإعدادات ثم «الصوت والحس اللمسي» (Sounds & Haptics).\nارفع «مستوى صوت الرنين والتنبيهات».';

  @override
  String get alarmVolumeOff =>
      'صوت المنبه في هاتفك صفر، فلن تسمع المنبه حين يرن.';

  @override
  String get alarmsStopNote =>
      'إن أوقفت التطبيق إيقافًا إجباريًا، أو أغلقه موفّر البطارية، أو لم يُسمح له بالتشغيل التلقائي، تُلغى كل المنبهات حتى تفتحه مرة أخرى.';

  @override
  String get adhanStopNote =>
      'إن أوقفت التطبيق إيقافًا إجباريًا، أو أغلقه موفّر البطارية، أو لم يُسمح له بالتشغيل التلقائي، يتوقف الأذان وتنبيهات الصلاة حتى تفتحه مرة أخرى.';

  @override
  String get alarmMissedTitle => 'منبه فاتك';

  @override
  String get alarmsMissedTitle => 'منبهات فاتتك';

  @override
  String get alarmMissedHint =>
      'لم يرنّ في موعده: كان الهاتف مطفأ، أو التطبيق متوقفًا، أو التوقيت الدقيق غير مسموح. افتح التطبيق لمراجعة الأذونات.';

  @override
  String get alarmMissedChannel => 'منبهات فائتة';

  @override
  String get permAlarmKitTitle => 'المنبهات غير مسموحة';

  @override
  String get alarmsBatteryNote =>
      'قد يمنع توفير البطارية المنبه أو يؤخّره. افتح إعدادات التطبيق، ثم «البطارية»، واختر «غير مقيّد» (وفي بعض الهواتف: «بلا قيود»، أو فعّل «التشغيل التلقائي»).';

  @override
  String get mushafCoverTitle => 'القرآن الكريم';

  @override
  String get mushafCoverOpen => 'افتح المصحف';

  @override
  String get fastingTimeShared => 'الوقت واحد لكل تذكيرات الصيام';

  @override
  String get mushafCloseHintFront =>
      'اسحب من اليمين للشمال لتغلق المصحف وترى غلافه';

  @override
  String get mushafCloseHintBack =>
      'اسحب من الشمال لليمين لتغلق المصحف على ظهره';

  @override
  String get occasionsTitle => 'المناسبات';

  @override
  String get occasionsTileSubtitle =>
      'كم باقي على رمضان والأعياد والأيام الفاضلة';

  @override
  String get occasionsKeywords =>
      'مناسبة، مناسبات، رمضان، عيد، الإسراء، المعراج، ذو الحجة، عرفة، عاشوراء، رأس السنة الهجرية، زكاة الفطر';

  @override
  String get occasionNewYear => 'رأس السنة الهجرية';

  @override
  String get occasionAshura => 'عاشوراء';

  @override
  String get occasionIsraMiraj => 'ذكرى الإسراء والمعراج';

  @override
  String get occasionRamadan => 'أول رمضان';

  @override
  String get occasionLastTen => 'العشر الأواخر من رمضان';

  @override
  String get occasionZakatFitr => 'زكاة الفطر';

  @override
  String get occasionEidFitr => 'عيد الفطر';

  @override
  String get occasionDhulHijjah => 'عشر ذي الحجة';

  @override
  String get occasionArafah => 'يوم عرفة';

  @override
  String get occasionEidAdha => 'عيد الأضحى';

  @override
  String get occasionNewYearNotice => 'غدًا أول المحرم، بداية عام هجري جديد.';

  @override
  String get occasionIsraMirajNotice =>
      'غدًا ٢٧ رجب، وهو التاريخ المشهور لذكرى الإسراء والمعراج، ولم يثبت تحديده.';

  @override
  String get occasionRamadanNotice =>
      'غدًا أول رمضان حسب التقويم. بلّغك الله صيامه وقيامه.';

  @override
  String get occasionLastTenNotice => 'بدأت العشر الأواخر، وفيها ليلة القدر.';

  @override
  String get occasionZakatFitrNotice => 'لا تنسَ زكاة الفطر قبل صلاة العيد.';

  @override
  String get occasionDhulHijjahNotice =>
      'غدًا أول عشر ذي الحجة، والعمل الصالح فيها أحب إلى الله.';

  @override
  String occasionIn(int days, String count) {
    String _temp0 = intl.Intl.pluralLogic(
      days,
      locale: localeName,
      other: 'بعد $count يوم',
      many: 'بعد $count يومًا',
      few: 'بعد $count أيام',
      two: 'بعد يومين',
      one: 'غدًا',
      zero: 'اليوم',
    );
    return '$_temp0';
  }

  @override
  String get occasionsNote =>
      'يأتيك التذكير التاسعة مساء اليوم السابق. التواريخ حسب تقويم أم القرى وقد تختلف يومًا عن رؤية الهلال في بلدك. تذكير عاشوراء وعرفة مع تذكيرات الصيام، والعيدين مع تنبيهات الصلاة.';

  @override
  String fridayAyahSource(String number) {
    return 'سورة الجمعة، الآية $number';
  }

  @override
  String get prayerAyahPageTitle => 'آية الصلاة';

  @override
  String get prayerAyahCopy => 'نسخ الآية';

  @override
  String playerSkipBack(int count, String seconds) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'رجوع $seconds ثانية',
      few: 'رجوع $seconds ثوانٍ',
    );
    return '$_temp0';
  }

  @override
  String playerSkipForward(int count, String seconds) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'تقديم $seconds ثانية',
      few: 'تقديم $seconds ثوانٍ',
    );
    return '$_temp0';
  }

  @override
  String get playerNextSurah => 'السورة التالية';

  @override
  String get playerPreviousSurah => 'السورة السابقة';

  @override
  String get playerButtons => 'أزرار المشغّل';

  @override
  String get playerSkipLength => 'مدة التقديم والرجوع';

  @override
  String playerSeconds(String seconds) {
    return '$seconds ث';
  }

  @override
  String get playerStepUnit => 'زرّا السابق والتالي';

  @override
  String get playerStepAyah => 'آية';

  @override
  String get playerStepSurah => 'سورة';

  @override
  String indexPageShort(String page) {
    return 'ص $page';
  }

  @override
  String get playlistAddShort => 'أضف لقائمة';

  @override
  String get videoBackgroundChoose => 'اختيار';

  @override
  String get videoBackgroundAdjust => 'تعديل';

  @override
  String get videoBrightness => 'الإضاءة';

  @override
  String get videoContrast => 'التباين';

  @override
  String get videoSaturation => 'قوة الألوان';

  @override
  String get videoAddPicture => 'أضف صورة';

  @override
  String videoPictureNumber(String number) {
    return 'صورة $number';
  }

  @override
  String get videoPictureHint =>
      'اسحبها على الفيديو، وكبّرها أو لفّها بإصبعين. مكانها في الوقت من التايم لاين.';

  @override
  String get videoPictureScale => 'حجم الصورة';

  @override
  String get videoPictureTilt => 'ميل الصورة';

  @override
  String get videoPictureHeight => 'ارتفاع الصورة';

  @override
  String get videoPictureRemove => 'حذف هذه الصورة';

  @override
  String get timelineStickerShort => 'ملصق';

  @override
  String get videoMushaf => 'صفحة المصحف';

  @override
  String get videoMushafHint =>
      'من غير خلفية: المصحف كما تقرأه، والآية المتلوّة محدَّدة';

  @override
  String get videoMushafFailed =>
      'تعذّر تحميل صفحات المصحف. تحقّق من الاتصال ثم أعد المحاولة.';

  @override
  String get videoToolsTitle => 'فيديو الآيات';

  @override
  String get videoToolsSubtitle => 'اعمل فيديو لآيات بصوت قارئ وشاركه';

  @override
  String get videoToolsKeywords =>
      'فيديو, ريلز, ستوري, مقطع, تصميم, مشاركة, تلاوة, آيات, مونتاج';

  @override
  String get toolsGroupPrayer => 'الصلاة';

  @override
  String get toolsGroupDhikr => 'الأذكار والدعاء';

  @override
  String get toolsGroupLearn => 'تعلّم ومناسبات';

  @override
  String get videoAction => 'فيديو';

  @override
  String get videoTitle => 'فيديو الآيات';

  @override
  String get videoTabAyahs => 'الآيات';

  @override
  String get videoTabBackground => 'الخلفية';

  @override
  String get videoTabSound => 'الصوت';

  @override
  String get videoTabStyle => 'الشكل';

  @override
  String videoShare(String length) {
    return 'مشاركة الفيديو · $length';
  }

  @override
  String get videoShareWaiting => 'مشاركة الفيديو';

  @override
  String get videoPlay => 'تشغيل المعاينة';

  @override
  String get videoPause => 'إيقاف المعاينة';

  @override
  String get videoCutTitle => 'قص المقطع';

  @override
  String get videoStartsAt => 'يبدأ من';

  @override
  String get videoStopsAt => 'يقف عند';

  @override
  String get videoStartLess => 'ابدأ من الوقف السابق';

  @override
  String get videoStartMore => 'ابدأ من الوقف التالي';

  @override
  String get videoEndLess => 'قف عند الوقف السابق';

  @override
  String get videoEndMore => 'قف عند الوقف التالي';

  @override
  String videoPhrase(String number) {
    return 'المقطع $number';
  }

  @override
  String get videoReading => 'الرواية والخط';

  @override
  String get videoReciter => 'القارئ';

  @override
  String get videoReciterPick => 'اختر القارئ';

  @override
  String videoVoiceFits(String name) {
    return 'صوت مقترح: $name';
  }

  @override
  String get videoRecent => 'فيديوهاتك الأخيرة';

  @override
  String get videoFits => 'تناسب الآيات';

  @override
  String get videoFitsNone => 'خلفيات مقترحة';

  @override
  String get videoAllBackgrounds => 'كل الخلفيات';

  @override
  String get videoOwn => 'صور وفيديوهات من هاتفي';

  @override
  String get videoOwnChosen => 'من هاتفك';

  @override
  String get videoClipAdd => 'أضف صورًا أو فيديوهات';

  @override
  String get videoClipsHint =>
      'تظهر بالترتيب وتتكرر حتى تنتهي التلاوة. اضغط على أي واحدة لقصها أو نقلها أو إزالتها.';

  @override
  String videoClipFilm(String number) {
    return 'فيديو $number';
  }

  @override
  String videoClipPicture(String number) {
    return 'صورة $number';
  }

  @override
  String get videoClipStays => 'مدة ظهور الصورة';

  @override
  String get videoClipWhole =>
      'تظهر طوال التلاوة. أضف غيرها لتحدد مدة كل واحدة.';

  @override
  String get videoClipCut => 'الجزء المعروض';

  @override
  String get videoClipEarlier => 'قدّمها';

  @override
  String get videoClipLater => 'أخّرها';

  @override
  String get videoClipRemove => 'إزالة';

  @override
  String get videoClipUnread => 'تعذّرت قراءة بعض ما اخترته.';

  @override
  String get videoSave => 'حفظ';

  @override
  String get videoSaveToPhone => 'حفظ في الهاتف';

  @override
  String get videoSavedToPhone => 'حُفظ الفيديو في معرض الصور';

  @override
  String get videoSaveFailed => 'تعذّر حفظ الفيديو';

  @override
  String get videoFavourite => 'أضف إلى المفضلة';

  @override
  String get videoUnfavourite => 'إزالة من المفضلة';

  @override
  String get videoFavourites => 'المفضلة';

  @override
  String get videoMineTitle => 'فيديوهاتي';

  @override
  String get videoBackgroundsTitle => 'الخلفيات';

  @override
  String get videoNoneLeft => 'لا توجد فيديوهات';

  @override
  String get videoResume => 'تشغيل الفيديو';

  @override
  String get videoStopPlaying => 'إيقاف مؤقت';

  @override
  String videoDownloading(String percent) {
    return 'يجري التنزيل $percent٪';
  }

  @override
  String get videoOnPhone => 'محفوظة في هاتفك';

  @override
  String get videoUseBackground => 'استخدم هذه الخلفية';

  @override
  String get videoBrowse => 'شاهد الخلفيات';

  @override
  String get videoFull => 'ملء الشاشة';

  @override
  String get videoFullClose => 'إنهاء ملء الشاشة';

  @override
  String get videoShapeTitle => 'مقاس الفيديو';

  @override
  String videoShape(String shape) {
    String _temp0 = intl.Intl.selectLogic(shape, {
      'tall': 'طولي 9:16',
      'post': 'منشور 4:5',
      'square': 'مربع',
      'wide': 'عرضي 16:9',
      'other': '',
    });
    return '$_temp0';
  }

  @override
  String get videoBorderTitle => 'الإطار';

  @override
  String videoBorder(String border) {
    String _temp0 = intl.Intl.selectLogic(border, {
      'none': 'بلا إطار',
      'whole': 'الصورة كاملة',
      'glass': 'زجاجي',
      'black': 'أسود',
      'white': 'أبيض',
      'paper': 'ورقي',
      'green': 'أخضر',
      'night': 'كحلي',
      'custom': 'لون آخر',
      'other': '',
    });
    return '$_temp0';
  }

  @override
  String get videoColourHue => 'اللون';

  @override
  String get videoColourStrength => 'قوة اللون';

  @override
  String get videoColourLight => 'الإضاءة';

  @override
  String get videoWordsPlace => 'مكان الكلام';

  @override
  String get videoMoveHint =>
      'اسحب الصورة أعلاه لتحريكها، وباعد بين إصبعين عليها لتكبيرها.';

  @override
  String get videoClipSpeed => 'السرعة';

  @override
  String get videoSplit => 'شارك على أجزاء';

  @override
  String get videoSplitTitle => 'أقصى مدة للجزء';

  @override
  String videoSplitCount(int count, String n) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$n جزءًا',
      few: '$n أجزاء',
      two: 'جزآن',
      one: 'جزء واحد',
    );
    return '$_temp0';
  }

  @override
  String videoSplitSeconds(String n) {
    return '$n ثانية';
  }

  @override
  String get videoSplitShare => 'شارك الأجزاء';

  @override
  String get videoSplitSave => 'احفظها على الهاتف';

  @override
  String get timelineSplit => 'قص المقطع عند المؤشر';

  @override
  String get timelineSplitShort => 'قص';

  @override
  String get timelineSplitNowhere => 'ضع المؤشر داخل مقطع، بعيدًا عن طرفيه';

  @override
  String get timelineEdit => 'تعديل';

  @override
  String get timelineCopy => 'تكرار';

  @override
  String get timelineDelete => 'حذف';

  @override
  String get timelineDone => 'تم';

  @override
  String get videoBackgroundWatch => 'مشاهدة';

  @override
  String get videoBackgroundDeleteTitle => 'حذف هذه الخلفية؟';

  @override
  String get videoTextTilt => 'ميل الكلام';

  @override
  String get videoZoom => 'التكبير';

  @override
  String get videoFilterTitle => 'فلتر الألوان';

  @override
  String videoFilter(String filter) {
    String _temp0 = intl.Intl.selectLogic(filter, {
      'none': 'كما هي',
      'warm': 'دافئ',
      'cool': 'بارد',
      'vivid': 'زاهي',
      'soft': 'هادئ',
      'mono': 'أبيض وأسود',
      'other': '',
    });
    return '$_temp0';
  }

  @override
  String get videoCorner => 'استدارة الزوايا';

  @override
  String get videoDraftDeleteMessage => 'ستُحذف التعديلات التي لم تُصنع فيديو.';

  @override
  String get videoDraftDeleteTitle => 'حذف المسودة؟';

  @override
  String get videoDrafts => 'المسودات · اضغط مطولًا للحذف';

  @override
  String get videoInner => 'حجم الصورة داخل الإطار';

  @override
  String get videoLookReset => 'إعادة الشكل الأصلي';

  @override
  String get videoFitsAyahs => 'آيات تناسب الخلفية';

  @override
  String videoBackgroundName(String section, String number) {
    return '$section $number';
  }

  @override
  String get videoFilmSound => 'صوت الفيديو المضاف';

  @override
  String get videoFilmSoundHint => 'يُسمع خافتًا تحت التلاوة.';

  @override
  String get videoNature => 'صوت الطبيعة';

  @override
  String get videoNatureHint => 'يبقى أخفض من التلاوة دائمًا.';

  @override
  String get videoSoundsFit => 'تناسب الخلفية';

  @override
  String get videoSoundsMore => 'أصوات أخرى';

  @override
  String get videoInkTitle => 'لون الآيات';

  @override
  String get videoTextSize => 'حجم الخط';

  @override
  String get videoShade => 'تعتيم الخلفية';

  @override
  String get videoTabWriting => 'الكتابة';

  @override
  String get videoAddText => 'أضف كتابة';

  @override
  String videoTextNumber(String number) {
    return 'كتابة $number';
  }

  @override
  String get videoTextLabel => 'الكتابة على الفيديو';

  @override
  String get videoTextHint => 'اكتب ما تريد';

  @override
  String get videoWritingHint =>
      'اسحب الكتابة على المعاينة لتحريكها، وبإصبعين لتكبيرها.';

  @override
  String get videoFontTitle => 'الخط';

  @override
  String videoFont(String font) {
    String _temp0 = intl.Intl.selectLogic(font, {
      'phone': 'خط الهاتف',
      'cairo': 'كايرو',
      'amiri': 'نسخ',
      'kufi': 'كوفي',
      'ruqaa': 'رقعة',
      'mushaf': 'مصحفي',
      'lalezar': 'لاله زار',
      'marhey': 'مرح',
      'messiri': 'المسيري',
      'rakkas': 'رقّاص',
      'lateef': 'لطيف',
      'other': '',
    });
    return '$_temp0';
  }

  @override
  String get videoBold => 'خط عريض';

  @override
  String get videoShadowTitle => 'الظل';

  @override
  String videoShadow(String shadow) {
    String _temp0 = intl.Intl.selectLogic(shadow, {
      'none': 'بدون',
      'soft': 'ناعم',
      'strong': 'واضح',
      'box': 'خلفية',
      'other': '',
    });
    return '$_temp0';
  }

  @override
  String get videoTextColour => 'لون الكتابة';

  @override
  String videoColourName(String colour) {
    String _temp0 = intl.Intl.selectLogic(colour, {
      'white': 'أبيض',
      'gold': 'ذهبي',
      'green': 'أخضر فاتح',
      'blue': 'أزرق فاتح',
      'black': 'أسود',
      'other': '',
    });
    return '$_temp0';
  }

  @override
  String get videoTextScale => 'حجم الكتابة';

  @override
  String get videoTextHeight => 'ارتفاع الكتابة';

  @override
  String get videoTextRemove => 'حذف هذه الكتابة';

  @override
  String get videoLoading => 'جارٍ التحميل…';

  @override
  String videoLoadingPercent(String percent) {
    return 'جارٍ التحميل $percent٪';
  }

  @override
  String get videoOwnText => 'سطر تحت الآيات';

  @override
  String get videoOwnTextHint => 'اسمك مثلًا';

  @override
  String get videoShowReciter => 'اسم القارئ';

  @override
  String videoMaking(String percent) {
    return 'نجهّز الفيديو $percent٪';
  }

  @override
  String get videoMakingHint => 'يُجهَّز على هاتفك، ويُحفظ لتشاركه مرة أخرى.';

  @override
  String get videoStop => 'إلغاء';

  @override
  String get videoVoiceFailed =>
      'تعذّر تحميل التلاوة. تحقق من الإنترنت ثم أعد المحاولة.';

  @override
  String get videoBackgroundFailed =>
      'تعذّر تحميل الخلفية. تحقق من الإنترنت أو اختر خلفية أخرى.';

  @override
  String get videoMakeFailed => 'تعذّر تجهيز الفيديو';

  @override
  String get videoLong => 'أطول من دقيقة، وبعض التطبيقات تقطع الفيديو الطويل.';

  @override
  String get videoEdit => 'تعديل';

  @override
  String get videoReshare => 'مشاركة';

  @override
  String get videoDelete => 'حذف';

  @override
  String get videoDeleteTitle => 'حذف الفيديو؟';

  @override
  String get videoDeleteMessage =>
      'سيُحذف من التطبيق. ما شاركته من قبل لا يتأثر.';

  @override
  String get videoStorageTitle => 'فيديوهات الآيات';

  @override
  String get videoBackgroundsSaved => 'خلفيات الفيديو';

  @override
  String videoBackgroundsHint(String size) {
    return '$size · يمكن تحميلها من جديد';
  }

  @override
  String get videoBackgroundsDeleteMessage =>
      'تبقى الخلفيات المرفقة بالتطبيق، وفيديوهاتك لا تتأثر.';

  @override
  String videoSection(String section) {
    String _temp0 = intl.Intl.selectLogic(section, {
      'majesty': 'عظمة الخلق',
      'sea': 'بحر وأمواج',
      'sky': 'سحاب وسماء',
      'night': 'ليل وبرق',
      'mountains': 'جبال',
      'water': 'شلالات وأنهار',
      'forest': 'غابات',
      'flowers': 'ورد',
      'fields': 'حقول',
      'snow': 'ثلج',
      'other': '',
    });
    return '$_temp0';
  }

  @override
  String videoSound(String sound) {
    String _temp0 = intl.Intl.selectLogic(sound, {
      'thunder': 'رعد ومطر',
      'rain': 'مطر',
      'waves': 'موج البحر',
      'river': 'ماء جارٍ',
      'crickets': 'ليل هادئ',
      'birds': 'عصافير',
      'breeze': 'ريح هادئة',
      'wind': 'ريح متوسطة',
      'gale': 'ريح قوية',
      'other': '',
    });
    return '$_temp0';
  }

  @override
  String videoInk(String ink) {
    String _temp0 = intl.Intl.selectLogic(ink, {
      'white': 'أبيض',
      'gold': 'ذهبي',
      'green': 'أخضر فاتح',
      'blue': 'أزرق فاتح',
      'other': '',
    });
    return '$_temp0';
  }

  @override
  String videoCaption(String surah, String ayahs) {
    return 'سورة $surah · $ayahs';
  }

  @override
  String get videoTabTimeline => 'المونتاج';

  @override
  String get timelineUndo => 'تراجع';

  @override
  String get timelineAddMedia => 'صور وفيديو';

  @override
  String get timelineAddText => 'كلام';

  @override
  String get timelineSpread => 'وزّع الصور على التلاوة';

  @override
  String get timelineZoomIn => 'تقريب الخط الزمني';

  @override
  String get timelineZoomOut => 'إبعاد الخط الزمني';

  @override
  String get timelineHint =>
      'اسحب الشريط للتنقّل، وكبّره بصباعين. اضغط على المقطع لتحديده ثم اسحب طرفيه، واضغط عليه ثانيةً للمزيد. اضغط مطوّلًا لنقله. اضغط في أي مكان لنقل المؤشر.';

  @override
  String get timelineOwnHint =>
      'أضف صورك لترتيبها هنا وتغيير مدة كل منها والانتقال بينها.';

  @override
  String get timelineTextHint =>
      'اسحب الكلام لتغيير وقت ظهوره، واسحب طرفيه لمدته.';

  @override
  String get transitionTitle => 'الانتقال';

  @override
  String get transitionAll => 'طبّقه على الكل';

  @override
  String videoTransition(String kind) {
    String _temp0 = intl.Intl.selectLogic(kind, {
      'cut': 'مباشر',
      'fade': 'تلاشٍ',
      'black': 'عبر الأسود',
      'white': 'ومضة بيضاء',
      'slide': 'انزلاق',
      'zoom': 'تكبير',
      'other': '',
    });
    return '$_temp0';
  }

  @override
  String get shareImageShort => 'صورة';

  @override
  String get shareAudioShort => 'صوت';

  @override
  String get playerShare => 'مشاركة ما تسمعه';

  @override
  String get timelineMediaShort => 'صور';

  @override
  String get timelineSpreadShort => 'وزّع';

  @override
  String get timelineZoomOutShort => 'إبعاد';

  @override
  String get timelineZoomInShort => 'تقريب';
}
