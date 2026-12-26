# UI rules

The single rule file for UI/UX. `AGENTS.md` points here. The design plan is in
`docs/UI_UX_PLAN.md`. Follow every rule; if one blocks you, say so instead of skipping it.

## 1. Platform-native

1. Decide the platform with `context.isCupertino`, which reads `Theme.of(context).platform`. Never read `defaultTargetPlatform` directly.
2. iOS/macOS use liquid glass (`liquid_glass_widgets`) for chrome: app bar, tab bar, rail, sheets, and cards.
   The iOS top bar is `AppGlassBar`, never a bare `GlassAppBar`: what scrolls under it fades into the page's paper (the scroll edge effect), so the title and buttons stay readable (D-139).
3. Android and other platforms use Material 3: `AppBar`, `NavigationRail`, `Card`, Material sheets. No glass. The compact tab bar is `ExpandingNavBar` on both platforms (liquid glass on iOS): a floating rounded pill above the system navigation bar where the selected destination grows into a chip with its label beside its icon and the others show only their icon (owner's decision, 2026-10-06; redesigned 2026-10-08; on iOS too since 2026-11-25, as the glass tab bar can only put a label under its icon). A wide window gets `ExpandingNavRail`, the same pill stood on end: the chosen destination names itself, under its icon (on iOS the glass segmented control stood upright, with its glass indicator), and the others are icon-only. On a large screen (1200 wide and up) every destination shows its name beside its icon, and the chosen one is a chip (owner's decision, 2026-12-23). It floats; every page keeps clear of it. The Mushaf keeps the rail's room even while the rail is hidden, so no text ever lies under it and none moves (owner's report, 2026-12-10). On a large window as much is kept free at the other side when the pages lose a tenth of their width at most, so they stand in the middle (D-152). Where the system keeps a column of its own down the start edge of a large window (an unfolded iPhone Duo in Arabic), the rail stands inside it, at the far edge, under the status items (D-231). The bar and the rail slide away with the reader's bars instead of popping (2026-11-25).
4. Branch only inside shared widgets (`AppShell`, `AppCard`, `AppSheet`, `AppSelectField`, `AppSwitchTile`). Feature screens never check the platform.
5. Glass never goes over Quran text. The reading surface is opaque paper. The rail stands beside it; the phone's tab bar, which does float over the Mushaf while the bars show, takes a tint that is all but opaque there. The navigation's glass is frosted and tinted (`navigationGlass`) on every page, and a solid surface with high contrast. A bottom sheet lies over whatever was on screen and holds reading of its own, so its glass takes the same all but opaque tint as over the text (`sheetGlass`).
6. Judge glass on a real iOS simulator or device, not only in a scaled preview, which can distort glass sampling.
7. The Mushaf reader is labelled like a printed Mushaf, on the page itself, typeset or printed: a header with the surah at the reading start and the juz at the end, with the hizb in the middle only on a page where a quarter of it begins (with ۞), and a footer with the page number at its centre and a step to the pages either side (`MushafPageHeader`, `MushafPageFooter`). They are set apart from the text by the room around them and by their type alone: the app's own font, never the Quran's, and no rule, frame, plaque, pill or glass (owner's request, 2026-12-01). The surah's name and the page number lead, a size larger (`AppTokens.readerTitleSize`, `mushafTitleStyle`) in the accent of the ayah numbers; the hizb, the juz and the arrows are a softer ink (`AppTokens.readerSecondaryOpacity`, `mushafLabelStyle`). They sit in fixed rows of 24 dp, 4 dp from the page (`AppTokens.readerLabelBand`, `readerLabelGap`; their words follow the text size up to `readerLabelMaxScale`, and their touch targets stay 48 dp, reaching into the page's margin), that never cover the text, turn with the page, and stay while the page is read; they step aside only while the floating bars lie over them. The header writes the longest wording its row has room for: the hizb shorter first («¾ الحزب ٥٨»), then the surah without «سورة», then without the hizb, so the surah's name is never cut (`docs/DECISIONS.md` D-077). Where a printed page has a margin beside it (facing pages), a quarter's start is marked there beside its line. A tap on the page or an ayah shows a floating toolbar and floating controls, opaque on every platform since they lie over the text; turning a page hides them.
8. The Mushaf closes on its cover (`ClosingBook`, D-203): a pull past the first or the last page folds the book shut, smaller, in the leather and ornament of its reading (`MushafCover`, `AppPalette.mushafBindings`); a tap or a swipe opens it where it was.

## 2. Components

1. Reusable widgets live in `lib/core/widgets`. Look there before writing one. Extend instead of copying. A pattern used twice becomes a shared widget.
2. Single choice: `AppSelectField` (search field above 5 options). Never `DropdownButton`, `DropdownButtonFormField`, or `DropdownMenu`.
   Choosing among a few places or modes (the index's lists, the reader mode): `AppSegmentedControl`. The chosen one sits
   on a filled accent pill with a bold label; the segments share the width when every label fits and scroll sideways
   otherwise; on iOS it is the glass segmented control, its order kept right to left. Chips (`ChoiceChip`,
   `FilterChip`) take the theme: a chosen chip is filled with the accent and ticked. What is chosen is never told by a
   pale tint alone (owner's request, 2026-11-25).
3. Bottom sheets: `AppSheet` only. A tall one is draggable and rests wherever it is let go, from a third of the screen to the full height under the status bar (no snapping; a flick up takes it to the top, a pull below a third or a quick flick down closes it), and it always sits above the keyboard and clear of the system navigation bar. Never `showModalBottomSheet`, `GlassModalSheet`, or a hand-built sheet in a screen. Every sheet heads itself with `AppSheetTitle` (the glyph on the app's star, the title, a line under it, its buttons at the end); a sheet that asks, warns or explains is an `AppPrompt`. Yes/no questions use `AppConfirmSheet` (`destructive` when something is lost); times use `AppTimePicker`.
4. Switches: `AppSwitchTile`. Cards: `AppCard` (pass `onTap`, never wrap it in your own `InkWell`); a card holding Quran text: `AppSurfaceCard`; the top highlight of a screen: `AppHeroCard`; a leading icon: `AppIconBadge`; a card that is one row: `AppTileCard`; a card of rows: `AppGroupCard`; the few actions used most at the top of an actions sheet, side by side: `AppActionStrip` (the rest under it in an `AppGroupCard`, an arrow on a row that opens another sheet); headings between groups: `AppSectionHeader`; small labels: `AppTag`; a hint or error line: `AppNotice`; how much of something is had or done: `AppProgressRing` (painted once, filled the way the text runs); a loading placeholder: inside `AppLate`, so a wait under `AppTokens.loaderDelay` shows none. Text inputs: `MRETextField` / `MRETextFormField` from `mre_fields`.
5. An icon says what the thing is. A GPS target or a location pin is only for a place on the earth, never for a place in the Mushaf (D-155).
6. A tile in a grid the person browses (Tools, adhkar and duas sections, the Listen tab's modes and quick starts) is an `AppArtTile`: a picture on its disc (`ArtDisc`), the label under it. A row, a setting, an action and a sheet keep a line icon (`AppIconBadge`). One grid or list never mixes the two.
7. A picture of any kind from anywhere (asset, web address, file; `.vec`, SVG or raster) is `AppImage`, with a `fallback`. The picture of a tile is changed by hand by putting a file of the same name beside the built one (`assets/tools/qibla.png` replaces `qibla.vec`); it reaches phones with the next store release, and its source, licence and SHA-256 are recorded as `AGENTS.md` asks (not in `docs/ART_SOURCES.md`, which is generated).
8. Do not restyle a field, button, or card per screen. Change the theme or the shared widget.

## 2b. Explanatory text

A page that explains (evidence, the prayer guide, a tafsir) reads in layers, so the eye finds what matters without reading every word (owner's request, 2026-12-01).

1. Every piece of prose is `AppReadingText` over `readingRuns`: quoted words bold, ﴿ayah﴾ in the accent, an opening "term:" bold in the accent, a bare number reference muted. A new mark goes into those two files with a test, never into a screen.
2. The layers come from `lib/core/widgets/app_reading_blocks.dart`: `AppReadingHeading` (accent bar, title style, more room above than below), `AppReadingBullet` (accent dot level with the first line), `AppReadingCallout` (an aside such as where the schools differ: tinted, accent icon), `AppReadingQuote` (quoted words on a tint with an accent edge at the start, the source muted under them; ayahs whole in the Quran font). A summary that opens a page is the lead, `AppTokens.readingLeadScale` above the body; a numbered list keeps its numbers in accent badges.
3. A column of prose is at most `AppTokens.readingMaxWidth` wide. Calm still rules (`docs/UI_UX_PLAN.md` §11): no ornament beyond these, and supporting material stays folded.

## 3. Colour, shape, spacing

1. Colours come only from `Theme.of(context).colorScheme` and `AppSurfaceStyle.of(context)`. Raw colour literals live only in `lib/core/theme/app_palette.dart`.
2. Radius, spacing, and sizes come from `AppTokens`. Add a token instead of repeating a number.
3. Filled Material 3 field style is set once in `AppTheme`. All three themes (light, dark, sepia) get every component theme.
4. Contrast meets WCAG AA in all themes. Touch targets are at least 48dp, with visible pressed and focus states.
5. Pad scrolling content with `pagePadding(context)`. The glass shell publishes bar insets through `MediaQuery.padding`.

## 4. Layout

1. Use window size classes: compact `<600`, medium `600–839`, expanded `>=840`. Branch on constraints, never device names.
2. Compact and medium use the bottom tab bar; expanded uses the floating rail (`ExpandingNavRail`) and a constrained content column. A short window (under 480 high, a phone on its side) uses the rail at any width: a bar at its foot, under the reader's controls, would cover half the page (`ShellNavigation.bottomBarIn`, owner's report, 2026-12-01). Chrome that comes and goes over the Mushaf floats over it and never resizes the page; the pages and the reader's own floating bars start past the rail's room (`ChromeSideRoom`). In a reader row wide enough for it beside the page pills (about 920) the recitation player is docked in the bottom row beside the page pills, so it covers no more of the page than they do. A reciter's name is one line with an ellipsis, never broken.
3. Use directional APIs only (`EdgeInsetsDirectional`, `AlignmentDirectional`, `TextAlign.start`/`end`).
4. **Three things place words; set each one on purpose** (owner's rule, 2026-12-25).
   - The direction (`Directionality`, from the language) says which side is the start. It decides first.
   - `TextAlign` moves the lines only inside the `Text`'s own box. A box only as wide as its words shows no change,
     so `TextAlign.end` alone never takes a short value to the end of a row.
   - Where that box stands is its parent's business: `Align`, the cross axis of a `Column`, the main axis of a `Row`,
     and `Expanded` or `Flexible`. A `Flexible` beside an `Expanded` is as narrow as its words and stops in the middle.
   - A fact and its value are `AppLabelValueRow`. Test where the words land (`getRect` against the row's edge), in
     Arabic and English, not which `TextAlign` was passed.

## 5. Loading and state

1. Never rebuild a whole page for a small change. Use `ref.watch(provider.select(...))`, small widgets, `const`, stable keys, and `RepaintBoundary` for heavy parts.
2. Keep scroll position, selection, and focus across state, theme, and locale changes.
3. Never show a full-screen spinner over existing content. On refresh keep data visible (`skipLoadingOnRefresh`).
4. Every page is drawn first (rule 9). The shared shimmer in `lib/core/widgets` is the last resort: only for the part of a page whose shape is truly unknown until its data comes (a list whose rows and their number cannot be told in advance), with no bundled, cached or last-known value to show instead, and only that part: the page's title, headings, controls and every row whose shape is known are drawn real at once. It matches the final layout, respects `MediaQuery.disableAnimations`, works in light, dark, and RTL, and never hides errors or empty states (owner's rule, 2026-12-01).
5. Every async screen has four states: loading, data, empty, error with retry. Strings come from ARB files.
6. Small user actions are optimistic: update state first, persist after, roll back on failure. A settings screen never enters a loading state on save.
7. Show no loader for work under about 150 ms.
8. Heavy parsing or search runs off the main isolate.
9. **Drawn first, live when loaded, on every page.** A page never waits blank or grey for its data. Where its layout does not wait on the data (the Qibla page: its dial, lines and hints are the same wherever the person is; a settings page; a list whose rows are known, such as the five prayers or the adhkar of a session), do not shimmer. Show what is already known at once (bundled data, the last value kept, what the previous page passed on), and draw the rest of the real page at once, every element in its place but inert: dimmed with `AppTokens.inertOpacity`, deaf to touches, and saying nothing that is not yet known, to the eye or to a screen reader. The bar says the page is loading through `AppPageScaffold(loading: true)`: a thin line on the bar's bottom edge on Android, a spinner at the bar's end on iOS, announced, moving nothing, and not shown for a wait under `AppTokens.loaderDelay` (rule 7). Nothing is ever inert without saying it is loading: a tab says it through the shell's bar (`AppShell`, `MaterialShell`/`GlassShell` `loading`, the same `AppBarLoading`), and a sheet with no bar shows a spinner, after the same delay, in the place of what it waits for. The page's centrepiece may arrive once with a soft bounce (`AppTokens.motionEntrance` from `AppTokens.entranceScale`, the one motion longer than section 6 allows), never again on a rebuild and not at all with `MediaQuery.disableAnimations`. When the data arrives the page comes alive where it stands, with no jump; empty and error states cross-fade in. Never tie the loader to something that may never come, such as a sensor's first reading.
10. **What goes, goes whole.** A widget that hides itself takes with it everything that only stood for it: its icon,
    title, gap, rule and card. Where siblings cannot tell that it hid, decide in their parent.
11. **Anything tied to a time has three states: coming, on now, over.** Each says something, or removes the whole line.
    "It has started" is not "it is over".
12. **Test timed screens round the clock:** after midnight, before Fajr, a second either side of each moment, between
    two refreshes of what the screen reads, and with the clock set back.

## 6. Motion and feedback

1. Short, purposeful animations (200–300 ms). Implicit first. Respect `MediaQuery.disableAnimations`.
2. Use the platform's own sheet motion (glass on iOS, Material on Android). Do not fake it. The phone's tab bar is the exception the owner chose: the same expanding pill on both platforms, glass on iOS.
   **A press effect takes the shape of what is pressed** (owner's rule, 2026-12-25): every `InkWell` has a `Material` A tile that opens something takes the press on all of it: one `InkWell` around the whole surface, the buttons on it keeping their own, never an `InkWell` around the words alone (owner's report: the mini player).
   above it with the same corners and `clipBehavior`, or the same `borderRadius`/`customBorder` itself; rows of one
   card ripple edge to edge, with no padding of the card above the first or below the last, and the card rounds them; nothing that is part of a joined surface shrinks on press. Words
   in the Quran font get room for their tails (`AppTokens.quranNameRoom`).
   A tappable card (`AppCard`, `AppSurfaceCard`, `AppTileCard`, an index row standing alone) gives a little under the finger and springs back (`PressScale`, `AppTokens.pressScale`, 120 ms): it only listens, so the tap, ripple and scrolling are unchanged, and it stays still when animations are off. New tappable cards get it by being built from those widgets.
3. Vibration goes through the static functions of `Haptics` (`select`, `tick`, `step`, `celebrate`) in `lib/core/haptics`; never `HapticFeedback` or a plugin directly. The Settings switch turns it off for every call.

## 7. Navigation

4. Back never closes the app by accident: sheets and pushed routes pop first; at the shell, another tab returns to the Mushaf, and back on the Mushaf asks before closing.

1. Routes are typed `go_router` routes. Tabs are listed once in `AppRoute.tabs`, in the same order as the shell branches.
2. The app opens on the Mushaf unless the person chose the last used tab in the settings. The Mushaf tab reopens at the last page read.
3. Adding a tab means: route, branch, `AppRoute.tabs`, destination, ARB strings, and a test.

## 7b. The app's identity

1. Whatever the app says in passing or asks is the app's: a snack bar is `AppSnackBar` (never `SnackBar`), a question is `AppConfirmSheet` and a hint is `showAppHint`, both signed with `AppBrand` (the app's icon and name). A warning of what will be lost by walking away is `AppWarningDialog`, signed too (D-172).
   One shape for every dialog and sheet (D-185), from `lib/core/widgets`, and no screen builds its own: `AppPrompt` (signature, star medallion, title, reason, points, bold line, extra, then a filled, an outlined and a plain button), shown by `AppConfirmSheet`, `showAppHint`, `AppWarningDialog` or `AppDialog` (a glass panel on iOS, a Material dialog elsewhere); `AppSheetTitle` heads every other sheet; `AppCrowned` gives the top of both the accent wash and the faint star. Never `showDialog`, `AlertDialog`, `CupertinoAlertDialog` or a hand-built title in a feature.
   Wherever the app stands for itself it shows its icon, `AppIcon` (the launcher's picture), never a drawn mark or a generic glyph, and its name comes from the ARB (`l10n.appTitle`); what the system shows follows the phone's language (`systemAppTitle`, `values-ar`, `InfoPlist.strings`). A snack bar shows above an open sheet or dialog (`SnackBarsOverModals`, D-174), so no screen places its own to get round one. Dialogs, pickers and menus take the theme's paper, edge and corners (`AppTheme`), never a screen's own.
2. A notice the person must not miss is `AppNotice(important: true)`: red, boxed, with its action inside.
3. Anything shared ends with the app's name and its store links (`appShareFooter`), each from `AppConfig.stores`; a store with no address is left out, and with none there is no footer.
4. Text size is changed only where there is text to read (the typeset Mushaf; the adhkar and the pages that explain something, such as the evidence, a tafsir, the occasions of revelation and the prayer guide, which share one size), by a slider in the view settings or two fingers on the text, never by scaling the app.

## 8. Before finishing UI work

1. Check compact, medium, expanded; dark and sepia; text scale 2.0; Arabic RTL and English LTR.
2. Check one iOS simulator or device and one Android emulator or device.
3. Add or update widget tests for the touched widgets.
4. Delete screenshots and any throwaway file you made.
