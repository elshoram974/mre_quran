# دليل الإشعارات: كل الخطوات (Firebase · iPhone · Huawei)

آخر تحديث: ٢٣ ديسمبر ٢٠٢٦.

أسماء القوايم في المواقع دي بتتغير. لو الاسم مش موجود، جرّب اللي بين القوسين. التفاصيل التقنية للمبرمج في
[PUSH.md](PUSH.md).

**المحتوى:** [١. بياناتك](#١-بياناتك) · [٢. الوضع](#٢-الوضع-دلوقتي) · [٣. جوجل](#٣-firebase-أندرويد-بخدمات-google) ·
[٤. آيفون](#٤-آيفون) · [٥. هواوي](#٥-هواوي) · [٦. الخريطة](#٦-مفتاح-الخريطة) · [٧. قبل النشر](#٧-قبل-ما-النسخة-تنزل) ·
[٨. الإرسال](#٨-الإرسال) · [٩. مشاكل](#٩-لو-الإشعار-ما-وصلش) · [١٠. بعدين](#١٠-لسه-بعدين)

---

## ١. بياناتك

| الاسم | القيمة |
|---|---|
| Package name (أندرويد وهواوي) | `net.mrecode.mre_quran` |
| Bundle ID (آيفون) | `net.mrecode.mreQuran` |
| Bundle ID بتاع الـ widget | `net.mrecode.mreQuran.PrayerWidget` |
| Apple Team ID | `G6NL6TYTN7` |
| App Group | `group.net.mrecode.mreQuran` |
| مشروع Firebase | `mre-golden-quran-2026` |

### بصمات التوقيع (SHA certificate fingerprints)

**مفتاح الرفع (upload / release)** — `keystore/mushafi-keystore.jks`، الاسم المستعار `mushafi`:

```
SHA-1:   34:2B:7E:0B:E7:25:E4:77:3E:25:20:47:32:C8:6F:48:FA:C9:D0:67
SHA-256: B6:C9:93:7A:3D:B8:2A:05:EF:F8:B5:AC:04:0E:21:6D:1A:D1:A5:DD:30:B1:28:95:61:DB:12:CA:EF:D8:1E:CF
```

**Google Play (App signing key)** — النسخة اللي الناس بتنزلها:

```
SHA-1:   E4:92:38:12:E6:1E:CD:88:B4:3C:67:2F:2C:30:5C:9E:01:49:C6:15
SHA-256: (ناقصة)
```

تجيب الناقصة من Play Console ← التطبيق ← **Test and release** (أو Release) ← **App integrity** (أو Protected with
Play) ← **App signing** (أو Play app signing ← Settings) ← **App signing key certificate**.

**debug** — `flutter run` من اللابتوب ده بس:

```
SHA-1:   D0:62:ED:33:4D:0D:C1:A9:2A:63:D9:91:27:94:72:E6:04:FB:7A:E7
SHA-256: 56:4F:5B:8D:90:28:08:36:E9:4C:AC:5A:3C:6C:A4:44:69:A1:C7:C5:69:7B:B6:82:49:D6:7D:62:02:D0:E0:7C
```

> **احتفظ بنسخة برة اللابتوب** من فولدر `keystore/` وملف `android/key.properties`. مش موجودين على GitHub.

---

## ٢. الوضع دلوقتي

| الموبايل | الخدمة | الحالة |
|---|---|---|
| أندرويد بخدمات Google | Firebase | جاهز. التسجيل متجرب، **ما وصلش إشعار تجريبي لسه** |
| آيفون | Firebase ثم Apple | **مش شغال** لحد قسم ٤ |
| هواوي من غير Google | Huawei Push Kit | **مش شغال** لحد قسم ٥ |

النسخة اللي على المتاجر دلوقتي مفيهاش إشعارات.

---

## ٣. Firebase (أندرويد بخدمات Google)

مفيش إعداد ناقص. تجربة:

- [ ] افتح [Firebase Console](https://console.firebase.google.com/project/mre-golden-quran-2026).
- [ ] من القايمة الجانبية: **Messaging** (تحت Run، أو Engage، أو DevOps & Engagement، أو Cloud Messaging).
- [ ] **New campaign** (أو Create your first campaign، أو Send your first message) ← **Notifications** (أو Firebase
      Notification messages).
- [ ] **Notification title** و **Notification text** ← **Next**.
- [ ] **Target** ← تبويب **Topic** ← `debug`.
- [ ] **Scheduling: Now** ← **Review** ← **Publish**.
- [ ] جرّب مرة والتطبيق مفتوح ومرة وهو مقفول.

(البصمات مش مطلوبة للإشعارات. لو حبيت تضيفها: ترس **Project settings** ← **General** ← **Your apps** ← تطبيق
أندرويد ← **Add fingerprint**.)

---

## ٤. آيفون

### أ. تفعيل الإشعارات للتطبيق

- [ ] [developer.apple.com/account](https://developer.apple.com/account) ← **Certificates, Identifiers & Profiles**
      (أو Certificates, IDs & Profiles).
- [ ] **Identifiers** ← `net.mrecode.mreQuran`.
- [ ] علّم على **Push Notifications** ← **Save**. اتأكد إن **App Groups** و **Time Sensitive Notifications**
      متعلمين. (من غير Push Notifications توقيع نسخة iOS **هيفشل**.)

### ب. تجديد ملف التوزيع

- [ ] **Profiles** ← الـ profile بتاع App Store للتطبيق ← **Delete** (أو Remove). Codemagic بيعمل واحد جديد في البناء
      الجاي.

### ج. مفتاح APNs

- [ ] **Keys** ← علامة **+** ← اسم للمفتاح (مثلاً `Mushafi APNs`).
- [ ] علّم على **Apple Push Notifications service (APNs)** ← **Configure**.
- [ ] **Environment:** `Sandbox & Production`. **Key Restriction:** `Team Scoped (All Topics)`.
- [ ] **Continue** ← **Register** ← **Download**. ملف `.p8` **بينزل مرة واحدة بس**.
- [ ] اكتب **Key ID** اللي ظاهر. احفظ الملف في `keystore/` وخد منه نسخة برة.

(لو عندك مفتاح APNs قديم على نفس الحساب ومعاك ملفه، استخدمه بدل ما تعمل واحد جديد: Apple بتسمح بعدد قليل.)

### د. رفعه على Firebase

- [ ] Firebase Console ← ترس **Project settings** (أو Settings ← General) ← تبويب **Cloud Messaging**.
- [ ] **Apple app configuration** (أو iOS app configuration) ← `net.mrecode.mreQuran`.
- [ ] **APNs Authentication Key** ← **Upload** ← ملف `.p8` + **Key ID** + **Team ID** `G6NL6TYTN7`. لو فيه خانتين
      (development و production) ارفعه في الاتنين.
- [ ] بعد نزول نسخة على TestFlight جرّب بنفس خطوات قسم ٣.

---

## ٥. هواوي

### أ. تفعيل الخدمة

- [ ] [AppGallery Connect](https://developer.huawei.com/consumer/en/service/josp/agc/index.html) ← **My projects** (أو
      Development and services، أو My apps) ← مشروع التطبيق.
- [ ] **Project settings** ← **Manage APIs** ← شغّل **Push Kit**. (أو من: **Grow** / Operate ← **Push Kit** ←
      **Enable now**.)

### ب. البصمة

- [ ] **Project settings** ← **General information** ← **App information** ← **SHA-256 certificate fingerprint** ←
      **Add** (علامة +).
- [ ] أنهي بصمة؟
  - لو **App Signing** مفعّل (Distribute ← Services ← App Signing): خد **SHA-256** من **App signing certificate**.
  - لو مش مفعّل: بصمة **مفتاح الرفع** من قسم ١.
  - تقدر تضيف كذا بصمة، فضيف بصمة debug كمان للتجربة.

### ج. الـ App ID

- [ ] من نفس الصفحة انسخ **App ID** (أرقام).
- [ ] حطه في [android/gradle.properties](../android/gradle.properties):
      `huaweiAppId=123456789`. هو رقم عام وعادي يترفع على GitHub. من غيره إشعارات هواوي مقفولة.
- [ ] **ما تضيفش** ملف `agconnect-services.json` (فيه أسرار، والتطبيق مش محتاجه).

### د. تجربة (على موبايل هواوي حقيقي)

- [ ] AppGallery Connect ← **Push Kit** ← **Add notification** (أو New notification).
- [ ] العنوان والنص ← **Push scope** (أو Target) ← **Subscribers to topic** (أو Topic) ← `debug`.
      (نسخة release مشتركة في `all` مش `debug`.)
- [ ] جرّب والتطبيق مفتوح ومقفول.

### هـ. تصنيف الرسايل (Message classification)

هواوي ممكن تعتبر الرسايل اللي من غير تصنيف معتمد **تسويقية**: بحد يومي وتنبيه صامت. لو حصل، دوّر في Push Kit على
**Self-classification** (أو Message classification) وقدّم طلب.

---

## ٦. مفتاح الخريطة

[Google Cloud Console](https://console.cloud.google.com/google/maps-apis/credentials) ← مشروع التطبيق ← **APIs &
Services** (أو Google Maps Platform) ← **Credentials** (أو Keys & Credentials).

- [ ] مفتاح أندرويد ← **Application restrictions: Android apps** ← **Add** ← Package `net.mrecode.mre_quran` + الـ
      **SHA-1**. سطر لكل بصمة (upload، Google Play، debug، وبصمة AppGallery لو App Signing مفعّل).
- [ ] مفتاح آيفون ← **iOS apps** ← `net.mrecode.mreQuran`.
- [ ] **Quotas** ← Places API (New) ← `GetPlaceRequest per day` = **32** (كانت 320، وده ممكن يكلفك فلوس).

المفاتيح نفسها في `assets/config/google_maps.local.json`. تفاصيل أكتر:
[GOOGLE_MAPS_SETUP.md](GOOGLE_MAPS_SETUP.md).

---

## ٧. قبل ما النسخة تنزل

- [ ] ارفع رقم البناء في `pubspec.yaml` واكتب ملاحظات الإصدار، وبعدين push لـ `main` ([RELEASE.md](RELEASE.md)).
- [ ] **Play Console** ← App content (أو Policy) ← **Data safety**: الـ push token تحت **Device or other IDs**.
- [ ] **App Store Connect** ← التطبيق ← **App Privacy**: Device ID، مش مربوط بالمستخدم، ومش للتتبّع.
- [ ] **AppGallery** ← بيانات الخصوصية: Push Kit، وإن هواوي بتحتفظ بإحصائيات الـ SDK ٥ سنين.
- [ ] لما النسخة تبقى متاحة للناس: Firebase ← **Remote Config** ← `privacy_policy_version` = **3** ← **Publish
      changes**. السياسة منشورة بالفعل.

---

## ٨. الإرسال

| Topic | مين |
|---|---|
| `all` | كل الناس |
| `lang_ar` | اللي التطبيق عندهم عربي |
| `lang_en` | اللي التطبيق عندهم إنجليزي |
| `debug` | أجهزة التجربة بس |

الرسالة لكل الناس تتبعت **مرتين**: من Firebase (أندرويد وآيفون) ومن AppGallery Connect (هواوي). كل موبايل مشترك في
خدمة واحدة، فهتوصله مرة.

---

## ٩. لو الإشعار ما وصلش

- الإشعارات مقفولة للتطبيق في إعدادات الموبايل.
- **إشعارات أخبار التطبيق** مقفولة (الإعدادات ← الخصوصية).
- الموبايل ما فتحش التطبيق من بعد التحديث.
- الـ topic غلط: نسخة التجربة في `debug` بس، ونسخة المتجر في `all` و `lang_*` بس.
- التطبيق متعمله **Force stop**: مش هيوصله حاجة لحد ما يتفتح.
- الـ topic لسه ما ظهرش في Firebase: بيتأخر ساعات بعد أول اشتراك.

---

## ١٠. لسه بعدين

1. **اللي ما سمحش بالإشعارات مش هيوصله حاجة.** التطبيق بيطلب الإذن بس لما المستخدم يفعّل تنبيه أو تذكير. لو عايز
   نطلبه للأخبار كمان، ده قرار ليك.
2. **تطبيق الإرسال (الداشبورد):** يبعت للخدمتين بضغطة، ومحتاج سيرفر صغير فيه Firebase service account و Huawei client
   secret. المفاتيح دي **ما تتحطش في أي تطبيق**.
3. **فتح صفحة معينة** من الإشعار: هييجي مع تطبيق الإرسال (رسالة data حسب [PUSH.md](PUSH.md)).
4. **هواوي والتطبيق مقفول:** رسايل الـ data مش مضمونة، فغالباً هنبعت لهواوي notification message.
5. **مواضيع المناطق:** محتاجة نحدد المنطقة إزاي، وسطر في سياسة الخصوصية.
