# Progress

## Done

- Audited the existing project and toolchain.
- Confirmed Flutter 3.47.5 / Dart 3.13.4 is installed through FVM.
- Recorded architecture, adaptive, privacy, and Quran-data guardrails.
- Created the implementation plan and decision log.
- Audited public Golden Quran feature categories and documented a differentiated
  delivery order.
- Added a local localization/directionality skill and RTL/LTR API guard test.
- Replaced broken `liquidify` with `liquid_glass_widgets`; the restrained glass
  system now covers application chrome on iOS and Android without a native fork.
- `mre_fields` is used for the search input. Its Android transitive Kotlin
  plugin warning is recorded for dependency monitoring.
- Created the Firebase project for MRE Quran, registered Android and iOS, and
  generated FlutterFire configuration.
- Integrated Firebase Crashlytics with an explicit, persisted, default-off
  Settings control. Firebase Analytics was not added.

- Shared UI system: tokens, harmonised themes, platform-native shell, draggable `AppSheet`,
  `AppCard`, `AppSelectField`, `AppSwitchTile`, optimistic settings,
  launch setting (last tab / Mushaf), Duas tab placeholder.
- Wrote `docs/UI_RULES.md`, `docs/UI_UX_PLAN.md`, and `docs/QURAN_SOURCES.md`.

- Quran index: Tanzil metadata bundled with a checked SHA-256, surah and juz index with search,
  reached from the Mushaf tab, with a saved reading position.
- Faster start-up and a repeatable performance scenario (`docs/PERFORMANCE.md`).
- Drafted font and layout permission requests (`docs/PERMISSION_REQUESTS.md`).

- Quran text logic: Tanzil Uthmani and Simple Clean bundled with checked SHA-256, parser with
  structure validation, verified loader off the main isolate, lookup by surah/ayah/page, and
  diacritic-free ayah search with ranking.

- Text re-downloaded with Tanzil's default options (pause marks, sajdah signs), basmala prefix
  separated without editing, and cross-checked against Quran.com: 6,236 of 6,236 identical.
- Quran search by surah name or number, by ayah reference, and by words without tashkeel, with
  an organised results screen.

- Mushaf tab is now the reader: right-to-left page turns, saved position, own bar with index
  (menu), search, and display options (text size, theme), immersive reading on tap, and golden
  tests for pages 1, 2, 42, and 604 in light and dark.

- Hizb and rub' shown on pages; ayah long-press actions (copy with reference, bookmark); bookmarks
  list; two-page spread on wide windows.

- Printed Mushaf: exact ayah selection on every edition (ayah markers on the Sakina pages, glyph database on
  Quran.com), a splash on the tapped ayah, pages spread over the screen, and offline packs downloaded in the
  background with a notification (`docs/QURAN_SOURCES.md`, section 12).

- Adhkar: data-driven collections (manifest + checked files), per-dhikr counter with light and firm
  haptics, evidence sheet, groups, prayer windows, daily reminders (`docs/ADHKAR_SOURCES.md`). Smart back
  (other tab → Mushaf → close warning), keyboard-aware `AppSheet`, new expanding Android tab bar.

- Adhkar, complete: every Hisn chapter that can be proved (92 duas in 57 chapters, plus sleep, waking, after prayer,
  morning, evening), nine groups, favourites under "suggested now", search by name first then by words, group pages,
  and after-prayer reminders with prayer times worked out on the device (`docs/ADHKAR_SOURCES.md`,
  `docs/STORE_COMPLIANCE.md`).

- Prayer times page (`lib/features/prayer`): today's times, next prayer with a countdown, an alert per prayer, the
  calculation method chosen from the place, a vibration class with a Settings switch, and shared notification and clock code
  in `lib/core`. The adhan recording waits for a licensed file (`docs/PERMISSION_REQUESTS.md`).

- Adhkar steps in a bottom sheet with auto-advance, formulas on their own lines above the ayahs, and "after Maghrib only"
  notes on a dhikr.

## In progress

- Foundation migration: localization, typed routing, Riverpod, adaptive shell,
  and Liquid Glass integration assessment.

## Open checks (need a device or Windows)

Code for these is in; only a real device can prove it. Moved here from URGENT.md (2026-11-30).

