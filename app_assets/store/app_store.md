# Apple App Store: كل ما تحتاجه لرفع «مصحفي»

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

### العربية (ar-SA)

**Name** — 22 / 30 حرف

```text
مصحفي: القرآن والأذكار
```

**Subtitle** — 29 / 30 حرف

```text
مواقيت الصلاة والأذان والقبلة
```

**Promotional text** — 102 / 170 حرف

```text
اقرأ في المصحف واستمع للتلاوة، وتابع مواقيت الصلاة وأذكارك من الشاشة الرئيسية. بلا إعلانات ولا حسابات.
```

**Keywords** — 77 / 100 بايت (42 حرفًا) · العربية بايتان للحرف

```text
مصحف,تلاوة,تفسير,أدعية,مسجد,دعاء,ورش,تسبيح
```

**Description** — 2097 / 4000 حرف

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
- تنبيه لكل صلاة مع صوت أذان تختاره. على iPhone يرن مع الإشعار أول 30 ثانية من الأذان.
- تذكير قبل الصلاة، وتنبيه للإقامة، ومنبهات قبل أي صلاة أو بعدها (ترن كمنبه الساعة بدءًا من iOS 26، وقبله تصل تنبيهًا).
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

**What's New** — 231 / 4000 حرف · لا يظهر هذا الحقل للإصدار الأول

```text
الإصدار الأول من مصحفي:
- المصحف المطبوع بخمس روايات، مع البحث والتفسير والعلامات.
- الاستماع للتلاوة وقوائم التشغيل والتنزيل.
- مواقيت الصلاة وتنبيهاتها، والقبلة، وأقرب مسجد.
- الأذكار والأدعية والتذكيرات.
- أدوات للشاشة الرئيسية.
```

### English (en-US)

**Name** — 23 / 30 حرف

```text
Mushafi: Quran & Adhkar
```

**Subtitle** — 29 / 30 حرف

```text
Prayer times, adhan and Qibla
```

**Promotional text** — 126 / 170 حرف

```text
Read the Mushaf, listen to recitation, and keep prayer times and adhkar close with Home Screen widgets. No ads and no account.
```

**Keywords** — 92 / 100 بايت (92 حرفًا)

```text
mushaf,koran,recitation,tafsir,salah,azan,dua,mosque,warsh,tasbih,muslim,islam,athan,offline
```

**Description** — 2719 / 4000 حرف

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
- An alert for each prayer with an adhan voice you choose. On iPhone the notification plays the first 30 seconds of the adhan.
- A reminder before prayer, an iqama alert, and alarms before or after any prayer (they ring like a clock alarm from iOS 26, and arrive as alerts on earlier versions).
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

**What's New** — 249 / 4000 حرف · لا يظهر هذا الحقل للإصدار الأول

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
