# Audio sources: the adhan, the notices and the app's own sounds

What plays at prayer time, in order (Android, `AdhanAudio.steps`):

1. **The announcement** of the prayer: "حان الآن موعد أذان الظهر" (`res/raw/announce_<prayer>.m4a`,
   `announce_jumuah` on Fridays). **No recording yet** (see the licence list below). The Adhan page offers the
   choice only once all six are in the app; until then the step is skipped.
2. **The adhan**: the chosen voice, and at Fajr the chosen *Fajr* voice, which says "الصلاة خير من النوم".
3. **The dua after the adhan**, "اللهم رب هذه الدعوة التامة…" (Bukhari 614), in Sheikh Muhammad Metwalli
   Al-Shaarawy's voice (`res/raw/dua_after_adhan_shaarawy.m4a`, bundled, the default) or Sheikh Mishary Alafasy's
   (`dua_after_adhan_mishary`, downloaded from the media repository when it is chosen). Until D-182 the two were
   the other way round (`docs/DECISIONS.md` D-064). Each can be heard on the Adhan page, the second from the
   network before it is downloaded. If the chosen one's file is gone or not downloaded yet, the bundled one plays.

Each part can be turned off on the Adhan page. iOS cannot play an adhan by itself, and a notification plays 30
seconds of sound at most: there the alert at prayer time rings with the first 29.5 seconds of the bundled adhan
(`assets/adhan/ios/adhan_regular.caf`), or of the Fajr adhan at Fajr (`adhan_fajr.caf`), cut by the same build
tool and bundled for iOS only (`docs/DECISIONS.md` D-039). Tapping the notification, or the notification
arriving with the app open, plays the whole of the same recording and then the bundled dua in the app
(D-182): the iOS bundle lists `res/raw/adhan_default.m4a`, `adhan_fajr.m4a` and
`dua_after_adhan_shaarawy.m4a` as its own assets (`pubspec.yaml`, `platforms: [ios]`), so each file has one
copy in the repository.

## How the files are made

`tool/audio/adhan_sources.json` lists every recording: where it is downloaded from, its SHA-256, and
which part of it is used. `tool/audio/build_adhan_audio.py` downloads each once, refuses one whose SHA-256
differs, and then cuts and cleans every one the same way: rumble below 80 Hz removed, silence at both ends
removed (the adhan starts at once), loudness set to -16 LUFS with a true peak of -1.5 dBTP (measured, then
applied linearly; a recording whose peaks would clip at that loudness gives a `limit` instead, and is gained and
peak limited), a short fade at each end, mono AAC without the source's tags. It writes the bundled
files to `android/app/src/main/res/raw` and the others to the media repository (`--media`), then
`assets/adhan/voices.json` with each file's size and SHA-256. Never edit those outputs by hand.

