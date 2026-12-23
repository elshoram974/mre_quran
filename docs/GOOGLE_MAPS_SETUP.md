# مفاتيح خرائط Google

خريطة اختيار مكان الصلاة وخرائط المساجد تستخدم Google Maps على أندرويد وآيفون. وتُسأل خدمات Google **أولًا** فيما
تعرفه أفضل من غيرها (D-142، D-184): أقرب المساجد، وأسماء الأماكن، واقتراحات البحث عن مكان. وحين لا تجيب Google (غير
مفعّلة، أو انتهت حصتها، أو بطيئة، أو بلا نتيجة) يجيب OpenStreetMap عن السؤال نفسه، ولا يرى الشخص من أجاب. الهاتف
الذي بلا خدمات Google Play لا يتصل بـ Google أبدًا. المفاتيح تبقى على الجهاز ولا تُرفع في git.

## بصمات SHA-1 (لتقييد مفتاح أندرويد)

| التوقيع | متى يُستعمل | SHA-1 |
| --- | --- | --- |
| Google Play (توقيع التطبيق) | النسخة التي ينزّلها الناس من المتجر | `E4:92:38:12:E6:1E:CD:88:B4:3C:67:2F:2C:30:5C:9E:01:49:C6:15` |
| مفتاح الرفع (upload) | بناء release على جهازك، أو APK تنزّله بيدك | `34:2B:7E:0B:E7:25:E4:77:3E:25:20:47:32:C8:6F:48:FA:C9:D0:67` |
| debug | تشغيل `flutter run` من هذا الجهاز | `D0:62:ED:33:4D:0D:C1:A9:2A:63:D9:91:27:94:72:E6:04:FB:7A:E7` |
| AppGallery | النسخة التي من متجر Huawei | تؤخذ من لوحته (أسفل) |

- بصمة Google Play قُرئت من Google Play نفسه لنسخة 1.1.4 (6) في 2026-12-22. وتجدها أيضًا في Play Console: التطبيق ←
  Test and release ← App integrity (أو Protected with Play) ← App signing ← «App signing key certificate».
- البصمات ليست أسرارًا: تُستخرج من أي نسخة مثبّتة.
- جهاز مطوّر آخر له بصمة debug أخرى. استخرجها بالأمر:
  `keytool -list -v -keystore ~/.android/debug.keystore -alias androiddebugkey -storepass android`
- **AppGallery** يوقّع النسخة بمفتاحه هو. ادخل AppGallery Connect ← My apps ← التطبيق ← Distribute ← Services ←
  App Signing ← «App signing certificate». إن ظهرت SHA-256 فقط فنزّل الشهادة من الصفحة نفسها ثم
  `keytool -printcert -file <الملف>` يعطيك SHA-1. لا يحتاجها إلا هاتف فيه خدمات Google ونزّل التطبيق من AppGallery،
  وبدونها يعمل بخرائط OpenStreetMap.

## مشروع Google Cloud

1. فعّل الدفع (Billing) للمشروع.
2. من **APIs & Services ← Library** فعّل هذه فقط:
   - **Maps SDK for Android** و**Maps SDK for iOS**.
   - **Places API (New)**: أقرب المساجد والبحث عن مكان.
   - **Geocoding API**: اسم المكان.
3. لا تفعّل Places UI Kit؛ التطبيق لا يستخدمه.

## مفتاح أندرويد

المفتاح الواحد لا يُقيَّد بأندرويد وآيفون معًا، فلكل منهما مفتاح.

1. **APIs & Services ← Credentials ← Create credentials ← API key**، وسمّه `android`.
2. في **Application restrictions** اختر **Android apps**، ثم **Add**:
   - Package name: `net.mrecode.mre_quran`
   - SHA-1: إحدى البصمات من الجدول.
3. كرّر **Add** لكل بصمة (باسم الحزمة نفسه).
4. في **API restrictions** اختر **Restrict key** وعلّم: **Maps SDK for Android** و**Places API (New)**
   و**Geocoding API**.
