# Performance

How the app is measured, what was found, and what changed. Numbers come from a Pixel 3 emulator
(API 28, host GPU). Treat them as relative: compare before and after on the same device, and re-check on
a real phone before release.

## How to measure

Startup, in profile mode (three runs, take the spread):

```
flutter run --profile --trace-startup -d DEVICE_ID
cat build/start_up_info.json
```

Frame timing for tabs, sheets, and the index, one report per phase (the first pass only warms up):

```
flutter drive --no-dds --profile \
  --driver=test_driver/perf_driver.dart \
  --target=integration_test/perf_test.dart -d DEVICE_ID
```

Reports land in `build/*.timeline_summary.json`. Debug builds and Device Preview are always slower than
the app a reader gets, so never judge speed from them.

## Findings

- **Start-up was serial.** `main` awaited Firebase, then Crashlytics, then six settings reads one after
  another, then the last tab, before the first frame. The first frame also used default settings and
  switched to the saved theme later.
- **Theme changes waited for storage.** `save()` put settings into a loading state and applied the new
  value only after the write finished.
- **Glass shaders were never pre-warmed.** `LiquidGlassWidgets.initialize()` was not called.
- **Scrolling and tabs are cheap.** In the traced scroll phase, `BUILD` was about 42 ms in total over
  141 builds; most of each frame was the emulator's buffer swap. Tab switches built in about 2 ms.
- **Search typing churned memory.** Every keystroke re-folded all names. Garbage collection showed in the
  search phase.

## Changes

- Firebase, settings, last tab, and glass pre-warm now run in parallel (`lib/main.dart`). Settings reads
  inside the repository are parallel too.
- The saved settings are passed to the app before the first frame (`initialSettingsProvider`), so there is
  no default-theme flash.
- Settings apply at once and persist in the background, with rollback on failure.
- All 15 independent settings reads now start together, including the six
  display and haptic settings that were still read one after another. A unit
  test holds storage reads open and checks that all have started.
- Index search keys are computed once (`IndexSearcher`), not per keystroke.
- **Prayer notices on Android (D-065).** The plan of the month's notices was handed to the notifications plugin one
  notice at a time, up to 300, at every start and after every change on the Adhan page. The plugin rewrites its whole
  saved list for each notice on the main thread, which also runs the UI, so the start and the page stalled for
  seconds. Android now takes the whole plan in one call to the app's own scheduler, and both native schedulers cancel
  only the alarm they armed instead of one system call per stored alarm.
- **The Adhan page.** A download's progress, or the voice being heard, rebuilt the whole page; each card now watches
  only its own state. The checks behind its first section (exact alarms, battery saving) were dropped when the
  section scrolled out of view and asked of the system again when it came back, so their notices popped in under
  the finger; they now live as long as the page.
- **Mushaf pages that are downloaded.** One HTTP client keeps its connections (a new one per file paid a new TLS
  handshake), the page's two files come down together, and a real page (from 64 KB) is checked and compressed in an
  isolate of its own instead of on the main one.
- **The Qibla page** rebuilt its whole list at each compass reading, many times a second; now only the dial does,
  and the line under it when its whole degree changes.
- **The Tools tab's search** searched every section and laid out its new results at every letter typed, and the
  page rebuilt around the field each time. It now searches once typing pauses for 200 ms (`SearchQuery` in
  `lib/core/search`, shared with the Quran search; a cleared field shows the prompt at once), and its results are a
  `ListView.builder`, so a search of a single letter (about 220 results) no longer makes a widget for each. The
  indexes stay on the main isolate: with the real data, building the adhkar index takes about 3 ms and the guide's
  under 1 ms, and a search of every section under 1 ms (debug, on a Mac), so an isolate would cost more than it
  saves. The Quran text it reads is loaded at start-up, off the main isolate.
- **Opening the Quran search** over the Mushaf raised the keyboard during the route's transition. While the keyboard
  rises the window shrinks at every frame, and the Mushaf underneath, still drawn while the search comes in, was laid
  out again each time. The field now takes the focus once the route has come in (`FocusWhenShown` in
  `lib/core/search`), when the page underneath is no longer drawn. The page also showed the loading skeleton until the
  search index was built, even with nothing typed; the prompt now shows at once, and the skeleton only under a query
  typed before the index is ready. Two perf phases, `quran_search_first` (the index dropped first, as at a session's
  first opening) and `quran_search_open`, open it with live frames and the keyboard. Not yet measured on a phone.
