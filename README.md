# مصحفي (Mushafi)

تطبيق قرآن وأذكار ومواقيت صلاة، مكتوب بـ Flutter. يعمل على Android (بخدمات Google) وHuawei (بدونها) وiOS.

- [المتطلبات](#المتطلبات)
- [التشغيل على جهازك](#التشغيل-على-جهازك)
- [الملفات والمفاتيح: كل حاجة تتحط فين](#الملفات-والمفاتيح-كل-حاجة-تتحط-فين)
- [الفحص قبل أي commit](#الفحص-قبل-أي-commit)
- [إصدار ريليز](#إصدار-ريليز)
- [بيانات المتاجر والصور](#بيانات-المتاجر-والصور)
- [اللي لسه ناقص قبل الإنتاج](#اللي-لسه-ناقص-قبل-الإنتاج)
- [بنية المشروع والمستندات](#بنية-المشروع-والمستندات)

## المتطلبات

| الأداة | النسخة | لإيه |
|---|---|---|
| Flutter على الـ `PATH` | 3.50.2 (Dart 3.14)، وهي نفس نسخة الـ CI | الكل. من غير FVM |
| JDK | 21 أو أحدث (الذي مع Android Studio يكفي)؛ بـ 17 يقع فحص lint في بناء الإصدار | Android |
| Android Studio + Android SDK | أحدث مستقرة | Android |
| Mac + Xcode | 27 | iOS. المكتبات بـ Swift Package Manager، مفيش CocoaPods |
| Firebase CLI (`firebase login`) | أحدث | رفع رموز Crashlytics عند البناء على الجهاز فقط |

## التشغيل على جهازك

```sh
git clone https://github.com/elshoram974/mre_quran.git
cd mre_quran
flutter pub get
flutter devices                 # خد رقم الجهاز
flutter run -d <الجهاز>
```

- يبني ويشتغل **من غير أي مفتاح**، وملفات Firebase جوه المستودع. بس شاشات الخريطة محتاجة
  [مفتاح الخرائط](#مفاتيح-الخرائط): على Android مش بترسم من غيره، وعلى iOS فتحها من غيره ممكن يقفل التطبيق.
- **iPhone حقيقي:** افتح `ios/Runner.xcworkspace` في Xcode، واختار الـ Team للهدفين `Runner` و`PrayerWidget`.
- **نصوص الواجهة** في `lib/l10n/app_ar.arb` و`app_en.arb`. الكود المتولّد منها بيتعمل مع `flutter pub get`.

## الملفات والمفاتيح: كل حاجة تتحط فين

**ولا ملف من دول يترفع على git.** كلهم في `.gitignore` ما عدا المذكور إنه «موجود».

| على جهازك | جواه إيه | تجيبه منين |
|---|---|---|
| `keystore/mushafi-keystore.jks` | مفتاح توقيع Android | من صاحب المشروع. **لازم نفس المفتاح** اللي اترفع بيه قبل كده. خليه منه نسخة احتياطية |
| `android/key.properties` | كلمات سر المفتاح (الشكل تحت) | من صاحب المشروع |
| `android/local.properties` | سطر `MAPS_API_KEY=…` | Google Cloud، مفتاح Android |
| `ios/Flutter/GoogleMaps.xcconfig` | سطر `GOOGLE_MAPS_API_KEY=…` | انسخ `GoogleMaps.xcconfig.example`. Google Cloud، مفتاح iOS |
| `shorebird.yaml` | رقم التطبيق على Shorebird | **موجود**. متشغّلش `shorebird init` تاني، عشان بيعمل تطبيق جديد |
| `android/app/google-services.json`، `ios/Runner/GoogleService-Info.plist`، `lib/firebase_options.dart` | إعداد Firebase | **موجودين** |

`android/key.properties`:

```properties
storePassword=…
keyPassword=…
keyAlias=…
storeFile=../../keystore/mushafi-keystore.jks
```

من غير الملف ده بناء الـ release بيتوقّع بمفتاح debug، والمتجر بيرفضه.

### مفاتيح الخرائط

اعمل **مفتاحين منفصلين**، لأن المفتاح الواحد ما ينفعش يتقيّد على Android وiOS مع بعض:

- **Android:** مقيّد على الحزمة `net.mrecode.mre_quran` وبصمات SHA-1 (debug، ومفتاح الرفع، وPlay App Signing، ونسخة
  AppGallery).
- **iOS:** مقيّد على `net.mrecode.mreQuran`.
- **الخدمات:** Maps SDK للمنصة، و**Places API (New)** لـ «أقرب مسجد». من غيرها المساجد بتيجي من OpenStreetMap بس.

التفاصيل والتكلفة: [docs/GOOGLE_MAPS_SETUP.md](docs/GOOGLE_MAPS_SETUP.md). المفتاح بيبقى جوه التطبيق المبني، فالحماية
الحقيقية هي التقييد وحد يومي للاستهلاك.

## الفحص قبل أي commit

```sh
dart format --output=none --set-exit-if-changed lib test
flutter analyze
flutter test
```

- اختبارات الـ `golden` مرسومة على macOS، والـ CI على Linux بيعدّيها.
- اختبارات الجهاز: `flutter test integration_test/app_flow_test.dart -d <الجهاز>`. بتمسح التطبيق من الجهاز بعد ما تخلص.
- قياس الأداء: [docs/PERFORMANCE.md](docs/PERFORMANCE.md).

## إصدار ريليز

| المتجر | الإصدار بيروح فين |
|---|---|
| Google Play | **الاختبار المغلق** لحد ما صاحب المشروع يقرر غير كده |
| Huawei AppGallery | **الإنتاج**، بعد مراجعة Huawei |
| App Store | **الإنتاج**، بعد مراجعة Apple |

الريليز الرسمي بيتبني على الـ CI بـ **Shorebird**، عشان تقدر تبعت إصلاحات بعده من غير مراجعة المتجر.

### مرة واحدة: أسرار GitHub

github.com/elshoram974/mre_quran ← Settings ← Secrets and variables ← Actions

| السر | قيمته | محتاجه لإيه |
|---|---|---|
| `SHOREBIRD_TOKEN` | console.shorebird.dev ← المنظمة ← Service accounts. بيبدأ بـ `sb_api_` | أي بناء أو patch |
| `KEYSTORE_BASE64` | `base64 -i keystore/mushafi-keystore.jks \| pbcopy` | Android |
| `STORE_PASSWORD`، `KEY_PASSWORD`، `KEY_ALIAS` | من `android/key.properties` | Android |
| `MAPS_API_KEY` | مفتاح خرائط Android | Android |
| `PLAY_JSON_BASE64` | `base64` لملف حساب خدمة Google، وله صلاحية الإصدار على التطبيق في Play Console | Google Play |
| `HUAWEI_CLIENT_ID`، `HUAWEI_CLIENT_SECRET` | AppGallery Connect ← Users and permissions ← API key ← Connect API ← تبويب **API client** (الـ Project لازم `N/A`). عمود **ID** هو الـ client id، وعمود **Key** هو الـ secret | Huawei |
| `HUAWEI_APP_ID` | AppGallery Connect ← التطبيق ← **App information** ← APP ID | Huawei |
| `CODEMAGIC_API_TOKEN`، `CODEMAGIC_APP_ID` | من Codemagic (التوكن من إعدادات حسابك، والرقم من رابط التطبيق) | iOS |
| `IOS_MAPS_API_KEY` | مفتاح خرائط iOS | patch لـ iOS |
| `ASC_KEY_ID`، `ASC_ISSUER_ID`، `ASC_KEY_BASE64` | App Store Connect ← Users and Access ← Integrations، مفتاح بصلاحية App Manager، و`base64` لملف `.p8` | «Store listing» لـ App Store بس (اختياري) |

المتغيّر (Variables) `PLAY_TRACK` اختياري، وقيمته الافتراضية `alpha` (الاختبار المغلق).

### مرة واحدة: Codemagic (iOS)

الترتيب مهم:

1. **Apple Developer** ← Identifiers: `net.mrecode.mreQuran` (فعّل **App Groups** بالمجموعة
   `group.net.mrecode.mreQuran`، و**Time Sensitive Notifications**)، و`net.mrecode.mreQuran.PrayerWidget` (**App Groups**
   بنفس المجموعة).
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
   | `mushafi_keys` | `GOOGLE_MAPS_API_KEY` | مفتاح خرائط iOS |

   علّمهم كلهم **Secret**. `CERTIFICATE_PRIVATE_KEY`: استعمل مفتاح تطبيقك السابق لنفس فريق Apple (Apple بتحدد عدد
   الشهادات)، ولو مفيش: `ssh-keygen -t rsa -b 2048 -m PEM -f ~/ios_distribution_private_key -q -N ""`.
7. **GitHub secrets:** `CODEMAGIC_APP_ID` (من رابط التطبيق)، و`CODEMAGIC_API_TOKEN` (نفس توكن تطبيقك السابق).
8. **أول تجربة:** Release & Deploy، علّم `ios` بس، و`publish_mode: draft` (TestFlight).

**المفاتيح تتحط فين؟** اللي بيبني هو اللي بياخد المفتاح: بناء iOS على Codemagic، فمفاتيحه هناك. GitHub محتاج بس يشغّل
Codemagic (`CODEMAGIC_*`)، وpatch لـ iOS بيتبني على GitHub فبياخد `SHOREBIRD_TOKEN` و`IOS_MAPS_API_KEY`.

مع كل `publish` بيبعت Codemagic صفحة App Store بمفتاح `CI CD`: النصوص لو `store_texts` متعلّمة، والصور لو
`pictures_app_store` متعلّمة (الاتنين متعلّمين افتراضيًا).

### كل إصدار

1. ارفع رقم البناء في `version` في `pubspec.yaml` (مثلًا `1.0.1+3` يبقى `1.0.1+4`). المتجر بيرفض رقم اترفع قبل كده.
2. اكتب «ما الجديد»:
   - `android/fastlane/metadata/android/{ar,en-US}/changelogs/default.txt` (من 1 لـ 500 حرف).
   - `ios/fastlane/metadata/{ar-SA,en-US}/release_notes.txt`.
3. لو فيه ميزة جديدة: ضيف اسمها لـ `enabled_features` في Firebase Remote Config، وإلا هتوصل مقفولة.
4. شغّل الفحص، وبعدين commit وpush.
5. GitHub ← Actions ← **Release & Deploy** ← Run workflow، وعلّم على المتجر أو المتاجر اللي عاوزها. كل منصة لوحدها
   ينفع. صفحة كل متجر بتروح معاه: `store_texts` للنصوص، و`pictures_google_play` و`pictures_huawei` و`pictures_app_store`
   لصور كل متجر لوحده. شيل علامة متجر عشان صوره تفضل زي ما هي.

| `publish_mode` | Google Play | AppGallery | iOS |
|---|---|---|---|
| `publish` | الاختبار المغلق | مراجعة ثم إنتاج | App Store (إنتاج) |
| `draft` | مسودة | رفع من غير تقديم | TestFlight بس |

- رفع فرع `production` بيشغّل **Google Play لوحده**. متعلّمش على Google Play بعده يدويًا لنفس رقم البناء، عشان
  Shorebird بيرفض إصدارين لنفس النسخة.
- لو الرفع للمتجر فشل بعد البناء: أعد التشغيل وحط رقم التشغيلة في `reuse_android_aab_run_id`. ونفس الطريقة لو
  رفعت Google Play وعاوز AppGallery بنفس رقم البناء بعدين.
- أول إصدار على App Store: لو Codemagic ما عرفش يقدّمه، النسخة بتبقى اترفعت. اختارها في App Store Connect واضغط
  **Add for Review**.

> ⚠️ `firebase deploy` بينشر `firebase/remote_config_template.json` **فوق** القيم المكتوبة في الـ console. قارن الاتنين
> قبلها. شرح كل مفتاح: [docs/REMOTE_CONFIG_KEYS.md](docs/REMOTE_CONFIG_KEYS.md).

### بناء Android على جهازك (للتجربة)

```sh
firebase login
tool/build_android_release.sh   # build/app/outputs/bundle/release/app-release.aab
```

محتاج `key.properties` ومفتاح الخرائط. **النسخة دي مش مبنية بـ Shorebird**، فما تقدرش تبعتلها patch.

### إصلاح سريع (patch)

GitHub ← Actions ← **Shorebird Patch** من الفرع اللي فيه الإصلاح. `release_version` فاضي معناه النسخة اللي في
`pubspec.yaml`. بيوصل لكود **Dart بس**. أي تغيير في كود Android أو iOS أو الملفات المرفقة أو الصلاحيات محتاج إصدار
جديد.

## بيانات المتاجر والصور

ملفات المستودع هي المصدر، ورفعها بيمسح المكتوب في لوحة المتجر.

| المتجر | الملفات |
|---|---|
| Google Play | `android/fastlane/metadata/android/{ar,en-US}/`، والأيقونة وصورة الغلاف من `app_assets/store/` |
| App Store | `ios/fastlane/metadata/{ar-SA,en-US}/` و`ios/fastlane/screenshots/{ar-SA,en-US}/` |
| AppGallery | نصوص Google Play نفسها. **الصور والأيقونة بتترفع يدويًا** |

الرفع: Actions ← **Store listing**. `google_play_check_only` متعلّمة افتراضيًا (فحص بس)، شيلها عشان ينشر.

تصوير الشاشات من جديد:

```sh
tool/store_screenshots.py play-phone <الجهاز>   # وكمان play-7 و play-10 على إيموليتور Android
tool/store_screenshots.py iphone <الجهاز>       # وكمان iphone-63 و ipad
tool/store_screenshots.py duo-outer <الجهاز>    # iPhone Duo مطوي
tool/store_screenshots.py duo-inner <الجهاز>    # ومفتوح من Device Hub
```

**الملفات اللي التطبيق بينزّلها** (الأذان، التفاسير، سياسة الخصوصية) في مستودع `mre_quran_global` جنب المشروع (فرع
`global`، على GitHub Pages)، وبصماتها SHA-256 مكتوبة في التطبيق. العناوين كلها في `lib/core/config/app_config.dart`.

## اللي لسه ناقص قبل الإنتاج

آخر مراجعة: 16-12-2026. شيل السطر لما يخلص.

**تجهيز الحسابات**

- [ ] أسرار GitHub وإعداد Codemagic (الجدولين فوق). **ولا تشغيلة CI حصلت لسه.**
- [ ] مفتاح خرائط منفصل لكل منصة، وتفعيل Places API (New) والدفع (آخر تجربة رجعت 403).
- [ ] صفحة التطبيق في كل متجر: الخصوصية، التقييم العمري، السعر، الدول (**من غير الصين القارية**)، بيانات المراجعة.
- [ ] App Store: «Make this app available on Mac» متعلّمة لو عايزه يظهر على Mac بشريحة Apple.
- [ ] Google Play: إقرارات Foreground service (فيديو لكل نوع)، وFull-screen intent، وExact alarm. الجمهور المستهدف 13+.
  واختبار مغلق 12 مختبرًا لمدة 14 يومًا لو الحساب شخصي وجديد.

**حقوق المحتوى (أخطر حاجة)**

- [ ] **أصوات الأذان والإقامة والتنبيهات:** مفيش إذن مكتوب لأي تسجيل ([docs/AUDIO_SOURCES.md](docs/AUDIO_SOURCES.md)).
- [ ] **تلاوات everyayah.com:** بتتشغّل وبتتنزّل من غير ترخيص منشور.
- [ ] **خطوط ونصوص مجمع الملك فهد:** الموافقة المكتوبة لسه ما اتطلبتش ([docs/KFGQPC_REQUEST.md](docs/KFGQPC_REQUEST.md)).
- [ ] **نص «حصن المسلم»:** حقوقه لسه مفتوحة ([docs/ADHKAR_SOURCES.md](docs/ADHKAR_SOURCES.md)).

تفاصيل كل بند والنصوص الجاهزة للصق: [docs/STORE_SUBMISSION.md](docs/STORE_SUBMISSION.md). (الموانع B1 وB2 وB6 وB7
المكتوبة فيه اتحلت.)

**لسه ما اتجربش**

- [ ] iPhone حقيقي، وHuawei من غير خدمات Google، وMac بشريحة Apple.
- [ ] رفض الموقع، ورفض الإشعارات، ورفض الموافقة، والتشغيل من غير إنترنت.
- [ ] أول تقديم على App Store من Codemagic.

## بنية المشروع والمستندات

```
lib/app/                 تركيب التطبيق والتنقل (go_router)
lib/core/                الثيم، الودجتس المشتركة، الإعدادات العامة
lib/features/<ميزة>/     data · domain · application (Riverpod) · presentation
lib/l10n/                نصوص العربية والإنجليزية (العربي هو الأساس)
android/app/src/main/    كود Android وأدوات الشاشة الرئيسية
ios/Runner/، ios/PrayerWidget/   كود iOS وأدواته
tool/                    سكربتات البيانات والإصدار والصور
```

| اقرأ | قبل ما |
|---|---|
| [AGENTS.md](AGENTS.md) | تكتب أي كود: القواعد الملزمة |
| [docs/UI_RULES.md](docs/UI_RULES.md) | تغيّر أي واجهة |
| [docs/RELEASE.md](docs/RELEASE.md) | تصدر نسخة |
| [docs/QURAN_SOURCES.md](docs/QURAN_SOURCES.md) | تلمس أي نص أو صفحة قرآن (ممنوع التعديل اليدوي) |
| [docs/DECISIONS.md](docs/DECISIONS.md) | تعرف ليه حاجة معمولة كده |
