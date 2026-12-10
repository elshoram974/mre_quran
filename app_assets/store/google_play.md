# Google Play: كل ما تحتاجه لرفع «مصحفي»

لصاحب المشروع. ما داخل المربعات يُلصق كما هو في لوحة المتجر. أُعدّ 2026-12-10 للإصدار 1.0.0.

## 1. بيانات التطبيق

| الحقل | القيمة |
|---|---|
| اسم التطبيق | مصحفي · Mushafi (التطوير: MRECode) |
| الإصدار | `1.0.0` (build `1`) من `pubspec.yaml` |
| اللغات | العربية (الأساسية)، الإنجليزية |
| السعر | مجاني، بلا إعلانات ولا مشتريات ولا حسابات |
| سياسة الخصوصية | https://elshoram974.github.io/mre_quran_global/privacy/ |
| رابط الدعم | https://elshoram974.github.io/mre_quran_global/privacy/ (قسم التواصل) |
| بريد الدعم | البريد المكتوب في سياسة الخصوصية |
| الدول | كل الدول **ما عدا الصين القارية** (محتوى ديني يحتاج تصريحًا محليًا) |
| Package name | `net.mrecode.mre_quran` |
| التصنيف | Books and Reference |
| الجمهور المستهدف | 13+ |
| التقييم (IARC) | المتوقع Everyone |
| إعلانات | No |
| App access | لا يحتاج دخولًا |
| Advertising ID | No |
| الملف | `build/app/outputs/bundle/release/app-release.aab` عبر `tool/build_android_release.sh` |

## 2. البيانات المجمّعة (Data safety)

| البيان | متى | إلى أين | الغرض | اختياري؟ |
|---|---|---|---|---|
| الموقع (دقيق أو تقريبي) | حين يضغط المستخدم «استخدم موقعي»، ثم قراءة صامتة عند الفتح ما دام الإذن قائمًا | يُحفظ على الهاتف (ونسخ النظام الاحتياطي) | المواقيت، الإمساك والإفطار، القبلة | نعم |
| موقع مقرَّب (نحو 100 م) | تسمية المكان، أقرب مسجد | OpenStreetMap (Nominatim وOverpass) | وظيفة التطبيق | نعم |
| نص البحث في الخريطة ووسطها (نحو 1 كم) | أثناء البحث | Photon (komoot)، واحتياطًا خدمة العناوين في الهاتف | وظيفة التطبيق | نعم |
| بلاغ مسجد (نقطة ونص يكتبه المستخدم) | حين يضغط إرسال | OpenStreetMap Notes، **علني** | تصحيح الخريطة | نعم |
| تقارير الأعطال ومعرّف Crashlytics | عند عطل | Firebase Crashlytics (تُحذف بعد 90 يومًا) | إصلاح الأعطال | نعم، من الإعدادات |
| معرّف تثبيت Firebase، إصدار التطبيق، المنصة، اللغة، الدولة | عند التشغيل | Firebase Remote Config | إعدادات التطبيق والتحديث | لا |
| القارئ والآية المطلوبة | تشغيل أو تنزيل تلاوة | everyayah.com (وبديل مؤقت عند تعطله: cdn.islamic.network وmirrors.quranicaudio.com) | تشغيل التلاوة | نعم |
| عنوان IP | أي اتصال | الخوادم أعلاه وخوادم الملفات (GitHub، quran.ws، archive.org) | الاتصال نفسه | مع الميزة |
| العلامات والأذكار والتذكيرات والإعدادات | الاستخدام | **على الهاتف فقط** | وظيفة التطبيق | - |
| حساسات الحركة | صفحة القبلة | لا تُرسل ولا تُحفظ | البوصلة | - |

لا تتبع، لا إعلانات، لا بيع بيانات، لا حسابات.

**إجابات النموذج:** يجمع بيانات: Yes · مشفرة أثناء النقل: Yes · طلب حذف: No (لا حساب ولا ربط بشخص).
Approximate location وPrecise location وIn-app search history وOther user-generated content وCrash logs وDiagnostics: Collected = Yes، Shared = No، Optional. Device or other IDs: Collected = Yes، Required.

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

## فيديوهات الإقرارات (30 ثانية لكل واحد)