5. **Save**. قد يستغرق التقييد خمس دقائق حتى يسري.

## مفتاح آيفون

1. أنشئ مفتاحًا ثانيًا وسمّه `ios`.
2. **Application restrictions ← iOS apps ← Add**، وBundle ID هو `net.mrecode.mreQuran`
3. **API restrictions**: **Maps SDK for iOS** و**Places API (New)** و**Geocoding API**.
4. **Save**.

## أين تضع المفتاحين

1. في الملف `assets/config/google_maps.local.json` (لا يُرفع في git):

   ```json
   {
     "androidApiKey": "مفتاح أندرويد",
     "iosApiKey": "مفتاح آيفون"
   }
   ```

   على جهاز جديد انسخ `app_assets/config/google_maps.local.json` إلى هذا المكان والصق المفتاحين.
2. في GitHub ← Settings ← Secrets and variables ← Actions: `ANDROID_MAPS_API_KEY` و`IOS_MAPS_API_KEY`.
3. في Codemagic، مجموعة `mushafi_keys`: `IOS_MAPS_API_KEY` (مفتاح أندرويد هناك لا يُستعمل؛ نسخة iOS لا تحمله).

أندرويد يقرأ مفتاحه وقت البناء (`android/app/build.gradle.kts`)، وiOS يقرأ الملف المضمَّن عند التشغيل
(`AppDelegate.swift`)، وCI يكتب الملف من الأسرار بـ`tool/write_maps_config.sh`. بلا ملف أو مفتاح يُبنى التطبيق عادي،
بلا خريطة Google، وتُسأل OpenStreetMap.

## جرّب بعد التقييد

1. شغّل التطبيق، وافتح «أقرب مسجد»، وابحث عن مكان في اختيار الموقع.
2. لو ظهر في السجل سطر مثل `Google Places paused for 30 min: HTTP 403` والـ API مفعّلة وفي قائمة المفتاح، فالبصمة أو
   اسم الحزمة غير مضافين. راجعهما.
3. الخدمات جُرّبت في 2026-12-22 بمفتاح بلا تقييد تطبيق، ولم تُجرَّب بمفتاح مقيَّد بعد. لو رفضت Google التقييد لخدمة
   بعينها مع صحة ما سبق، فاعمل لها مفتاحًا مقيَّدًا بالـ API فقط بحصة صغيرة، أو اتركها لـ OpenStreetMap.

**لا تمسح المفتاح القديم الآن.** النسخة المنشورة 1.1.4 تستخدمه. امسحه بعد أن تصل النسخة الجديدة إلى الناس.

## الحدود اليومية (Quotas)

من **IAM & Admin ← Quotas & System Limits**. كل خدمة لها صف اسمه ينتهي بـ`per day`: علّم عليه ← **Edit** ← اكتب
الرقم ← **Done** ← **Submit request**. صف Geocoding مكتوب عنده `Unlimited`: أزل علامة Unlimited ثم اكتب الرقم.

| الصف | الرقم | المجاني شهريًا | بعده لكل 1000 |
| --- | --- | --- | --- |
| `SearchNearbyRequest per day` | 160 | 5,000 | 32 دولارًا |
| `AutocompletePlacesRequest per day` | 320 | 10,000 | 2.83 دولار |
| `GetPlaceRequest per day` | 32 | 1,000 (تفاصيل المسجد) | 25 دولارًا |
| `v4 GeocodeLocation requests per day` | 320 | 10,000 | 5 دولارات |

- الرقم اليومي هو المجاني الشهري على 31، فلا يتجاوز الشهر المجاني.
- صف `GetPlaceRequest` مشترك بين أمرين: اختيار مكان من البحث (رخيص، 10,000 مجانًا)، وفتح مسجد من خرائط Google
  لمعرفة دورات المياه والموقف (الأغلى، 1,000 مجانًا). الرقم 32 يحسب على الأغلى؛ رفعه يعني احتمال دفع. وإذا نفد قبل
  آخر اليوم أجاب OpenStreetMap عن البحث.