**Checked by listening by machine.** Each recording was transcribed with Whisper (`ggml-small`, Arabic) to
confirm what it says: every Fajr recording says "الصلاة خير من النوم" and no other one does, and the dua
clip is the dua. (This caught one: Mansoor Az-Zahrani's file is named as a plain adhan but is a Fajr adhan.)
**Listen to each once before a release.**

## The iqama phrase, and the voices of the reminders before a prayer

Short sounds, bundled (not downloaded), for the notice of the iqama and for the reminder before each prayer
(`docs/DECISIONS.md` D-063). They are made by the same tool and list (`tool/audio/adhan_sources.json`, kinds
`iqama` and `nearPrayer`), kept light (a few seconds each, 40 to 48 kb/s mono AAC; iOS 16 kHz), and are not in the voices
catalogue. They are real recordings of people, chosen because people already use them for this; none is synthesised.

| id | Bundled as | Source | Licence | Source SHA-256 | Used |
|---|---|---|---|---|---|
| `iqama_phrase` | `res/raw/iqama_phrase.m4a` (49,153 B, 9.1 s, SHA-256 `9bd53d3f…1e4de`); iOS `assets/adhan/ios/iqama_phrase.caf` (77,308 B) | Sheikh Majed Abbas, the iqama of Isha at the Grand Mosque in Makkah, 3 Dhu al-Qi'dah 1434 AH, [archive.org](https://archive.org/details/IqamaMakkahIsha3111434SheikhMajedAbbas) (uploaded by "the way of happiness") | **Permission pending** (the page shows none) | `f520980c…caf46b4` (746,496 B) | «قد قامت الصلاة» twice, 24.92 to 34.0 s of the source |

- **Checked by machine.** Whisper `ggml-small` with word times placed «قد قامت الصلاة» twice between «حي على الفلاح»
  and «الله أكبر»; on the cut itself it hears «قد قامة الصلاة» twice and nothing else. **Listen once before a
  release.** The permission to ask for is W1 in `docs/AUDIO_PENDING_LICENCES.md`.

### «اقتربت صلاة …»: one clip for each prayer

What the owner asked for: a real voice saying «اقتربت صلاة الفجر / الظهر / الجمعة / العصر / المغرب / العشاء», as
people already use it, in one voice. All six come from one zip on archive.org,
[item `20260909_20260909_2244`](https://archive.org/details/20260909_20260909_2244) («تنبيه قبل الصلاة», uploaded by
`aymangacem.k`, SHA-256 of the zip `eff9fa0b…85c1a7`), whose author is not named and which shows no licence:
**Permission pending**. Each clip is read out of the zip by its name (`zipEntry`) and checked by its own SHA-256
(`tool/audio/adhan_sources.json`, kind `nearPrayer`). The owner chose this voice after hearing the Friday clip; an
earlier set by another author (Egyptian pronunciation) was dropped.

| id | Bundled as | File in the zip | Its SHA-256 | Cut |
|---|---|---|---|---|
| `near_fajr` (Fajr) | `res/raw/prayer_near_fajr.m4a` (18,037 B, SHA-256 `3ffbeb9b…89dcfbc`) | `fajrsoon.wav` | `4363b709…deced5d` | 1.17 to 4.65 s |
| `near_dhuhr` (Dhuhr) | `res/raw/prayer_near_dhuhr.m4a` (19,138 B, SHA-256 `513d2450…27ee1299`) | `zohrsoon.wav` | `3cfcf25f…dbf4e5c` | 0.93 to 4.7 s |
| `near_jumuah` (Friday prayer) | `res/raw/prayer_near_jumuah.m4a` (18,194 B, SHA-256 `a1b192b5…9e63c54e`) | `gom3asoon.wav` | `5dfa7e62…4046a5f` | 0.0 to 3.55 s |
| `near_asr` (Asr) | `res/raw/prayer_near_asr.m4a` (17,980 B, SHA-256 `50a98db7…9e0a0483`) | `asrsoon.wav` | `db6472ee…1ac866a` | 0.78 to 4.45 s |
| `near_maghrib` (Maghrib) | `res/raw/prayer_near_maghrib.m4a` (19,231 B, SHA-256 `1b4d4466…cc3f21a2`) | `maghribsoon.wav` | `f02f21dc…49c478b` | 0.77 to 4.5 s |
| `near_isha` (Isha) | `res/raw/prayer_near_isha.m4a` (18,255 B, SHA-256 `ea0f3faa…24ec5377`) | `eshasoon.wav` | `a0ce9ede…8e63b56` | 0.67 to 4.15 s |

- **Checked by machine.** Whisper heard «اقتربت صلاة الفجر / العصر / المغرب / العشاء» exactly, Dhuhr's first word
  as «اختربت» in some runs, and the Friday prayer's only after loudness normalisation. **Listen to each once before a
  release.** No page says who the voice is: ask the uploader (W6 in `docs/AUDIO_PENDING_LICENCES.md`).
- **Size.** About 18 KB each at 40 kb/s mono AAC (3.3 to 3.5 s), 28 to 30 KB as an iOS sound at 16 kHz; with the
  iqama, about 160 KB on Android. All six are at about -16 LUFS like the adhan and the iqama, with a peak limiter
  (`limit` in the sources file) because the voice's peaks would clip it otherwise; until D-186 they were at -21 LUFS,
  5 dB quieter than everything else. True peaks -1.6 to -2.8 dBTP. **Android.** Each notification channel plays its
  own sound (`ReminderChannel.sound`): the iqama's, and one for each of the six prayers; a channel keeps the sound it
  was made with, so the old `prayer_soon` channel is removed at start-up. **iOS.** The sounds are installed in
  `Library/Sounds` with the adhan's.

### The prayer alarms' takbir

The sound the prayer alarms ring with unless the person picks one of the phone's (`docs/DECISIONS.md` D-108): a
voice without music, looped while the alarm rings. It is the opening takbir of the bundled default adhan (Nasser
Al-Qatami, the same source and SHA-256 as `default`), made by the same tool and list (kind `alarmTone`), not in the
voices catalogue.

| id | Bundled as | Source | Licence | Source SHA-256 | Used |
|---|---|---|---|---|---|
| `alarm_takbir` | `res/raw/prayer_alarm_takbir.m4a` (165,287 B, 26.5 s, 48 kb/s, SHA-256 `1d2b6d82…26bd6f`) | As `default` above | **Permission pending**, with the adhan it comes from | `b30f4e2c…b92fbe` | 0 to 26.6 s of the source |
| `alarm_takbir` (iOS) | `assets/adhan/ios/prayer_alarm_takbir.caf` (310,412 B, 22,050 Hz, SHA-256 `1c9f7f9c…48b715a`), installed in `Library/Sounds` for iOS's alarm clock (D-109) | As `default` above | As above | `b30f4e2c…b92fbe` | As above |

- **Checked by machine.** Whisper `ggml-base` with word times hears «الله أكبر» from 0 to about 26.0 s and «أشهد»
  from about 26.9 s; silencedetect (-20 dB) puts the pause between them at 26.03 to 27.18 s, and the cut ends in it.
  On the cut itself Whisper hears only «الله أكبر». **Listen once before a release.**

### The prayer alarms' two plain signals

Also offered for an alarm (D-287): signals with no melody, made from sine waves by `tool/build_alarm_tones.py`.
They are the project's own work: nothing is recorded or taken from anyone.

| id | Bundled as | SHA-256 |
|---|---|---|
| `alarm_beeps` | `res/raw/prayer_alarm_beeps.m4a` (8,371 B) | `9db25656e8fb4e23b410bd0c9b2c8ececbab0f4efdf23f655e2cbcd63ba6dcb3` |
| `alarm_soft` | `res/raw/prayer_alarm_soft.m4a` (20,253 B) | `38f23c25d0c7352e886da29c26415b113f663990f4a7802a25e982513ba3eda1` |

### The birdsong at sunrise

The sound of the notice at sunrise, when Fajr's time ends (`docs/DECISIONS.md` D-111): one phrase of a
nightingale's song, short like a notification's sound, no music or voices. Made by the same tool and list (kind
`sunrise`, with its own 250 Hz high-pass), not in the voices catalogue. Unlike the voices above, its licence is
settled: CC0, credited on the licences screen anyway (`creditsAudioSunrise`).

| id | Bundled as | Source | Licence | Source SHA-256 | Used |
|---|---|---|---|---|---|
| `sunrise_birds` | `res/raw/sunrise_birds.m4a` (28,528 B, 3.5 s, 64 kb/s, SHA-256 `48be275e…02e1d5`); iOS `assets/adhan/ios/sunrise_birds.caf` (40,112 B, 3.4 s, 22,050 Hz, SHA-256 `730abb1b…ac3592`) | «Nachtigall.ogg», a common nightingale, by Membeth (own work, 2014-05-22), <https://commons.wikimedia.org/wiki/File:Nachtigall.ogg> (Ogg Vorbis, 44.1 kHz, 139.2 s, 3,100,899 B) | CC0 1.0 | `61f2846d…4e5658` | 18.75 to 23.0 s of the source |

- **Checked by machine.** Between phrases the source's background is about -50 dB, most of it rumble below
  300 Hz, which the high-pass removes; the phrase from 19.25 to 21.75 s is the recording's loudest (peak -8.6 dB),
  about 40 dB above it, and has decayed by 22.25 s, so the cut ends in quiet. The result: mean -20.1 dB, peak
  -1.4 dB. **Listen once before a release.**

## The app's own sounds: counting

Made for this app by `tool/audio/build_app_sounds.py`, which computes them from a few decaying sine waves: nothing is
recorded or sampled, so no third party has a right in them and they need no licence or permission; they are the app's,
like its code (`docs/DECISIONS.md` D-186). No sound has more than one pitch, so none is a tune. 16-bit PCM, mono,
44.1 kHz, starting and ending at exact zero. They play on Android through a `SoundPool` as system sonification and on
iOS as system sounds (the iOS bundle lists the same WAV files, `pubspec.yaml`). Rebuild with
`python3 tool/audio/build_app_sounds.py` and never edit the outputs by hand. **Listen to each once before a release.**

No notification plays a synthesised sound: the bells and tones made for them were taken out (D-198), and the adhkar,
fasting, personal and prayer-time (without an adhan) notices play the phone's own notification sound.

| id | Files | What it is | Used for | Loudest 400 ms (LUFS) | True peak (dBTP) |
|---|---|---|---|---|---|
| `count_tick` | `res/raw/count_tick.wav` (6,218 B, SHA-256 `c0a31969…09e8ae`) | a soft tap on wood; 0.07 s | one repeat counted (adhkar, duas, tasbih) | -23 (a tap) | -1.1 |
| `count_step` | `res/raw/count_step.wav` (30,032 B, SHA-256 `2705a8ed…aa4e4d`) | one wooden chime; 0.34 s | a dhikr or a lap is done | -16 | -1.1 |
| `count_done` | `res/raw/count_done.wav` (68,840 B, SHA-256 `ca60a400…8a8cce`) | the chime twice; 0.78 s | the list or the day's goal is done | -12 | -1.1 |

## Where the downloads are served from

The voices that are not bundled are downloaded, and previewed, from the media repository
(`https://elshoram974.github.io/mre_quran_global/adhan/<id>.m4a`, GitHub Pages, the cleaned files;
`AppConfig.mediaBase`), and from
**where each recording was found** (archive.org, or GitHub at a pinned commit) when that cannot be had. Each
file is checked against its own SHA-256. The media repository is the folder `mre_quran_global` beside this
repository (branch `global`); every new media file goes there; see its `README.md` and `LINKS.md`. Rebuild with `python3 tool/audio/build_adhan_audio.py
--cache <folder> --media ../mre_quran_global` (`--serve global` is the default).

## Voices

| id | Kind | Source | File SHA-256 | Bytes |
|---|---|---|---|---|
| `default` (bundled, `adhan_default.m4a`) | Adhan | Nasser Al-Qatami, [abodehq/Athan-MP3](https://github.com/abodehq/Athan-MP3/tree/cf1a9dd4f1e5e10009439099c5af74479ad332c0/Sounds); original `b30f4e2c…6b92fbe` | `d275029f…74cad298` | 1,080,038 |
| `default_fajr` (bundled, `adhan_fajr.m4a`) | Fajr | Mishary Rashid Alafasy, Maqam Hijaz, [archive.org](https://archive.org/details/adhan-call-to-prayer-mishary-rashid-alafasy-fajr-maqam-hijaz-hd-320-kbps-1) | `12dc0334…50ffea2` | 1,818,143 |
| `dua_after_adhan_shaarawy` (bundled, `dua_after_adhan_shaarawy.m4a`; the media repository keeps it too, for versions of the app before D-182 that download it) | Dua | Sheikh Al-Shaarawy, the whole first file of [his duas on archive.org](https://archive.org/details/AD3YA---SHEKH---METOLLYAL---SHA3RAWY---MP3---Qass--nabwy--MP3) (68 s, kept at 64 kb/s) | `549790d5…7bfd05` (562,134 B, cleaned, peak limited since D-186: the earlier file `d03e57bf…e268bc2` clipped at +0.6 dBTP, and the media repository still holds it); original `e23caaf9…bbaefb49` | 1,092,127 |
| `dua_after_adhan_mishary` (downloaded) | Dua | The same Mishary recording as `mishary_alafasy`, from 3:55 (17 s, kept at 64 kb/s; a cut, so no original to fall back to) | `9fada8bd…f89647f4` | 143,511 |
| `egypt_harak` | Adhan | Abdulnasser Harak, Egypt, [archive.org](https://archive.org/details/adhan-from-egypt-abdulnasser-harak) | `8183c49c…c14590b` (2,616,292 B, cleaned); original `38a60f60…0d4c648` | 4,323,885 |
| `mishary_alafasy` | Adhan | Mishary Rashid Alafasy, [archive.org](https://archive.org/details/VeryBeautifulAdhaanByMisharyAlAfasy), up to 3:51 | `fbacac1c…c889ca6` (2,828,271 B, cleaned); original `abba1e6a…b086a627` | 4,124,871 |
| `makkah_ali_mullah_fajr` | Fajr | Ali Mullah, the Grand Mosque, 6 Sep 2013, [archive.org](https://archive.org/details/MakkahFajrAdhan6913SheikhAliMullah) | `644c3b8a…817c25d` (2,936,610 B, cleaned); original `da68a481…b67a9ec` | 2,911,537 |
| `mansoor_zahrani_fajr` | Fajr | Mansoor Az-Zahrani, [abodehq/Athan-MP3](https://github.com/abodehq/Athan-MP3/tree/cf1a9dd4f1e5e10009439099c5af74479ad332c0/Sounds) | `b9cafb1b…848f764f` (2,245,065 B, cleaned); original `b4d596a8…f2a14f2` | 1,532,448 |
| `malek_chebae_fajr` | Fajr | Malek Chebae, [abodehq/Athan-MP3](https://github.com/abodehq/Athan-MP3/tree/cf1a9dd4f1e5e10009439099c5af74479ad332c0/Sounds) | `4e62f7e2…711c7b80` (2,960,608 B, cleaned); original `89580ee0…da318c6` | 2,008,922 |

The TVQuran.com spoken credit follows the closing shahada in the Al-Qatami, Az-Zahrani and Malek recordings. Their source cuts end in the intervening silence at 131.85, 183.55 and 243.00 seconds respectively. TVQuran.com remains in each in-app recording credit. Cropped voices play only their edited file, including Mishary’s regular adhan whose source continues into a separate dua.

The source files' own SHA-256 are in `tool/audio/adhan_sources.json`.

Looked at and left out: Mohammad Refaat and Abed Albase6 in Athan-MP3 (16 kb/s, too poor to use), the Wikimedia
Commons voices used before (uneven loudness and long silences; the old default was at -8.8 LUFS, close to
clipping), and "Adhan-Fajr-Afasy" on archive.org (19 seconds of silence before it starts).

## Licences to obtain before a release (the owner is handling them)

**None of these recordings has a licence yet.** Their entries in `tool/audio/adhan_sources.json` say "Permission pending";
the app's catalogue and its licences page name no licence for them, and claim none. Uploaders on archive.org and GitHub gave no licence (except `egypt_harak`, marked Public
Domain Mark 1.0 by its uploader, which does not prove the muezzin agreed).

| What | Whose permission | Why |
|---|---|---|
| Nasser Al-Qatami: adhan (the bundled default), and its opening takbir (the prayer alarms' sound) | Nasser Al-Qatami or his office | Bundled in the app: settle first |
| Mishary Alafasy: Fajr adhan (bundled), adhan and dua after the adhan (downloadable) | Mishary Rashid Alafasy or his office (his recordings are published commercially) | The Fajr adhan is bundled in the app: settle first |
| Mansoor Az-Zahrani: Fajr adhan | Mansoor Az-Zahrani or his office | Downloadable |
| Malek Chebae: Fajr adhan | Malek Chebae | Downloadable |
| Ali Mullah, live from the Grand Mosque | The General Authority for the Affairs of the Two Holy Mosques (it broadcasts the adhan), and the person who recorded it | Downloadable |
| Abdulnasser Harak | Abdulnasser Harak; confirm the Public Domain Mark | Downloadable |
| **Announcements** "حان الآن موعد أذان …" (fajr, dhuhr, asr, maghrib, isha, jumuah) | Whoever records them: best recorded for the app, by a voice artist who signs the rights over | Not found anywhere usable. Add as `res/raw/announce_<name>.m4a` through the build tool |
| **Sheikh Al-Shaarawy's dua after the adhan** (**bundled** since D-182: the owner chose to ship it as the default) | The rights holder of the recording (the broadcaster that produced it, or the Sheikh's heirs) | Taken from an archive.org upload with no licence, and now it ships inside the app, not on demand: settle first. Its wording adds «والدرجة الرفيعة», which is not in Bukhari 614. The owner decided to ship it |

When a licence arrives: put its name and link in the recording's entry in `tool/audio/adhan_sources.json`
(the build tool then writes it into the catalogue), and record the permission in `docs/PERMISSION_REQUESTS.md`.

## Other media made by the app's own code

- The home-screen widgets' preview images (`android/app/src/main/res/drawable-nodpi/*_preview.png` in
  English, `drawable-ar-nodpi/` in Arabic) are pictures of the widgets' own layouts, drawn by the app
  itself on an Android emulator with the layouts' sample text (`tool/capture_widget_previews.sh`, which
  runs the debug-only `WidgetPreviewCapture`). They contain no third-party artwork. Launchers that
  support it preview the widgets from their layouts directly.

## Ayah videos (D-271)

- **Word times** (`assets/recitation/words/*.bin`): the quran-align project's timings, CC BY 4.0, converted by
  `tool/build_word_timings.py`; SHA-256 of each in `lib/features/ayah_video/data/word_timing_checksums.dart`. Credited in
  the app's sources page.
- **Sounds of nature** (`assets/ayah_video/sounds/*.m4a`): National Park Service, public domain. Originals, pages and
  SHA-256 in `mre_quran_global/sounds/README.md`; made by `tool/build_ayah_video_sounds.py`.

| File | SHA-256 |
|---|---|
| `birds.m4a` | 455da8c94a91630c34dbffefda1741d381d2ec4a612bfc33fe4514b85a015780 |
| `crickets.m4a` | d1ab5065cbf1dec4098523f577b238bb8d777a7d30c152cf3e6564166fd05466 |
| `rain.m4a` | 95ef8b64cefbe5cff907fbd7deacc682357509a764325029ee5ed777b408521d |
| `river.m4a` | 3350c98d0d5261896e5c850b9ba93ca7a88b577f416c7e40a8fe1077477d7628 |
| `thunder.m4a` | 4b780169a4aaf0bfa152aea891feaeffc0cd7b6cc36281ad2e5687418e9c8b2d |
| `waves.m4a` | 35126e4d6ef02968eb39c2ebd1773e4d74e9a065ec080dff0a9ce0de17e0a233 |
