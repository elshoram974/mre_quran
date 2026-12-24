# app_assets

Source material for the app that is **not** bundled as-is: the icon's
masters and store graphics. Nothing here is listed in `pubspec.yaml`.

| Folder | What |
|---|---|
| `icon/` | The icon's masters, 1024 PNG: the whole icon (square and rounded), the mark alone, Android's adaptive foreground and themed form, and the one-colour mark the notification icon is scaled from. |
| `config/` | `google_maps.local.json` with both keys left empty: copy it to `assets/config/` on a new machine and paste the keys (`docs/GOOGLE_MAPS_SETUP.md`). |
| `store/` | Store graphics: `icon-512.png` (Play, AppGallery), `feature-graphic-{ar,en-US}.png` (1024×500, no alpha), and `raw/` (the app's captures the store pictures are made from). |
| `screens_mockup/` | Every rendered store picture, by platform, size and language (`tool/store_assets`). The App Store header and search art is uploaded by hand from here. |
| `store/*.md` | One file per store (`google_play.md`, `app_store.md`, `app_gallery.md`): data collected, permission justifications and review notes; `screenshots.md`: the screens and sizes. The listing texts are under `android/fastlane/metadata/` and `ios/fastlane/metadata/`. |
| `brand/fonts/` | The fonts of the launch screen's "made by MRECode" (drawn by `tool/app_icon/render_splash_brand_test.dart`; only the pictures ship). |

The masters and `store/icon-512.png` are drawn by `tool/app_icon/render_app_icon_test.dart`; change them there,
then run `dart pub global run flutter_launcher_icons` (`flutter_launcher_icons.yaml`) for every platform size. The
feature graphics, header, search art and screenshot captions are rendered by `tool/store_assets/` in Amiri Quran
(`assets/fonts/amiri_quran`) and Marcellus (below), both SIL OFL 1.1.

## Brand fonts

From `google/fonts` at commit `7af0d90b4d532ffa4b041937b560c6df4e7b1e95`, SIL Open Font License 1.1 (each
licence beside its font):

| File | Font | SHA-256 |
|---|---|---|
| `Marcellus-Regular.ttf` | Marcellus, Brian J. Bonislawsky (Astigmatic), `ofl/marcellus` | `1cf0cd10b17d35e852729962cc1ffaffed94514895972458345e2df34abb2f81` |
| `CormorantGaramond-Italic[wght].ttf` | Cormorant Garamond Italic, the Cormorant Project, `ofl/cormorantgaramond` | `0f48ea6abb2084537854f7174c470991a463b13036309e3b50a81511611c530d` |

The files the app downloads (adhan recordings, and any new media) and the
privacy policy live in the folder `mre_quran_global` beside this repository,
published from its branch `global` with GitHub Pages
(`https://elshoram974.github.io/mre_quran_global/`); see its `README.md` and
`LINKS.md`.