- رسم الخريطة (Maps SDK) مجاني بلا حد على أندرويد وآيفون.
- حين تنتهي الحصة ترفض Google الطلب (429) حتى منتصف الليل بتوقيت المحيط الهادئ (نحو 10 صباحًا بالقاهرة)، فيجيب
  OpenStreetMap ويترك التطبيق Google نصف ساعة قبل أن يعيد، فلا يشعر الشخص بشيء.
- الأسعار من <https://developers.google.com/maps/billing-and-pricing/pricing> في 2026-12-22، وتنخفض مع الحجم.

### هل يمكن وضع حد على حساب الدفع كله؟

**لا.** الحدود (Quotas) لكل مشروع وحده، ولا يوجد حد صرف يوقف خدمات Maps على حساب الدفع كله. لكن المجاني الشهري يُحسب
على **كل مشاريع حساب الدفع مجتمعة**. فالمتاح:

1. اعرف المشاريع المربوطة: **Billing ← Account management**.
2. في كل مشروع يستخدم Places أو Geocoding ضع حدوده، ووزّع الأرقام عليها بحيث لا يتجاوز مجموعها ما في الجدول. مثلًا
   مشروعان: لكل منهما النصف (80 و160).
3. عطّل هذه الخدمات في المشاريع التي لا تحتاجها.
4. ضع تنبيه ميزانية على حساب الدفع (**Billing ← Budgets & alerts**، مثلًا دولار واحد) ليصلك بريد. التنبيه **لا
   يوقف** الصرف.

قطع الدفع آليًا عند مبلغ ممكن بدالة Cloud Function تفصل المشروع عن حساب الدفع، لكنه يوقف كل الخدمات المدفوعة في
المشروع، فلا ننصح به.

## ماذا يرسل التطبيق

- **Nearby Search** (`PlacesMosqueSource`): المكان مقرَّبًا إلى نحو 100 متر، ونصف القطر، واللغة؛ أقل الحقول (فئة Pro).
  طلب واحد يغطي أوسع دائرة، ويبقى في الذاكرة ساعة.
- **Autocomplete**: الكلمات المكتوبة (من ثلاثة أحرف، بعد توقف)، واللغة، ووسط الخريطة مقرَّبًا إلى نحو كيلومتر، ورمز جلسة
  عشوائي (يتجدد بعد الاختيار وبعد ثلاث دقائق)؛ يُطلب `placeId` والنص المنسّق فقط. الجلسة التي تنتهي باختيار مكان لا
  تُحسب طلباتها المكتوبة.
- **Place Details**: معرّف المكان المختار ورمز الجلسة؛ `location` فقط (طلب `displayName` من فئة أغلى).
- **Geocoding** (العنوان v4، `geocode.googleapis.com`): المكان مقرَّبًا إلى نحو 100 متر واللغة؛
  `results.addressComponents` فقط.

قاطع الدائرة في التطبيق (`GoogleMapsApi`) يوقف **خدمة واحدة في المرة**: نصف ساعة بعد 401 أو 403 أو 429 أو مفتاح ناقص
أو خاطئ، ودقيقتين بعد ثلاثة أخطاء عابرة متتالية (5xx أو انتهاء المهلة أو رد غير مفهوم). ويكتب سطرًا واحدًا في السجل
بلا مفتاح ولا مكان.

## ما الذي يُحفظ

التفاصيل ونصوص الشروط في D-184. باختصار: اسم المكان المحفوظ من Geocoding يبقى على الهاتف (البند 6.3.2 من شروط الخدمة)
ويظهر بجانبه «Google Maps»؛ نص اقتراحات Places يُعرض ولا يُحفظ (`GoogleStorage.keepPlacesText`)؛ واسم OpenStreetMap
يُحفظ بلا حد.
