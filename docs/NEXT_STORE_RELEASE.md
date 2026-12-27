# الناقص قبل رفع النسخة الجديدة على المتاجر

يُحذف هذا الملف بعد رفع النسخة. ولا يخص الـ patch.

## صور المتاجر

آخر تصوير كان قبل تعديلات 2026-12-25. يلزم إعادة التصوير على محاكي لكل مقاس (`docs/STORE_METADATA.md`)،
فلا تُصنع ولا تُعدّل أي صورة باليد.

- [ ] `listening`: شكل المشغّل الصغير تغيّر.
- [ ] `reciters`: صفحة «استماع» تغيّرت (كارت التشغيل وأزراره، وصور «السيارة» و«النوم» و«ابدأ بسرعة»).
- [ ] أي لقطة للأذكار أو الأدعية: أقسامها صارت بالصور.
- [ ] صفحة «أدوات» برسوماتها الجديدة ليست ضمن الصور: قرار هل تُضاف (لقطة في
      `integration_test/store_screenshots_test.dart` وعنوانها في `tool/store_assets/manifest.json`).
- [ ] مراجعة باقي اللقطات بالنظر بعد التصوير، وأي تعديلات دُمجت من جلسات أخرى.

الأوامر، مرة لكل مقاس:

```
tool/store_screenshots.py play-phone <device>    # ومعها صورة المتجر الرئيسية وصور Huawei
tool/store_screenshots.py play-7 <device>
tool/store_screenshots.py play-10 <device>
tool/store_screenshots.py iphone <device>        # ومعها header وsearch
tool/store_screenshots.py ipad <device>
tool/store_screenshots.py duo-outer <device>
tool/store_screenshots.py duo-inner <device>
tool/store_screenshots.py appgallery
```

- [ ] رفع `app_assets/screens_mockup/ios/{header,search}/` باليد في App Store Connect.

## النسخة

- [ ] تجربة المشغل الجديد (نسخة `just_audio` بدفعات نصف ميجا، D-264 وD-265) قبل الإصدار: على أندرويد أن المسموع
  يظهر أثناء التشغيل، وعلى آيفون حقيقي أنه لا تهنيج مع محفوظ كبير. وهي كود أصلي، فلا patch من `main` على
  إصدار `1.1.8+10`؛ آخر ما يصلح له patch هو الـcommit `83e09a10`.
- [ ] فيديو الآيات (D-271): بناء iOS على ماك أول مرة (`ios/Runner/AyahVideo.swift` لم يُترجم بعد)، ثم تجربة على أندرويد
  وآيفون حقيقيين: فيديو بصوت طبيعة وبدونه، وخلفية من الهاتف (صورة وفيلم)، وإلغاء أثناء التجهيز.
- [ ] دمج `claude/backgrounds` في فرع `global` بـ `mre_quran_global` قبل النشر، وإلا لا تُحمَّل إلا الخلفيات المرفقة.
- [ ] فيديو بأكثر من صوت طبيعة معًا على أندرويد وآيفون: كلها مسموعة، والقارئ أعلى منها.
- [ ] مراجعة `docs/AYAH_VIDEO_SUGGESTIONS.md`.
- [ ] رفع `version` في `pubspec.yaml` (بعد نشر آخر patch على `1.1.7+9`، لا قبله).
- [ ] كتابة ملاحظات الإصدار في `android/fastlane/metadata/android/*/changelogs/` وما يقابلها لـ iOS.
- [ ] `python3 tool/validate_store_metadata.py` يخرج 0.
- [ ] الإصدار الجديد هو الذي يوصل `assets/tools/` و`assets/adhkar_art/` و`assets/listen_art/`؛ الـ patch يعرض رسم
  الـ Dart فقط.
- [ ] بعد نشر الإصدار وانتهاء الـ patch على `1.1.7+9`: قرار حذف رسوم الـ Dart من `lib/core/fallback_assets/`
  (أو حذف ملفات الـ `.vec` والإبقاء على الرسم)، وتعديل قاعدة الصور في `AGENTS.md`.
