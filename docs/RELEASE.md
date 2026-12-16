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

المتغير (Variables) `PLAY_TRACK` اختياري. قيمته الافتراضية `alpha`، وهو مسار الاختبار المغلق الأول. إن كان مسارك
المغلق مخصصًا باسم آخر فاكتب اسمه هنا.

### 3. iOS (Codemagic)

أضف المستودع في Codemagic، واربط App Store Connect باسم `CI CD`، وأنشئ مجموعتي المتغيرات
`shorebird_credentials` (`SHOREBIRD_TOKEN`) و`mushafi_keys` (`GOOGLE_MAPS_API_KEY`). فعّل App Groups
(`group.net.mrecode.mreQuran`) وTime Sensitive Notifications على معرّف التطبيق، وApp Groups على
`net.mrecode.mreQuran.PrayerWidget`.

## إصدار جديد

1. ارفع رقم البناء في `version` في `pubspec.yaml` (مثل `1.0.1+3`). المتجر يرفض رقمًا سبق رفعه.
2. حدّث `android/fastlane/metadata/android/{ar,en-US}/changelogs/default.txt` (حتى 500 حرف).
3. إن أضافت النسخة ميزة جديدة، أضف اسمها إلى `enabled_features` في Firebase Remote Config وانشره، وإلا وصلت
   متوقفة (`docs/REMOTE_CONFIG_KEYS.md`).
4. ادمج في فرع `production` وارفعه. يعمل «Release & Deploy»: فحص، ثم Shorebird release، ثم الاختبار المغلق.

أو شغّله يدويًا من Actions واختر الوجهة. `publish_mode: draft` يرفع دون إرسال للمختبرين.

## إصلاح سريع (patch)

Actions ← «Shorebird Patch» من الفرع الذي فيه الإصلاح. يصل لكود Dart فقط. أي تغيير في كود أندرويد أو iOS أو
الملفات المرفقة (ومنها `assets/quran/tafsir/books.json`) أو الصلاحيات يحتاج إصدارًا جديدًا.

## الانتقال إلى الإنتاج لاحقًا

اضبط المتغير `PLAY_TRACK` على `production`. راجع قبله `docs/STORE_SUBMISSION.md`.
