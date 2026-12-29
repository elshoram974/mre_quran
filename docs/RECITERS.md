# Reciters: how they are grouped, ordered and checked

Decision: `docs/DECISIONS.md` D-164. The recordings are EveryAyah's, one MP3 per ayah (D-120, mirrors D-135), except
the voices of Qalun, Ad-Douri and Shu'ba, which are mp3quran.net's, one MP3 per surah (D-180, below).
Everything below is for the person who adds or removes a reciter.

## Sheikhs and recordings

A **sheikh** (`Sheikh`, `RecitersCatalogue.sheikhs`) is a person; a **recording** (`Reciter`) is one set of
files of his. The picker lists sheikhs. A sheikh with one recording is chosen by a tap. A sheikh with several
opens to choose how he recites (`ReciterStyle`): murattal, mujawwad, the teacher with a pause to repeat
(`muallim`), the teacher with children repeating (`muallimChildren`). Every recording stays reachable: the
styles are shown, not merged.

- Add a recording: give it its `sheikhId` and `style` in `RecitersCatalogue.all`. A new sheikh needs an entry
  in `RecitersCatalogue.sheikhs` too (a test stops a recording with no sheikh, a sheikh with no recording, and
  two recordings of one sheikh in the same style).
- A person's stars (`RecitationPrefs.favouriteSheikhs`) hold sheikh ids, so a star survives a new recording of
  the same sheikh. A star on a sheikh no longer in the list is ignored.
- `RecitersCatalogue.all` keeps its order (the first Hafs one, Alafasy, is the default); the picker's order is
  the order of `sheikhs`.

## The order: most listened to first

What was used (read 2026-12-17): the most-played lists of tvquran.com and the top 20 of assabile.com, both
counters of listens by their own visitors, which are mostly Arab; for Warsh, Maghrib and Algeria, qualitative
sources only. **No neutral survey exists**, so the order is an estimate:

- The first dozen (Al-Muaiqly, Alafasy, Al-Ghamdi, As-Sudais, Ad-Dussary, Abdul Basit, Al-Minshawi,
  Ash-Shuraym, Al-Ajmi, Fares Abbad, Al-Husary, Al-Qatami) are on all the lists read, in changing order:
  moderate confidence in the set, low in the order inside it.
- Below them the order follows one list and a judgement of how well known each is: low confidence.
- The Warsh reciters come after all Hafs ones; the picker shows one reading at a time.
- Do not describe the order to the person as a ranking; the heading says «most listened to first».

Well-listened recitations that are **not** in the app, because EveryAyah has no ayah-by-ayah set of them: a
better take of Saad Al-Ghamdi, Idris Abkar, Islam Sobhi, Khalid Al-Jalil, Al-Kazabri and Al-Kouchi exist
only as a file per surah (mp3quran, quran.com, with timings). The player now has that second kind of source
(`SurahRecording`, D-180); a reciter of one of them needs only a `Reciter`, a timings file and
the checks below. Islam Sobhi's set is incomplete (109 surahs).

## The Hafs voices with no ayah files (D-285)

mp3quran's, checked 2026-12-28: 114 files each, range requests answered, one bit rate inside each file (surahs encoded
at another rate than the reciter's are in `SurahRecording.surahKbps`). No second address. Their places in the order
are a judgement: low confidence.

| id | Sheikh | mp3quran read | folder |
|---|---|---|---|
| `salimi` | Mansour Al-Salimi (256 kb/s, Al-Baqarah 268 MB) | 245 | `mansour-salimi/r1` |
| `baleela` | Bandar Baleela | 217 | `bandar-baleela/r1` |
| `luhaidan` | Muhammad Al-Luhaidan | 107 | `muhammad-luhaidan/r1` |
| `yamani` | Wadee Al-Yamani | 219 | `wadee-yamani/r1` |
| `oosi` | Abdur-Rahman Al-Oosi | 225 | `abdulrahman-oosi/r1` |
| `banna` | Mahmoud Ali Al-Banna | 121 | `mahmoud-banna/r1` |
| `mustafa-ismail-surah` | Mustafa Ismail | 125 | `mustafa-ismail/r1` |

