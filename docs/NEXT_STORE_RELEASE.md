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

- [x] `1.3.0+12` على Google Play: رفع الرقم وملاحظات الإصدار، ونشر الخلفيات في `global`.
- [ ] إضافة `ayah_video` إلى `enabled_features` في Firebase Remote Config، وإلا بقي الفيديو مخفيًا.
- [ ] فيديو الآيات (D-271) على هاتف أندرويد حقيقي: أكثر من صوت طبيعة معًا والقارئ أعلى منها، وصور
  وفيديوهات من الهاتف معًا مع القص (وفيديو HDR)، والحفظ في المعرض، والمشاهدة داخل التطبيق، وإلغاء أثناء التجهيز.
- [ ] قبل نسخة App Store: بناء iOS على ماك أول مرة (`ios/Runner/AyahVideo.swift` لم يُترجم بعد) ثم التجربة نفسها على
  آيفون، والمشغل (D-264 وD-265) مع محفوظ كبير بلا تهنيج.
- [ ] صوت التذكير (D-289) على هاتف أندرويد حقيقي وآيفون: القراءة بالعربي، وملف من الهاتف، وصوت الإشعار والتطبيق
  مغلق وبعد إعادة التشغيل، وصوت أطول من 30 ثانية، وهاتف بلا صوت عربي. و`ios/Runner/ReminderVoice.swift` لم يُترجم بعد.
- [ ] مراجعة `docs/AYAH_VIDEO_SUGGESTIONS.md`.
- [ ] بعد انتهاء الـ patch على `1.1.7+9`: قرار حذف رسوم الـ Dart من `lib/core/fallback_assets/` (أو حذف ملفات الـ `.vec`
  والإبقاء على الرسم)، وتعديل قاعدة الصور في `AGENTS.md`.
