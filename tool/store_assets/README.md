# Store images

Frames and captions the app's own captures into the pictures each store takes,
at exact sizes. Needs Python with Pillow and Google Chrome (Chrome shapes the
Arabic).

```bash
python3 tool/store_assets/render.py                      # everything, into app_assets/screens_mockup
python3 tool/store_assets/render.py --targets ios_ipad13 # one target
python3 tool/store_assets/render.py --preview <folder>   # look first, publish nothing
```

`screens_mockup` is only written when every requested image rendered. A
missing capture, a missing caption or one the validator would refuse, or an
oversized file is reported and nothing is published.

Raw captures: `build/store_raw/<device>/<ar|en-US>/<screen>.jpg`, taken by
`tool/store_screenshots.py`. They are never edited, and not committed: only the rendered pictures are. After a
`flutter clean`, changing a caption or a layout means capturing again.

Captions, screen order, the groups and the art's screens: `manifest.json`. A
`screenshots` entry is a screen, or a `groups` name: two or three related
screens in one image. Of two, the first sits higher on the reading-start side;
of three, the first stands in front.

## Targets (checked 2026-12-24)

Only what a store asks for, plus the header and search art. 1206×2622 and iPad 13"
are the sizes of Apple's "Required device sizes" list.

| Target | Pixels | Raw folder | Kept in `app_assets/screens_mockup/` | Uploaded to |
|---|---|---|---|---|
| `ios_iphone` | 1206×2622 (medium Dynamic Island, required) | `iphone` | `ios/iphone` | App Store screenshots |
| `ios_ipad13` | 2064×2752 (required) | `ipad13` | `ios/ipad` | App Store screenshots |
| `ios_duo_inner`, `ios_duo_outer` | 2853×2007, 1398×2034 (required from April 2027; ten pictures for both) | `duo_inner`, `duo_outer` | `ios/duo_inner`, `ios/duo_outer` | App Store screenshots |
| `play_phone` | 1080×1920 | `android_phone` | `android/phone` | Play phone screenshots |
| `play_tablet7`, `play_tablet10` | 1215×2160, 2880×1620 | `android_tablet7`, `android_tablet10` | `android/tablet7`, `android/tablet10` | Play 7″ and 10″ screenshots |
| `play_feature` | 1024×500 | `android_phone` | `android/feature` | Play feature graphic |
| `huawei_phone` | 720×1280, 3 to 5, 2 MB | `android_phone` | `huawei/phone` | AppGallery screenshots |
| `apple_header` | 3840×1646, PNG | `iphone` | `ios/header` | by hand |
| `apple_search` | 3840×2560 | `iphone` | `ios/search` | by hand |

Each has a folder a language (`ar`, `en-US`). `screens_mockup` is the only copy: fastlane reads it when it
uploads. Never change a picture there by hand.

The header has two devices on each side and the search art five, running off the bottom; which screens they hold
is `art` in the manifest. The storage screen is shown with a few surahs the capture test saves first. The header's
name and features, and the search art's headline and features, stay inside Apple's art safe area; the devices and
the icon above may be cropped on a narrow screen. Their captions are the headline followed by the feature names.

Sources: Apple's [screenshot](https://developer.apple.com/help/app-store-connect/reference/app-information/screenshot-specifications/)
and [creative asset](https://developer.apple.com/help/app-store-connect/reference/app-information/creative-assets-specifications/)
specifications, [Google Play](https://support.google.com/googleplay/android-developer/answer/9866151),
[Huawei](https://developer.huawei.com/consumer/en/doc/AppGallery-connect-References/agcapi-file-requirement-0000001158365071).
The 6.9" iPhone and Apple's universal asset are not in Apple's required list, so
they are not made (the same page's Face ID row still speaks of a large iPhone:
add that size if App Store Connect asks for it). Google Play advises against device frames; the Android sets carry a plain
one by choice.

Frames: an Apple device is Apple's official product bezel, read by `frames.py`
from `~/DeviceFrames/apple` on the Mac that renders (`~/DeviceFrames/README.md`
says where they come from). Apple's licence does not allow them in the
repository, and its marketing guidelines allow no tilt, shadow or effect on one.
The Android frames are drawn by `page.py`.

Fonts: Amiri Quran (`assets/fonts/amiri_quran`) and Marcellus
(`app_assets/brand/fonts`), as on the app's own store graphics.