Left out: `khalifa-tunaiji` (variable bit rate, 32 to 320 kb/s) and `abdullah-juhani` (a Xing header).

## Recording lengths (D-229)

After the audio audit finishes a reciter (or a file of theirs changes), run
`python3 tool/build_audio_durations.py ../audio_audit/results` and commit `assets/recitation/durations/` with
`lib/features/recitation/data/duration_tables.dart`.

## Voices that are one recording for each surah (D-180)

Since D-258 the Hafs voices and `warsh-jazaery` are played this way too, from the read and folder listed in
`tool/recitation_timing/surah_timings.py` (`READS`), with their ayah files standing in. The table below is of the
voices that have no ayah files.

Qalun, Ad-Douri and Shu'ba have no EveryAyah set. Their voices are mp3quran.net's files, `https://cdn.mp3quran.net/audio/<folder>/<surah as 001>.mp3`
(`AppConfig.surahRecordingBase`), with the time each ayah begins, in the reading's own count, in
`assets/recitation/timings/<reciterId>.txt` (`surah|ayah|startMs`). Both parts of the work are checked by tests:
every file has exactly the reading's ayahs for every surah, each later than the one before, and its SHA-256 is the
one in `reciters_catalogue.dart`.

| id | Reading | Sheikh | mp3quran read | folder | kb/s | timings SHA-256 |
|---|---|---|---|---|---|---|
| `qalon-hudhaify` | Qalun | Ali Al-Hudhaify | 75 | `ali-hudhaifi/r2` | 128 | `4d5eaa92cbe40e9ba4bb3439e9c0c18748d80ca24ea9846a6c7efb1610991179` |
| `qalon-husary` | Qalun | Mahmoud Khalil Al-Husary | 270 | `mahmoud-husary/r5` | 128 | `32fad337ff9097bb5e6e657637df9d2b3375d2f1d977e13534035be6901aa296` |
| `douri-saltani` | Ad-Douri | Muftah As-Sultany | 129 | `muftah-saltani/r1` | 128 | `d8b47f991d42e3f67a6ea28c74c6ecf3ecb44a1656e361329f790a8b22d85699` |
| `douri-husary` | Ad-Douri | Mahmoud Khalil Al-Husary | 269 | `mahmoud-husary/r4` | 128 | `f6231bde62aaa8eb979ba8b87baf6c80ab834739d4af3b448276131ccf8e4e9a` |
| `shubah-hudhaify` | Shu'ba | Ali Al-Hudhaify | 305 | `ali-hudhaifi/r3` | 96 (22.05 kHz) | `ab468a78ab8b783b8888f24aecb06227df94b3f4cdf5c7dc88388125dda1207f` |
| `warsh-husary` | Warsh | Mahmoud Khalil Al-Husary | 120 | `mahmoud-husary/r3` | 64 | `028976adb2666aec76a966a5aef29ac1f145a86cf1d16c069ea8566bec96bf9e` |
| `warsh-abdulbasit-surah` | Warsh | Abdulbasit Abdulsamad | 52 | `abdulbasit-abdulsamad/r2` | 32 | `f3b89d7223245b14917a51aacffb02e08eddeae2bcd02d7b7805436c13174180` |
| `warsh-dosary-surah` | Warsh | Ibrahim Al-Dosary | 178 | `ibrahim-dosari/r1` | 40 | `708ae7341e19e88a61540ae8916e2c7c49f8db9d1038e08b0338237401cbb97a` |

