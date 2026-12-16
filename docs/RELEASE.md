# إصدار التطبيق وتحديثه (CI/CD و Shorebird)

Google Play **في الاختبار المغلق**. كل إصدار يذهب إليه حتى يقرر المالك غير ذلك.

## تجهيز لمرة واحدة

### 1. Shorebird

```bash
shorebird login
shorebird init --display-name "Mushafi"
```

ينشئ `shorebird.yaml` ويضيفه إلى `assets` في `pubspec.yaml`. اعمل commit للملفين.
ثم أنشئ مفتاح API من [console.shorebird.dev](https://console.shorebird.dev) (المنظمة ← Service accounts)،
ويبدأ بـ `sb_api_`. رموز `shorebird login:ci` القديمة توقفت في 1-10-2026.

### 2. أسرار GitHub (Settings ← Secrets and variables ← Actions)

| السر | قيمته |
|---|---|
| `SHOREBIRD_TOKEN` | مفتاح API من Shorebird |
| `KEYSTORE_BASE64` | `base64 -i keystore/mushafi-keystore.jks` |
| `STORE_PASSWORD`، `KEY_PASSWORD`، `KEY_ALIAS` | من `android/key.properties` |
| `MAPS_API_KEY` | من `android/local.properties` |
| `PLAY_JSON_BASE64` | `base64` لملف حساب الخدمة، بعد منحه صلاحية الإصدار لتطبيق «مصحفي» في Play Console |
| `HUAWEI_CLIENT_ID`، `HUAWEI_CLIENT_SECRET`، `HUAWEI_APP_ID` | لـ AppGallery فقط |
| `CODEMAGIC_API_TOKEN`، `CODEMAGIC_APP_ID` | لـ iOS فقط |
| `IOS_MAPS_API_KEY` | لـ patch iOS فقط |
| `ASC_KEY_ID`، `ASC_ISSUER_ID`، `ASC_KEY_BASE64` | لرفع بيانات App Store فقط: مفتاح API من App Store Connect (Users and Access ← Integrations) بصلاحية App Manager، و`base64` لملف `.p8` |

المتغير (Variables) `PLAY_TRACK` اختياري. قيمته الافتراضية `alpha`، وهو مسار الاختبار المغلق الأول. إن كان مسارك
المغلق مخصصًا باسم آخر فاكتب اسمه هنا.

### 3. iOS (Codemagic)

أضف المستودع في Codemagic، واربط App Store Connect باسم `CI CD`، وأنشئ مجموعتي المتغيرات
`shorebird_credentials` (`SHOREBIRD_TOKEN`) و`mushafi_keys` (`GOOGLE_MAPS_API_KEY`). فعّل App Groups
(`group.net.mrecode.mreQuran`) وTime Sensitive Notifications على معرّف التطبيق، وApp Groups على
`net.mrecode.mreQuran.PrayerWidget`.

يحتاج التوقيع أيضًا إلى `CERTIFICATE_PRIVATE_KEY` (Secret) في إحدى المجموعتين: المفتاح الخاص لشهادة التوزيع.
استعمل مفتاح تطبيق سابق لنفس فريق Apple إن وُجد، لأن Apple تحدّ عدد شهادات التوزيع. وإلا فأنشئ واحدًا واحفظه
خارج المستودع، ثم الصق الملف كاملًا:

```bash
ssh-keygen -t rsa -b 2048 -m PEM -f ~/ios_distribution_private_key -q -N ""
```

## إصدار جديد

1. ارفع رقم البناء في `version` في `pubspec.yaml` (مثل `1.0.1+3`). المتجر يرفض رقمًا سبق رفعه.
2. حدّث `android/fastlane/metadata/android/{ar,en-US}/changelogs/default.txt` (حتى 500 حرف).
3. إن أضافت النسخة ميزة جديدة، أضف اسمها إلى `enabled_features` في Firebase Remote Config وانشره، وإلا وصلت
   متوقفة (`docs/REMOTE_CONFIG_KEYS.md`).
4. ادمج في فرع `production` وارفعه. يعمل «Release & Deploy»: فحص، ثم Shorebird release، ثم الاختبار المغلق.

أو شغّله يدويًا من Actions واختر الوجهة. `publish_mode: draft` يرفع دون إرسال للمختبرين.

## بيانات المتاجر (الوصف والصور و«ما الجديد»)

مصدرها الوحيد ملفات المستودع. ما يُرفع منها يحل محل المكتوب في لوحة المتجر.

| المتجر | الملفات |
|---|---|
| Google Play | `android/fastlane/metadata/android/{ar,en-US}/`: العنوان والوصف و`changelogs/default.txt` و`images/*Screenshots/`. الأيقونة وصورة الغلاف من `app_assets/store/` |
| App Store | `ios/fastlane/metadata/{ar-SA,en-US}/` و`ios/fastlane/screenshots/{ar-SA,en-US}/` |
| AppGallery | نصوص Google Play نفسها (الوصف والمقدمة و«ما الجديد»). اسم التطبيق «مصحفي» / «Mushafi» يُكتب في اللوحة |

- «ما الجديد» يذهب مع كل إصدار: Google Play من `changelogs/default.txt`، وAppGallery منه أيضًا.
- لرفع الوصف والصور: Actions ← «Store listing»، واختر المتجر. Google Play يبدأ بوضع الفحص فقط
  (`google_play_check_only`)؛ أزل العلامة لينشر.
- AppGallery: **الصور والأيقونة تُرفع يدويًا من اللوحة**، فلم أتحقق من رموز أنواع الملفات في واجهة Huawei. ولم أتحقق
  أيضًا من رمز اللغة العربية `ar` لديهم؛ إن رُفض فاستعمل الرمز الظاهر في اللوحة.
- App Store: التطبيق يجب أن يكون منشأً في App Store Connect. «ما الجديد» يتجاوزه fastlane في الإصدار الأول.

## السكرينات

```bash
tool/store_screenshots.py play-phone <جهاز>   # و play-7 و play-10 على محاكي أندرويد
tool/store_screenshots.py iphone <جهاز>       # محاكي iPhone 6.9"
tool/store_screenshots.py iphone-63 <جهاز>    # محاكي iPhone 6.3"
tool/store_screenshots.py ipad <جهاز>         # محاكي iPad 13"
tool/store_screenshots.py duo-outer <جهاز>    # محاكي iPhone Duo مطويًا
tool/store_screenshots.py duo-inner <جهاز>    # ومفتوحًا من Device Hub
```

`<جهاز>` من `flutter devices`. الأداة تشغّل التطبيق بالعربية ثم الإنجليزية، وتضبط شريط الحالة، وتكتب صور JPEG في
أماكنها أعلاه. المكان المعروض مكة المكرمة. صفحة التحفيظ غير مصوّرة عمدًا حتى لا تبدو القائمة موجهة للأطفال.

## إصلاح سريع (patch)

Actions ← «Shorebird Patch» من الفرع الذي فيه الإصلاح. يصل لكود Dart فقط. أي تغيير في كود أندرويد أو iOS أو
الملفات المرفقة (ومنها `assets/quran/tafsir/books.json`) أو الصلاحيات يحتاج إصدارًا جديدًا.

## الانتقال إلى الإنتاج لاحقًا

اضبط المتغير `PLAY_TRACK` على `production`. راجع قبله `docs/STORE_SUBMISSION.md`.
