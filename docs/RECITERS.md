# Reciters: how they are grouped, ordered and checked

Decision: `docs/DECISIONS.md` D-164. The recordings are EveryAyah's, one MP3 per ayah (D-120, mirrors D-135).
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
only as a file per surah (mp3quran, quran.com, with timings). Adding them needs a second kind of source (a
surah file cut by its timings), which the player does not have. Not started.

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

Nothing is hosted by this project; the audio is streamed and kept on the person's phone (D-120).

| Source | What it says |
|---|---|
| everyayah.com | no terms published; asks that its timing files link to VerseByVerseQuran |
| QuranicAudio | personal use, not commercial |
| Islamic Network (alquran.cloud) | personal and educational use; the reciters may ask a commercial product to remove them |
| Quran Foundation API | not to be redistributed |
| mp3quran | none found |

Copies hosted by us need the owner's permission first: `docs/PERMISSION_LETTERS_TO_SEND.md` (letter B) covers
EveryAyah. A reciter added to the list is **unknown** until that is answered.
