# Decisions

## D-001: Use the existing project identity

- **Decision:** Keep `MRE Quran` and `net.mrecode.mreQuran`.
- **Alternatives:** Rename the application or recreate the project.
- **Reason:** The application already exists and the request did not provide a
  replacement identity.

## D-002: Latest stable Flutter, no version manager

- **Decision:** Use the latest stable Flutter on the PATH (3.50.0, Dart 3.14.0 at the time of writing), with
  plain `flutter` commands. No FVM: the owner keeps the machine on the latest stable.

## D-003: Adapt by constraints

- **Decision:** Use compact, medium, and expanded window widths instead of
  device detection.
- **Alternatives:** Branch by iPhone, iPad, Android foldable, or orientation.
- **Reason:** This preserves state through iPhone Duo and foldable resizing and
  also works in split view and desktop windows.

## D-004: Glass is chrome, never Quran content

- **Decision:** Limit translucent Liquid Glass surfaces to navigation, sheets,
  and controls.
- **Alternatives:** Blur the Mushaf page or use a full-screen glass effect.
- **Reason:** The reader needs stable contrast, lower GPU cost, and reverence.

## D-005: Firebase Crashlytics is on by default, with an opt-out

- **Decision (revised 2026-11-17, by the project owner):** Crash reports are collected from the first
  launch, without asking first, so problems on real devices are seen. The settings keep a switch to
  turn them off; the app applies it at every start. Debug builds never report. Collection is enabled
  natively (`firebase_crashlytics_collection_enabled`, `FirebaseCrashlyticsCollectionEnabled`) so a
  crash before Dart starts is reported too. The Crashlytics Gradle plugin uploads the R8 mapping of
  release builds. Do not add Analytics.
- **Was:** opt-in, off by default (decided before the first release).
- **Reason:** The owner needs crash data to fix problems before and after release. The privacy policy,
  the Data safety answers and the App Privacy answers say what a report holds.
- **Release builds:** they are obfuscated (`--obfuscate --split-debug-info=build/symbols`); upload the
  symbols after each build or the stack traces stay unreadable. `tool/upload_dart_symbols.sh` does it: the
  Dart symbols on Android, the archive's dSYMs on iOS. The release workflows (GitHub and Codemagic) run it, and
  `tool/build_android_release.sh` builds and uploads in one step.
- **Breadcrumbs:** every `AppLogger.debug` line also goes to Crashlytics' log (`AppLogger.attach`), so a report
  carries the steps before it; the lines name kinds of failures and steps, never what the person read or where
  they are. An error the app recovered from is reported, not fatal, with its stack (`AppLogger.recovered`).

## D-006: Do not bundle QCF assets yet

- **Decision:** Wait for a verified KFGQPC font source and its redistribution
  terms before committing fonts or page maps.
- **Alternatives:** Repackage a third-party mirror or use a generic Arabic font.
- **Reason:** Exact Madinah layout and Quran integrity cannot be claimed without
  a verified matching source.

## D-007: iOS minimum deployment target is 16.0

- **Decision:** Raise the iOS target from 15.0 to 16.0.
- **Alternatives:** Keep iOS 15 support.
- **Reason:** The product targets modern iPhone layouts and benefits from a
  single, current baseline. The shader glass implementation itself has no
  native iOS plugin requirement.

## D-008: Use typed Flutter ARB localization

- **Decision:** Keep Flutter's generated ARB localization instead of copying
  Ledger's hand-written string-map engine.
- **Alternatives:** A key-value map with `.tr()` and static current-locale state.
- **Reason:** ARB gives compile-time typed strings, ICU plural/select support,
  reactive rebuilds, and normal Flutter/Shorebird patch compatibility. Ledger's
  useful practices remain: a supported-locale catalog, stored language choice,
  and context-based reactive access.

## D-009: Directional APIs are mandatory

- **Decision:** Use `start` and `end` APIs for all locale-relative layout.
- **Alternatives:** Physical `left`, `right`, `fromLTRB`, and `Alignment.*Left`.
- **Reason:** Arabic RTL and English LTR must mirror without special branches.

## D-010: MRE Quran is the product identity

- **Decision:** Keep `MRE Quran` as the only product/app identity.
- **Alternatives:** Reuse a competitor's product name.
- **Reason:** Golden Quran is a competitor researched only for public feature
  planning; it is not this application's name, assets, or branding.

## D-011: Use `liquid_glass_widgets` for restrained cross-platform glass

- **Decision:** Replace `liquidify` with `liquid_glass_widgets` and apply it to
  application chrome only.
- **Alternatives:** Keep an unmaintained native-plugin fork, or apply blur over
  every screen.
- **Reason:** `liquidify 0.1.1` fails to compile under Xcode 26.6. The selected
  package is pure Flutter/shader based, works on both target platforms, and its
  standard-quality mode honors accessibility settings. Quran page content stays
  opaque for legibility, reverence, and predictable performance.

## D-012: Native chrome per platform

- **Decision:** iOS/macOS use liquid glass chrome. Android uses stock Material 3.
  The platform comes from `Theme.of(context).platform`.
- **Reason:** Each platform should feel native. `device_preview` 3.0.0 was tried in debug
  and removed: it does not build on Flutter 3.47 (`PlatformDispatcher.resetInternalState`
  is unimplemented) and upstream has no fix. Check each platform on a simulator or device.

## D-013: Shared draggable sheet and optimistic settings

- **Decision:** All bottom sheets use `AppSheet` (`DraggableScrollableSheet`): translucent
  blurred surface on iOS, Material 3 container on Android. Settings changes apply
  immediately and persist in the background with rollback on failure.
- **Alternatives:** `GlassModalSheet` (rendered a clipped artifact inside a scaled
  preview and is not draggable by content); awaiting storage before applying (delayed
  theme changes and flashed a spinner).
- **Reason:** One predictable, draggable sheet on both platforms; theme and locale
  switches feel instant.

## D-014: Bundle Tanzil text and keep two search keys per ayah

- **Decision:** Bundle Tanzil Uthmani and Simple Clean (`txt-2`, v1.1) unmodified. Display uses Uthmani. Search
  folds both texts and matches either spelling.
- **Alternatives:** Derive the plain text from Uthmani in code; search only the Simple Clean text.
- **Reason:** Both files have a clear CC BY 3.0 licence and cost about half a megabyte compressed. Folding
  Uthmani alone cannot recover imlaei spellings (dagger alef against full alef), and folding only the plain
  text misses a query copied from the Mushaf. Each file keeps its own checksum and is never edited.

## D-015: Provisional Mushaf with Amiri Quran

- **Decision:** The Mushaf tab shows the pages now, drawn with Amiri Quran (SIL OFL 1.1). Each page holds the
  ayahs that start on that Madinah page, auto-fits its text to the frame, and shows a surah banner (name,
  order, ayah count, Meccan or Medinan), the basmala, ayah markers, and a page medallion. Ornaments are
  drawn in code, not images.
- **Alternatives:** Wait for the KFGQPC fonts and line layout; bundle per-page fonts without permission.
- **Reason:** The text and page starts are verified and licensed, and an open Quran font needs no
  permission. Lines are not yet the printed lines; that waits for the layout data.

## D-016: Adhkar are data, evidence is mandatory

- **Decision:** Collections are declared in `assets/adhkar/manifest.json`; entry files are checked by SHA-256 and a
  test fails when an entry has no source. Titles live in the manifest (like surah names), not in ARB.
  Quran dhikr store only ayah references; the text comes from the verified Tanzil file.
- **Alternatives:** One Dart enum per collection with ARB titles (every new list needs code); copying an
  unlicensed full Hisn al-Muslim JSON; typing the adhkar by hand.
- **Reason:** Changing content is a data edit. Religious text is either copied unmodified from a licensed
  source or cut from the hadith itself by a tool that fails when a reference does not hold.

## D-017: Back never closes the app by accident

- **Decision:** Pushed routes and sheets pop normally. At the shell: immersive reading restores its controls,
  any other tab returns to the Mushaf, and back on the Mushaf asks before closing (`AppConfirmSheet`).
- **Alternatives:** Double-back-to-exit toast; letting back leave the app from any tab.
- **Reason:** One stray back press should never lose a reading session; the warning appears only at the root.

## D-018: Sheets sit above the keyboard; Android tab bar expands the selected item

- **Decision:** `AppSheet` lifts itself by the keyboard height, limits its height to the room left, and keeps drag to
  dismiss. The Android tab bar is a floating pill where the selected destination grows into a labelled chip
  (`ExpandingNavBar`); iOS keeps the liquid glass tab bar.
- **Reason:** A sheet under the keyboard hid its own button; the old bar looked like stock Material.

## D-019: All of Hisn al-Muslim that can be checked, no more

- **Decision:** The remaining Hisn chapters are built by `tool/build_hisn.py` from the Arabic hadith editions: a dua is kept only
  when its words are found in a hadith (97% match, 85% of the entry) and the hadith has an acceptable grading. The
  words shown come from the hadith. About two thirds of the book's entries pass; the rest are listed, not shown.
- **Alternatives:** Copy the dataset's text (no licence, no evidence per entry); keep every entry with a note that it is unchecked.
- **Reason:** The tab promises evidence for every dhikr. A smaller list that can be proved is better than a complete one that cannot.

## D-020: After-prayer reminders use prayer times worked out on the device

- **Decision:** `adhan` computes the five times from a foreground location chosen by the person; Android offers precise or approximate access. The stored coordinates are rounded to four decimal places. A map-selected place stays fixed, while a device-selected place may refresh quietly when already allowed. No location permission is requested at launch.
- **Alternatives:** A fixed daily time (wrong as the day moves); a server or API for times (sends the location away);
  background location (store review and battery cost).
- **Reason:** Prayer times are calculated locally, while a more precise foreground fix or a manually selected place can avoid an incorrect nearby village. The map uses Google Maps and the internet.

## D-021: Vibration goes through one class, with a switch

- **Decision:** `Haptics` (`lib/core/haptics`) has static `select`, `tick`, `step`, `celebrate`. On Android it drives the
  vibrator directly with a short, strong pulse (the `vibration` plugin) and falls back to `HapticFeedback`; iOS uses the
  system haptics. A Settings switch sets `Haptics.enabled`. Feedback fires when the finger lands, before anything is saved.
- **Alternatives:** `HapticFeedback` at each call site.
- **Reason:** `HapticFeedback` is silent on many phones when "touch feedback" is off in their settings, which is why
  nothing was felt on a real device. One class keeps the patterns and the switch in one place.

## D-022: Prayer time alerts use the notification sound until an adhan recording is licensed

- **Decision:** The alert at each prayer is a high-importance notification on its own channel. It uses the phone's sound.
  No adhan recording is bundled: none was found with a clear licence, and `AGENTS.md` forbids audio without source,
  licence, checksum, and attribution. The channel is separate so a recording can be added later without touching the rest.
- **Alternatives:** Bundle a recording from a site with unclear terms; a download pack from a third party.
- **Reason:** A recording needs the reciter's and the recordist's permission, not only a file licence. A request is drafted
  in `docs/PERMISSION_REQUESTS.md`. iOS notification sounds are limited to 30 seconds, so the recording must be a short clip
  (kept in `Library/Sounds`, copied from a Flutter asset at start, so the Xcode project need not change); on Android it goes in `res/raw`.

## D-023: The notification scheduler, the payloads, and the clock are shared

- **Decision:** `lib/core/notifications` (scheduler, its provider, payloads) and `lib/core/time` (the ticking clock) serve
  both the adhkar and the prayer features.
- **Reason:** Two features used them; one should not import the other.

## D-024: A list opens as steps in a bottom sheet

- **Decision:** `AdhkarSteps` shows one dhikr per step, moves on when the count is done, and ends with the next list. The old
  page stays as "show as a list" and as the place a deep link can land. Both count through `countDhikr`.
- **Alternatives:** Only a long list of cards (the person scrolls to find where they are); a full-screen pager.
- **Reason:** One thing to read and one big button to press, with the list one tap away. The sheet keeps the tab underneath.

## D-025: A Qibla compass instead of a map

- **Decision:** `/qibla` shows a compass card drawn on the phone: the bearing comes from the `adhan` package and the heading
  from the accelerometer and magnetometer (`sensors_plus`), tilt-compensated and smoothed in `HeadingFilter`. A Kaaba marker
  sits at the Qibla; the phone ticks once when it faces it. Without a sensor the card is fixed with north up and says so.
  Amended by D-078: the heading is counted from true north, as the bearing is.
- **Alternatives:** A map with tiles (needs the network and sends the person's place to a tile server; breaks the privacy
  promise and offline use); only a bearing number.
- **Reason:** It answers the same question, works offline, adds no permission, and keeps the location on the device.

## D-026: Shared row, header, tag, notice and group widgets

- **Decision:** `AppSectionHeader`, `AppTileCard`, `AppTag`, `AppNotice` and `AppGroupCard` in `lib/core/widgets` replace the
  per-screen copies in Settings, Adhkar and Prayer. `PrayerNoPlace` is shared by the prayer and Qibla pages.
- **Reason:** The same row, heading and message were written three or four times with small differences.


## D-027: Every sheet closes by pulling it down, from anywhere

- **Decision:** `AppSheet` draws its own handle only (the theme's `showDragHandle` drew a second one). A sheet
  sized to its content follows the finger down once its body is scrolled to the top and closes when let go a
  quarter of the way down or with a flick; a draggable sheet closes when its body lets it go below half the
  screen. `AppSheet.show(above:)` floats what the sheet acts on above it, outside it (the pressed ayah).
- **Reason:** A sheet whose body scrolled could only be closed from its handle.

## D-028: Ayahs are shared as a range that may cross surahs

- **Decision:** `AyahRange` (start and end `AyahRef`) replaces the one-surah span; `AyahOrder` numbers a
  reading's ayahs so a range is counted, stepped and cut per surah with that reading's own counts. Up to 50
  ayahs at once. The copied text puts each surah's ayahs in their own brackets with their reference. A long
  choice becomes several pictures of whole ayahs (about 650 letters each), all shared together. In the reader,
  "choose more ayahs" from an ayah's actions highlights a range that grows to each ayah tapped (or pressed),
  on any page, with a bar to copy or share it.
- **Alternatives:** Raise the old ten-ayah limit inside one surah; one tall picture.
- **Reason:** Passages often run across a surah's end (the end of Al-Baqarah into Al Imran). A picture taller
  than a phone screen is unreadable where it is sent.

## D-029: The adhan plays as announcement, adhan, dua; Fajr has its own adhan

- **Decision:** At prayer time Android plays, in order: the announcement of the prayer (when its recording
  exists), the chosen adhan (at Fajr the chosen Fajr adhan, with "الصلاة خير من النوم"), and the dua after the
  adhan; each can be turned off. A reminder comes 15 minutes before each alerting prayer (5 to 45, or off).
  The recordings are built by `tool/audio/build_adhan_audio.py` (cut, cleaned, -16 LUFS), bundled ones in
  `res/raw`, the rest served from the media repository's tag. See `docs/AUDIO_SOURCES.md`, which also lists
  the licences still to obtain.
- **Was:** One adhan for every prayer from Wikimedia Commons, too loud and with long silences.

## D-030: A month of adhan with one system alarm

- **Decision:** Android plans 30 days of prayers. The native scheduler keeps the list and arms only the next
  adhan; each one, when it fires, arms the one after it (and a restart arms the next). Notifications (the
  reminder before, the after-prayer adhkar, and the at-time alerts when the adhan does not play) are capped at
  the earliest 150. iOS plans 7 days and at most 48 notifications, inside its limit of 64.
- **Alternatives:** A background task (WorkManager, BGAppRefresh) that plans again daily: it needs the Dart
  engine and the adhan's method channel in the background, and iOS runs it when it chooses.
- **Reason:** The adhan must go on when the app is not opened for days, without nearing the alarm limit a
  phone sets an app.

## D-031: Shortcuts on the app's icon

- **Decision:** `quick_actions` (Flutter team) offers prayer times and adhan, Qibla, adhkar, and continue
  reading on a long press of the icon, named in the app's language and opened through the typed routes. Their
  icons are the app's own Material icons, drawn by `tool/app_icon/render_shortcut_icons_test.dart`.
  Which four, and in what order, is D-150.

## D-032: The launch screen goes the moment the first screen is ready

- **Decision:** Only the platform's own launch screen shows; Flutter draws no splash. Android and iOS keep
  their launch screen until Flutter sends its first frame, so `main` holds that frame back
  (`LaunchHold`, `deferFirstFrame`): the first screen is built, laid out and painted underneath, and
  `LaunchGate` lets the frame through as soon as the Quran text is read and the Mushaf page is drawn
  (`startupReadyProvider`). When a notification, widget or shortcut opens another screen over the Mushaf
  (`opensOnReaderProvider`), it waits only for the text. The hold has its own limit (`AppTokens.launchMost`,
  4 s, timed from the start of `main`, so the start-up services count against it, and not from a widget), so
  nothing that goes wrong while the app builds can keep the launch screen up. The pages around the first are
  prepared only after it, and the text's checksums are computed off the main thread.
- **Why not hold Android's launch screen natively** (`setKeepOnScreenCondition`): Flutter already delays
  Android's first draw until its own first frame, and holding the draw from both sides left the app stuck
  on its launch screen.
- **Measured** (emulator, profile build, cold start, before this change): ready at ~0.85 s after the process
  started.
- **The emblem keeps moving until the screen goes** (Android 12+, `splash_star.xml`): the contours draw once,
  then the emblem hops on a loop, so the launch screen is never still while the app is not ready. It stops
  when the first frame is shown; Android 12 and 13 also stop it after `windowSplashScreenAnimationDuration`,
  4.5 s (the hold's 4 s from `main` and the start before it), a moment when the emblem is at rest, so it
  stops without a jump. (It was 720 ms, which stopped the first hop as it began.) Older Android and iOS draw
  a still launch screen: iOS allows no animation in a launch storyboard.
- **Start-up must not end before `runApp`** (2026-11-19, found on a Xiaomi POCO X3 NFC, Android 12, from the
  hung process's own log): the launch screen waits for the first frame, so `main` ending early leaves it up for
  good, with no crash and no ANR. A launch opened from the adhan's notice stopped in `main` with
  `type 'Null' is not a subtype of type 'bool'` from Crashlytics (`setCrashlyticsCollectionEnabled`), which
  throws on the call itself, before it returns a future, while its native side has not reported yet. The call
  was an argument to `_optionalStartup`, so nothing caught it. Now `optionalStartup` takes the step as a
  function and catches it where it is called, `FirebaseCrashReporter`'s methods are `async` so a plugin that
  is not ready fails the future and never the caller, and `main` falls back to opening the app on its defaults
  if anything else before `runApp` throws (the failure is then rethrown, so it is reported). The same state still
  held the launch screen another way, closed in D-074.

## D-033: Vibration is for counting only

- **Decision:** The app vibrates when an adhkar, tasbih or dua count ticks, a dhikr is done, or a list is
  done; and once, as a sample, when vibration is switched on. Navigation, pickers, the reader, the page
  scrubber and the Qibla stay still. `Haptics.select` is gone. Reminders vibrate through their notification.

## D-034: A basmala goes with its surah's first ayah

- **Decision:** Choosing a surah's first ayah highlights its basmala too (on the printed page, a box over
  the basmala's line above the ayah, also tappable; on the typeset page, the basmala line), and copying or
  sharing from a first ayah puts the basmala on its own line before it. Not for Al-Fatiha (its basmala is
  its first ayah), At-Tawbah, or a reading whose text has no separate basmala (the Complex's other readings).
- **Replaced in part** by D-101: the basmala is no longer highlighted or pressed with its first ayah.

## D-035: Adhan downloads come from where each recording was found, until the media repository exists

- **Decision:** `tool/audio/build_adhan_audio.py --serve source` points each downloadable voice at its own
  file (archive.org, or GitHub at a pinned commit) with that file's SHA-256, so download and preview work
  now. `--serve media` switches to the cleaned files once the media repository is published. The dua after
  the adhan is in Sheikh Al-Shaarawy's voice by default, or Sheikh Mishary Alafasy's, both bundled and each
  heard on the Adhan page. The announcement choice appears only once its six recordings are bundled.

## D-036: The prayer card widget, and seconds by choice

- **Decision:** A 4×2 prayer card (Android) and medium card (iOS) in the app icon's navy and gold: the
  coming prayer, its time, the time left, the Hijri date, and the day's five prayers. The time left counts to
  the second only when the person turns it on in the settings (Android `Chronometer`, iOS
  `Text(_:style: .timer)`, both counted by the system without waking the app); the app's own countdown
  always shows seconds. The tasbih widget is two cells by one at the least.
- **Splash:** `windowSplashScreenAnimationDuration` is 4500 ms, the longest the launch screen stays, as
  Android 12 and 13 stop the emblem's animation after it (D-032).

## D-037: Al-Tafsir Al-Muyassar from an ayah's actions

- **Decision:** An ayah's actions offer its tafsir (Hafs only: the Muyassar explains the Hafs text). It is the
  `aya_tafseer` column of the Complex's file already bundled for the Mushaf script, read the first time it is
  asked for (checked against the file's SHA-256 on another isolate), never at start-up. The words are the
  source's; only the `<span class='aya'>` markup is taken out, and the Quran it quotes is set in the Mushaf
  script. The sheet shows the whole ayah above it, steps to the ayah before or after, and copies it with its
  reference (the source's ornate bracket glyphs become ﴿ ﴾ in the copy only).

## D-038: The sources and licences page

- **Decision:** The About page lists every source by kind (the Quran, the printed Mushaf and the readings,
  adhkar, recordings, prayer times, fonts and icons), each with where it comes from and its licence, and
  links to the libraries' licences. The adhan recordings are listed from the catalogue, so none is left out.

## D-039: On iOS the prayer alert rings with the adhan's opening

- **Decision:** iOS lets no app start a long sound by itself, and a background task cannot run at a set time
  or start audio (keeping the app alive with silent audio is rejected by App Review, guideline 2.5.4). So the
  alert at prayer time plays the first 29.5 seconds of the bundled adhan (the Fajr adhan at Fajr), copied at
  run time into `Library/Sounds` (no Xcode change), and is "Time Sensitive" so it comes through Focus
  (entitlement `com.apple.developer.usernotifications.time-sensitive`). The clips are iOS-only assets.
- **Not done:** Critical alerts (they would ring on silent) need Apple's approval, which is rarely given for
  this use. A chosen downloaded voice is not used on iOS: its sound would have to be converted on the phone.

## D-040: The tafsir for every reading

- **Decision:** Every reading offers Al-Tafsir Al-Muyassar. Shu'bah counts as Hafs. For Warsh, Qalun and Al-Duri,
  `tool/build_riwaya_tafsir_map.py` aligns each surah's ayahs with Hafs's by their words (letter skeletons,
  Gale-Church moves) and writes the ayahs whose Hafs ayah(s) differ in number (`<edition>_hafs.txt`,
  checked by SHA-256). An ayah that is only part of a Hafs ayah takes the Hafs ayah the one before it ended in.
  The sheet says "the tafsir of ayah N as Hafs numbers it" when it is another number.

## D-041: Hints at the right moment

- **Decision:** Four hints, each in a sheet, each at most once a run, with "don't remind me again" left
  clear: what permissions are asked for and why (before the first, once ever); try the adhan (once alerts are
  on); add the prayer card to the home screen (after the adhan was tried; Android asks the launcher, iOS says
  how; since D-202 it rests a week between showings); and, firmly, that the printed Mushaf needs the internet except for pages already opened (when a page
  is not on the device and the whole Mushaf is not downloaded), with a button to download the reading.

## D-042: The `global` branch

- **Decision:** The files the app downloads (cleaned adhan recordings) and the privacy policy live in the
  folder `mre_quran_global` beside the repository, pushed as the branch `global` of the repository
  `elshoram974/mre_quran_global` and published with GitHub Pages at
  `https://elshoram974.github.io/mre_quran_global/` (`AppConfig.mediaBase`). Every new media file goes there.
  Voices come from it, and from each recording's original when that fails. The policy is
  published from it with GitHub Pages. Its `LINKS.md` lists every address the app downloads from.
- **Splash:** "made by" over "MRECode" under the star, one picture (Marcellus and Cormorant Garamond
  Italic, OFL, drawn by `tool/app_icon/render_splash_brand_test.dart`): Android 12+ branding image, the launch
  window before Android 12 (`drawable/launch_compat.xml`) and the iOS storyboard.
- **Default adhan:** Nasser Al-Qatami (bundled); Mishary Alafasy's adhan is a download. Mishary's Fajr adhan
  stays the bundled Fajr default.
- **App facts:** names, version, and every outside address (media, privacy policy, WhatsApp, email) are in
  `lib/core/config/app_config.dart`.

## D-043: Every launch leaves a trace until it is on screen

- **Decision:** `StartupTrace` (`MainActivity.kt`/`StartupTrace.kt` on Android, `AppDelegate.swift` on iOS)
  notes each step of a launch: where it came from (the icon, a restore, or the intent's action and extra
  names; the launch option names on iOS), the engine, the activity or scene lifecycle, Dart's own steps
  (`dart:main`, any start-up service that timed out, `dart:runApp`, `release:ready` or `release:limit`), and
  the first frame on screen. Each step goes to the system log (logcat tag `MushafiStartup`; iOS subsystem
  `net.mrecode.mreQuran`, category `startup`) and is kept on the device until the first frame is shown.
  When a launch never got there, the next launch reports it through `AppLogger.launchStalled` as a
  non-fatal `LaunchStalled` carrying its steps, if it was a real stall (`isLaunchStallWorthReporting`): it
  ended while on the launch screen (a crash, or the system ending a launch that hung), or the person had it on
  the launch screen for twice the hold's limit (8 s) in all before leaving. Neither launch may be a debug
  build: the trace says ` debug` (Android: any debuggable build, so profile too), and a debug build reports
  nothing. Crashlytics' collection is set at every launch, so a new debug install reports nothing either.
- **Measured** (2026-11-25): a `LaunchStalled` from a debug run on iOS 27.2, `engine@2190 active@3813` and
  no Dart step, was a debug launch that never reached Dart's `main` (a debug build compiles its Dart as it
  runs, so it starts slowly, and the debugger ends it; opened from the icon without one, it cannot run its
  Dart at all), not a stall people would see; it is no longer reported. Its times count from
  `didFinishLaunching` (Android: `onCreate`), not from the tap.
- **Why:** a launch that stayed on the launch screen happened on a device and could not be reproduced on
  emulators; the trace says where it stopped the next time it happens.
- **Privacy:** step names, milliseconds, the OS version, whether the build is a debug one, and the intent's
  extra names only; reported only when crash reports are on, and never from debug builds.

## D-044: Widget previews are drawn in the app, and the widgets have a language of their own

- **Decision:** The widgets page draws each widget's preview with Flutter (`HomeWidgetPreview`), from the
  colours of the Android resources (`WidgetPalette`) and the arrangement of their layouts, at the widget's
  default size, with today's real times when a place is saved (the sample day otherwise). The pictures in
  `res/drawable-*nodpi` stay only as the launcher picker's own `previewImage` (redrawn by
  `tool/capture_widget_previews.sh`); Flutter no longer bundles them. The widgets speak the language chosen for
  them (`AppSettings.widgetLocaleCode`: the app's own, Arabic or English): their words, dates, clock and
  direction, set when the app sends them their data (`PrayerWidgetSyncScope`).
- **The prayer card is two launcher rows tall** (it was three, which left it empty in the middle). Under 150dp
  it shows the coming prayer and the next three prayers in one row; from 150dp, the whole day.
- **Padding follows the size**, like the text: every prayer widget scales its padding with `WidgetScale`.
- **Not decided yet:** the native text that is not sent from the app (the widget's name, the empty-state line)
  still follows the phone's language.

## D-045: Weekly reminders come from a JSON file, and the widgets page is a list of sections

- **Decision:** Reminders that repeat on a weekday are listed in `assets/reminders/weekly.json` (schema 1: `id`,
  `weekday` 1–7 from Monday, `time`, Arabic and English title and body, an optional `surah` to open). Adding one
  needs no code: `WeeklyRemindersNotifier` schedules each with `DateTimeComponents.dayOfWeekAndTime`, remembers
  whether the person turned it on and at what time, and a tap opens the surah. The first entry is Friday's
  Surat Al-Kahf (`friday_kahf`, 09:00). An entry that does not parse is skipped, never fatal.
- **The widgets page** keeps the settings for every widget (colours, language) at the top, then one section per
  widget that opens to its preview and the settings that belong to it alone (today only the prayer schedule's).
  Each header says what the widget is and has its own *Add* button.

## D-046: Share pictures hold more ayahs, and the person chooses how many pictures

- **Decision:** On the share card the ayahs of a surah flow as one justified paragraph, as on a Mushaf page, each
  number tied to its ayah with a no-break space (a line never ends on an ayah and starts the next with its
  number). A single short line is centred. Left automatic, a picture holds up to
  `AyahShareText.lettersPerPicture` (1400) letters, tashkeel counted; the person can instead set the number of
  pictures (1 to `maxPictures`, never more than the ayahs), and the letters are shared between them as evenly as
  whole ayahs allow. The *Automatic* chip hands the choice back.
- The surah banner leaves more room above and below the name, so its caption never touches the plaque's line.

## D-047: The app opens on the Mushaf, important notices are red, and every ayah is in the Quran's font

- **Decision:** `StartupBehavior.reader` is the default: the app opens on the Mushaf until the person chooses
  *last tab* in Settings. The stored key is `settings.startup_behavior`, so a choice saved before this default
  existed does not keep an old default alive.
- **Important notices** (`AppNotice(important: true)`) are red, on a tinted box with the action inside it: a
  setting the alerts depend on (exact alarms, for the prayer alerts and the adhan) must be seen as the page opens.
  Plain hints stay muted; errors stay red without the box.
- **Every ayah in the app is drawn in the Quran's own font** (`appQuranFont`): the Mushaf script
  (`QuranText.mushaf`, KFGQPC Hafs) with its font, in the reader, the share card, the tafsir, the search and
  bookmark results and the Quran dhikr of the adhkar. The Tanzil Uthmani text stays for copying and sharing as
  text, and the plain words of the duas stay in the app's Quran font (Amiri).
- **The map page** shows what to do, the place chosen (named when its name is found) and what the map needs, with
  a labelled *Use my current location* button; the pin is red with its tip marked; a search that finds several
  places lists them by name.

## D-048: Pinching resizes the text of the adhkar and of the typeset Mushaf, and nothing else

- **Decision:** Two fingers change a text size only where there is text to read: the words of the adhkar
  (`AdhkarPinch`, kept as `AppSettings.adhkarFontScale`) and the typeset Mushaf's text
  (`AppSettings.readerFontScale`). The app-wide text scaler is gone, so a pinch changes nothing on the settings, the
  prayer page, the bookmarks, or the map (which keeps its own zoom). A printed page cannot be enlarged: a pinch there
  only suggests turning the phone (`PinchOut`).
- **How:** `PinchZoom` magnifies nothing. While the fingers move it hands the size they have reached, in steps of
  0.02, to its owner, which sets its text at that size at once; on release it hands the final size to keep, once. A
  pinch counts from the size it began at, so an owner that shows the size as it changes does not compound it.

## D-049: The alerts and the Friday reminder are on until the person turns them off

- **Decision:** The alerts are offered by the prayer times page, where they are, and nowhere else. When the location
  is given there, what will be asked is said first, then the alert at each of the five prayers comes on and the
  notification permission is asked for. A place given from the qibla, the mosques, the calendar or the map asks
  nothing about notifications: the prayer times page offers the alerts the next time it is shown, once, and asks only
  if the person accepts. If it is refused the alerts stay off and nothing asks again; a person who turned them off
  keeps them off when the place changes. Nothing is asked at launch.
- **Weekly reminders** (`assets/reminders/weekly.json`) take `"enabled": true` to be on until the person turns them
  off (the Friday Surat Al-Kahf reminder does); without it they are off until turned on. A reminder that is on is
  scheduled when the app starts, without asking. Opening a page asks for nothing (D-145).

## D-050: The prayer page is a tab, and the settings are a list of pages

- **Decision:** The bar has five tabs: Mushaf, Adhkar, **Adhan** (the prayer times, their alerts, the qibla and the
  adhan's voice), Bookmarks, Settings. Everything that used to push the prayer page now switches to the tab, so
  there is one prayer page and no copy over another screen.
- **The settings** are a list of what can be set (`SettingsPage`): *Appearance* (colours, language, digits, motion),
  *Reading* (what opens first, the reader's mode, layout, frame, page turn), *Offline Mushaf*, *Alerts and
  vibration* (the prayer times, the adhan, the reminders, vibration), *Widgets* (which also holds the seconds on the
  prayer widgets), *Privacy*, and, under *Contact us*, WhatsApp, e-mail and *About*. Each opens a page of its own, at
  `/settings/<name>`, so no page is long.

## D-051: The adhkar's text size, the view settings, the app's identity, and the app's links

- **Text size:** `AppSettings.adhkarFontScale` sizes the adhkar's words, their heading, and the evidence sheet;
  `readerFontScale` sizes the typeset Mushaf. Both are set by a slider on the *Display* settings page (and the
  Mushaf's by the one in its display options), or by two fingers on the text (D-048).
- **The settings** are one entry for everything about the view (*Display*: colours, language and digits, the two text
  sizes, what opens first, how the Mushaf is shown, motion and vibration) and one entry for each other thing: the
  adhan, the reminders, the offline Mushaf, the widgets, privacy. Adhan and reminders open straight onto their own
  page and sheet.
- **Identity:** `AppSnackBar` (the app's mark, the accent's edge), `AppBrand` (the mark and the name) on the
  confirmation and hint sheets, and one set of paper, edge and corners for dialogs, the time picker, menus and
  tooltips in `AppTheme`. `AppMark` draws the launch screen's star.
- **The app's links:** `AppConfig.googlePlayUrl`, `appStoreUrl` and `appGalleryUrl`, each the app's page in that
  store. `StoreLink.available` keeps the ones that are real web addresses. Shared ayahs (as text or beside pictures)
  end with the app's name and one line per store, each line from the right; copying takes the ayahs alone. A
  *Share the app* tile in the settings sends the same lines, and is not there while no store has the app.

## D-052: The start-up location read is silent

- **Decision:** At each start the app may refresh a device-selected place, but only when the permission is already
  given **and location is switched on** (`LocationSource.quiet`). With location off it reads nothing.
- **Reason:** Asking Android's fused provider for a fix while location is off makes Google Play services show its own
  "turn on location" dialog over whatever the person is doing (reading, or looking at the prayer times). D-020's
  "no location permission at launch" now covers that dialog too. The explicit paths (*Use my location*, the map's
  button) already check first and say what to do in the app's own words.

## D-053: A downloaded Mushaf is unpacked without the settings, and offline the reader turns to text for real

- **Unpacking:** The system downloader finishes the offline Mushaf even when the app is closed, and its notice then
  says it works offline. Nothing unpacked the archives until the *Offline Mushaf* page was opened, so the reader
  went to the network for pages already on the phone and said there was no internet. Now the reader unpacks a
  waiting download once its first page is drawn (`waitingPackProvider`), the store unpacks it before it would
  download a page (`SvgPageStore._ensure`), and the pack shows as being made ready, never as missing, while it is.
- **Offline:** When a printed page of Hafs cannot be had because the server cannot be reached (`isUnreachable`), the
  whole reader switches to the typeset text, saved in the settings with `AppSettings.textUntilOnline`, and a snack
  bar says why. The settings say it too. The reader keeps trying a page that is not on the phone (on a page turn,
  when the app comes back, every 30 seconds) and returns to the printed Mushaf, with a snack bar, as soon as one
  downloads, or at once when every page is on the phone. The person choosing a mode
  (`SettingsNotifier.chooseReaderMode`) ends it. A page out of sight never switches the reader. Another reading has
  no text of its own, so it stays printed and says why on the page. A slow page (30 seconds) still shows its text
  in place, as before; a server that answers with an error is not "offline".
- **Was:** Text stood in for the one page while the settings still said *Printed Mushaf*.

## D-054: The adhan is an alarm clock, a late one still shows, and battery saving is named

- **Decision:** With exact alarms allowed, each adhan is armed with `AlarmManager.setAlarmClock` (D-030's one alarm at a
  time is unchanged). The system keeps an alarm clock to the minute through Doze, app standby buckets and battery
  saving, lets it start the adhan's service from the background, and shows the next one with the alarm icon; a tap
  on it opens the prayer times.
- **Late delivery:** The receiver used to drop an alarm the system handed over after its minute, silently, and the
  plain at-time notification is not scheduled when the adhan takes the prayer. Now an alarm up to 3 minutes late
  still plays; up to an hour late, the prayer's notice shows without sound; later than that (a clock moved on) it is
  dropped.
- **Battery:** While the adhan is on and the phone optimises or restricts the app's battery use, the Adhan page and the
  prayer alerts show a red notice with a button to the app's system settings, where *Battery* is set to
  *Unrestricted* (some phones: *No restrictions*, *Auto-start*). It is checked again when the app comes back. No
  permission is declared for it; `REQUEST_IGNORE_BATTERY_OPTIMIZATIONS` (a one-tap system dialog) is restricted by
  Google Play and is not used.
- **Exact alarms:** The Adhan page now says that without them the adhan does not play at all, only a plain
  notification, rather than that it may come a few minutes late.

## D-055: The timetable widget's countdown has room of its own, and its date has no year

- **Decision:** The coming prayer's countdown sits 2dp above its name and time (`schedule_countdown_gap`) with its
  font's own padding, instead of being tucked 2dp into them. A phone's own font can draw taller than its line; with
  the tuck, the countdown and the time ran into each other. The timetable needs 6dp more for it (`COUNTDOWN`).
- **The date** on the widgets is weekday, day and month (`DateFormat.MMMEd`); the year made it run past the narrow
  timetable ("…٢٠"), and the Hijri line under it carries its own year.
- **The header** of the timetable is set apart from the times: 3dp between the date and the Hijri date, then a
  faint gold hairline (`widget_divider`) 8dp under them, and 12dp above and below the content. The sides keep their
  room (12dp, and 10dp to the text); nothing was widened.
- **The prayer card** on a launcher whose cells are tall used to open an empty band under the coming prayer: its
  content is made for about 210 by 150dp. On Android 12 and later its rows of times now take 90% of the height left
  over once the top has its room (`cardRows`), so it fills its cell as its preview shows; earlier versions cannot change a view's height and
  keep the band. The widgets' picker previews are drawn again from the layouts.

## D-056: The reminder before a prayer counts down to the adhan

- **Decision:** On Android the reminder before a prayer (D-029) is a notification of the app's own
  (`PrayerSoonNotice`), not one of the plugin's: its content area shows the prayer's name, *Left until the adhan ·
  4:56 pm*, and the time left as a large countdown to the second. The countdown is a `Chronometer` in a
  `RemoteViews` layout (`prayer_soon_notice.xml`), which the system redraws every second itself, so the app does not
  run, wake or hold a service while it counts. Text that changed every minute would need the app awake every minute,
  which battery saving holds back, so none is used. The notice stays until the adhan and then goes by itself
  (`timeoutAfter`), and has a *Remove* button that takes it away at once without opening the app and a settings
  button. It follows the app's language and direction, not the phone's (`rtl`, as the widgets do). It is on until the
  person turns it off under the reminder on the prayer times page (`PrayerSettings.beforeCountdown`); off, it is a
  normal notification whose words say how many minutes are left.
- **Scheduling:** `PrayerSoonScheduler` keeps the list and arms only the next alarm, as the adhan's scheduler does
  (D-029), and arms again after a restart (`PrayerSoonReceiver`). The channel is the same `prayer_soon` the reminder
  always had, so the person's choices for it stay. Dart reaches it through `PrayerSoonPlatform`.
- **iOS** has no countdown in a notification; there the reminder still says how many minutes are left.

## D-057: Reminders of the sunnah fasts

- **Decision:** The reminders sheet has *Sunnah fasts*: Mondays and Thursdays, the white days (13th to 15th), the Day
  of Arafah, Tasu'a and Ashura, and six days of Shawwal, each with its own switch and the day it comes next. One
  notification comes the evening before (9 pm, the person may move it), naming every reason the day is a fast. All
  are on until the person turns them off, as D-049's alerts are. A tap opens the prayer times (Fajr and Maghrib).
- **Dates:** Hijri dates are Umm al-Qura's (`HijriDate`), which can be a day off the local moon sighting. So no
  reminder falls on a day that could locally be a day when fasting is not allowed: none in Ramadan, on the 1st or 2nd
  of Shawwal, or from the 10th to the 14th of Dhu al-Hijjah. The six of Shawwal are reminded of for the 3rd, and the
  white days are not reminded of in Dhu al-Hijjah. The sheet says so.
- **Planning:** Each run plans afresh (`FastingPlan`, ids from 7003001): Android 60 days ahead; iOS 21 days and at most
  8 notifications, within its 64 pending with the prayer alerts.

## D-058: Every notification has a Settings button

- **Decision:** Each reminder carries a *Settings* button (`settingsLabel`): the adhkar, weekly, after-prayer and
  fasting reminders open the reminders sheet over the Settings tab (`ReminderPayload.remindersSettings`); the
  reminder before a prayer and the prayer-time notice open the prayer times, where their alerts are chosen
  (`prayerSettings`); the adhan's own notice, beside *Stop*, opens the Adhan settings (`adhanSettings`) while the
  adhan plays on. On Android the button opens the app (`showsUserInterface`); on iOS it is a category action, named
  once at start-up in the app's language then, so a language change shows on it from the next launch.

## D-059: The reader says exactly why it changed, and another reading can be read as text

- **Messages:** Switching to text offline says there is no internet and the page is not on the phone. Coming back
  says "the internet is back" only when a page was downloaded; when every page of the reading is on the phone (a
  reading downloaded whole, or a download unpacked meanwhile) it says that instead, internet or not. A page that
  is only slow says it is slow; one the server failed says it could not be loaded, and, without text to stand in,
  to try again in a moment rather than to check the connection.
- **Another reading:** Its page that cannot be had offers *Read the typeset text (Hafs)*. Offline, the reader shows
  the text until the printed reading can be had again, and says so naming the reading; when the server failed, the
  text is the person's own choice and stays. Its *Download the whole reading* button opens the Offline Mushaf page
  itself.

## D-060: A failed printed page is retried by hand, afresh; offline, other readings are offered

- **Retry:** Riverpod's own retry is off for the printed pages (`retry: (_, _) => null`): it downloaded a failed page
  again and again offline, and kept showing the failure while it did. The page's *Retry* button builds the page
  view afresh (`_SlowGate` keys it by a generation), so nothing the failed view held is used again, and the page
  shows as loading, not as failed, until it is had or fails anew. A provider no longer uses its `ref` after a wait
  without checking `ref.mounted`.
- **A blank page:** a person tapping *Retry* got a grey page: building the view threw "called
  ProviderSubscription.read on a subscription that was closed", and every rebuild of that view threw it again, on
  a downloaded reading too, until the app was opened again. It could not be made to happen in a test (five
  setups). Should it happen, the page's providers (`svgPageProvider`, `svgPageStoreProvider`,
  `printedEditionProvider`) are made anew, as a new start would, and the view built afresh: twice at most in five
  seconds, then an error whose *Retry* does the same. The error is reported whole, not fatal, and printed with its
  stack outside release builds.
- **Its cause (found 2026-12-01):** `RecentPages` kept a page's `keepAlive` release after that page's provider was
  made anew or let go (a change of mode or reading, a retry). Called later (the page held again, or pushed out of
  the list), the stale release queued the dead provider for disposal, and Riverpod (3.4.3, 3.5.0 alike) disposes a
  provider by its name, so it disposed the live page made since in its place and closed the view's hold on it.
  Seen on an iPhone simulator going from text to printed and turning pages. A hold now does nothing once its
  build is gone, and is dropped from the list then (`svgPageProvider`, `RecentPages.drop`); the recovery stays as
  a guard.
- **Elsewhere:** under a page that cannot be had offline, the readings that have that page on the phone are offered,
  each opening it (`PrintedFallback.openReading`); when none has it, the nearest page this reading has. Turned to
  text offline (Hafs), the message names a reading that has the page and its short *Show it* opens it.


## D-061: The person can move the times, set summer time and height, and move the Hijri date

- **Decision:** A page of its own, *Adjust the times* (`PrayerTuningPage`, reached from the prayer times page), holds
  four choices, all kept with the prayer settings (`PrayerSettings`) and all applied in one place, `PrayerDay.compute`
  (through `PrayerTuning`), so the page, the alerts, the adhan, the reminders and the home-screen widgets show the
  same times.
  - **Minutes for each prayer**, up to 30 either way, one step at a time. They are the `adhan` library's own
    per-prayer adjustments, so a prayer moved by 3 minutes alerts and plays the adhan 3 minutes later. Sunrise is not a
    prayer and is not moved by hand.
  - **Summer time:** *follow the phone* (default), *summer* or *winter*. The times are on the phone's clock, which
    follows its own time zone, and the app has no map of time zones, so it cannot tell by itself when that clock is
    wrong for the place. The person says so; the page also says which the phone is on now. *Summer* adds an hour only
    when the phone is not on summer time already, and *winter* takes it off only when it is, so a right clock is never
    moved twice.
  - **Height above sea level** (superseded by D-290: off until chosen, and an Isha counted from Maghrib follows
    it): the phone's GPS height when the place came from the device (kept with the place,
    read at no cost and with no new permission), or one the person types (0 to 9000 m). A typed height is dropped when
    the place moves more than a kilometre, but not for the few metres a GPS fix wanders. The height lowers the
    horizon, which brings sunrise earlier and sunset (and so Maghrib) later by `0.0347° × √metres`, the PrayTimes
    calculator's correction; Fajr, Dhuhr, Asr and Isha do not depend on the horizon and are not moved. The page says what
    it does to the day. No outside elevation service is used: it would send the person's coordinates to a third party.
  - **Hijri date:** moved by one or two days (`PrayerSettings.hijriShift`, `HijriDate.of(shift:)`), because the
    Umm al-Qura tables can differ from the moon sighting where the person is. It changes the date shown (widgets
    too) and the sunnah fasts' reminders (D-057), which are planned again when it changes. It is one setting for the
    whole app, not for the prayers only. It is the Hijri date that moves: the Gregorian one has nothing to correct.
- **Not done:** an automatic check of the phone's summer time against the place, for want of a time-zone map;
  the iqama and the sounds of the reminder before a prayer, which wait for recordings whose source and licence are
  recorded (see `docs/AUDIO_SOURCES.md`).

## D-062: Reminders are a page of their own, and the person can make their own

- **Decision:** The reminders sheet is a page (`RemindersPage`, `/reminders`), opened from Settings, the adhkar tab
  and a notification's settings button. Under *My reminders* the person makes reminders with their own title and
  note: **daily, weekly (chosen weekdays) or monthly (a day, 1 to 28)**, at **one to six times a day**
  (`CustomReminder`). The form (`ReminderEditorPage`) says when the reminder will first come before it is saved, why
  it cannot be saved when it cannot, and asks before deleting. The adhkar's daily and weekly reminders, the sunnah
  fasts' (D-057) and the one after each prayer keep their switches, each under its own heading.
- **Limits:** 20 reminders, and 14 moments (times over days) in each, because the system keeps each as a notification
  (iOS 64 in all, shared with the prayer alerts). The day of a monthly reminder stops at 28 so that every month has it.
- **How:** each moment is one recurring notification in its own channel (`custom_reminders`), with a stable id from
  the reminder and its place in the list; saving or deleting clears all its ids before setting the current ones, so
  nothing is left behind. A reminder saved without the notification permission is kept, off, and the page says why.
  Monthly repeats use the plugin's day-of-month match (`ReminderScheduler.schedule(dayOfMonth:)`).
- **Sunnah fasts:** each fast day already has its own notification the evening before (a run of three white days
  gives three), not one before the first (`FastingPlan`, D-057).

## D-063: The iqama, and the sound of the reminder before a prayer

- **Decision:** A page, *The iqama* (`IqamaPage`), sets a notice at each prayer's iqama: the words «قد قامت الصلاة،
  قد قامت الصلاة», not the whole iqama. It comes a number of minutes after the adhan that the person puts per prayer,
  5 to 60 (usual gaps until then: Fajr 20, Dhuhr 15, Asr 15, Maghrib 10, Isha 15), counted from the prayer's time as
  moved by D-061, and shows each prayer's resulting time. It is for the five prayers whether or not their alert is
  on. Its notice has a sound switch, and the reminder before a prayer has one too (`beforeSound`): off, the notice
  comes silent (`silent` on Android; no sound on iOS; the platform's own countdown notice follows it).
- **Sounds:** the iqama's notice plays the phrase «قد قامت الصلاة» twice (about nine seconds, the Grand Mosque's
  muezzin), and the reminder before each prayer a voice saying «اقتربت صلاة …» for that prayer (Fajr, Dhuhr, the
  Friday prayer, Asr, Maghrib, Isha), each in a notification channel of its own, because a channel keeps the sound it
  was made with. They are real recordings of people that people already use, not synthesised, bundled, and kept
  small (a few seconds each at 40 to 48 kb/s; iOS 16 kHz), so they cost the app a few hundred kilobytes at most. Source,
  licence and checksums are in `docs/AUDIO_SOURCES.md`; the rights are being asked for. iOS installs the sounds in
  `Library/Sounds`. They were checked by machine only: listen to each before a release. **Not proved human:** no page
  says who recorded the six «اقتربت صلاة …» clips (one voice, the owner's choice after hearing the Friday clip; an
  earlier set in Egyptian pronunciation was dropped); permission is asked for (`AUDIO_PENDING_LICENCES.md`, W6).
- **Limit:** with the iqama's notices Android is now given up to 300 notifications at once (it was 150), well below the
  alarms a phone allows an app; the plan still covers 30 days and is made again at each start.
- **Amended (2026-12-09):** the gap is counted from the adhan's time (when the muadhdhin calls, as in mosques and in
  prayer apps), never from the end of the adhan's recording, so a long adhan does not delay it, and the notice is a
  scheduled time that the adhan's sound does not cancel. Friday's Dhuhr has none. The per-prayer usual gaps above stay.
  Tests: `test/features/prayer/prayer_tuning_test.dart`.

## D-064: One dua after the adhan ships with the app; the other is downloaded

- **Decision:** Of the two voices of the dua after the adhan, Sheikh Mishary Alafasy's ships with the app (143 KB) and
  is the default; Sheikh Al-Shaarawy's (562 KB) is served from the media repository (`mre_quran_global`,
  `adhan/dua_after_adhan_shaarawy.m4a`, its archive.org original as the fallback) as a catalogue voice of kind `dua`.
  On the Adhan page, under the dua switch, each has a row: the bundled one is chosen with a tap; the other can be
  heard from the network, is downloaded with its button or by choosing it (and is chosen once it is on the phone),
  shows its progress and why a download failed, and can be deleted. The alert plays the downloaded file
  (`duaPath`); when it is missing, or another is chosen, the bundled one plays (`duaRecording`).
- **Why:** the owner asked for one of them inside the app and the other on demand, to keep the app light. The
  smaller one is the one bundled; a person who chose the other before this change keeps the bundled one playing
  until they download it.
- **Also:** each voice card on the Adhan page now watches only its own state, so a download's progress no longer
  rebuilds the whole page.
- **Amended (D-182):** the two changed places. Al-Shaarawy's is the one that ships and the default, and Mishary's is
  the catalogue voice that is downloaded.

## D-065: Android keeps every prayer notice itself, handed over in one call

- **Decision:** On Android, every prayer notice (at the prayer time when the adhan does not play, before the prayer
  with or without its countdown, at the iqama, and the adhkar after a prayer) goes to the app's own scheduler
  (`PrayerSoonScheduler`, the one that already kept the countdown reminder) in one call: it stores the month's list
  and arms only the next alarm, as the adhan's scheduler does. A notice is shown as the plugin would show it, on the
  same channels, with the same importance, sound, silence, tap and settings button (`PrayerSoonNotice`), and is not
  shown once too late to help (the iqama's after 15 minutes, the prayer time's after 30, the adhkar's after an hour).
  iOS, and Android if the call fails, keep the notifications plugin as before. Both native schedulers cancel only the
  one alarm they armed, not one per stored alarm.
- **Why:** the app makes the plan again at each start. The plugin takes notices one at a time and rewrites its whole
  saved list for each, on the main thread, which also runs the app's UI: with up to 300 notices, the start was held
  for seconds. One call costs one write. The plugin's 300 limit no longer applies on Android, so the iqama and the
  adhkar after the prayers cover the whole month too.

## D-066: The bookmarks live in the index; the index says more about each surah

- **Decision:** The bookmarks are no longer a tab: they are the fifth list of the index (Surahs, Juz, Hizb, Sajdas,
  Bookmarks), which opens from the surah's name in the reader at the full height of the screen. The bar has four tabs.
  Each surah row shows, on tags, Meccan (gold) or Medinan (green), its ayahs, and its place in the order of
  revelation; the list can be narrowed to Meccan or Medinan surahs and put in the order of revelation. Each surah has
  a sheet of facts (its place in the Mushaf and in the revelation, the surahs revealed just before and after it, its
  pages and juz) with a button to read it. Each juz and hizb row shows the words it begins with, in the Mushaf's
  script. The order of revelation is Tanzil's `order` attribute in the bundled `quran-data.xml` (CC BY 3.0); the sheet
  says it is approximate, as scholars differ on it.
- **Why:** the owner found the bookmarks did not earn a tab, the index lists hard to read (the Meccan or Medinan note
  was a grey line), and the chosen tab of the index unclear. `AppSegmentedControl` and the chips now fill what is
  chosen (`docs/UI_RULES.md`, section 2).

## D-067: The licences are under Privacy, each source tagged with its terms

- **Decision:** The page of sources (formerly *About and credits*) is *Licences and sources*, opened from the Privacy
  settings beside the privacy policy. Every entry carries a tag: an open licence by name, the publisher's terms, or
  permission pending. The app's version shows at the end of the settings.
- **Why:** the owner asked that every licence be stated plainly and that the licences sit with the privacy policy.


## D-068: The Mushaf opens as a book on a foldable

- **Decision:** On *automatic* page layout the reader shows two facing pages not only on a tablet held wide but on
  any large screen no taller than 1.15 times its width (the near-square inner screen of an iPhone Duo or of an Android
  foldable opened like a book), and on any screen whose fold or hinge stands upright near its middle, a page on each
  side, as a printed Mushaf opens at its spine. A tablet held tall and a phone (upright or on its side) keep one page.
  The person's own choice of one page or two still wins.
- **Why:** the owner wants the Mushaf on the iPhone Duo to read like a Mushaf. On those screens each of the two pages
  is about as wide as a phone's single page.
- **Limits:** Flutter does not yet report the iPhone Duo's fold on iOS (flutter/flutter#193025), so there the screen's
  proportions decide; a hinge with a gap of its own (a dual-screen device) is not yet kept clear between the pages.

## D-069: The occasions of revelation, like the tafsir

- **Decision:** The app bundles Al-Wahidi's «أسباب نزول القرآن» (234 KB, from Quranpedia's data, `docs/QURAN_SOURCES.md`)
  and shows it as the tafsir is shown: *Occasion of revelation* in an ayah's actions, only where the ayah (as Hafs
  numbers it) has one, opens a sheet with the passage, the ayahs it quotes coloured, the words pinched larger or
  smaller as in the tafsir and the adhkar, and the source with its version at the end; a surah's sheet of facts opens
  all of its occasions. A passage about several ayahs shows once, under the ayahs it is about. The file is read and
  checked on another isolate the first time it is asked for, never at start-up.
- **Why:** the owner asked for the occasions of revelation beside the tafsir. Quranpedia's dump is the one source
  found that is keyed to ayahs and free to use in an app; Al-Wahidi's text is the classical reference for them.


## D-070: Pages turn like paper by themselves where the Mushaf reads like a book

- **Decision:** *Realistic page turning* has three choices: *Automatic* (the default), *On* and *Off*. Automatic turns
  the pages like paper wherever two facing pages show, and on a screen as large as a tablet's (shortest side at least
  600, the same line the automatic spread draws) even with one page; a phone slides its pages. The person's own *On* or
  *Off* always wins and is kept. The old switch was saved with every setting, off unless turned on, so a saved *on* is
  kept as *On* and a saved *off*, which cannot be told from the switch never touched, becomes *Automatic*.
- **Why:** the owner wants the realistic turn by default where two pages show, and on a tablet's wide single page
  instead of a slide.

## D-071: The reader turns sideways only where the system lets it

- **Decision:** How the reader is held (as the device turns, upright, or sideways) is reader state, applied only while
  the reader is the screen in sight. Leaving it for another tab, or covering it with another page, gives the app back
  its own orientations (an empty list: the Info.plist on iOS, the manifest on Android); coming back holds it again.
  The *Landscape/Portrait reading* button, and the *Rotate* action of the hint after a pinch, show only on a screen
  whose shortest side is under 600 (a phone); a tablet gets no button and the pinch hint offers the typeset text
  instead. Upright asks iOS only for portrait, the one upright orientation the iPhone's Info.plist lists. Since
  D-079 the reader asks through the app's one `OrientationHolds`, as the Qibla page does.
- **Why:** the owner found the button wrong on iOS. iPadOS ignores the orientation an app asks for when the app can
  share the screen (this one can, and every app can from iPadOS 26), so the button did nothing on an iPad; Android 16
  does the same on screens 600 dp across and wider for apps targeting it. The reader is a tab kept alive behind the
  others, so its lock was released only if the reader was destroyed, which leaving the tab never does: once turned,
  the whole app stayed held that way.

## D-072: A volume button or a turned-over phone silences the adhan and every notice, the app open or not

- **Decision:** While the adhan or a notice's voice plays (the reminder before a prayer, the iqama), a press of either
  volume button, or turning the phone face down, stops it, as with a ringing call. Each can be turned off in the
  adhan's settings (*Stop the adhan with the volume buttons*, *Stop when the phone is turned face down*). Android
  listens natively (`VolumeKeyStopper`, `FlipDetector`) only for as long as the sound plays: the adhan from its
  service, a notice for twelve seconds from the alarm that posts it.
- **How the keys reach the app:** with the screen off, or with another app in front, Android hands the volume keys to
  the media playing; the adhan plays as an alarm and a notice as a notification, so the keys went elsewhere and only
  the open app heard them. While listening, the app plays a looping silence as media (without asking for the audio
  focus, so nothing the person listens to pauses), owns a media session whose volume is its own (so even a press at
  the end of the scale is seen), and watches the system's note that a volume changed, putting the media volume back
  when a press moved it.
- **The listeners take the application's context:** a receiver's own context may not register a receiver; with it,
  every notice that had a voice threw and took the app down right after showing itself (seen on the emulator as
  `ReceiverCallNotAllowedException`). A part of the listening the phone refuses is let go; the sound goes on.
- **Checked** on the emulator (Android 10), the app closed: a notice fired, a hardware volume key with the screen off
  reached the app's media session (`musicOnly`, allowed because the silent track is media) and silenced it; with the
  screen on too. A phone's own volume handling can still differ: try it on a device before a release.

## D-073: Notifications carry the app's star, not its launcher icon

- **Decision:** Android draws a notification's small icon from its shape alone, so the launcher icon showed as a
  blank disc. Every notice (the adhan's, the reminders', the plugin's) uses `ic_stat_mre`: the one-colour Mushafi
  mark (eight-pointed star and open book), white on transparent. One file per density,
  `res/drawable-*dpi/ic_stat_mre.png`, 24 dp each, scaled from `app_assets/icon/mushafi-mono-1024.png`. It is kept
  from resource shrinking in `res/raw/keep.xml` because the plugin finds it by name.

## D-074: A report that fails is dropped, never reported again

- **Found** (2026-11-27, from the source, after the stall of D-032 was seen again on the same Android 12 phone, the
  app opened after a few hours closed and swiped away, then the icon tapped): D-032's fix turned Crashlytics' throw
  into a failed future but left the state it came from. When Crashlytics' start-up values never reach Dart
  (`isCrashlyticsCollectionEnabled` missing while Firebase itself answered), every call to it fails. `AppLogger`
  handed each line to the reporter unhandled, so each failure came back through `PlatformDispatcher.onError`, which
  logged and reported it: two new failures for each one. That loop lives in the microtask queue, which the engine
  empties before anything else, so no timer ran again: not the root widget's attach, not the hold's 4 s limit
  (D-032). The launch screen stayed until the process was killed.
- **Decision:** `AppLogger` drops a report that fails, whether the reporter throws or its future fails: a reporter
  that cannot report has nowhere to say so. `FirebaseCrashReporter` reads one of Crashlytics' start-up values when
  it is made, so a Crashlytics without them is refused at once and `main` reports nothing that launch
  (`NoopCrashReporter`, trace step `unavailable:crashlytics`). An earlier stalled launch's trace is taken only by a
  launch whose reporter works, so it is no longer lost.
- **Checked:** `test/core/diagnostics/failing_reporter_test.dart` runs a reporter that fails on every call the way
  `main` wires it; before the change one failed line became more than 100 uncaught errors in 50 ms, after it none.
- **Not known:** why Crashlytics' start-up values sometimes do not arrive; the native side read always supplies them.
  A launch that meets that state now opens and says so in its trace (`unavailable:crashlytics`).

## D-075: A page whose layout is known is drawn first and comes alive when its data arrives

- **Decision:** The Qibla page no longer shimmers while the saved place loads. It draws itself at once: the dial
  with north up and no Kaaba marker, the room for the bearing and for the line under the dial, and the hints, all
  dimmed (`AppTokens.inertOpacity`) and deaf to touches; the dial arrives once with a soft bounce. The bar says the
  page is loading: `AppPageScaffold` takes an opt-in `loading` flag, drawn as a thin line on the bottom edge of the
  Material bar and as the glass kit's spinner in the trailing slot of the iOS bar, only after
  `AppTokens.loaderDelay`, announced to screen readers, and moving nothing. When the place arrives the page comes
  alive where it stands: the bearing and the marker fade in and the card swings to the first heading. With no saved
  place it cross-fades to the request for one, and the bar shows the same loader while the location the person asked
  for is read. The rule is `docs/UI_RULES.md`, section 5, rule 9; the other pages keep the shimmer.
- **Why:** the owner asked for it. A page that is there at once and then starts working reads as faster and calmer
  than a grey block that something else replaces. It fits only where the layout does not depend on the data, so it
  is a rule with a condition, not the end of the shimmer.
- **Limits:** the loader follows the prayer settings and place only, never the compass's first reading: a sensor
  may never deliver, and a loader with no end would then turn for ever. The sensors are not read before the place
  is known. A phone with no compass learns so only once the page is live, and its hints change to the note then.

## D-076: The Qibla dial carries a level, and "facing the Qibla" waits for a level phone

- **Decision:** The hub of the Qibla dial is a small spirit level where the phone can tell how it is held: a ring,
  and a bubble that leaves it toward the raised side of the phone. Level (within 10° of flat, screen up) the two sit
  together in the accent colour, the hold-flat hint turns into a confirming line, and only then does the page say
  *You are facing the Qibla*; pointing at it with the phone tilted, the line under the dial asks to hold the phone
  flat to confirm. Turn right and turn left go on showing while tilted. The tilt comes from gravity alone
  (`TiltFilter`, beside `HeadingFilter`): smoothed, and with two degrees of slack so a hand at the line does not
  flicker. It is read from the accelerometer subscription the heading already uses, and reaches the page beside the
  heading in one `CompassReading`; the heading still enters the page through `compassHeadingProvider` alone.
- **Why:** the owner asked for a small part that shows the phone's tilt, so that whoever checks the Qibla can trust
  the direction. The heading is worked out for any tilt, but the dial is drawn in the plane of the screen: tilted,
  where its marker seems to point on the ground is not where the Qibla is.
- **Limits:** the level shows only where tilt readings arrive. A phone that cannot tell keeps the plain hub and the
  plain hint, and is taken at its word when it points at the Qibla; a phone with no compass keeps the fixed dial and
  its note (D-025), with no level. Nothing new is read: the accelerometer and magnetometer already listed in
  `docs/STORE_COMPLIANCE.md`. The bubble's side, like the card's turning, is physical on purpose and is tested in
  both text directions. Seen only in tests and rendered pictures so far: the bubble's direction on a real Android
  phone and on an iPhone is still to be checked by hand.

## D-077: Every page names its hizb beside its juz

- **Decision:** Above every Mushaf page the juz chip is followed by a hizb chip, worded as the Mushaf's own margin
  marks it: *الحزب ٥*, then *ربع الحزب ٥*, *نصف الحزب ٥*, *ثلاثة أرباع الحزب ٥* (*Hizb 5*, *¼ Hizb 5*, *½ Hizb 5*,
  *¾ Hizb 5*). The page keeps its sides in every language (it runs right to left), but a chip's words are the
  app's and read in the app's direction, so the English ones keep their order. A tap on the hizb chip opens the
  index on its hizb list, at that hizb. The page scrubber's line names the hizb
  too (*البقرة · الجزء ٣ · نصف الحزب ٥*); the resting page pill keeps *surah · juz*, as the longer line does not fit
  it on a phone.
- **Which hizb a page is in:** the last quarter (rub') that begins on the page or before it
  (`QuranMetadata.quarterOfPage`, from the 240 quarters of the bundled `quran-data.xml`), the rule the juz already
  follows. So a page on which a hizb or a quarter begins part way down is named by the new one, like the mark in its
  margin. The index marks the reader's hizb by the same rule (it went by the page's first ayah before), so the page
  and the index never name different hizb.
- **The row shares its room by need:** `ReaderHeader` no longer gives each side half of the row. Each chip takes the
  width it needs, the surah's from the reading start and the juz and hizb from the end. When a phone's row is too
  short it finds room in this order, so that nothing is cut until it must be: the gaps close up (8 to 4), the pills
  spare padding (14 to 8 at each side, each by the same share), and only then does text give way to an ellipsis, a
  chip at a time: the surah's name first (it still reads when cut), then the hizb, the juz last (cut short, they
  lose their number). It never overflows.
- **Why:** the owner: the hizb and the juz are things that come with every page.

## D-078: The Qibla compass counts from true north

- **Decision:** The heading the Qibla page uses is counted from true north. The sensors give it from magnetic north;
  `compassHeadingProvider` adds the magnetic declination at the saved place on today's date, worked out on the phone
  from the World Magnetic Model 2025 (`magneticField`, its 90 coefficient lines bundled as a Dart table; provenance,
  checksums and the public-domain notice are in `docs/QIBLA_SOURCES.md` and on the licences page). The dial's north
  is then the north of maps and of the bearing. A phone with no compass sensor shows the bearing from true north
  and, in its note, the bearing a hand compass reads. This amends D-025, which set a heading from magnetic north
  against a bearing from true north.
- **Alternatives:** the phone's own true heading (iOS `CLHeading.trueHeading`, Android `GeomagneticField`): native
  code on each platform, and on iOS the location has to be read while the page is open. Turning the bearing to
  magnetic north instead: the dial's N would not be the north of maps, and "136° from north" would stop being true.
- **Why:** the owner wants the Qibla right in every country, not in Egypt only. The error was the declination
  itself: about 5° in Cairo, where the page forgives 4°; 12° in New York, 15° in Seattle, 20° in Auckland, 27° in
  Cape Town.
- **Limits:** the model is made for 2025 to 2030. After that the app carries each coefficient on at its yearly rate,
  and the table is to be replaced by WMM2030 (`docs/QIBLA_SOURCES.md` says how). It is the field of the Earth's core
  only: NOAA puts its declination within about 0.3° at middle latitudes, and steel or a magnet near the phone still
  turns the needle. Still open, and needing a real phone: on iOS `sensors_plus` 7.1.1 reads the raw magnetometer
  (`CMMagnetometerData`), which holds the phone's own bias, so the heading there may be far off until a calibrated
  source replaces it behind `CompassSource`.

## D-079: The Qibla page holds the screen upright, and says where its compass cannot be trusted

- **Decision:** Three things that could turn the dial wrong are closed, or said.
  - *The screen.* The dial is drawn up the screen and the heading is of the phone's own top edge, so the Qibla page
    asks the system for portrait while it is the page in sight, and lets go when it is covered or left. Every such
    request now goes through one `OrientationHolds` (`lib/core/layout/orientation_hold.dart`), which the reader's
    own handling (D-071) uses too: the system is asked for what the newest holder wants, and one page letting go
    never undoes what another still holds. Where the system ignores the request (a screen 600 across or more, D-071;
    the rule is now `canHoldOrientation`) nothing is asked: the page says the dial may be a quarter turn off, goes
    on saying which way to turn, and never says *You are facing the Qibla*.
  - *The magnetic poles.* Where the Earth's horizontal field is under 6000 nT (the World Magnetic Model's caution
    zone) the page warns that a compass may be several degrees off. Under 2000 nT (its blackout zone) it says, in
    the boxed notice, that no compass works there, and claims nothing. Withheld, the claim's line reads *The
    direction cannot be confirmed here*.
  - *The hand.* The heading takes the gravity the level has already steadied (`TiltFilter`, D-076) instead of each
    raw accelerometer reading (`HeadingFilter.addWith`).
- **Why:** the owner wants the direction right, and where it cannot be, the page must not say it is. With the
  screen turned the dial was a quarter turn wrong, upside down a half. A hand moving at half a metre a second
  squared turned the heading 3° in Cairo, 7° in London and 17° in the north of Canada, the more the steeper the
  Earth's field dips. Next to the magnetic poles NOAA itself says compasses are not to be relied on.
- **Limits:** a tablet's dial is right only while the tablet is held the way its sensors count from, and telling
  that needs the display's rotation, which Flutter does not give: native code, still to do. The two zones are
  about 2% of the Earth (the Canadian Arctic islands, north-west Greenland, the sea south of Australia). There the
  notice arrives with the place and moves the hints under it, the one case where the page does not come alive
  where it stands. None of this has been seen on a phone or a tablet yet.

## D-080: The reader's turning is a choice of three, with a way back

- **Decision:** On a phone, the reader is held by a choice of three: *Automatic* (as the device turns), *Upright*
  and *Sideways* (`ReaderOrientationField`). The pinch hint's *Rotate* picks *Sideways*; *Automatic* gives the
  turning back to the device. D-071's rules stand (phone only; held only while the reader is in sight).
- **Was:** a one-way Landscape/Portrait button, with no way back to following the device for the rest of the
  session.

## D-081: A page download always ends

- **Decision:** A printed page's download times out while connecting, after 20 s with no data, and after 2 min
  overall; it then fails as unreachable, and the store frees the page, so a retry downloads afresh. A page of a
  reading that has no text to stand in, still not there after 30 s, says it is slow and offers Retry and the
  typeset text.
- **Why:** only the connection had a time limit. A stalled body (Wi-Fi to mobile data mid-page) kept the page's
  download in flight for good, and every retry got the same hung download back until the app was restarted.

## D-082: A screen reader's double tap on a printed page shows or hides the bars

- **Decision:** With TalkBack or VoiceOver, a double tap on a printed page toggles the reader's bars. The ayah
  actions are not offered to screen readers on the printed page, because its gestures need a finger's position
  (a semantic tap has none, and picked whichever ayah lay at the page's centre).

## D-083: Only release builds report crashes, and the person's choice comes first

- **Decision:** Debug and profile builds turn Crashlytics collection off natively (manifest overrides for debug and
  profile; on iOS `CRASHLYTICS_COLLECTION_ENABLED`, NO for Debug and Profile) and in Dart (`kReleaseMode`). Nothing
  goes to Crashlytics until the stored choice is applied; settings that cannot be read leave the native setting as it
  was. Turning reports off deletes the unsent ones, and `AppLogger` sends nothing while they are off. Revises D-005.
- **Why:** debug builds reported (assert messages reached Crashlytics), and a slow settings read switched collection
  on for someone who had turned it off.

## D-084: The shell: unknown links open the Mushaf; the Mushaf takes the whole width

- **Decision:** a link the router does not know (`mrequran://…`) opens the Mushaf (`onException`), never go_router's
  error page. The Mushaf branch is not capped in width, so an iPad spread uses the window; other pages keep the
  960-wide column (`AppTokens.contentMaxWidth`). The rail and `pagePadding` keep clear of side insets (a notch in
  landscape). `QuranApp` rebuilds only for what `MaterialApp` is built from.

## D-085: The adhkar after a prayer wait only for that prayer's adhkar

- **Decision:** the prayer just prayed is the last whose time has passed at the person's place (before Fajr, Isha).
  A dhikr whose `when` names other prayers is left out of the list's count and steps; with no place set it is shown
  but optional. The list offered first follows the prayer times: morning from Fajr to Dhuhr, evening from Dhuhr to
  Isha, sleep from Isha to Fajr; with no place, the nearest default reminder time. A bookmark swiped away can be
  undone (its original time kept), and a screen-reader action removes it as the swipe does.

## D-086: Prayer times: the saved place at once, polar days, one plan at a time

- **Decision:** the saved place shows at once; a device fix is read after it, and the alerts are planned then. A fix
  within 1 km is the same place (its name kept, its height refreshed). Where the sun neither rises nor sets on a day,
  the times are those of latitude 48.5° (sign kept) at the place's longitude, and the prayer page says so. At most one
  plan runs and one waits; a newer request replaces the waiting one. Exact alarms are asked about in one provider,
  again on resume, and a fresh grant replans. A location request that gets no fix says so (`noFix`), not "location is
  off", and requests in flight are shared. A failed native adhan schedule falls back to plain notices.
- **Owner or scholar sign-off pending** on the 48.5° rule.

## D-087: The alarms come back by themselves; the app re-plans in the background

- **Decision:** the adhan's and the notices' lists live in device-protected storage, and their receivers and the
  adhan service are direct-boot aware, so the next alarm is armed before the first unlock after a restart. A restart,
  an update, a clock or zone change, or exact alarms being allowed re-arms both chains (`AlarmRestoreReceiver`). An
  alarm the clock was set forward past is neither played nor shown. Every exact alarm has an inexact twin, because
  revoking the permission cancels exact alarms silently. A JobScheduler job (`ReplanJobService`) runs the app's Dart
  code without a screen (`lib/background_replan.dart`) and plans with the saved place only, never the location: when
  under 10 days of plan are left, after a zone change, and after exact alarms change; it waits 15 min after an
  update. Amends D-030.
- **The adhan and other sound:** a call, or another app taking the sound, stops the adhan; a notification's ducking
  does not. At adhan time during a call the notice comes without sound. Stop shows only while the adhan plays. A
  volume change within 3 s of an output connecting or disconnecting is not a press (amends D-072).

## D-088: The Qibla compass: calibrated on iOS, turned with the screen, steady at the edge

- **Decision:** on iOS the compass reads Core Motion's calibrated field (`CMDeviceMotion.magneticField`, frame
  `xMagneticNorthZVertical`), not the raw magnetometer, which carries the device's own bias; the heading stays
  magnetic and Dart adds the declination once (D-078). No readings until calibrated. `NSMotionUsageDescription` is in
  Info.plist for sensors_plus's altimeter; no prompt is expected. The screen's quarter turns (iOS interface
  orientation, Android `Display.getRotation()`) are added to the heading and turn the bubble, so tablets confirm
  "facing the Qibla" (amends D-079; phones are still held upright). Facing the Qibla comes in within 4° and goes out
  only past 6°, so it does not blink at the edge.

## D-089: Reminders follow the clock

- **Decision:** a repeating reminder's first firing is found on the calendar, not in 24-hour steps, so a summer-time
  change does not move it; a day where its time does not exist is skipped. The device's time zone is read again on
  each planning pass; if it cannot be read, the last zone is kept while the offsets match, never UTC unnoticed. When
  the app returns to the front and the zone, UTC offset or date changed, every reminder and the prayer plan are
  planned again (`ReminderClockWatcher`). Custom reminders are planned at start too.
- **Why:** the system keeps a repeating reminder in the zone it was planned in, so a traveller got it at the old
  zone's hour until a restart.

## D-090: A page turn moves the pages; it does not build them

- **Decision:** BookFlip builds each page once per page set and hands the same widget back on every frame of a turn.
  A typeset page fits its text again only when its room, font or laid-out text changes. The reader's bars and the
  choosing of ayahs live in their own widgets, so neither rebuilds a page. The turning leaf is drawn only from pages
  painted the frame before (`debugNeedsPaint` is always false in release). While choosing ayahs, a tap on an ayah of a
  typeset page extends the choice.
- **Measured** per drag frame, before and after: phone realistic turn 4.3 page builds and 20.8 text layouts to 0;
  two-page realistic 5.6 and 39.2 to about 0.

## D-091: One search folding; «ص»; search off the main isolate

- **Decision:** `foldForSearch` (`lib/core/search`) is the one folding for the Quran, the index and the adhkar: it
  strips marks and invisible format characters, folds Persian and Urdu letter forms, and treats punctuation as a
  space. It only makes derived keys; the shown text is never changed. A bare «ص N» is both page N and ayah 38:N; with
  «سورة» or «آية» it is the ayah only. Quran search waits for a 200 ms pause in typing and runs off the main isolate
  (UI_RULES 5.8); tests run it in place through `searchRunnerProvider`.

## D-092: The version is written once, in pubspec.yaml

- **Decision:** `version` in pubspec.yaml is the only place the version is written. Flutter hands it to Android
  (`versionName`, `versionCode`) and iOS (`CFBundleShortVersionString`, `CFBundleVersion`, the widget's
  `MARKETING_VERSION`); `appVersionProvider` reads it back with package_info_plus. `AppConfig` no longer holds it.

## D-093: Every Mushaf page carries its own header and footer, as a printed copy does

- **Decision:** a printed or typeset page always shows a header and a footer that stay while reading with the bars
  hidden: the surah at the reading start, the hizb in the middle (with ۞ where a quarter begins on the page), the juz
  at the end, over a thin accent rule; below, the page number and quiet arrows. Ink on paper in Amiri Quran, no pills
  and no glass; they turn with the page and step aside only while the bars cover them. Taps open the index at the
  surah, hizb or juz, the number opens go-to-page, a tap between them toggles the bars. When the row is tight the
  longest wording that fits is written: the hizb as a figure («¾ الحزب ٥٨»), then the name without «سورة», then no
  hizb; the surah's name is never cut. A single printed page up to 10% too tall shrinks to fit rather than scrolling.
  Where a margin exists, a Hafs quarter's start is marked ۞ in the outer margin beside its line.
- **Replaces** D-077's chips, its cut order and the next-surah arrow.
- **Why:** the owner wants the hizb and the juz on the page itself, as Al-Mushaf Al-Dhahabi shows them; printed pages
  had been built without labels so they could run edge to edge.

## D-094: The Adhkar tab becomes Tools: the prayer guide, the adhkar and the duas

- **Decision:** the tab is «أدوات» / Tools (`/tools`; `/duas` and a saved last tab of `/duas` redirect to it): a
  grid of the prayer guide, the adhkar and the duas, then the suggested-now or resume card, quick access, favourites
  and reminders. A catalogue group's `section` splits the lists: adhkar are said every day (daily, prayer, home,
  virtue); duas are asked for a need or an occasion (quran, duas, worry, janaza, weather, social, travel). Each
  section searches only its own content; the tab's search covers every `ToolsSearchSource`, grouped and labelled by
  section. Section pages are nested routes over the shell, so a deep link keeps the tab underneath.

## D-095: The prayer guide is written for the app from cited sources, and waits for a scholar's review

- **Decision:** the prayer section of the Tools tab is a guide written for the app (`tool/prayer_guide_spec.json`,
  built into `assets/prayer_guide/guide.ar.json` by `tool/build_prayer_guide.py`): the five prayers, Jumu'ah, the
  conditions, the prayer step by step, its pillars, obligations and Sunnahs, the prostrations of forgetfulness and
  recitation, the Sunnah prayers with each prayer, Duha, Istikhara, the forbidden times, Witr and Shaf', Tarawih and
  night prayer, the Eid prayer, the funeral prayer, the traveller and the sick. Every hadith is checked by the build
  tool against the pinned hadith-api editions used for the adhkar (the number exists, the text holds the cited
  phrase, and outside Bukhari and Muslim Al-Albani grades it sahih or hasan), and its quote is cut from them; Quran
  evidence is cited by surah and ayah only. Where the schools differ it says so; it gives no personal rulings. The
  text is Arabic only. The five prayers are a table when the width divided by the text scale is at least 340,
  otherwise a card per prayer. The asset's SHA-256 is checked at load; sources are in docs/PRAYER_GUIDE_SOURCES.md.
- **Must not ship** before a qualified scholar has reviewed and approved it (status «بانتظار مراجعة عالم شرعي»).

## D-096: Each reading says what of it is on the phone, and its saved pages can be gone to

- **Decision:** the printed pages on the phone are counted per reading (`savedPagesProvider`): the store's folder is
  read once, off the main isolate, and the count then follows what the store saves or drops (`WatchedPageStore`).
  The reading picker shows each reading's ring, pages and size, and the chosen reading opens the Offline Mushaf page,
  which counts a partial reading in pages. The go-to-page sheet has a second tab, «المحفوظة على الهاتف»: the
  reading's count and size, the nearest saved page, the juz with their saved pages marked, and the runs of saved
  pages with their surahs. Offline as text (D-053), the sheet opens on that tab, and a saved page chosen there shows
  printed. Under another reading's unavailable page (D-060), the nearest saved page and the list are always offered.
- **Why:** the owner asked to reach the downloaded pages and to see what each reading has. Pages are already chosen
  in the go-to-page sheet, so the reader's bars stay as they are.

## D-097: The page on screen comes first, and stays until the next one can show

- **Decision:** the pages on screen download first, with at most 3 others at once, and a download's limit runs from
  when its files are asked for, not while it waits its turn. The connect timeout is 20 s. Switching between text and
  printed, or between readings, keeps the page shown until the new one has something to show, then cross-fades
  (at once with animations off); the skeleton shows only when there is nothing to show. A failed page wins over the
  last reading's artwork. A 3 px line at the reader's top shows how much of the pages on screen has come
  (indeterminate without sizes), never for background prefetching.
- **Why:** the owner saw a shimmer on every switch, and "no internet" while online. The second was the emulator's DNS,
  stuck after the host changed networks (cold-boot it after a network change), but the page on screen also waited
  behind prefetches and an 8 s connect timeout failed on slow networks.

## D-098: The dua for the deceased follows the owner's sheet, with general duas marked; duas for another person have a feminine form

- **Decision:** a list «دعاء للمتوفى» (variant 170 in `tool/adhkar_spec.json`) gives, in the order of a printed sheet
  the owner shared, each line of it as its own entry. A line found in a hadith is cut from it with its evidence: Muslim
  963, Ibn Majah 1499, and Abu Hurayra's own words in Malik's Muwatta 536 (marked as his). The asking for
  steadfastness cites Abu Dawud 3221, which orders it, and says its words are a general dua. Every other line is
  typed and its evidence line reads «دعاء عام، ليس من لفظ حديث.» with, where it applies, the ayah its wording is
  taken from. Two lines of the sheet are left out: «نتوسل بك إليك ونقسم بك عليك» and the closing request to read
  Al-Fatiha. A dua said for another person (the deceased, the sick, one who sneezed, a newly-wed, a traveller, one who
  did a kindness) has the words for a woman, made by the build tools from the verified words by swapping listed whole
  words (`feminine` in the spec and in `tool/hisn_config.json`), shipped as `content_feminine`. The card offers
  «مذكّر | مؤنّث» on such a dua only; the choice lasts while the app is open and every such dua follows it.
  Ruqyah gets its own group, «الرقية الشرعية», with Al-Fatiha, Ayat al-Kursi, the end of Al-Baqarah, the three Quls,
  and the Prophet's ﷺ ruqyahs (Bukhari 5675 and 5745, Muslim 2185, 2186 and 2202).
- **Why:** the owner asked for the sheet's duas in its order, and chose to keep the lines that have no hadith, marked
  as general duas, over leaving them out (which D-016's rule of showing nothing without evidence would have done).
  The feminine words are grammar, not new religious text, and the masculine words stay exactly as the source gives
  them.
- **Must not ship** before a qualified scholar has read the general duas and every feminine form (the build lists
  them as `note:` lines).

## D-099: The prayer guide shows one thing to do at a time

- **Decision:** the prayer guide's page opens with one card, «ابدأ من هنا», to the prayer step by step, then the table
  of the five prayers, then each section as a list of topic titles in one card (no summary, no icon on each row, no
  line under the section's heading; two sections side by side from medium width). A topic with a list of at least
  four steps offers «ابدأ خطوة بخطوة» under its summary: a sheet with one step at a time, «الخطوة ٣ من ١٤» and a bar
  above it, Previous and Next under the thumb, a swipe as well, and the topic's notes under the last step. A topic's
  evidence is folded into one row that says how much there is and unfolds in place. The last row of a topic is the
  next topic, which takes its place, so back returns to the guide. The guide's text and sources are unchanged.
- **Why:** the owner found the prayer pages complicated for someone easily distracted: 26 tiles with two-line
  summaries and the same icon, no first step, the evidence (up to 18 cards) doubling a topic, 14 steps in one column,
  and no way on from a topic but back to the list.

## D-100: A Mushaf page's header and footer are set apart by room and type, and tell the hizb only where it changes

- **Decision:** the header and footer around a Mushaf page (D-093) lose the accent rule and the plaque around the page
  number. Only the room around them and their type set them off the text: the app's own font (never the Quran's), the
  surah's name and the page number a step larger in the accent of the ayah numbers, the juz, the hizb and the arrows
  in a softer ink. The page number stands at the footer's centre. The hizb is told only on a page where a quarter of
  it begins (with ۞); other pages carry the surah and the juz alone.
- **Replaces** D-093's rule, its plaque, its Amiri Quran labels and its hizb on every page.
- **Why:** the owner found the number off centre in its plaque and the rule unsightly, and asked for the hizb only
  where a new one begins, as the printed Mushaf marks it, with the labels told apart from the page by padding, font
  and colour (2026-12-01).

## D-101: A basmala is chosen on its own, and a surah's frame holds only its name

- **Decision:** a surah's basmala is not part of its first ayah on the page. Choosing the first ayah highlights
  the ayah alone; holding the basmala (on the printed and the typeset page) highlights the basmala alone and opens
  its own sheet: copy and share, nothing an ayah has (tafsir, occasions, bookmark, choosing more). While ayahs are
  being chosen, the basmala takes no press. Copying or sharing from a first ayah still puts the basmala before it
  (D-034). The frame over a surah's opening, on the pages and on shared pictures, shows only the surah's name,
  centred in it by its ink, not its line: no longer where it was revealed or how many ayahs it has, which stay
  in the index and the surah's sheet.
- **Replaces** D-034's highlight and press of the basmala with the first ayah.
- **Why:** the owner found the basmala lit with the first ayah wrong, and the revelation and count under the
  name out of place there (2026-12-01).

## D-102: A tapped ayah flashes on the typeset page too

- **Decision:** a tap on an ayah of the typeset page flashes it in the selection's colour, rising fast and fading,
  as the printed page does (one curve for both, `touchFlashStrength`), then does what a tap on the page does. While
  ayahs are being chosen, the tapped ayah flashes as the choice reaches it. Nothing flashes with animations off.
- **Why:** the owner found the typeset page gave no sign of a touch where the printed page did (2026-12-01).

## D-103: Pages are drawn first; the shimmer only where nothing about the layout is known

- **Decision:** every page is drawn at once (`docs/UI_RULES.md` §5 rules 4 and 9). What is known shows at once;
  what needs the data is in place but inert through the shared `AppInert` (dimmed to `AppTokens.inertOpacity`, deaf
  to touches and the keyboard, silent to screen readers), and comes alive where it stands; the bar says the page is
  loading through `AppPageScaffold(loading: true)`; empty and error cross-fade in. The Qibla page, where this began,
  uses `AppInert` too.
  - **Drawn first, inert, from the defaults:** the prayer times tab (the next prayer's card and the prayers by name,
    no times), the iqama, tuning and adhan pages, the reminder form (a reminder being changed opens on it once read),
    the view and privacy settings (`SettingsBody`), the Quran index's tabs and search field, and the saved pages'
    header (the reading's name and ring).
  - **Drawn first, no placeholder:** the licences (the catalogue's voices join their section), an adhkar or duas
    section (search, next prayer and heading; the groups fill in), an adhkar group, list and steps sheet, what the
    adhkar offer now on the Tools tab, the prayer guide (search, the table's tile and the note; the «ابدأ من هنا» card and the sections fill in), its table
    and its topics, and the Quran search's prompt while the index is built. Each reads bundled data that comes in
    well under `AppTokens.loaderDelay`.
  - **Kept a shimmer, on that part only and inside `AppLate`:** the bookmarks (their number is the person's), the
    saved pages below the header (nothing, all, or the juz and their runs, which depends on what is on the phone),
    and the results of a query typed while the search index is built. The tafsir and occasions sheets keep their
    spinner under their headings, now inside `AppLate`.
  - **Kept, after a moment only (`AppLate`):** the Mushaf reader's placeholder before its first page, and the shimmer
    over a dhikr's Quran passage in `dhikr_card.dart`; both wait on data on the phone, so a quick read shows neither.
    A printed page's artwork placeholder already waited (D-097: the page on screen stays until the next can show).
  - `IndexSkeleton` and `PrayerGuideSkeleton` are removed.
  - **Nothing inert goes unsaid (owner, 2026-12-01):** whatever is inert also says it is loading, after
    `AppTokens.loaderDelay`. The prayer times tab, which has no bar of its own, says it in the shell's bar
    (`AppBarLoading`, shared with `AppPageScaffold`); the Quran index in the reader's sheet shows a spinner where its
    lists will be; the reminders page is inert, with the bar's loader, until the reminders kept are read, so no switch
    acts on defaults that are not the person's.
- **Why:** the owner's rule (2026-12-01): a page never waits blank or grey for its data. A skeleton guesses at a
  shape the page already knows, and flashes on loads too quick to need it.

## D-104: Quran content only from the King Fahd Complex's own files; the typeset reader in every reading

- **Decision:** every text, font, Mushaf page and tafsir is the King Fahd Complex's file, checked against what the
  Complex publishes. The other readings' texts and fonts are its current versions (Warsh and Qalun 2.1, Al-Duri and
  Shu'bah 2.0), not the old copies from a personal mirror. The printed pages are served from the owner's repository
  `elshoram974/mre_quran_mushaf`, where every page of the five readings was compared with the Complex's master
  file, beside the Complex's source files. The typeset reader is set in the reading the printed one shows, with
  that reading's basmala from the Complex's own document of it; the reading is chosen in both modes, so switching
  between printed and typeset never changes it. Its lines break where the screen breaks them.
- **Why:** the owner asked for trusted, official sources only (2026-12-01). The old Warsh text differed from the
  Complex's current one in 79 ayahs. The owner chose text that flows over lines laid out as in print: the Complex
  publishes no word-per-line data.
- **Permission:** one request only, to the Complex (written approval of its fonts and its digital certificate for
  the app); recordings published for public use get none (`docs/LICENCES_AND_REVIEW.md`).

## D-105: Prayer alarms ring as an alarm clock on Android, as a notice on iOS

- **Decision:** the person sets up to 10 alarms, each a number of hours and minutes before or after a prayer
  (sunrise, the Friday prayer on Fridays and the Eid prayer on the Eids too), on chosen weekdays or every day. They
  follow the prayer times as they move. On Android they are kept as their own `AlarmChain` armed with
  `setAlarmClock`, and ring like the clock app: the phone's alarm sound on the alarm volume, looped, with vibration,
  and a screen over the lock screen with Stop and Snooze (10 minutes). They stop by themselves after 5 minutes and
  leave a silent notice. The app declares `USE_FULL_SCREEN_INTENT` for that screen; where Android 14 or later does
  not grant it, the alarm still rings, with a heads-up notice instead of the screen. On iOS, which lets no app ring an
  alarm clock before AlarmKit, they come as Time Sensitive notices, the nearest 6 only, as the prayer alerts take
  most of iOS's 64.
- **Why:** the owner asked for an alarm page by the prayers (2026-12-01), ringing like a real alarm.

## D-106: The alerts are planned again in the background on both platforms

- **Decision:** someone who relies on the adhan and never opens the app keeps every alert. One Dart entry point,
  `backgroundReplan` (`lib/background_replan.dart`), plans the prayer alerts, the prayer alarms and the fasting
  reminders with the saved place; each step on its own, so one failing stops none of the others.
  - **Android:** a persisted job runs once a day (`Replan.ensureDaily`, within six hours). It arms the next alarm of
    every chain again natively, and plans through Dart when the last plan is a day old, retried with back-off when
    it fails. The one-shot re-plans (plan running low, restart, update, time zone, clock) stay.
  - **iOS:** a background refresh (`BGAppRefreshTask` `net.mrecode.mreQuran.replan`, `UIBackgroundModes` `fetch`)
    is asked for after a third of what is left of the planned notifications, never sooner than six hours or later than
    a day (D-187), and each time the app goes to the background. It runs the same Dart
    in a headless engine within iOS's 30 seconds. iOS decides when, and may never run it for an app the person swiped
    away, with Background App Refresh off or in Low Power Mode, so the notice to open the app after the last planned
    alert stays.
- **Why:** the owner asked that the alerts never depend on the app being opened (2026-12-01).

## D-107: Firebase Remote Config from the first release

- **Decision:** the app reads Firebase Remote Config (`lib/core/remote_config/`) for: the update rules of each store
  (`app_update_config`: a full screen below `min_build`, a sheet once a session below `current_version` with
  `show_update`), the store links, the hosts of each Mushaf edition's pages (`mushaf_media_hosts`, every file still
  checked by its SHA-256), editions and features hidden from everyone (`disabled_mushaf_editions`, Hafs never;
  `disabled_features`: `tafsir`, `asbab`), and the privacy policy's address. It is read as the app starts, never awaited, and
  so it never delays the launch; every value has an in-app default that asks for nothing, and an unreadable value falls
  back to it. The store is the installer's (`com.huawei.appmarket` is AppGallery; other Android installs are
  Play; iOS is the App Store). The console template is `firebase/remote_config_template.json`, and a test keeps it
  in step with the keys the app reads. No maintenance switch: a Mushaf that works offline is never shut as a
  whole. No device records in Firestore: that would be analytics.
- **Why:** a released build reads only the keys it knew, so the first release must know how to ask for an update
  and where the stores and the pages are (`docs/REMOTE_CONFIG_PLAN.md`, owner's request, 2026-12-01).

## D-108: Prayer alarms ring the takbir by default, or a sound the person picks, with alarm settings

- **Decision:** each prayer alarm has its own sound: the takbir the app carries (the default: the opening takbir of
  the bundled adhan, a voice without music, `docs/AUDIO_SOURCES.md`), the phone's default alarm sound, or any of the
  phone's alarm sounds, picked from Android's own sound list (`RingtoneManager.ACTION_RINGTONE_PICKER`, silence not
  offered). A sound that cannot be played (removed, or unreadable before the phone's first unlock) falls back to the
  takbir, then to the phone's alarm sound. The alarms share settings, as a clock app's: the snooze (5, 10, 15, 20 or
  30 minutes, 10 by default), what the volume buttons do while one rings (snooze by default, stop, or change the
  volume), and vibration (on by default). The alarms page says when Android 14 or later does not let a ringing alarm
  fill the screen, and opens that setting. The alarms are reached from the prayer times page and from Settings.
  This replaces the phone's alarm sound and the fixed 10-minute snooze of D-105.
- **Why:** the owner asked for a pleasant default without music, the takbir, with the choice of the phone's own
  sounds, settings like an alarm clock, and the alarms in Settings too (2026-12-03).

## D-109: On iOS 26 and later the prayer alarms ring as iOS's alarm clock; notices show while the app is open

- **Decision:** on iOS 26 and later the prayer alarms are set in iOS's own alarm clock (AlarmKit): they ring over
  the lock screen and through Silent and Focus, with Stop and Snooze, and a snooze counts down as a Live Activity
  drawn by the widget extension. The sound is the takbir (`docs/AUDIO_SOURCES.md`, installed in `Library/Sounds`)
  or iOS's default alarm sound; iOS lets no app use the phone's other sounds, the volume buttons or the vibration,
  so the page offers only the sound and the snooze's length. The app asks to set alarms only when the person turns
  one on or saves it, never at launch; refused, the alarms come as notices and the page says so and opens Settings.
  iOS keeps the soonest 60 rings; each plan (opening the app, or the background re-plan of D-106) sets the next
  ones. AlarmKit and ActivityKit are weak-linked, so iOS 15 to 25 run as before (notices, D-105).
- **Decision:** every reminder and prayer notice shows as a banner while the app is open: on Android their
  channels are high importance (an existing channel's importance cannot be raised, so they have new `_v2` ids and
  the old channels are deleted), and on iOS each notice asks for its banner, list entry and sound in the
  foreground.
- **Why:** the owner asked for the alarms to work properly on iPhone, and for the notices to show while the app is
  open too (2026-12-03).

## D-110: The offline Mushaf downloads in parts kept as they arrive, under one notification

- **Decision:** a reading's offline download no longer fetches its two archives whole. The app reads each
  archive's file list from its end (one small HTTP range, kept on the device) and asks the system downloader
  for the runs of missing page files, as HTTP ranges of about 1 MB (a part ends at 4 MB, or where more than
  64 KB of files that are not needed lie between two pages). Each part that arrives is unpacked at once,
  while the others still download: its page files are checked against the manifest and kept, so a stopped
  download keeps every page it brought and the next one asks only for what is missing. The download shows
  one notification for the whole reading: complete only after the last part, an error if any part could
  not be fetched (each tries again 3 times). The notification has no pause button any more (a group
  notification cannot carry one); stopping in the app keeps the pages, and downloading again carries on.
- **Why:** each archive had its own notification, so the small JSON archive said "downloaded" within
  seconds while the 121 MB of pages were still coming, and that word stayed even when the pages then
  failed; and no page could be used until the whole archive had arrived. The owner asked for the pages to
  be kept as they come, while the rest downloads (2026-12-03).

- **Since D-173** the file lists come with the app too, so a download can be asked for with no connection.

## D-111: Narrow rows of words around a Mushaf page; birdsong at sunrise

- **Decision:** the words around a Mushaf page (the surah, the hizb and the juz above it, the page number and its
  arrows below) sit in rows of a fixed 24 dp (`AppTokens.readerLabelBand`), each 4 dp from the page
  (`readerLabelGap`), and the page takes the rest: 56 dp of the screen for them instead of 92. The words follow
  the person's text size up to 1.2 times, where they still fit their row. Their touch targets stay 48 dp: they
  reach past the row into the page's own margin, under the words only.
- **Decision:** while Fajr's alert is on, a notice comes at sunrise, when Fajr's time ends, with a short, clear
  birdsong: one phrase of a nightingale, 3.5 seconds, like a notification's sound (a channel of its own on Android,
  `sunrise_birds`; the sound in `Library/Sounds` on iOS). It is on by default and turned off on the adhan page
  («تغريد العصافير عند الشروق»). The recording is CC0 (`docs/AUDIO_SOURCES.md`). A 30-second dawn chorus was tried
  first; the owner asked for it short and clear (2026-12-03).
- **Why:** the owner asked for the page to look large without crowding its number and the surah's name, and for
  birdsong at sunrise when the adhan is on (2026-12-03).


## D-112: The nearest mosques from OpenStreetMap; a missing one reported as a note

- **Decision:** «أقرب مسجد» lists the mosques around the prayer place, nearest first, from OpenStreetMap
  (`amenity=place_of_worship` + `religion=muslim`), with no key and no server of the app's own: first Nominatim
  (`AppConfig.nominatimSearch`, about a second, but only named mosques, at most 40 a search, no more than one
  search a second), and when it cannot answer the Overpass API (`AppConfig.overpassServers`), which knows every
  mosque but was often busy or took 30 s when tried (2026-12-03). The search starts at 1 km and
  widens to 3 and 10 km until three are found. A mosque opens a sheet with its distance and address and the way
  to it in Google Maps, on foot or by car (a `google.com/maps/dir` link, so no Directions API key either).
- **Decision:** the search radius is the person's to choose («نطاق البحث»: automatic, 1, 2, 5, 10 or 20 km),
  saved with the settings (`settings.mosque_radius`, 0 for automatic). With a radius chosen, every mosque within it
  is listed; when Nominatim gives its 40 at once, the smaller circles are searched too, so the nearest are never
  left out.
- **Decision:** a mosque's sheet shows what the map says of it: a place for wudu (`wudu` or `ablution`), toilets
  (`toilets`), wheelchair access (`wheelchair`), its hours (`opening_hours`), how many it holds
  (`capacity:persons`), its phone and website (Nominatim's `extratags`, or Overpass's tags). Few mosques carry these
  tags yet (taginfo, 2026-12-03: `ablution` on 6 objects, `wudu` on 1), so the sheet says when the map has nothing
  and offers to add it.
- **Decision:** people tell the map what it lacks through anonymous public notes (OpenStreetMap's notes API), the
  only way to write to the map with no account: a missing mosque, or details of one already there, each with what
  it has ticked (wudu, toilets, a women's area, wheelchair access, parking, the Friday prayer) and an optional
  comment, written in English with the tags the volunteers would set. Volunteers check notes and edit the map;
  the change then shows in the app. The app keeps nothing of its own. When a note cannot be sent, the page opens
  OpenStreetMap's own "new note" page at the pin.
- **Decision:** the open notes about mosques within the radius (their text names a mosque, in Arabic or English)
  are listed under the mosques as «بلاغات لم تُضَف بعد», each opening its page on OpenStreetMap. If the notes API
  cannot answer, the list is left out.
- **Decision:** in the Tools tab the features (the nearest mosques, the Qibla, the prayer alarms) sit right under
  the section tiles, under a heading that folds them away; the fold is saved (`settings.tools_features_open`,
  open by default).
- **Privacy:** this is the one feature where the place leaves the device: rounded to three decimals (about
  100 m), with nothing that identifies the person, only when the page is opened. The page says so, and the
  privacy policy (`mre_quran_global/privacy/`) says so. The map's data is credited («© OpenStreetMap
  contributors», ODbL).
- **Where:** a tile in Settings, the Tools tab's features, the Tools search («مسجد», «جامع», «mosque», …), and a home-screen shortcut.
- **Why:** the owner asked for the nearest mosques with directions, and for people to add a missing one, without
  a server or a paid API (2026-12-03). Adding straight to the map would need each person's OpenStreetMap account;
  a note needs none.

## D-113: Maps that work without Google Play services; photos of mosques; foldable search sections

- **Decision:** the pin map (`AppPinMap`) draws Google's map where Google Play services is on the phone, and
  OpenStreetMap's (`flutter_map`, tiles from `AppConfig.osmTiles`, credited on the map) where it is not, such as
  Huawei phones sold since 2019. Android tells which through `MapServices.kt` (`net.mrecode.mre_quran/maps`). On
  such phones the place search and the place's name use Nominatim (`OsmPlaceSearchSource`, `OsmPlaceNameSource`),
  since Android has no geocoder there, and «افتحه في تطبيق الخرائط» opens a `geo:` link, so Petal Maps or any map app
  the person has can take it.
- **Decision:** a mosque's sheet shows its photos: the `wikimedia_commons`, `image` (Commons only) and `panoramax` tags
  of its OpenStreetMap entry, and the photo (P18) of its Wikidata item. Each opens whole, with a link to the page that
  names its author and licence. Photos from other sites are left out: nothing says their licence.
- **Decision:** on the Tools search each section folds under its heading (`AppFoldHeader`), with its count; the
  folds are forgotten when the search closes.
- **Privacy:** on a phone without Google services the typed place name and the map's tile requests go to
  OpenStreetMap; the privacy policy in `mre_quran_global/privacy/` still has to say so.
- **Why:** the app is to be published on Huawei AppGallery, where Google's maps and geocoder do not work (owner's
  request, 2026-12-03).

## D-114: Pause, resume and stop for the offline Mushaf download

- **Decision:** a running reading download shows its percent and size, a Pause button and a Stop button (48 dp
  targets, tooltips, a semantic label on the bar). Stop asks first (`AppConfirmSheet`) and says the pages
  already downloaded are kept; the default button is "Keep downloading". Pause drops the system tasks but
  keeps every arrived part; Resume (and Retry after a failure) asks only for the parts still missing, with no
  second question, and asks for the notification permission again only then (never at launch). States: idle,
  downloading, installing, paused, failed (with retry), partial, ready. A paused or failed state lives in
  memory only: after the app restarts the same download reads as "partly downloaded" with a Resume button, as
  the kept parts are the real record. A cancelled file is not counted as a failure. The bar never runs free
  when animations are disabled.
- **Notification:** tapping it opens Settings > Offline Mushaf (`packNotificationTapsProvider`, a callback
  registered by the downloader when the app listens at start, with no Play services or FCM). Limit: the plugin's
  group notification (D-110) cannot carry Pause/Cancel buttons on Android, and the plugin's own pause cannot
  carry on an HTTP range part, so the buttons are in the app only. A notification with its own buttons would
  need a native foreground service; not built. iOS: a background URLSession notification has no buttons; a tap
  opens the app on the same page.
- **Why:** the owner asked for cancel and pause to exist for pages and readings, in the app and on the
  notification, with the best UI (2026-12-09).

## D-115: Prayer alarms ring like the phone's clock: what they need is asked on their page, and a snooze is shown and kept

- **Decision:** the owner found the alarms not ringing on time (2026-12-09). Cause found by reading the code: on
  Android 14 and later `SCHEDULE_EXACT_ALARM` is off until the person allows it, and nothing on the alarms page
  said so. Without it the chain was armed only with the inexact twin, and a service may not start from the
  background for it, so the alarm came as a silent notice. The alarms page now shows one red card for each thing
  missing, only while an alarm is on, each with the button that asks or opens the right setting, and each goes by
  itself when the app comes back allowed (lifecycle resume): notifications (the permission, then the app's
  notification settings once the phone stops asking), exact alarms, the screen over the lock screen
  (`USE_FULL_SCREEN_INTENT`, D-108), and the battery notice with the maker's auto-start page for Huawei and
  similar phones (D-054). Nothing is asked at launch. When the service still cannot start, the alarm comes as a
  notice on the phone's alarm sound with the full-screen screen, Stop and Snooze, until answered, not a silent one.
- **Decision:** a snooze shows a notice «مؤجّل — سيرنّ الساعة ٥:١٢» (the app's language and digits, written by the
  phone from a template and the ten digits the app sends) with Ring now and Cancel snooze. It is kept in
  device-protected storage and armed again after a restart, a new clock or time zone, or the exact-alarm
  permission given; one that came due while the phone was off rings if it is under 10 minutes late. The notice goes
  when it rings, is cancelled, or the alarms are turned off.
- **Decision:** a prayer alarm with no weekday chosen rings every day, as the form says («بدون اختيار يرن كل يوم»).
  The plan already did this (a test now holds it); the missing rings the owner saw were the permission above.
- **Why:** the alarm must ring on the minute, with the phone locked, and show itself, as the phone's own clock does.
  Store declarations are unchanged: `SCHEDULE_EXACT_ALARM` and `USE_FULL_SCREEN_INTENT` as in
  `docs/STORE_COMPLIANCE.md`; `USE_EXACT_ALARM` stays unused. Not verified on a real Huawei or Android 14 phone.
- **Amended 2026-12-09:** the weekday rule is now one place: `PrayerAlarm.effectiveWeekdays` (empty means all
  seven), with `everyDay` and `ringsOn`, used by `PrayerAlarmPlan.compute` and the list's days line. Checked layer by
  layer: the form text, the default (`{}`), `toJson`/`tryFromJson`/`copyWith` and the repository keep an empty
  choice as empty (an old save without the field reads the same); the plan makes one dated ring a day for 30 days;
  Android (`PrayerAlarmScheduler`, `AlarmChain`, `PrayerAlarmReceiver`, `AlarmRestoreReceiver`) and iOS AlarmKit
  (`PrayerAlarmClock.schedule`, `.fixed(date)`) only ever receive dated rings, never weekdays, so they cannot read
  empty as none, and a ring, a boot, a clock or zone change, or a snooze arms the next stored ring whatever the
  days; no native change was needed. Unit tests: empty equals all seven for every prayer over 30 days, a subset
  is kept, the midnight and clock-change edges, the next ring after a snooze, storage round trip; a widget test
  holds the list's «كل يوم» and the form's next ring. Not run on a device or the iOS simulator. The prayer tests
  assume a Cairo-like time zone, as the existing ones do.

## D-116: The daily adhkar reminders follow the prayers by default: morning after Fajr, evening after Asr, sleep after Isha

- **Decision:** when the person never chose, the morning adhkar reminder comes 20 minutes after Fajr, the evening
  adhkar 20 minutes after Asr (not after Maghrib: the evening list's time begins at Asr), and the sleep adhkar 60
  minutes after Isha (`AdhkarReminderDefaults`, `lib/features/adhkar/domain/adhkar_reminder_plan.dart`). The offsets are
  small: far enough that the person has prayed, near enough to the time of the adhkar. All three reminders stay off
  until turned on.
- **Decision:** each reminder may be changed to another prayer and another distance from it (30 minutes before to 2
  hours after), or to a fixed time of day; the reminders page offers both ("Tied to a prayer" / "At a fixed time").
  A reminder tied to a prayer says so in words ("بعد الفجر بـ 20 دقيقة"), with "الافتراضي" while the person has not
  chosen.
- **Decision:** a reminder tied to a prayer is planned from the real prayer times of the person's place (the method and
  tuning in use) as one notification a day: 7 days ahead on Android, 3 on iOS (which keeps 64 and shares them with the
  prayer alerts). It is planned again when the place, the method or the tuning changes, when the date or time zone turns
  (`ReminderClockWatcher`), and in the background re-plan. A fixed time repeats daily and needs no plan. Until the place
  is known, a prayer-tied reminder comes at the collection's fixed time (`reminderTime` in the manifest).
- **Migration:** what the person chose and what nobody chose must differ. A saved setting now carries `d` (true: the
  default applies; a later change of the default reaches it) and, when chosen, `p`/`o` (prayer, offset) or a fixed `m`.
  A setting saved before has no `d`: if its time is still the old default of the collection (05:30, 17:30, 22:30) it is
  taken as never chosen and follows the new default, keeping its on/off state; any other time is the person's choice and
  stays. A person who had picked exactly the old default time by hand cannot be told apart, and moves to the new default.
- **Why:** the owner asked that morning adhkar come after Fajr, evening adhkar after Asr and sleep adhkar an hour after
  Isha, unless the person sets otherwise (2026-12-09).
- **Amended (2026-12-09):** the owner asked that the prayer-linked adhkar come about half an hour after the prayer,
  not 20 minutes: the morning adhkar now default to 30 minutes after Fajr and the evening adhkar to 30 after Asr (sleep
  stays 60 after Isha). A setting saved as «default» (`d`, which stores no prayer or offset) follows the new default,
  so nobody who only saw the 20-minute one stays on it; one the person chose keeps its value. The after-prayer adhkar
  reminder (`PrayerSettings.afterMinutes`) was already tied to each prayer's time; its default goes from 15 to 30
  minutes (`defaultAfterMinutes`) for the same reason (the adhan, the usual wait for the iqama and the prayer). It
  cannot tell a saved 15 chosen by hand from the old default, so someone who already saved the setting keeps what is
  saved. The Friday Kahf reminder stays at 09:00: it belongs to the day, not to a prayer.

## D-117: One planner for every scheduled notification: priority, a budget, and a saved plan

- **Before:** each feature planned on its own and capped itself for iOS (prayer alerts 47 plus a renewal notice, alarms
  6, fasts 8, adhkar 3 days), but nothing held the total to iOS's 64 pending: the person's own reminders (up to 20
  reminders with 14 moments each, all repeating) and the weekly ones were not counted at all, so iOS could drop
  notifications by its own rule (the farthest in time), whatever they were. Nothing was saved about the plan. What
  re-planned already: the app's start and return (`ReminderClockWatcher`), a moved clock, zone or date, the place, method
  and tuning, a settings change, the Android background job (boot, package replaced, time, zone, date, daily) and iOS's
  background refresh (6 to 24 hours later at best, D-187).
- **Decision:** `PlannedReminderScheduler` (`lib/core/notifications/`) wraps the plugin scheduler, so every notification
  that goes through `ReminderScheduler` (adhan and prayer alerts, alarms as notices, iqama, before-prayer, sunrise,
  adhkar after prayers, morning/evening/sleep, weekly, Friday, fasts, custom reminders, any new one) is a *wanted*
  entry (`NoticeEntry`), and the phone is given only the best `NoticeBudget` of them (iOS 64 minus one slot for the
  "open the app" notice; Android 300, only to keep the plugin's list sane, as the adhan and the notice before a prayer
  run on native alarms that do not count).
- **Order (`NoticePlan.select`):** what is due in the next 24 hours first, then the rest, each by priority and then
  time. Priority: alarm, adhan (alert at prayer time), before-prayer, iqama, adhkar (including after-prayer and weekly),
  the person's reminders, sunrise, fasts. A repeating entry counts at its next firing. So a tomorrow-morning adhkar is
  not pushed out by an adhan six days away, and a flood of low-priority ones never takes an adhan's place.
- **Nothing lost:** an entry that did not fit stays wanted (and saved). `replan()` hands it to the phone when earlier
  ones have fired: on the app's start and every return, after a moved clock/zone/date, at the end of the background
  re-plan. A feature that plans again replaces its own entries by their stable ids; an unchanged entry is not touched.
  An entry whose time has passed is dropped and never given again (re-plan, reboot, restore). The notice to open the app
  (iOS) comes one minute after the last notification the phone was given, while some are held back.
- **Saved** (`notifications.plan.v1`): the wanted entries, the stamp of each one the phone holds, the end of the plan
  and the UTC offset it was made in. After a kill or a reboot nothing is doubled (same id, same stamp: no call); a
  phone that lost its list is given it again; a changed offset gives every repeating entry again, as the phone keeps
  them at the hour of the zone they were given in.
- **Kept as it was:** each feature's own reach (days ahead, its own iOS cap) stays and now serves as its share; the
  alarm-clock (AlarmKit/native) and the native adhan paths are outside it. The 3-second test notice of the adhan page
  goes through it too and is dropped when it has fired.
- **Not possible:** iOS runs no code when a notification fires, so held-back entries wait for the app, or iOS's
  background refresh, whichever comes first. Huawei without Google services: nothing here uses them.

## D-118: The reminders the person makes can follow a prayer, like the adhkar's

- **Why:** a person who makes his own dhikr reminder wants it around the prayers ("10 minutes before Maghrib", "30
  minutes after Fajr"), not only at a clock time, as the built-in adhkar reminders already allow (D-116).
- **Decision:** a daily or weekly `CustomReminder` has a mode: fixed times (as before) or tied to a prayer
  (`prayer`: Fajr, Dhuhr, Asr, Maghrib, Isha; the app has no sunrise anchor), with `offset` minutes before (negative) or
  after (positive), chosen from `AdhkarReminderDefaults.offsets` (-120 to +120 in steps; stored values are cut to
  `ReminderSetting.maxOffset`, 180). A monthly reminder follows no prayer. Weekly keeps its days; daily is every day.
  The model has no repeat count, so none is added.
- **One implementation:** the planner is `AdhkarReminderPlan.compute` (prayer times of the saved place, method and
  tuning, yesterday included for a time past midnight), reached through `CustomReminder.planFromPrayer`, which only
  adds the weekday filter (the day the prayer belongs to). The editor is the shared `ReminderTimingEditor` (mode,
  prayer, offset selects), used by the adhkar rows and the reminder form; the words come from
  `reminderPrayerTiming`, so the list shows "every day · 10 minutes before Maghrib" in the app's digits.
- **Planning:** one `scheduleOnce` per day for the coming days (7, 3 on iOS, as D-116), id
  `custom:<id>:<dayOffset+1>`, so an edit replaces by id; every id goes through the central planner (D-117), which keeps
  the budget. It plans again when the place, method or tuning changes (the provider watches the prayer state), at the
  app's start and return and on a moved date, zone or offset (`ReminderClockWatcher` rebuilds it), and in the Android
  background re-plan and iOS background refresh (`reschedule()`).
- **No place yet:** it comes at its stored fixed `times` (9:00 for a new one), repeating, until the place is known, as in
  D-116. Those times are kept while it is tied, and not asked for in the form.
- **Migration:** nothing to migrate: `p` and `o` are absent in what was saved before, which reads as fixed times, and
  toJson writes them only when tied.
- **Not verified:** no device or iOS run; the plan is covered by unit and widget tests with a fake scheduler only.

## D-119: Prayer alarms: a quiet notice before each ring with a way to skip it, a ten-minute timeout, and a check of what ringing needs

- **Asked:** the owner wanted the alarm complete: a notice before it, as the phone's clock shows, real alarm behaviour when
  it rings, and each alarm able to be switched off without deleting it.
- **Decision (notice):** a setting for every alarm, «إشعار قبل المنبه»: off, 10, 30 (default), 60 or 120 minutes
  (`PrayerAlarmOptions.upcomingMinutes`). That long before a ring a quiet notification says «منبه الفجر الساعة ٤:٥٠ ·
  يرنّ بعد ٣٠ دقيقة» (app language and digits). It goes at the ring, by a time-out as well, and when the alarm is
  switched off, deleted or the ring skipped. A ring planned when already inside the window (made sooner than the lead)
  shows the notice at once, with the minutes that are left, rounded up (`AlarmRing.minutesLeft`).
- **Android:** native, with the alarms, no Google services. A second `AlarmChain` (`prayer_alarm_notices`, one system alarm
  armed at a time) fires at each notice's moment; `PrayerAlarmScheduler` posts it on a minimum-importance channel
  (`prayer_alarm_upcoming_quiet`: in the shade, no status-bar icon) with the button «إيقاف المنبه اليوم». Skip takes that one ring out of the alarm chain (`AlarmChain.drop`) and remembers its key and
  moment (`prayer_alarm_skipped`, in boot-safe storage), so a re-plan of the app does not bring it back; the next day's
  ring is not touched; editing the alarm to another time rings it (the remembered moment no longer matches). After a
  restart, a new clock or zone, `AlarmRestoreReceiver` arms the notices again and shows the ones whose window has begun.
- **Amended 2026-12-09:** the notice puts no icon in the status bar (minimum importance; the first channel is removed, since
  a channel's importance cannot be changed); its button reads «إيقاف المنبه اليوم» (it is the same one-ring skip: the next
  day still rings); a tap on it, on the snooze notice and on the system clock's next alarm opens the alarms page
  (`ReminderPayload.prayerAlarms`).
- **iOS:** one notification per ring for the soonest four (`upcomingLimit`) through `PlannedReminderScheduler` (alarm
  priority, silent), ids `PrayerAlarmPlan.firstNoticeId` and after, cancelled with the rings. Not possible on iOS: a Skip
  button (no code runs when a notification's button is pressed, so it could not take the ring out of AlarmKit), removing
  the notice when the ring comes (it stays until swiped away), and a notice for a ring already inside its window. Also
  used where the alarms come only as notices (iOS before 26).
- **Real alarm, checked by reading the code (no change):** full-screen screen over the lock screen with the screen on
  (`PrayerAlarmActivity`, `setShowWhenLocked`/`setTurnScreenOn`, full-screen intent); alarm audio stream
  (`USAGE_ALARM`, so it plays in silent and vibrate, on the alarm's volume), looping player with a wake lock; vibration
  loop; Stop and Snooze buttons and volume keys; `setAlarmClock` (status-bar icon, next alarm in the system clock,
  survives Doze); a twin inexact alarm if exact alarms are taken away; boot, update, clock and zone re-arm
  (`AlarmRestoreReceiver`, also before unlock). **Changed:** the ring went quiet by itself after 5 minutes; it is now 10,
  as the phone's clock does, and the notice stays silent as a missed alarm.
- **Switch per alarm:** the model already had `enabled`, the list a switch on each row. Now the switch is named by its
  alarm for screen readers, an off alarm reads «متوقف», and an alarm that is on shows «يرن بعد ذلك …» (its next ring in
  30 days) on its row, none on an off one. A disabled alarm plans nothing: no ring, no notice, nothing handed to
  Android or iOS; switching on plans again at once. An empty weekday choice means every day, as before.
- **Not verified:** no device or iOS run. Android Kotlin compiles (`compileDebugKotlin`); the notice chain, Skip, restore
  and the time-out have no Kotlin test. Dart: the lead maths (midnight, sooner than the lead), disabled alarms,
  the setting and the switch (ar/en, dark, large text, compact/medium/expanded) and iOS notices are unit and widget tests.

## D-120: Recitation: one ayah at a time from EveryAyah, kept on the phone only once heard, by reading (qira'a) and reciter

- **Asked:** the owner wanted the Quran read aloud, ayah by ayah or as a whole, with many reciters and readings, working in
  the background with a media notification, usable offline, and easy above all (in a car, before sleep).
- **Source:** [EveryAyah.com](https://everyayah.com), one MP3 per ayah (`data/<folder>/SSSAAA.mp3`), with every reciter's
  folder listed in `data/recitations.js`. The owner chose it over hosting the audio in `mre_quran_global` (a whole Quran
  is about a gigabyte for one reciter, too much for GitHub Pages) and set the licence check aside for this feature. This is
  an exception to "host every file the app downloads in `mre_quran_global`" in `AGENTS.md`; the address is kept in
  `AppConfig`, so a mirror can replace it. No file is checked by SHA-256, because none is catalogued: a download is
  accepted only when its byte count equals the server's `Content-Length`.
- **Numbering:** the files follow Hafs's count of ayahs even for the Warsh reciters (checked: surah 2 has 286 files,
  Al-Fatiha 7). A Mushaf edition's ayah is turned into its Hafs ayah or ayahs with the same map the tafsir uses
  (`hafsMapProvider`), so a Warsh ayah that holds two Hafs ayahs plays both clips in order.
- **Readings:** the reading you listen to is separate from the Mushaf edition. It follows the edition when that reading
  has reciters, and the person can choose another one anywhere a recitation is controlled. Only Hafs and Warsh have
  reciters now; a reading with none is not shown. Each reading remembers its last reciter.
- **Storage:** playing an ayah that is not on the phone streams it and keeps the file (`recitation/<reciter>/SSSAAA.mp3`
  in the app support folder). A file is moved in only when complete, so a broken download never counts. The least recently
  played files go first when the cap the person sets (1 GB by default, can be off) is passed. Settings show the space by
  reading, reciter and surah, and delete at each level.

## D-121: Recitation player: one gapless queue of ayah clips, started only on the first play, kept running with the screen off

- **Decision (queue):** a recitation is a queue of ayah clips (`RecitationQueue`) played as one gapless playlist by
  `just_audio` (`setAudioSources` and `addAudioSource`). The next clip is appended before the current one ends, and the
  next three are saved in the background. A surah gets its Basmala first, except Al-Fatiha and At-Tawbah, and only for a
  reciter whose Basmala is on the host (`Reciter.basmalaFile`). The Basmala is stored under the reserved key surah 0, ayah
  0 (`AyahClip.basmalaSurah`). The queue goes on to the next surah by itself unless the person turned that off.
- **Decision (start-up):** nothing audio runs at launch. `AudioService.init`, the audio session and the engine are created
  on the first play (`recitationHandlerProvider`), so the start-up measurement does not change.
- **Decision (background):** `audio_service` shows the media notification (title surah and ayah, artist the reciter, album
  the playlist or the reading) with previous, play or pause, next and stop, and the lock screen and headset buttons work.
  `androidStopForegroundOnPause` is false, so a paused recitation keeps its notification and can be resumed from it
  without Android 12+ refusing to start the service again; swiping the app away stops a paused recitation and never a
  playing one. The audio session is "speech" (an adhan or a call interrupts, then it resumes; unplugging headphones
  pauses). `MainActivity` extends `AudioServiceActivity` so the service and the activity share one Flutter engine.
- **Decision (failures):** a clip that cannot be loaded is fetched and saved once; if it fails again its file is deleted
  and the next saved clip plays, or the player shows an error (offline, not found, busy, other) that Resume retries.
- **Not checked:** no device run. The notification, lock screen, headset buttons, Now Playing and the shared engine after
  the activity is recreated need a manual check, and the start-up measurement in `docs/PERFORMANCE.md` should be repeated.

## D-122: Listening from the Mushaf: one tap on a selected ayah, the bar stays until stopped, the page follows unless the person turns away

- **Decision (start):** selecting an ayah shows the recitation bar under the selection bar: the reciter, «استمع» and a
  switch between «آية فقط» and «كمّل للآخر» (kept; the default goes to the end of the surah). «استمع» is also the first
  action of the ayah's menu. While choosing, the bar is the one-row form so the two bars leave the page usable.
- **Decision (bar):** once something plays, the bar stays in the reader after the selection is cleared, until stopped:
  previous, play or pause, next, the clip's progress, the reciter, repeat (×1, 2, 3, 5, ∞) and speed. An error shows a
  plain message with Retry; being offline on an ayah that is not saved says so. No vibration (`docs/UI_RULES.md`).
- **Decision (reciter and reading):** the reciter chip opens a sheet with the readings (Hafs, Warsh) on top and that
  reading's reciters below. Choosing a reading changes only what is heard, never the Mushaf, and a line says so when
  they differ. Changing the reciter while playing keeps the place in the queue (and the position when more than 3 seconds
  in) and keeps a pause paused.
- **Decision (following):** the ayah playing is highlighted like a selection, except that the person's own selection
  wins, and a paused or failed recitation draws none. The reader turns to the page of the playing ayah, but only until
  the person turns or jumps by hand: then it stops following until they tap «تابِع التلاوة» or the recitation reaches the
  page they are on. A followed turn is view-only: it never changes the saved reading position.

## D-123: Listen is a tab of its own, with a mini player on the other tabs, the basmala with the first ayah, and a player that outlives the app's window

- **Decision (tab):** «استماع» is the second destination of the bottom navigation (Reader, Listen, Tools, Prayer,
  Settings). It opens with where the person stopped, a row for the reading and reciter, quick starts, and the 114
  surahs (tap plays at once; «من آية…» starts inside). What was last played is kept (`LastPlayed`, saved at most every five
  seconds and at each pause, skip and stop).
- **Decision (mini player):** while a recitation is active (playing or paused) a mini player sits above the navigation
  on every tab except the Mushaf (which has its own bar), on Listen once its now-playing card is scrolled out of view,
  and at the foot of pushed pages (not car mode, the sleep screen or the adhan). Its close button stops the recitation.
  Tapping it opens the full player with the seek bar, the queue, the reciter, repeat and speed. It hides while the
  keyboard is open.
- **Decision (basmala):** a surah's basmala (except Al-Fatiha's and At-Tawbah's, and for a reciter that has none) is
  played before its first ayah and is one item with it: it is not a row of the queue and the notification names the
  surah and ayah 1.
- **Decision (when the app is closed):** swiping the app away keeps playing, and a paused recitation keeps its
  notification; Stop (in the notification, or the stop button) ends playback and removes it.
- **Decision (direction):** previous and next point the way of the reading in Arabic (next to the left), and the seek bar
  fills from the start side.

## D-124: Recitation: one timeline for the whole queue, passages, repeat that belongs to one queue, and آية الكرسي by Hafs number

- **Decision (seek bar):** the bar spans the whole queue (the surah or the passage), not one clip. Where a clip's length is
  not yet known it is estimated from the letters of its ayah (a seconds-per-letter rate shared by the reciter and pulled
  gently toward a default, so one measured clip does not move the whole bar); lengths are exact once the player has
  measured them, and the total shows «نحو» while any is an estimate. While dragging, the label shows the time and the ayah
  under the thumb.
- **Decision (passages):** `playRange` plays a passage of one surah in Hafs numbering (the Listen page says so under a
  non-Hafs Mushaf). A passage does not continue into the next surah.
- **Decision (repeat):** each-ayah repeat (1 to 99) and speed are saved. Repeating the whole queue (surah or passage,
  ×2 to ×99 or without end) belongs to the queue being played and is forgotten with it, so a passage heard three times
  never changes what the next surah does. A queue that repeats does not go on to the next surah.
- **Decision (numbering):** the recordings are numbered as Hafs, and the Mushaf's ayah is converted. Anything that holds a
  Hafs number (the quick start for آية الكرسي, 2:255) plays by `playHafsAyah`, never by the Mushaf's ayah: under Warsh the
  same number is «لا إكراه في الدين».

## D-125: Passages across surahs and the person's own playlists

- **Asked:** the owner wanted a passage that can run over more than one surah, and playlists the person makes.
- **Decision (passages):** `playSpan` plays from one ayah to another (Hafs numbering) across any number of surahs, with
  each surah's basmala where the surah starts, and does not go on after the last ayah. The passage sheet picks the start
  and the end by surah and ayah, shows how many ayahs it is, and can repeat it or add it to a playlist.
- **Decision (playlists):** a playlist is a name and entries; an entry is a passage (Hafs numbering, may cross surahs)
  with an optional reciter, so one list can mix reciters. Playlists are kept on the device only (one JSON value, at most
  100 lists of 500 entries). Playing one makes a single gapless queue named after the list (the notification's album);
  the queue is a copy, so editing the list while it plays changes nothing. Shuffle shuffles the entries, not the ayahs.
  Entries are told apart by id, so reordering or removing while one plays never marks the wrong row. What was last played
  remembers the playlist and entry; if the list or entry is gone, the surah and ayah are resumed without the name.
- **Decision (making them):** a list is made in two taps (the name is filled in), a passage is added from the surah row's
  passage sheet, the reader's ayah menu (the ayah is converted to Hafs) or the full player, and removing an entry can be
  undone. A failed save or a full list shows a plain message and never fails silently.

## D-126: The adhkar after the prayer come after the iqama and the prayer, not at a fixed distance from the adhan

- **Asked:** the owner wanted the adhkar said after the prayer to be reminded once the prayer is over, not at a fixed
  offset from the adhan (the earlier 30 minutes, D-116 amended, was too soon at Fajr and long after the prayer at
  Maghrib).
- **What existed:** one switch («أذكار بعد الصلاة») reminds after each of the five prayers (`PrayerAlertKind.afterPrayer`),
  opens the `after_prayer` collection, and was planned with the prayer alerts (7 days, 3 on iOS, up to 31 in the month on
  Android), with the same ids, budget and priority (adhkar) as D-117. Nothing was added to the budget: the five
  reminders a day are the same five.
- **Decision:** when the person never chose a delay (`PrayerSettings.afterMinutes` is null) the reminder comes at the
  adhan, plus the wait for the iqama, plus the length of the prayer (`AfterPrayerAdhkarTiming`,
  `lib/features/prayer/domain/after_prayer_adhkar_timing.dart`). The wait is the person's own when the iqama is on for
  that prayer (`iqamaFor`, `iqamaAfter`), and otherwise the usual gaps the iqama page already starts from
  (`PrayerSettings.defaultIqamaMinutes`: Fajr 20, Dhuhr 15, Asr 15, Maghrib 10, Isha 15), so the two never disagree. The
  owner's examples (Fajr 25, Maghrib 7) are within a few minutes of those and were not adopted, to keep one source.
- **Prayer length** (`prayerMinutes`, from the iqama to the salam, with the sunnah prayed right after it in
  congregation; fard rak'ahs at about 2 minutes each): Fajr 6, Dhuhr 12, Asr 10, Maghrib 7, Isha 12. An estimate for a
  typical mosque, not a rule. So without an iqama set the reminder comes 26, 27, 25, 17 and 27 minutes after the adhan.
- **Friday:** the Friday prayer replaces Dhuhr (`DailyPrayer.isJumuahOn`; the app already has no iqama for it, the
  sermons begin at the adhan). The reminder comes 35 minutes after the adhan (`jumuahMinutes`: the prayer ends 30 to 40
  minutes after it in most mosques), whatever the iqama settings say.
- **Ramadan:** nothing changes; Maghrib's gap and length stay.
- **Held back:** the reminder never comes later than 10 minutes before the next prayer's adhan (Isha counts the next
  day's Fajr), and never before the adhan itself. Normal times never reach this; it guards odd places and times.
- **The person's choice wins:** a number of minutes (10 to 60 after the adhan, from the list `PrayerSettings.choices`)
  is used as it is, from the adhan, with no estimate and no hold-back, as the `d` flag of D-116 does for the other
  reminders. The reminders page says «بعد الإقامة والصلاة تقريبًا» with the minutes each prayer gets, and offers the
  minutes to choose instead (`AfterPrayerAdhkarSetting`). Going back to the first option is "smart" again.
- **Migration:** `after` is saved only when chosen, with `afterManual`. A setting saved before has neither `afterManual`
  nor a way to tell a chosen 30 from the old default every setting carried: 30 (or no value) is taken as never chosen
  and follows the estimate; 10, 15 or 20 are the person's own and stay. A person who had chosen 30 by hand moves to the
  estimate and can choose 30 again. The on/off switch is unchanged.
- **Not verified:** the minutes are estimates, not measured in mosques; no device run. Covered by unit tests
  (`after_prayer_adhkar_timing_test.dart`) and a widget test (`after_prayer_adhkar_setting_test.dart`).

## D-127: Sleep timer, car mode, saved audio and a lighter way to fill playlists

- The sleep timer runs for a number of minutes or to the end of the surah or juz, fades the last 30
  seconds and pauses, so the media notification stays and the place is kept. A black sleep screen shows
  the time left.
- Car mode has few, large controls. The Listen page opens it and the sleep timer from two tiles.
- Settings lists the saved recitation audio by reading, reciter and surah, with deletion and a size
  limit (1 GB by default). The reciter that is playing is never trimmed.
- Adding to a playlist never starts playback. Several surahs, passages or lists can be chosen at once,
  and every entry shows its reciter by name.
- The basmala that opens a surah is highlighted in the reader while it is recited.
- A snack bar leaves after three seconds, including one with an action.

## D-128: Places suggested as they are typed, from OpenStreetMap data first

- **Decision:** the map's search suggests places while the name is typed (`AppPlaceSearch`, the one place-search
  widget): after 400 ms without typing, from three letters, in a list that floats over the map, stays clear of the
  keyboard, scrolls under the field and closes on a pick, a tap outside or the back button. A newer question drops
  the one in flight, so an old answer never replaces a newer one. The search key asks at once.
- **Decision:** suggestions come from Photon (`AppConfig.photonSearch`), which allows search as you type under fair
  use; Nominatim's usage policy forbids it. Answers are kept in memory, the request names the app and nothing about
  the person, and the map's middle (rounded to about 1 km) ranks nearer places first. Photon has no Arabic, so no
  `lang` is sent and names come as they are written locally (English is asked for in the English app).
- **Decision:** OpenStreetMap's data is asked first and the phone's own geocoder only when it fails, both to search
  and to name a point (Nominatim, which D-113 used only without Google services). No paid Google API and no key.
  Google's map is still drawn where it can be: the mobile Maps SDK is not billed, and the directions links need no
  key.
- **Decision:** everyday screens name no provider. The maps and the suggestion list carry a small ⓘ
  (`AppMapCredit`) that reveals «© OpenStreetMap contributors» with its link, as ODbL asks; the privacy notes, the
  credits page and the privacy policy keep the names.
- **Why:** the owner asked for suggestions as a place is typed, with cost kept down (2026-12-10).

## D-129: The media notification: previous and next surah, 15 seconds back, and a Stop that removes it

- **Asked:** the owner could not stop the recitation from the notification, jump by seconds or move between surahs there.
- **Found:** release builds had no icons for the media buttons. `audio_service` looks them up by name, so resource
  shrinking removed all of them (`resources.txt`: "not reachable"); on Android 13+ a custom action without an icon is
  refused, and the whole playback state with it. `res/raw/keep.xml` now keeps `@drawable/audio_service_*`. Also, with
  `androidStopForegroundOnPause` false the plugin's stop only cancels the notification, which Android ignores for a
  foreground service that is still bound.
- **Decision (Android, all versions):** previous, back 15 seconds, play or pause, next, stop. Android shows five
  buttons at most, and six were wanted, so forward 15 seconds has no button: the seek bar does it (a headset or watch
  fast-forward key still jumps 15 seconds). Android 13+ places play, previous and next itself and the two others after
  them; the collapsed notification shows previous, play and next.
- **Decision (iOS):** previous, play or pause, next and the seek bar. iOS draws either the track buttons or the skip
  buttons in the same two places, never both; the track buttons were kept and the seek bar covers jumping within the
  surah. iOS has no close button: the system keeps the paused card until another app plays or the app is closed. A stop
  command from an accessory still stops.
- **Decision (what previous and next do):** in a surah queue, the following surah, and back to the surah's first ayah,
  then the surah before. In a playlist, by entry; in a passage across surahs, by surah. A passage inside one surah, or
  a one-entry playlist, moves by ayah. The buttons inside the app still move by ayah. A paused recitation stays paused.
- **Decision (seconds):** 15, the car mode's step (`recitationSkip`), through the whole queue.
- **Decision (Stop):** `RecitationForeground.java` takes the service out of the foreground and releases the plugin's
  wake lock before the idle state is sent, through a channel on the shared engine, so it works after the app is swiped
  away. The service stays in the foreground while paused, as before (D-121). Swiping a paused notification away, where
  the system allows it, also stops.
- **Not checked:** no device run on either system: the buttons' look and order, Stop after swiping the app away,
  Android 13+ and Huawei media panels, the iOS lock screen and CarPlay.

## D-131: The upcoming-alarm notice comes an hour before, and what it dismisses is seen and undone in the app

- **Asked:** the owner wanted a notification one hour before an alarm that shows its time, with a button that stops that
  alarm, as the phone's clock does. Amends D-119.
- **Lead:** the default is 60 minutes (it was 30). The saved key is now `noticeMinutes`; an old saved 30, the earlier
  default, is read as never chosen. The notice says «منبه الفجر الساعة ٤:٥٠» without a countdown, which went stale.
- **Dismissed rings:** only that occurrence goes; every alarm repeats, so there is no one-off to switch off. The
  alarm's row says which ring was dismissed and turns it back on. Switching the alarm off and on, or deleting it,
  forgets it. A ring's key now holds the alarm's prayer and distance, so an edited alarm is a new ring, and a prayer
  time moving a little (a new GPS fix) does not bring a dismissed one back. The notice's own key holds the ring's
  moment, so an alarm moved later on the same day gets its notice again.
- **iOS:** the notification now has a button. It opens the app (nothing else can run there), which takes that ring out
  of AlarmKit and the plan. A ring set less than the lead ahead is told about within seconds, once. Not possible: a
  button that works without opening the app, and removing the shown notice at the ring (it goes when the app next
  plans). The system clock (AlarmKit) has no upcoming notice of its own that an app can add a button to.
- **Not verified:** no device run on either system (buttons with the app killed, after a restart, Huawei battery
  limits, the iOS notification action). A force-stopped app loses its alarms and notices until it is opened.

## D-130: Downloading recitations to listen offline

- **Asked:** the owner wanted a person to download a reciter's audio (chosen surahs, a juz, a passage or the whole
  Mushaf), to be told before a reciter change that needs the internet, and to find what they downloaded again.
- **Decision (what a download is):** an entry (reciter, first and last ayah in Hafs numbering, date, paused), kept on the
  device (`recitation.downloads`). Its files are the same files listening keeps (`recitation/<reciter>/SSSAAA.mp3`, with
  the basmala the passage opens with), so nothing is stored twice and playback needs no new path. The library is «التحميلات»
  (`/listen/downloads`), reached from the Listen and storage pages; new downloads also start from the passage sheet, the
  surahs picked on Listen, a playlist and each of its entries.
- **Pinned:** a recording any entry holds is never removed by the cap or by "clean up old", and does not count toward the
  cap, which now applies to what was kept from listening. Deleting from the storage page removes the entries wholly inside
  what is deleted and pauses the ones reaching past it, so nothing is fetched again unasked.
- **Decision (fetching):** `background_downloader`, as the offline Mushaf uses it (a background `URLSession` on iOS,
  WorkManager on Android, no Google services, so Huawei is the same). A file appears in its place only once whole. One
  entry at a time, oldest first, at most 300 files handed to the system at once, with one progress notification; only
  what is missing is ever asked for. After a restart or a failure the queue is worked out again from the files.
- **Limit:** the batch handed over finishes with the app closed; the next batch is handed over only while the app runs,
  so a download larger than one batch (a long juz, the whole Mushaf) goes on when the app is opened again. A force-stop
  on Android, or swiping the app away on iOS, may stop the current batch too.
- **Decision (asking):** the size is estimated from the letters, the usual pace and the reciter's bit rate, and always
  said. It is confirmed first above 100 MB, or above 10 MB on mobile data (`connectivity_plus`, already part of the
  downloader). With no internet it says so and queues nothing.
- **Decision (reciter change):** while something is queued, choosing a reciter whose voice for those ayahs is not on the
  phone offers «تغيير وتحميل», «تغيير» or cancel with the size; with no internet it says the change cannot be made. No
  question when it is all saved.
- **Not verified:** no device run: background continuation, the notification and the mobile-data check need one on
  Android (with and without Google services) and iOS. The size is an estimate.

## D-132: The privacy policy inside the app, and consent first where it is expected

- **In the app:** the settings open a page that renders the hosted policy (`mre_quran_global/privacy/index.html`)
  natively with `flutter_widget_from_html_core` (pure Dart, no WebView, so the same on GMS, Huawei and Apple;
  `flutter_html` is not maintained as actively, and a WebView needs one per platform). Only the app language's
  `<section lang>` is shown, in the theme's colours. The web address stays one tap away.
- **Kept:** the page declares `<meta name="policy-version">`. It is fetched the first time, kept in the app's support
  folder, and fetched again only when Remote Config's `privacy_policy_version` is higher than the copy held. A copy is
  bundled (`assets/legal/privacy.html`, kept equal by a test), so consent is never impossible offline.
- **Consent first:** for an install from AppGallery, and for Android without Google Play services (in practice Huawei
  and phones sold under the same consent-first rules, however the app got there), the first launch shows only the
  consent screen, before Firebase, Remote Config or any other service starts. Declining explains and closes the app.
  Google Play and App Store installs get no wall: no rule of theirs asks for one for local features and crash reports
  that can be turned off, with the policy in the app.
- **Updated:** for everyone, a version above the one agreed to (or the one the install started with) lays the new text
  over the app with an agree button, only once a page of that version has been had.
- **Collection:** Crashlytics' native auto-collection is off in both manifests; Dart turns it on at start-up by the
  person's choice, which Crashlytics keeps for later launches. This supersedes D-005's "from the first launch": a
  crash before Dart on the very first launch is not reported.

## D-133: Features and contact lines from Remote Config

- `enabled_features` lists the features that are on (`lib/core/features/`). Everything is on unless a readable list
  naming at least one known feature arrives. The Mushaf, its index and the settings cannot be turned off. A feature
  left out is hidden, its routes open the Mushaf, its notifications are cancelled and nothing of it starts. The last
  list is kept on the device for the next start and for the background re-plan.
- It replaces `disabled_features` (never released). A new feature must be added to the console's list before the
  release that holds it.
- `licences` hides the settings entry only: the page stays reachable from the foot of the policy, because the
  licences (CC BY, OFL, MIT, Apache, the publishers' terms) ask that their credit be kept.
- `contact_email` and `contact_whatsapp` give the contact lines, with no value in the app: an empty one hides its
  line. The policy's text still carries both.

## D-134: No licence is named for a recording that has none

- By the owner's choice the app says nothing of permissions for the adhan, iqama, prayer-near and takbir recordings:
  no "pending", no "published for public use", and no claim of a licence or an approval. Their credit and source
  stay. The catalogue carries no `license` for them; `tool/audio/adhan_sources.json` and `docs/AUDIO_SOURCES.md`
  keep the true record, and the licences are still to be obtained. everyayah.com had no such line in the app.
- This hides the status, not the risk: `docs/STORE_SUBMISSION.md` B3 and B4 stand.

## D-135: A mirror for the recitation when everyayah.com cannot serve

- **Asked:** if everyayah.com goes down, another host takes its place and nothing stops.
- **Switch:** mirrors are used only when both hold: Remote Config's `use_recitation_mirrors` is true (bundled
  default true since D-258, so they also serve with no config and where Firebase cannot be reached),
  and everyayah.com failed that very request (HTTP 404 or 5xx, or unreachable while the phone is online). A 429, 403,
  a page answered with 200, or no connection never goes to a mirror. Turning the switch off holds from the next
  request, and takes back downloads queued from a mirror.
- **Order:** everyayah.com first, always. Then Islamic Network's CDN (`cdn.islamic.network`, alquran.cloud) for
  Alafasy, Husary, Minshawi, Hudhaify, As-Sudais, Ash-Shatri and Ar-Rifai, then QuranicAudio's copy of EveryAyah
  (`mirrors.quranicaudio.com/everyayah/`) for those and for Husary (Mujawwad), Minshawi (Mujawwad), Abdul Basit
  (both), Ash-Shuraym, Al-Ghamdi, Ayyoub, At-Tablawi and Ad-Dussary. Saving, saving ahead and downloads do this;
  streaming always names everyayah.com, and a stream that fails is saved this way and played from the phone. Files are
  stored by reciter, so any host fills the same cache.
- **No fallback:** Al-Muaiqly, Al-Budair, Mustafa Ismail and the three Warsh reciters. King Saud University's Ayat
  (`quran.ksu.edu.sa`) carries Al-Muaiqly with a different 001001.mp3, publishes no terms found and often drops
  connections, so it is not used.
- **Checked (2026-12-10):** QuranicAudio's files have the size of EveryAyah's for ayahs across the Mushaf and equal
  SHA-256 on the samples downloaded. Islamic Network's differ only in their ID3 tag: the same audio frames on samples
  of all seven. Its other editions are other encodings or differ (Husary Mujawwad at 2:255) and are not listed.
- **Basmala:** a mirror is asked for the reciter's 001001.mp3, as it has no `bismillah.mp3`. It is the same voice and
  words, though for some reciters another take than EveryAyah's file.
- **Failing mirrors:** a mirror that does not answer, errs, or answers with a page or a stub is asked after the other
  for 5 minutes. In a download, a file everyayah.com failed is asked from a mirror in the next batch.
- **Terms (not a clearance):** EveryAyah states none (B4 in `docs/STORE_SUBMISSION.md`). alquran.cloud allows
  streaming and downloading for personal and educational use and asks for caching; recitations stay the reciters', who
  may ask a commercial product to remove them. QuranicAudio says personal use, not commercial; Quran Foundation's
  developer terms cover its hosts: credit Quran Foundation and the reciter, keep files at most 1 week unless the person
  asked for the download. The app does not enforce that week on clips kept after playing, nor show that credit.


The mirrors are a temporary backup only: everyayah.com is always asked first, a mirror is used only
while it cannot answer a request, with the switch on. A clip saved from a mirror stays in
the same cache.

## D-136: The app icon, and the wide reader's rail and player

- **Icon:** a gold eight-pointed star, lightly filled with its gold, holding an open Mushaf, on navy. The masters in
  `app_assets/icon` are drawn by `tool/app_icon/render_app_icon_test.dart`; `flutter_launcher_icons` makes every size
  (adaptive, themed, iOS dark and tinted). It runs as a global tool: its dependencies clash with the app's.
- **Wide reader:** the Mushaf keeps the rail's width free, even with the rail hidden, so no text lies under the glass
  and the page does not move. The recitation player docks in the bottom row beside the page pills.


## D-137: The map's own buttons, and the place read only on a labelled press

- **Map buttons:** `AppPinMap` draws every button on the map itself: zoom in and out (Google's own zoom controls are
  off, OpenStreetMap never had them) and the page's actions (`AppMapAction`, such as my location or the full page).
  They stand in one column at the bottom end corner, above a strip kept free for the map's logo and credit, so no
  button lies over another or over the attribution in either direction. A short map puts them in two columns, and
  drops the actions that still do not fit; a map too short for the strip shows none. The hint is shown only on a
  map tall enough for it.
- **Nearest mosques** (what the button keeps is changed by D-192): the page opens on the saved place and never reads the phone's place by itself. Its card
  offers two labelled buttons, «use my current location» and «choose a place on the map», in place of a bare
  refresh icon, so the person always sees why the place is asked for. This follows Google Play's April 2026 rule
  that precise location be asked for a visible, one-time action (the Android location button for apps that target
  Android 17); the system button itself waits until the app targets API 37.

## D-138: A download is shown where it was asked, and surahs are picked in one list

- **Asked:** the owner found downloading a surah, and picking surahs to make a playlist, awkward (2026-12-16). A tap on
  download only raised a notice over the list and changed nothing; one surah's download was behind «⋯»; picking
  started only by a long press; a playlist was filled one passage at a time.
- **Decision (downloads):** `SpanDownloadButton` is the one download button of a run, on each surah of Listen and each
  playlist entry: download, then a ring filling as it comes (a tap pauses, another resumes or retries), then the mark
  that it is on the phone. A run inside a larger download shows that it waits or is being fetched, and opens the
  downloads page. «حمّل القائمة» shows the list's progress and pauses it. These say nothing in a notice; downloads
  started from a sheet or the selection bar still say their size, and the size questions (D-130) are unchanged.
- **Decision (picking):** «تحديد» stands beside the surahs' heading (a long press still works). The bar is at the
  bottom, within reach, and picking ends only when cancelled, backed out of or used; unpicking the last surah no longer
  ends it.
- **Decision (filling lists):** `showSurahPickerSheet` (search, tick, one button with the count) adds whole surahs to a
  playlist, with its reciter chip, and chooses surahs to download. A new playlist asks for its surahs right after its
  name. «أضف مقطعًا» stays for a run of ayahs.

## D-139: Nothing scrolled under the iOS bar shows through it

- **Asked:** on an iPhone the title of a pushed page was printed over the page's first paragraph (owner, 2026-12-16).
- **Cause:** two. A page takes `pagePadding` from its own context, above the scaffold that added the floating bar's
  height, so at rest it started under the bar. And the glass kit's soft edge effect is all but clear (about 15%) by the
  middle of the bar, so whatever scrolled under showed through the title.
- **Decision:** `AppGlassBar` is the one iOS top bar, of the tab shell and of pushed pages. It lays the page's paper
  solid from the top of the screen to the bar's foot and fades it out over `AppTokens.pageEdge` below, so a page at
  rest is never washed. Solid, because at 94% the text underneath was still legible behind the title on an iPhone 13
  Pro. A gradient, not a blur: the paper is flat, so a blur would add cost and no legibility. A pushed page starts the
  bar's height down and keeps only the status bar in its `MediaQuery` padding, so `pagePadding` is right from any
  context. A page that does not scroll (the mosques' maps) keeps clear with a top `SafeArea`. The Mushaf has no such
  bar. A pushed page on Android keeps its Material bar and is laid out the same way, or `pagePadding` from the page's
  own context counted the status bar twice and left a gap under the title.

## D-140: The launch screen stays until what was asked for is drawn, after a notification too

- **Asked:** the owner saw the maker's name at the top of the iPhone's launch screen, and, opening the app from a
  notification, no splash and a black screen that stayed a while, on both platforms (2026-12-16).
- **Cause (the name):** Flutter shows the launch storyboard's view again, without its view controller, until its first
  frame. The name hung from the controller's layout guide, so that copy lost it. It now hangs 48pt above the view's
  bottom edge, the same in both.
- **Cause (the black screen):** a tap that opened another screen let the first frame go at once, before that screen was
  open or anything was loaded, which in a dark theme is an empty dark page. And Android 13 and later show the splash
  of a start from a notification or widget without its icon and name unless the theme says `icon_preferred`.
- **Decision:** the launch screen now stays until the screen asked for is open and nothing on it says it is loading
  (every loader and placeholder is a `LoadingSign`; `AppBarLoading` and `AppLate` are ones already), within the same
  4 s limit. Nothing animates under it, so the first frame seen is that screen, whole. The Mushaf is not shown before
  Android has said whether a notice started the app. Android's theme asks for the icon on every start.
  (**Not enough for a notice or a widget:** D-199.)

## D-141: The iPhone widgets fit their size and Larger Text

- **Reported:** on an iPhone 13 Pro (2026-12-16) the small «مواقيت اليوم» showed only the date, and the medium prayer
  card was cut at the top and the bottom. Both came back in a simulator with Larger Text before the change.
- **Causes:** the card was one fixed stack inside the system's margins and its own; text grew without limit and no
  layout gave way; the schedule's rows sat in a `GeometryReader` under a countdown forced to its ideal width.
- **Decision:** every widget pads itself (12 × 10 pt, system margins off) and caps Dynamic Type (`xLarge`, the large
  size `xxLarge`). A layout that is too tall gives way to one with less (`Fitting`, over `ViewThatFits`): the date
  goes before the times, the small schedule lists the next three prayers, and the card's times take one row last.
  The small next prayer is stacked, the medium schedule has two columns, and the gallery shows a sample rather than
  an empty widget.

## D-142: The nearest mosques from Google Maps too, each mosque once

- **Asked:** the owner asked why the mosques come only from OpenStreetMap, to fetch Google Maps' as well, and never to
  list one mosque twice, keeping Google's location (2026-12-16). For mosques this overrides D-128's «no paid Google API».
- **Decision:** where the app draws Google's map (`googleMapsAvailableProvider`), the list also asks the Places API
  (New) Nearby Search for `mosque`, nearest first, with the lowest field mask (Nearby Search Pro) and the app's own
  Maps key and app-restriction headers. One request covers the widest circle; its answer is kept in memory for an hour
  and serves searches within 150 m. Phones without Google services stay on OpenStreetMap alone, as Google's terms
  require. Any failure of Google falls back to OpenStreetMap with a log line; if OpenStreetMap fails, Google's stand.
- **Decision (one mosque once):** `MosqueMerge`: the same name (diacritics, hamza, alef, ta marbuta, ya, article and
  «مسجد/جامع/mosque» aside) within 100 m, or one name holding the other within 50 m, or within 30 m of Google's where
  names cannot be compared (unnamed, or Arabic against Latin). Google's entry and place stay; OpenStreetMap's
  facilities, photos and contacts are kept with it. Different names are never merged.
- **Decision (terms):** «Google Maps» is credited on the list and the sheet; a Google place opens in Google Maps only;
  no note to OpenStreetMap carries anything of Google's (a mosque only Google has offers no «أضِف تفاصيل»). Pending
  OpenStreetMap notes are listed as before.
- **Cost:** 5,000 requests a month free, then US$32 per 1,000 (checked 2026-12-16).
- **Verified (2026-12-22):** the key answers now (it answered 403 `ACCESS_DENIED` on 2026-12-16). On the Android
  emulator, around Tahrir Square the list merged Google's and OpenStreetMap's mosques (14 within 500 m, 38 within
  2 km, none twice by name). Google itself holds entries with different names at one point; they stay apart. The key
  tried has no application restriction; with one, see `docs/GOOGLE_MAPS_SETUP.md`.

## D-143: A prayer calendar, a Hijri month at a time

- **Asked:** a page with the prayer times of the whole Hijri month, moving between months, and the iqama's own row
  under the adhan's in the settings (2026-12-16).
- **Decision (calendar):** `/prayer-calendar`, part of `prayer_times`, reached from the prayer times page and the Tools
  tab (found by its search too, «إمساكية» included). `HijriMonth` in the prayer domain turns a month into its
  Gregorian days with the person's Hijri shift; `prayerMonthProvider` works each day out with `PrayerDay.compute` and
  the same place, method and tuning as today's, one month at a time, only when looked at. Nothing is stored.
  Months run from 1365 to 1499: the `hijri` library's table gives Sha'ban 1364 only 28 days.
- **Layout:** a card a day, never a table that shrinks: the six times go 6, 3, 2 or 1 across by the room the widest
  takes at the person's text size, and the date stands beside them where all fit. The month's name, its Gregorian span,
  the arrows and «اليوم» stay over the days, except on a window under 480 high, where they scroll with them. The cards
  are `AppSurfaceCard` on both platforms: thirty layers of glass would cost too much.
- **Iqama:** the settings row follows the iqama page's switch (`prayer_times`), not the adhan sound's.

## D-144: Following the reciter in the Mushaf, from any player

- **Asked:** while listening, a button that opens the Mushaf on what is being read, the ayah highlighted and the pages
  turning by themselves, also on the reader's floating player (2026-12-16).
- **Decision (from a player):** the mini player, the full player and the Listen page's now-playing card have «تابِع في
  المصحف» (`showRecitedInMushaf`): the page of the recited ayah, following on, with the reader's bars put away: the
  floating player covers the page's last lines, where the recited ayah often is. A tap brings the bars back.
- **Decision (in the reader):** the floating player has a «تتبّع القارئ» toggle. On, pages turn with the reciter; off,
  they stay, even when the recited ayah comes back into view (a turn by hand still rejoins there, as before). The
  «تابِع التلاوة» chip stays for the moment the person is away.
- **Decision (seeing it):** a paused recitation highlights the ayah it stopped on where nothing else is highlighted,
  and a printed page that scrolls (a phone on its side) scrolls to the recited ayah, as the typeset page already did.
  Following still does not move the saved reading place.
- **Mini player:** «next» gives its place to the words under 300 dp of bar.

## D-145: Notifications that are off are said where they matter, with the button that allows them

- **Asked:** every permission button in its right place (2026-12-16).
- **Decision:** the reminders, prayer times, adhan and iqama pages read whether notifications may show, without
  asking. Where they may not and something there is on, a red notice stands first with «السماح بالإشعارات»; once
  the phone stops asking, the button opens the app's settings. It is read again on coming back to the app, and once
  allowed everything is planned again. Opening a page never prompts.
- **Exact alarms:** their warning stands right under the prayer times and above the adhan's switches, and says the
  adhan will not play where it is on: it was below the switches, where it was not seen.

## D-146: The settings in groups, and names that say what a page is

- **Asked:** settings and pages in order and clear, nothing muddled (2026-12-16).
- **Decision:** the settings stand under three headings: *Mushaf and display* (display, the offline Mushaf, the
  recitations' storage), *Prayer* (times and alerts, the adhan sound, the iqama, the prayer alarms, the nearest
  mosque) and *General* (reminders, widgets, privacy). «المواقيت والتنبيهات» leads to the prayer times tab.
- **Names:** the adhan's page is «صوت الأذان» (the tab keeps «الأذان», D-050), and the guide on how to pray is
  «دليل الصلاة», not «الصلاة».

## D-147: Classical tafsirs in tabs beside Al-Muyassar

- **Asked:** tafsirs such as Al-Tabari, each in its own tab, with accurate references (2026-12-16).
- **Decision:** the tafsir sheet has tabs: الميسر (bundled), الطبري، ابن كثير، البغوي، القرطبي، الجلالين. Each names
  the book, its author, the printed edition, the source and its version under the text, and a copy carries the
  book's name. The tab chosen is kept.
- **Downloaded, not bundled:** about 24 MB; a surah comes when it is read and then opens offline. No permission is
  asked. Offline with nothing kept, the tab says so and offers a retry.
- **Only what may be used:** classical works from Quranpedia's licensed data, without the modern editors'
  introductions and footnotes. Contemporary tafsirs (Al-Saadi, Ibn Ashur) wait for written permission.

## D-148: Releases by CI with Shorebird, to closed testing

- **Asked:** updates by CI/CD with Shorebird as the ledger app does them; Google Play is still in closed testing, so
  updates go to closed testing until the owner says otherwise (2026-12-16).
- **Decision:** a push to `production` runs the checks, builds a Shorebird release of the Android bundle
  (obfuscated, symbols to Crashlytics) and sends it with its release notes to the Play track in the repository
  variable `PLAY_TRACK`, `alpha` (closed testing) when unset. Huawei and iOS (Codemagic, TestFlight) are run by hand.
  Dart fixes go out with the patch workflow. The store listing is never uploaded: it is managed in the consoles.
- **Why not production:** moving there is the owner's decision, made by setting one variable.
- Setup and secrets: `docs/RELEASE.md`.
- **Changed (2026-12-23, the owner):** the privacy policy does not name Shorebird; the updater stays on.

## D-149: Teaching children, after a teacher's recitation

- **Asked:** add teaching the Quran to children (2026-12-16).
- **Decision:** a «تحفيظ الصغار» page in the Tools tab: Al-Fatiha, then Juz Amma from An-Nas to An-Naba. A lesson shows
  one ayah, large, and plays from it to the surah's end, each ayah 1, 3, 5 or 10 times (3 at first). The repeat is the
  lesson's own: the person's saved listening choice is untouched. A surah can be marked memorised; that, the teacher and
  the repeat stay on the phone. The feature is `quran_teaching` in `enabled_features`.
- **The child's turn is in the recording**, so the app times nothing: Al-Minshawi with children repeating
  (`Minshawy_Teacher_128kbps`) or Al-Husary with a silence to repeat in (`Husary_Muallim_128kbps`). Both are also
  offered in the reciter lists. Checked 2026-12-16: all 571 files of the lessons answer on everyayah.com;
  QuranicAudio mirrors Al-Husary's byte for byte (sampled) and not Al-Minshawi's.
- **Source and licence:** EveryAyah, under the owner's exception for recitations (D-120): the licence was not checked
  and no checksum is catalogued.
- **For parents:** the section is for a parent teaching their child. The store audience stays 13 and over, so the app
  is not under Google Play's Families policy (`docs/STORE_SUBMISSION.md`).

## D-150: The icon's shortcuts follow what the person uses

- **Asked:** a shortcut for every feature; the feature gone into moves to the top and pushes the others down, and
  only as many as a launcher shows are offered (2026-12-16).
- **Decision:** every feature with a page of its own can be a shortcut. Four are offered, the last used first; until
  something is used they are the prayer times, the adhkar, the Qibla and the reader. A use is opening the page, not
  returning to it. A feature turned off by Remote Config is not offered. The order is kept on the phone only.
- **Consequence:** the reader drops out of the four once four other features were used; tapping the app's icon
  still opens on it.

## D-151: The lesson asks for nothing to be found

- **Asked:** make teaching children easier, for any person however unsure with a phone (2026-12-16).
- **Decision:**
  - The lessons are the fourth large tile of the Tools tab, beside the sections, two across on a phone; they are not
    folded with the features.
  - The lesson's three buttons (the ayah before, play or pause, the ayah after) are large and stay at the bottom; the
    lesson has no mini player of its own to compete with them.
  - The lesson opens at the ayah it was left at, and the list offers «تابع» to it in one tap.
  - A surah heard to its end says «أحسنت!» and offers: mark it memorised, hear it again, the next surah.
  - A change of ayah, teacher or repeat is heard at once while the lesson sounds, and only shown while it is paused.
  - A failure says what happened and offers to try again. The whole download row is the button.
- **The lesson stays apart from listening:** it plays at the normal speed whatever the saved speed is, is not kept as
  the last thing listened to, and the Mushaf does not follow it.

## D-152: The Mushaf stands in the middle of a large window

- **Asked:** on a tablet the Mushaf has an empty strip at one side (2026-12-16).
- **Decision:** where the rail stands beside the pages (D-136) on a window whose shortest side is at least 600, the
  same room is kept free at the other side when the pages stay at least nine tenths of the width they would have
  (`readerFitLeast`). The page, or the spine of two facing pages, is then in the middle whether the bars show or not,
  so nothing moves. A phone on its side keeps every bit of width.
- **Consequence:** on a 13-inch tablet held tall the whole page now fits without scrolling, and on an unfolded phone the
  spine is on the fold. A large tablet held wide with labels beside the rail would lose more than a tenth: its two pages
  keep their size, beside the rail.

## D-153: Everything kept for no internet has one place

- **Asked:** download each tafsir on its own, and one tile in the settings for everything offline (2026-12-16).
- **Decision:** the settings have one «بدون إنترنت» row, leading to a row for the printed Mushaf, one for the tafsirs
  and one for the recitations. Each classical tafsir downloads whole and on its own, is kept surah by surah with its
  checksums (D-120's store), stops and carries on, and is deleted on its own. Al-Muyassar is part of the app.
- **Consequence:** a surah read once is still kept, so a book can be partly on the phone before it is downloaded.

## D-154: The typeset text says it is standing in, all the time it does

- **Asked:** without internet, make it clear the written Mushaf is shown, with a button back to the printed one of the
  same reading, and nothing cluttered (2026-12-16).
- **Decision:** while the text stands in (`textUntilOnline`), a bar over the pages says so, with «المطبوع». It is beside
  the pages, never over the Quran's words. The button shows the printed page when it is saved or downloads now, and
  otherwise says the internet is still not there. The bar replaces the messages that came and went; a message remains
  only to offer another reading that has the page on the phone.

## D-155: Reading icons say reading; Meccan and Medinan have their own marks

- **Asked:** fix the place icons in reading; use proper pictures where an icon does not fit (2026-12-16).
- **Decision:** following the reciter and «أنت هنا» show an open book, not the GPS target; the nearest saved page shows a
  page with a magnifier. A Meccan surah carries a drawn Kaaba and a Medinan one a mosque, in the index and the surah's
  details. The Kaaba is drawn in code (`RevelationMark`), so it needs no image file or licence.

## D-156: The rail stands opposite the system's own column

- **Asked:** no empty strip at the right of the Mushaf in the screenshots (2026-12-16). An unfolded iPhone Duo keeps a
  column down its right edge for the status bar, in Arabic too, where the rail also stood: all the free room was on
  one side.
- **Decision:** on a window whose shortest side is at least 600, where the start edge's inset is wider than the end
  one by `systemColumnMinWidth` (64) or more, the rail stands at the end edge (`railStandsAtEnd`). The column and the
  rail's room then stand one at each side, and the pages in the middle (D-152), the spine on the fold.
- **Not done:** drawing the rail inside the column. The space is the system's, and what it puts there is not ours to
  cover. A notch or a camera cutout is narrower than the threshold and moves nothing.
- **Consequence:** in Arabic on that screen the rail is on the left, where it already is in English.

## D-157: The iPhone widgets wear the same colours as the Android ones

- **Asked:** the widget on the iPhone was not in the app's style, and was slow to show (2026-12-16).
- **Cause of the style:** left at their original colours, the iOS widgets other than the card drew the system's white
  or grey background, while Android and the in-app previews drew green.
- **Decision:** the iOS widgets draw the Android palette (`widget_colors.xml`, `widget_card_colors.xml`): green, navy
  for the prayer card, gold titles and cream text, in light and dark. The widget's own words (tasbih, reset) follow
  the widgets' language, not the phone's.
- **Timeline:** twelve entries ahead (about two days) instead of the whole week: a reload is asked for at the next
  prayer anyway, and every entry is drawn in advance.

## D-158: AppGallery and the App Store get production releases

- **Asked:** what goes up now is production on iOS and Huawei; Google Play stays in closed testing, whose production
  access has not been asked for (2026-12-16).
- **Before:** AppGallery was already submitted for release. iOS stopped at TestFlight.
- **Decision:** a published run of «Release & Deploy» submits the iOS build to App Review (Codemagic workflow
  `ios-release`, released on approval); a draft run uploads to TestFlight only (`ios-testflight`). A push to
  `production` still sends Google Play's closed testing and nothing else: a store release is started by hand.
- **Not verified:** no run yet (no `shorebird.yaml`, store secrets or Codemagic app when this was written). A first
  App Store submission can be refused until the app's page is filled in; the build is uploaded before that step.

## D-159: A changed clock, summer time or zone never breaks the times

- **Asked:** no trouble from time: a person playing with the clock, summer time starting or ending (2026-12-16).
- **Already so:** prayer times and their alerts are moments, not times of day; Android re-arms and plans again when
  the clock or zone is changed (`AlarmRestoreReceiver`, `AlarmChain.clockJumped`); the app plans again on return when
  the zone, offset or date changed; the bundled zone database holds Egypt's summer time.
- **Decision:** the app also plans again when the clock was set back. Nothing measures elapsed time assuming the
  clock only goes forward (sleep timer, saved place, adhkar session, waits and throttles). A slow phone clock no
  longer refuses a new location fix. Days are counted on the calendar, not from hours. In the background, Android
  plans again after any change of the clock, not only when the plan runs low, and a plan dated in the future (the
  clock was set back since) no longer passes for a fresh one.
- **Tests:** they read the machine's clock as a phone in Cairo would, so CI is set to `Africa/Cairo`; the plan is
  checked across both of Egypt's 2026 clock changes.
- **Not covered:** on an iPhone nothing runs for a clock or zone change, so it is taken up when the app is next
  opened or at a background refresh iOS allows; alerts already scheduled still come at the right moment.
- **Found, not fixed (2026-12-16):** places beside the date line (Samoa, Kiritimati) get the prayer times of the
  wrong day; in the far north and south Asr can fall after Maghrib; the bundled zone database is older than some
  phones' (Vancouver, Edmonton, Winnipeg, Havana), so an app reminder there can come an hour off on Android.

## D-160: CI runs the tests of what changed, and keeps one of each cache

- **Asked:** not thousands of tests on every run, and no pile of old versions filling the cache (2026-12-16).
- **Decision:** the checks run `tool/affected_tests.py`: the tests of the features a change is in, since the checks
  last passed. Dependency changes run everything, as does the «all_tests» tick box; «run_tests», ticked by default,
  can skip them, and such a run does not count as one they passed in. `cache.yml` deletes each cache a newer one
  replaced. Codemagic caches nothing.
- **Accepted:** a change in one feature that breaks another's test is not caught until a full run.

## D-161: The app plans only what changed

- **Asked:** not working every alert out again at each opening; performance first (2026-12-16).
- **Was:** each start cancelled and re-planned everything: prayer alerts, adhan, prayer alarms, adhkar, custom and
  fasting reminders.
- **Decision:** `PlanGate` keeps, for each of those, what it was made from: its choices, the point and the minutes the
  height moves the times, the day, the time zone and offset, the notification permissions and the app version. At start
  and on return it is planned only when that differs. It is all forgotten when the clock was set back since the app last
  looked, and on Android when the system dropped the app's alarms (`AlarmWitness`: a force stop, a restart, an update),
  which the app could not tell before. A change made in the app, and the background re-plan, plan outright.
- **So:** the first opening of a day plans once (unless the background already did), to keep the days ahead full; the
  later ones plan nothing.
- **Accepted:** what no input covers (a Shorebird patch that changes the words of a notice) takes effect the next day.

## D-162: Each store's page goes with its release, its texts and pictures chosen apart

- **Asked:** the App Store and Google Play releases went out without their screenshots; every store's page sent from
  the GitHub options, the pictures of one store alone if wanted, AppGallery included (2026-12-16).
- **Was:** the iOS lane read its folders relative to where fastlane runs its actions and found nothing, yet said it had
  uploaded; a Google Play release sent the bundle and notes only; AppGallery's pictures were put in by hand.
- **Decision:** in «Release & Deploy», `store_texts` and `pictures_google_play`, `pictures_huawei`,
  `pictures_app_store` (all on) send each store's page with its release; «Store listing» sends texts, pictures or both
  to the stores ticked, without a release. Fastfile paths are absolute. AppGallery's name is the label under the icon,
  its pictures the first five Play phone ones at 720x1280 and a 216x216 icon, made by `tool/store_screenshots.py` and
  sent through the Publishing API, one call a set so a set replaces the console's.
- **So:** a Google Play `draft` still takes only its notes; an AppGallery page that fails warns on the run and the
  release goes on; an empty picture folder never clears a store's pictures.

## D-163: The isti'adha and the basmala: where they are said, and where they are not

- **Asked:** put the isti'adha and the basmala each in its place in the adhkar and the recitation, and say what was
  done (2026-12-16).
- **Ruling followed** (islamqa 300726, the Permanent Committee quoted on islamweb 198245, islamweb 15871, 94701 and
  4514, Ibn Baz 18938): the isti'adha is a sunna before reciting the Quran, from the start of a surah or from the
  middle, once for one recitation. The basmala is said at the start of a surah, never at At-Tawba; in Al-Fatiha it is
  the first ayah (Hafs numbering), so it is not said twice. An ayah quoted as proof, or said as a supplication or a
  phrase of dhikr, is not recited as Quran, so neither is put before it. Isti'adha on the middle of a surah with no
  basmala is the Permanent Committee's answer; whether the basmala may be said in the middle is disputed (Ibn al-Jazari,
  Dar al-Ifta: allowed; Ibn Uthaymin, the Committee: not said) and the app says it nowhere there.
- **Was:** any passage that began inside a surah always got the isti'adha, so every Quranic supplication (the 29 duas
  of "أدعية القرآن" and the two for the deceased) showed it; a surah recited from its start got the basmala only, and
  the isti'adha only where one flag said so.
- **Decision:** each Quran entry says `recited` (`QuranPassage.recited`, in `tool/adhkar_spec.json`, the manifest and the
  built file; the parser stops on one that does not say). A recited passage (after prayer, sleep, waking, ruqya, morning
  and evening: Al-Kursi, the Muawwidhat, the end of Al-Baqara, the end of Al-Imran, Al-Fatiha) starts with the
  isti'adha, once, and has the basmala before each surah it opens. A passage said as a supplication ("أدعية القرآن",
  "أدعية للمتوفى والوالدين والمؤمنين") has neither.
- **Not decided by the book:** Hisn al-Muslim prints the isti'adha only before Al-Kursi in the morning and evening
  adhkar. The other recited passages get it by the general ruling above, which goes beyond what that book prints.
  Each card has its own, since a card may be opened alone; reading the cards in a row, the isti'adha need not be said
  again.
- **Recitation (audio):** the basmala of a surah is a recording of its own: repeated by itself, then its ayah; next and
  previous step over it. At-Tawba and Al-Fatiha have none to play.

## D-164: The reciter picker lists sheikhs, with a search, stars and how each recites

- **Asked:** choosing a sheikh was hard and disordered: Al-Husary, Al-Minshawi and Abdul Basit were one row for each style
  in one long list; wanted a search, favourites first, a choice of style once the sheikh is chosen, more reciters and
  the most listened to first (2026-12-17).
- **Was:** `RecitersCatalogue.all` as a flat list of 24 recordings, the style written in brackets in the name.
- **Decision:** a `Sheikh` (id, reading, names) has one or more `Reciter` recordings, each with a `ReciterStyle`. The
  picker (`ReciterChooser`, shared by the reciter sheet and the playlist's) lists sheikhs: starred ones first under
  «المفضلة», then the rest in the order of `RecitersCatalogue.sheikhs`, most listened to first. A search matches the
  Arabic or English name and the style names, with the same folding as the other searches. A sheikh with one recording
  is chosen by a tap; one with several opens to show his styles as chips, and the sheikh in use starts open. Stars are
  kept in `RecitationPrefs.favouriteSheikhs` by sheikh id. Eight sheikhs were added from EveryAyah's folders that have
  all 6,236 files and the basmala as a file of its own. No recording was removed.
- **Order:** an estimate from listen counters (`docs/RECITERS.md`), not a survey; the picker does not call it a
  ranking.
- **Not done:** reciters that exist only as a file per surah. The two incomplete recordings were taken out afterwards
  (D-167).

## D-165: A stretch of a recording that belongs to another ayah is stepped over

- **Asked:** with the teacher recording of Al-Minshawi, the children begin before Ayat al-Kursi (2026-12-17).
- **Found:** `Minshawy_Teacher_128kbps/002255.mp3` has the sheikh's first phrase, then the children saying the end of
  2:254 («والكافرون هم الظالمون», 10.05 to 14.99 s), then the children repeating the sheikh's phrase. The end of 2:254 is
  not in 2:254's own file. The recording is as EveryAyah has it. No other ayah of this reciter was found with the same
  fault, but only the Fatiha and Juz Amma were looked at, by a method too noisy to trust (`docs/RECITERS.md`), so others
  may have it.
- **Decision:** a `RecitationSource` may carry `skips` (`ClipSkip`: from, to), taken from `ClipSkips` for the file being
  played (never for a basmala). `JustAudioRecitationEngine` watches the position and seeks to the end of a stretch it is
  in. A stretch starts and ends inside the silence of the recording, so the step is not heard. For now only 9.6 to
  15.4 s of that one file.
- **Cost:** the clip's length and the position shown still count the stretch, a little over 5 seconds for that ayah. The
  step is made by the player's position, reported about every 200 ms, so it is not tested without a device: the stretches
  and the choice of where to go on are tested, the player's seek is not.

## D-166: The children's lessons cover every surah, the first ones first

- **Asked:** the memorising page had only Al-Fatiha and Juz Amma; wanted all of the Quran, and a design that is easy for
  anyone to use (2026-12-17).
- **Was:** `teachingSurahs` was 38 surahs, in a grid with nothing to find one by.
- **Decision:** `teachingSurahs` is all 114, in the order a child is taught: `teachingFirstSurahs` (Al-Fatiha, then
  An-Nas back to An-Naba) and `teachingRestSurahs` (Al-Mursalat back to Al-Baqara). The page opens with one button that
  starts with Al-Fatiha, or goes on from where the last lesson was; a search finds any surah; the two groups are headed
  and each counts what is memorised in it. A lesson shows how far in the surah it is as a bar as well as in words. The
  teachers, the repeat, the basmala as a step of its own and the marks are as they were.
- **Checked:** both teacher recordings (`Minshawy_Teacher_128kbps`, `Husary_Muallim_128kbps`) have all 6,236 files on
  EveryAyah (2026-12-17). Whether each ayah of them is as clean as 2:255 is not known (`docs/RECITERS.md`).
- **Store text:** the memorising line of the descriptions says every surah; it still says nothing about children
  (`docs/STORE_METADATA.md`). The release notes are rewritten at the release.

## D-167: Two recordings that EveryAyah has only in part are taken out

- **Asked:** the owner said to remove them (2026-12-17), after being told what was found.
- **Taken out:** Mustafa Ismail (`Mustafa_Ismail_48kbps`, 2,016 of 6,236 files) and the Warsh recitation of Abdul Basit
  (`warsh_Abdul_Basit_128kbps`, 47 files missing, another ayah division at 2:1). Nothing else.
- **So:** a choice saved for either falls back like any recording no longer listed (`docs/RECITERS.md`); a person who kept
  files of them can still delete them in the storage sheet. Warsh has two sheikhs left.

## D-168: The order the surahs are taught in is the person's to choose

- **Asked:** the surahs of the memorising page began at An-Nas; many begin from the page of Al-Ikhlas, then the page of
  Al-Kafirun; wanted both, by choice (2026-12-17).
- **Decision:** `TeachingOrder` is kept with the progress (`teaching.order`). *Back from An-Nas* is as D-166 says.
  *From the last page* goes back one page of the Mushaf at a time, each page as it is read: Al-Ikhlas, Al-Falaq, An-Nas
  (page 604), then Al-Kafirun, An-Nasr, Al-Masad (603), Al-Quraysh, Al-Ma'un, Al-Kawthar (602), and so on; the rest of the
  Quran after Juz Amma goes back by page in the same way. Al-Fatiha is first in both. `TeachingPath` makes the list from the
  page each surah starts on, and "the next surah" at the end of a lesson follows it. The plain order is the default.
- **Not known:** whether the curriculum the owner means puts Al-Kafirun straight after Al-Ikhlas (the surahs of a page
  taken together here, as a Mushaf page holds them).

## D-169: The adhkar are checked against the order of Hisn al-Muslim, and what was missing is added

- **Asked:** the owner felt the order of the adhkar, above all after the prayer, was incomplete, with adhkar and duas
  missing (2026-12-17).
- **Order, checked:** the after-prayer list (variant 10) follows chapter 27 of Hisn al-Muslim: istighfar three times and
  "اللهم أنت السلام"; "لا إله إلا الله وحده… اللهم لا مانع"; "…لا حول ولا قوة إلا بالله"; the three tasbihs and the
  completion of the hundred; Ayat al-Kursi; the three surahs; the ten tahlils. Sleep and morning/evening follow the same
  book. Nothing was moved.
- **Added to the after-prayer list:** "اللهم إني أسألك علما نافعا ورزقا طيبا وعملا متقبلا", after the Fajr salam only
  (Ibn Majah 925, graded sahih by Al-Albani), shown only after Fajr like the ten tahlils are only after Maghrib.
- **Added to the Hisn chapters** (`manual` in `tool/hisn_config.json`, each cut from its hadith and graded by the build):
  in the prayer, "سبحان ربي العظيم" and "سبحان ربي الأعلى" (Tirmidhi 262, Abu Dawud 871; the chapters had the longer
  tasbihs but not these), "ربنا لك الحمد ملء السماوات…" (Muslim 477), "رب اغفر لي" and "اللهم اغفر لي وارحمني…" between
  the sujuds, the whole prayer on the Prophet (Bukhari 3370), the four things to seek refuge from before the salam
  (Muslim 588), "اللهم إني أسألك بأن لك الحمد…" (Abu Dawud 1495); "الله أكبر كبيرا…" (Muslim 601); "سبحان الملك
  القدوس" after the witr (Nasa'i 1732, Abu Dawud 1430); the light dua on the way to the prayer (Muslim 763); "اللهم افتح لي
  أبواب رحمتك" on entering the mosque (Muslim 713); the wind (Muslim 899) and "صيبا نافعا" (Bukhari 1032).
  `107` duas in `62` chapters (was 93 in 57). A manual dua may name the index `item` it stands for, so it sits where the
  book puts it.
- **Not added, and why:** the ten tahlils after Fajr (Tirmidhi 3474 is graded weak in the data, so the build stops on
  it; only the Maghrib one stays); "اللهم أجرني من النار" seven times (weak); the dua at the closing of the dead man's eyes
  (it names Abu Salama and the app cannot put another name in); the 128 entries the matcher left out are still left out
  (`tool/build_hisn.py` lists them), most of them duas whose hadith is in Ahmad or Ibn Hibban.
- **Count of the tasbih in ruku' and sujud:** three is kept; the hadith that gives it (Tirmidhi 261) is weak, so the
  line under the dua says that the scholars hold three to be the least, as Tirmidhi reports, and does not cite that hadith.

## D-170: The forty hadith of an-Nawawi get a page of their own

- **Asked:** the owner said the app should have a section for the forty hadith, with good things in it (2026-12-17).
- **Decision:** `arbaeen` is a feature (Remote Config `arbaeen`), a tile beside the lessons in the Tools tab. It reads
  the 42 hadith of the `ara-nawawi` edition of hadith-api, cut into who narrated it, the saying and the takhrij
  (`tool/build_nawawi.py`, checksum-checked, `docs/ARBAEEN_SOURCES.md`). It has the hadith of the day, a button that
  goes on from where the person stopped, a search, a page for each hadith with a swipe to the next, copy, share, a mark
  for what is learnt, and a test that hides the parts of the saying until touched.
- **Not done, on purpose:** no explanation, translation or grading, as none has a source and licence recorded; the
  page says the text only.
- **Needs the owner:** Remote Config's `enabled_features` published in the console lists the features that are on, so
  `arbaeen` must be added there for people to see it. The template in `firebase/` has it (do not `firebase deploy` it,
  `docs/CI_KEYS.md`).
- **Not known:** whether each saying begins at the right place for every hadith is checked by the build only as far as
  the anchor being in the text; the titles on the list are the first words of the saying, so a long story (2, 24, 29)
  begins with its first words, not a name.


## D-171: GitHub does not wait for Codemagic, and a listing has no sources list

- **Asked:** the owner (2026-12-17). GitHub's minutes are not paid for, so a job that only watches Codemagic uses
  up the monthly quota for nothing; and the closing part of a description (the sources, the line saying the app is
  not affiliated with the King Fahd Complex, the line asking to report a mistake from Settings) is of no use there.
- **Decision:** the `deploy_ios` job of `release.yml` starts the Codemagic build, writes its link in the run's
  summary, and ends (10 minutes at most). `tool/wait_for_codemagic.py` is removed. The result of the iOS build is read
  on Codemagic, not on GitHub: a failed iOS build no longer turns the GitHub run red.
- **Listings:** the four descriptions end after the privacy lines. `docs/STORE_METADATA.md` says so and
  `tool/validate_store_metadata.py` refuses a "Sources" heading, a non-affiliation line and a "contact us from
  Settings" line. The credits stay on the app's licences page. The non-affiliation sentence is now nowhere in the
  app or the stores.

## D-172: The printed Mushaf is offered for download, and leaving the offer is warned of

- **Asked:** people should know why the typeset text shows up without the internet, that the printed Mushaf is saved
  page by page, and how the two differ (2026-12-20). It replaces the offline hint of D-041, which never reached a
  Hafs reader.
- **When** (`PrintedReminder`, `PrintedReminderMemory`), with the reader on screen, each at most once a run:
  - on the first opening, and on an opening after the internet was missed, until it is offered with the internet there;
  - when a page cannot be had offline (Hafs turning to text, or another reading's page failing);
  - when the internet comes back and the printed pages with it;
  - on the third opening in a row on the typeset text, the person's own choice of it included.
- **Not** while the reading is whole on the phone or downloading, nor after "don't remind me again". The hint has a new
  name (`printedMushaf`), so turning the old offline hint off does not silence this one.
- **The sheet** offers the download of the reading being read with its size, and says offline that the download
  starts by itself once the internet is back (D-173). Put away in any way, it is followed by a warning dialog
  (`AppWarningDialog`, the app's first dialog, asked for by name; the system's alert on iOS): offline, only the pages
  opened online will show.
  Choosing the download from text also shows the printed Mushaf, when the page can be had.
- **In bold,** wherever the two are explained (the sheet, the warning, the display options, the offline Mushaf page):
  the printed Mushaf looks like the real one; the typeset text breaks its lines differently and its pages end short of
  the full width (`printedVsTyped`).

## D-173: A reading asked for without the internet waits for it, with the system

- **Asked:** tapping *Download* offline must not fail; it should be a background job that downloads once there is a
  network (2026-12-20).
- **The system waits, not the app.** WorkManager (Android) and a background `URLSession` (iOS) already hold a download
  until there is a network, with the app closed. Only planning the parts (D-110) needed the server: each archive's
  file list is read from its end. Those lists are now bundled (`<edition>_index.json`, `tool/build_svg_index.py`,
  keyed by the archive's SHA-256, `docs/QURAN_SOURCES.md` section 14). The server is still asked first; the bundled
  list serves when it cannot be reached; with neither (another host's archives), the archive is asked for whole.
- **iOS** gave such a download up after the plugin's four hours; it now holds it for seven days.
- **Dropped downloads** (iOS does it when the app is swiped away) are asked for again when the Mushaf next opens: the
  request is kept beside the pages (`wanted.json`) until every page is on the device or the person pauses, stops or
  deletes it. No permission is asked then.
- **Said:** a snack bar as soon as it is queued, and *Waiting for the internet* on its tile. The request is kept and
  said before the parts are handed over, which takes seconds: closing the app meanwhile does not lose it. Choosing
  it from the typeset text brings the printed pages back once they can be had.
- **Wi-Fi with no internet behind it** (a quota used up): Android counts the phone connected but holds the job until
  the network works, so nothing moves and nothing fails. When the phone says it is connected, the app asks whether
  the network leads anywhere (`serverAnswersProvider`: on Android the system's own judgement, `NetworkState.kt`,
  answered at once; elsewhere a `HEAD` to the archives' server, 5 s at most). If not, the download is said to wait,
  as with no connection, and the app's file lists are taken without waiting for the server.
- **Not covered:** a mirror host (Remote Config `mushaf_media_hosts`) that serves the same bytes but no HTTP ranges,
  asked offline, would be asked for parts; the mirrors must serve ranges.

## D-174: A reading is unpacked as it arrives, says why it stopped, and its words are above the sheets

- **Asked** (2026-12-20): opening the app after a background download must not wait for the unpacking; a broken
  download carries on from where it stopped; a failure of the internet is said as one; no message hides behind a
  bottom sheet; assets are listed by folder.
- **Unpacked part by part:** each task's `onTaskFinished` unpacks what arrived (`pack_unpacker.dart`), with the app
  closed too. Android runs it in an engine with no plugins, so the task carries the files folder with it. A part with
  no kept file list is left for the app, which unpacks too; each tolerates the other having been there first.
- **Carried on:** what arrived stays. Only the missing parts are asked for again: when the app opens or comes back,
  or by *Retry* on the message.
- **Said:** a part that waits for a connection shows as waiting. A download that ends failed says so on its tile and
  in a snack bar with *Retry*, naming the internet when the connection was the cause.
- **Tried again with the app closed (Android):** the downloader gives up a part the connection failed and retries only
  inside the app. While a reading is asked for and not all here, a `JobScheduler` job runs about every 15 minutes,
  only with a network that works and kept through restarts (`DownloadsJobService.kt`): it starts Dart with no screen
  (`lib/background_downloads.dart`), which asks again for what the system no longer holds, and cancels itself once
  nothing is wanted, or after 7 days. iOS needs none: its download session waits and tries again itself. A stopped
  download is also taken up when the app comes back to the front.
- **The words:** every message about a stopped or waiting download says the request is kept and will be tried again
  once there is internet (the owner's wording).
- **Snack bars over sheets and dialogs:** a `Scaffold` draws them below any modal route. While one is open,
  `SnackBarsOverModals` gives them another above the navigator, which takes touches only on the snack bar.
- **Assets:** `pubspec.yaml` names folders; a file is named only where its folder holds others that stay out of the
  app.


## D-175: A recording that runs into its neighbour is cut, and half an ayah plays from where it divides

- **Asked** (2026-12-20): in some ayahs of the other readings the beginning is heard again, as if the timings were
  wrong.
- **Found:** the app has no timings: every ayah is its own EveryAyah file, cut by them from a recording of the whole
  surah and numbered as Hafs counts. The same words come twice for two reasons.
  1. A cut made late. The end of every file was compared, sample by sample, with the start of the next
     (12,472 files of the two Warsh reciters, a smoothed signal so that a cut between two samples hides nothing):
     eleven files of Yassin Al-Jazaery end with the very sound the next begins with (19:30 for 10.3 s, 18:23 8.8 s,
     42:32 7.4 s, 47:20 4.9 s, 48:18 1.8 s, 79:23 1.2 s, 37:141 1.1 s, 37:126, 37:105, 21:69, 30:4), none worth a cut
     in Ibrahim Al-Dosary. Copies of 0.34 s or less scoring under 0.95 (21:93, 24:56, 23:97, 107:4) and the
     weaker matches were left alone: they are not proved.
  2. A reading that counts one Hafs ayah as two (20 in Warsh and Qalun, 20 in Duri, `riwayat/*_hafs.txt`). Each of
     the two ayahs played the whole file, so the second began again from the first words (Warsh 2:254 played 2:255
     from «الله لا إله إلا هو»).
- **Decision:** `ClipCuts` (`data/clip_cuts.dart`) says where a reciter's file stops (`_ends`) and where the second
  ayah of a split one begins (`_splits`). `RecitationSource` carries `start` and `end` and the engine plays a
  `ClippingAudioSource`; the file is not changed. A `RecitationItem` has a `half`; `ClipMap.halfOf` and
  `editionOf(half:)` turn the Mushaf ayah into the half and back; `playAyah`, `playFromAyah` and `playSpan`
  (`fromHalf`, `toHalf`) use them, so the highlight follows the half. The place kept for a resume is a place in the
  whole file, which is what a resume plays; `ClipLengths` counts the part, not the file.
- **How the splits were found** (40: 20 ayahs, 2 reciters): the word times of a transcription (Whisper
  large-v3-turbo, on the maker's machine, nothing of it ships) placed the cut in the pause after the first ayah's
  last word, or the quietest moment near it; both halves were then transcribed again and each ends and begins on the
  right words. Ibrahim's are in pauses of 0.8 to 1.2 s; thirteen of Yassin's in pauses of 0.1 to 1 s, seven where he
  goes on without one.
- **Not covered:** the Hafs reciters were not scanned for copies, and a Qalun or Duri Mushaf hears them, so there a
  split ayah still plays whole. Duri's own twenty differ from Warsh's, so the Warsh reciters' splits serve it only
  where they agree. A file that lost its end to the next one, with no copy, is found only by transcribing every
  file. mp3quran has whole-surah recordings with ayah times, in the reading's own count, for both Warsh reciters
  (every surah's count and order checked; Ibrahim's end times overlap in 43 surahs, up to 58 s, so only the
  start times could be used): not used here.
- **Checked** (Android arm64 emulator, iOS simulator; a throwaway probe, not kept): `end` and `start` are honoured on
  both: 18:23 plays to 8.66 s, 30:4 from 2.12 s lasts 8.85 s, 2:255 of Ibrahim in two parts is 11.61 s + the rest
  (Android: 65.59 s, no gap, total equal to the whole file's; iOS: 67.99 s = 79.60 s - 11.61 s). Ibrahim's files are
  variable-frame MP3 labelled 128 kbps (2:255: 79.43 s true): Android reads the length as a constant bitrate
  (77.2 s) and seeks by it, iOS reads the true time. Where Android's seek lands, measured for the 40 splits, is at
  most 0.12 s from the written point (Ibrahim; Yassin 0.03 s), inside the pauses, so no correction per platform. A
  cut by `end` alone starts at the file's start and is exact.
- **Later, the other Hafs reciters** (2026-12-22): every file of the 28 EveryAyah Hafs voices of the list was compared with
  the next one (the scan of this decision, run again with a speech-level floor so a hum does not count). Maher Al-Muaiqly
  has seven files that carry the next ayah's first words (7:199 by 12.7 s, 22:46 by 13.1 s, 23:107, 25:51, 34:24,
  35:18, 44:50): each is cut at the middle of the pause before them (`_ends`, `muaiqly/…`). Not cut: Husary's
  mujawwad 2:177, 11:102, 40:62 and 83:31 (0.4 to 0.7 s, inside the silence at the end of the file, nothing to hear),
  Minshawi's teacher (the children's repeat is the lesson, `ClipSkips`), and hits of 0.3 to 0.4 s that Matroud, Ajmi,
  Shuraym and others show in almost every file (a breath, not words). **Fares Abbad 7:7 and 7:8 are the same file**
  on EveryAyah (same bytes, 11.13 s): one of the two plays the other's words, and nothing here can cut that (PLAN.md).

## D-176: The upcoming-alarm notice can be hidden for good, and says when it came

- **Asked** (2026-12-21): the notice that an alarm is near (an hour before) should go away with a delete or stop
  button, and the time on it should not be the alarm's own. Amends D-119 and D-131.
- **Read as:** the shade's header time was the ring's moment (`setWhen(ringAt)`), so a notice that came an hour ago read
  as coming "at" the alarm. It is now the moment the notice came, kept while it is shown (a re-plan does not make it new).
  Its text still names the alarm's time.
- **Two ways to take it away, both on Android:** «إيقاف المنبه اليوم» still takes that one ring out (D-119); the new
  «إخفاء الإشعار» (`alarmUpcomingDismiss`) hides the notice only and the ring stays. Swiping the notice away is the
  second one. A hidden notice is remembered by its own key (the ring's moment is in it) in `prayer_alarm_skipped`
  (`dismissed`, kept a day past the ring), and `postNotice` checks it, so a re-plan, a restart, a clock change or a twin
  alarm does not show it again. An alarm moved to another time gets its notice anew. Before this, a swiped notice came
  back at the next plan.
- **iOS:** unchanged. The system's own Clear and swipe remove a delivered notification and a pending one is delivered
  once, so a hide button would only repeat them; its time is the delivery time.
- **Not verified:** iOS, Huawei, a launcher or shade that does not send the delete intent on a swipe (the button is the
  sure way).
- **Alarms planner out of reach (Android):** the media service's engine (`audio_service`) runs `main()` without the
  activity's native channels. `isSupported` then failed like "no alarm clock", and the planner gave the rings and their
  upcoming notices to the plugin under the native chain's ids. On Android, a platform that cannot be reached now plans
  nothing and is not noted (the prayer notices follow the same rule, decided apart from this one); the next plan with
  the activity does it.
- **Android 12 and 12L, native splash from a notice:** a notice opens the app from the app itself, and Android 12 then
  shows an empty splash (the window background, no icon): `ActivityRecord.shouldUseEmptySplashScreen` takes the icon only
  for a launch from the launcher, the system or SystemUI. Tried on an API 31 emulator: a launch from the icon shows the
  star and brand; from the notice, paper only. Putting the splash style in the PendingIntent options changed nothing, and
  `windowSplashScreenBehavior` is Android 13 and later. Nothing in the app can change this, so nothing was changed.
  Android 13 and later: not confirmed (one capture of a cold start from a notice on API 37 showed paper without the
  star, not compared against the icon launch).

## D-177: An engine without Android's scheduler plans nothing for the prayers

- **Asked:** the owner, on the store build (2026-12-21): the iqama sounded a second time a little after the first, once,
  at Fajr; and the "Friday prayer is near" reminder came again after its 15 minutes, without counting down.
- **Cause:** `audio_service` starts a second Flutter engine without a screen when the system resumes the media session
  (after a restart, an unlock, an update, a Bluetooth media button). It runs the app's `main`, so the prayers are planned
  in it, but the channels to Android's own scheduler (`SchedulingChannels`) are made only by `MainActivity` and the
  background re-plan job, so every call to them ends in `MissingPluginException`. `_replaceSchedule` read that as "the
  platform did not take the notices" and handed all of them (iqama, before-prayer, at-time, sunrise, adhkar) to the
  notifications plugin, under the same ids Android's chain uses, while the chain stayed armed. The plan was noted as
  made, so opening the app afterwards did not undo it until the next day's first plan or a changed choice. Two
  notices of one id: the iqama rang twice, and the plain reminder (no countdown, no check of the adhan's time) replaced
  the countdown. Shown on an emulator: after the headless start the plugin held 299 prayer notices beside the 321 of
  Android's chain; with the change it holds none.
- **Decision:** `PrayerSoonPlatform.schedule` says `taken`, `failed` or `absent` (no handler on the channel). On
  `absent` on Android the plan hands nothing to the plugin and is not noted as made, so the next start that has the
  channels plans it (a fresh start of the app, the daily background re-plan, or a change made in the app). Opening the
  screen over the engine that was already running plans nothing again; the stored month still covers the days ahead. `failed` (the call went through and went wrong) still leaves the notices to the plugin, as
  before. A plan the plugin holds from an older build goes at the first plan made in the app.
- **Not done:** the prayer alarms' "upcoming alarm" notice (`prayer_alarms_provider.dart`) has the same shape (the
  plugin gets it when its channel is absent) and is left as it is.

## D-180: Qalun, Ad-Douri and Shu'ba have voices of their own, from mp3quran.net's recording of each surah

- **Asked** (2026-12-21): a Mushaf of Qalun, Ad-Douri or Shu'ba had no voice, so it played a Hafs reciter's ayahs by
  Hafs's count: the wrong words wherever the readings count differently, and words said twice.
- **Source:** mp3quran.net has, for these readings, one MP3 per surah and the time each ayah begins, in the reading's
  own count. Five reads were chosen (every surah's ayah count equals the reading's text, and each start is later than
  the one before): Qalun, read 75 Ali Al-Hudhaify (`qalon-hudhaify`, `ali-hudhaifi/r2`, 128 kbps) and read 270
  Mahmoud Al-Husary (`qalon-husary`, `mahmoud-husary/r5`, 128); Ad-Douri, read 129 Muftah As-Sultany (`douri-saltani`,
  `muftah-saltani/r1`, 128) and read 269 Al-Husary (`douri-husary`, `mahmoud-husary/r4`, 128); Shu'ba, read 305
  Al-Hudhaify (`shubah-hudhaify`, `ali-hudhaifi/r3`, 22.05 kHz, 96). The files stay at
  `https://cdn.mp3quran.net/audio/` (`AppConfig.surahRecordingBase`), streamed like EveryAyah's (D-120), not copied to
  `mre_quran_global` (AGENTS.md asks for hosted copies of what is downloaded; it needs the owner's permission first,
  as `docs/RECITERS.md` says). **No terms of use, licence or permission statement was found** on mp3quran.net, its API
  pages or its docs (only "No API key is needed"); the same position as EveryAyah (`docs/STORE_COMPLIANCE.md`).
- **Timings:** `assets/recitation/timings/<reciterId>.txt`, lines `surah|ayah|startMs`, parsed by `SurahTimings`
  (refuses a line that does not go forward, a gap or a repeat) and read by `readSurahTimings`, which refuses a file
  whose SHA-256 is not the one in the reciter's `SurahRecording.timingsSha256`. The start times were mp3quran's, each
  moved to the centre of the nearest real pause within 0.6 s, else to the quietest point within 0.3 s, measured on
  the decoded audio (the sound is not changed). Adding a read is one `Reciter`, one `Sheikh` if the person is new and
  one timings file with its SHA-256 (the files test prints the SHA to copy):

  | reciter | read | lines | SHA-256 of the file |
  |---|---|---|---|
  | `qalon-hudhaify` | 75 | 6,214 | `3b2f305e…499000b3` |
  | `qalon-husary` | 270 | 6,214 | `df203e7a…1d20e4f6` |
  | `douri-saltani` | 129 | 6,217 | `cd3fc0cc…fb258c` |
  | `douri-husary` | 269 | 6,217 | `b7764952…c3b690af` |
  | `shubah-hudhaify` | 305 | 6,236 | `3e18ed6e…a87d41c` |

  (the whole SHA-256 is in `reciters_catalogue.dart`).
- **Numbering:** a queue keeps holding **Hafs** ayahs (`RecitationItem.ayah`, with `half` where a Hafs ayah is cut):
  playlists, the saved place, the downloads and the juz are all numbered that way. `VoiceUnits` (domain) turns a
  Hafs queue into one item for each ayah of the voice's own reading, named by the first Hafs ayah it holds: a Hafs
  ayah the reading joins with the one before adds none (Qalun 2:1 is Hafs 2:1 and 2:2, played once), one it counts
  as two becomes the reading's first and second (`half`), and Hafs 1:1, the Basmala, which these readings do not
  count, is dropped. The division is made where a queue starts or grows (`_play`, `_openSurah`, `_extendQueue`) and
  when the voice changes (`changeReciter`), so no builder knew of it. Shu'ba counts as Hafs (6,236) and divides
  nothing. The ayah a unit says is `VoiceUnits.ayahOf`, which is where its timing is looked up.
- **Splits:** the map of a reading (`riwayat/*_hafs.txt`) lists only the ayahs that are not their Hafs namesakes, so
  a Hafs ayah counted as two whose second ayah is not listed was missed: D-175 counted 20 for Warsh, Qalun and
  Ad-Douri each, and there are **57 (Warsh), 57 (Qalun) and 53 (Ad-Douri)**, e.g. Hafs 1:7 is Qalun's 1:6 and 1:7, and
  Hafs 3:4 is Qalun's 3:3 and 3:4. With the 20 only, 37 ayahs of Qalun and 33 of Ad-Douri would never have been
  played, and the highlight would sit on the wrong ayah. `ClipMap` now takes the number of ayahs each surah has in
  the reading (`ayahCount`; `clipMapProvider` takes it from the reading's text, `voiceUnitsProvider` from the
  timings) and counts the ayah the map leaves out as its Hafs namesake. A test checks, for Qalun and Ad-Douri,
  that every ayah of the reading's text is one unit once and every Hafs ayah but 1:1 is heard.
- **Playing:** the item's source is the clip `[start, end)` of the surah file (`RecitationSource.start/end`, as
  D-175), streamed from the host or played from the saved file. Ayah 1 begins where its timing says, after the
  recording's own opening (the isti'adha and basmala), so the app plays no Basmala clip for these voices
  (`basmalaFile` is null), as for Warsh. The last ayah has no end. The length of a clip is the difference of two
  timings (`ClipLengths` measures it exactly, with no estimate). The place kept for a resume is the place inside
  the clip, because a resume rebuilds the same unit; for a Hafs voice it is the place in the file, as before.
  `LastPlayed` is built from the queue expanded back to Hafs items.
- **Keeping:** the file of a surah is one file for every ayah of it, kept under `(reciterId, surah, 0)`
  (`AyahClip.surahRecordingAyah`, `audioFileOf`), so the store, the cap, the pins, the sizes and the deleting need
  nothing new. Because a file is up to 168 MB (surah 2), the app **never keeps one in the background, prefetches one
  or downloads one to find out why it cannot play**: `recover` only opens and drops the request
  (`AyahAudioStore.probe`). A surah is saved when the person asks for a download, and the confirmation says it is
  the whole surah and how big it is (`estimateBytes(recordingLength:)`, from the timings). The downloader reports
  the bytes that came for these files only (`Updates.statusAndProgress`), so the card shows a real fraction while
  a large file is fetched. The storage page counts «recordings of surahs», and each surah row says it is whole.
- **Changing voice** on one Mushaf, both ways, keeps the ayah: the queue is expanded to Hafs pieces, said by the new
  reciter and divided by his count. A place in a recording is carried only between two recordings counted alike,
  else the ayah restarts. Where the Mushaf cannot tell two parts of a Hafs ayah apart, one clip is played, not two.
- **Sizes** of the five reads (all 114 files each): 1.54 GB (26.8 h), 2.24 GB (38.9 h), 1.53 GB (26.5 h), 2.25 GB
  (38.1 h) and 1.29 GB (29.9 h); the largest file of each is surah 2 (100 to 168 MB).
- **Seeking:** Android (ExoPlayer) seeks a constant-bitrate MP3 by its byte rate and the host answers `206` to a
  range request, so a clip starts exactly (checked for all five reads: the first frames of each of the 570 files are
  one bit rate, and `size × 8 / duration` is within 3 % of it except in short surahs, where a 7 to 40 KB picture in the
  ID3 tag is a large part of the file). **One file is not constant bitrate: read 270's surah 39 (`039.mp3`) has a Xing
  header and frames of 32 to 224 kbps.** Android seeks it by the header's table of 100 points, which for its 72 ayahs
  is off by up to 6.8 s (2.4 s on average, computed from the table and the real frame positions). It is not
  corrected here (see "Not covered"). Read 269's surah 17 is 48 kHz 320 kbps, constant (frames of 960 bytes): exact.
- **Douri's Al-Mulk (67):** the text counts 30 ayahs and the printed pages 31 (`unmatchedSurahs`). The timings follow
  the text, so past the place where the two differ the ayah highlighted on the page, and playing from an ayah chosen
  on the page, can be one off. No text is given for that surah, as before.
- **Credit:** the licences page has a «Recitations» section crediting EveryAyah and mp3quran.net; `docs/RECITERS.md`,
  `docs/STORE_COMPLIANCE.md` and `docs/STORE_SUBMISSION.md` name the new host. The privacy policy's list of hosts
  now names `cdn.mp3quran.net` (and Google's Places and Geocoding, D-184): `policy-version` and
  `AppConfig.privacyPolicyVersion` are 2, so everyone is shown the new text once. The hosted copy
  (`mre_quran_global/privacy/index.html`) is the same file in the working tree and must be published, and
  `privacy_policy_version` raised to 2 in Remote Config, with the release.
- **Warsh (added after the first five):** three more recordings pass the same check and give the Warsh list voices
  that cut by the reading's own count: `warsh-husary` (read 120, 64 kbps; 98.6 % of the ayah boundaries fall in a
  real pause of 250 ms or more), `warsh-dosary-surah` (read 178, 40 kbps, CBR; 89.1 %) and `warsh-abdulbasit-surah`
  (read 52, 32 kbps; 85.5 %). The ids are new: `warsh-abdulbasit` is the EveryAyah recording that was taken out
  (`docs/RECITERS.md`), and a saved choice of it must not land on another recording. Ibrahim Al-Dosary is in the Warsh
  list twice, the EveryAyah file of each ayah (`warsh-dosary`) and the recording of each surah
  (`warsh-dosary-surah`, named so); the owner may drop either. Reads 27, 134, 16, 80 and 14 failed the check
  (27 to 67 % of boundaries in a pause) and are not offered.
- **Not covered:** (1) read 270 surah 39 (above), since done: D-188. (2) Resuming in the second
  half of one of the split ayahs resumes at its first half (`LastPlayed` has no half). (3) A Hafs reciter heard on a
  Qalun, Ad-Douri or Warsh Mushaf still plays a split ayah's whole file for each half: `ClipCuts` has the 20 cuts
  of D-175 for two Warsh reciters only, and 37 (Qalun), 33 (Ad-Douri) and 37 (Warsh) more splits now show as halves
  with no cut. (4) A range request is made for each clip that does not start the file, which mp3quran answers with `206`.

## D-183: A hadith about the prayer comes in a calm notice of its own, with the prayers that alert

**Replaced in part by D-198:** there is no notice of its own any more; the list, its sources and the choice of one a day
for each prayer stand.

- **Asked:** the owner, on the store build (2026-12-21): with the prayer notices, bring the hadith that suit the prayer
  (whoever prays Isha in congregation…, whoever makes wudu and does it well…) even in a notice of their own, so the
  person is reminded: «فذكّر فإن الذكرى تنفع المؤمنين».
- **Content:** 55 hadith (13 for Fajr, 7 for Dhuhr, 10 for Asr, 8 for Maghrib, 10 for Isha, 7 for the Friday prayer)
  from Sahih al-Bukhari and Sahih Muslim only, cut word for word from the Arabic editions of hadith-api that the adhkar
  and the prayer guide already pin (`docs/PRAYER_HADITH_SOURCES.md`). Nothing is typed by hand: `tool/prayer_hadith_spec.json`
  names a hadith, the first and last words to cut, its narrator and the prayers it suits;
  `tool/build_prayer_hadith.py` finds the words in the pinned edition, stops on any anchor that is not there, and
  writes the record of every number cited (`tool/prayer_hadith_source.json`) beside the asset, whose SHA-256 the app
  checks. The words stay Arabic in every language; narrator and source line are localized. Two hadith were left out
  because the schools differ on what they mean for the prayer (two rak'ahs before Maghrib, two short rak'ahs during the
  Friday sermon). The list waits for a scholar's review before release, as the prayer guide does.
- **The notice:** two new alert kinds in the prayer plan, `hadithBefore` and `hadithAfter` (not a planner of their own):
  they inherit the one `PlanGate` run named `prayers`, the D-177 rule (an engine without Android's scheduler plans
  nothing, and does not note the plan as made), the one key per prayer and day that makes the platform show a notice once,
  and the sweep of ids by `PrayerAlertPlan.owns`. Ids are `7007000 + slot` (the same 160 slots as every kind). Channel
  `prayer_hadith_v1`: default sound, not the adhan's, not time-sensitive on iOS, so Do Not Disturb and Focus hold it back;
  (**amended by D-186:** channel `prayer_hadith_v2`, a soft tone of its own and no banner;)
  its settings button leads to the prayer settings. A tap opens `/prayer-hadith/<id>` over the prayer times (the words,
  the narrator, the source, a copy button; no share button: sharing is another change's).
- **Which hadith:** one per prayer per day. Each hadith belongs to one pool, the prayer it suits first (the build deals
  one that suits all five to one of them in turn), and a pool is read in order from the calendar day (UTC date
  difference, never 24 hours), so the same day gives the same hadith on every phone and plan, none comes twice before
  its pool has been read through (Fajr 13 days, Dhuhr 7, Asr 10, Maghrib 8, Isha 10, Friday prayer 7 weeks), and two
  prayers never share one on a day. Dhuhr's round counts the days that are not Fridays, as the Friday prayer has its own
  pool. Isha and Fajr have the hadith of the congregation.
- **When:** a hadith that suits being read before the prayer comes 30 minutes before the adhan; one that suits after,
  8 minutes after the time the adhkar reminder takes (whether it is on or not) and no later than 25 minutes before the next
  adhan. Another time from a short list is taken when a notice is within 8 minutes of the first (25, 35, 40, 20, 45
  before; 16, 24, 32 after); one that finds no time is not made. The times do not depend on when the plan is made:
  the notices that are already past stay in the count, so a plan made later puts each where an earlier one did. Tried for
  every choice of the reminder before the prayer (5 to 45 minutes), with the iqama and the adhkar on: none lands within
  8 minutes of another notice; none is left out unless the adhkar reminder is set 45 or 60 minutes after the adhan, when
  Maghrib's "after" notice has no time left before Isha.
- **Switch and feature:** a switch in the prayer settings (on unless the person turns it off; saved as `hadith`, so
  settings saved before it existed have it on), shown only while a prayer alerts, and Remote Config's `prayer_hadith`
  (in `enabled_features`; needs `prayer_times`). Both go in the plan's inputs, with the SHA-256 of the list, so changing
  one plans again and nothing else does. A prayer whose alert is off has none. There is no quiet-hours setting in the app:
  the person's Do Not Disturb or Focus holds the notice back like any other that is not an alarm.
- **Budget:** Android keeps its own chain (no limit). The iPhone holds 64: the prayer times keep their place first, and
  `NoticePriority.hadith` is the lowest of all. One exception, on purpose: when the rest is too many for the 47 slots, the
  hadith are kept room for at most an eighth of them (five, the nearest), taken from the *furthest* of the reminders
  before, the iqama and the adhkar after, which the next plan (the app opened, the background refresh) hands over again.
  Without it a full plan would never hold a hadith notice. Turning the hadith on therefore hides at most five far
  reminders on the iPhone, and never a prayer time, the sunrise, the notice to open the app or another chain; the test
  `turning the hadith on gives them their share and no more` pins it. To give the hadith nothing when the plan is full,
  make `PrayerAlertPlan.hadithShare` return 0.
- **A list that cannot be read** (missing, or its checksum differs) gives a plan without hadith that is not noted as
  made, so the next start tries again; Riverpod's own retry is off for it, or the plan would wait for the whole run of
  retries.
- **Owner:** put `prayer_hadith` into the Firebase console's `enabled_features` (the template here has it, but a published
  list that lacks the name turns the feature off); the template is not deployed from here. Have a scholar read the list.
- **Not done:** no share button on the hadith page (another change adds the app's share text everywhere);
  no translation of the hadith: no licensed English text of them is in the data.
- **On Android** the hadith notice comes through Android's own chain like every prayer notice, so its channel shows as a
  banner (importance high) with the phone's notification sound; "calm" means the content, the sound and that it is not
  time-sensitive on iOS, not a silent channel. A quieter Android channel would need a new parameter in
  `PrayerSoonNotice.kt`, which another change holds; left for the owner to ask.

### Audit of every notice as one set (the second half of D-183)

- **Asked:** the owner: no notice twice, stacked on another or replaced by another with a different look (with or without
  the counter), and none against the settings. The owner's rules: a notice has an identity (kind, prayer or reminder,
  day) and one that comes again takes the old one's place **in the schedule** (one pending entry for the identity, so only
  one fires; never one shown and a second replacing it); a notice of one kind never removes or replaces another kind, and a
  new plan never takes away a notice that still holds; two settings that give one kind at one moment give one notice (the
  countdown beats the plain one), two kinds at one minute both come; after a change exactly the notices the new settings
  call for exist.
- **How:** `test/helpers/notice_phone.dart` is a fake phone (notifications plugin with the 64 budget, Android's own chain,
  the adhan's chain, the alarm clock) that keeps what it holds from one start of the app to the next, with the real
  planners, `PlanGate`, the budget and the clock watcher over it. `test/features/prayer/notice_matrix_test.dart` (67) checks
  the prayers' plan; `notice_chains_test.dart` (30) all the plans together. The oracle checks, after every case, that
  no id is pending twice anywhere (plugin one-time and repeating, Android's chain, the adhan chain, the alarm clock rings),
  that nothing is against the settings, that the notices are those a phone that had the settings from its first start
  holds (nothing of the old plan left), and, for each change, that only the kinds it is about changed.
- **Cases:** each prayer's alert, every alert, the reminder before (off, 5, 45 minutes, without the countdown, without
  sound), the iqama (off, one prayer off, 30 minutes, without sound), the adhkar after (off, 20 minutes), the hadith
  (off), Fajr moved, summer time, another method, the sunrise birds, the adhan (off, voice), the language, on Android and
  iOS; off and on again; nothing asked for and one thing asked for; a choice made while the app is closed; a start with
  nothing changed (hands the phone nothing); the engine without a screen (absent and failed, for the notices and for the
  alarm clock); copies an older build left in the plugin (every id of every kind, and the renewal notice); every chain on
  together (no id twice, no id in another chain's range, the ids of every reminder the app ships apart from each other); the
  next day, midnight, a clock set back, a new time zone, the end of summer time; a plan the phone refused is not noted;
  permission given later (`planAgain`); the background re-plan against the app's plan; exact alarms refused and given back
  (the adhan's chain and Android's plain notices never both); a reminder with several times; a reminder that follows a
  prayer and goes back to times of the day; the iPhone's 64 with everything on at four times of the day; one minute with
  five kinds of notice.
- **Defects found and fixed:** (1) the prayer alarms: when the alarm clock's call failed, the notifications plugin was given
  the nearest rings under the ids the alarm clock still held, so a ring could sound and be a notice under one id
  (`prayer_alarms_provider.dart`: the alarm clock's plan is cancelled before the notices take over, as the prayer notices
  already did, and a platform that cannot cancel does not take the notices with it); (2) the hadith list's provider retried for minutes on a missing list and held the prayer plan (see above).
- **Not changed, by design:** the adhkar after a prayer follow the iqama the person set (as long as the person chose no
  time for them), so changing Fajr's iqama moves them; the iqama and the adhkar after are independent of the prayer's own
  alert switch (D-063); there is no quiet-hours setting in the app.
- **Not covered by these tests:** Android's receivers and the system alarm (checked on an emulator instead, see the report);
  the notifications plugin's own cancel-and-show of an id (a fake stands for it); `engine absent` for the weekly Kahf
  reminder (it has no plan gate and goes to the plugin only).

## D-184: Google names and finds places first, OpenStreetMap answers in the same call when Google cannot

- **Asked:** the owner (2026-12-21): the place's name and address must show correctly; he will set a quota on Google
  Cloud, so when Google errors, OpenStreetMap answers at that moment, and is shown and saved; Google first; mosques from
  both, as D-142. Amends D-128 (OpenStreetMap first) for phones with Google's maps, and extends D-142.
- **Found (real answers, 2026-12-21):** the app asked Nominatim for the size of a town (`zoom=10`), so the name was the
  city and the country, or only the country for a point with no city; the composition took `city`, then `town`, `village`,
  `county`, `state`. Recorded for twelve points (Nasr City, Maadi, Alexandria, Giza, a Delta village, 6th of October,
  Mecca, Medina, Riyadh, Istanbul, London, the desert) in both languages (`test/fixtures/places/`): a district that is
  also the city is said twice (Nasr City: suburb and city are the same), Mecca's city is «محافظة مكة المكرمة», Medina has
  no city, only a province, the desert point has a governorate and a country, Giza's governorate reads "Aj Jiza" beside
  its city "Giza". The mosques' addresses had the same repeat (suburb and city). Photon, asked in English, still gives
  Arabic for most of Egypt.
- **Decision (one formatter):** `PlaceLabel` (`lib/core/maps/place_label.dart`) is the only place a name or address is put
  together. Each service's answer is read into `PlaceParts` (district, city, region, country) by `PlaceParts.nominatim`,
  `.photon`, `.google`, and the phone's placemark. The name is the two most local of district, city and region that are
  not the same name (the same name in other words counts once: «Cairo» and «Cairo Governorate», «City of Westminster»
  and «Westminster», «محافظة القاهرة» and «القاهرة»), then the country; the country alone where nothing finer is known.
  No street, house number or postal code. The Arabic comma in Arabic. A part in the other script than the app's is left
  out where another part in the app's script is there. Nominatim is asked at `zoom=14` (the district). Used by the
  prayer place's name, the place search's suggestions, the phone's own geocoder's label and the mosques' addresses.
  «Nasr City, Cairo, Egypt», «مدينة نصر، القاهرة، مصر», «Belous Al Hawa, Gharbiyya Governorate, Egypt», «New Valley, Egypt».
- **Decision (Google first, one door):** `GoogleMapsApi` (`lib/core/maps/google_maps_api.dart`) is the only code that
  sends to Google's web services: the mosques' Nearby Search, the place search's Autocomplete and Place Details, and the
  Geocoding API (v4). It never runs on a phone without Google Play services (`googleMapsAvailableProvider`; on such a
  phone the sources are not even built), never without the app's Maps key, waits at most 4 seconds, and sends the key in
  a header, never in an address. A caller catches `GoogleUnavailable` and asks OpenStreetMap in the same call:
  `GoogleFirstPlaceSource` (suggestions and picks), `FallbackPlaceNameSource` (names: Google, then Nominatim, then the
  phone's geocoder) and the mosques' list (D-142 unchanged: Google's alone when OpenStreetMap fails, OpenStreetMap's
  alone when Google fails, merged without repeats when both answer). Fallback triggers: no key, 401, 403 (API not enabled
  or key restricted), 429 and `RESOURCE_EXHAUSTED`, an invalid key, 5xx, timeout, offline, an answer that is not
  understood, an empty answer, and a result that names nothing. A question that is no longer wanted is dropped and is no
  failure of Google's.
- **Decision (circuit breaker):** per API (`GoogleService.places`, `.geocoding`: the owner may enable one and not the
  other). A 401, 403, 429, invalid or missing key pauses that API for 30 minutes; three failures in a row of the kind
  that may pass (5xx, timeout, not understood) for 2 minutes; one good answer ends a pause and the count. One
  `AppLogger` line when a pause starts (`Google Places paused for 30 min: HTTP 403 ACCESS_DENIED`: no key, no place),
  none while it lasts. A pause that would outlast the longest one is over (the clock was set back, D-159).
- **Decision (billing):** the place search uses a session token (random, renewed after a pick and after three minutes),
  asks Autocomplete for the place id and structured text only, and Place Details for `location` only (`displayName`
  would be the Pro SKU). The name of a picked point comes from the Geocoding API, not from Place Details, because of
  the terms below. Prices, free caps and the daily quotas that keep a month inside them: `docs/GOOGLE_MAPS_SETUP.md`
  (checked 2026-12-22).
- **Terms (Google Maps Platform Service Specific Terms, <https://cloud.google.com/maps-platform/terms/maps-service-terms>,
  page last modified 2026-12-16; and the Places and Geocoding policies pages, checked 2026-12-21):**
  «A.3 Customer may cache the Google ID values …, for example … place_id from Places API». «6.3.2 (Geocoding API)
  Customer may indefinitely cache latitude (lat), longitude (lng), formatted_address, and the structured address values
  from the Geocoding API solely to support the direct, End User facing functionality of the Customer Application that
  initiated the request …, only where the cache is not used as a replacement for making an additional call to the
  Services. Cached data must be logically isolated to the specific End User it is associated with and must not be used
  across multiple End Users». «15.3 (Places API) Customer may temporarily cache latitude and longitude values from the
  Places API for up to 30 consecutive calendar days, after which Customer must delete the cached latitude and
  longitude values». «6.2 / 15.2 Customer must not use Google Maps Content … in conjunction with a non-Google map»
  (the reason Google is never asked on a phone that draws OpenStreetMap's map). «6.1 / 15.1 … may use Google Maps
  Content … without a corresponding Google Map». Policies pages (<https://developers.google.com/maps/documentation/places/web-service/policies>,
  <https://developers.google.com/maps/documentation/geocoding/policies>): place IDs may be stored indefinitely;
  "do not copy and save business names, addresses, or user reviews"; no extra attribution is needed on a Google Map where
  its attribution shows; otherwise «the Google Maps logo whenever possible, and where space is limited the text Google
  Maps», and «it must always be clear to end users which content is provided by Google Maps».
- **Decision (what is kept, `GoogleStorage`, `lib/core/maps/google_storage.dart`):**
  - A saved place keeps its coordinates, its name and, new, the language and the giver of the name
    (`PrayerPlace.nameLanguage`, `nameSource`). An OpenStreetMap or phone name is kept without limit. A name from the
    Geocoding API is kept (6.3.2: for the person's own screens; the app never uses it in place of asking, and it is on
    their own phone). It shows with «Google Maps» beside it on the prayer page and the tuning summary
    (`PlaceNameCredit`), where no Google map is under it.
  - The text of Google's **Places** suggestions (their names and addresses) is **not** kept: no 6.3.2-like permission
    exists for Places. It is shown in the list and on the picker while the point is named; the picked place is saved
    with the name the Geocoding API (else OpenStreetMap) gives for its point. `GoogleStorage.keepPlacesText` (false) is
    the one switch if the owner accepts the risk of keeping it; `PlaceSuggestion.storableLabel` follows it.
  - **Coordinates:** the saved point is where the person put the pin and pressed save, to four decimals: their own
    choice, with Google's `location` only moving the map. Read strictly, 15.3 would have the point from Place Details
    deleted after 30 days, which would leave the prayer times with no place; this is a reading of the terms, not a
    quotation, and the owner's to accept. The Google place id is **not** stored: nothing reads it (the name is asked from
    the point), and it may be stored without limit if it is wanted later.
  - A name in another language than the app's is asked for again at the next start (the old one shows until the new one
    comes); one saved before the language was kept is asked for once.
- **Credit:** a list with Google's suggestions shows «Google Maps» in place of the OpenStreetMap ⓘ (both when mixed).
  The mosques keep D-142's `MosqueAttribution`.
- **What leaves the phone (changed):** the typed words, the app's language, the map's middle rounded to 1 km and a random
  session token go first to Google's Places API (OpenStreetMap's Photon when Google gives nothing); the id of the picked
  place goes to Place Details; a point rounded to 100 m and the language go first to Google's Geocoding API (Nominatim
  when Google gives nothing). `docs/STORE_COMPLIANCE.md` and `assets/legal/privacy.html` (both languages) say so. **The
  owner still has to:** publish the changed policy page (`mre_quran_global`, `privacy/`), raise `policy-version` in it and
  `AppConfig.privacyPolicyVersion` together, and review the Play Data safety and App Privacy answers (search history,
  approximate location shared with Google).
- **Not verified:** no real Google answer exists yet: the project's key is refused (`403 ACCESS_DENIED`) by Places and
  Geocoding, because they are not enabled. The Google fixtures in the tests are shaped after Google's documentation
  (Autocomplete, Place Details, Geocoding v4), not recorded; how Google composes Egyptian addresses (which component
  holds «Nasr City») is therefore unconfirmed, and so is whether an Android/iOS-restricted key is accepted by the
  Geocoding and Places web services (Google's security page lists them under IP restrictions). A real run with the 403
  key gave OpenStreetMap's answers in the same call and exactly one breaker line per API.

## D-181: Every tool has a switch, a tasbih, a rating row and card, and one footer for everything shared

- **Asked:** the owner (2026-12-20): every feature of the Tools tab switchable from Remote Config, and the Tools page
  must hold for any number of tiles; a tasbih; a "rate the app" row in Settings and a card that asks after some opens;
  the app's name and store links under anything shared, made in one function.
- **Switches:** no new key. `enabled_features` (D-133) already lists the features that are on, and a tool is a
  feature: the tasbih is `AppFeature.tasbih` (`tasbih` in the list, `AppRoute.tasbih`, guarded in `isLocationAllowed`).
  A tool that is off has no tile, is not found by the Tools search (`FeaturesToolsSearchSource` filters by feature;
  there are no recent searches or suggestions) and its page redirects to the reader. `isTabAllowed(tools)` now
  counts every feature with a page in the tab, so the tab goes when none is on. The grid's columns come from
  `AppTileGrid.forCount(tiles.length)`: the most columns that fill every row, or the size's own when nothing does,
  with the short row first; with no tile there is no grid and no gap.
- **Rating:** `rating_prompt`, one JSON key, `{"enabled": true, "after_opens": 10, "snooze_days": 14, "max_prompts": 3}`
  (`RatingPromptConfig`: a missing or bad field is its default, a number outside its range too). The app counts
  one open per run (`QuranApp` reads `ratingProvider`). The card is at the top of the Tools tab (never in the reader,
  never while something is recited, not a dialog) when the open count is reached, fewer than `max_prompts` were shown,
  and `snooze_days` have passed on the calendar (D-159: a clock set back does not lock it). "Rate" opens the page of
  the store the app came from (`appStoreProvider`, `AppStore`, not `Platform`): Google Play's own app at
  `market://details?id=` then its page, the App Store's review sheet (`action=write-review`), AppGallery's page.
  "Not now" waits `snooze_days`; "Never" and having rated stop it for good. The Settings row opens the same page and is
  there only when the store has one. The ledger app has a settings row but no rating prompt (its prompt after N opens is
  for cloud sync, `cloud_sync_prompt_open_count` and `_days_interval`): the card follows that one's shape.
- **Sharing:** `appShareMessage` (`lib/core/sharing/app_share_text.dart`) puts the app's name and one line per store
  under the text; the ayah share (text and beside images), the basmala share, the hadith share and the tasbih share all
  go through it. Copying to the clipboard stays without the footer. Wording: the ARB entry `shareGetApp`.
- **Tasbih:** counts with a touch anywhere, a tick for each count, a firmer pulse at the end of a lap, a long one at the
  goal; targets 33, 99, 100 or free; laps; the day's total; each dhikr counted on its own (from the adhkar, or written);
  undo (the last 100), reset after asking; a daily goal, the days in a row and the last seven days; keeping the screen
  on; sharing the count. All of it is in `SharedPreferencesAsync` on the phone and nowhere else.
- **Not done, and why:** the count from the home-screen widget and counting with the volume buttons. The widget is
  written by native code while the app is closed, with no dhikr and no day, so two writers would lose or double counts;
  it also means editing `MainActivity.kt` and `AppDelegate.swift`, where the adhan channels are. iOS has no public way
  to read the volume buttons, and Android needs a plugin or a foreground service. The tasbih says nothing about them.
- **Not settled:** `docs/PLAN.md` 4 (the share message names Google Play and AppGallery on an iPhone, which Apple may
  refuse, 2.3.10) is the owner's. The footer still lists every store; if the answer is "the store of the phone only",
  that is a change in `appShareMessage` and nowhere else.
- **Needs the owner:** Remote Config's `enabled_features` published in the console lists the features that are on, so
  `tasbih` must be added there, or the tile stays off after the first fetch. The template in `firebase/` has it and
  the new `rating_prompt` (do not `firebase deploy` it, `docs/CI_KEYS.md`).
- **The click of a count** (2026-12-22): the tasbih vibrates for each count, a firmer pulse for a lap and a double one
  for the goal, through `Haptics` and so by the Settings switch. A soft click for each count is an option in the
  statistics sheet, off at first and kept (`TasbihState.sound`); it is the platform's own click
  (`SystemSound`, `tasbihClickProvider`), so no sound file is carried and a phone with its touch sounds off stays quiet.
  **Amended (D-186):** the option plays the app's own counting sounds, and `tasbihClickProvider` is gone.

## D-182: The whole adhan on iPhone, and Al-Shaarawy's dua is the one that ships

- **Asked:** the owner (2026-12-21): the adhan on iPhone is cut short; and "عاوز صوت الشعراوي هو الاساسي بعد الاذان",
  with Mishary Alafasy's the one that is downloaded.
- **Why it is cut:** iOS plays at most 30 seconds of a notification's sound (a longer one is not supported and the
  default sound plays). Muslim Pro's help centre and other adhan apps say the same; the way to hear all of it is to
  tap the notification, which opens the app and plays it in full. AlarmKit's custom sounds are reported to stop at
  about 30 seconds and not loop (bugs across iOS 26.x), so the adhan does not use it. Chained notifications (the 64
  pending-notification limit), critical alerts (Apple's entitlement) and silent audio kept alive in the background
  (App Review 2.5.4, D-039) are not done.
- **Decision (iPhone only; Android is unchanged):**
  - The notification keeps its 29.5-second clip (D-039). It ends in a 2-second fade: measured on the files, the last
    0.1 s is at -43 dBFS (Fajr -45 dBFS) and the last sample is 0, so nothing is rebuilt.
  - Its payload now says what it is: `adhan-notice:<time in ms>:<fajr|regular>` (`ReminderPayload.adhanNotice`), the
    same text on the Dart and the Swift side. It opens the prayer times as before. Only the at-time alert of an adhan
    that is on carries it; the reminder, the iqama, sunrise and the renewal keep `prayer:times`.
  - **App open:** `AppDelegate.swift` puts a delegate (`NotificationProxy`) in front of the app delegate. When a
    notice of that kind is about to be shown with the app open, it asks Dart (channel `net.mrecode.mre_quran/adhan_ios`,
    `arrived`) whether the app will play the adhan. If it will, iOS shows the banner without the 30 seconds of sound,
    so the two do not play over each other. If Dart says no, does not answer within 2 seconds, or has no handler, the
    notice is shown as it was planned. Every other notification and every tap goes on to the app delegate and the
    notifications plugin untouched.
  - **Tap:** the plugin's tap and launch payloads (`reminderTapsProvider`, `launchPayload`) start the adhan, only when
    the notice's time is at most 5 minutes ago (`inAppAdhanWindow`): an old notice left on the lock screen opens the
    prayer times and plays nothing. A clock read up to 2 minutes before the time still counts (the clock may have been
    set back, D-159); anything further is stale. One notice starts the adhan once: the banner of one that started it
    with the app open, tapped, does not start it again, and the launch payload that arrives twice plays once
    (`decideInAppAdhan`, tested).
  - **What plays:** the adhan the notification rings with (the bundled one, the Fajr adhan at Fajr: iPhone has no
    voice to choose, D-039), then the bundled dua when the dua is on. Not the announcement of the prayer, which
    Android plays first and the app has no recording of (`docs/AUDIO_SOURCES.md`). It plays only while the adhan
    is on in the settings and the `adhan` feature is on.
  - **Silent switch:** with the app open the phone's ring/silent switch silences the adhan, as it silences the
    notification's sound (category ambient); a tap, or a recitation that was playing, is a person listening, and
    plays whatever the switch says (category playback). The audio session is given back as it was found.
  - **Recitation:** two players of one app do not interrupt each other on iOS, so the adhan pauses a recitation that
    is playing and plays it again afterwards, unless the person has played something else meanwhile
    (`AdhanRecitationGate`).
  - **Stop:** while it plays, a card at the top of every screen says so and stops it with a tap
    (`InAppAdhanScope`). It is not on the lock screen: if the person locks the phone the adhan goes on (the `audio`
    background mode, D-106) with the volume buttons to quiet it.
  - **The files:** the iOS bundle lists `res/raw/adhan_default.m4a`, `adhan_fajr.m4a` and
    `dua_after_adhan_shaarawy.m4a` as its own assets (`platforms: [ios]`), so there is one copy of each in the
    repository; +3.46 MB (1,080,038 + 1,818,143 + 562,360 bytes) in the iOS app.
  - **The Adhan page on iPhone** says it under its existing notice (`adhanWholeHint`): the notification plays about
    30 seconds because of the iPhone, tap it to hear the whole adhan; with the app open it plays by itself. "Try the
    alert" sends the same notice, so trying it is the real thing.
- **The dua after the adhan:** Sheikh Al-Shaarawy's recording is the one that ships (Android `res/raw`, iOS asset) and
  the default; Sheikh Mishary Alafasy's (the cut from his adhan recording, 17 s, 143,511 bytes, SHA-256
  `9fada8bd…89647f4`) leaves the app and is published in the media repository as `adhan/dua_after_adhan_mishary.m4a`,
  a catalogue voice of kind `dua` that is downloaded on demand exactly as Al-Shaarawy's was (D-064). Its cut has no
  original to fall back to, so the entry has no `fallback`.
  - **Settings:** the saved names stay (`mishary`, `shaarawy`). A person whose saved choice is Mishary keeps it:
    his dua plays once it is downloaded, and until then the bundled one plays and is shown as in use (it was already
    so for a chosen dua whose file was gone), never silence. The default for a new or unset choice is Al-Shaarawy.
    The adhan's saved choices are written whole at each change, so a person who only changed another switch also
    has `mishary` saved: for them too the bundled dua plays until Mishary's is downloaded, which is the change asked.
  - **Plans already made:** Android keeps its alarms with the config of the version that made them, which names
    `dua_after_adhan_mishary`. That file is no longer bundled, so the native step falls back to the bundled dua when
    the named recording is missing (`AdhanAudio.steps`), whatever the plan says.
  - Al-Shaarawy's file stays in the media repository: versions of the app before this one download it from there.
- **Rights risk, the owner's decision:** `docs/AUDIO_SOURCES.md` records that Al-Shaarawy's recording was taken from an
  archive.org upload with no licence, that nobody has given permission, and that its wording adds «والدرجة الرفيعة»,
  which is not in the narration of Bukhari 614. Until now it was downloaded only by a person who chose it; now it
  ships inside every copy of the app and plays by default. The owner decided this; the permission is still to be
  obtained (`docs/AUDIO_SOURCES.md`, "Licences to obtain"), and the Fajr adhan of Mishary is bundled with the same
  risk as before.
- **Not done, on purpose:** the 30-second cut cannot be removed on iPhone; a lock-screen control for the in-app adhan;
  the announcement of the prayer before the adhan on iPhone; a choice of voice on iPhone.
- **Verified:** on an iOS simulator (iPhone, notification permission granted) with the app open, a notice 3 seconds away
  reached `willPresent`, Dart answered `play`, the whole adhan played (`adhan_default.m4a`, 131.5 s, ended at 131.5 s),
  the Shaarawy dua followed at once (`dua_after_adhan_shaarawy.m4a`, 68.3 s) and the stop card stopped it (at 48.8 s);
  a first run showed the dua cut off at 0.0 s (`just_audio`'s `play()` returns at once on a player that ran to its end),
  fixed by pausing between the recordings. On an Android arm64 emulator the alert's adhan was followed by the bundled
  `dua_after_adhan_shaarawy` (562,360 bytes), a plan naming `dua_after_adhan_mishary` got the bundled dua too, and
  `RawPreview('dua_after_adhan_mishary')` failed cleanly. Mishary's dua downloads from a local server serving the media
  folder (143,511 bytes, SHA-256 `9fada8bd…`), by `curl` and by a unit test; GitHub Pages answers 404 until the folder
  is pushed.
- **Not verified:** the 30-second cut itself, and the sound of the silent switch and the lock screen, are heard only on
  a real device. A tap on the notification banner (app in the background or closed) could not be driven on a simulator
  without a pointer: the window rules and the payload are covered by unit tests only.

## D-185: Every permission is said and asked at its feature, with a guide per phone; no alarm is lost in silence; dialogs and sheets have one shape

- **Asked:** the owner (2026-12-22): each permission explained at the feature that needs it, with a warning dialog when
  the feature is on without it, a button to the setting and «I don't know how» with the steps for each phone; dialogs
  and sheets redesigned in the app's own look, from shared widgets; the app's real icon and translated name wherever
  the app stands for itself; and an answer to "can a prayer alarm fail to ring?".
- **Shapes:** `AppPrompt` (brand, star medallion, title, why, points, primary, secondary, tertiary) is the one shape of a
  dialog (`AppDialog`), a question (`AppConfirmSheet`) and a hint (`showAppHint`); every other sheet heads itself with
  `AppSheetTitle`; both surfaces carry `AppCrowned`. `AppIcon` is the launcher icon itself: `assets/brand/app_icon.webp`,
  192 px made from `app_assets/icon/mushafi-icon-1024.png`, SHA-256
  `fa61f5c0d92caafe58e49a66da54c20670b9864131e70af4ddac3296a564dc8c`. Names the system shows follow the device's
  language; iOS already had `ar`/`en` `InfoPlist.strings`. The notification's small icon stays monochrome, as Android
  requires.
- **Permissions** (`lib/features/permissions`): `PermissionFeature` lists what each feature needs. A dialog comes when
  the person turns a feature on and something is missing (each time), and when a page is opened with it on (once a
  session, per feature). The battery is said only on turning on, once a session: most phones restrict every app, and the
  red notice already stays on the page. The red notices stay. Nothing is asked at launch, and the system's own prompt
  still comes from the person's tap. Location is said where the place is read and refused.
- **The guide** shows the steps of this phone's maker first and every other maker's under it. The maker comes from
  `Build.BRAND`/`MANUFACTURER` through `net.mrecode.mre_quran/phone`. It only orders the words: nothing the app does
  depends on it (D-113 stands). Steps were checked against dontkillmyapp.com and the makers' help pages on
  2026-12-22; menus differ between versions, and the sheet says so. They name the app in the phone's language, as its
  settings list it.
- **Can an alarm set before or after a prayer fail to ring? Yes, and now it says so (Android).** Without «Alarms &
  reminders» (off by default on new installs of Android 14) an alarm is armed inexactly, and one that came more than
  10 minutes late was dropped without a word. Now a late one, or one that passed while the phone was off or the app was
  stopped, is named in a «missed alarm» notice (`MissedAlarms`); one late by 10 minutes or less still rings. Each ring
  is settled once by its key, so a restart, a twin or a re-plan never says or rings it again (D-159, D-177 stand).
  - **The clock set forward by hand says nothing:** the person moved the clock past the ring; its prayer's time did
    not pass. After a restart this cannot be told apart, and the phone having been off is assumed.
- **What no code can prevent**, said on the alarms page and the adhan page: a force stop, a battery saver or a maker's
  auto-start switch removes every alarm until the app is opened again.
- **A sound service may not start just after a restart:** Android 15 and later refuse a `mediaPlayback` service in the
  first seconds after `BOOT_COMPLETED`, so an alarm or an adhan due then crashed the app and nothing was heard (seen on
  the Android 17 emulator). Both services now take the refusal: the alarm comes as the loud fallback notice with Stop
  and Snooze, the adhan's prayer as its silent notice.
- **A zero alarm volume** makes a ringing alarm silent: said on the alarms page and in the dialog after saving, with a
  button to the sound settings (Android).
- **iOS before 26** has no alarm clock for apps: alarms are notifications planned two days ahead (`noticeDays`), and
  the page says to open the app every day or two.
- **Permissions audit:** `ACCESS_BACKGROUND_LOCATION` is removed by the manifest (`tools:node="remove"`) and never
  asked; the iOS "Always" usage string is there only because `geolocator` references the API. Nothing was added to
  either manifest.
- **Checked** on the Android 17 emulator (2026-12-22), without «Alarms & reminders»: an alarm whose app was force
  stopped across its time is named once in the missed notice, and not again after another stop and open; an alarm due
  seconds after a restart comes as the fallback notice. That system keeps the alarm volume at 1 or more, so the zero
  volume warning shows only on phones that allow zero.

## D-186: One sound identity for counting and for each notification

**Replaced in part by D-198:** the notification sounds it made are gone; the counting sounds stand.

- **Asked:** the owner (2026-12-22): touch sounds, and notification sounds that belong to the app, clean, not quiet,
  none that sounds cut off; then, that a person know by ear which of the app's things has arrived.
- **The sounds:** made by `tool/audio/build_app_sounds.py` from plain tones (no sample, no recording, no service, so
  no licence to hold): soft bell and wood strikes, no melody. Each fades in over a few milliseconds and dies away to
  silence, peaks at about -1 dBTP, and is lossless PCM: the AAC encoder made spikes on such pure tones, some past
  full scale. About 0.55 MB a platform. The table of files, hashes and loudness is in `docs/AUDIO_SOURCES.md`.
- **Told apart by rhythm and pitch:** adhkar one long warm bell; fasting two quick high chimes; the person's own
  reminders three knocks on wood; the prayer alert without an adhan two slow strokes of a deep bell; the hadith one
  soft swell with no strike, on purpose the quietest (peak -8 dBTP). The adhan, the voices before a prayer, the iqama,
  sunrise and the alarms sound as before.
- **Counting:** a tick for a count, a tone for a lap or a finished dhikr, another for the goal or the whole list, only
  where the app already vibrates for counting (adhkar, duas, tasbih). A Settings switch "Counting sounds", off at
  first because people count in mosques. The tasbih's own option (D-181) stays and turns the same sounds on for the
  tasbih alone; with the switch on it shows as on and cannot be turned off there. One tap, one sound.
- **Polite:** not `just_audio`, so no audio focus is taken and a recitation plays on. Android: `SoundPool` with
  `USAGE_ASSISTANCE_SONIFICATION`, only in the normal ringer mode and with the phone's touch sounds on. iOS: system
  sounds, which the silent switch mutes. The home-screen counter widget stays silent: it counts in a
  `BroadcastReceiver`, where a sound would need a second player that outlives it.
- **Channels:** Android keeps a channel's sound for good, so `adhkar_reminders_v3`, `prayer_time_v2`,
  `fasting_reminders_v3`, `custom_reminders_v3` and `prayer_hadith_v2` replace the old ids. Before the old ones are
  removed, what the person had chosen moves to the new ones (`retireOldChannels`): blocked, silent, a sound they
  picked, vibration. One that cannot be moved is kept for the next start. Not moved, because Android lets no app set
  it: an override of Do Not Disturb without policy access.
- **Calm on Android:** the hadith notice is now default importance, with no banner (amends D-183).
- **Also fixed:** on iOS a silent notice named a sound and so played it; it names none now. An audit of the older
  recordings raised the six voices before a prayer from -21 to about -16 LUFS behind a peak limiter, and remade the
  dua after the adhan, which clipped (+0.6 dBTP). The words are uncut.
- **Not verified:** how any of it sounds on a real speaker, the iOS silent switch, and a Huawei phone.

## D-187: Fixes after the owner's audit (2026-12-22)

- **iPhone background refresh follows the plan:** the next one was asked for six hours later whatever was planned. It
  is now asked for after a third of what is left until the last planned notification, never sooner than six hours
  (iOS runs it late or not at all) or later than a day (the alarms sent as notices are planned two days ahead); with
  nothing planned, after a day. iOS still decides when it runs. Type-checked against the iOS SDK only; not seen run.
- **A split ayah is said once:** changing from a surah-recording voice to a Hafs voice queued both halves of an ayah
  the Mushaf counts as two, and a voice with no measured cut played its whole file twice. The two are now one item.
- **Resume keeps the half:** the saved place now notes the second part of an ayah a surah recording says as two, so
  going on does not return to the first part.
- **An iPhone shares the App Store alone:** the footer of anything shared named Google Play and AppGallery on iOS too,
  which Apple's guideline 2.3.10 refuses. `storeLinksProvider` keeps only the App Store link on an Apple install
  (`appStoreProvider`); Android installs name all three as before.
- **The day's times are the day whose Dhuhr falls on it:** beside the date line, and for a place picked far from the
  phone's zone, the times were those of the day before or after. `PrayerDay.compute` now reads where Dhuhr falls and
  asks for the day that puts it on the one wanted. Within ten degrees of the date line the library's noon also wraps a
  day late on some dates and broke that night's Fajr and Isha; the times there are worked out 15 degrees away and moved
  back an hour.
- **Times that would not follow each other are estimated:** near the poles Asr could fall after Maghrib. Such a day now
  takes the times of 48.5 degrees and says so, as a day with no sunrise does. The person's own minutes are left out of
  that check. All 418 zones of `zone.tab` were scanned for 2026 with the phone in each zone: no day off and none out of
  order. With the phone in Cairo and the place in Alaska or Tahiti one date a year (the night Egypt moves its clocks)
  still shows the next day's Dhuhr.
- **The three Warsh reads were checked for a changing bit rate** (2026-12-22): all 342 files are of one bit rate,
  none has a Xing header. Read 270's surah 39 is the only such file (D-188).
- **Time zones:** a one-time notice is now handed to the phone as a UTC instant, so a zone rule newer on the phone than
  in the app no longer moves it. `timezone` is 0.11.2 (2026e) and the full database (`latest_all.dart`) is loaded: the
  short one lacks 106 of the 418 zones of `zone.tab`, Kuwait, Bahrain, Muscat and Kuala Lumpur among them, where each
  start of planning reported an unreadable zone and used a look-alike. The full one adds about 180 KB and a few
  milliseconds. Repeating reminders are still given in the device's zone; only Havana differs from macOS's database.

## D-188: A surah file that cannot be sought is served by the app at one bit rate

- **Asked:** the owner, about D-180's read 270 surah 39 (`qalon-husary`, Az-Zumar): make it exact (2026-12-22).
- **Problem:** the source file changes its bit rate (32 to 320 kbps). A player finds an ayah by a table of 100 points,
  off by up to 6.8 s (2.4 s on average). Reading the file up to the place is exact but, while streaming, fetches up to
  32 MB for each ayah.
- **Decision:** the app serves its own copy from `mre_quran_global` (`SurahRecording.hosted`,
  `AppConfig.hostedRecordingBase`). `tool/audio/repack_mp3_cbr.py` rewrites the frames at the smallest one bit rate
  that holds them, 224 kbps (57 MB for 32), copying every frame's sound data bit for bit; the header keeps the
  encoder's delay and no table. Both files decode to identical samples, so the timings stand. Computed from the
  frames' places, every ayah start of the surah is now found within 0.025 s (it was 6.8 s).
- **Rejected:** encoding the file again (changes the sound); reading up to the place (above); dropping the voice.
- **No fallback to the source:** it is the file that cannot be sought. mp3quran.net publishes no licence; the request
  is drafted (`docs/PERMISSION_LETTERS_TO_SEND.md`, item 8).

## D-189: Sound is prepared off the main thread; fixes from the crash reports (2026-12-22)

- **Asked:** the owner: look for remaining problems and fix them (2026-12-22). The last 90 days of Crashlytics
  (Android; none from iOS) were read against the code.
- **ANR, 1.1.4:** a prayer alarm's service sat in `MediaPlayer.prepare()` on the main thread, on the takbir the app
  carries. The alarm, the adhan and their previews now go through `PlayerLoader`: `prepareAsync`, the next recording
  when one fails or takes over 10 s, and a wake lock until a player is ready.
- **Crashes:** measuring the printed pages' folder while a page arrived threw (`PathNotFoundException`); the walks and
  deletes of the page and recitation stores now take a file that went meanwhile.
- **Already fixed since 1.0.0:** the widgets' missing `MaterialLocalizations`, the closed subscription of the printed
  page, the old packing of pages, the sheet's snap sizes, the volume buttons registering from a receiver.

## D-190: One file for the Maps keys; surah names follow the app's language (2026-12-22)

- **Asked:** the owner: keep the Maps keys in a file under `assets`, as his other app does, with a copy without keys
  under `app_assets`, working with CI/CD; and a surah's name is in the language the app is in.
- **Keys:** `assets/config/google_maps.local.json` (`androidApiKey`, `iosApiKey`), ignored by git. Android's build
  reads it; iOS reads it from the bundle. CI writes it with `tool/write_maps_config.sh` from the secrets
  `ANDROID_MAPS_API_KEY` and `IOS_MAPS_API_KEY`, the only two names there are (the owner: no other spellings). It replaces `android/local.properties`' line and `ios/Flutter/GoogleMaps.xcconfig`. A local build carries
  both keys in the bundle; a CI build carries its platform's only.
- **Surah names:** `Surah.nameIn` in every label, the typeset Mushaf's banner, the share picture and text, and the
  evidence reference. The Quran's words, and the headings inside a dhikr's Arabic recitation, stay Arabic. In English
  the surah's sheet now titles with the Latin name and shows its meaning under it.
- **The name in the recent apps list** follows the phone's language, as the launcher's does (already so).

## D-191: OpenStreetMap's mosques are places of worship, not streets (2026-12-22)

- **Found (real answers, around Tahrir Square):** asked for `amenity=mosque`, Nominatim matches the word in names:
  30 of 35 results were streets («حارة الجامع», «شارع مسجد الرحمة»), listed as mosques, and on a phone without
  Google's map they were most of the list. Overpass, the fallback, was down on both servers that day.
- **Now:** Nominatim is asked for `amenity=place_of_worship`, and only Muslims' places (or a mosque by its name where
  no faith is given, or `building=mosque`) are kept: 31 of 40 there. Where that answer is full and mostly other
  faiths' (East London: 3 of 40), `amenity=mosque` is asked as well and filtered the same way (9 more).
- A full answer is told by the source (`MosquesFound.full`), since what is left after filtering no longer shows it.


## D-192: Where the person is now is searched around, and not saved (2026-12-22)

- **Asked (the owner):** the one looking for the nearest mosque may be away from their area. «Use my current
  location» must find the mosques there and name the place, without changing the saved one.
- **Before:** the button saved what it read as the prayer place, and moved the prayer times and their alerts with it.
- **Now:** the page still opens on the saved place. The button reads the phone's place, searches around it and names
  it; nothing is saved, and leaving the page forgets it. A place chosen on the map became the saved one until D-196.
  A new mosque's form starts where the person said they are.
- **The map over these pages** is made once its page has come in, so the slide does not stutter, and the header
  draws no fade over it.
\n
## D-193: The prayer calendar goes to any date, Hijri or Gregorian (2026-12-22)

- **Asked (the owner):** going to a Gregorian date, or looking through the months, should be easy and serve every
  use. The calendar moved only a month at a time.
- **Now:** «Go to date» opens a sheet with one month grid, read in Hijri or Gregorian. Each day carries both numbers,
  and the chosen one is written in full in both calendars, so the sheet is also a converter. The month and the year
  are each picked from a list (the years open at the one shown). Showing the day opens its Hijri month in the prayer
  calendar, the day marked «Chosen»; «Today» comes back.
- The person's Hijri date adjustment moves the grid as it moves every date in the app. Both calendars stop where the
  Umm al-Qura tables do (1365 to 1499 AH).
- **Not the platform's date picker:** neither Flutter's Material nor Cupertino picker knows the Hijri calendar.
- Every `AppSelectField` search now folds as the app's other searches do (hamzas, marks, either shape of digits).

## D-194: The location picker's way to the phone's own place is a button on the map (2026-12-22)

- **Asked (the owner):** the page was not good to use; the current location should be a floating button on the map
  that takes the map there, in place of the «Use my current location» button under it.
- **Now:** every map's location button (`AppMapAction.myLocation`, here and on the mosque maps) is the map's main one:
  larger, filled with the accent, with a spinner while the phone is asked. The picker's hint sits on the map, and
  under it one card says the chosen place and saves it, so the map has the room the second button took. In a wide
  window the card stands beside the map.
- A map is left at least `AppTokens.mapMinHeight` by the card, so large text or a short window never drops the
  location button.

## D-195: The location picker's search stands in its bar (2026-12-22)

- **Asked (the owner):** the «Choose your place» title is not needed; the search belongs there. Fix what is wrong on
  every size and device.
- **Now:** the search field is the bar (`AppPageScaffold.titleContent`), so the map starts right under it. The
  keyboard covers the page's foot instead of moving the map, and on a wide window the field is centred with its
  suggestions under it. The card heads with the place's first part and puts the rest under it, says when the name is
  still being looked up, and stands beside the map only off the screen's own edge.
- **Fixed, seen on the simulators:** a name picked in the search, or a fix the phone read, was replaced once the map
  came to rest on it, and the height the phone read was lost with it; a search before any choice preferred places
  near the middle of the world; a long hint lay over the pin; Google's map stayed light in a dark theme.
- A Google suggestion's text now stays on the card as picked, with the name that will be saved under it. It is still
  never saved (D-184).

## D-196: A place picked for the mosque search is only searched around (2026-12-22)

- **Asked (the owner):** with «use my current location» shown, «choose a place on the map» opened at the saved place
  instead; and choosing a place to find a mosque must have nothing to do with the adhan's place, and say so.
- **Before:** the mosques page opened the prayer location picker, which saved the choice and moved the prayer times.
- **Now:** the map opens at the place the page is searching around, and its choice goes back to the page without
  being saved (`PrayerLocationPickerPage.searchAround`, `/mosques/place`), with its own button and note. While the
  page searches elsewhere it says the adhan times have not changed and links to «Prayer times», the only place that
  changes them. A prayer place that changes by itself no longer discards the choice.

## D-197: What the review before the next release found (2026-12-22)

- **A download paused or stopped while its parts were being handed to the system** ran all the same. The hand-over is
  now left undone, and one already given is taken back.
- **Offline reading switched off** still asked for pages of a download begun before, from the reader and the
  background job. Neither does now; what was asked stays kept for when the switch is on again.
- **A prayer alarm held back** past the time of the next one skipped it in silence. The chain now goes on from the
  late alarm's own moment, so the next comes at once, to ring or be said as missed, and the notice of missed alarms
  adds to what it already names.
- **A Codemagic build without the iOS Maps key** would have shipped an app that crashes at its first map. The build
  now stops.

## D-198: The hadith is in the notice at the prayer's time, and no notice rings a bell (2026-12-22)

- **Asked:** the owner (2026-12-22): a bell has no place in a Quran app, none of the made-up tones suits it, and the
  hadith tone startled. The hadith was meant to be part of the notice that says a prayer's time has come, with a tap on
  it opening the hadith's page, and the same for other notices, so as not to multiply notifications for nothing.
- **One notice:** the kinds `hadithBefore` and `hadithAfter`, their channel, their times, their room on the iPhone and
  their priority are gone. The notice at a prayer's time (the adhan's own, Android's plain one, the iPhone's) carries the
  day's hadith of that prayer after what it already says, and its tap opens `/prayer-hadith/<id>`. On the iPhone the
  adhan notice's payload names the hadith too: the tap opens its page and still starts the adhan in the app. The switch
  and the feature flag are the same ones. One hadith a day for each prayer, as before. A list's `moment` (before or
  after) is no longer read by the app; it stays in the data.
- **A hadith that suits being read before the prayer** now comes at its time, not half an hour earlier: the price of not
  sending a second notice.
- **Sounds:** every synthesised notification tone is removed, and no new one is made: the adhkar, fasting and personal
  reminders, and the notice at a prayer's time without an adhan, play the phone's own notification sound (the owner's
  choice, over a short takbeer offered for the last). The adhan, the voices before a prayer, the iqama, the sunrise
  birds, the alarms and the counting sounds are unchanged.
- **Channels:** those of the released builds are used again (`adhkar_reminders_v2`, `prayer_time`,
  `fasting_reminders_v2`, `custom_reminders_v2`), and Android gives a channel that is made again the choices the person
  had made on it. The ids made for the tones are removed from the phone's settings, and with them the moving of choices
  between channels (`channel_migration.dart`).
- **Old notices:** the ids `7007000` and up stay owned by the prayer plan, so a notice an earlier build left is removed.
- **Not done:** no other notices were merged (the reminder before a prayer, the iqama and the adhkar after are each
  their own, at their own time); the owner is to say which, if any.

## D-199: A tap on a notice asks for the launch screen's star (2026-12-22)

- **Asked:** the owner: the app opened from one of its notifications shows no splash.
- **Cause:** from Android 12 the launch screen depends on who opens the app. The shade, and a launcher for a widget,
  ask for the background alone, and the theme's `windowSplashScreenBehavior=icon_preferred` does not override that
  (read in AOSP 13 to 16). iOS shows its launch screen on every cold start. An app still in memory shows none, as it
  should.
- **Decision:** on Android 13 and later, the notices and widgets of the app's own code that open `MainActivity` carry
  `SPLASH_SCREEN_STYLE_ICON` in their PendingIntent (`LaunchOptions.kt`). Older versions are as they were.
- **Not covered:** Android 12 and 12L (D-176); the notices the notifications plugin shows (adhkar, fasting, the
  person's own, and the prayers' when Android's own scheduler fails), as the plugin makes its PendingIntent with no
  options. (**Covered since:** D-201.)
- **Not verified:** on a phone. It rests on how Android merges the maker's options with the shade's. A PendingIntent
  made before the update keeps its old options until Android lets go of it, at the latest at a restart.

## D-200: A tapped notice reaches a screen made anew, and an old tap is not replayed (2026-12-22)

- **Found** in a review of the hadith's tap (D-198); both older than it, both Android.
- **A tap lost:** with the app alive without its screen (a recitation playing, then the app swiped away), a tap on a
  notice opened the app and not what the notice was about. Each new screen holds the tap until Dart asks, and Dart asked
  once, at start. It now asks again at each return to the app, and Android gives each tap once.
- **A tap replayed:** opened again from the recent apps, or restored after Android ended it, the app jumped to the page of
  a notice answered long before, as the screen keeps the intent that started it. Such an intent is no longer read.
- **Not covered:** the notices the notifications plugin shows (adhkar, fasting, the person's own) still lose the tap in
  the first case: the plugin passes only its buttons' taps to a new screen, and the app reads what opened it at start.
  (**Fixed since:** D-201.)

## D-201: The plugin's notices ask for the star too, and reach a screen made anew (2026-12-22)

- **Asked:** the owner: the adhkar notices should open with the splash as well.
- **Cause:** the notifications plugin makes each notice's PendingIntent itself, with no options and no hook for them.
- **Decision:** `AppComponents`, the app's component factory, gives `ReminderReceiver` where the plugin's
  `ScheduledNotificationReceiver` is asked for. Before the plugin posts, it makes the same PendingIntents (the tap's,
  and the settings button's) with `SPLASH_SCREEN_STYLE_ICON`. Android keys a PendingIntent by its request code and
  intent, not by its options, so the plugin is handed those, and posts them.
- **Tap on a new screen:** with the engine already running when the screen is made, `MainActivity` passes a plugin
  notice's intent on as `onNewIntent` does, so the plugin tells Dart.
- **Tap told twice:** when Android had ended the app and rebuilds its screen from the saved state, a tap on a plugin
  notice reached Dart both as what opened the app and as a tap, and the adhkar list opened twice, one over the other
  (Back seemed to do nothing). The scheduler now counts it once.
- **Rests on the plugin's inside** (its details' extra, its request codes, its actions): check `ReminderReceiver` on
  every new version of `flutter_local_notifications`. If they change, the notices still come and open the app; only
  the star is lost.
- **Verified:** on an Android 17 emulator: the morning and evening adhkar and a fasting notice, tapped with the app
  closed and with its screen closed, showed the star and opened the list; the settings button opened the reminders.
- **Not covered:** Android 12 and 12L, which have no such option.

## D-202: The widgets hint rests a week (2026-12-22)

- **Asked:** the owner: fix the widgets sheet, which came back each time the app was opened.
- **Cause:** a hint comes at most once a run (D-041), and a run ends whenever Android drops the app.
- **Decision:** `AppHint.tryWidgets` is not shown again for seven calendar days after it was last shown, whatever was
  answered. «Don't remind me again» still ends it, and it is not offered while a widget is on the home screen. A clock
  set back does not hold it away. The other hints are as they were.


## D-203: The Mushaf closes on its cover (2026-12-23)

- **Asked:** the owner: a binding for the Mushaf that closes with an animation, each reading with its own colour and
  look.
- **Decision:** pulling the first page on to the left folds it over onto the front cover. Pulling the last page to the
  right folds it onto the back cover, and the book then turns over to its front. The front names the Book and the
  reading; all of it is drawn in code. A tap, a swipe or Back opens it where it was, and so does a page asked for from
  elsewhere.
- **Choices made here:** after closing at the end it reopens on the last page, not on Al-Fatihah, so the reading
  position is never moved. The closed state is not saved. It does not close while ayahs are being chosen.
- **How:** `ClosingBook` sits around `BookFlip` and animates a picture of the open pages; `BookFlip` only hands it the
  drags that start past an end (`BookEdges`), so the page positions know nothing of covers. Its geometry is physical,
  as the book opens the same way in every language.
- **A new edition** takes an entry in `AppPalette.mushafBindings` and `coverOrnamentOf`, or wears Hafs's.

## D-204: The wheel and a mouse drag scroll on a Mac (2026-12-23)

- **Asked:** the owner, on an Apple silicon Mac: neither the wheel nor dragging with the mouse scrolls.
- **Cause:** two. Flutter's scroll behaviour leaves the mouse out of the devices that drag. And Flutter on iOS moves a
  wheel event's position by the distance scrolled, so it leaves the list (flutter/flutter#190484, open).
- **Decision:** `AppScrollBehavior` adds the mouse. On iOS the app runs on `IosBinding`, whose `ScrollAnchor` puts wheel
  events back where the mouse last was, the workaround given in the issue. Remove it once Flutter fixes it.
- **Not verified:** on a Mac itself; the simulator does not show the fault.

## D-205: A reminder's switch turns it on; its row opens its settings (2026-12-23)

- **Asked:** the owner: the settings under a reminder that is on took the page. The switch should turn it on and off,
  and a tap on the row should show the time and the prayer; turning it on opens them by itself; coming back to the page
  they are folded.
- **Decision:** `AppFoldSwitchTile` for the adhkar, weekly, fasting and after-prayer reminders. A row can be opened
  while off, to set it before turning it on. Which are open is kept by the page only, never saved. The fasts share one
  time, shown under each with a line saying so. The person's own reminders already open their form from the row.

## D-206: The ends of the Mushaf say how it closes (2026-12-23)

- **Asked:** the owner: a hint on the first and the last page, each time one is reached, saying which way to pull.
- **Decision:** `CloseHint`, a small opaque pill at the page's foot (above the controls while they show) that takes no
  touches, fades after `closeHintLife` and goes at a touch. It is not an `AppHint`: it comes every time and asks
  nothing.

## D-207: The keyboard (2026-12-23)

- **Asked:** the owner, on a Mac: simple, pleasant shortcuts, and the arrows turning the Mushaf.
- **Decision:** in the reader the left arrow, Page Down and Space go on, the right arrow and Page Up back, the same in
  every language as the book opens right to left. Past an end they close it; the arrow back, Enter, Space or Escape
  open it. A held key turns pages and never closes. Command (or Control) with 1, 2, 3… opens a tab, with F the search
  from the reader.

## D-208: The closed Mushaf is a solid book (2026-12-23)

- **Asked:** the owner: look at real Mushaf bindings for their thickness and what is written on them; feel the board
  fall shut, and see one solid thing as it turns over.
- **Seen:** green and blue printed bindings (archive.org's scan of the Madinah Mushaf of 1441, and two shop photos):
  a wide gilt laced border, four corner pieces, a medallion with a pendant above and below holding «القرآن الكريم»,
  the spine on the right.
- **Decision:** the cover is drawn that way in code, its medallion's shape and leathers the reading's own. No press's
  name or emblem is copied. The closed book is a box (`book_solid.dart`): boards, spine with the title, gilt page
  edges, one eye over all of it, turned a little so its thickness shows. The cover gathers speed as it falls and the
  book gives once as it lands. No vibration: the reader stays still (`Haptics`).

## D-209: The cover's lettering sits by its ink (2026-12-23)

- **Asked:** the owner: the title and the reading's name are not in their places on the covers.
- **Cause:** Amiri Quran draws low in its line box, by a different depth for each name, so centring the box left the
  words sitting low, the names falling out of their plate.
- **Decision:** each lettering is raised by its measured sag (a fraction of the font size) in `MushafCover`. The title on the
  spine is moved by the same measure.
  `mushaf_cover_test.dart` measures the foil of every reading's cover and fails if it leaves the middle.

## D-210: The closing hint stands over the controls (2026-12-23)

- **Asked:** the owner: the hint in the app's own design, animated, about four seconds to read, above the bottom tools,
  every time the first or last page is opened.
- **Decision:** `ReaderCloseHintLayer` in `MushafPage`, in one column with the controls and the player so it stands on
  whatever is there and comes down when they go. A `ReaderFloatingSurface` that rises in, stays `closeHintLife` with
  its hand nudging the way to pull, and fades. A touch no longer puts it away. It plays again on coming back to the
  tab or from a page over the reader. Replaces D-206's pill and its place inside the pager.

## D-211: The Mushaf closes as an open book does (2026-12-23)

- **Asked:** the owner: the closing does not feel real, the cover takes the page's place; the page should stay in sight
  with the one beside it, as two facing pages.
- **Cause:** a single page's spine was at the screen's edge, so the pages the board closed onto were off the screen and
  blank.
- **Decision:** one movement in three overlapping parts, all from the closing's progress, so a drag or a change of mind
  runs it back: the eye draws back until both facing pages show with their leather round them, the board swings over
  the facing page with a shade in the gutter and gives once as it lands, and the closed book comes to the middle. The
  facing page is built on arriving at an end, hidden under the open one, and pictured with it. Replaces D-208's thud
  after landing.

## D-212: The adhan's hadith urges to pray (2026-12-23)

- **Asked:** the owner: the hadith at the adhan should be about urging to pray; for Fajr and Dhuhr, which have a sunnah,
  the sunnah first, then a hadith that suits.
- **Found:** the notice already put the sunnah before the hadith. The hadith dealt out to all five prayers included ones
  about wudu's rulings, the rows, the adhan's answer and the dhikr after the salam.
- **Decision:** 23 of them no longer rotate (`"rotates": false`), and stay only to be opened from an earlier notice;
  the hadith that repeats the words of Fajr's sunnah line is one. Seven from the Sahihs were added, for Dhuhr (early
  going, four before it), Asr (who leaves it), Isha (even crawling) and any prayer (leaving it, answering the call,
  walking to it). Each pool now has 6 or 7, the Friday pool is unchanged, and the fewest allowed is 5: a shorter round
  is better than hadith that do not ask one to pray. The list still waits for a scholar's review.

## D-213: Each hadith in the notice where it can be acted on (2026-12-23)

- **Asked:** the owner: put the practical ones in the countdown notice that says how long is left, not in the adhan's;
  each in its place, with any explanation on its page; practical, no filler.
- **Decision:** `"at"` replaces `"rotates"` in the list: `before` (wudu, the walk, the rows, the Friday bath), the
  default `adhan` (urging to pray, the adhan's answer and dua), `after` (dhikr, sitting, the night prayer), `none`.
  Before and after a prayer the five share one round, the Friday prayer keeping its own before it and Isha its own
  after it. The Android countdown opens out to the hadith (`prayer_soon_notice_big.xml`); a tap opens its page.
- **Not done:** no explanations: the pinned editions hold none, and none is written here. The list still waits for a
  scholar's review.

## D-214: Storage is in the Listen tab's app bar (2026-12-23)

- **Asked:** the owner: the way to the storage page sits under all the surahs; put it on top or where it is seen and
  easy to reach.
- **Decision:** a named button (icon and «التخزين») at the end of the Listen tab's app bar (`AppBarAction`), reachable
  at any scroll position on Android and iOS. The line saying what is kept on the phone stays at the foot of the list,
  and showing it still starts the storage cap keeper.

## D-215: The night's moments stay named after they pass (2026-12-23)

- **Asked:** the owner: two moon icons with no words on the next prayer's card.
- **Cause:** once the middle of the night or the start of its last third had passed, its text vanished and left the bare
  icon.
- **Decision:** a passed moment says its name and time until Fajr. A passed sunrise removes its whole row.

## D-216: Stopping a Mushaf download is immediate and lasting (2026-12-23)

- **Asked:** the owner: cancelling the download does not stop it.
- **Cause:** the screen changed only after the system had taken every part back, one by one; the notification's own
  Cancel was ignored, so the next launch or the background job asked for the download again.
- **Decision:** stop, pause and delete show their state before the parts are taken back, and a new start waits until
  they are. Each request is named in `wanted.json` and in its parts. On Android, a part cancelled from the
  notification (of the current request, with a connection) stops the download as the app's button does, with the app
  open or closed. The background job re-checks the request before and after it queues parts. iOS notification cancels
  are not read, since iOS also reports system drops as cancelled.
- **The notification:** Android counts cancelled parts as ended and says the download is complete, so the app takes
  the notification down, by the id the plugin posts it under. The system posts one update for each part taken back,
  for half a minute, so it is taken down every three seconds for a minute, unless the download is asked for again.
- **The question:** the sheet asking whether to stop closes itself when the download ends.
- **Checked on an Android 17 emulator:** a stop from the app at 75% left the saved pages as they were and no request,
  and the notification went.
- **Open:** not checked on a phone, nor the notification's own Cancel. A stop from the notification with the app
  closed leaves its words up. Android can also call a part cancelled when the system itself stops it; with a
  connection that now ends the download, and the person carries it on from its tile.

## D-217: What hides goes whole (2026-12-23)

- **Asked:** the owner: make sure nothing else disappears on its own, and keep it from happening again.
- **Found:** between a passed sunrise and the next half minute, the next prayer's card kept a rule over nothing. A
  mosque with no photos kept their gap.
- **Decision:** the card's rule and rows are one widget that decides together; the photos carry their own gap. UI_RULES
  5.10 to 5.12. A test walks the card round the clock.

## D-218: Every notice the app can reach opens with the star (2026-12-23)

- **Asked:** the owner: whatever notification opens the app, the launch screen with the moving star shows.
- **Cause:** the shade asks for the background alone, which beats the theme; only the options a PendingIntent was made
  with beat it (AOSP 13 to main). The download and recitation notices and the system clock's next-alarm tap had none.
- **Decision:** the app's code opens `MainActivity` only through `openAppIntent`. `PluginTaps` makes the downloader's
  and media service's tap intents first, at each process start. A test holds the callers, the download groups and the
  plugin versions to this.
- **Not covered:** Android 12 and 12L (D-176); a new plugin or an immediate plugin `show()`, and a notice another SDK
  draws itself, without their own handling. iOS shows its still launch screen (D-032).
- **Checked on an Android 17 emulator:** the finished download's notice, tapped with the process killed, opened with
  the star.

## D-219: What is awaited takes the next prayer's place (2026-12-23)

- **Asked:** the owner: the reader's prayer pill opens the prayer times; an iqama being waited for shows in place of the
  next prayer, and sunrise likewise.
- **Decision:** `awaitedMomentProvider` picks the iqama being waited for, else sunrise while Fajr's time runs, else the
  next prayer. The reader pill and the adhkar tab's card both follow it. The pill is a 48 dp button that goes to the
  prayer times tab. On the prayer page the iqama card stays on top; from Fajr to sunrise the card under it leads with
  sunrise and names the next prayer on the line under it. A countdown that reaches its moment, or sees the clock set
  back, reads the time again at once. The home-screen widgets are unchanged.

## D-220: Each mosque says where it came from, and what each source says it has (2026-12-23)

- **Asked:** the owner: a Google mark on Google's mosques, an OpenStreetMap mark on the map's, both on one found in
  both, and the mosque's facilities such as wudu and a women's area.
- **Decision:** each row and sheet names its sources in text. Facilities are shown under the source that said them and
  never blended; what a source does not know is left out. OpenStreetMap adds `female`, `drinking_water` and
  `toilets:wheelchair` to the tags read (amends D-112). Google's list search adds `accessibilityOptions`, still Nearby
  Search Pro (amends D-142's field mask); `restroom` and `parkingOptions` are asked only when a mosque is opened,
  through Place Details with its own pause, and kept in memory for an hour.
- **Cost:** Place Details Enterprise + Atmosphere, 1,000 free a month, then US$25 per 1,000; `GetPlaceRequest` capped
  at 32 a day, shared with the place search's picks.

## D-221: Announcements by push, only for who allows notifications (2026-12-23)

The app receives push messages (`docs/PUSH.md`); a sender app comes later. One switch, «App news notifications» in
Settings, Privacy, on by default. It works only once notifications are already allowed: nothing is asked for it, at
launch or when switched. A phone that never joined and may not says nothing to the service: token auto-init is off in
the manifest and `Info.plist`. Switched off, the phone leaves its topics and deletes its token. A debug build joins
only `debug`. No analytics dependency. Messages are never promotional (Apple 4.5.4).

- Android draws the notice natively (`PushNotice`), with the app closed too; the `firebase_messaging` plugin's own
  Android services are removed from the manifest.
- Apple uses `firebase_messaging` for APNs and topics only. The system shows the alert; a tap's route comes from
  `AppDelegate.swift`. The notification center's proxy says it is Flutter's life-cycle provider, or the plugin would
  take the center and forward to it without end. It answers iOS once, with what all plugins asked together.
- A tap may lead to a tab only.

## D-222: Huawei Push Kit receives without Huawei's Gradle plugin (2026-12-23)

- **Asked:** push messages on Huawei phones without Google's services, beside Firebase (docs/PUSH.md).
- **Decision:** `com.huawei.hms:push:6.13.0.302` from Huawei's Maven repository, which is limited to Huawei's groups.
  No `agconnect` Gradle plugin and no `agconnect-services.json`: that file holds a client secret and an API key that
  anyone could unzip from the app, and Push Kit needs only the app id, a public number. It is `huaweiAppId` in
  `android/gradle.properties`, handed to the SDK as manifest meta-data; while it is empty the build works and simply
  has no Huawei push. `HmsPushTransport` is available when the id is there and HMS Core answers that it is usable;
  the device's name is never read. Subscribing gets a token first. `HmsMessageService` hands data messages to
  `PushNotice`. No HMS Core installer: the app never prompts an install. Switched off, the phone leaves its topics
  and deletes its Push Kit token.
- **Not tried on a phone:** Huawei's guide sets the SDK up with the file. Its code takes the app id from the manifest,
  and reads the project id from the file for token and topic requests without requiring it. If a Huawei phone refuses
  either for want of it, pass the project id too.
- **Open:** Huawei does not promise a data message reaches an app that is not running ([message
  types](https://developer.huawei.com/consumer/en/doc/HMSCore-Guides/funtion-description-0000001050148080)); it does
  for a notification message, which the system draws. If tests on a Huawei phone show messages lost while the app is
  closed, the sender and the contract must give Huawei a notification message instead.

## D-223: Privacy policy 3, and Google's services asked before Firebase is used for push (2026-12-23)

- **Asked:** the owner: publish the policy for push and raise its version; tell a phone with Google's services from
  one without, whatever its brand says; be able to send an announcement now.
- **Decision:** policy 3 covers announcements (Firebase, Apple, Huawei) and the place ID sent when a Google mosque is
  opened. Push uses Firebase only when `GoogleApiAvailability` answers success, else Huawei where it can. Neither the
  brand nor the installing store is read. A notice written in the Firebase console is drawn with the app open too.

## D-224: A policy raised in Remote Config is had and agreed to, unless taken back (2026-12-23)

- **Asked:** the owner: a higher version in Remote Config than the one agreed to downloads the new policy and asks for
  agreement, unless the number goes back down; handle it fully.
- **Held already:** the fetch, the copy kept on the device, the screen over the app.
- **Added:** a text that could not be had is asked for again on each return; a version taken back while it is fetched
  shows nothing; a kept copy above the version asked and above the bundled one is fetched again; where agreement comes
  first, push is joined only once this app's policy is agreed to.

## D-225: A place is named by Google and OpenStreetMap asked together (2026-12-23)

- **Asked:** the owner: the place's name on the map debounced; when Google's lookup does not work, something that is not
  Google Cloud answers, or both are asked at once so the other answer is ready. Amends D-184 and D-128 for **naming
  only**: the search's suggestions and the mosques are as they were.
- **One lookup, in core:** `placeNameSourceProvider` (`lib/core/maps/place_name_provider.dart`) is what every screen
  uses (prayer place, map picker, mosques). `PlaceNameSource` takes coordinates and can be told the answer is no longer
  wanted (`place_name.dart`; the services in `place_name_sources.dart`).
- **The race (`ParallelPlaceNameSource`):** Google's Geocoding API and OpenStreetMap's Nominatim are asked together.
  Google's name is used when it comes within 1.5 seconds; after that, the first name either gives. A Google that fails
  at once costs no waiting. The phone's own geocoder is asked only when neither has a name. Without Google Play
  services Nominatim is asked alone, as before. A slow Google is not cancelled, so its circuit breaker still counts it.
- **The moving pin (`PlaceNamer`):** looked up 500 ms after the pin stops; only the latest question is answered, and the
  one before it is dropped. When no one can name the point, the card shows the coordinates and says so.
- **Nominatim's policy:** at most one request a second, now also when callers ask together (`OsmHttp.spaceNominatim`
  had let two waiting callers through at once); the app's name in the User-Agent, nothing about the person; names found
  are kept in memory. 
- **Credit (amends D-184):** no label stands under a place's name. The prayer page, the calculation settings and the
  picker's card carry one quiet line naming the source of the name shown (`PlaceNameCredit`, the mosques page's
  glyphs): «Google Maps», or OpenStreetMap's attribution with its link.
- **Cost and limit:** Nominatim is now asked for every naming, not only when Google fails. Its policy limits the whole
  application, all phones together, to about one request a second: if the app grows past that, it needs its own
  server or a paid provider, or this goes back to asking Nominatim only after Google has been slow or has failed.
- **What leaves the phone (changed):** the point, rounded to about 100 m, and the app's language now go to Nominatim
  every time a place is named, and to Google at the same time where its map is drawn. `assets/legal/privacy.html` and
  `docs/STORE_COMPLIANCE.md` say so. The policy is 4, the same text in the app
  and in `mre_quran_global/privacy/`. **The owner still has to:** commit and push that page before a build with it goes
  out.

## D-226: The nearest mosques are listed as each source answers, marked by glyphs (2026-12-23)

- **Asked:** the owner: ask Google and OpenStreetMap side by side, show on each card a small mark of each source that
  has the mosque, drop the bare «Google Maps» lines, and never word it as if Google were the only source. Amends D-142
  and D-220.
- **As they answer:** the first answer is listed at once and the other merged in when it comes; the list is always made
  from both raw answers, never merged into a partial one. A list that came from OpenStreetMap first never narrows. One
  that came from Google first may lose its farthest rows, when OpenStreetMap shows that a smaller circle holds enough.
  Counts, the radius tag and the pending notes wait for both. If
  OpenStreetMap fails after something was listed, the list is finished with what has come. The requests are those of D-142 and D-191: Google once a
  search, OpenStreetMap the same circles.
- **Merge:** a match by name wins over one by closeness. Closeness alone joins only an entry of Google's to one of
  OpenStreetMap's, and one only: two unnamed neighbours stay two.
- **Marks:** two plain Material Icons (Apache 2.0, in the licences already): a pin (`place_outlined`) for Google Maps
  and a globe (`public`) for OpenStreetMap, each spoken by name («من …»). No logo of either is drawn: the OSMF
  [trademark policy](https://osmfoundation.org/wiki/Trademark_Policy) needs a licence for theirs, and Google's
  [attribution](https://developers.google.com/maps/documentation/places/web-service/policies) asks for its official
  logo or the words «Google Maps» (its page says nothing of other marks), so the words stay on the page and the glyphs
  only tell the rows apart. Google's official logo file is an option not taken.
- **The words:** one line right after the last mosque names the sources shown, each after its glyph: «Google Maps» (also
  when only the place's name is Google's, D-184), Google's other providers, and «Map data © OpenStreetMap
  contributors», which opens the copyright page. It takes the place of the credit under the title, above the list and
  behind the ⓘ on this page. Google asks to «position
  attribution near the top or bottom of the content, and within the same visual container».
- **Privacy:** nothing new leaves the phone for the mosques.

## D-227: Every download goes on when the app is closed, and can be stopped (2026-12-23)

- **Asked:** the owner: every download goes on when the app is closed, can be stopped, and simply works.
- **One mechanism:** all of them go through `background_downloader`, set up once (`SystemDownloader`): files above
  5 MB run as a foreground service on Android, and iOS holds a download without network for 7 days.
- **Recitations:** Android's download job (D-053) now takes them up too, so the batches after the first, and what
  failed, are asked for with the app closed. A batch the system still holds is followed, not cancelled and asked
  again. The notification's Cancel pauses the download, also when pressed with the app closed. Failed downloads are
  tried again when the app comes back to the front. The download's card has its own pause and resume button.
- **Adhan voices and whole tafsirs:** they were fetched by the app itself and ended with it; a voice also ended when
  its page was left. The system fetches them now (`CheckedDownloads`). A file waits beside its place as
  `.arrived` and takes it only once its SHA-256 matches, checked even with the app closed. Each request is written
  down (`downloads/*.json`) until it is here or stopped, and what the system let go is asked for again when the app
  opens and by the download job, a voice from its next source. A server's refusal or a wrong file ends it.
- **Supersedes:** D-130's "the next batch is handed over only while the app runs".
- **Left as they were:** what is fetched because it is being looked at or heard now: a printed page and its
  neighbours, the clip being played, one surah of a tafsir being read, previews, the privacy policy.
- **Limits:** no checksums are published for recitations, so only the file type is checked. Nothing runs after an
  iOS swipe-away or an Android force stop until the app is opened. With the app closed, Android hands over the next
  batch of 300 recordings about every 15 minutes, for up to 7 days; on iOS the next batch waits for the system to
  keep or wake the app, or for it to be opened. A long recording handed over by the closed app may be stopped by
  Android after ten minutes and read as cancelled, which pauses it.
- **Not verified:** nothing was run on a device, and the Kotlin change was not compiled.

## D-228: Ayah starts of the surah recordings are checked by their words (2026-12-24)

- **Asked:** no stutter and no word of a neighbouring ayah in any reciter's voice.
- **Found:** the starts of D-180 were moved to the nearest pause, which in places is the wrong one: an ayah then
  begins up to about 1.6 s early or late.
- **Decision:** every boundary that is not in a clear, quiet pause, or whose ayahs' lengths do not fit their
  letters, is checked against the reading's own text: the next ayah's first word is placed by forced alignment
  (torchaudio MMS_FA), and a new start is taken only when the sound proves it: it lies in real silence that ends at
  that word, and is at least 8 dB quieter than the old start. Whisper's agreement alone was tried and dropped: it
  completes a clipped word, so it passed the old and the new start alike. Anything not proven is left as it was.
  The checking runs on the maker's machine; nothing of it ships.
- **Corrected:** `qalon-hudhaify` 314 starts, `qalon-husary` 3, `shubah-hudhaify` 9,
  `warsh-husary` 1.
  Also `douri-husary` 4.
  And `douri-saltani` 302.
  Then, checked from whole files: `warsh-dosary-surah` 454 (11 refused, 206 unsure) and `warsh-abdulbasit-surah`
  417 (212 refused, 451 unsure), most by about 0.35 s earlier.
- **EveryAyah:** `minshawi-teacher` 41:3 (19.398 s) carried the next ayah and is cut too. `muaiqly` 35:4 (8.245 s) and 56:80 (4.023 s) carried the next ayah and are cut (`ClipCuts`,
  as D-175).
- **Not verified:** by ear.

## D-230 — Broken ayah files are served by the app (2026-12-24)

- **Fact:** some EveryAyah files cannot be played. `ajmi` 29:29, 33:50, 34:29, 37:20 and 74:40 are empty.
  `minshawi-teacher` 39:6 holds the rest of the surah (41 minutes); 56:79–56:86 each hold the next ayah's words; 2:286
  and 89:29 repeat the ayah before; 89:30 holds 89:29's words. `fares-abbad` 7:7 is a copy of 7:8. `warsh-jazaery`
  4:12–4:14 each hold the words of two ayahs later; its 12:94 opens with the end of 12:93, and 19:30 and 19:31
  overlap; from 12:101 to the end of surah 12 each file is shifted and 12:111 is in none. Its 9:8, 17:25, 19:91,
  21:38, 21:57, 26:52, 26:106, 26:126, 27:36–27:38, 28:85, 55:62, 55:63, 55:75 and 56:68 hold another ayah's words.
- **Decision:** these 51 ayahs are played from `mre_quran_global/recitations/repairs/`, cut from the same reader's
  surah recording, copied from the file that holds their words, or trimmed (`repaired_clips.dart`, with each SHA-256). Every
  other file still comes from EveryAyah. Mirrors are not asked for them: they copy the fault or lack the file.
- The D-175 cut of `warsh-jazaery` 19:30, which also dropped «وجعلني نبيا», is gone.
- Two files held the whole next ayah and are cut before it (`ClipCuts`, as D-175): `minshawi-teacher` 2:18
  (15.55 s) and `muaiqly` 2:258 (35.18 s); so are `muaiqly` 8:41 (35.69 s) and 34:2 (15.61 s) and
  `husary-muallim` 2:145 (66.94 s).
- **Limit:** a copy already saved on a phone stays until the person removes that download.
- **Checked:** the first and last words of each replacement, by transcription. Not by ear.

## D-231 — The rail stands inside the system's column (2026-12-24)

- **Asked:** on an unfolded iPhone Duo in Arabic the rail should be at the far right, on the status bar's side, since
  it hides and shows anyway.
- **Decision:** replaces D-156. Where the start edge's inset is wider than the end one by `systemColumnMinWidth` or
  more on a large window (`railInSystemColumn`), the rail stands at the start edge inside that column, centred
  vertically, under the status items, with `RailLayout.margin` from the window's edge (the owner's report,
  2026-12-24: centring it in the column left almost none). Over the Mushaf it takes only what it needs past the column.
- **Checked:** on the simulator's unfolded screen.

## D-232: each store picture is kept once, in app_assets/screens_mockup

- The rendered pictures were committed twice: under `app_assets/screens_mockup` and again in the folders fastlane
  uploads from. Only `screens_mockup` is committed now (by platform, size and language); the Fastfiles copy from it
  into a temporary folder when they upload, and `tool/validate_store_metadata.py` checks it directly.
- The stores' icons moved beside the icon's masters in `app_assets/icon`; the feature graphic has no second copy.
- Only the sizes a store requires are made (`tool/store_assets`).

## D-233: The Qibla is worked out from where the phone is now (2026-12-24)

- **Found:** the direction came from the saved place, and a fix within 1 km of it keeps the old one (right for prayer
  times). In Makkah that can point the opposite way.
- **Decision:** wherever location is allowed, whatever place the prayer times use, the Qibla page takes a fix,
  unrounded, as it opens and when the app is come back to. A card says where the direction is from (the fix and its
  accuracy, or the saved place and when it was taken) and a tap takes the place again, for the Qibla alone. The
  distance to the Kaaba changes nothing (the owner): within tens of metres of it the fix's own error can turn the
  angle, and the accuracy on the card is what says so.
- **Checked:** the bearing against a WGS84 geodesic at 22 places: within 0.25°. Not tried in Makkah or on a phone.

## D-234: Each of the adhan, the Qibla and the mosques keeps its own place (2026-12-24)

- **Asked by the owner:** where the phone is now, else the last place saved, said with its name and date and shown on a
  small map; the three have separate places, and one with none borrows the newest of the others.
- **Decision:** the Qibla and mosques pages save their own place (`qibla.place`, `mosques.place`) and read the phone as
  they open where location is already allowed; nothing asks for the permission without a tap. A place picked on the map
  holds while the page is open, and is the saved one after. The adhan's place moves only from its own page; where it has
  none it takes the first one the others find, once, so the page and the alerts never differ.
- **One card** (`PlaceCard`) on all three: whose place it is, when it was found, a still map (Google's lite picture,
  or OpenStreetMap), with a button on it that reads the phone and one that enlarges it (`AppMapPreview`, reusable). A
  tap anywhere on the map opens it to choose. No place name: the owner finds the map says it (supersedes the name on the card and on the mosques' heading).
- **Supersedes** the parts of D-137, D-192, D-196 and D-233 that said the mosques' place is never read on opening or
  saved, and the Qibla's source card.

## D-235: A prayer alarm comes back until it is stopped (2026-12-24)

- **Asked by the owner:** an alarm that stops by itself after ten minutes is no alarm: it should put itself off and ring
  again, as many times as it takes, and a new plan should go over the old one instead of cancelling everything first.
- **Decision (Android):** a ring is kept as a snooze the moment it starts (`PrayerAlarmSnoozes`, one for each ring), due
  after ten minutes and the snooze length. Stop takes it away; anything else, nobody answering, the system killing the
  app, a force stop, a restart, brings it back. A ring of the same alarm's next day takes over from it. Removing or
  switching off the alarm takes it away. A snooze due while another alarm rings is put off again; a new alarm takes
  over and the one ringing comes back later.
- **Also:** the notice that stands in when the service may not start repeats its sound; a volume change of more than one
  step is not a press; `AlarmChain` arms the next alarm of a new plan before it cancels the old one.
- **Supersedes:** ringing out into a silent notice (D-105, D-115). The «missed alarm» notice stays for a ring the phone
  was off for.
- **iOS:** a ring has an id made of its key, moment and words, so one that did not change is not set again. New ones
  are added first and only then are those no longer wanted removed; if any fails the old ones stay and the plan is made
  again. Plans run one after another. A removed or switched-off alarm loses its counting snooze; allowing alarms in the
  phone's settings plans again.
- **Not on iOS:** AlarmKit rings and snoozes by itself; the app is not told of an ignored one, so it cannot promise the
  automatic snooze there.

## D-236: A stopped reading stays stopped, and pages saved by reading are counted (2026-12-25)

- **Reported (the owner):** after a pause or a cancel the download carried on by itself and lost its buttons; a
  reading whose pages were saved by reading them offered no way to remove them.
- **Now:** a pause or a stop ends the «being made ready» state at once (what had arrived is unpacked quietly), and
  parts the system still holds for a download nobody asks for (`wanted.json` gone) are cancelled again. While parts
  are unpacked and others still come, the pause and cancel buttons stay. The pack counts again when a page is saved
  outside a download, so the card offers delete.

## D-237: The update rules are followed while the app is open (2026-12-25)

- **Reported (the owner):** the update did not seem to work. The comparison with the installed build was right; the
  gaps were around it.
- **Now:** Remote Config is fetched again each time the app comes to the front (and the realtime listener is set
  again if it gave up), at most every fifteen minutes in a release; an optional update is offered once for each newer
  build, a rule already known when the gate is made included; a required update arriving or being taken back leaves
  the app under it where it was.

## D-238: A tap with location off lets Android ask to switch it on (2026-12-25)

- **Asked (the owner):** Android's own dialog to switch location on, in place of being sent to the settings.
- **Now:** from a tap (*Use my location*, a map's button) Android asks for the fix even with location off, so Google
  Play services shows its dialog; the wait is then 60 seconds. Refused, or with no Google services (Huawei), the
  app's notice and its settings button say what to do, as before. iOS is as before. The start-up read stays silent
  (D-052, whose last sentence this replaces for Android).
- **Not a new dependency:** `geolocator` already shows the dialog.

## D-239: The Qibla's maps draw the way to the Kaaba and which way the phone points (2026-12-25)

- **Asked (the owner):** a line to the Kaaba and the person's direction on the Qibla's map, and on the large one.
- **Now:** both maps draw, from the point under the pin, the great-circle way to the Kaaba (so it leaves on the
  compass's bearing; a straight line on a Mercator map would not) and a beam toward where the top of the phone points.
  No beam without a compass, or where it cannot be trusted. Google's map and OpenStreetMap's alike; the prayer and
  mosque maps are as before. Nothing new leaves the phone.

## D-240: A part of a stopped download never starts (2026-12-25)

- **Seen (the owner):** after a pause or a cancel the reading went on downloading, not only looking so.
- **Cause:** `background_downloader` takes parts back one at a time, and waits for each part's finished callback
  (which unpacks) before it cancels its work; the system meanwhile starts the parts not yet reached.
- **Now:** each part asks before it starts (`beforeTaskStart`) whether its request is still the one kept, and a
  stopped one fetches nothing; a stopped part that arrives is left for the app to unpack. Parts already on their
  way when the button is pressed (about 4 MB each) may still finish. Parts asked for by an earlier version have no
  such check.

## D-241: The update covers everything, and the rules are fetched until they arrive (2026-12-25)

- **Seen (the owner):** builds 8 and 9 asked for no update whatever was published.
- **Cause:** the Firebase API keys in the app (Android and iOS) answer `API key expired`, so no build fetches
  anything from Remote Config. Google refuses the key itself (deleted, replaced or given an end date): it is looked
  for in Google Cloud Console, under Credentials. Restored, the builds already installed work again. A new key is a
  store release, not a patch: it goes in `google-services.json`, `GoogleService-Info.plist` and
  `firebase_options.dart`, and `Firebase.initializeApp` refuses options that differ from the native files.
- **Also fixed:** a fetch that fails (a slow or dropped connection) is tried again after 5 s, 15 s, 1 min, then
  every 5 min, and on each return to the app; the first fetch of a run ignores the fifteen-minute cache; the wait
  is 30 s. The offered update shows over whatever page is open. A required one also holds the back button, and
  says how to update by hand when the store cannot be opened.

## D-242: The phone's direction only where the phone is, and closer maps at the Kaaba (2026-12-25)

- **Asked (the owner):** the person's direction on the map only for where they are; a saved place must be updated
  or confirmed; see the Qibla from around Mecca and inside the Grand Mosque.
- **Now:** the beam is drawn on the small map only for a fix of this visit (read silently on opening, where
  allowed), and on the large map only while the pin rests there. A saved or chosen place says it is not where the
  person is and offers to update. The line is drawn down to 3 m from the Kaaba, the Qibla's maps stand closer near
  it (to zoom 19), and within 500 m the page says a small location error turns the direction.

## D-243: A failed reading download is asked for again while the app is open (2026-12-25)

- **Asked (the owner):** what happens when a download fails on a slow connection.
- **Before:** after each part's three tries the reading rested until the app was come back to or run again.
- **Now:** it is also asked for again after 15 s, 1 min and 5 min, counted afresh once a part arrives or the person
  asks; a pause, a stop or a delete ends it.

## D-244: iOS can be released from a GitHub Mac too (2026-12-25)

- **Asked (the owner):** choose GitHub or Codemagic for an iOS release, Codemagic unless said otherwise.
- **Now:** `ios_builder` in «Release & Deploy». The GitHub job repeats codemagic.yaml with the same signing tools
  (`codemagic-cli-tools`). Both take an Xcode 27, not necessarily the same one. No release has been made from it yet.
- **Cost:** a private repository's Mac minute counts as ten, so Codemagic stays the default.

## D-245: The index is quiet sheets of rows (2026-12-25)

- **Asked (the owner):** the surah list is tiring on the eye: a card to each row, a star, three tags and a button.
- **Now:** the rows of the index share one sheet between headings, parted by hairlines. A surah is its number, its name
  in the Quran font (in Arabic), one quiet line «مدنية · ١٧٦ آية», the page number alone (a screen reader hears «صفحة»)
  and the button for more. Its place in the order of revelation is told only when the list is in that order; the sheet
  of facts has it always. Juz, hizb and sajda rows are drawn the same way, and search results keep a sheet each.

## D-246: A preview map waits for its list to rest, and stays (2026-12-25)

- **Asked (the owner):** pages with a map stutter a little as they are scrolled down.
- **Cause:** Google's map is a view of the phone's own, made on its main thread (it cannot be made on an isolate). In a
  lazy list it was made while the list moved, and thrown away and made again each time it came back.
- **Now:** a preview makes it once the list rests, and keeps it while its page lives.
  Until then its room shimmers.
- **Not done:** Flutter's newer platform views (HCPP, Android 14 with Vulkan) are opt-in on stable 3.50 and need a store
  release; try them on real phones before turning them on. Not measured on a device.

## D-247: The Friday adhan shows the ayah of Al-Jumu'ah (2026-12-25)

- **Asked (the owner):** at a prayer show what urges a Muslim to it; on Friday the ayah of the call (62:9) rather than
  the hadith of the hour of answer. Keep the hadith on missing Asr: it urges more.
- **Now:** 62:9 is in every Friday adhan notice and on the page it opens, its words read from the verified Quran text.
  The hadith list is not edited (a bundled asset would need a store release). The other Friday adhan hadith are no
  longer shown; those before the prayer stay.
- Adhan hadith that do not urge to the prayer itself (what to say at the call, the voluntary prayers) are left out of
  the rounds (`PrayerHadithBook.notUrging`).

## D-248: The occasions, and the Tools tab's features as one list (2026-12-25)

- **Asked (the owner):** reminders of the important days; the features list did not look good.
- **Now:** «المناسبات» counts down to each, with a reminder at 9 pm the evening before, on until turned off. Ashura,
  Arafah and the Eids have none of their own, as the fasting reminders and prayer alerts cover them. The night journey
  is worded as remembered on a date that is not established, with no act of worship named. The Mawlid is not listed.
- It is under the `reminders` feature, so a Remote Config list already sent does not hide it.
- The folded features are rows of one card.
- On the iPhone the occasions' reminders are held ahead of everything else in its 64, so they come with the app never
  run near their day.

## D-249: The index's search and the mini player make room as a page is read down (2026-12-25)

The owner's request.

- In the index the tabs stay; the search field and the surahs' filters, now one row, slide away as a list is read down
  and come back on the first scroll up. They stay for a list too short to scroll without them, during a search, and
  with a screen reader.
- The mini player folds to a pill (play, what is playing, stop) the same way, and is full again on scrolling up, at the
  top, on another tab, or when a recording fails. The page's room stays that of the full player, so scrolling lays
  nothing out again.

## D-250: The features lead the Tools tab, and the player jumps by seconds (2026-12-25)

The owner's requests.

- Under the search, what to read now leads the tab. Then the features as tiles under three headings, nothing folded
  (replacing the fold of D-248 and its saved choice): prayer, adhkar and duas, learning and occasions. Listening has
  no tile, having a tab of its own.
- Each tile has a picture on a disc of its heading's colour: a compiled `.vec` in `assets/tools/`, with the same picture drawn
  in Dart (`lib/core/fallback_assets/`) for a phone patched without it (AGENTS.md, «Pictures»).
- The mini player floats on the tab bar's surface. A search for a reciter looks through every reading; choosing one
  of another reading listens in it. Quran search shows the index's own surah rows.
- The large players have back and forward buttons of 10 seconds, or 5, 15 or 30 as chosen, and their previous and next
  go an ayah or, as chosen, a surah.
- The mini player's pill is one row: play ringed by the ayah's progress, and what is playing. Its surface grows and
  shrinks between the two.

## D-251: A word the file before took is given back (2026-12-25)

- **Asked:** the owner heard ayahs that end by starting the next one (Bukhatir 2:58, Al-Budair 21:103, Matroud 15:39,
  Al-Ajmi 34:51, Yasser Ad-Dussary 7:67) and asked for the end to be in the silence, for every reciter.
- **Found:** every ayah file of the 30 EveryAyah reciters was measured. In thousands the words end, a silence follows,
  and the file closes with 30 to 700 ms of the next ayah's first sound, which the next file then lacks. A check by
  lengths and by edges alone had not shown it (D-175 looked for copies, and nothing is copied).
- **Decision:** `LateCuts` (`data/late_cuts.dart`, generated) lists 4,085 such files: where the words are over, how much
  follows, and the digital silence the next file begins with. The file is played up to the cut, and the next ayah opens
  with that end of the file before it, as one source (`RecitationSource.lead`; `SourceLayout` keeps the engine's
  indexes and positions those of the sources). No file is changed or hosted: thousands of repaired copies would not
  fit the media host.
- **Offline:** a saved ayah whose neighbour is not saved plays without the lead, never needing the network, and the
  neighbour is saved for the next time.
- **How one is listed:** a silence and then a burst at the end of the file (5,135 files), then the last words of the
  ayah and the first of the next aligned with the sound (MMS_FA forced alignment, on the maker's machine; nothing of
  it ships). 3,501 passed a silence of 150 ms and an unchanged transcription and the alignment did not say the burst
  is the ayah's own; 584 more were taken where two alignments, of two words and of four, put the next word inside the
  file at one place. 812 others hold no word of the next ayah, and about 200 stayed unsure and play whole.
- **The Warsh basmalas:** Yassin Al-Jazaery says it inside each surah's first file (all 112), so a repeated first
  ayah repeated it. It is now a step of its own from that file (`OpeningBasmalas`, `Reciter.basmalaInFirstAyah`).
  Ibrahim Al-Dosary's files say none, so his Al-Fatiha 1 is played before each surah; a surah saved before this
  plays without it offline until that file is had.
- **Also:** `minshawi-teacher` 43:26 held 43:25's words and 43:27 held 43:26's; both are served by the app (D-230).
- **Not verified:** by ear, beyond the owner's five. A file that runs into the next with no silence between is not
  found by this. The bundled lengths are still of the whole files.
- **Surah recordings:** the starts that lie in speech, a sample of the rest, and all of `warsh-abdulbasit-surah`
  were aligned the same way. 151 starts were moved (145 of them Abdul-Basit's, most where the next ayah had already
  begun; Shu'ba 2:2, 3:2 and 28:2 cut ayah 1 short). They are in `TimingFixes`, applied over the timing files, so
  that they can ship in a patch.
- **Making them again:** `tool/recitation_timing/` (its README); the three data files come out of it unchanged from
  what the first run found.

## D-252: One style of tile, and a mini player that moves (2026-12-25)

- **Owner's report:** the Tools tab had pictures while the adhkar pages kept the old icon tiles.
- **Tiles:** every browsing grid is `AppArtTile` (`docs/UI_RULES.md` §2). The adhkar and duas sections and the Listen
  tab's modes and quick starts got pictures of their own, drawn by `tool/build_tool_art.py` like the tools'. No
  picture shows a living being. No shape may be read as a cross (owner's request): the worry heart
  wears one slanted bandage. Ruqyah has a picture of its own, told by its group's id, as the catalogue is an asset. The new assets arrive with the next store release; a patched phone sees the drawings.
- **Mini player:** it folds only after 64 px read down and is full again after 40 px back up (owner's request, not to
  react to every touch). Play or pause glides between its two places; with animations off it jumps.
- **Discs:** one colour, the chosen accent's `primaryContainer`, so it follows the person's colour in both themes
  (owner's request). The picture itself is one for every theme.
- **Own pictures:** `AppImage` shows any kind of picture from an asset, an address or a file; a file of the same
  name beside a built picture takes its place (`docs/UI_RULES.md` §2).

## D-254: Switching an alarm off asks for how long (2026-12-26)

- **Owner's request:** as a phone's alarm clock does. The switch asks: the next ring only (named by its day and time),
  or altogether. The first keeps the alarm on and dismisses that one ring, as the notice's button does; the row says
  so and offers it back. Closing the question changes nothing. With no ring ahead (no place), it is switched off.

## D-255: The guide's settings buttons stand in this phone's card (2026-12-26)

- **Owner's report:** people get lost. The one «open the settings» button was under every maker's card, off screen.
- **Now:** the buttons are at the top of this phone's card, each named by the page it opens; for battery saving, the
  maker's auto start page has its own where the phone has one. Other phones' cards have none: their pages cannot be
  opened from this phone. They open with the channels the app already has, so a patch carries it.
## D-253: The «upcoming alarm» notice is of the usual importance on Android (2026-12-26)

- **Owner's report:** the notice did not show, even with the shade pulled down. Likely cause, from the code and not
  seen on a phone: some Android phones tuck away or hide a notice of minimum importance.
- **Now (owner's request):** default importance, in a new channel (`prayer_alarm_upcoming_heard`), the old ones
  removed: an icon in the status bar and the notification sound, no banner. This amends the 2026-12-09 amendment.
  Its buttons stay native, so they work without the app opening.
- **iOS keeps it silent:** there a notice with a sound also shows a banner.
- **Ships only with a store release** (Kotlin).
- **Only the Hide button removes it (owner, same day):** ongoing, and when a swipe still takes it (Android 14 allows
  that of an ongoing notice) it is shown again without a sound. It still goes when the alarm rings or is stopped. This
  replaces «a swiped notice is gone for good». On iPhone a notification can always be swiped away.

## D-256: what is heard is kept, by the player itself

- **Asked** (2026-12-26): keep every second heard, wherever listening began, as SoundCloud does.
- **Decision:** a disk cache under the player. What it reads over the network is written as it passes, read from the
  phone the next time, and only the parts never heard are asked for. 1 GB, the recording heard longest ago first out,
  kept out of the backup and where the system does not empty it. Removing everything in the storage page removes it.
- **How:** `just_audio` 0.10.6 from the owner's fork, `elshoram974/just_audio`, branch `claude/stream-cache`, pinned by
  commit in `pubspec.yaml`. The cache is `reedom/just_audio`'s: ExoPlayer's `SimpleCache` on Android and an
  `AVAssetResourceLoader` on iOS. Changed in the fork: where it is kept, and on iOS at most about three minutes are
  loaded ahead (AVPlayer takes the whole file otherwise).
- **Not chosen:** a proxy on the phone, as `LockCachingAudioSource` and `http_cache_stream` are (it needs cleartext
  HTTP allowed, which the owner does not want); downloading beside playing (twice the data); a copy of the package in
  this repository.
- **Not covered:** the storage page does not show its size, and a surah heard whole does not show as downloaded.
  It is native code: a store release, not a patch.

## D-257: a surah's recording is played as one, and the times only follow it

- **Asked** (2026-12-26): no ayah may be heard cut, or begin with a sound of another; listen by the surah, with the
  ayah shown still changing with the voice, also with no internet.
- **Decision:** the ayahs of a surah's recording that are heard one after the other are one place in the player, from
  the first to the last. Their times (D-180) no longer cut the sound: they say when to show the next ayah, and where a
  seek or a repeat goes. The change is timed to the edge, not left to the position the player tells every 200 ms.
- **Still cut:** each ayah when it is repeated by itself, and the ends of a range chosen by the person.
- **The opening:** what a recording says before a surah's first ayah can be heard as its basmala
  (`SurahRecording.opensWithBasmala`), one with the ayah after it.
- **Offline:** the times are in the app and the sound is the saved surah or what was heard of it (D-256), so nothing
  of the ayah shown needs the network. A test plays a whole saved surah and compares the ayah shown with the times.

## D-258: every reciter is heard from surah recordings, and the ayah files stand in

- **Asked** (2026-12-26): all reciters play by the surah, as SoundCloud does, with what is heard kept; and nothing
  stops because one server does.
- **Decision:** the 29 Hafs voices and Warsh Al-Jazaery have a `SurahRecording` (mp3quran.net, D-180) and keep
  their ayah files (EveryAyah). The surah recording is played. When its host refuses a surah (404, or 5xx or
  unreachable with the phone online), or the phone is offline and only the ayah's file is kept, that ayah is played
  from its file, which has its own mirrors (D-135). A download whose host fails turns into the ayah files; a
  download made before this change keeps its ayah files and stays playable. Where a recording opens with no
  basmala, the reciter's own basmala file is played before it.
- **Only Warsh Al-Dosary** has no surah recording that says the same as its files; its sheikh has a second voice
  by the surah (`warsh-dosary-surah`).
- **Times:** mp3quran.net's, set on the pauses (`tool/recitation_timing/surah_timings.py`). Three it lacks or gets
  wrong are in `filled_times.json`.
- **Al-Imran of Al-Minshawi with children:** mp3quran.net's file has no ayahs 75 to 92, so the app serves a copy
  with them put in from EveryAyah (`mre_quran_global`, `recitations/README.md`).
- **Two halves of an ayah** (a Mushaf that counts it as two) are said once by a surah recording counted as Hafs:
  nothing says where its file would be cut.
- **Cost:** Abdul Basit's surah files are 32 kb/s (his ayah files are 192), Al-Hudhaify's and Al-Muaiqly's 64.


## D-259: the space limit covers what is heard too, and a full phone is said

- **Asked** (2026-12-26): every case of space: the limit in the settings reached, and a phone with none left.
- **Decision:** one limit covers the saved files and what the player keeps of what is heard (D-256). The player
  takes the limit itself and drops what was heard longest ago; the saved files get what it leaves. Downloads are
  still never removed and do not count. The storage page shows what was heard, in the total and on its own row, and
  deletes it with the rest (by surah, by reciter, the old ones, all).
- **The phone:** the player keeps nothing once less than 200 MB is free and plays on by streaming; this is said once
  in a session. An ayah file that cannot be written is streamed, not shown as a failure. A download larger than the
  room left (less 100 MB) is not begun, and says both sizes; one that fills the phone stops as "out of space".
- **Heard to its end:** a surah the player kept whole is shown as on the phone, like a downloaded one, and plays
  with no internet. It is not a download: past the limit it goes with the rest of what was heard.
- **Not on other platforms:** only Android and iOS tell the free space; elsewhere nothing is said or held back.

## D-260: the voices with no ayah files have a second copy of their own

- **Asked** (2026-12-26): every reciter has somewhere else to come from when one server stops.
- **Found:** 30 voices can fall back to their ayah files (D-258). The eight surah-only voices of the other readings
  had nothing: mp3quran.net's older addresses (`serverN.mp3quran.net`) only redirect to the same CDN.
- **Decision:** their 912 surah files are copied byte for byte (so the times hold) to releases of
  `mre_quran_global`, one a reciter (`AppConfig.recitationMirrorBase`, `SurahRecording.mirrored`), made by its
  workflow `recitation-mirrors.yml`, which checks each size and lists every SHA-256. The app streams, downloads and
  finds what was heard at either address; the copy is used only when the first does not answer, and the Remote
  Config switch `recitation_mirrors` (D-135) turns it off.
- **Rights:** mp3quran.net publishes no terms; the permission request stays open (`docs/PLAN.md` item 7).

## D-261: The prayer alerts are not offered the first time the app is opened (2026-12-26)

- **Asked (the owner):** the first opening already shows the printed Mushaf sheet and its warning; this one comes another time.
- **Now:** `AdhanSuggestionScope` stays quiet in the first opening and offers from the second.

## D-262: the storage page lists what was heard, surah by surah (2026-12-26)

- **Asked (the owner):** what is kept shows without a whole download: the surah, from which time to which, and on a hint
  the ayahs.
- **Now:** under «ما استمعت إليه» each surah and reciter has its kept parts, an (i) naming their ayahs, and a tap that
  forgets it. This closes what D-256 left out.
- **How:** the fork of `just_audio` tells which bytes of a file it keeps. The recordings have one bit rate, so a byte is
  a time (`KeptParts`), off by a few seconds at most. It is native code: a store release.
- **Said as kept, not heard:** the player loads a little past what was heard, and that is kept too.

## D-263: what was heard is played, not deleted by a press (2026-12-26)

- **Asked (the owner):** a press on a kept surah should not delete it: it should recite it, and what is kept should go
  into a playlist.
- **Now:** a press recites the kept parts by their own reciter, an ayah two parts share once. The row's menu adds them
  to a playlist or deletes them. The «ما استمعت إليه» row deletes all only by its button. This replaces the tap of D-262.
- **Not promised:** a part that does not start the file may need the network to start; a playlist does not protect what
  is kept from the space limit.

## D-264: what is being heard is listed while it plays (2026-12-26)

- **Asked (the owner):** what is being heard should show on a refresh, without stopping the recitation.
- **Why it did not show:** the player lists a piece of its cache only once it is whole, or the load ends.
- **Now:** the pieces are 512 KB, not 5 MB (the `just_audio` fork). Under what the cache library recommends, which only
  costs more small files. Starting a surah no longer waits, on the main thread, for a cache of many pieces to open.
  The page still reads on opening and on a pull. Native code: a store release.

## D-265: what is heard can be left unkept, and a big store never holds the screen (2026-12-26)

- **Asked (the owner):** some listen to every reciter: no hitch whatever is kept. And a switch for listening online
  only, on by default, that warns before it is turned off.
- **The switch** (storage page): off, the player is told to keep nothing new (more free space asked for than any phone
  has, so what is kept still plays) and listening saves no ayah file. Downloads are the person's own and stay.
- **Off the screen's thread:** the kept list is worked out in another isolate, the page builds only the rows on screen,
  and a delete builds a reciter's addresses once, not for every file.
- **Store release:** the player also never waits for its store on the iPhone's main thread.

## D-266: The Qibla compass confirms closer (2026-12-27)

- **Reported:** people in Egypt and Saudi Arabia found the direction a little to the right of the Qibla while the page
  said they faced it. The cause in their hands is not known.
- **Found by replaying a turn:** the steadied needle runs a little behind a turning phone, and "facing the Qibla" held
  up to 6° off, on the side the person had turned to, with no number to turn back by.
- **Decision:** facing the Qibla comes in within 3° and goes out past 4° (amends D-088). Once the needle has caught
  up, a phone further off is told which way to turn and by how many degrees.
- **Also:** the Kaaba on the dial stands upright; turned with the card it leaned by the Qibla's bearing.
- **Rejected:** a needle that follows a turn closely: it shakes more while the phone is still (the owner's call).
- **Limits:** this does not correct a phone's own compass, which steel, a magnetic case or a poor calibration can turn
  by several degrees.

## D-267: A playlist is listened to as a thing of its own (2026-12-27)

- **Reported (the owner):** a playlist set to repeat without end stopped at its end. The repeat was kept only in the
  open page: chosen while the list played it changed nothing, and a start from the list, a passage or «continue»
  went back to once.
- **Kept for each playlist** (`recitation.playlistMemory`, on the phone, apart from the playlists so that listening
  never writes them again): how it repeats, and where it was left. Heard to its end it starts over; a place whose
  passage was taken away is not offered; another voice goes on from the ayah, not the time.
- **The players' bars** are of the surah being heard, or of a passage's part of it, not of all that is queued. The whole
  playlist's length is written on its page and in the player, from the lengths that ship with the app: nothing is
  fetched for it. The skip buttons still cross from one surah to the next.
- **The player** shows a playlist by its passages, with a card that opens its page. Its play buttons are also its pause.
- **What is saved** (heard, downloaded, or a reciter's files) names the playlists it is in, in the same voice; a passage
  can be copied to another playlist.
- **Patch:** Dart only, and no icon that 1.2.8+11 does not ship.

## D-268: What is saved is found by what it is and whose it is (2026-12-27)

- **Asked (the owner):** surahs, ayahs and playlists downloaded from all over the app landed in one list with no order.
- **Downloads:** what is not finished comes first, in the order it is fetched. What is on the phone stands under its
  reciter, in the order of the Mushaf. It narrows to surahs, juz (with the whole Mushaf) or ayahs, or is shown under the
  playlists it is in; a choice with nothing in it is not offered.
- **One card for each reciter or playlist** (`SavedGroup`), not one for each recording: how many and how much on top,
  then the first four rows until all are asked for. All of a reciter's can be deleted at once, and all that is coming
  paused or gone on with. A download still coming shows how far in a ring that is also its pause.
- **What was heard** (storage page) is the same cards, the last reciter heard first: it can be thousands.
- **«In a playlist»** over more than one surah means the playlist has some of each, so the whole Mushaf is not in one
  that has a surah of it.
- **Nothing stored changes:** all of it is worked out from what each download already is.

## D-269: A sleep timer says when it will stop (2026-12-27)

- **Reported (the owner):** someone listening to fall asleep could not tell when the sound would stop. The time left
  stood at the end of the notification's line, where the system cuts it, and the end of a surah had no time at all.
- **The clock time** comes first, before the reciter in the notification: «يتوقف ١١:٤٥ م · ٢٠ دقيقة متبقية». The mini
  player and its small pill say it too, the full player counts down beside it, the sleep screen has it under the time
  left, and each choice of the sheet says when it would stop. A tap on the time opens the sheet, wherever it is
  shown; on a phone it takes «next»'s place in the mini player.
- **The end of a surah or juz** is worked out from the lengths and the speed, and marked «نحو». It is not said while
  paused, or while the juz goes on past what is queued.
- **No timer button in the notification:** Android shows five and all are used, and a moon icon would need a store
  release.
- **Patch:** Dart only.

## D-270: The player speaks of surahs, not of ayahs (2026-12-27)

- **Reported (the owner):** the player looked as if it played ayahs only. It plays whole surahs, but its name and its
  list were of one ayah after another.
- **Now** it is named by its surah, with «آية ٢ من ٧» under it, and lists the surahs to come and the one it goes on to.
  The ayahs left of the surah are behind a button, for jumping to one.
- **Patch:** Dart only, and no icon that 1.2.8+11 does not ship.

## D-271: Videos of recited ayahs, made on the phone (2026-12-27)

- **Asked (the owner):** share ayahs as a video over moving nature, the words coming together as they are heard.
- **How:** Flutter draws the words and the caption (`VideoArt`), for the preview and, as pictures, for the film; the
  phone's own code lays them over the background and encodes (Media3 on Android, AVFoundation on iOS). No FFmpeg, no
  Google service, nothing is uploaded. The constants of the motion are in Dart (`VideoMotion`) and sent to both.
- **Words on time:** measured for twelve reciters (quran-align, CC BY 4.0, `tool/build_word_timings.py`), else
  estimated from the length of the recording. The voice is cut as the player cuts it.
- **Backgrounds** are loops of a few seconds from the National Park Service, public domain, hosted in
  `mre_quran_global` with their sources. Six ship with the app, so a video can always be made with no network. A new
  video opens on what suits its ayahs among those on the phone.
- **Sounds of nature** (thunder, rain, sea, water, night, birds) can go under the recitation. Off until chosen, for not
  everyone wants anything with the Quran; no music. Each background offers its own, several can be heard together, and each
  has its level. The reciter stays the louder: a sound is played at half of its loudness at most, several together share
  that half, and birds, whose chirps stand out, at .3. Measured on 2:255 and 13:12 of the reciters hosted by EveryAyah,
  the quietest is at −23 LUFS and the loudest a sound can be is about −29; of the eight
  reciters hosted on mp3quran.net the quietest is at −19 (two surahs of each). They ship with the app and
  are made by `tool/build_ayah_video_sounds.py` from recordings kept in `mre_quran_global/sounds`. The rain, water and
  sea recordings are a few seconds long: the loop lays pieces of them over each other, and a gull is taken out of the
  sea.
- **Suggestions** (`docs/AYAH_VIDEO_SUGGESTIONS.md`) are chosen by meaning for the owner to review, not measured.
- **The person's own** pictures and films, up to ten, are shown one after the other and round again until the recitation
  ends; a film can be cut, a picture among others stays 2 to 15 seconds, and one alone stays all along. Their own sound is
  left out.
- **Kept:** each video is kept with its design, to be shared or changed again, and is listed with its size in the
  storage page until the person deletes it. The recitations' limit and clean-up do not touch them.
- **Shape and border:** upright unless chosen, or 4:5, square or wide. What is behind fills it, or is shown whole over
  itself out of focus, or stands in a smaller frame on glass or a colour, with the words always inside. Dart shows it
  (`VideoFramed`) and the phone's code lays it with the same numbers (`VideoFrames`). One press goes back to the look the
  app sets. The preview takes the whole screen without stopping.
- **Watched** in the app (`VideoViewerPage`), swiped between like a gallery, one leading on to the next. A star puts one
  first. The backgrounds are watched the same way; one not on the phone plays from where it is hosted while it downloads,
  then from the phone. That downloads it twice the first time, a few megabytes at most, for no wait.
- **Saved to the phone** when asked, with no storage permission: Android 10 and later into the gallery, older ones where
  the person picks in the system's screen, iOS into Photos with leave to add only.
- **Not a patch:** it needs native code, a plugin (`image_picker`) and assets. An app without them has no «فيديو»
  button (`videoSupportedProvider`), so the pictures have no drawings in Dart: an exception to the rule of `AGENTS.md`,
  since nothing shows them there.
- **Switch:** `ayah_video` in `enabled_features`.

## D-272: Ayahs are chosen from their text (2026-12-28)

- **Reported (the owner):** choosing ayahs in the share sheet was not easy or pleasant. It was two forms, «من» and «إلى»,
  where + at the start took an ayah away, and they pushed the picture off the screen.
- **Now** (`AyahRangeField`, for sharing and for videos): one card with what is chosen. + is an ayah more and − an ayah
  less at both ends. Pressing it opens the surah's text at the ayah (how it is chosen there: D-276).
- The number of pictures shows only when there is more than one ayah. Copy, text and print share one row.
- **Patch:** Dart only, and no icon that 1.2.8+11 does not ship.

## D-273: One dhikr or dua can be starred (2026-12-28)

- **Asked (the owner):** a like or a favourite for the adhkar and the duas. Only a whole list could be starred, and only
  from its card, not from inside it.
- **Now** every dhikr and dua has a star beside «الدليل», and so does the list while it is read. The starred ones are
  together in a page opened from «المفضلة» in the Tools tab, with their counters, under the name of their list.
- They are kept with the starred lists under the key their count has (`list:order`), so nothing moves for who has
  favourites already, and an older version ignores them. An entry must keep its `order` in the data files.
- **Patch:** Dart only.

## D-272: A video is made one's own by hand (2026-12-28)

- **Asked (the owner):** all that helps people make a video look as they like, as photo apps do.
- **Added:** the picture or film behind is moved and enlarged with the fingers (each of the person's clips on its own);
  a border of any colour; filters over the colours; the words moved up or down; and the sound of the person's own film.
- **A film's sound** starts off and is at most a tenth of its own loudness, shared with the sounds of nature. How loud
  a film was taken is not known: a tenth is 20 dB down, so even one mixed near full scale (about −8 LUFS) comes out
  under the quietest reciter of D-271 (−23 LUFS).
- **Filters** are one colour matrix each, worked on the colours as stored, the same in Flutter, the Android shader and
  Core Image. They leave the words and a border's own colour as they are.
- **Store release:** the Kotlin and Swift that draw and mix changed, so this cannot reach phones as a patch.

## D-274: Writing on an ayah video

- The person writes up to five texts anywhere on a video, besides the line under the ayahs: dragged and pinched on the
  preview, each with its font, weight, shadow, colour and size.
- The fonts are the phone's own and Cairo, Amiri, Reem Kufi and Aref Ruqaa (OFL 1.1, `assets/fonts/video/read.me`).
  The ayahs keep the reading's own font.
- A text is painted into the still the preview and both phones' exporters already lay over the video, so no native
  code draws text. It lies under the ayahs, which stay readable where the two meet.
- The fonts are bundled, so this reaches a phone only with a store release.

## D-275: A video plays as it loads

- The preview starts with the first ayah's recitation and takes the others as they arrive; heard to the end of what
  has come, it waits there. Share and save wait for the whole.
- What is waited for is said over the video itself: a shade, a ring and how much has come.
- Play drives the recitation, the sounds, the words and the film behind them. Before the first play the film goes by
  itself, so a background is seen moving as it is chosen. The jumps are by the player's own step.
- The preview's player is listened to for as long as the preview is shown: only read, it was let go at once and the
  play button did nothing.

## D-276: Choosing ayahs one after another

- Each neighbour pressed is added; pressing a chosen one leaves it out, from the middle with all that follows.
- An ayah away from the chosen ones replaces them only after being asked, since it may be pressed by mistake.

## D-277: A frame's corners are the person's

- Inside a frame the corners run from square to very round; they start where they always were. The preview's own
  corners are square, as the made file's are.

## D-278: Videos begun are kept as drafts

- Every change to a video is kept as a draft, with its picture, without making anything; the ten newest are listed
  with the recent videos. Making the video takes its draft away.

## D-279: The winds are made, not recorded

- Three winds (a breeze, a gusting wind, a strong wind) join the sounds of nature. No free recording could be had, so
  `tool/build_ayah_video_sounds.py` makes them from noise: nothing to license, and they loop without a seam.
- They are assets, so they reach a phone only with a store release.

## D-280: A whole surah in one video

- A video takes up to 120 ayahs, so a surah such as Ya-Sin or Al-Kahf is given whole. Their recitations are asked for
  a few at a time.

## D-281: The greatness of creation comes first

- A gallery section «عظمة الخلق», before the others: eight time-lapses of the Grand Canyon (cloud shadows, seas of
  cloud, rain), public domain, from the National Park Service. `cloud_sea` and `canyon_sunrise` ship with the app, and
  `cloud_sea` is what a video starts on.
- The other six are downloaded from `mre_quran_global`. Its branch `claude/backgrounds-majesty` must be on `global`
  before a release that lists them.

## D-282: The video's own corners can be cut

- With no border, the corner slider rounds the video itself (`edge`, square unless chosen). MP4 has no transparency,
  so what is cut off is black, in the preview, the picture and the film. The phone's code draws it as a black frame
  that takes all the room, so nothing native changed.

## D-283: A timeline, and how one clip gives way to the next

- The editor has a timeline tab: the strip is dragged to move in time under a line that stays in the middle; clips are
  held to be moved and taken by their end to be timed; a written text is moved and timed the same way; the last change
  can be undone. A video may have 30 pictures and films, and the pictures can be spread over the whole recitation.
- Each clip says how it is come to: cut, fade, through black or white, slide or zoom. Videos kept before cut.
- A change or a timed text is a picture or a colour laid over the video for a while (`LayerTime`), drawn by the
  preview, Kotlin and Swift by the same numbers. The recitation is the clock: nothing moves an ayah. A change shows the
  outgoing clip's last picture standing still, so only one film is ever decoded.

## D-284: Sharing what is heard: a picture, a video or the sound

- The full player has a share button. It opens the ayah sharing on the ayah heard when it is pressed, in the voice
  reading it when that voice is of the Mushaf's reading; the ayahs can then be changed.
- The sharing offers a picture, a video, or the sound alone: the ayahs' recordings joined into one MP4 sound by the
  phone (`exportAudio`, Media3 and AVFoundation).

## D-285: Seven Hafs voices with one recording for each surah

- **Asked** (2026-12-28): more reciters, the well-known ones, Mansour Al-Salimi among them.
- **Decision:** Al-Salimi, Bandar Baleela, Al-Luhaidan, Wadee
  Al-Yamani, Al-Oosi, Mahmoud Ali Al-Banna and Mustafa Ismail, from mp3quran.net with their ayah times (D-180).
  EveryAyah has no usable files for them, so they have no file for each ayah, and no second address: an exception to
  D-260 until a copy is kept. Mustafa Ismail's id is `mustafa-ismail-surah`; `mustafa-ismail` was removed once and
  phones may still hold its files.
- **Left out:** Khalid Al-Jalil, Idris Abkar and Raad Al-Kurdi, too many ayah starts in doubt (the owner's word); Islam Sobhi (109 surahs) and Hazza Al-Balushi (91) are incomplete; Khalifa At-Tunaiji's files have a
  variable bit rate and Abdullah Al-Juhani's have a Xing header, which put a seek off (`docs/RECITERS.md`).

## D-286: A prayer notice the phone held back is shown, not lost

- **Asked** (2026-12-28): the «اقتربت صلاة» notices and the alarms sometimes do not appear.
- **Found in the code:** a notice whose alarm the phone held back, or that was due while the phone was off, was dropped
  when the app planned again or armed the chain again; of two notices at one moment only one was armed; and without
  exact alarms the one inexact alarm could come after the prayer.
- **Decision:** what is due, unshown and still of use is shown first (`DueNotices`); without exact alarms a second
  alarm with a ten-minute window goes with the inexact one. `USE_EXACT_ALARM` is not asked for.

## D-287: The prayer alarm's sound settings

- **Asked** (2026-12-28): more sounds than the takbir, the phone's own and one's own files, and the settings an alarm
  clock has.
- **Decision** (Android): two plain signals without melody, the phone's alarm and ringtone sounds, and a sound file,
  copied into device-protected storage so it rings before the first unlock; a file that is gone or broken gives way to
  the takbir. For all alarms: volume (default: the phone's left as it is; the person's own is given back afterwards),
  a gradual rise, the ring's length, a trial that sets nothing and never takes a real alarm's place, and a reset.
  An app installed before these asks `hasExtras` and hides them, so a patch changes nothing there. iOS keeps its
  choices. No bell or horn tone is offered.

## D-288: The video: the Mushaf's own page, pictures of one's own, and the background adjusted

- **Asked** (2026-12-29): the video maker among the features; a reciter's video with no background, as if the Mushaf
  were open; the time at both ends of the slider and marks on the timeline; changing a chosen background; pictures
  dragged and resized over the video.
- **Mushaf page:** the first choice along the backgrounds. The page as the reader draws it, in the app's colours when
  chosen (kept with the video, so the same video is made again), the recited ayah washed under the ink, the page
  turning with the recitation. The film is pictures laid over plain paper: one wash for each ayah and one picture for
  each page. Nothing of it is framed, tinted or resized, and the backgrounds' nature sounds give way.
- **Pictures:** held like written text (moved, sized, turned, timed), above the caption so the app's name stays seen.
- **Background:** filter, brightness, contrast, saturation, shade and zoom, under one «تعديل» part.
- **Which page:** the one the ayah's outline is drawn on, not the text's page map: the two differ by one page for 56
  ayahs in Hafs, and a few ayahs of other readings run over two pages (lit on each for its share of the time).
- **Patching:** all of it is Dart and the phone's exporter is the one already released, with one asset in the branch,
  the video maker's tool picture (`assets/tools/video.vec`): the patch needs `allow_asset_diffs` (and, against
  1.4.0+13, `allow_native_diffs`, for native changes already on `main`), and a patched phone draws the same picture in
  Dart until the next store release. Only icons the released app holds are
  used, because a patch ships no font.

## D-289: A reminder of one's own may be heard, and may come every so often

- **Asked** (2026-12-29): a dhikr read out as the notification's sound, or a sound of the person's own; no
  microphone; the words read out written apart from the words shown, so tashkeel can be added.
- **Sounds:** made when the reminder is saved, never when it fires. Words are read by the phone's own speech
  engine (`TextToSpeech`, `AVSpeechSynthesizer`); a file is picked from the phone. Android keeps it among the
  notification sounds (`Notifications/Mushafi` in MediaStore), which the system reads after a restart too and
  which asks no permission from Android 10; older Androids have no sounds of a reminder's own. iOS keeps it in
  `Library/Sounds`, cut at 29.5 seconds.
- **Channels:** an Android channel keeps the sound it was made with, so each sound has its own, removed with
  the sound.
- **Missing:** a sound no longer on the phone leaves the reminder its usual one.
- **Every so often:** a daily one at fixed times may instead come every 30 minutes to 3 hours between two times,
  up to 36 a day. These are repeating notifications, which the phone keeps without the app. An iPhone keeps 64
  waiting notifications: reminders of one's own may come 32 times a day in all there once one of them comes every
  so often, and past half the budget they wait behind the prayers of the days to come.
- **Patching:** native code on both platforms and a `<queries>` entry, so it needs a store release. Brought to an
  older install by a patch, the sound choice hides itself; coming every so often works there.

## D-290: The height above sea level is counted only when the person chooses it

- **Asked** (2026-12-29): the automatic height was thought to make the adhan's times wrong. It is off until
  chosen, stands first on the tuning page as a line saying what is counted, and is changed in a sheet: none, the
  phone's reading, or a typed number.
- **Why off:** the correction holds for height above the horizon the person sees (a peak or a tower over low
  ground), not for a city that stands high above the sea.
  The phone's reading is also rough: Android gives the height above the WGS84 ellipsoid, not the sea, and GPS
  heights wander by tens of metres.
- **Existing phones:** a height the person typed stays. Settings without one now count none, so sunrise comes
  later and Maghrib earlier by the minutes the phone's reading had moved them (about one to two minutes at Cairo's
  usual readings, more the higher the reading). A typed height is dropped to none, not to the phone's reading, when
  the place moves on.
- **The formula** (`0.0347° × √metres`, PrayTimes) agrees with NOAA's solar calculation of the same dip to within
  a few hundredths of a minute, and is kept. With refraction allowed for, the dip would be `0.0293°`, under a
  minute's difference up to 1000 m at Cairo.
- **Fixed:** where Isha is a set time after Maghrib (Umm al-Qura, Qatar), the library counted it from the sunset
  before the height, so the gap shrank. The height now moves Isha with Maghrib.

## D-291: The time left to the iqama may be shown as a count down

- **Asked** (2026-12-29): the same count down as before the adhan, from the adhan to the iqama, with its own
  switch on the iqama page. Off until turned on.
- **How:** Android's own prayer notices, with their countdown: it comes at the adhan, silent (the adhan is
  playing), in a channel of its own, and goes by itself at the iqama. It follows each prayer's iqama switch and
  gap, and there is none for the Friday prayer.
- **Where:** Android only, as the count down before the adhan. An iPhone would need a Live Activity, so the switch
  is not shown there.
- **Patching:** Dart only; the native count down is the one released in 1.4.0+13.

## D-292: Saved recitation is one page per kind, with picking, and every delete asks

- **Asked** (2026-12-29): the videos on a page of their own, what was only listened to on its own, the storage page
  split into sections, several things picked at once to delete or add to a playlist, and every delete confirmed.
- **Pages:** the storage page is an index: the total split into downloaded and listened to, a row for each of the
  downloads, what was listened to and the videos, and «delete all». The keep switch, the limit and the clean-up are
  on the listened page.
- **Listened only** is the player's own store and the saved files no download holds. Deleting it, one surah or
  several, leaves every download as it is. The basmala has no row: it goes with a reciter's last ayahs.
- **Picking** (downloads, listened, videos): «تحديد» or a long press, back ends it first, and the reciter that
  plays now is left out of a bulk delete. In a playlist each picked part keeps its own reciter.
- **Asked first:** every delete from the phone, the adhan sounds included, and a lower limit or a clean-up that
  would delete. What can be taken back on the spot (a bookmark, a playlist entry, the video editor) is not asked.

## D-293: An iPhone counts down as a Live Activity

- **Asked** (2026-12-29): the iPhone part of the count downs too, to the adhan and to the iqama, as a Live Activity.
  Replaces D-291's «Android only».
- **iOS 26 and later only**, the first that can schedule an activity ahead with no server. An older iPhone and a Mac
  have no switch; the reminder notices are as they were either way.
- **One activity per prayer:** the time left to the adhan from the reminder before it, which turns (stale at the
  adhan) into the time left to the iqama. With one switch on, only that half.
- **Only with the app on screen** may iOS be asked: Dart hands the next three days, the app keeps the list and asks
  for the soonest, up to ten and as many as iOS accepts, each time it is opened. The background re-plan only updates
  the list and ends what is over. So a count down comes only if the app was opened lately, and the hint says so.
- **First:** a plan hands the count downs over before it reads or plans anything else, so a short visit is enough;
  their failure never holds back the notices.
- **Not ours to end:** with the app closed, the activity stays at 0:00 (or with «it is time») until iOS or the
  person removes it, or the app is opened.
- **The start's alert is mandatory** on iOS; it is given a moment of silence as its sound, as the adhan's and
  iqama's notices make their own.

## D-294: The alarm sees Xiaomi's own switches, and asks for what is missing one after the other

- **Asked** (2026-12-29): the permissions of Xiaomi and the like are the app's to take into account, not the person's
  to know.
- **What an app cannot do:** turn any of them on. It can read most and open their page.
- **Xiaomi:** «Show on Lock screen» and «Display pop-up windows while running in the background» stop the alarm
  filling the screen though Android allows it. Both are read (`XiaomiPermissions`, MIUI's app ops 10020 and 10021,
  by reflection, as published apps do) and count in `canFillScreen`, so the red card, the dialog and the guide work
  as for Android's permission, and «Allow» opens MIUI's page. Asked of the phone (does the page exist), never of the
  brand (D-113). Only an explicit no counts: what cannot be read is taken as allowed.
- **One after the other:** back from putting one thing right, the page asks for the next one missing, each once, until
  «later». Nothing is asked at launch.
- **Auto start** (Huawei, Xiaomi, OPPO, vivo) cannot be read: its button now stays on the alarms page even with the
  battery free.
- **Release:** the Xiaomi part is native, so it needs a store release. To be checked on a real Xiaomi phone.

## D-295: Passages that do not follow one another are kept apart, and shuffle shuffles (2026-12-29)

- **Asked (the owner):** the shuffle button of a playlist seemed to do nothing; and ayahs of several surahs heard one
  after another could pass for one surah, so something must stand between them, the isti'adha, in the reciter's voice
  where there is one.
- **Shuffle:** the page asked to shuffle *and* to start at the first passage, so that one always led, and two passages
  never changed. Shuffle now names no start, a shuffle that comes out as written is turned by one, and the button is
  not offered for a single passage. The passages are shuffled, never the ayahs inside one.
- **A break** (`isBreak`): what is heard next is not what comes next in the Mushaf. The next ayah, the next surah from
  its first ayah, the other half of an ayah, and the same ayah again are not breaks. A change of reciter alone is not.
  A reading that counts otherwise is compared by the Hafs ayahs its own ayah says (`VoiceUnits`), so Warsh's joined
  ayahs are no break; a test goes through the whole Mushaf for each such voice.
- **What is said:** at each break reached by listening on (playlists, and the heard parts of a surah), the isti'adha,
  then the basmala where the passage opens a surah, then the ayah. Not at the first passage, not when the person
  presses next or picks a passage, not in lessons. A list that starts over says it too, unless it is one unbroken
  passage being repeated.
- **This goes beyond D-163** («once for one recitation»): each unrelated passage is taken as a recitation of its own,
  at the owner's word.
- **It is no part of the ayah:** the bar stands still while it is said, its length is not counted, and the players say
  «الاستعاذة». A seek or «next» passes it.
- **The files:** `docs/RECITERS.md`. They are fetched like the other clips from EveryAyah, not hosted in
  `mre_quran_global`. One that cannot be had when its turn comes (no connection, never fetched) is replaced by a
  second and a half of silence, so two passages are never joined.
- **Patch:** Dart only; no new icon or bundled asset.

## D-296: Shuffle is a switch kept for each playlist (2026-12-29)

- **Asked (the owner):** shuffle should show as selected while it is on, so it is known to work and can be turned off.
- **Was** (D-295 too): a button that started the playlist in a random order and left nothing to show for it.
- **Now:** a switch beside «تشغيل», filled with a check while on. It starts nothing by itself, like the repeat chips.
  It is kept in the playlist's memory with the repeat (D-267), so «تشغيل», a passage's row, «من البداية» and
  «continue» all follow it.
- **While it plays:** the recording being heard goes on. Turned on, its passage comes first and the others after it at
  random; turned off, the list is as written again, from the same place.
- **Patch:** Dart only.


## D-297: auto-save is switched from where one listens (2026-12-30)

- **Asked (the owner):** someone trying reciters to find a voice should not fill the phone with them: a switch in the
  player or at the top of Listen, and turning it off still confirms.
- **Was:** only in the storage page (D-265).
- **Now:** the same setting, also a chip in the full player and a button in the Listen bar, filled and checked while on.
  All three go through `setKeepHeard`, so turning it off asks everywhere. Downloads are not affected.
- **Bar without room** (narrow, large text, or iOS, which centres the page's name): the icon alone.
- **Patch:** Dart only.

## D-298: a video background's id names one film (2026-12-30)

- **Seen (the owner):** selecting one downloaded background selected a second, and both showed one picture.
- **Cause:** the host's catalogue names two films `cloud_sea` and two `cloud_peaks`, one of each in «majesty» and
  «sky». Every lookup took the first, the sky stills and loop overwrote the majesty ones in the build, and selecting
  or deleting went by the shared id.
- **Now:** the majesty two are `majesty_cloud_sea` and `majesty_cloud_peaks`, renamed where the list is read, so the
  list inside an installed app is put right too. The majesty one of `cloud_sea` is downloaded, not carried: the
  carried loop is the sky film. A downloaded file keeps its name (from the host's file name), and one whose size is
  not its film's is thrown away.
- **A draft** saved on `cloud_peaks` now plays the sky film, the one whose picture it has always shown.
- **Patch:** Dart. The two new stills are assets, which arrive with the next store release; until then they are read
  from the media host, and show a plain icon with no network. They are photographs, so there is no drawing of them.
- **Source of the two stills:** the posters beside the films (`backgrounds/majesty/*.jpg` in `mre_quran_global`,
  National Park Service, public domain), written by `tool/build_ayah_video_backgrounds.py`.
