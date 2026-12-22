# الرفع على المتاجر: الكيات والخطوات

## الخلاصة: كل متجر هياخد إيه

| المتجر | اللي هترفعه دلوقتي يروح فين |
|---|---|
| **Google Play** | **اختبار مغلق** بس. لسه ما طلبتش الإنتاج، ومفيش حاجة هنا بتطلبه |
| **Huawei AppGallery** | **إنتاج (Production)**: يتبعت لمراجعة Huawei، وبعد الموافقة ينزل للناس |
| **App Store (iOS)** | **إنتاج (Production)**: يتبعت لمراجعة Apple، وبعد الموافقة ينزل لوحده |

الكلام ده لما تشغّل **Release & Deploy** بإيدك وتختار `publish_mode: publish`.

| `publish_mode` | Google Play | Huawei | iOS |
|---|---|---|---|
| `publish` | اختبار مغلق | إنتاج | App Store (إنتاج) |
| `draft` | مسودة | يترفع من غير ما يتقدّم | TestFlight بس |

رفع فرع `production` بيشغّل Google Play لوحده (اختبار مغلق). Huawei وiOS لازم تشغيل بالإيد.

> الإعداد ده **ما اتجربش** لسه: مفيش ولا تشغيلة حصلت على GitHub أو Codemagic.

---

## 1. قبل أي حاجة (مرة واحدة)

### أ) ارفع الكود على GitHub
GitHub وCodemagic بيبنوا من اللي مرفوع، مش من جهازك.

### ب) Shorebird (اتعمل)
`shorebird.yaml` موجود ومتضاف لـ `pubspec.yaml` ومعمول له كوميت، والتطبيق على Shorebird اسمه «Mushafi».

**ما تشغّلش `shorebird init` تاني**، ولا بالذات `--force`، عشان بيعمل تطبيق جديد. فاضل بس مفتاح `SHOREBIRD_TOKEN` (الجدول اللي تحت).

---

## 2. أسرار GitHub

المكان: github.com/elshoram974/mre_quran ← **Settings** ← **Secrets and variables** ← **Actions** ← **New repository secret**

**ما تكتبش أي قيمة منهم في ملف جوه المشروع.**

### Android (لازمين لـ Google Play وHuawei)

| الاسم | تجيبه منين |
|---|---|
| `SHOREBIRD_TOKEN` | console.shorebird.dev ← المنظمة ← Service accounts ← مفتاح جديد. بيبدأ بـ `sb_api_` |
| `KEYSTORE_BASE64` | `base64 -i keystore/mushafi-keystore.jks \| pbcopy` وبعدين الصق |
| `STORE_PASSWORD` | قيمة `storePassword` من `android/key.properties` |
| `KEY_PASSWORD` | قيمة `keyPassword` من نفس الملف |
| `KEY_ALIAS` | قيمة `keyAlias` من نفس الملف |
| `ANDROID_MAPS_API_KEY` | قيمة `androidApiKey` من `assets/config/google_maps.local.json` |

لازم يكون نفس الـ keystore اللي رفعت بيه على Google Play قبل كده، وإلا هيترفض.

### Google Play

| الاسم | تجيبه منين |
|---|---|
| `PLAY_JSON_BASE64` | Google Cloud ← فعّل **Google Play Android Developer API** ← اعمل Service account ← مفتاح JSON. بعدين Play Console ← **Users and permissions** ← ادعي إيميل الـ service account وادّيله صلاحية الإصدار لتطبيق «مصحفي». وبعدين `base64 -i الملف.json \| pbcopy` |

متغير `PLAY_TRACK` (في تبويب **Variables**): **سيبه فاضي**. الفاضي معناه `alpha`، يعني الاختبار المغلق. ما تكتبش فيه `production`. لو مسار الاختبار المغلق عندك باسم تاني، اكتب اسمه.

### Huawei

من AppGallery Connect (أسماء القوائم ممكن تختلف شوية):

| الاسم | تجيبه منين |
|---|---|
| `HUAWEI_CLIENT_ID` | **Users and permissions** ← **API key** ← **Connect API** ← تبويب **API client** (الـ Project لازم `N/A`)، عمود **ID** |
| `HUAWEI_CLIENT_SECRET` | نفس السطر، عمود **Key** (أيقونة النسخ، أو **Download**) |
| `HUAWEI_APP_ID` | صفحة التطبيق ← **App information** |

### iOS

| الاسم | تجيبه منين | بيتستخدم في |
|---|---|---|
| `CODEMAGIC_API_TOKEN` | Codemagic ← الإعدادات ← **Codemagic API** ← التوكن | الرفع |
| `CODEMAGIC_APP_ID` | من رابط التطبيق: `codemagic.io/app/<APP_ID>` | الرفع |
| `IOS_MAPS_API_KEY` | قيمة `iosApiKey` من `assets/config/google_maps.local.json` | الـ patch بس |
| `ASC_KEY_ID` | App Store Connect ← **Users and Access** ← **Integrations** ← **App Store Connect API** (صلاحية App Manager) | «Store listing» بس (اختياري) |
| `ASC_ISSUER_ID` | نفس الصفحة، فوق | «Store listing» بس (اختياري) |
| `ASC_KEY_BASE64` | `base64 -i AuthKey_XXXX.p8 \| pbcopy` | «Store listing» بس (اختياري) |

