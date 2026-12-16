# Apple App Store: كل ما تحتاجه لرفع «مصحفي»

لصاحب المشروع. ما داخل المربعات يُلصق كما هو في لوحة المتجر. أُعدّ 2026-12-10 وحُدّث 2026-12-16.

## 1. بيانات التطبيق

| الحقل | القيمة |
|---|---|
| اسم التطبيق | مصحفي · Mushafi (التطوير: MRECode) |
| الإصدار | `version` في `pubspec.yaml` |
| اللغات | العربية (الأساسية)، الإنجليزية |
| السعر | مجاني، بلا إعلانات ولا مشتريات ولا حسابات |
| سياسة الخصوصية | https://elshoram974.github.io/mre_quran_global/privacy/ |
| رابط الدعم | https://elshoram974.github.io/mre_quran_global/privacy/ (قسم التواصل) |
| بريد الدعم | البريد المكتوب في سياسة الخصوصية |
| الدول | كل الدول **ما عدا الصين القارية** (محتوى ديني يحتاج تصريحًا محليًا) |
| Bundle ID | `net.mrecode.mreQuran` |
| SKU | `mushafi-ios` |
| الأجهزة | iPhone وiPad (iOS 15+)، وMac بشرائح Apple |
| Copyright | 2026 MRECode |

## 2. البيانات المجمّعة

| البيان | متى | إلى أين | الغرض | اختياري؟ |
|---|---|---|---|---|
| الموقع (دقيق أو تقريبي) | حين يضغط المستخدم «استخدم موقعي»، ثم قراءة صامتة عند الفتح ما دام الإذن قائمًا | يُحفظ على الهاتف (ونسخ النظام الاحتياطي) | المواقيت، الإمساك والإفطار، القبلة | نعم |
| موقع مقرَّب (نحو 100 م) | تسمية المكان، أقرب مسجد | OpenStreetMap (Nominatim وOverpass) | وظيفة التطبيق | نعم |
| نص البحث في الخريطة ووسطها (نحو 1 كم) | أثناء البحث | Photon (komoot)، واحتياطًا خدمة العناوين في الهاتف | وظيفة التطبيق | نعم |
| بلاغ مسجد (نقطة ونص يكتبه المستخدم) | حين يضغط إرسال | OpenStreetMap Notes، **علني** | تصحيح الخريطة | نعم |
| تقارير الأعطال ومعرّف Crashlytics | عند عطل | Firebase Crashlytics (تُحذف بعد 90 يومًا) | إصلاح الأعطال | نعم، من الإعدادات |
| معرّف تثبيت Firebase، إصدار التطبيق، المنصة، اللغة، الدولة | عند التشغيل | Firebase Remote Config | إعدادات التطبيق والتحديث | لا |
| معرّف تثبيت عشوائي، رقم الإصدار والتحديث، المنصة والمعالج | عند التشغيل | Shorebird (api.shorebird.dev) | تحديثات التطبيق | لا |
| القارئ والآية المطلوبة | تشغيل أو تنزيل تلاوة | everyayah.com (وبديل مؤقت عند تعطله: cdn.islamic.network وmirrors.quranicaudio.com) | تشغيل التلاوة | نعم |
| عنوان IP | أي اتصال | الخوادم أعلاه وخوادم الملفات (GitHub، quran.ws، archive.org) | الاتصال نفسه | مع الميزة |
| العلامات والأذكار والتذكيرات والإعدادات | الاستخدام | **على الهاتف فقط** | وظيفة التطبيق | - |
| حساسات الحركة | صفحة القبلة | لا تُرسل ولا تُحفظ | البوصلة | - |

لا تتبع، لا إعلانات، لا بيع بيانات، لا حسابات.

## 2.1 إجابات App Privacy (كلها Not Linked to You، والغرض App Functionality)

Precise Location · Coarse Location · Search History · Other User Content · Device ID · Crash Data · Other Diagnostic Data

ملفا `PrivacyInfo.xcprivacy` (التطبيق والأداة) مطابقان لهذه القائمة.

## 3. الأذونات والتبريرات

السطر العربي لك، والمربع الإنجليزي يُلصق كما هو.

### Location When In Use

