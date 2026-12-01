# MRE Quran UI/UX plan

One reference for shapes, colour, layout, motion, components, and screens. The
rules that enforce it live in `AGENTS.md` and the `mre-quran-design-system` skill.

## 1. Principles

1. **Native per platform.** iOS/macOS use liquid glass chrome and Cupertino
   behaviour. Android uses stock Material 3. Branch with `context.isCupertino`.
2. **Quiet reading surface.** Quran text sits on opaque paper. No glass, blur, or
   decoration over it.
3. **Instant feedback.** Changes apply at once. No spinner replaces visible
   content. First loads use the shared shimmer.
4. **One system.** Colour, radius, spacing, and sizes come from tokens. No
   per-screen styling.
5. **Arabic first.** RTL by default; every layout uses directional APIs.

## 2. Shape language

| Element | Radius token | iOS | Android |
|---|---|---|---|
| Fields, buttons, list rows | `radiusField` 16 | same | same |
| Cards, panels | `radiusCard` 24 | glass superellipse | M3 card |
| Sheets (top corners) | `radiusSheet` 28 | blurred surface | M3 container |
| Tab bar | pill | floating glass pill | M3 navigation bar |

Corners are never mixed on one surface. New shapes add a token first.

## 3. Colour

- Source: hand-authored `ColorScheme`s in `AppPalette` (no seed), one per theme.
  Every role is stated, so nothing is left to a seed's opinion.
- Themes: light (warm paper, gold accent), dark (deep navy, gold accent), sepia
  (reader). All three get every component theme and every extension.
- Roles: page `surface`; filled fields `surfaceContainerHighest`; accent
  `primary`; badges, hero panels and highlighted items `primaryContainer`.
- Raised surfaces (card fill, hairline, soft shadows) come from the
  `AppSurfaceStyle` theme extension, derived from the scheme.
- `test/core/theme/app_palette_test.dart` checks every text pair for 4.5:1.
- Never hard-code a colour. Contrast meets WCAG AA in all three themes.

## 4. Layout and responsiveness

- Size classes: compact `<600`, medium `600–839`, expanded `>=840` (`WindowSize`).
- Compact: single column, bottom tab bar. Medium/expanded: navigation rail and a
  constrained content column (`ContentContainer`, max 960).
- Gutter: 16 compact, 24 wider (`pagePadding`). Content never sits under bars: the
  glass shell publishes bar insets through `MediaQuery.padding`.
- Verify at 320, 390, 600, 840, 1200 wide, portrait and landscape, text scale 1.0
  and 2.0, light/dark/sepia, Arabic RTL and English LTR.

## 5. Motion

- 200–300 ms, standard easing, implicit animations first.
- Respect `MediaQuery.disableAnimations`. Shimmer falls back to a static block.
- Tab switch uses the glass pill's own physics on iOS and the M3 indicator on
  Android. Sheets are draggable and snap.

## 6. Components (all in `lib/core/widgets`)