1. **التلاوة:** افتح سورة، اضغط تشغيل، أطفئ الشاشة، أظهر الإشعار ثم أوقفه.
2. **منبه الصلاة:** أنشئ منبهًا بعد دقيقة، اقفل الهاتف، يرن، أوقفه.
3. **التنزيل:** اضغط تنزيل المصحف، اخرج من التطبيق، أظهر إشعار التقدم.

## نصوص المتجر

### العربية (ar)

**اسم التطبيق** — 30 / 30 حرف

```text
مصحفي: القرآن والصلاة والأذكار
```

**الوصف القصير** — 72 / 80 حرف

```text
المصحف والتلاوة ومواقيت الصلاة والقبلة والأذكار في تطبيق واحد بلا حسابات
```

**الوصف الكامل** — 2037 / 4000 حرف

```text
مصحفي تطبيق للقرآن الكريم، عربي أولًا، يجمع المصحف ومواقيت الصلاة والأذكار في مكان واحد، بلا إعلانات ولا حسابات ولا تحليلات.

المصحف
- صفحات المصحف كما في المطبوع، بروايات: حفص وشعبة وورش وقالون والدوري.
- فهرس للسور والأجزاء، وانتقال إلى أي صفحة.
- بحث في القرآن بالسورة أو رقم الآية أو الكلمات، وعلامات لمواضع القراءة (برواية حفص).
- التفسير الميسر، وأسباب النزول من كتاب الواحدي.
- مشاركة الآيات نصًا أو صورة.
- تنزيل صفحات المصحف للقراءة دون اتصال.
- ألوان متعددة للصفحة، ووضع ليلي.

الاستماع
- تلاوة سورة أو آية أو مقطع بأصوات قرّاء متعددين، برواية حفص أو ورش.
- تكرار الآية أو المقطع، وتغيير السرعة، ومؤقت للنوم.
- قوائم تشغيل خاصة بك، وشاشة بأزرار كبيرة للسيارة.
- التشغيل يستمر والشاشة مغلقة، ويمكن تنزيل التلاوات لسماعها دون اتصال.

الصلاة
- مواقيت الصلاة تُحسب على هاتفك من موقعك أو من مكان تختاره، مع اختيار طريقة الحساب وضبط الدقائق.
- تنبيه لكل صلاة بصوت الأذان الذي تختاره، مع أصوات خاصة بالفجر ودعاء بعد الأذان.
- تذكير قبل الصلاة، وتنبيه للإقامة، ومنبهات قبل أي صلاة أو بعدها.
- بوصلة القبلة.
- أقرب المساجد على الخريطة والطريق إليها (تحتاج إلى الإنترنت).
- دليل الصلاة خطوة بخطوة، بأدلته من القرآن والسنة، مع بيان ما اختلفت فيه المذاهب.

الأذكار والأدعية
- أذكار الصباح والمساء والنوم وما بعد الصلاة وغيرها، وأدعية من حصن المسلم ومصادر أخرى.
- عدّاد لكل ذكر، ومفضلة، وبحث، واقتراح ما يناسب الوقت.

التذكيرات
- تذكيرات للأذكار، وتذكيرات تضيفها بنفسك، وتذكير بصيام السنة.

أدوات الشاشة الرئيسية
- الصلاة القادمة، ومواقيت اليوم، وبطاقة الصلاة، والمسبحة، وذكر مقترح.

خصوصيتك
- لا يلزم تسجيل دخول.
- لا يُطلب أي إذن عند فتح التطبيق؛ يُطلب الإذن حين تستخدم ميزة تحتاجه.
- مواقيت الصلاة تُحسب على الهاتف. وعند البحث عن مسجد أو تسمية مكان يُرسل موقع مقرَّب إلى خدمات OpenStreetMap.
- تقارير الأعطال يمكنك إيقافها من الإعدادات.

المصادر
- نص القرآن: مشروع Tanzil، ونصوص الروايات والتفسير الميسر من بيانات مجمع الملك فهد لطباعة المصحف الشريف.
- صفحات المصحف: من إصدارات المجمع عبر مشروع quran-ws (رخصة CC BY 4.0).
- التطبيق عمل مستقل، غير تابع للمجمع ولا معتمد منه.

يتوفر بالعربية والإنجليزية. إن لاحظت خطأ فراسلنا من الإعدادات.
```