النص موجود في `Info.plist` بالعربية والإنجليزية.

```text
Used for prayer times, when they end and the start and end of the fast, computed on the device; a rounded location is sent to OpenStreetMap services to name the place and find nearby mosques.
```

### AlarmKit

منبهات الصلاة التي ينشئها المستخدم فقط.

```text
The prayer alarms you set ring like the Clock app's, over the lock screen, with Stop and Snooze.
```

### Notifications (Time Sensitive)

تنبيهات الأذان والتذكيرات التي فعّلها المستخدم.

```text
Prayer time alerts are time sensitive: they are useful only at the time of the prayer.
```

### Photo Library (add only)

«حفظ الصورة» عند مشاركة آية.

```text
Saves the ayah image you share to your photo library.
```

### Motion

بوصلة القبلة؛ لا شيء يغادر الجهاز.

```text
The Qibla compass reads motion sensors; readings never leave the device.
```

### Background Modes: audio, fetch

تلاوة تستمر والشاشة مغلقة، وإعادة جدولة التنبيهات.

```text
Audio: recitation the user starts. Fetch: re-planning local prayer notifications.
```

## 4. خانة Notes (App Review Information)

```text
No account or sign-in is needed; every feature is available at first launch.
Mushafi is a Quran app with prayer times, adhan, adhkar and Qibla. No ads, no analytics, no purchases, no push notifications.
Location is optional and asked only after the user presses an action that needs it (prayer times, fasting times, Qibla, nearest mosques). A city or a point on the map can be chosen instead. Times are computed on the device; there is no background location.
Quran text: Tanzil (CC BY 3.0). Mushaf pages: King Fahd Complex artwork via quran-ws (CC BY 4.0).

How to test:
1. Mushaf tab: swipe pages; tap an ayah, then Play.
2. Listen tab: choose a reciter and play; lock the screen, playback continues (UIBackgroundModes: audio).
3. Tools > Prayer times: allow location or choose a city; turn on an alert.
4. Tools > Prayer alarms: create an alarm before or after a prayer (AlarmKit on iOS 26 or later).

Why each capability:
- audio: Quran recitation the user starts, shown in Now Playing.
- fetch: re-plans the local prayer notifications from the saved place.
- AlarmKit: only alarms the user creates around prayer times, with Stop and Snooze.
- Time Sensitive notifications: prayer time alerts the user turned on.
- Photo library add-only: saving an ayah picture the user chooses to share.
- Motion: the Qibla compass; readings stay on the device.
```

## أسئلة App Store Connect

| السؤال | الإجابة |
|---|---|
| Tracking | No |
| Data linked to you | لا شيء؛ كل المجمّع **Not linked** |
| Export compliance (التشفير) | مضبوط في `Info.plist` (`ITSAppUsesNonExemptEncryption` = NO). نسخة قديمة بلا المفتاح: اختر None of the algorithms mentioned above |
| Content rights | «يحتوي محتوى طرف ثالث ولدي الحق» — لا تجب بنعم قبل حل إذن الأصوات (المخاطر أسفل) |
| Sign-in required | No |
| Age rating | 4+؛ «محتوى المستخدمين»: ملاحظات المساجد من OpenStreetMap |
| Category | Primary: Reference · Secondary: Books |
| Mac (Apple Silicon) | جرّبه أولًا؛ المنبهات AlarmKit متوقفة عليه |

## نصوص المتجر

في `ios/fastlane/metadata/{ar-SA,en-US}/`. ترفعها Actions ← «Store listing» (`docs/RELEASE.md`)، فعدّلها هناك لا في اللوحة.

## مخاطر يجب أن تعرفها قبل الرفع

- **أصوات الأذان والإقامة** بلا إذن مكتوب، و**تلاوات everyayah.com** بلا ترخيص منشور. أي شكوى من صاحب حق قد تحذف التطبيق. لا تكتب للمراجع أن لديك إذنًا إلا إذا كان لديك.
- **خطوط مجمع الملك فهد** تشترط موافقة كتابية لم تُطلب بعد.
- التفاصيل: `docs/STORE_SUBMISSION.md`.

## لقطات الشاشة

المقاسات والترتيب في [screenshots.md](screenshots.md).
