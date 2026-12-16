# لقطات الشاشة

تلتقطها `tool/store_screenshots.py` من التطبيق الحقيقي بالعربية والإنجليزية (`docs/RELEASE.md`)، ويرفعها
Actions ← «Store listing». لا تُعدّل الصور يدويًا: غيّر `integration_test/store_screenshots_test.dart` وأعد التقاطها.

## الصفحات بالترتيب

| # | الملف | الصفحة |
|---|---|---|
| 1 | `mushaf` | المصحف المطبوع |
| 2 | `listening` | المصحف يتبع القارئ |
| 3 | `tafsir` | تفسير آية بتاباته |
| 4 | `prayer_times` | مواقيت الصلاة (مكة المكرمة) |
| 5 | `adhkar` | أذكار الصباح بعدّاد |
| 6 | `reciters` | تاب الاستماع |
| 7 | `calendar` | مواقيت الشهر الهجري |
| 8 | `night` | المصحف ليلًا |

## المقاسات

| المتجر | الإعداد | المقاس (بكسل) |
|---|---|---|
| Google Play هاتف | `play-phone` | 1080×1920 |
| Google Play تابلت 7" | `play-7` | 1080×1920 |
| Google Play تابلت 10" | `play-10` | 1440×2560 |
| App Store iPhone 6.9" | `iphone` | 1320×2868 |
| App Store iPhone 6.3" | `iphone-63` | 1206×2622 |
| App Store iPhone Duo، الشاشة الداخلية | `duo-inner` | 2007×2853 |
| App Store iPhone Duo، الشاشة الخارجية | `duo-outer` | 1398×2034 |
| App Store iPad 13" | `ipad` | 2064×2752 |

AppGallery: أول خمس صور هاتف Google Play بمقاس 720×1280، وأيقونة 216×216، تصنعها `tool/store_screenshots.py appgallery`
(ويصنعها `play-phone` وحده) في `android/fastlane/metadata/huawei/` و`app_assets/store/icon-216.png`.

المتجر يقبل عشر صور لـ iPhone Duo للشاشتين معًا، فتأخذ كل شاشة أول خمس صفحات. الشاشة الداخلية لا تُلتقط إلا
والمحاكي مفتوح (غير مطوي) من Device Hub، فلا يوجد أمر لفتحه.

## قواعد

- لا تُظهر صفحة التحفيظ ولا أي صورة توحي بأن التطبيق للأطفال.
- لا تُظهر موقعك الحقيقي.
- في App Store لا تُظهر شعارات أو أسماء Android أو Google أو Huawei.
