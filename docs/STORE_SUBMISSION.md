# رفع «مصحفي» إلى المتاجر: المخاطر والإقرارات وقوائم التنفيذ

لصاحب المشروع. نصوص كل متجر وإقراراته الجاهزة للصق في `app_assets/store/`. فحص بتاريخ 2026-12-10 للكود وملف `AndroidManifest.xml` المدمج لنسخة الإصدار
(`build/app/intermediates/merged_manifest/release/`، بُني 2026-12-10 03:45)، وملفات iOS، و`pubspec.yaml`،
وسياسة الخصوصية. **تنبيه:** شاشة الخصوصية والموافقة كانت قيد التنفيذ وقت الفحص (و`pubspec.yaml` يتغير)، فأعد
فحص البنود 4 و5 بعد انتهائها.

ما كُتب «غير مُتحقق» لم أجده في صفحة رسمية أو لم أستطع فتحها.

## 1. المخاطر مرتبة

### أ) موانع (Blockers): لا ترفع قبل حلها

| # | المشكلة | السبب والملف | الحل |
|---|---|---|---|
| B1 | نسخة أندرويد للإصدار موقعة بمفاتيح **debug**. المتجر يرفض الملف | `android/app/build.gradle.kts`: `signingConfig = signingConfigs.getByName("debug")` | أنشئ upload keystore، وضعه في `key.properties` خارج git، واربطه بـ `release`. فعّل Play App Signing، ووقّع نسخة AppGallery. احتفظ بنسخة احتياطية من المفتاح |
| B2 | لا يوجد `PrivacyInfo.xcprivacy` للتطبيق ولا للويدجت. App Store Connect يرفض الرفع (ITMS-91053) | `ios/Runner/AppDelegate.swift` و`ios/PrayerWidget/PrayerWidget.swift` يستخدمان `UserDefaults` (ومنه App Group). وكود Dart يقرأ تواريخ الملفات (`ayah_audio_store.dart`، `voice_store.dart`) | أضف ملفًا لكل من الهدفين في Xcode. `NSPrivacyAccessedAPICategoryUserDefaults` بالسببين `CA92.1` و`1C8F.1`، وللتطبيق أيضًا `NSPrivacyAccessedAPICategoryFileTimestamp` بالسبب `C617.1`. أضف فيه أنواع البيانات المجموعة (القسم 3). رموز الأسباب غير مُتحقق منها من صفحة Apple ([المرجع](https://developer.apple.com/documentation/bundleresources/describing-use-of-required-reason-api)): راجعها قبل اللصق |
| B3 | أصوات في التطبيق بلا إذن | `assets/adhan/voices.json`: الأصوات الثمانية كلها `Permission pending`. وكذلك الإقامة و«اقتربت صلاة…» و`prayer_alarm_takbir` (`docs/AUDIO_SOURCES.md`) | إما إذن مكتوب لكل صوت، أو استبدالها بتسجيلات مرخصة (CC0 أو CC BY). «منشور للعامة» ليس ترخيصًا. أي شكوى من صاحب حق قد تحذف التطبيق |
| B4 | تلاوات `everyayah.com` (حفص وورش) و`cdn.mp3quran.net` (قالون والدوري وشعبة، D-180) تُشغَّل **وتُنزَّل** بلا ترخيص منشور | `lib/core/config/app_config.dart` (`recitationBase`)، و`docs/DECISIONS.md` (D-120: فحص الترخيص أُجّل). لم أجد للموقع صفحة شروط. [Apple 5.2.2 و5.2.3](https://developer.apple.com/app-store/review/guidelines/) تشترط إذنًا من المصدر، وقد تطلب إثباته | اطلب إذنًا مكتوبًا من الموقع أو من أصحاب التلاوات، أو انتقل إلى مصدر شروطه مكتوبة. دون ذلك الخطر قائم، وأعلاه في Apple مع زر التنزيل |
| B5 | **قيد الإصلاح، تحقق منه.** في آخر commit: Crashlytics يعمل قبل أي موافقة، وRemote Config يتصل عند كل تشغيل | أثناء الفحص صارت `firebase_crashlytics_collection_enabled=false` في المانيفست و`FirebaseCrashlyticsCollectionEnabled=false` في `Info.plist` (تغييرات غير مُلتزمة). لم أفحص كود الموافقة نفسه | تأكد أن Crashlytics وRemote Config لا يبدآن قبل الموافقة، في تثبيت جديد وبمراقبة الشبكة. ثم أعد بناء المانيفست المدمج. المراجع: [Apple 5.1.1(ii)](https://developer.apple.com/app-store/review/guidelines/) و[Huawei 7.5](https://developer.huawei.com/consumer/en/doc/app/50104-07) |
| B6 | **أُصلحت في الملف، بانتظار النشر.** سياسة الخصوصية كانت تخالف الكود | `../mre_quran_global/privacy/index.html` (ونسخته `assets/legal/privacy.html`) | راجعها ثم ادفع فرع `global`. تذكر الآن: الموقع الدقيق وغرضه، 4 خانات والنسخ الاحتياطي، ما يخرج ودرجة تقريبه، Remote Config وFirebase installation ID، Google Maps SDK، Crashlytics، المشاركة والصور، التنزيلات، البحث، السحب والحذف، التواصل |
| B7 | احتمال انهيار على iOS عند «Save Image» من ورقة المشاركة | `lib/core/sharing/sharer.dart` يشارك PNG، و`Info.plist` بلا `NSPhotoLibraryAddUsageDescription` | أضف المفتاح: `Saves the ayah image you share to your photo library.` (مع ترجمة عربية)، وجرّبه على جهاز. استنتاج من الكود، لم يُجرَّب |
| B8 | **الصين القارية** | محتوى ديني يحتاج تصريحًا محليًا (Apple [حذفت Quran Majeed](https://techcrunch.com/2021/10/15/apple-removes-a-popular-quran-app-in-china-after-request-from-local-regulators) سنة 2021)، ويلزم تسجيل ICP بكيان صيني | **استبعد Chinese mainland** من التوزيع في المتاجر الثلاثة |

### ب) أسئلة مرجحة من المراجعين

| # | الموضوع | الوضع | ماذا تفعل |
|---|---|---|---|
| Q1 | `ACCESS_FINE_LOCATION` | **قرار المالك: تبقى، بالدقة المحفوظة الحالية.** السبب: مواقيت الصلاة ونهايتها والإمساك والإفطار تتغير بالمكان والدقيقة مهمة. Google تطلب إقرارًا، والامتثال إلزامي من **27 يناير 2027** ([السياسة](https://support.google.com/googleplay/android-developer/answer/17033915)) | قدّم النص في 2.4. الخطر: قد تعدّ Google التقريبي كافيًا وترفض الإقرار؛ البديل حينها حذف الصلاحية |
| Q2 | `USE_FULL_SCREEN_INTENT` | المنح التلقائي لتطبيقات وظيفتها **الأساسية** المنبه أو المكالمات ([المرجع](https://support.google.com/googleplay/android-developer/answer/13392821)). «مصحفي» تطبيق قرآن فيه منبه | **اختيارك.** توصيتي: أجب أن المنبه ليس الوظيفة الأساسية. الكود يوجّه المستخدم إلى الإعداد أصلًا (`PrayerAlarmChannel.kt`) |
| Q3 | إقرار خدمات المقدمة مع فيديو | `mediaPlayback` (التلاوة والأذان والمنبه) و`dataSync` (تنزيل المصحف، `pack_downloader.dart` يستخدم `runInForegroundIfFileLargerThan`) | النصوص في 2.1 و2.2. صوّر فيديو لكل نوع يبدأ بفعل المستخدم |
| Q4 | `SCHEDULE_EXACT_ALARM` | يمنحه المستخدم من الإعدادات. `USE_EXACT_ALARM` غير مستخدم (وهذا صحيح). صفحة السياسة تطلب إقرارًا صريحًا لـ `USE_EXACT_ALARM` فقط ([المرجع](https://support.google.com/googleplay/android-developer/answer/16558241)). ما يقوله `STORE_COMPLIANCE.md` عن إقرار لـ `SCHEDULE` غير مُتحقق | إن ظهر النموذج في Console فالنص في 2.3 |
| Q5 | خطوط ونصوص مجمع الملك فهد والتفسير الميسر | الخط يحمل شرط موافقة كتابية، ولم تُطلب بعد (`docs/LICENCES_AND_REVIEW.md`) | أرسل `docs/KFGQPC_REQUEST.md` واحتفظ بالرد. الاستخدام المجاني منشور من المجمع، فالخطر أقل من الصوت |
| Q6 | نص «حصن المسلم» | حقوق الكتاب مفتوحة (`docs/ADHKAR_SOURCES.md`، قسم Hisn al-Muslim text rights). مصدر rn0x بلا ترخيص | احصل على إذن أو احذف فصوله |
| Q7 | أسماء متاجر أخرى داخل نسخة iOS | `app_share_text.dart` يضع كل المتاجر في نص المشاركة (روابطها فارغة الآن، أو تأتي من Remote Config) | قبل ملء الروابط: شارك رابط متجر التثبيت فقط (حسب `appStoreProvider`). Apple 2.3.10 تمنع ذكر منصات أخرى (غير مُتحقق من النص اليوم) |
| Q8 | صوت في الخلفية في iOS | `UIBackgroundModes`: `audio` و`fetch`، والاستخدام مشروع (2.5.4) | ملاحظة المراجعة في 2.5 |
| Q9 | نص إذن الموقع في iOS | **أُصلح:** يذكر المواقيت ونهايتها والإمساك والإفطار، وإرسال موقع مقرَّب إلى OpenStreetMap (`Info.plist`) | لا شيء |
| Q10 | خدمات OSM المجانية | الإسناد موجود (`AppMapCredit`) والـ User-Agent معرّف. لكن [Nominatim](https://operations.osmfoundation.org/policies/nominatim/) و[مربعات الخرائط](https://operations.osmfoundation.org/policies/tiles/) محدودة السعة وقد تحجب التطبيق إن كثر المستخدمون | ليست رفضًا. جهّز مزودًا مدفوعًا أو خاصًا للنمو |
| Q11 | حساب Play شخصي جديد | يلزم اختبار مغلق: 12 مختبرًا لمدة 14 يومًا متصلة ([المرجع](https://support.google.com/googleplay/android-developer/answer/14151465)) | إن كان حسابك شخصيًا وأُنشئ بعد 13-11-2023 فابدأ الآن |
| Q12 | صفة التاجر (EU DSA) | Apple وGoogle تطلبان الإفصاح للتوزيع في أوروبا (غير مُتحقق) | **اختيارك:** تطبيق مجاني بلا دخل = غالبًا non-trader. راجع تعريفك القانوني |
| Q13 | `NSLocationAlways...` في iOS | `geolocator` قد يسبب تحذير ITMS-90683 (غير مُتحقق) | إن وصلك التحذير فعطّل صلاحية Always في إعداد plugin بدل إضافة نص لا تحتاجه |

### ج) ملاحظات صغيرة وما فُحص وهو سليم

- **Target SDK:** ‏36، وهو المطلوب منذ 31-8-2026 ([المرجع](https://developer.android.com/google/play/requirements/target-sdk)). خطط لـ 37 في 2027 (ومعه زر الموقع).
- **غير موجودة (سليم):** `ACCESS_BACKGROUND_LOCATION` (محذوف)، `AD_ID`، `REQUEST_INSTALL_PACKAGES`، صلاحيات التخزين، `MANAGE_*`، طلب تجاهل تحسين البطارية (فتح إعدادات التطبيق فقط)، أي صلاحية SMS.
- **`play-services-auth-api-phone`:** يأتي مع `mre_fields`، بلا أي صلاحية، ولا يعمل دون حقل رمز. إن سُئلت: `The library is a transitive dependency of a form-field package; the app has no OTP fields, requests no SMS permission and never reads messages.` والأفضل إزالته من الحزمة.
- **`POST_NOTIFICATIONS`:** يُطلب عند تفعيل تذكير فقط. سليم.
- **`RECEIVE_BOOT_COMPLETED` والمستقبِلات:** لإعادة جدولة التنبيهات. سليم.
- **`WAKE_LOCK` و`VIBRATE` و`ACCESS_NETWORK_STATE` و`INTERNET`:** عادية. حدّث جدول `STORE_COMPLIANCE.md` ليشمل `ACCESS_NETWORK_STATE`.
- **حذف الحساب:** لا حسابات، فلا ينطبق.
- **تشفير التصدير:** HTTPS وSHA-256 فقط. أضف `ITSAppUsesNonExemptEncryption = NO` في `Info.plist` بعد أن تؤكد ذلك أسئلة App Store Connect.
- **مفتاح Google Maps:** داخل الحزمة بطبيعته. قيّده بالحزمة وبصمة التوقيع (بصمة المفتاح الجديد وبصمة Play App Signing) وبـ bundle ID.
- **ملاحظة المساجد:** نقطة بست خانات ونص يكتبه المستخدم يُنشران علنًا في OSM. التطبيق لا يعرض محتوى المستخدمين، لكن نبّه المستخدم قبل الإرسال.
- **التحديث داخل التطبيق:** الرابط حسب متجر التثبيت (`appStoreProvider`). التثبيت من ملف يُعامل كـ Google Play. املأ روابط المتاجر بعد النشر.
- **القاصرون:** لا إعلانات ولا حسابات. **اختيارك** للجمهور المستهدف في Play. توصيتي: 13–15 و16–17 و18+ فقط، لتتجنب سياسة Families: إن ضُمّت أي فئة أقل من 13 طُبِّقت على التطبيق كله ([السياسة](https://support.google.com/googleplay/android-developer/answer/9893335)، [الجمهور المستهدف](https://support.google.com/googleplay/android-developer/answer/9867159)). التقييم العمري المتوقع: Everyone / 4+ / 3+. قسم «تحفيظ الصغار» (D-149) موجّه لولي الأمر: لا تضمّ من هم دون 13 إلى الجمهور المستهدف، ولا تضع التطبيق في فئة الأطفال ولا تصفه في المتجر بأنه للأطفال. إن ضممتهم طُبِّقت سياسة Families على التطبيق كله، ومنها منع طلب الموقع الدقيق من الأطفال.
- **Mac (Apple Silicon):** جرّب التطبيق عليه قبل تركه متاحًا.

## 2. نصوص جاهزة للصق

### 2.1 Foreground service: `mediaPlayback`

```
The app plays audio that the user asked for: Quran recitation started with the Play button, the adhan at the
prayer times the user turned on, and prayer alarms the user set. Playback must continue with the screen off.
A media notification with pause/stop controls is shown, and the service stops when playback ends.
Impact if deferred or interrupted: the recitation stops in the middle of a verse, or the adhan/alarm is not heard.
```

الفيديو: افتح سورة، اضغط تشغيل، أطفئ الشاشة، أظهر الإشعار وأوقف. ثم منبه صلاة يرن وتوقفه.

### 2.2 Foreground service: `dataSync`

```
When the user taps Download for the offline Mushaf pages, the app downloads a large pack with a progress
notification so the download finishes after the user leaves the app. It runs only after that tap, and the user
can cancel it. Impact if deferred or interrupted: the download the user is waiting for stalls and the pages are
not available offline.
```

### 2.3 Exact alarm

```
Users turn on adhan and prayer alerts for specific prayer times. The alert must fire at that minute. The
permission is optional: it is requested only when the user taps "Allow exact timing"; without it the app still
sends ordinary notifications that may arrive a few minutes late.
```

### 2.4 Precise location (إقرار Google Play)

```
Core feature: Islamic prayer times, the end of each prayer's time, and the start and end of the fast
(imsak and maghrib) for the user's place. These change with location and a minute matters, so the app asks
for precise location. It is requested only when the user presses an action that needs it (for example
"Use my location"); approximate location, a point on the map or a city can be used instead. Times are
computed on the device. After the user has used the device location, the app reads it again when opened,
while the permission stands. There is no background location. For "nearest mosque" and place naming, a
location rounded to about 100 m is sent to OpenStreetMap services.
```

### 2.5 App Review notes (Apple وHuawei)

```
No account is needed. Background audio is used only for Quran recitation the user starts and shows in Now
Playing. Background fetch only re-plans local prayer notifications from the saved place. There are no push
notifications, ads, analytics or purchases. Location is optional. Precise location is requested only when the user
presses an action that needs it, for prayer times, their end times and fasting times (a minute matters), computed
on the device; also Qibla and nearby mosques, for which a location rounded to about 100 m is sent to
OpenStreetMap services. Approximate location, a map point or a city work too. AlarmKit is used only for alarms the user creates around prayer times.
Quran text: Tanzil (CC BY 3.0). Mushaf pages: King Fahd Complex artwork via quran-ws (CC BY 4.0).
```

لا تكتب أن لديك إذنًا للصوت إلا إذا كان لديك فعلًا، وأرفق الأذونات.

## 3. جرد البيانات

| البيان | متى | إلى أين | مرتبط بالهوية؟ | اختياري؟ | الاحتفاظ |
|---|---|---|---|---|---|
| موقع الجهاز (دقيق أو تقريبي) | بضغط «استخدم موقعي» أو تفعيل تنبيه بلا مكان محفوظ، ثم قراءة صامتة عند كل فتح ما دام الإذن قائمًا | الجهاز (4 خانات) والنسخ الاحتياطي للنظام؛ وبهذه الدقة إلى geocoder الهاتف (Google/Apple) إن تعذر Nominatim | لا | نعم | حتى حذف التطبيق أو مسح بياناته |
| المكان مقرَّبًا (3 خانات) | تسمية المكان، أقرب مسجد | Nominatim وOverpass (خادمان) | لا | نعم | حسب سياسة كل خدمة |
| وسط الخريطة (خانتان) ونص البحث | أثناء البحث | Photon (komoot)، واحتياطًا Google/Apple geocoder | لا | نعم | حسب سياساتها |
| منطقة الخريطة المعروضة | فتح الخريطة | Google Maps أو مربعات OSM | لا | نعم | حسب سياساتها |
| بيانات Maps SDK (جهاز، IP، معرّف للـ SDK، أعطاله) | فتح خريطة Google | Google ([إفصاحها](https://developers.google.com/maps/documentation/android-sdk/play-data-disclosure)) | لا | مع الخريطة | عند Google |
| بلاغ مسجد (نقطة، اسم، تفاصيل، ملاحظة) | يضغط إرسال | OSM Notes، **علني** | لا (مجهول) | نعم | دائم |
| تقرير عطل، حالة الجهاز، Crashlytics UUID | عند عطل أو خطأ | Firebase Crashlytics | لا | نعم (إيقاف من الإعدادات) | [90 يومًا](https://firebase.google.com/support/privacy) |
| Firebase installation ID، نسخة التطبيق، المنصة، اللغة، الدولة، المنطقة الزمنية | كل تشغيل | Firebase Remote Config | لا | لا (حتى الآن) | حتى حذف المعرّف، ثم [حتى 180 يومًا](https://firebase.google.com/support/privacy) |
| القارئ والآية المطلوبة | تشغيل أو تنزيل | everyayah.com | لا | نعم | غير معروف |
| القارئ والسورة المطلوبة (قالون والدوري وشعبة) | تشغيل أو تنزيل | cdn.mp3quran.net | لا | نعم | غير معروف |
| عنوان IP | كل اتصال (صفحات، أصوات، صور المساجد) | quran.ws، GitHub، archive.org، Wikimedia، Panoramax وغيرها | لا | مع الميزة | سجلات الخوادم |
| إعدادات وعلامات وأذكار وتذكيرات | الاستخدام | الجهاز فقط (وربما النسخ الاحتياطي) | لا | - | محلي |
| حساسات الحركة | صفحة القبلة | لا ترسل | لا | - | لا تحفظ |
| رسالة واتساب أو بريد | يبدأها المستخدم | أنت | نعم | نعم | **اختيارك** |

### 3.1 Google Play: Data safety

- **Does your app collect or share user data?** ‏Yes. **Encrypted in transit:** ‏Yes.
- **Deletion request:** **اختيارك**. توصيتي: No (لا حساب ولا طريقة لربط البيانات بشخص).

| النوع | Collected | Shared | Ephemeral | Required/Optional | Purpose |
|---|---|---|---|---|---|
| Location > Approximate location | Yes | **اختيارك** (توصيتي No: نقل يبدأه المستخدم ويتوقعه، مع ذكره في السياسة وداخل التطبيق) | No | Optional | App functionality |
| Location > Precise location | Yes | مثله | No | Optional | App functionality |
| App activity > In-app search history | **اختيارك** (توصيتي Yes) | كالموقع | No | Optional | App functionality |
| App activity > Other user-generated content | Yes (بلاغ المسجد) | No (المستخدم ينشره بنفسه) | No | Optional | App functionality |
| App info and performance > Crash logs, Diagnostics | Yes | No (مزوّد خدمة) | No | Optional | App functionality، Analytics |
| Device or other IDs | Yes | No | No | Required | App functionality |

**ملاحظة الدقة:** أجب **Yes** للدقيق: قرار المالك إبقاؤه، وما يُرسل مقرَّب إلى 3 خانات (نحو 100 م)، وهذا «دقيق» عند Google ([أقل من 3 كم²](https://support.google.com/googleplay/android-developer/answer/10787469)).

### 3.2 Apple: App Privacy

- **Tracking:** ‏No. **Data Linked to You:** لا شيء. كل ما يلي **Data Not Linked to You**.

| النوع | Purpose |
|---|---|
| Location > Coarse Location | App Functionality |
| Location > Precise Location | App Functionality |
| Search History (**اختيارك**، توصيتي أعلنه) | App Functionality |
| User Content > Other User Content | App Functionality |
| Identifiers > Device ID (Firebase installation ID) (**اختيارك**، توصيتي أعلنه) | App Functionality |
| Diagnostics > Crash Data، Other Diagnostic Data | App Functionality |

### 3.3 Huawei AppGallery: نموذج الخصوصية

لم أتحقق من حقول النموذج الحالية. جهّز:
للموقع: الصلاحيتان الدقيقة والتقريبية، تُطلبان بضغط المستخدم فقط، والغرض: مواقيت الصلاة ونهايتها والإمساك والإفطار (الدقيقة مهمة)، والقبلة وأقرب مسجد؛ الحساب على الجهاز، ويخرج موقع مقرَّب (نحو 100 م) إلى OpenStreetMap.

- رابط السياسة، ورابطًا ظاهرًا داخل التطبيق ([7.x](https://developer.huawei.com/consumer/en/doc/app/50104-07)).
- شرح كل صلاحية (القسم 1)، وجدول البيانات أعلاه.
- قائمة SDK في السياسة: Firebase Crashlytics وRemote Config وInstallations (Google)، وGoogle Maps SDK (يعمل فقط مع خدمات Google)، مع الغرض والبيانات ورابط الخصوصية لكل منها.
- لا ترفض الخدمة لمن لا يوافق: القرآن والمواقيت يعملان دون Crashlytics.
- توصيتي: نافذة موافقة عند أول تشغيل على كل المنصات.

## 4. قوائم التنفيذ لكل متجر

### مشترك

- [ ] حل B1 إلى B8، ثم `aapt dump permissions` على ملف الإصدار الجديد.
- [ ] حدّث سياسة الخصوصية وانشرها (الرابط يعمل حاليًا: `https://elshoram974.github.io/mre_quran_global/privacy/`).
- [ ] أيقونة 512×512 و1024×1024، لقطات شاشة بالعربية والإنجليزية، وصف يذكر المصادر بلا ادعاء اعتماد رسمي.
- [ ] جرّب: رفض الموقع، رفض الإشعارات، رفض الموافقة، دون إنترنت، هاتف Huawei دون GMS.
- [ ] بريد دعم ورابط دعم.

### Google Play

- [ ] AAB موقّع عبر `tool/build_android_release.sh`، مع رفع رموز Crashlytics.
- [ ] App content: ‏Privacy policy، ‏Ads = No، ‏App access = لا يحتاج دخولًا، ‏Content rating (IARC)، ‏Target audience، ‏Data safety، ‏Advertising ID = No، ‏Health apps (لا ميزات صحية)، وأي إقرار آخر يظهر.
- [ ] إقرار Foreground service (فيديوهان)، وFull-screen intent، وExact alarm إن ظهر.
- [ ] Feature graphic ‏1024×500، لقطات هاتف وجهاز لوحي.
- [ ] الدول: استبعد الصين القارية.
- [ ] اختبار مغلق 12×14 يومًا إن لزم.

### Apple App Store

- [ ] البناء بآخر Xcode مطلوب، ‏`PrivacyInfo` للتطبيق والويدجت، ‏`NSPhotoLibraryAddUsageDescription`.
- [ ] App Privacy (3.2)، تقييم العمر، Category: ‏Reference أو Books (**اختيارك**، توصيتي Reference).
- [ ] لقطات iPhone وiPad (التطبيق يدعم الاثنين)، رابط الدعم، رابط السياسة.
- [ ] App Review notes (2.5)، وأذونات المحتوى مرفقة.
- [ ] Content Rights: «يحتوي محتوى طرف ثالث ولدي الحقوق». **لا تجب بنعم قبل حل B3 وB4.**
- [ ] Export compliance، ‏EU trader status، التوزيع دون الصين القارية، وتوفر Mac.

### Huawei AppGallery

- [ ] APK/AAB موقّع بمفتاحك، ‏Package ‏`net.mrecode.mre_quran`.
- [ ] نموذج الخصوصية وشرح الصلاحيات (3.3)، التقييم العمري.
- [ ] مستندات حقوق النشر للمحتوى إن طُلبت (إذن الصوت والخطوط).
- [ ] الدول: استبعد الصين القارية.
- [ ] تأكد أن لا شاشة تطلب Google Play، وأن الخريطة تعرض OSM دون GMS.
