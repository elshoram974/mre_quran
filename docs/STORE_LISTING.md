# نصوص متاجر «مصحفي»

لصاحب المشروع: انسخ ما داخل المربعات كما هو في لوحة كل متجر (النصوص موجهة لزوار المتجر). الملاحظات والأعداد لك.
الأعداد محسوبة بسكربت (طول النص بالمحارف، وكلمات Apple المفتاحية بالبايت). أُعدّ 2026-12-10 من الكود للإصدار 1.0.0.

## قبل اللصق

1. **لا ترفع قبل حل موانع `docs/STORE_SUBMISSION.md`** (B1 إلى B8)، وأهمها هنا تراخيص أصوات الأذان وتلاوات الاستماع.
   إن حُذفت ميزة أو صوت، أو أُوقفت ميزة من Remote Config (`enabled_features`)، فاحذف سطرها من الوصف.
2. **الاسم:** «مصحفي» / Mushafi قد يكون محجوزًا أو يشبه تطبيقات أخرى. Apple تشترط اسمًا فريدًا، وHuawei (البندان 1.3 و8.2)
   ترفض الاسم المطابق أو العام أو المشابه. لم أتحقق من التوفر. تأكد منه في كل لوحة. اسم الأيقونة على الهاتف لا يتغير بهذا الملف.
3. **جرّب على الأجهزة** قبل النشر: الروايات الخمس، والتشغيل والشاشة مغلقة، والمنبهات، والأدوات، وخريطة المساجد على هاتف بلا خدمات Google.
4. لا يذكر الملف أسماء قرّاء ولا أعدادهم، ولا أي اعتماد رسمي. لا تضف ذلك دون إذن مكتوب.

## الحدود والقواعد المُتحقق منها

