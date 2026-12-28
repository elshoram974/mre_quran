# إصدار التطبيق وتحديثه (CI/CD و Shorebird)

| المتجر | أين يذهب الإصدار |
|---|---|
| Google Play | **الاختبار المغلق** حتى يقرر المالك غير ذلك |
| Huawei AppGallery | **الإنتاج**: يُرسل لمراجعة Huawei ثم ينزل للجميع |
| App Store | **الإنتاج**: يُرسل لمراجعة Apple وينزل تلقائيًا بعد الموافقة |

## تجهيز لمرة واحدة

### 1. Shorebird

**تم:** التطبيق مسجّل باسم «Mushafi»، و`shorebird.yaml` في المستودع وضمن `assets` في `pubspec.yaml`. لا تشغّل
`shorebird init` ثانية، فخيار `--force` ينشئ تطبيقًا آخر. (أداة `init` تفشل في تعديل `pubspec.yaml` بسبب
`platforms: [ios]`، فأُضيف السطر يدويًا.)

أنشئ مفتاح API من [console.shorebird.dev](https://console.shorebird.dev) (المنظمة ← Service accounts)،
ويبدأ بـ `sb_api_`. رموز `shorebird login:ci` القديمة توقفت في 1-10-2026.

### 2. أسرار GitHub (Settings ← Secrets and variables ← Actions)

| السر | قيمته |
|---|---|
| `SHOREBIRD_TOKEN` | مفتاح API من Shorebird |
| `KEYSTORE_BASE64` | `base64 -i keystore/mushafi-keystore.jks` |
| `STORE_PASSWORD`، `KEY_PASSWORD`، `KEY_ALIAS` | من `android/key.properties` |
| `ANDROID_MAPS_API_KEY` | `androidApiKey` من `assets/config/google_maps.local.json` |
| `PLAY_JSON_BASE64` | `base64` لملف حساب الخدمة، بعد منحه صلاحية الإصدار لتطبيق «مصحفي» في Play Console |
| `HUAWEI_CLIENT_ID`، `HUAWEI_CLIENT_SECRET`، `HUAWEI_APP_ID` | لـ AppGallery فقط |
| `CODEMAGIC_API_TOKEN`، `CODEMAGIC_APP_ID` | لـ iOS فقط |
| `IOS_MAPS_API_KEY` | لـ patch iOS فقط |
| `CERTIFICATE_PRIVATE_KEY`، ومعه `ASC_*` و`IOS_MAPS_API_KEY` | لبناء iOS على GitHub (`ios_builder: github`) فقط: المفتاح نفسه الذي في Codemagic، وإلا أنشأت Apple شهادة توزيع جديدة |
| `ASC_KEY_ID`، `ASC_ISSUER_ID`، `ASC_KEY_BASE64` | لتشغيل «Store listing» لـ App Store فقط (اختياري): مفتاح API من App Store Connect (Users and Access ← Integrations) بصلاحية App Manager، و`base64` لملف `.p8` |

المتغير (Variables) `PLAY_TRACK` اختياري. قيمته الافتراضية `alpha`، وهو مسار الاختبار المغلق الأول. إن كان مسارك
المغلق مخصصًا باسم آخر فاكتب اسمه هنا.

### 3. iOS (Codemagic)

في `codemagic.yaml` مساران: `ios-release` يقدّم النسخة إلى App Store، و`ios-testflight` يرفعها إلى TestFlight فقط.
يختار «Release & Deploy» بينهما حسب `publish_mode`.

الترتيب:

1. **Apple Developer** ← Identifiers: `net.mrecode.mreQuran` (فعّل **App Groups** بالمجموعة
   `group.net.mrecode.mreQuran`، و**Time Sensitive Notifications**
   و**Push Notifications**)، و`net.mrecode.mreQuran.PrayerWidget` (**App Groups**
   بنفس المجموعة).
   **الإشعارات الفورية (D-221):** بعد تفعيل Push Notifications امسح ملف التوزيع (App Store profile) القديم للتطبيق من
   Profiles ليُنشأ من جديد، وإلا يفشل توقيع بناء iOS. ثم أنشئ مفتاح APNs من Keys (ملف `.p8`) وارفعه في Firebase
   Console ← Project settings ← Cloud Messaging ← Apple app، مع Key ID و Team ID.
2. **App Store Connect** ← تطبيق جديد بـ Bundle ID `net.mrecode.mreQuran`، واملأ الخصوصية والتقييم العمري والسعر والدول
   وبيانات المراجعة.
3. **ارفع الكود على GitHub.** Codemagic بيقرا `codemagic.yaml` من المستودع.
4. **Codemagic** ← Team settings ← Team integrations ← **Developer Portal**: مفتاح API اسمه `CI CD` بالظبط. لو هو نفس
   حساب Apple بتاع تطبيق سابق فهو موجود، ومش هتضيفه تاني.
5. **Codemagic** ← **Add application** ← المستودع ← `codemagic.yaml`.
6. **Environment variables** في التطبيق (أو في مجموعات الفريق لو عاوزها مشتركة):

   | المجموعة | المتغير | القيمة |
   |---|---|---|
   | `shorebird_credentials` | `SHOREBIRD_TOKEN` | نفس بتاع GitHub |
   | `shorebird_credentials` | `CERTIFICATE_PRIVATE_KEY` | محتوى المفتاح الخاص لشهادة التوزيع كله |
   | `mushafi_keys` | `IOS_MAPS_API_KEY` | مفتاح خرائط iOS |

   علّمهم كلهم **Secret**. `CERTIFICATE_PRIVATE_KEY`: استعمل مفتاح تطبيقك السابق لنفس فريق Apple (Apple بتحدد عدد
   الشهادات)، ولو مفيش: `ssh-keygen -t rsa -b 2048 -m PEM -f ~/ios_distribution_private_key -q -N ""`.
7. **GitHub secrets:** `CODEMAGIC_APP_ID` (من رابط التطبيق)، و`CODEMAGIC_API_TOKEN` (نفس توكن تطبيقك السابق).
8. **أول تجربة:** Release & Deploy، علّم `ios` بس، و`publish_mode: draft` (TestFlight).

مع كل إصدار `publish` يرسل `ios-release` صفحة App Store بمفتاح `CI CD` قبل رفع النسخة: النصوص عند `store_texts`،
والصور عند `pictures_app_store` (الاثنان معلَّمان افتراضيًا). إن فشلت هذه الخطوة تظهر **Store page** فاشلة في Codemagic
وتُرفع النسخة، فافتح سجلها. لرفع الصفحة بلا بناء: Actions ← «Store listing» ← `app_store` (يلزم `ASC_*`). إصدار
«Waiting for Review» لا تتغير صوره: اسحبه من المراجعة أولًا.

## إصدار جديد

1. ارفع `version` في `pubspec.yaml` (مثل `1.0.2+4`): الاسم أعلى من المنشور على App Store، ورقم البناء لم يُرفع قبل.
   الفحص: `python3 tool/validate_store_metadata.py --live`.
2. حدّث `android/fastlane/metadata/android/{ar,en-US}/changelogs/default.txt` (حتى 500 حرف).
3. إن أضافت النسخة ميزة جديدة، أضف اسمها إلى `enabled_features` في Firebase Remote Config وانشره، وإلا وصلت
   متوقفة (`docs/REMOTE_CONFIG_KEYS.md`).
4. حدّث `ios/fastlane/metadata/{ar-SA,en-US}/release_notes.txt` لـ App Store.
5. شغّل «Release & Deploy» يدويًا من Actions، وعلّم على ما تريد من المتاجر (كل منصة وحدها ممكنة)، و`publish_mode: publish`.
   كل إصدار يأخذ معه صفحة متجره، وكلها معلَّمة افتراضيًا:

   | الخيار | ما يرسله |
   |---|---|
   | `store_texts` | النصوص (الاسم والوصف والكلمات) لكل متجر معلَّم. «ما الجديد» يذهب دائمًا |
   | `pictures_google_play` | أيقونة Google Play وغلافه وصوره. ما عليه منها لا يُرفع ثانيًا |
   | `pictures_huawei` | أيقونة AppGallery وصوره، بدل التي عليه |
   | `pictures_app_store` | صور App Store، بدل التي عليه |

   أزل علامة متجر لتبقى صوره كما هي. مجلد صور فارغ لا يمسح صور المتجر. على Google Play، `draft` يرفع النسخة
   وملاحظاتها فقط، والصفحة تذهب مع `publish` أو من «Store listing». الصفحة تُرسل بعد النسخة ومنفصلة عنها، ففشلها على
   Google Play أو AppGallery لا يوقف الإصدار: يظهر تحذيرًا في صفحة التشغيل، فأعد إرسالها من «Store listing».
   وإن طالت معالجة AppGallery للملف أكثر من 20 دقيقة تفشل الخطوة والنسخة مرفوعة: أرسلها للمراجعة من لوحته.
6. `ios_builder` يختار أين يُبنى iOS: `codemagic` (الافتراضي) أو `github` (ماك من GitHub، ودقيقته تُحسب بعشر في
   المستودع الخاص). المسار على GitHub يفعل ما يفعله `codemagic.yaml` خطوة بخطوة، فأي تغيير في أحدهما يلزم الآخر.
   لم يُجرَّب إصدار فعلي من GitHub بعد. وما يلي عن Codemagic: وظيفة iOS تبدأ بناء Codemagic وتنتهي فورًا، ولا تنتظره: دقائق GitHub لا تُصرف في مراقبة خدمة أخرى. النجاح
   أو الفشل (وفشل خطوة مثل **Store page**) تراه في Codemagic نفسه، وفي رابط البناء في ملخص التشغيلة.
   ويبني Codemagic النسخة (commit) التي نجحت فيها الفحوص، لا آخر ما في الفرع.

| `publish_mode` | Google Play | AppGallery | iOS |
|---|---|---|---|
| `publish` | الاختبار المغلق | إرسال للمراجعة (إنتاج) | إرسال إلى App Store (إنتاج) |
| `draft` | مسودة | رفع دون إرسال | TestFlight فقط |

رفع فرع `production` يشغّله تلقائيًا، لكن **لـ Google Play وحده** (الاختبار المغلق)، مع صفحته كاملة. لا تعلّم على Google Play بعده في
تشغيل يدوي لنفس رقم البناء: Shorebird يرفض إصدارًا ثانيًا لنفس النسخة.

**App Store:** التطبيق منشور (1.0.1)، فكل إصدار تحديث. إن رفض Codemagic خطوة الإرسال فالنسخة تكون قد رُفعت: أنشئ
الإصدار في App Store Connect واخترها واضغط «Add for Review». لم يُجرَّب مسار CI هذا بعد.

## الاختبارات والكاش

- الفحوص نفسها (`.github/workflows/checks.yml`) قبل كل إصدار وكل patch.
- أدوات Ruby مثبتة على نسخها (`android/Gemfile.lock` و`ios/Gemfile.lock`)؛ لتحديثها: `bundle update` داخل المجلد
  ثم كوميت.
- الفحوص تشغّل اختبارات ما تغيّر فقط (`tool/affected_tests.py`) منذ آخر مرة نجحت فيها على الفرع، وعند أول تشغيل
  منذ النسخة السابقة. تغيير الاعتماديات (`pubspec.lock`) يشغّل الكل.
- في «Release & Deploy»: علامة `run_tests` معلَّمة افتراضيًا، أزلها لتخطي الاختبارات (وتُختبر تعديلاتها في التشغيل
  التالي). علامة `all_tests` تشغّل الكل.
- على جهازك: `TZ=Africa/Cairo python3 tool/affected_tests.py --base HEAD --run`.
- GitHub: بعد كل تشغيل يحذف «Cache cleanup» كل كاش حلّ محله أحدث منه (`tool/prune_caches.py`)، فيبقى واحد من كل نوع.
- Codemagic بلا كاش.

## بيانات المتاجر (الوصف والصور و«ما الجديد»)

مصدرها الوحيد ملفات المستودع. ما يُرفع منها يحل محل المكتوب في لوحة المتجر.
قواعد كتابتها وحدود الحروف وفحصها الإلزامي في [STORE_METADATA.md](STORE_METADATA.md).

| المتجر | الملفات |
|---|---|
| Google Play | `android/fastlane/metadata/android/{ar,en-US}/`: العنوان والوصف و`changelogs/default.txt`. اللقطات وصورة الغلاف من `app_assets/screens_mockup/android/`، والأيقونة `app_assets/icon/icon-512.png` |
| App Store | `ios/fastlane/metadata/{ar-SA,en-US}/`، واللقطات من `app_assets/screens_mockup/ios/` |
| AppGallery | نصوص Google Play نفسها (الوصف والمقدمة و«ما الجديد»). الاسم هو المكتوب تحت الأيقونة (`app_name` في `android/app/src/main/res/values{,-ar}/strings.xml`): «مصحفي» و«Mushafi». الصور من `app_assets/screens_mockup/huawei/phone/` والأيقونة `app_assets/icon/icon-216.png` |

- «ما الجديد» يذهب مع كل إصدار: Google Play من `changelogs/default.txt`، وAppGallery منه أيضًا.
- لرفع صفحة بلا إصدار: Actions ← «Store listing»، علّم المتجر (أو المتاجر)، واختر في `send` النصوص والصور معًا أو
  النصوص وحدها أو الصور وحدها. Google Play يبدأ بوضع الفحص فقط (`google_play_check_only`)؛ أزل العلامة لينشر.
- AppGallery: رمزا اللغتين `ar` و`en-US`. ما يُرفع بلا إصدار ينتظر في AppGallery Connect حتى ترسله للمراجعة من
  اللوحة. الأيقونة 216×216 والصور من 3 إلى 5، 720×1280، أي 9:16 ([جدول Huawei](https://developer.huawei.com/consumer/en/doc/AppGallery-connect-References/agcapi-file-requirement-0000001158365071)).
- App Store: التطبيق يجب أن يكون منشأً في App Store Connect. الصور تحل محل صور الإصدار الذي يُحرَّر.

## السكرينات

```bash
tool/store_screenshots.py play-phone <جهاز>   # و play-7 و play-10 على محاكي أندرويد
tool/store_screenshots.py iphone <جهاز>       # محاكي iPhone 6.3"
tool/store_screenshots.py ipad <جهاز>         # محاكي iPad 13"
tool/store_screenshots.py duo-outer <جهاز>    # محاكي iPhone Duo مطويًا
tool/store_screenshots.py duo-inner <جهاز>    # ومفتوحًا من Device Hub
tool/store_screenshots.py appgallery          # أيقونة AppGallery وصوره من جديد
python3 tool/store_assets/render.py           # كل صور المتاجر من الصور الخام، بلا محاكي
```

`<جهاز>` من `flutter devices`. الأداة تشغّل التطبيق بالعربية ثم الإنجليزية، وتضبط شريط الحالة، وتحفظ الصور الخام في
`build/store_raw/` (لا تُحفظ في git)، ثم تصنع صور المتجر (إطار وعنوان) في أماكنها أعلاه (`tool/store_assets/README.md`). تحتاج
Python مع Pillow وGoogle Chrome. المكان المعروض مكة المكرمة. صفحة التحفيظ غير مصوّرة عمدًا حتى لا تبدو القائمة موجهة
للأطفال. المقاسات المصنوعة هي الإجبارية فقط.

### يُرفع يدويًا في App Store Connect

fastlane لا يرفعها. لكل لغة، ثم تُراجَع في أداة المعاينة هناك:

| الخانة | العربية | الإنجليزية |
|---|---|---|
| Product page header | `app_assets/screens_mockup/ios/header/ar/apple_header.png` | `…/header/en-US/apple_header.png` |
| Search results | `app_assets/screens_mockup/ios/search/ar/apple_search.png` | `…/search/en-US/apple_search.png` |

كل صور المتاجر محفوظة أيضًا بأسمائها في `app_assets/screens_mockup/<منصة>/<مقاس>/<لغة>/`.

## تقارير الأعطال (Crashlytics)

الرموز تُرفع وحدها مع كل بناء، ولا مفتاح لها:

- **Android:** ملف R8 ترفعه إضافة Gradle، ورموز Dart يرفعها `tool/upload_dart_symbols.sh android` (في الإصدار وفي
  الـ patch).
- **iOS:** ملفات dSYM، ومنها رموز Dart، يرفعها `tool/upload_dart_symbols.sh ios` على Codemagic.

إن فشل الرفع لا يفشل الإصدار، ويظهر تحذير في السجل. الرموز محفوظة مع التشغيلة (GitHub: `android-symbols`،
Codemagic: artifacts) فتُرفع يدويًا بالأداة نفسها. لم تُجرَّب تشغيلة CI بعد: بعد أول إصدار تأكد في Firebase Console
← Crashlytics أنه لا توجد dSYM مفقودة.

## إصلاح سريع (patch)

Actions ← «Shorebird Patch» من الفرع الذي فيه الإصلاح. تمر الفحوص أولًا، وتُحفظ رموز الأعطال مع التشغيلة 90 يومًا
(`patch-symbols-android` و`patch-symbols-ios`)؛ رموز Android تُرفع أيضًا إلى Crashlytics. يصل لكود Dart فقط. أي تغيير في كود أندرويد أو iOS أو
الملفات المرفقة (ومنها `assets/quran/tafsir/books.json`) أو الصلاحيات يحتاج إصدارًا جديدًا.
وإن كان الفرع يحمل تغييرًا كهذا وكود Dart يعمل بدونه (يسأل المنصة أولًا ويخفي ما ليس فيها)، فيُنشر الـ patch مع
`allow_native_diffs` و`allow_asset_diffs`، ولا يصل ذلك التغيير إلا مع الإصدار التالي.

## انتقال Google Play إلى الإنتاج لاحقًا

اضبط المتغير `PLAY_TRACK` على `production`. راجع قبله `docs/STORE_SUBMISSION.md`.