**ملاحظات الإصدار** — 231 / 500 حرف

```text
الإصدار الأول من مصحفي:
- المصحف المطبوع بخمس روايات، مع البحث والتفسير والعلامات.
- الاستماع للتلاوة وقوائم التشغيل والتنزيل.
- مواقيت الصلاة وتنبيهاتها، والقبلة، وأقرب مسجد.
- الأذكار والأدعية والتذكيرات.
- أدوات للشاشة الرئيسية.
```

### English (en-US)

**App name** — 29 / 30 حرف

```text
Mushafi: Quran & Prayer Times
```

**Short description** — 78 / 80 حرف

```text
Quran, recitation, prayer times, Qibla and adhkar in one app, with no account.
```

**Full description** — 2626 / 4000 حرف

```text
Mushafi is a Quran app, designed Arabic first, that brings the Mushaf, prayer times and adhkar together, with no ads, no accounts and no analytics.

The Mushaf
- Pages as in the printed Mushaf, in the Hafs, Shu'bah, Warsh, Qalun and Al-Duri readings.
- Surah and juz index, and go to any page.
- Search the Quran by surah, ayah number or words, and bookmark your place (Hafs reading).
- Al-Tafsir Al-Muyassar and Al-Wahidi's Occasions of Revelation (both in Arabic).
- Share ayahs as text or as a picture.
- Download Mushaf pages to read offline.
- Several page colours, including night mode.

Listening
- Play a surah, an ayah or a passage from a choice of reciters, in Hafs or Warsh.
- Repeat an ayah or a passage, change the speed, and set a sleep timer.
- Build your own playlists, and use the large-button screen in the car.
- Playback continues with the screen off, and recitations can be downloaded for offline listening.

Prayer
- Prayer times calculated on your phone for your location or a place you choose, with a choice of method and minute adjustments.
- An alert for each prayer with the adhan voice you choose, separate Fajr voices and the supplication after the adhan.
- A reminder before prayer, an iqama alert, and alarms before or after any prayer.
- Qibla compass.
- Nearest mosques on a map, with the way there (needs an internet connection).
- A step-by-step prayer guide (in Arabic) with evidence from the Quran and Sunnah, and where the schools of thought differ.

Adhkar and duas (Arabic texts)
- Morning, evening, sleep and after-prayer adhkar and more, plus duas from Hisn al-Muslim and other sources.
- A counter for each dhikr, favourites, search, and a suggestion for the time of day.

Reminders
- Adhkar reminders, your own reminders, and sunnah fasting reminders.

Home screen widgets
- Next prayer, today's times, a prayer card, a tasbih counter and a suggested dhikr.

Your privacy
- No sign-in.
- No permission is asked when the app opens; each is asked when you use a feature that needs it.
- Prayer times are calculated on the phone. To find mosques or name a place, an approximate location is sent to OpenStreetMap services.
- Crash reports can be turned off in Settings.

Sources
- Quran text: the Tanzil project; the texts of the readings and Al-Tafsir Al-Muyassar come from the data of the King Fahd Glorious Quran Printing Complex.
- Mushaf pages: the Complex's publications via the quran-ws project (CC BY 4.0).
- Mushafi is an independent app. It is not affiliated with or endorsed by the Complex.

Available in Arabic and English. If you notice a mistake, contact us from Settings.
```

**Release notes** — 249 / 500 حرف

```text
The first release of Mushafi:
- The printed Mushaf in five readings, with search, tafsir and bookmarks.
- Recitation, playlists and downloads.
- Prayer times and alerts, Qibla and nearest mosques.
- Adhkar, duas and reminders.
- Home screen widgets.
```

## مخاطر يجب أن تعرفها قبل الرفع

- **أصوات الأذان والإقامة** بلا إذن مكتوب، و**تلاوات everyayah.com** بلا ترخيص منشور. أي شكوى من صاحب حق قد تحذف التطبيق. لا تكتب للمراجع أن لديك إذنًا إلا إذا كان لديك.
- **خطوط مجمع الملك فهد** تشترط موافقة كتابية لم تُطلب بعد.
- التفاصيل: `docs/STORE_SUBMISSION.md`.

## لقطات الشاشة

المقاسات والترتيب في [screenshots.md](screenshots.md).