**Served by the app itself (D-188):** read 270's surah 39 (`qalon-husary`) changes its bit rate. Its copy at one
bit rate, 224 kbps, is `recitations/mahmoud-husary/r5/039.mp3` in `mre_quran_global` (`SurahRecording.hosted`,
made by `tool/audio/repack_mp3_cbr.py`; source, checksums and credit in that folder's `README.md`). The sound and so
the timings are unchanged.

**Repaired ayah files (D-230).** 51 ayahs of `ajmi`, `minshawi-teacher`, `fares-abbad` and `warsh-jazaery`, whose
EveryAyah file is empty or holds the wrong words, are served from `recitations/repairs/` in `mre_quran_global`;
sources and checksums are in that folder's `recitations/README.md` and in `repaired_clips.dart`.

How the timings were made: mp3quran's start of each ayah, moved to the centre of the nearest real pause within 0.6 s,
otherwise to the quietest point within 0.3 s, measured on the decoded audio. The sound is not changed.

Checks before a read is added: (1) every surah's ayah count equals the reading's text; (2) the first frames of every
file are one bit rate, and `size × 8 / duration` is near it: Android seeks a constant-bitrate MP3 by its byte rate and
a file with a Xing header (variable bit rate) by a table of 100 points, which is off by seconds (read 270's surah 39
is such a file: the app serves its own copy of it at one bit rate, D-188); (3) the host answers `206` to a range request; (4) the largest file (surah 2) is 100 to
168 MB, which is why these are never kept in the background. They have no basmala recording and no mirror.

## The recordings added with the picker (2026-12-17)

Each folder answered 200 for `001001`, `002255`, `009001`, `036001` and `114006`, and has all 6,236 files.
All say the basmala as its own `001001.mp3` (`basmalaFile`), none has a mirror.

| id | Sheikh | EveryAyah folder | kb/s |
|---|---|---|---|
| `ajmi` | Ahmed Al-Ajmi | `ahmed_ibn_ali_al_ajamy_128kbps` | 128 |
| `fares-abbad` | Fares Abbad | `Fares_Abbad_64kbps` | 64 |
| `qatami` | Nasser Al-Qatami | `Nasser_Alqatami_128kbps` | 128 |
| `matroud` | Abdullah Matroud | `Abdullah_Matroud_128kbps` | 128 |
| `ali-jaber` | Ali Jaber | `Ali_Jaber_64kbps` | 64 |
| `jibreel` | Muhammad Jibreel | `Muhammad_Jibreel_128kbps` | 128 |
| `bukhatir` | Salah Bukhatir | `Salaah_AbdulRahman_Bukhatir_128kbps` | 128 |
| `basfar` | Abdullah Basfar | `Abdullah_Basfar_192kbps` | 192 |

Not added, though EveryAyah lists them: folders where the **basmala is inside ayah 1** (the app would say it
twice if it added one): `AbdulSamad_64kbps_QuranExplorer`, `Ahmed_ibn_Ali_al-Ajamy_128kbps_ketaballah.net`,
`Menshawi_32kbps`, `Muhammad_AbdulKareem_128kbps`, `Mustafa_Ismail_48kbps` (also incomplete), `mahmoud_ali_al_banna_32kbps`,
`warsh_yassin_al_jazaery_64kbps`.

## Taken out (2026-12-17, the owner's word)

Two recordings that EveryAyah has only in part were removed from the list; nothing else was:

- `mustafa-ismail` (`Mustafa_Ismail_48kbps`): only 2,016 of 6,236 files exist; from surah 3 on most ayat answer 404
  (`009001` too), so they failed when streamed.
- `warsh-abdulbasit` (`warsh/warsh_Abdul_Basit_128kbps`): 6,189 of 6,236 files (47 missing, among them `002286`,
  `004176`, `011122`, `011123` and `018106` to `018110`), and its ayah division differs from the Hafs count at least at
  2:1.

A saved choice of either (the last reciter, a star, a playlist entry, a queued download) falls back to the default or the
current reciter, the same as any recording no longer in the list; files already kept on a phone show in the storage
sheet by their id and can be deleted there. Warsh now has two sheikhs.

Still open: `warsh-jazaery` (`warsh_yassin_al_jazaery_64kbps`) says the basmala inside ayah 1, and Warsh recitations have
no `basmalaFile`, so it is the one place a double basmala may be heard. Not listened to.

## The teacher recordings

`minshawi-teacher` (`Minshawy_Teacher_128kbps`): the sheikh says a phrase, the children repeat it. Findings of
2026-12-17 (machine transcription and pitch; no listening):

- `002255.mp3` is the known problem: the sheikh says «الله لا إله إلا هو الحي القيوم» (0.5 to 9.2 s), then
  **children repeat the end of 2:254** («والكافرون هم الظالمون», about 10.1 to 15.0 s), then repeat phrase of 255
  (15.9 to 24.4 s). `002254.mp3` ends on the sheikh's last phrase, without the children's repeat, so the repeat
  of 254 sits at the start of 255. The fault is in the recording, not the app. D-165 steps over it: the player
  skips 9.6 to 15.4 s of this one file (`ClipSkips`, measured with `silencedetect`: silences 9.35 to 10.05 s and
  14.99 to 15.85 s). The clip's length and the position shown still count those 5.8 s; the bar is that much off
  for this ayah. A skip is added only for a stretch that was measured, in `lib/features/recitation/data/clip_skips.dart`.
- A pass over the Fatiha and Juz Amma (571 files) by the same method was too noisy to trust: many false
  «leading speech» flags. The only pair that looked like a tail and a lead was 98:6 and 98:7, unverified. **No
  other ayah of this recording has been checked.**
- Surah 112: `112001.mp3` is «قل هو الله أحد» twice, with no basmala. A basmala heard with ayah 1 came from the app
  repeating the basmala with the ayah, fixed by D-163's recitation rule (the basmala is a unit of its own).

## Licences

Nothing is hosted by this project; the audio is streamed and kept on the person's phone (D-120, D-180).

| Source | What it says |
|---|---|
| everyayah.com | no terms published; asks that its timing files link to VerseByVerseQuran |
| QuranicAudio | personal use, not commercial |
| Islamic Network (alquran.cloud) | personal and educational use; the reciters may ask a commercial product to remove them |
| Quran Foundation API | not to be redistributed |
| mp3quran.net (`cdn.mp3quran.net`) | none found on the site, its API pages or its docs (2026-12-21); "No API key is needed" is all it says |

Copies hosted by us need the owner's permission first: `docs/PERMISSION_LETTERS_TO_SEND.md` (letter B) covers
EveryAyah. A reciter added to the list is **unknown** until that is answered.

## The isti'adha between passages (D-295)

«أعوذ بالله من الشيطان الرجيم», `https://everyayah.com/data/<folder>/audhubillah.mp3`: EveryAyah's, under the owner's
exception for recitations (D-120), licence not checked. Downloaded when a recitation or a download needs it, checked
by SHA-256 (`IstiadhaClips`), kept apart from what the person saved.

| Said for | Folder | Bytes | SHA-256 |
|---|---|---|---|
| Alafasy | `Alafasy_128kbps` | 109214 | `f19b3d5bf62e6e245c63bc917bb518e90e45da9de35dc7630124ab7df9b9e22c` |
| Al-Husary (every reading) and everyone without their own | `Husary_128kbps` | 84671 | `7687775b2e0f5018ea1cb68c3edd8fb7263a36d504686c2c7f06f50de125a5c7` |
| Al-Hudhaify (every reading) | `Hudhaify_128kbps` | 111306 | `ef15c2cc2c1f57def42fe27516932b7e6413f9676ae19e4895065d5b283e0a18` |
| Ali Jaber | `Ali_Jaber_64kbps` | 54753 | `a30d1505819d32f28066f8a45b62029ad769fc96e21624c5bb5b19bdace7eee5` |
| Ash-Shatri | `Abu_Bakr_Ash-Shaatree_128kbps` | 126352 | `b6cc947b66e189aaff0423ff9208c9737c6875e4e40d430d0997a725f9ec10bd` |

- The folders `Ghamadi_40kbps`, `Muhammad_Ayyoub_128kbps` and `Saood_ash-Shuraym_128kbps` also have the file, but its
  sound is byte for byte `Alafasy_128kbps`'s: not theirs, so not used.
- Each of the five was checked by machine (Meta's MMS_FA, `tool/recitation_timing/speech.py`) to say the isti'adha.
  **Listen to each once before a release.**