| Component | Purpose |
|---|---|
| `AppCard` | Grouped content (glass on iOS / `AppSurfaceCard` on Android); `onTap` makes it one target |
| `AppSurfaceCard` | Opaque raised card; the only card for Quran text on every platform |
| `AppHeroCard` | The one prominent gold panel at the top of a screen (next prayer, today's adhkar) |
| `AppIconBadge` | Leading glyph on a tinted rounded square for rows, tiles, empty states |
| `AppActionStrip` | The few actions used most, side by side in one card, each a badge over its label, equally tall; a set toggle has the solid badge (top of the ayah actions sheet) |
| `AppSelectField` | Single choice picker; search above 5 options |
| `AppSheet` | Draggable bottom sheet (glass on iOS); every sheet uses it |
| `AppSwitchTile` | On/off row, platform switch with app colours |
| `EmptyState` | Empty and error blocks with a retry action |
| `AppInert` | A page, or a part of one, drawn before its data: in place, dimmed to `AppTokens.inertOpacity`, deaf to touches and the keyboard, silent to screen readers; it comes alive where it stands |
| `AppShimmer` | The last resort: skeleton loading for only the part of a page whose shape cannot be told before its data (a list of unknown rows), always inside `AppLate` |
| `AppProgressRing` | How much of something is had or done (a reading on the phone), with an icon in its middle |
| `AppLate` | Shows a loading placeholder only after `AppTokens.loaderDelay` |
| `MRETextField` (`mre_fields`) | Every text input |

Before writing a widget, look here. A pattern used twice becomes a component.

## 7. States

Every async screen has four states: loading, data, empty, error with retry.
Loading is the real page drawn first (`docs/UI_RULES.md` §5 rules 4 and 9,
`docs/DECISIONS.md` D-103): what is known (bundled data, the last value kept,
what the previous page passed on, the titles, headings and controls) shows at
once; what needs the data is in place but inert (`AppInert`); the bar says it is
loading (`AppPageScaffold(loading: true)`); empty and error cross-fade in. The
shared shimmer covers only the part whose shape cannot be told before the data
(the bookmarks, the saved pages' juz, a query's results while the search index
is built, a printed page's artwork). Small user actions are optimistic with
rollback. Never flash a loader for work under ~150 ms.

## 8. Screens

| Screen | Content | Status |
|---|---|---|
| Shell | App bar, tab bar / rail | done |
| Settings | Theme, language, launch behaviour (last tab / Mushaf), motion, digits, crash reports, About | done |
| Bookmarks | Empty state; list later | placeholder |
| Tools (أدوات) | Search through every section; the sections as a grid (prayer guide, adhkar, duas); what the adhkar offer now (resume or suggested, quick access, favourites); reminders | done |
| Prayer guide | Search; «ابدأ من هنا» to the prayer step by step; the table of the five prayers; sections as lists of titles; a topic: summary, «ابدأ خطوة بخطوة», text, related adhkar, evidence folded, next topic (§11) | done; awaits a scholar's review (D-095) |
| Adhkar, Duas | Each section its own search and groups (split by the group's `section`), counter per dhikr, evidence sheet, daily reminders, prayer-window lists | done; more duas follow `docs/ADHKAR_SOURCES.md` |
| Reader | Mushaf pages (provisional font and line breaks), index via the menu, search, display options, last position | provisional; exact lines wait for layout data |
| Credits | Attribution and licences | basic |

## 9. Roadmap

1. **Now:** every page drawn first; empty and error states for every screen.
2. **Reader data (needs your approval):** verified Tanzil Uthmani text and the
   KFGQPC fonts plus page map, each with source, licence, SHA-256, and attribution.
   Nothing is downloaded or bundled before you approve the sources.
3. **Reader UI:** surah/juz index, paged Mushaf with last position, search.
4. **Bookmarks, font size, goldens** for pages 1, 2, 42, and 604.
5. Audio, study tools, prayer times, advanced modes follow `IMPLEMENTATION_PLAN.md`.

## 10. Launch and reading position

- Setting "On launch": **last tab** (default) or **Mushaf**. The last tab is stored apart from settings and resolved before the first frame.
- The Mushaf tab reopens at the last page read. That position belongs to the reader feature and arrives with it.

## 11. Calm pages: one thing to do at a time

For someone easily distracted (the prayer guide, D-099, is the model):

- **One primary path per screen.** One `AppHeroCard` says where to start; everything else is quieter.
- **Titles in lists, details on the next level.** A list of topics is titles in an `AppGroupCard`, no summary, no
  icon repeated on every row, no line under a section heading; the summary waits on the topic's page.
- **Long sequences one step at a time.** Four or more numbered steps get a sheet like `AdhkarSteps`: one step, where
  the person is ("Step 3 of 14") with a bar, Previous / Next under the thumb, a swipe too, and the closing notes under
  the last step. The full list stays on the page for reading.
- **Supporting material folded.** Evidence and references are one row that says how much there is and unfolds in
  place (no motion with `MediaQuery.disableAnimations`).
- **A way on.** A page in a sequence ends with the next one, replacing it, so back still returns to the list.

### Explanatory text

Any page or sheet that explains (evidence, tafsir, occasions of revelation, the prayer guide) is set in layers, never
as one grey block, and never changes a word of its source:

- **Prose through the kit.** Every paragraph is `AppReadingText` over `readingRuns`: quoted or spoken words bold, the
  Quran ﴿…﴾ in the accent colour, an opening "term:" bold in the accent, a bare number reference, «(1067)» or «[٢٦]»,
  muted. A source that tags its own Quran (the tafsir) passes its runs with `AppReadingText.runs`.
- **The source's own structure, laid out.** The ayah being explained stands above in its script on an
  `AppSurfaceCard`; a narration is quoted (`AppReadingQuote`); what carries or cites it (a chain of narrators,
  «أخرجه مسلم (591).») is muted and smaller (`AppTokens.readingAsideScale`) next to it; a group or a passage gets an
  accent label, announced as a heading.
- **Calm.** Spacing tokens between layers, no ornament for its own sake, and the text keeps following the size the
  person chose (the adhkar size and two fingers in the sheets).
