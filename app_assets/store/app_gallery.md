# Huawei AppGallery: كل ما تحتاجه لرفع «مصحفي»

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
| Package name | `net.mrecode.mre_quran` |
| التصنيف | Books and reference |
| التقييم | المتوقع 3+ |
| الملف | APK أو AAB موقّع بمفتاح الرفع |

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

## 3. الأذونات والتبريرات

السطر العربي لك، والمربع الإنجليزي يُلصق كما هو.

### `ACCESS_COARSE_LOCATION` و`ACCESS_FINE_LOCATION`

مواقيت الصلاة ونهايتها والإمساك والإفطار؛ الدقيقة مهمة. تُطلب بضغط المستخدم فقط، ولا موقع في الخلفية.

```text
Core feature: Islamic prayer times, the end of each prayer time, and the start and end of the fast for the user's place. These change with location and a minute matters, so precise location is requested, only when the user presses an action that needs it. Approximate location, a point on the map or a city work too. Times are computed on the device. There is no background location. For nearest mosques and place naming, a location rounded to about 100 m is sent to OpenStreetMap services.
```

### `SCHEDULE_EXACT_ALARM` (المنبه الدقيق)

الأذان ومنبه الصلاة لازم يرنّوا في الدقيقة نفسها. يمنحه المستخدم من إعدادات النظام، وبدونه إشعار عادي.

```text
Users turn on adhan alerts and alarms for specific prayer times. The alert must fire at that exact minute. The permission is optional: it is requested only when the user taps "Allow exact timing"; without it the app sends ordinary notifications that may arrive a few minutes late. USE_EXACT_ALARM is not used.
```

### `USE_FULL_SCREEN_INTENT` (شاشة المنبه)

شاشة المنبه فوق القفل أثناء رنينه، للمنبهات التي ضبطها المستخدم فقط. **المنبه ليس الوظيفة الأساسية للتطبيق**، فلا تطلب المنح التلقائي؛ المستخدم يمنحه من الإعدادات.

```text
Used only for the alarm screen shown over the lock screen while a prayer alarm that the user created is ringing, with Stop and Snooze. Without the permission the alarm still rings with a heads-up notification.
```

### `FOREGROUND_SERVICE_MEDIA_PLAYBACK`

تلاوة يشغلها المستخدم، والأذان، ومنبه الصلاة. **يلزم فيديو.**

```text
The app plays audio the user asked for: Quran recitation started with Play, the adhan at the prayer times the user turned on, and prayer alarms the user set. Playback continues with the screen off, a media notification with pause and stop is shown, and the service stops when playback ends. If interrupted, the recitation stops mid-verse or the adhan is not heard.
```

### `FOREGROUND_SERVICE_DATA_SYNC`

تنزيل صفحات المصحف بضغطة المستخدم. **يلزم فيديو.**

```text
When the user taps Download for the offline Mushaf pages, the app downloads a large pack with a progress notification so it finishes after the user leaves the app. It runs only after that tap and can be cancelled.
```

### `POST_NOTIFICATIONS`

عند تفعيل تذكير أو بدء تنزيل، وليس عند الفتح.

```text
Prayer alerts, adhkar reminders the user turns on, and download progress. Never asked at launch.
```

### `RECEIVE_BOOT_COMPLETED`

إعادة جدولة التنبيهات بعد إعادة التشغيل.

```text
Re-schedules the user's prayer alerts and reminders after a restart.
```

### `INTERNET`، `ACCESS_NETWORK_STATE`، `WAKE_LOCK`، `VIBRATE`

أذونات عادية لا تحتاج إقرارًا.

```text
Downloads, playback with the screen off, vibration for the dhikr counter.
```

## 4. خانة Remarks / ملاحظات المراجعة (AppGallery Connect، حد 300 حرف)

```text
No sign-in needed. Location is optional, asked only after the user taps an action that needs it; a city or map point works instead. No ads, no analytics. Huawei without Google services: privacy consent on first launch, OpenStreetMap map. Test: Mushaf tab > ayah > Play; Tools > Prayer alarms > add.
```

## 5. نموذج الخصوصية

- الرابط: https://elshoram974.github.io/mre_quran_global/privacy/ وهي أيضًا داخل التطبيق (الإعدادات > الخصوصية).
- الموافقة: شاشة أول تشغيل على أجهزة AppGallery وأندرويد بلا خدمات Google.
- SDK طرف ثالث: Firebase Crashlytics وRemote Config وInstallations (Google)؛ Google Maps SDK (يعمل فقط مع خدمات Google).
- حقول النموذج الحالية لم أتحقق منها؛ املأها من جدول البيانات أعلاه.

## فيديوهات الإقرارات (30 ثانية لكل واحد)

1. **التلاوة:** افتح سورة، اضغط تشغيل، أطفئ الشاشة، أظهر الإشعار ثم أوقفه.
2. **منبه الصلاة:** أنشئ منبهًا بعد دقيقة، اقفل الهاتف، يرن، أوقفه.
3. **التنزيل:** اضغط تنزيل المصحف، اخرج من التطبيق، أظهر إشعار التقدم.

## نصوص المتجر

في ملفات Google Play في `android/fastlane/metadata/android/{ar,en-US}/` (الوصف الكامل، والمقدمة هي الوصف القصير، و«ما الجديد»). اسم التطبيق هو المكتوب تحت الأيقونة: «مصحفي» و«Mushafi». ترفعها مع كل إصدار «Release & Deploy»، أو وحدها Actions ← «Store listing» (`docs/RELEASE.md`)، فعدّلها هناك لا في اللوحة.

## مخاطر يجب أن تعرفها قبل الرفع

- **أصوات الأذان والإقامة** بلا إذن مكتوب، و**تلاوات everyayah.com** بلا ترخيص منشور. أي شكوى من صاحب حق قد تحذف التطبيق. لا تكتب للمراجع أن لديك إذنًا إلا إذا كان لديك.
- **خطوط مجمع الملك فهد** تشترط موافقة كتابية لم تُطلب بعد.
- التفاصيل: `docs/STORE_SUBMISSION.md`.

## لقطات الشاشة

المقاسات والترتيب في [screenshots.md](screenshots.md). الأيقونة والصور تُرفع مثل النصوص، من `pictures_huawei` في «Release & Deploy»
أو من «Store listing».
