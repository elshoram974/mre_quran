# MRE Quran engineering guide

## Toolchain

- Use the latest stable Flutter (3.50.2, Dart 3.14.2, the version CI pins) on the PATH. No FVM or other version manager.
- Run `flutter pub get` after a dependency change.
- Run `dart format --output=none --set-exit-if-changed lib test`.
- Run `flutter analyze` and `python3 tool/affected_tests.py --base HEAD --run` (the tests of what changed, D-160)
  before committing. The whole suite runs only when asked for.
- The prayer and reminder tests expect the machine's clock to be Cairo's, as CI sets it: elsewhere run
  `TZ=Africa/Cairo` in front of the command.
- Measure performance with the commands in `docs/PERFORMANCE.md` after changing start-up, the shell, sheets, or the index.
- Releases are built by CI with Shorebird and go to Google Play's closed testing until the owner says otherwise;
  AppGallery and App Store releases go to production (`docs/RELEASE.md`). Raise the build number in `pubspec.yaml` and rewrite the release notes under
  `android/fastlane/metadata/android/*/changelogs/` for each one.
- Build Android release candidates on this machine with `tool/build_android_release.sh`: it runs
  `flutter build appbundle --release --obfuscate --split-debug-info=build/symbols` and uploads the Dart
  symbols to Crashlytics, without which its crash reports cannot be read.

## Architecture

- Keep `lib/core` for cross-cutting code only.
- Put feature code in `data`, `domain`, `application`, and `presentation` layers.
- Domain code has no Flutter imports.
- State belongs in Riverpod providers. Widgets only render state and send intents.
- Route through typed `go_router` routes. Do not add direct navigation stacks for app flows.
- Keep public APIs documented, types explicit, and files focused.

## Planning

- Opening the app plans nothing that has not changed (D-161). A planner goes through `PlanGate.run` and lists in
  `inputs` everything its alerts are made from; a new setting that changes an alert goes in that list.
- Open problems to solve are in `docs/PLAN.md`; remove one once it is fixed.

## Time

- The person may change the clock, travel, or cross summer time, and Egypt moves its clocks at midnight. Count days
  on the calendar (`DateTime(y, m, d + 1)`, or UTC dates for a difference), never as 24 hours.
- Code comparing two readings of the clock must hold when the second is earlier than the first (D-159).

## Quran content

- Never hand-edit Quran text, page map, glyph sequence, or ayah metadata.
- Only commit checked, immutable source files with a documented provenance and SHA-256.
- Keep derived search keys separate from verbatim Quran text.
- Do not add images, page scans, fonts, audio, tafsir, or translations without recording source, licence, checksum, and attribution.

## Pictures

The owner's rule: a picture reaches a patched phone as well as a new install.

- A patch ships Dart only. So every picture the app adds is an asset (`assets/<feature>/`) **and** a drawing in Dart
  of the same motif in `lib/core/fallback_assets/`, shown where the installed app does not have the asset. Show it
  with `AppArt` (or ask `bundledAssetsProvider`, never assume the file is there).
- Draw both from one source where possible (`tool/build_tool_art.py` writes the compiled picture, the Dart drawing, the colours
  and `docs/ART_SOURCES.md`), so they cannot drift. Never edit the generated files by hand.
- Record source, licence and SHA-256, and test both paths: the asset is there, and it is not.
- After adding or changing a picture, send the owner screenshots of the whole screen with the assets and with the
  drawings, light and dark.
- A patch with a new asset needs `allow_asset_diffs` in `patch.yml`; the asset itself arrives with the next store
  release.

## Platforms and stores

- The app ships to three kinds of phone: Android with Google Mobile Services (GMS), Huawei without it (AppGallery),
  and Apple. Every feature must work on all three.
- A feature that depends on GMS (Google Maps, the Android geocoder, Play services APIs, Play Integrity, anything
  that needs Google Play) needs a working fallback for phones without it, chosen at run time by asking the platform
  whether the service is there, never by device name. Keep the choice inside core code (see `AppPinMap` and
  `googleMapsAvailableProvider`, D-113) so feature screens never know which one they got. If no fallback exists,
  the feature hides or says plainly that it is unavailable; it never fails silently or crashes.
- Prefer open or platform-neutral services (OpenStreetMap, `geo:` links, plain HTTPS) for the fallback, record
  what leaves the phone in `docs/STORE_COMPLIANCE.md` and the privacy policy, and test both paths by overriding
  the availability provider.
