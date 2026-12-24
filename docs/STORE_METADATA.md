# Store listing rules

Binding for anyone, person or AI agent, who writes or changes anything a store shows: texts, release notes,
screenshots, graphics, or the version. How they are uploaded is in [RELEASE.md](RELEASE.md).

## The check

```bash
python3 tool/validate_store_metadata.py          # after any change below
python3 tool/validate_store_metadata.py --live   # before a release: also asks the App Store for its version
```

- It must exit 0. Until then the work is not done and nothing is uploaded or released. Say that it passed when
  reporting the work.
- A text it refuses is rewritten. Never loosen the script, skip the step in CI, or raise the version to get past it.
- CI runs it before every release (`release.yml`, `codemagic.yaml`) and every listing upload (`listing.yml`).

## Files and limits

Characters, not bytes (`wc -c` overcounts Arabic).

| Store | File | Limit |
|---|---|---|
| Google Play | `android/fastlane/metadata/android/{ar,en-US}/title.txt` | 30 |
| | `short_description.txt` | 80 |
| | `full_description.txt` | 4000 |
| | `changelogs/default.txt` | 500 |
| App Store | `ios/fastlane/metadata/{ar-SA,en-US}/name.txt` | 30 |
| | `subtitle.txt` | 30 |
| | `keywords.txt` | 100 |
| | `promotional_text.txt` | 170 |
| | `description.txt` | 4000 |
| | `release_notes.txt` | 4000 |

AppGallery has no texts of its own: it takes the Google Play texts, so they must suit both. Its app name is the
one under the icon, `app_name` in `android/app/src/main/res/values{,-ar}/strings.xml`, so the store and the phone
show the same name.

There are two languages, Arabic and English. A change goes into both, saying the same things. Add no other
language unless the owner asks.

## What may be said

- **Only what the app does.** Write release notes from the commits and the diff since the version the store has,
  not from memory or plans. List only what a user can see in this build; leave out what Remote Config's
  `enabled_features` keeps off, and internal work (CI, refactors, tests).
- **Descriptions change only when features do.** A new feature is added in its section; a removed one is taken out.
  A description ends with its last feature section and the privacy lines. It holds **no "Sources" section, no
  licences, no line saying the app is not affiliated with anyone, and no "if you notice a mistake, contact us from
  Settings" or "available in Arabic and English" closing line** (the owner, 2026-12-17): the credits are on the app's
  licences page, not in a store. The validator refuses them.
- **No ayah or hadith is typed into a listing.**
- **No other platform or store.** Google Play texts name no Apple product and no store; App Store texts name no
  Android, Huawei or other store.
- **No price or ranking claims and no emoji** in the name, title, subtitle or short description ("free",
  "best", "#1", «مجاني», «الأفضل»). Say «بلا إعلانات» / "no ads" instead.
- **Nothing about children.** The audience is 13 and over ([STORE_SUBMISSION.md](STORE_SUBMISSION.md)): the
  memorising section is described without "kids", "children", «الأطفال» or «الصغار».
- **No AI product names.**

## Release notes

- A heading («جديد:» / "New:"), then `•` lines, the most important first, a line each.
- One text for both stores, within Play's 500 characters.
- Rewrite them for every release; never ship the previous ones.

## Keywords (App Store)

- A plain comma and no space, nothing repeated, no other app's name.
- Words already in the name or subtitle are wasted here.

## Screenshots and graphics

- Captured from the real app with `tool/store_screenshots.py` into `build/store_raw/` (not committed), then put in a device
  frame with a caption by `tool/store_assets/render.py`, which writes the store folders. A capture itself is never
  drawn or edited, and no store picture is made or changed by hand.
- Only the sizes a store asks for are made (`tool/store_assets/README.md`): iPhone with a medium Dynamic Island
  (1206x2622), iPad 13", both iPhone Duo screens, Play phone, 7" and 10", and AppGallery's phone. Add a size only
  when a store starts asking for it.
- Captions are in `tool/store_assets/manifest.json` and follow the rules above, in both languages. A caption claims
  only what the app does, and matches the picture under it.
- Retake them when a screen they show changes. The memorising page is left out on purpose.
- Google Play: 2 to 8 phone pictures, up to 8 for each tablet size, sides 320 to 3840, the long one at most
  twice the short, 8 MB, no transparency. Feature graphic 1024x500 without transparency, one a language
  (`app_assets/screens_mockup/android/feature/{ar,en-US}/`), icon 512x512.
- AppGallery: 3 to 5 phone pictures at 720x1280, 2 MB at most (rendered), and a 216x216 PNG icon under 500 KB
  (`tool/store_screenshots.py appgallery`).
- App Store: 1 to 10 for each screen, at Apple's exact sizes, no transparency. The medium Dynamic Island iPhone
  and iPad 13" are required.
- App Store header (3840x1646) and search (3840x2560) art is rendered into `app_assets/screens_mockup/ios/{header,search}/` and uploaded
  by hand in App Store Connect.

## Version

- `version` in `pubspec.yaml`, nowhere else. The name (`1.0.2`) is above the one the App Store has published;
  the build number (`+4`) is above any uploaded to any store, TestFlight and closed testing included.

## Outside the files

A new permission, data that leaves the phone, or a new kind of content also changes the consoles' own forms
(Data safety, App Privacy, content rating): update [STORE_COMPLIANCE.md](STORE_COMPLIANCE.md) and tell the owner
which form to change.
