# خطة Firebase Remote Config قبل أول رفع

> **الحالة (2026-12-01): نُفّذت.** كل مفاتيح القسم 2 يقرؤها التطبيق (`lib/core/remote_config/`)، والقالب الذي
> يُرفع إلى Firebase console في `firebase/remote_config_template.json` (القسم 4). القرار: `docs/DECISIONS.md` D-107.

لصاحب المشروع. ما يجب أن يكون في أول نسخة تُرفع إلى المتاجر، لأن النسخة المنشورة لا تقرأ مفتاحًا لم تكن تعرفه.
مفتاح يُضاف لاحقًا لا يصل إلى من ثبّت النسخة الأولى ولم يحدّث. لذلك نسخة 1.0 يجب أن تعرف كيف تطلب التحديث،
وإلا لا يمكن إجبار أحد عليه أبدًا.

المرجع: تطبيق MRE CashBook (`../ledger`)، ولوحة التحكم (`../ledger_dashboard`) التي تعرض ما وصل للجهاز من
Remote Config. آخر مراجعة: 2026-12-01. الإشعارات خارج هذه الخطة.

## 1. ما في CashBook وكيف يعمل

| الملف | ماذا يفعل |
|---|---|
| `ledger/lib/core/services/remote_config_service.dart` | قيم افتراضية داخل التطبيق لكل مفتاح (`setDefaults`)، ثم مستمع `onConfigUpdated` قبل أول جلب، ثم تفعيل ما في الذاكرة، ثم `fetchAndActivate`. الجلب كل ساعة في الإصدار، وفورًا في التطوير. مهلة 10 ثوانٍ |
| `ledger/lib/core/services/app_distribution.dart` | يعرف المتجر الذي ثبّت التطبيق (Play، AppGallery، App Store) من حزمة المثبِّت (`com.android.vending`، `com.huawei.appmarket`)، وإن لم يوجد مثبِّت فمن الشركة المصنعة. هاتف HONOR يقول إنه HUAWEI وعليه خدمات Google، لذلك المثبِّت يُقدَّم |
| `ledger/lib/core/models/platform_update_config.dart` | لكل متجر: `min_build` (أقل منه = تحديث إجباري)، `current_version` (أقل منه مع `show_update` = تحديث اختياري) |
| `ledger/lib/core/widgets/global_guard.dart` | فوق كل الشاشات: الصيانة، ثم إعادة الموافقة على سياسة الخصوصية، ثم التحديث الإجباري (شاشة كاملة)، ثم الاختياري (ورقة تُغلق، وتظهر في الجلسة التالية) |
| `ledger_dashboard/lib/features/remote_config/domain/config_group.dart` | المجموعات كما في Firebase console: `App_Update`، `App_Status`، `Store_Links`، `Legal_and_Support`… |

قيمة CashBook الحالية للتوضيح:

```json
{"google":{"min_build":11,"current_version":11,"show_update":true},
 "apple":{"min_build":1,"current_version":13,"show_update":true},
 "huawei":{"min_build":1,"current_version":11,"show_update":true}}
```

الأرقام هي **رقم البناء** (ما بعد `+` في `version` بـ `pubspec.yaml`)، وكل متجر له أرقامه، لأن نسخة هواوي ونسخة
Play لا تُرفعان معًا دائمًا.

## 2. ما ننقله إلى «مصحفي» من الآن

المشروع على Firebase: `mre-golden-quran-2026` (Crashlytics مفعّل فيه). يضاف `firebase_remote_config`.

### أ) التحديث (الأهم)

| المفتاح | النوع | القيمة الافتراضية داخل التطبيق |
|---|---|---|
| `app_update_config` | JSON | `{"google":{"min_build":0,"current_version":0,"show_update":false},"apple":{…نفسه},"huawei":{…نفسه}}` |

- القيمة الافتراضية لا تطلب أي تحديث. لا يُحجب أحد إن لم يصل Remote Config (التطبيق يعمل بلا إنترنت).
- نفس منطق `AppDistribution` لمعرفة المتجر، فأجهزة هواوي التي ثبّتت من AppGallery تقرأ `huawei`.
- **التحديث الإجباري لا يحجب القرآن كاملًا** في تطبيق مصحف إلا لسبب قوي (خطأ في النص مثلًا). استعمل
  `min_build` نادرًا، والتحديث الاختياري هو العادي.