- Updates follow the store the app was installed from: `appStoreProvider` reads the installer (AppGallery, Google
  Play, or Apple) and the update rule and store link come from that store's entry in Remote Config. Never send a
  Huawei user to Google Play or the reverse; a build with no known installer is treated as Google Play.
- Any new store-specific behaviour (updates, reviews, sharing links, in-app purchases) is keyed by `AppStore`, not
  by `Platform` checks scattered in features.

## Store listings

- Before writing or changing anything a store shows (texts, release notes, screenshots, graphics, the version),
  read `docs/STORE_METADATA.md` and follow it.
- Run `python3 tool/validate_store_metadata.py` afterwards; the work is not done until it exits 0.

## Media and app facts

- Host every file the app downloads (audio, images, any media) in `mre_quran_global`, the folder beside this
  repository (branch `global`, GitHub Pages `https://elshoram974.github.io/mre_quran_global/`). Record its
  SHA-256 in the app's catalogue; keep the original source only as a fallback.
- Keep the app's names and every outside address (media base, privacy policy, contact) in
  `lib/core/config/app_config.dart`. Never hard-code them elsewhere.
- The version lives only in `version` in `pubspec.yaml`. The app reads it back from the platform through
  `appVersionProvider` (`lib/core/config/app_version.dart`); never write it in code.

## Housekeeping

- Delete any file you create only to extract or inspect something (scripts, dumps,
  screenshots, logs, scratch copies) as soon as you have what you need.
- Never leave unused files, dead code, or unreferenced assets in the repo.
  Remove a file when its last use is removed.
- Put throwaway files in the session scratchpad, never inside the repository.

## Product and privacy

- Arabic is the default locale; every user-facing string belongs in ARB files.
- Support compact, medium, and expanded widths. Branch on constraints, never device names.
- Respect `MediaQuery.disableAnimations`; do not use blur over reader content.
- No analytics. Crash reporting (Firebase Crashlytics) is on by default with an opt-out in the settings
  (`docs/DECISIONS.md` D-005); debug builds never report.
- Do not request permissions at launch.
- Use `AppLogger` for diagnostic output and crash reporting. Do not emit PII,
  do not write errors to Firestore, and do not call `print` directly outside
  the logger or platform bootstrap.

## UI/UX

- Read `docs/UI_RULES.md` before any UI work. It is the single rule file for UI/UX, and `docs/UI_UX_PLAN.md` holds the design plan.
- Use the `mre-quran-design-system` skill for UI work.
- Never hard-code colours, radii, or spacing. Use `ColorScheme` and `AppTokens`.
- Make each platform native: liquid glass on iOS, Material 3 on Android, chosen by `context.isCupertino`.
- Reuse `lib/core/widgets` components; never restyle per screen.

## Localization and bidirectionality

- Use the `mre-quran-localization` skill for localized UI work.
- Keep UI strings in `lib/l10n/app_en.arb` and `lib/l10n/app_ar.arb`.
- Use the generated typed `AppLocalizations` API through `context.l10n`.
- Do not add string-key translation maps or static current-locale state.
- Use only directional layout APIs: `EdgeInsetsDirectional`,
  `BorderRadiusDirectional`, `AlignmentDirectional`, `PositionedDirectional`,
  `TextAlign.start`, and `TextAlign.end`.
- Never use `left`, `right`, `EdgeInsets.fromLTRB`, physical `Alignment`, or
  `Positioned` for locale-relative layout. Exception: verified Mushaf page
  geometry may be physical only inside a dedicated renderer, documented inline
  and covered by an RTL/LTR test; it must never leak into ordinary UI.
- **Direction, `TextAlign` and the box's place are three different things** (owner's rule). The language's
  `Directionality` says which side is the start and decides first. `TextAlign` moves lines only inside the `Text`'s own
  box, so on a box as narrow as its words it does nothing. Where the box stands is set by its parent: `Align`,
  `Row`/`Column` axes, `Expanded` or `Flexible` (a `Flexible` beside an `Expanded` stops in the middle of the row). A
  fact and its value are `AppLabelValueRow`. Test where the words land (`getRect`) in Arabic and English, not which
  `TextAlign` was passed (`docs/UI_RULES.md` §4).

## Tests

- Add unit tests for domain/application logic.
- Add widget tests for Arabic RTL, English, dark mode, large text, compact, medium, and expanded layouts.
- Use integration tests for persisted reading state after the reader data source is approved.