ملف `.p8` بيتحمّل **مرة واحدة**. احفظه برا المشروع.

---

## 3. إعداد Codemagic (iOS)

مفاتيح بناء iOS بتتحط **في Codemagic**، مش في GitHub. الترتيب مهم:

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
   | `mushafi_keys` | `IOS_MAPS_API_KEY` | مفتاح خرائط iOS |

   علّمهم كلهم **Secret**. `CERTIFICATE_PRIVATE_KEY`: استعمل مفتاح تطبيقك السابق لنفس فريق Apple (Apple بتحدد عدد
   الشهادات)، ولو مفيش: `ssh-keygen -t rsa -b 2048 -m PEM -f ~/ios_distribution_private_key -q -N ""`.
7. **GitHub secrets:** `CODEMAGIC_APP_ID` (من رابط التطبيق)، و`CODEMAGIC_API_TOKEN` (نفس توكن تطبيقك السابق).
8. **أول تجربة:** Release & Deploy، علّم `ios` بس، و`publish_mode: draft` (TestFlight).

---

## 4. قبل أول إنتاج: صفحات المتاجر

المراجعة بترفض لو الصفحة ناقصة. دي بتتعمل بالإيد من لوحة كل متجر.

### App Store Connect
- [ ] تطبيق جديد بـ Bundle ID `net.mrecode.mreQuran`.
- [ ] **App Privacy** (الإجابات في `docs/STORE_SUBMISSION.md` قسم 3.2).
- [ ] التقييم العمري، السعر (مجاني)، الدول (**من غير الصين القارية**).
- [ ] **أجهزة Mac (Apple Silicon):** في **Pricing and Availability** سيب «Make this app available on Mac» متعلّمة (متعلّمة لوحدها). التطبيق بيظهر هناك باسم «مصحفي»، ومنبهات الصلاة بتشتغل عليه كإشعارات. جرّبه على Mac من TestFlight قبل الإنتاج.
- [ ] الصور والوصف بيتبعتوا مع كل إصدار (`store_texts` و`pictures_app_store` متعلّمين افتراضيًا).
- [ ] بيانات المراجعة وملاحظتها (قسم 2.5 في نفس الملف).
- [ ] أول مرة: لو Codemagic ما عرفش يقدّم، النسخة هتكون اترفعت. اختارها واضغط **Add for Review**.

### AppGallery Connect
- [ ] تطبيق جديد بـ Package `net.mrecode.mre_quran`.
- [ ] الاسم والوصف والأيقونة والصور بتتبعت مع الإصدار (`store_texts` و`pictures_huawei`)، أو لوحدها من «Store listing».
- [ ] رابط الخصوصية: `https://elshoram974.github.io/mre_quran_global/privacy/`.
- [ ] نموذج الخصوصية، التقييم العمري، الدول (من غير الصين القارية).

### Google Play (اختبار مغلق)
- [ ] قائمة المختبرين على المسار المغلق.
- [ ] إقرارات **App content** (قسم 4 في `docs/STORE_SUBMISSION.md`).
- [ ] لو حسابك شخصي واتعمل بعد 13-11-2023: محتاج 12 مختبر لمدة 14 يوم متصلين قبل ما تطلب الإنتاج.

---

## 5. الرفع نفسه

1. لو رقم البناء الحالي `1.0.1+3` اترفع قبل كده على أي متجر، زوّده في `pubspec.yaml`.
2. راجع «ما الجديد»: `android/fastlane/metadata/android/*/changelogs/default.txt` و`ios/fastlane/metadata/*/release_notes.txt`.
3. ارفع على `main`.
4. GitHub ← **Actions** ← **Release & Deploy** ← **Run workflow**.
5. علّم اللي عاوزه من `google_play` و`huawei` و`ios`، وسيب `publish_mode` على `publish`. صفحة كل متجر بتروح معاه:
   شيل `pictures_…` بتاع متجر عشان صوره تفضل زي ما هي، أو `store_texts` عشان النصوص.
6. تابع: Android وHuawei من GitHub، وiOS من Codemagic.

للتجربة الأولى الأأمن: `publish_mode: draft`، مفيش حاجة بتروح للمراجعة.

إصلاح Dart صغير من غير مراجعة متاجر: Actions ← **Shorebird Patch**.

---

## 6. خد بالك قبل الإنتاج

- **الأصوات:** أصوات الأذان والإقامة وتلاوات `everyayah.com` **من غير إذن مكتوب** (B3 وB4 في `docs/STORE_SUBMISSION.md`). ممكن Apple أو Huawei يرفضوا التطبيق، أو يتشال بعد شكوى من صاحب حق.
- **خط المصحف ونص «حصن المسلم»:** الإذن لسه ما اتطلبش أو مش مكتوب (Q5 وQ6).
- **Remote Config:** تم. `quran_teaching` منشور في `enabled_features` مع باقي الميزات، ومفيش حاجة مطلوبة منك. عند إضافة ميزة جديدة بعدين ضيف اسمها من الـ console، **وما تعملش `firebase deploy`** للقالب اللي في المشروع عشان رقم الواتساب المنشور مختلف.
- **مفتاح الخرائط:** قيّده في Google Cloud بالـ package والـ bundle ID وبصمة التوقيع.
