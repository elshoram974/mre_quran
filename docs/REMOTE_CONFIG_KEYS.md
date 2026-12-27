# مفاتيح Firebase Remote Config في «مصحفي»: الدليل الكامل

لصاحب المشروع. كل مفتاح يقرؤه التطبيق: ماذا يفعل، وشكل قيمته، وكل ما يمكن وضعه فيه بأمثلة جاهزة للنسخ، وما يحدث
لو كُتب خطأ. الخطة وأسبابها في `docs/REMOTE_CONFIG_PLAN.md`، والقالب المرفوع في `firebase/remote_config_template.json`.
المشروع على Firebase: `mre-golden-quran-2026`.

> وصف المفتاح داخل Firebase console محدود بـ 256 حرفًا، لذلك التفاصيل كاملة هنا.

## المحتويات

| المجموعة | المفتاح | النوع |
|---|---|---|
| `App_Update` | [`app_update_config`](#app_update_config) | JSON |
| `Store_Links` | [`play_store_link`](#روابط-المتاجر) | String |
| `Store_Links` | [`app_store_link`](#روابط-المتاجر) | String |
| `Store_Links` | [`app_gallery_link`](#روابط-المتاجر) | String |
| `Content` | [`mushaf_media_hosts`](#mushaf_media_hosts) | JSON |
| `Content` | [`disabled_mushaf_editions`](#disabled_mushaf_editions) | JSON |
| `Content` | [`enabled_features`](#enabled_features) | JSON |
| `Content` | [`use_recitation_mirrors`](#use_recitation_mirrors) | Boolean |
| `Rating` | [`rating_prompt`](#rating_prompt) | JSON |
| `Legal` | [`privacy_policy_url`](#privacy_policy_url) | String |
| `Legal` | [`privacy_policy_version`](#privacy_policy_version) | Number |
| `Support` | [`contact_email`](#وسائل-التواصل) | String |
| `Support` | [`contact_whatsapp`](#وسائل-التواصل) | String |

## قبل أي مفتاح: متى تصل القيمة إلى الأجهزة

- عند فتح التطبيق يُطبَّق فورًا آخر ما جلبه الجهاز من قبل، حتى بلا إنترنت.
- ثم يجلب الجديد من Firebase، ويجلبه ثانية كلما رجعت للتطبيق: مرة كل ربع ساعة على الأكثر في نسخة المتجر، وكل مرة في نسخة التطوير.
- وما دام التطبيق مفتوحًا، أي نشر جديد في الـ console يصل خلال ثوانٍ (مستمع التحديثات الفوري)، بلا انتظار.
- لا يُنتظر جواب Firebase أبدًا: التطبيق يفتح ويعمل حتى لو لم يصل شيء.
- جهاز لم يفتح التطبيق منذ النشر لا يعرف القيمة الجديدة حتى يفتحه.
- كل مفتاح له قيمة افتراضية داخل التطبيق لا تطلب شيئًا ولا تخفي شيئًا. قيمة مكتوبة خطأ (JSON مكسور، نوع غلط،
  رابط ليس https أو http) تُهمَل ويُعمل بالافتراضي، فلا يتعطل التطبيق بسببها أبدًا.
- النسخة المنشورة على المتاجر لا تقرأ إلا المفاتيح التي كانت تعرفها. مفتاح جديد يُضاف هنا لا يصل إلا لنسخة تعرفه.

---

## `app_update_config`

**ماذا يفعل:** يقرر متى يُطلب من المستخدم تحديث التطبيق، لكل متجر على حدة.

**النوع:** JSON. **الافتراضي داخل التطبيق:** لا يُطلب أي تحديث.

### الشكل

```json
{
  "google": {"min_build": 0, "current_version": 1, "show_update": false},
  "apple":  {"min_build": 0, "current_version": 1, "show_update": false},
  "huawei": {"min_build": 0, "current_version": 1, "show_update": false}
}
```

| الحقل | النوع | معناه |
|---|---|---|
| `google` | كائن | قاعدة من ثبّت من Google Play، ومن ثبّت من ملف APK أو من أي متجر آخر على Android |
| `apple` | كائن | قاعدة كل أجهزة iPhone وiPad |
| `huawei` | كائن | قاعدة من ثبّت من Huawei AppGallery فقط (يُعرف من المتجر الذي ثبّت التطبيق، لا من نوع الهاتف) |
| `min_build` | رقم صحيح ≥ 0 | أي نسخة رقم بنائها **أقل منه** يجب أن تُحدَّث: شاشة تغطي التطبيق كله، لا يُتجاوَز إلا بالتحديث |
| `current_version` | رقم صحيح ≥ 0 | رقم بناء أحدث نسخة على هذا المتجر |
| `show_update` | `true` أو `false` | مع `true`: أي نسخة أقل من `current_version` تُعرض لها رسالة «تحديث جديد» مرة كل جلسة لكل رقم أحدث، فيها «تحديث» و«لاحقًا» |

**رقم البناء** هو الرقم بعد `+` في `version` داخل `pubspec.yaml`. الآن `version: 1.0.0+1`، أي رقم البناء `1`. يزيد
مع كل رفع للمتاجر ولا يتكرر. ليس `1.0.0`.

### كيف يقرر التطبيق (بالترتيب)

1. رقم البناء غير معروف: لا شيء.
2. رقم البناء أقل من `min_build`: **تحديث إجباري** (شاشة كاملة).
3. `show_update` = `true` ورقم البناء أقل من `current_version`: **تحديث اختياري** (رسالة مرة كل جلسة).
4. غير ذلك: لا شيء.

زر «تحديث» في الحالتين يفتح رابط المتجر الذي ثبّت منه المستخدم (المفاتيح في
[روابط المتاجر](#روابط-المتاجر)). **إن لم يوجد رابط لذلك المتجر لا يفتح الزر شيئًا**، فاكتب الرابط قبل أي تحديث.

### كل الحالات بأمثلة

**1. لا شيء (الوضع العادي):**

```json
{
  "google": {"min_build": 0, "current_version": 1, "show_update": false},
  "apple":  {"min_build": 0, "current_version": 1, "show_update": false},
  "huawei": {"min_build": 0, "current_version": 1, "show_update": false}
}
```

**2. نزلت نسخة جديدة على كل المتاجر (رقم بنائها 2)، تحديث اختياري للجميع:**

```json
{
  "google": {"min_build": 0, "current_version": 2, "show_update": true},
  "apple":  {"min_build": 0, "current_version": 2, "show_update": true},
  "huawei": {"min_build": 0, "current_version": 2, "show_update": true}
}
```

**3. النسخة الجديدة نزلت على Play وiOS فقط، وAppGallery ما زال يراجعها:** لا تعرض التحديث لمستخدمي هواوي قبل أن
يجدوه في متجرهم.

```json
{
  "google": {"min_build": 0, "current_version": 2, "show_update": true},
  "apple":  {"min_build": 0, "current_version": 2, "show_update": true},
  "huawei": {"min_build": 0, "current_version": 1, "show_update": false}
}
```

**4. نسخة جديدة نزلت لكن لا تريد إزعاج أحد بها:** اكتب رقمها في `current_version` واترك `show_update` = `false`.

```json
{
  "google": {"min_build": 0, "current_version": 3, "show_update": false},
  "apple":  {"min_build": 0, "current_version": 3, "show_update": false},
  "huawei": {"min_build": 0, "current_version": 3, "show_update": false}
}
```

**5. تحديث إجباري: خطأ خطير في نسخة قديمة (مثلًا خطأ في نص القرآن في البناء 4 وما قبله، والإصلاح في 5):**

```json
{
  "google": {"min_build": 5, "current_version": 5, "show_update": true},
  "apple":  {"min_build": 5, "current_version": 5, "show_update": true},
  "huawei": {"min_build": 5, "current_version": 5, "show_update": true}
}
```

كل من عنده البناء 4 أو أقل لا يستطيع استخدام التطبيق حتى يحدّث. **استعمله نادرًا**: مصحف يُقرأ بلا إنترنت، وإغلاقه
على الناس قرار كبير. وتأكد أن البناء 5 **موجود فعلًا** على المتجر المعني، وإلا علِق الناس على شاشة لا مخرج منها.

**6. إجباري على متجر واحد فقط (مثلًا خطأ ظهر في نسخة AppGallery وحدها):**

```json
{
  "google": {"min_build": 0, "current_version": 5, "show_update": true},
  "apple":  {"min_build": 0, "current_version": 5, "show_update": true},
  "huawei": {"min_build": 5, "current_version": 5, "show_update": true}
}
```

**7. إجباري لنسخ قديمة جدًا، واختياري للباقي:** من عنده أقل من 3 يُجبَر، ومن عنده 3 أو 4 تُعرض له الرسالة فقط.

```json
{
  "google": {"min_build": 3, "current_version": 5, "show_update": true},
  "apple":  {"min_build": 3, "current_version": 5, "show_update": true},
  "huawei": {"min_build": 3, "current_version": 5, "show_update": true}
}
```

**8. متجر غير مذكور:** يُعامل كأنه «لا شيء». هذا مثلًا يخص Play وحده، وiOS وهواوي بلا طلب:

```json
{
  "google": {"min_build": 0, "current_version": 2, "show_update": true}
}
```

### أخطاء شائعة وما يحدث معها

| ما كُتب | ما يحدث |
|---|---|
| JSON مكسور (فاصلة ناقصة، قوس زائد) | تُهمَل القيمة كلها: لا تحديث لأي متجر |
| `"min_build": "5"` (نص بدل رقم) | يُقرأ `0` |
| `"min_build": -1` | يُقرأ `0` |
| `"show_update": "true"` أو `1` | يُقرأ `false`: اكتبها `true` بلا علامات تنصيص |
| متجر باسم آخر (`"android"`، `"ios"`) | يُهمَل؛ الأسماء ثلاثة فقط: `google`، `apple`، `huawei` |
| `current_version` أكبر من أحدث نسخة على المتجر | الرسالة تظهر لكن المتجر لا يجد تحديثًا: لا تكتب رقمًا قبل نزول نسخته |
| `min_build` أكبر من أحدث نسخة على المتجر | **الكل يُغلَق ولا مخرج**. أخطر خطأ ممكن |

### عند كل رفع للمتاجر

1. ارفع رقم البناء في `pubspec.yaml` (مثلًا `1.0.1+2`).
2. بعد أن تظهر النسخة فعلًا على المتجر: ارفع `current_version` لهذا المتجر إلى `2` واجعل `show_update` = `true`.
3. لا تلمس `min_build`.

---

## روابط المتاجر

`play_store_link`، `app_store_link`، `app_gallery_link`

**ماذا تفعل:**
- زر «تحديث» (في الشاشة الإجبارية والرسالة الاختيارية) يفتح رابط المتجر الذي ثبّت منه المستخدم: Play لـ `google`،
  App Store لـ `apple`، AppGallery لـ `huawei`.
- تُضاف الروابط في آخر أي آية أو بسملة يشاركها المستخدم، بالترتيب: Google Play ثم App Store ثم AppGallery.
- زر «مشاركة التطبيق» في الإعدادات لا يظهر إلا إذا وُجد رابط واحد على الأقل.

**النوع:** String. **الافتراضي:** فارغ، فيُستخدم رابط `AppConfig` داخل التطبيق. الروابط الثلاثة مكتوبة في
`AppConfig` وفي المنشور؛ رابط Google Play يفتح للمختبرين فقط ما دام التطبيق في الاختبار المغلق.

### القيم الممكنة

| المفتاح | مثال |
|---|---|
| `play_store_link` | `https://play.google.com/store/apps/details?id=net.mrecode.mre_quran` |
| `app_store_link` | `https://apps.apple.com/app/id6845454966` |
| `app_gallery_link` | `https://appgallery.huawei.com/app/C120233613` |

- فارغ: رابط `AppConfig`، وإن كان فارغًا فلا رابط لهذا المتجر (لا يُشارَك، وزر التحديث له لا يفتح شيئًا).
- يُقبل أي رابط يبدأ بـ `https://` أو `http://` وفيه نطاق. المسافات في أوله وآخره تُحذف.
- يمكن وضع رابط صفحة وسيطة بدل المتجر، مثل `https://elshoram974.github.io/mre_quran_global/download/` إن أردت صفحة
  تختار المتجر.

| ما كُتب | ما يحدث |
|---|---|
| `play.google.com/store/apps/details?id=…` (بلا `https://`) | يُهمَل: يُستخدم رابط `AppConfig` |
| `market://details?id=…` | يُهمَل (ليس https أو http) |
| رابط فيه خطأ إملائي لكنه https | يُقبل كما هو: افتحه بنفسك قبل النشر |

---

## `mushaf_media_hosts`

**ماذا يفعل:** يغيّر المكان الذي تُحمَّل منه صفحات المصحف المطبوع وحزم التحميل الكامل لطبعة أو أكثر، بلا تحديث
للتطبيق. مفيد لو حُذف المستودع الحالي، أو قيّد GitHub التحميل، أو نقلت الملفات إلى `mre_quran_global` أو مرآة أخرى.

**النوع:** JSON. **الافتراضي:** `{}` (كل طبعة من عنوانها المكتوب داخل التطبيق).

**الأمان:** كل ملف يُفحص ببصمته SHA-256 المحفوظة داخل التطبيق قبل استخدامه. أي ملف مختلف ولو بحرف يُرفض، أيًا كان
مصدره. لذلك تغيير المكان آمن تمامًا: أسوأ ما يحدث أن الصفحة لا تُحمَّل.

### الشكل

```json
{
  "معرّف الطبعة": {
    "base": "رابط مجلد الطبعة",
    "archives": "رابط مجلد الحزم (اختياري)"
  }
}
```

| الحقل | إلزامي | معناه |
|---|---|---|
| المعرّف | نعم | `hafs-kfqc` أو `warsh-kfqc` أو `qalon-kfqc` أو `douri-kfqc` أو `shubah-kfqc` |
| `base` | نعم | المجلد الذي فيه مجلدا `svg` و`json`. صفحة 1 تُطلب من `base/svg/001.svg` و`base/json/001.json`، حتى `604` |
| `archives` | لا | المجلد الذي فيه حزمتا التحميل الكامل باسميهما كما هما (انظر الجدول). بدونه تبقى الحزم من مكانها الحالي |

الحزم لكل طبعة (أسماؤها لا تتغير):

| الطبعة | الحزمتان |
|---|---|
| `hafs-kfqc` | `hafs-kfqc-svg.zip`، `hafs-kfqc-json.zip` |
| `warsh-kfqc` | `warsh-kfqc-svg.zip`، `warsh-kfqc-json.zip` |
| `qalon-kfqc` | `qalon-kfqc-svg.zip`، `qalon-kfqc-json.zip` |
| `douri-kfqc` | `douri-kfqc-svg.zip`، `douri-kfqc-json.zip` |
| `shubah-kfqc` | `shubah-kfqc-svg.zip`، `shubah-kfqc-json.zip` |

العناوين الحالية داخل التطبيق (للمقارنة):

- `base`: `https://raw.githubusercontent.com/elshoram974/mre_quran_mushaf/7881bfba8a2e66268ff6b71c4b44d80482c2c51c/mushafs/<الرواية>/kfqc`
  حيث `<الرواية>` = `hafs` أو `warsh` أو `qalon` أو `douri` أو `shubah`.
- `archives`: `https://github.com/elshoram974/mre_quran_mushaf/releases/download/v1.1.1`

### كل الحالات بأمثلة

**1. لا تغيير (الافتراضي):**

```json
{}
```

**2. نقل صفحات حفص فقط إلى `mre_quran_global` (الحزم تبقى من GitHub Releases):**

```json
{
  "hafs-kfqc": {
    "base": "https://elshoram974.github.io/mre_quran_global/mushafs/hafs/kfqc"
  }
}
```

**3. نقل الصفحات والحزم معًا لحفص:**

```json
{
  "hafs-kfqc": {
    "base": "https://elshoram974.github.io/mre_quran_global/mushafs/hafs/kfqc",
    "archives": "https://elshoram974.github.io/mre_quran_global/mushafs/packs"
  }
}
```

يجب أن يكون في `…/packs/` الملفان `hafs-kfqc-svg.zip` و`hafs-kfqc-json.zip`.

**4. نقل كل الطبعات الخمس:**

```json
{
  "hafs-kfqc":   {"base": "https://mirror.example.com/mushafs/hafs/kfqc",   "archives": "https://mirror.example.com/packs"},
  "warsh-kfqc":  {"base": "https://mirror.example.com/mushafs/warsh/kfqc",  "archives": "https://mirror.example.com/packs"},
  "qalon-kfqc":  {"base": "https://mirror.example.com/mushafs/qalon/kfqc",  "archives": "https://mirror.example.com/packs"},
  "douri-kfqc":  {"base": "https://mirror.example.com/mushafs/douri/kfqc",  "archives": "https://mirror.example.com/packs"},
  "shubah-kfqc": {"base": "https://mirror.example.com/mushafs/shubah/kfqc", "archives": "https://mirror.example.com/packs"}
}
```

**5. الحزم فقط في مكان جديد، والصفحات كما هي:** `base` إلزامي، فاكتب فيه العنوان الحالي نفسه:

```json
{
  "hafs-kfqc": {
    "base": "https://raw.githubusercontent.com/elshoram974/mre_quran_mushaf/7881bfba8a2e66268ff6b71c4b44d80482c2c51c/mushafs/hafs/kfqc",
    "archives": "https://elshoram974.github.io/mre_quran_global/mushafs/packs"
  }
}
```

**6. الرجوع عن النقل:** احذف الطبعة من الكائن، أو اكتب `{}`.

### ملاحظات

- الشرطة المائلة في آخر `base` أو `archives` لا تضر (`…/kfqc/` مثل `…/kfqc`).
- المكان الجديد يجب أن يحمل **نفس الملفات بالضبط** (نفس البناء `v1.1.1`). نسخة أحدث من الصفحات ستُرفض كلها لأن
  بصماتها مختلفة؛ تحديث الصفحات نفسها يحتاج تحديثًا للتطبيق.
- الصفحات المحفوظة على الجهاز لا تُحمَّل من جديد؛ التغيير يخص ما لم يُحمَّل بعد.
- تحميل الحزم الذي بدأ قبل التغيير يكمل من مكانه القديم.

| ما كُتب | ما يحدث |
|---|---|
| معرّف غير موجود (`"hafs"`، `"warsh"`) | يُهمَل؛ المعرّف دائمًا بـ `-kfqc` |
| طبعة بلا `base`، أو `base` ليس https أو http | تُهمَل هذه الطبعة وحدها؛ الباقي يعمل |
| الطبعة قيمتها نص لا كائن (`"hafs-kfqc": "https://…"`) | تُهمَل هذه الطبعة |
| JSON مكسور | يُهمَل كله: كل الطبعات من عناوينها الأصلية |

---

## `disabled_mushaf_editions`

**ماذا يفعل:** يخفي طبعة أو أكثر عن كل المستخدمين فورًا، حتى تُزال من القائمة. مفيد لو طلب مجمع الملك فهد إزالة
طبعة، أو اكتُشف خطأ في رواية حتى يصل الإصلاح.

**النوع:** JSON (قائمة نصوص). **الافتراضي:** `[]` (لا شيء مخفي).

**ما يحدث للطبعة المخفية:**
- تختفي من اختيار الطبعة في إعدادات القراءة.
- تختفي من قائمة التحميل بلا إنترنت.
- لا تُقترح عند «هذه الصفحة موجودة في رواية أخرى».
- من كان قد اختارها يقرأ **حفصًا** ما دامت مخفية، واختياره **محفوظ**: يرجع لها تلقائيًا حين تُزال من القائمة.
- الصفحات المحفوظة على جهازه لا تُحذف.

**حفص (`hafs-kfqc`) لا يُخفى أبدًا**، حتى لو كُتب في القائمة: هو نص التطبيق نفسه.

### القيم الممكنة

| القيمة | النتيجة |
|---|---|
| `[]` | كل الطبعات ظاهرة |
| `["warsh-kfqc"]` | ورش مخفي |
| `["warsh-kfqc", "qalon-kfqc"]` | ورش وقالون مخفيان |
| `["warsh-kfqc", "qalon-kfqc", "douri-kfqc", "shubah-kfqc"]` | لا يبقى إلا حفص |
| `["hafs-kfqc"]` | لا أثر (حفص لا يُخفى) |

| ما كُتب | ما يحدث |
|---|---|
| `"warsh-kfqc"` (نص بلا أقواس `[]`) | يُهمَل: لا شيء مخفي |
| `["warsh"]` (بلا `-kfqc`) | لا أثر: لا توجد طبعة بهذا الاسم |
| `["warsh-kfqc", 3]` | الرقم يُهمَل، وورش مخفي |

---

## `enabled_features`

**ماذا يفعل:** قائمة الميزات العاملة. ما ليس في القائمة يختفي من التنقل والأدوات والإعدادات، ورابطه (من إشعار أو
أداة شاشة رئيسية) يفتح المصحف، ولا يعمل له شيء في الخلفية (الإشعارات المجدولة تُلغى، والتلاوة تتوقف، والتحميل
يقف). الإعدادات والبيانات المحفوظة لا تُحذف، فتعود كما كانت حين تُعاد الميزة.

**النوع:** JSON (قائمة نصوص). **الافتراضي داخل التطبيق:** كل الأسماء، أي كل شيء يعمل.

**الأمان:** لا تُقيّد إلا قائمة مقروءة فيها اسم معروف واحد على الأقل. مفتاح ناقص أو فارغ أو `[]` أو JSON مكسور
أو لم يُجلب بعد (أول فتح، بلا إنترنت، قبل الموافقة على السياسة) = كل شيء يعمل. الأسماء المجهولة تُهمَل. آخر قائمة
وصلت تُحفظ على الجهاز.

**المصحف وفهرسه والإعدادات لا تُوقف أبدًا.**

**مهم عند إضافة ميزة جديدة للتطبيق:** أضف اسمها إلى القائمة في الـ console قبل نشر النسخة، وإلا وصلت متوقفة.

| الاسم | الميزة | يحتاج |
|---|---|---|
| `listen` | تبويب الاستماع | |
| `reader_listening` | الاستماع من المصحف («استمع» في قائمة الآية وشريط التلاوة) | |
| `playlists` | قوائم التشغيل | `listen` |
| `recitation_downloads` | تحميل التلاوات | `listen` |
| `car_mode` | وضع السيارة | `listen` |
| `quran_teaching` | تحفيظ الصغار | `listen` |
| `arbaeen` | الأربعون النووية | |
| `tasbih` | المسبحة في تبويب الأدوات (صفحتها وبطاقتها وبحثها ورابطها) | |
| `sleep_timer` | مؤقت النوم | |
| `quran_search` | البحث في القرآن | |
| `bookmarks` | العلامات | |
| `ayah_sharing` | نسخ الآيات ومشاركتها | |
| `ayah_video` | عمل فيديو من الآيات | `ayah_sharing` |
| `tafsir` | التفسير | |
| `asbab` | أسباب النزول | |
| `offline_mushaf` | تحميل صفحات المصحف | |
| `prayer_guide` | دليل الصلاة | |
| `adhkar` | الأذكار | |
| `duas` | الأدعية | |
| `mosques` | أقرب مسجد | |
| `mosque_reports` | الإبلاغ عن مسجد أو إضافة تفاصيله | `mosques` |
| `qibla` | القبلة | |
| `prayer_times` | تبويب الصلاة وإشعاراتها | |
| `adhan` | صوت الأذان (بدونه تبقى الإشعارات) | `prayer_times` |
| `prayer_alarms` | منبهات الصلاة | `prayer_times` |
| `prayer_hadith` | حديث عن الصلاة داخل إشعار دخول وقتها. بدونه لا يُضاف الحديث إلى الإشعار، ويُخفى مفتاحه من إعدادات الصلاة | `prayer_times` |
| `reminders` | التذكيرات | |
| `fasting_reminders` | تذكيرات الصيام | `reminders` |
| `home_widgets` | صفحة أدوات الشاشة الرئيسية وتحديثها | |
| `app_shortcuts` | اختصارات أيقونة التطبيق | |
| `share_app` | «مشاركة التطبيق» في الإعدادات | |
| `licences` | مدخل «التراخيص والمصادر» في صفحة الخصوصية. بدونه تبقى الصفحة من أسفل سياسة الخصوصية لأن التراخيص تشترط ذكرها | |

مثال لإيقاف الاستماع كله: احذف `listen` و`reader_listening` من القائمة.

---

## `use_recitation_mirrors`

**ماذا يفعل:** يسمح بجلب التلاوة من مرآة حين يتعطل `everyayah.com`.

**النوع:** Boolean. **الافتراضي داخل التطبيق:** `true` (D-258)، فتعمل المرايا بلا إعداد أيضًا (هاتف هواوي لا يصل إليه
Firebase، أو أول فتح). ضعه `false` لإيقافها.

لا تُسأل المرآة إلا إذا اجتمع الشرطان:
1. المفتاح `true`.
2. فشل `everyayah.com` في هذا الطلب نفسه: HTTP 404 أو 5xx، أو لا يمكن الوصول إليه والجهاز متصل.

يشمل هذا التشغيل والجلب المسبق والحفظ والتحميل. إطفاء المفتاح يسري من الطلب التالي.

| القيمة | النتيجة |
|---|---|
| `false` | `everyayah.com` وحده |
| `true` | الوضع العادي: المرآة عند العطل فقط: `cdn.islamic.network` ثم `mirrors.quranicaudio.com` حسب القارئ |
| أي شيء آخر | كأنه `false` |

القرّاء بلا مرآة وشروط المصدرين: `docs/DECISIONS.md` (D-135). راجعها قبل تشغيل المفتاح.

---

## `rating_prompt`

**ماذا يفعل:** يقرر متى يعرض التطبيق بطاقة «قيّم التطبيق» (D-181). البطاقة في أعلى تبويب الأدوات فقط، لا في المصحف ولا
في الاستماع، ولا تظهر والتلاوة شغّالة، وليست نافذة تقطع شيئًا. فيها «قيّم» و«لاحقًا» و«لا تسأل مجددًا». صف «قيّم التطبيق» في
الإعدادات يعمل دائمًا ولا يتأثر بهذا المفتاح. الفتح يُحسب مرة لكل تشغيل للتطبيق.

**النوع:** JSON. **الافتراضي داخل التطبيق:** `{"enabled":true,"after_opens":10,"snooze_days":14,"max_prompts":3}`.

| الحقل | النوع | معناه | المدى |
|---|---|---|---|
| `enabled` | `true` / `false` | `false` يخفي البطاقة عند الجميع | غير ذلك = `true` |
| `after_opens` | رقم صحيح | عدد مرات فتح التطبيق قبل أول ظهور | 1 إلى 1000، وإلا 10 |
| `snooze_days` | رقم صحيح | أيام التقويم التي تمر بعد «لاحقًا» أو بعد ظهور البطاقة قبل أن تظهر ثانية | 1 إلى 365، وإلا 14 |
| `max_prompts` | رقم صحيح | أكثر عدد مرات تظهر فيه البطاقة، ثم تتوقف | 1 إلى 20، وإلا 3 |

**الأمان:** مفتاح ناقص أو JSON مكسور أو حقل خارج مداه = قيمته الافتراضية، فلا تظهر البطاقة عند كل فتح أبدًا. من ضغط
«قيّم» أو «لا تسأل مجددًا» لا تعود له البطاقة مهما كانت القيم. يذهب «قيّم» إلى المتجر الذي ثبّت منه التطبيق (Google Play أو
AppGallery أو App Store) بروابط `play_store_link` و`app_gallery_link` و`app_store_link`.

مثال لإيقاف البطاقة: `{"enabled":false}`. مثال لتبكيرها: `{"after_opens":5,"snooze_days":30,"max_prompts":2}`.

---

## `privacy_policy_url`

**ماذا يفعل:** رابط «سياسة الخصوصية» في صفحة الخصوصية داخل الإعدادات.

**النوع:** String. **الافتراضي:** فارغ، فيُستخدم `AppConfig.privacyPolicy`، وهو الآن
`https://elshoram974.github.io/mre_quran_global/privacy/`.

| القيمة | النتيجة |
|---|---|
| `https://elshoram974.github.io/mre_quran_global/privacy/` | الرابط الحالي نفسه |
| `https://example.com/mushafi/privacy` | رابط جديد، لو نُقلت السياسة |
| فارغ | رابط `AppConfig` |
| ليس https أو http | يُهمَل: رابط `AppConfig` |

المتاجر أيضًا تطلب رابط السياسة في صفحاتها؛ لو غيّرته هنا فغيّره هناك.

---

## `privacy_policy_version`

**ماذا يفعل:** رقم نسخة سياسة الخصوصية. حين يزيد على النسخة التي وافق عليها الشخص (أو التي بدأ بها)، يجلب التطبيق
النص الجديد ويعرض شاشة «حُدِّثت سياسة الخصوصية» وفيها زر الموافقة، لكل المتاجر.

**النوع:** Number. **الافتراضي:** `3` (النسخة المضمّنة في التطبيق).

**ترتيب التغيير:**
1. عدّل `mre_quran_global/privacy/index.html` وارفع رقم `<meta name="policy-version">` فيه، وانشره.
2. انسخ الصفحة إلى `assets/legal/privacy.html` وارفع `AppConfig.privacyPolicyVersion` في النسخة التالية.
3. ارفع `privacy_policy_version` في الـ console إلى الرقم نفسه.

لا تظهر الشاشة إلا حين تكون الصفحة المنشورة تحمل رقمًا لا يقل عن المطلوب.

---

## وسائل التواصل

`contact_email` و`contact_whatsapp` (رقم دولي، مثل `201553668845`). القيمة الفارغة أو غير المقروءة تخفي سطرها،
وإن غاب الاثنان يختفي قسم «تواصل معنا». لا قيمة بديلة داخل التطبيق: قبل أول جلب لا يظهر القسم. بيانات التواصل
تبقى دائمًا داخل نص سياسة الخصوصية.

---

## سيناريوهات كاملة

| الموقف | ماذا تغيّر |
|---|---|
| أول نشر على المتاجر | روابط المتاجر الثلاثة مكتوبة. باقي المفاتيح كما في القالب |
| رفعت نسخة جديدة | بعد ظهورها على المتجر: `current_version` = رقم بنائها، `show_update` = `true`، لهذا المتجر |
| خطأ خطير في نص القرآن في نسخة قديمة | انشر الإصلاح أولًا وانتظر ظهوره على كل متجر، ثم `min_build` = رقم بناء الإصلاح |
| المجمع طلب إزالة رواية | `disabled_mushaf_editions` = `["…-kfqc"]`، ثم أزلها من التطبيق في تحديث |
| مستودع الصفحات حُذف أو توقف | ارفع الملفات نفسها إلى مكان آخر، ثم `mushaf_media_hosts` لكل طبعة |
| خطأ في التفسير أو أسباب النزول | احذف `tafsir` أو `asbab` من `enabled_features` حتى يصل الإصلاح |
| نقلت سياسة الخصوصية | `privacy_policy_url` = الرابط الجديد، وحدّثه في المتاجر |

## الشروط (Conditions) في الـ console

ليست مطلوبة: قواعد التحديث مفصولة بالمتجر داخل `app_update_config` نفسه. لكن يمكن استعمالها لأي مفتاح إن احتجت، مثلًا:

- **حسب المنصة:** شرط `Platform` = Android أو iOS، وقيمة مختلفة لكل منهما.
- **حسب الدولة أو اللغة:** شرط `Country/Region` أو `Language`.
- **نشر تدريجي:** شرط `User in random percentile` (مثلًا 10٪ أولًا) لتجربة قيمة جديدة على جزء من الناس.

القيمة الافتراضية للمفتاح هي ما يأخذه من لا ينطبق عليه أي شرط.

## قبل كل نشر

1. انسخ قيمة JSON إلى أي مدقق JSON وتأكد أنها سليمة. الـ console يرفض JSON المكسور في مفتاح نوعه JSON.
2. افتح كل رابط كتبته بنفسك.
3. لا تكتب في `current_version` أو `min_build` رقمًا لم ينزل بعد على ذلك المتجر.
4. الـ console يحفظ كل نسخة منشورة: لو أخطأت، ارجع لنسخة سابقة من «Change history» واضغط Rollback.
