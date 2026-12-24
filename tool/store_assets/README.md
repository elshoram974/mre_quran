# Store images

Frames and captions the app's own captures into the pictures each store takes,
at exact sizes. Needs Python with Pillow and Google Chrome (Chrome shapes the
Arabic).

```bash
python3 tool/store_assets/render.py                      # everything, into the store folders
python3 tool/store_assets/render.py --targets ios_ipad13 # one target
python3 tool/store_assets/render.py --preview <folder>   # look first, publish nothing
```

The store folders are only written when every requested image rendered. A
missing capture, a missing caption or one the validator would refuse, or an
oversized file is reported and nothing is published.

Raw captures: `app_assets/store/raw/<device>/<ar|en-US>/<screen>.jpg`, taken by
`tool/store_screenshots.py`. They are never edited.

Captions, screen order, the groups and the art's screens: `manifest.json`. A
`screenshots` entry is a screen, or a `groups` name: two or three related
screens in one image. Of two, the first sits higher on the reading-start side;
of three, the first stands in front.

## Targets (checked 2026-12-24)

Only what a store asks for, plus the header and search art. 1206×2622 and iPad 13"
are the sizes of Apple's "Required device sizes" list.

| Target | Pixels | Raw folder | Kept in `app_assets/screens_mockup/` | Uploaded from |
|---|---|---|---|---|
| `ios_iphone` | 1206×2622 (medium Dynamic Island, required) | `iphone` | `ios/iphone` | `ios/fastlane/screenshots/<lang>/iphone_*` |
| `ios_ipad13` | 2064×2752 (required) | `ipad13` | `ios/ipad` | `…/ipad_*` |
| `ios_duo_inner`, `ios_duo_outer` | 2853×2007, 1398×2034 (required from April 2027; ten pictures for both) | `duo_inner`, `duo_outer` | `ios/duo_inner`, `ios/duo_outer` | `…/duo_inner_*`, `…/duo_outer_*` |
| `play_phone` | 1080×1920 | `android_phone` | `android/phone` | Play `images/phoneScreenshots` |
| `play_tablet7`, `play_tablet10` | 1215×2160, 1620×2880 | `android_tablet7`, `android_tablet10` | `android/tablet7`, `android/tablet10` | Play `images/sevenInch…`, `tenInch…` |
| `play_feature` | 1024×500 | `android_phone` | `android/feature` | `app_assets/store/feature-graphic-<lang>.png` |
| `huawei_phone` | 720×1280, 3 to 5, 2 MB | `android_phone` | `huawei/phone` | `android/fastlane/metadata/huawei/<lang>/screenshots` |
| `apple_header` | 3840×1646, PNG | `iphone` | `ios/header` | by hand |
| `apple_search` | 3840×2560 | `iphone` | `ios/search` | by hand |

Each has a folder a language (`ar`, `en-US`). `screens_mockup` and the upload folders are written together: never
change a picture in either by hand.

In the header and search art the icon, name and line stay inside Apple's art safe area; the devices beside them may
be cropped on a narrow screen.

Sources: Apple's [screenshot](https://developer.apple.com/help/app-store-connect/reference/app-information/screenshot-specifications/)
and [creative asset](https://developer.apple.com/help/app-store-connect/reference/app-information/creative-assets-specifications/)
specifications, [Google Play](https://support.google.com/googleplay/android-developer/answer/9866151),
[Huawei](https://developer.huawei.com/consumer/en/doc/AppGallery-connect-References/agcapi-file-requirement-0000001158365071).
The 6.9" iPhone and Apple's universal asset are not in Apple's required list, so
they are not made (the same page's Face ID row still speaks of a large iPhone:
add that size if App Store Connect asks for it). Google Play advises against device frames; the Android sets carry a plain
one by choice.

Fonts: Amiri Quran (`assets/fonts/amiri_quran`) and Marcellus
(`app_assets/brand/fonts`), as on the app's own store graphics.