- **Windows builds:** `.gitattributes` keeps checksummed files byte for byte. On the Windows machine, re-checkout once
  from Git Bash with the work in `assets` committed: `rm -r assets && git checkout -- assets`, then
  `git ls-files --eol assets | grep "i/lf.*w/crlf"` must print nothing. Then run the full `flutter test` there: only
  the Mushaf goldens (drawn on macOS) may fail.
- **iPhone, Qibla:** heading within about 5° of Apple Compass (true north on) in 4 directions; a full 360° turn; the
  calibration screen appears until Core Motion is calibrated; sensors stop when leaving the page; no crash, prompt or
  privacy warning from `NSMotionUsageDescription`; the loading bar in the glass app bar and the dial's bounce (none
  with Reduce Motion); the level bubble moves toward the raised edge; review the Arabic `qibla*` strings.
- **iPad and Android tablet:** heading and bubble right in all four orientations, 180° included; iPadOS 15 if one is
  at hand.
- **Android phone, Qibla:** heading near Google Maps' compass in 4 directions; "facing the Qibla" never shown while
  tilted; a phone without a magnetometer says so, with no bubble.
- **Mushaf, both:** the printed page's header (surah, hizb with ۞, juz) and footer (number, arrows) with the bars away,
  printed and typeset, on a small screen (SE / 360 dp, 1.3× text: «سورة المرسلات» whole on pages 580/581), on an iPad
  spread (the ۞ in the outer margin beside its line) and sideways: no clipping or notch overlap, a printed page that
  scrolled before now fitted, the arrows drawn (the tests have no icon font), ¾ drawn by the system font beside Amiri,
  taps open the index at the surah, juz and hizb; turning the Mushaf sideways, opening the Qibla (held upright),
  coming back (sideways again), leaving the Mushaf (the app's own orientations).
- **Alarms (Android):** an overnight restart before the first unlock still plays Fajr; exact alarms revoked on
  Android 12+ (the inexact twin takes over); headphones or a car connecting during the adhan; widget refresh.

## Later

- **Qibla:** warn of magnetic interference by comparing the field's strength with the model's (needs `CompassSource`
  to pass the strength, and tuning on devices); read Android's heading from the rotation-vector sensor with its
  calibration state; update the WMM coefficients from NOAA before 2030 (WMM2025 is valid to the end of 2029).

## Blocked

- Exact Mushaf renderer: matching QCF font/page-map source and redistribution
  terms are not yet verified.
- Image mode: image source, licence, format, and size are intentionally unknown.

## Measurements

- Baseline release size: pending first `appbundle --analyze-size` run.
- Coverage: pending foundation migration.
- Profile frame times: pending a device or simulator run.
- Firebase verification: `fvm flutter analyze` clean; `fvm flutter test` passed
  9 tests; iOS simulator and Android debug app bundle built with Firebase SDKs.
- Android build warning: `firebase_core`, `firebase_crashlytics`, and
  `mre_fields` transitively apply the legacy Kotlin Gradle Plugin. Track their
  releases before Flutter makes built-in Kotlin mandatory.
- Qibla compass (`/qibla`, opened from Prayer times): bearing and heading maths unit-tested; widget tests cover Arabic RTL,
  English dark, large text, compact/medium/expanded, no sensor, and the aligned tick. Seen working on the Android emulator
  (virtual sensors); a real-device check of the live needle and of iOS is still to do. The dial's level (D-076): tilt maths
  unit-tested (each edge raised, upright, face down, the line and its slack, smoothing); widget tests cover level, tilted,
  the gated "facing the Qibla", no tilt readings, no sensor, and the bubble's side in both text directions. The bubble's
  direction on a real phone, Android and iOS, is still to check. True north (D-078): the magnetic model gives all 112 of
  NOAA's test values and its table has the published file's checksum; the declination is unit-tested east and west, at the
  saved place and date; widget tests cover the heading from true north in Cairo and the no-sensor note's compass bearing.
  Not seen on a phone yet; on iOS the magnetometer `sensors_plus` reads is uncalibrated, which a real iPhone has to judge.
  Trust (D-079): the page holds a phone's screen upright through `OrientationHolds`, shared with the reader (unit and
  widget tests, with the reader's hold given back on leaving); on a tablet, and next to a magnetic pole, it says the dial
  cannot be trusted and withholds "facing the Qibla"; the heading takes the level's steadied gravity. A tablet still needs
  the display's rotation from native code to be right.
- UI audit: shared row, header, tag, notice and group widgets in `lib/core/widgets`; Settings regrouped; the vibration switch
  is disabled with a reason when the device has no vibrator.