- The Duas page rebuilds when the suggested collection changes, not at each 30-second tick of the clock. The Adhan
  page asks the platform for the voices' folder once, not once per file.

## Results

First frame rasterized after engine start, profile build, three runs each:

| Version | Runs (ms) | Average |
|---|---|---|
| Serial start-up | 829, 834, 725 | about 796 ms |
| Parallel start-up | 442, 703, 649 | about 598 ms |

Time after framework init: about 361 ms before, about 234 ms after. Three runs per version is a small
sample, so read it as "clearly not slower and probably 150 to 250 ms faster".

Frame timing after warm-up, per phase (build / raster, milliseconds):

| Phase | Frames | Build avg / worst | Raster avg / worst |
|---|---|---|---|
| Tabs | 28 | 2.3 / 11.6 | 6.7 / 17.4 |
| Open sheet | 23 | 14.4 / 161.9 | 28.6 / 117.3 |
| Open index | 2 | 45.4 / 87.1 | 14.0 / 14.0 |
| Scroll index | 64 | 25.0 / 121.7 | 39.9 / 157.0 |
| Search index | 9 | 74.5 / 280.2 | 108.4 / 275.2 |
| Close index | 2 | 16.1 / 29.8 | 15.9 / 15.9 |

These were taken before the search-key change and include emulator buffer-swap cost, so the raster
columns overstate what a phone will show. Re-run on a real device before trusting any single number.

In a later profile run on the API 28 emulator with software rendering, the first
frame rasterized in 612, 978 and 989 ms after the settings-read change. The
earlier three runs on the same emulator were 751, 946 and 1,043 ms, but the
reader's saved page and settings changed between the runs. They do not prove a
speedup; the concurrency test proves only that the six extra serial waits were
removed. Repeat with the same saved state and on a physical phone to compare.
The warm profile scenario after that change completed on the same emulator:
tabs averaged 2.2 ms build / 13.4 ms raster, the sheet 1.5 / 12.6 ms, and
index scrolling 0.9 / 15.1 ms. Index close had a worst raster frame of 72.8 ms;
these software-rendered emulator figures do not establish physical-device
performance or a regression against the earlier host-GPU measurements.
The same run measured six verified page turns per phase after warm-up: sliding
forward/back averaged 1.2 ms build and 15.3 ms raster; realistic forward
averaged 1.2 / 22.8 ms and realistic back 1.5 / 29.3 ms. Worst raster frames
were 35.8, 29.1, 63.8 and 110.4 ms respectively. This uses the emulator's
software renderer; check realistic turning on a real device before attributing
the cost to a specific effect or changing its appearance.

The draggable index was profiled on the API 28 emulator with software rendering
after its sheet change. The warm index-open, scroll, search, and close phases
averaged 10.0, 5.7, 9.6, and 29.6 ms build time and 29.9, 39.2, 47.6, and
34.2 ms raster time respectively. The close phase had only four frames and a
108 ms worst build. Tests were running on the host during this run, so these
figures expose a possible slow path but are not a controlled comparison with
the earlier results. Repeat on an idle host and a physical device before
concluding whether the sheet regressed.

The profile scenario was run again on a separate API 28 software-rendered
emulator after the adhan suggestion and widget changes. Average build / raster
times were 4.8 / 30.9 ms for tabs, 6.4 / 25.7 ms for the settings sheet,
6.2 / 34.3 ms opening the index, 7.7 / 58.3 ms scrolling it, 3.3 / 31.0 ms
searching, and 3.2 / 22.1 ms closing it. Only 4–28 frames were sampled per
phase, and other builds and emulators were active on the host. These numbers
are not a controlled before-and-after comparison and do not establish device
performance; repeat on an idle host and a physical device.
Three subsequent profile startup traces on that emulator reached the first
rasterized frame in 1,179, 1,066 and 973 ms after engine start. The host was
still shared with other processes, so this spread is a measurement of this
run, not proof of a change in startup speed.