| المتجر | الحقل | الحد | المصدر |
|---|---|---|---|
| Play | الاسم / القصير / الكامل | 30 / 80 / 4000 | [Create and set up your app](https://support.google.com/googleplay/android-developer/answer/9859152) |
| Play | ملاحظات الإصدار | 500 لكل لغة | [Prepare and roll out a release](https://support.google.com/googleplay/android-developer/answer/9859348) |
| Play | الوسوم | 5 كحد أقصى | [Categories and tags](https://support.google.com/googleplay/android-developer/answer/9859673) |
| Apple | Name / Subtitle | 30 (الاسم حرفان على الأقل) | [App information](https://developer.apple.com/help/app-store-connect/reference/app-information/app-information) |
| Apple | Promo / Description / Keywords / What's New | 170 / 4000 / **100 بايت** / 4000 | [Platform version information](https://developer.apple.com/help/app-store-connect/reference/app-information/platform-version-information) (صفحة [Product page](https://developer.apple.com/app-store/product-page/) تقول 100 حرف؛ التزمت بالأشد) |
| Huawei | Brief / Introduction / New features | 80 (يُستحسن 25) / 8000 / 500 | [Releasing an App (APK)](https://developer.huawei.com/consumer/en/doc/app/agc-help-releaseapkrpk-0000001106463276) |
| Huawei | App name | **غير مُتحقق** (لم أجد رقمًا رسميًا) | الصفحة نفسها تحيل إلى قواعد التسمية |

قواعد المحتوى:
- **Play** ([Metadata policy](https://support.google.com/googleplay/android-developer/answer/9898842)): لا إيموجي ولا رموز مكررة ولا حروف كبيرة كلها، ولا ادعاءات ترتيب أو سعر أو عروض في الاسم والأيقونة، ولا كلمات مكررة أو لا صلة لها، ولا شهادات مستخدمين مجهولة، والوصف يطابق التطبيق.
- **Apple** ([Guidelines 2.3.7 و2.3.10](https://developer.apple.com/app-store/review/guidelines/)): لا أسعار ولا أسماء تطبيقات أخرى ولا ادعاءات غير قابلة للتحقق، **ولا أسماء منصات أو متاجر أخرى**. الكلمات المفتاحية بفواصل دون مسافات، ولا تكرر كلمات الاسم.
- **Huawei** ([Review Guidelines](https://developer.huawei.com/consumer/en/doc/30202) 1.3 و1.6 و1.8): لا رموز خاصة مثل `*` و`&` في الاسم، ولا محتوى عن علامات أجهزة أو منصات أخرى، والوصف يطابق الوظائف. لذلك لا `&` ولا نقطتان في اسم Huawei.

## Google Play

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

## Apple App Store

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

## Huawei AppGallery

### العربية

**App name** — 5 حرف (لا حد رسمي مُتحقق) · يطابق اسم التطبيق في الحزمة؛ راجع تنبيه الاسم أعلاه

```text
مصحفي
```

**Brief introduction** — 24 / 80 حرف · المستحسن للعرض 25 فأقل

```text
قرآن ومواقيت صلاة وأذكار
```

**Introduction** — 2037 / 8000 حرف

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

**New features** — 231 / 500 حرف

```text
الإصدار الأول من مصحفي:
- المصحف المطبوع بخمس روايات، مع البحث والتفسير والعلامات.
- الاستماع للتلاوة وقوائم التشغيل والتنزيل.
- مواقيت الصلاة وتنبيهاتها، والقبلة، وأقرب مسجد.
- الأذكار والأدعية والتذكيرات.
- أدوات للشاشة الرئيسية.
```

### English

**App name** — 7 حرف (لا حد رسمي مُتحقق)

```text
Mushafi
```

**Brief introduction** — 25 / 80 حرف · 25 or fewer shows best

```text
Quran, prayers and adhkar
```

**Introduction** — 2626 / 8000 حرف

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

**New features** — 249 / 500 حرف

```text
The first release of Mushafi:
- The printed Mushaf in five readings, with search, tafsir and bookmarks.
- Recitation, playlists and downloads.
- Prayer times and alerts, Qibla and nearest mosques.
- Adhkar, duas and reminders.
- Home screen widgets.
```

## التصنيف والوسوم (اقتراحات)

| المتجر | التصنيف | الوسوم / ملاحظة |
|---|---|---|
| Google Play | Books and Reference | حتى 5 وسوم من قائمة Console فقط. ابحث عن ما يقابل: Quran / Religious texts، Islam / Religion، Prayer، Reference. أسماء الوسوم **غير مُتحققة** |
| Apple | Primary: ‏Reference، ‏Secondary: ‏Books | لا وسوم؛ الكلمات المفتاحية أعلاه |
| Huawei | المستوى 2 و3 الأقرب لـ Books and reference | أسماء التصنيفات في اللوحة **غير مُتحققة** |

## التقييم العمري (المتوقع، والاستبيان هو الذي يقرر)

| المتجر | المتوقع | المصدر |
|---|---|---|
| Google Play (IARC) | Everyone / 3+ (**غير مُتحقق**)؛ الجمهور المستهدف 13+ توصية `STORE_SUBMISSION.md` | استبيان Console |
| Apple | 4+ | [Age ratings](https://developer.apple.com/help/app-store-connect/reference/age-ratings-values-and-definitions) |
| Huawei | 3+ (**غير مُتحقق**) | استبيان AppGallery Connect |

إجابات الاستبيان: لا عنف ولا قمار ولا إعلانات ولا مشتريات ولا محادثة ولا متصفح مفتوح.
**انتبه:** صفحة المساجد **تعرض** ملاحظات OpenStreetMap العامة التي كتبها أشخاص آخرون («بلاغات لم تُضَف بعد»)، ويستطيع المستخدم إرسال ملاحظة.
فأجب بنعم عن «محتوى ينشئه المستخدمون» (يبقى 4+ حسب جدول Apple)، وقد تطلب Apple (1.2) وسيلة إبلاغ وإخفاء. ما كُتب في
`STORE_SUBMISSION.md` من أن التطبيق لا يعرض محتوى المستخدمين غير دقيق.

## الروابط

| الحقل | القيمة |
|---|---|
| Privacy policy (الثلاثة) | https://elshoram974.github.io/mre_quran_global/privacy/ (يعمل، HTTP 200) |
| Support URL | https://elshoram974.github.io/mre_quran_global/privacy/ فيه قسم التواصل. الأفضل صفحة دعم مستقلة بالعربية والإنجليزية: Apple تشترط أن يقود الرابط إلى وسيلة تواصل فعلية |
| Marketing URL (Apple، اختياري) | اتركه فارغًا |
| بريد الدعم | البريد المذكور في سياسة الخصوصية |

## جدول الأعداد

| المتجر | اللغة | الحقل | العدد |
|---|---|---|---|
| Play | ar | اسم التطبيق | 30 / 30 حرف |
| Play | ar | الوصف القصير | 72 / 80 حرف |
| Play | ar | الوصف الكامل | 2037 / 4000 حرف |
| Play | ar | ملاحظات الإصدار | 231 / 500 حرف |
| Play | en | App name | 29 / 30 حرف |
| Play | en | Short description | 78 / 80 حرف |
| Play | en | Full description | 2626 / 4000 حرف |
| Play | en | Release notes | 249 / 500 حرف |
| Apple | ar | Name | 22 / 30 حرف |
| Apple | ar | Subtitle | 29 / 30 حرف |
| Apple | ar | Promotional text | 102 / 170 حرف |
| Apple | ar | Keywords | 77 / 100 بايت (42 حرفًا) |
| Apple | ar | Description | 2097 / 4000 حرف |
| Apple | ar | What's New | 231 / 4000 حرف |
| Apple | en | Name | 23 / 30 حرف |
| Apple | en | Subtitle | 29 / 30 حرف |
| Apple | en | Promotional text | 126 / 170 حرف |
| Apple | en | Keywords | 92 / 100 بايت (92 حرفًا) |
| Apple | en | Description | 2719 / 4000 حرف |
| Apple | en | What's New | 249 / 4000 حرف |
| Huawei | ar | App name | 5 حرف (لا حد رسمي مُتحقق) |
| Huawei | ar | Brief introduction | 24 / 80 حرف |
| Huawei | ar | Introduction | 2037 / 8000 حرف |
| Huawei | ar | New features | 231 / 500 حرف |
| Huawei | en | App name | 7 حرف (لا حد رسمي مُتحقق) |
| Huawei | en | Brief introduction | 25 / 80 حرف |
| Huawei | en | Introduction | 2626 / 8000 حرف |
| Huawei | en | New features | 249 / 500 حرف |