- زر «تحديث» يفتح صفحة المتجر الصحيح. على Android من Play يمكن لاحقًا استخدام In-App Update، لكن رابط المتجر
  يكفي ويعمل في المتاجر الثلاثة.
- رقم البناء: يبدأ من 1 ويزيد مع كل رفع ولا يُعاد استخدامه. يُقرأ من `appVersionProvider`، ولا يُكتب في الكود.

### ب) روابط المتاجر

`play_store_link`، `app_store_link`، `app_gallery_link`. مكتوبة في `AppConfig`.
لو لم تكن Remote Config، فالنسخة الأولى لن تعرف أبدًا إلى أين ترسل المستخدم ليحدّث. الافتراضي داخل التطبيق
يبقى في `lib/core/config/app_config.dart` (قاعدة `AGENTS.md`)، وRemote Config يغطّي عليه فقط.

### ج) عنوان تنزيل الصفحات والحزم

| المفتاح | لماذا |
|---|---|
| `mushaf_media_hosts` (JSON: لكل طبعة قائمة عناوين بالترتيب) | عنوان الصفحات الآن مكتوب داخل الـ manifests المضمّنة (`raw.githubusercontent.com/elshoram974/mre_quran_mushaf/…`). لو حُذف الفورك أو قيّد GitHub التحميل، تتوقف الصفحات عند كل من لم يحدّث. كل ملف يُفحص ببصمته SHA-256، فتغيير المضيف آمن تمامًا: ملف خاطئ يُرفض أيًا كان مصدره |

الافتراضي: العنوان الحالي نفسه. يمكن لاحقًا إضافة `mre_quran_global` أو مرآة أخرى بلا تحديث للتطبيق.

### د) إيقاف محتوى عن بُعد

| المفتاح | لماذا |
|---|---|
| `disabled_mushaf_editions` (قائمة معرّفات، مثل `["warsh-kfqc"]`) | لو طلب المجمع إزالة طبعة، أو اكتُشف خطأ في رواية، تُخفى فورًا عند الجميع حتى يصل التحديث. الافتراضي `[]` |
| `disabled_features` (قائمة، مثل `["tafsir","asbab"]`) | نفس الفكرة للتفسير وأسباب النزول وأي محتوى آخر بترخيص. الافتراضي `[]` |

هذا بديل `maintenance_mode` في CashBook. حجب التطبيق كله لا يناسب مصحفًا يعمل بلا إنترنت؛ إخفاء الجزء
المعني يكفي.

### هـ) سياسة الخصوصية

| المفتاح | لماذا |
|---|---|
| `privacy_policy_url` | الافتراضي `AppConfig.privacyPolicy`. لو تغيّر مكان الاستضافة |
| `privacy_policy_version` | للمستقبل. التطبيق بلا حسابات ولا يطلب موافقة الآن، فلا يُستخدم لإعادة الموافقة حتى يُقرَّر ذلك |

### و) ما لا نأخذه من CashBook

- `maintenance_mode` (انظر د).
- ملف لكل جهاز في Firestore كالذي تقرأه لوحة التحكم (من يستخدم التطبيق، أي إصدار، أي بلد). هذا تحليلات،
  و`AGENTS.md` يمنع التحليلات. نسبة كل إصدار تُعرف تقريبًا من Crashlytics ومن لوحات المتاجر. أي لوحة تحكم
  لمصحفي لاحقًا تكون قارئة لـ Remote Config فقط (كقسم Config في لوحة CashBook)، إلا إن تغيّر القرار.

## 3. ملاحظات التنفيذ

- مجموعات في Firebase console بالأسماء نفسها: `App_Update`، `Store_Links`، `Content`، `Legal`.
- كل مفتاح له قيمة افتراضية داخل التطبيق، وأي JSON لا يُقرأ يرجع للافتراضي ولا يوقف التطبيق.
- الحالة في provider من Riverpod، والقراءة مرة عند البدء دون تأخير أول إطار (`docs/PERFORMANCE.md`)، ثم المستمع
  الفوري `onConfigUpdated`.
- إعلانات المتاجر: Remote Config يرسل معرّف تثبيت Firebase. راجع `docs/STORE_COMPLIANCE.md` (Data safety وApp
  Privacy) عند إضافته.
