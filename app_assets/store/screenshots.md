# لقطات الشاشة

تلتقط `tool/store_screenshots.py` صورًا خامًا من التطبيق الحقيقي بالعربية والإنجليزية إلى `build/store_raw/<جهاز>/<لغة>/` (خارج git)، ثم
تضعها `tool/store_assets/render.py` داخل إطار جهاز مع عنوان، وتحفظها في `app_assets/screens_mockup/`، وهي النسخة الوحيدة
من كل صورة ومنها يرفع fastlane (`docs/RELEASE.md`).
الصور الخام لا تُعدّل أبدًا. العناوين والترتيب في `tool/store_assets/manifest.json`.

## الصفحات الملتقطة

| الملف | الصفحة |
|---|---|
| `mushaf` | المصحف المطبوع |
| `listening` | المصحف يتبع القارئ |
| `tafsir` | تفسير آية بتاباته |
| `prayer_times` | مواقيت الصلاة (مكة المكرمة) |
| `adhkar` | أذكار الصباح بعدّاد |
| `reciters` | تاب الاستماع |
| `calendar` | مواقيت الشهر الهجري |
| `mosques` | أقرب المساجد (المدينة المنورة) |
| `qibla` | اتجاه القبلة من المدينة المنورة (البوصلة مُحاكاة في المحاكي) |
| `night` | المصحف ليلًا |

## صور المتجر بالترتيب

| # | الصورة | ما فيها |
|---|---|---|
| 1 | `mushaf` | المصحف |
| 2 | `listen` | `listening` + `reciters` |
| 3 | `tafsir` | التفسير |
| 4 | `prayer` | `prayer_times` + `calendar` |
| 5 | `nearby` | `mosques` + `qibla` |
| 6 | `adhkar` | الأذكار |
| 7 | `night_and_day` | `night` + `mushaf` |
| 8 | `together` | `mushaf` + `prayer_times` + `adhkar` |

AppGallery يأخذ أول خمس. iPhone Duo يأخذ `mushaf` و`listening` و`tafsir` و`prayer_times` و`adhkar` لكل من الشاشتين
(المتجر يقبل عشرًا للشاشتين معًا)، والشاشة الداخلية لا تُلتقط إلا والمحاكي مفتوح (غير مطوي) من Device Hub.

## المقاسات

المقاسات الإجبارية فقط؛ الجدول الكامل في `tool/store_assets/README.md`.

| المتجر | الإعداد | صورة المتجر (بكسل) |
|---|---|---|
| App Store iPhone | `iphone` (محاكي 6.3") | 1206×2622 |
| App Store iPad 13" | `ipad` | 2064×2752 |
| App Store iPhone Duo | `duo-inner` و`duo-outer` | 2853×2007 و1398×2034 |
| Google Play هاتف وتابلت 7" و10" | `play-phone` و`play-7` و`play-10` | 1080×1920 و1215×2160 و1620×2880 |
| AppGallery | من صور `play-phone` | 720×1280 |

## قواعد

- لا تُظهر صفحة التحفيظ ولا أي صورة توحي بأن التطبيق للأطفال.
- لا تُظهر موقعك الحقيقي.
- في App Store لا تُظهر شعارات أو أسماء Android أو Google أو Huawei.