After changing tab transitions and reduced-motion handling, three profile-mode
cold starts on a separate API 28 software-rendered emulator reached the first
rasterized frame in 3,806, 1,735 and 1,553 ms after engine start. Time after
framework initialization was 550, 635 and 640 ms. Builds and tests were running
on the host, especially during the first run, so these measurements describe the
observed range and are not a controlled comparison with the previous run.
In the accompanying warm profile scenario, mean build / raster times were
4.6 / 50.0 ms for tabs, 5.6 / 64.0 ms for the sheet, 5.0 / 48.1 ms to open
the index, 7.1 / 71.0 ms to scroll it, 9.2 / 92.0 ms to search, and
17.2 / 57.0 ms to close it. Each phase sampled 4–28 frames on the emulator's
software renderer, with concurrent work on the host.

After adding the app-wide pinch gesture, the profile scenario completed on an
Android 16 emulator with Flutter 3.47.5. Average build / raster times were
2.0 / 4.9 ms for tabs, 1.6 / 3.5 ms for the sheet, 1.9 / 2.5 ms opening the
index, 2.2 / 2.5 ms scrolling it, and 5.1 / 7.4 ms searching it. This is a
single emulator run, not a controlled before-and-after comparison or a
substitute for measurements on a physical device.

The Adhan, Tuning and Reminders pages were measured on a Pixel 3 XL emulator (API 29) after the changes above,
flung down and back (`--dart-define=PHASES=adhan_page,tuning_page,reminders_page`). Build time stayed small
(average 6.0, 1.8 and 4.3 ms; worst 27.7, 14.7 and 28.5 ms). Raster time was 110, 33 and 110 ms on average, almost
all inside the emulator's translated OpenGL (`RenderPassGLES::EncodeCommandsInReactor`), whose log was full of GL
errors: it does not stand for a phone. Measure scrolling on a physical device.

The Tools tab's search was measured typing «سبحان الله» a letter every 120 ms (`--dart-define=PHASES=tools_search`,
before and after its change). In a debug widget test with the real adhkar and the Quran font, each letter cost 27 to 76 ms
(475 ms for the phrase) before, and 2 to 7 ms after, with one 22 ms frame when the results come. In profile mode on
an API 29 arm64 emulator, the UI thread spent under 1 ms a letter both before and after, and raster time (about 17
and 23 ms a frame, mostly the emulator's GL) did not change with the search; the emulator does not show the jank
reported on a phone. Measure this phase on a physical phone before and after any further change to the search.

- **Privacy consent and features (D-132, D-133), not measured yet:** before the first frame the start-up now reads
  the consent record and, until the policy has been agreed to, asks the platform for the installer and for Play
  services (once agreed it is the record alone); where nothing was agreed and none is required, this repeats each
  start. The kept feature list is read in parallel with the settings. Measure `release` marks again.

Before and after the sounds, permissions and dialog work of 2026-12-22 (`0a7742b9` against `123be619`), on an
Android 17 arm64 emulator in profile mode. Start-up, three runs each: first frame drawn 0.90 to 1.10 s before and
1.03 to 1.21 s after, the spreads overlapping. Frames, two runs each: the sheet did not change (build 3.6 to 3.5 ms,
raster 4.3 to 4.3 ms on average); switching tabs went from 2.7 to 3.1 ms build and 6.0 to 7.0 ms raster on average,
the worst frame from 28 to 34 ms. Too few frames on an emulator to call that a change; look at it on a phone. The
scenario's `sheet` phase now opens the language chooser of the display settings, and puts off the offer to download
the printed Mushaf, which covered the tab bar on a fresh install.

## Rules

- Do not await independent work one after another before `runApp`. Run it in parallel.
- Never block the first frame on something the first frame does not need.
- Apply user changes first, persist after.
- Keep shimmer and glass off hot lists; use the minimal glass quality on repeated cards.
- Re-run the perf scenario after changing the shell, the index, sheets, or start-up.
- Never hand the notifications plugin many notices in a loop on Android; it is quadratic on the main thread.
- A page watches a provider that changes often only through `select`, or in the widget that shows the change.
- A search field searches once typing pauses (`SearchQuery`), never at every letter.
- A search page over another page takes the focus once its route has come in (`FocusWhenShown`), never with
  `autofocus`.