- قرار جديد في `docs/DECISIONS.md` عند التنفيذ.
- اختبار قبل الرفع: نسخة ببناء 1، ثم رفع `min_build` و`current_version` في console إلى 2، والتأكد من الشاشة
  والورقة على Play وAppGallery وiOS، ثم إرجاع القيم.

## 4. الرفع إلى Firebase console

من الطرفية: `firebase deploy --only remoteconfig --project mre-golden-quran-2026` (يستبدل القالب المنشور كله).

1. Firebase console، مشروع `mre-golden-quran-2026`، ثم Remote Config.
2. القائمة (⋮) ثم «Publish from a file» (نشر من ملف)، واختر `firebase/remote_config_template.json`، ثم Publish.
   يضع المجموعات الخمس (`App_Update`، `Store_Links`، `Content`، `Legal`، `Support`) بمفاتيحها ووصف كل مفتاح.
3. القيم في القالب لا تطلب أي تحديث ولا تخفي شيئًا. روابط المتاجر مكتوبة فيه، وتتغير من الـ console بلا تحديث
   للتطبيق.
4. عند كل رفع لنسخة جديدة: ارفع `current_version` للمتجر المعني إلى رقم بنائها، و`show_update: true` ليُعرض
   التحديث الاختياري. `min_build` لا يُرفع إلا لسبب قوي (القسم 2-أ)، فهو يغلق التطبيق كله على النسخ الأقدم.
5. اختبار `test/core/remote_config/remote_values_test.dart` يتأكد أن القالب يحمل كل مفتاح يقرؤه التطبيق؛ مفتاح
   جديد يُضاف في `RemoteValues` وفي القالب معًا.

### ماذا يفعل التطبيق بكل مفتاح

الدليل الكامل لكل مفتاح، بكل قيمه الممكنة وأمثلة جاهزة للنسخ وما يحدث لو كُتب خطأ: `docs/REMOTE_CONFIG_KEYS.md`.

| المفتاح | ماذا يفعل |
|---|---|
| `app_update_config` | المتجر من حزمة المثبِّت: `com.huawei.appmarket` = `huawei`، وغيره على Android = `google`، وiOS = `apple`. أقل من `min_build`: شاشة كاملة فيها زر المتجر. أقل من `current_version` مع `show_update`: ورقة مرة في الجلسة («تحديث» أو «لاحقًا») |
| `play_store_link`، `app_store_link`، `app_gallery_link` | زر التحديث يفتح رابط متجر التثبيت، والمشاركة تضيف الروابط. رابط غير https/http يُتجاهل |
| `mushaf_media_hosts` | `{"hafs-kfqc": {"base": "…/mushafs/hafs/kfqc", "archives": "…/releases/download/v1.1.1"}}`: الصفحات والحزم من هنا بدل ما في الـ manifest، وبصمة كل ملف كما هي |
| `disabled_mushaf_editions` | الطبعة تختفي من الاختيار ومن الحزم، ومن اختارها يقرأ حفصًا حتى تعود، واختياره محفوظ. `hafs-kfqc` لا يُخفى |
| `enabled_features` | الميزات العاملة (D-133)؛ ما ليس فيها يختفي |
| `use_recitation_mirrors` | `true`: مرآة للتلاوة حين يفشل everyayah.com في الطلب نفسه (D-135). الافتراضي `false` |
| `rating_prompt` | بطاقة التقييم في تبويب الأدوات: `enabled` و`after_opens` و`snooze_days` و`max_prompts` (D-181) |
| `contact_email`، `contact_whatsapp` | سطرا التواصل في الإعدادات؛ الفارغ يخفي سطره |
| `privacy_policy_url` | رابط سياسة الخصوصية في الإعدادات؛ فارغ = رابط `AppConfig` |
| `privacy_policy_version` | أكبر من المُوافَق عليه: شاشة «حُدِّثت السياسة» (D-132) |

القراءة تبدأ مع بناء أول شاشة ولا يُنتظر جوابها، فلا تؤخر الإطلاق: يُفعَّل ما جُلب آخر مرة فورًا (بلا إنترنت أيضًا)، ثم جلب،
وجلب مع كل رجوع للتطبيق (مرة كل ربع ساعة على الأكثر في الإصدار)، ثم كل تغيير يُنشر يصل فورًا بالمستمع. أي قيمة لا تُقرأ ترجع للافتراضي.

