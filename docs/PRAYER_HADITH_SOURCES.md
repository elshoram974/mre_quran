# Prayer hadith sources and how to change the data

**Status: بانتظار مراجعة عالم شرعي (pending review by a qualified scholar).** The owner must have the list
read and approved by a qualified scholar before it is released. Until then it is a draft. Two hadith were left
out on purpose because the schools of law differ on what they mean for the prayer (praying two rak'ahs before
Maghrib, and the two short rak'ahs while the imam is giving the Friday sermon); the review may add them back.

The prayer hadith reminders (`lib/features/prayer_hadith`, D-183) send, with the prayers that alert, a calm
notice of one short hadith about the prayer: the wudu before it, going to it, the call to it, the congregation,
the Friday prayer, what comes after it. Tapping it opens the hadith in the app (`/prayer-hadith/<id>`), where it
can be copied.

## Files

| File | What it is | SHA-256 |
|---|---|---|
| `tool/prayer_hadith_spec.json` | The list as chosen: for each hadith its id, book and number, the first and last words of the part quoted, the narrator (and the word of the text that shows it), the prayers it suits, whether it speaks of before or after the prayer, the notice it is shown in, and the numbers it is checked against in the other Sahih | `c6c035648451245201be9f7c640286ced8f1fc2676dbba70c1bad367a364c755` |
| `tool/prayer_hadith_source.json` | The records of the editions that are cited, whole and word for word (86 records), with the pinned commit and the SHA-256 of both editions | `1e021ad0b6937a6c2eb074a2854b7707ff580bf55a6712f5fa18e4adb4cde372` |
| `assets/prayer_hadith/prayer_hadith.ar.json` | Built by `tool/build_prayer_hadith.py`. Never edit by hand. Each hadith: id, text (a verbatim cut, with its vowel marks), narrator in Arabic and English, references, the prayers it suits, before or after, the notice it is shown in and the pool it is read from | `4c52cb513f87f8d8d28c0c02ce6f0d3d1af6c551241b9f81bd5ce7223fe07ae9` |

The app refuses the asset when its SHA-256 differs from `PrayerHadithSource.sha256Hex` (the build rewrites it),
and the notices are planned again when it changes. The checksum is also part of the plan's inputs.

## Provenance and licence

- **Text:** the Arabic editions `ara-bukhari` and `ara-muslim` of
  [fawazahmed0/hadith-api](https://github.com/fawazahmed0/hadith-api), **The Unlicense** (public domain),
  at commit `df57907be35291c91ad6a6691180e22ca9920784`. It is the pin the adhkar and the prayer guide use
  (`hadithApiRef` and the edition checksums in `tool/adhkar_spec.json`). The editions were fetched on 2026-12-21
  from `https://cdn.jsdelivr.net/gh/fawazahmed0/hadith-api@<commit>/editions/<edition>.min.json`; their SHA-256
  matched the pins: Bukhari `e34a3402889ca378871da3c5984b7875c680920e93f1c8738ac7afe502179562`, Muslim
  `194073b24090c5368e4d14a3f55c9e0ef144c7437bd7e5aa83aa4d2bc54a8ea0`.
- **Numbers:** Bukhari as on Sunnah.com; Muslim by its printed number (Fuad Abd al-Baqi). One printed number may
  have more than one wording in the edition: each wording is a record, and a hadith quotes one of them.
- **Only Bukhari and Muslim** are used: every hadith is in at least one of them, so none needs a grading.
- **Nothing is typed by hand.** The words come from a cut of a record, found by its first and last words (matched
  without the vowel marks); the build stops when an anchor is not in the record, when the narrator named is not in
  the text, when a hadith has fewer than 20 or more than 400 letters, when an id is used twice, or when a
  prayer's pool at the adhan has fewer than 5 hadith, the Friday prayer's before it fewer than 3, or the round before or
  after a prayer fewer than 5. All problems are listed before it stops.
- **English:** the hadith are in Arabic only; no licensed English translation of them is in the data. The
  narrator and the source line are in English (`Narrated by Abu Hurayrah · Recorded by al-Bukhari (645)`).
- **The words are not changed.** A hadith that has two sayings (for example Muslim 656: Isha and Fajr in
  congregation) is cut into the saying that suits each prayer; the cut is a run of the record's own words.

## How a hadith is chosen

Each hadith is shown in the notice where what it says can be acted on (`"at"` in the list, D-213):

- **`before`**, the reminder before a prayer (the countdown): the wudu, going to the mosque, the rows, the Friday bath.
- **`adhan`**, the notice at the prayer's time, the default: what urges to pray (D-212), and the adhan's answer and dua.
- **`after`**, the reminder after a prayer: the dhikr, sitting after it, the night prayer.
- **`none`**: in no notice (a ruling with no moment of its own). It stays in the asset, so a notice already on a phone
  still opens it.

At the adhan each hadith belongs to one pool: the only prayer it names, else the one of the prayers it suits that has
the fewest, so no two prayers share one on a day. `HadithSlot.of(prayer, day)` names the pool (Dhuhr uses the Friday
pool on Fridays); it is read in order, one a day. Before and after a prayer the five share one round, so no two hear the
same one on a day; before it the round steps five places a day, after it one. The Friday prayer has its own before it
(one a week), and Isha has the night prayer's after it. The day is counted on the calendar, never as 24 hours, and the
same day gives the same hadith on every plan and every phone. The sources hold no explanation (شرح) of the hadith, so
none is shown.

## At the adhan

| Pool | Id | Suits | Source |
|---|---|---|---|
| fajr | `say-as-the-muadhdhin-says` | before | Bukhari 611, Muslim 383 |
| fajr | `five-prayers-expiate` | after | Muslim 233 |
| fajr | `fajr-in-congregation-all-the-night` | before | Muslim 656 |
| fajr | `fajr-sunnah-kept-most` | before | Bukhari 1163, Muslim 724 |
| fajr | `fajr-in-the-care-of-allah` | after | Muslim 657 |
| fajr | `before-sunrise-and-before-sunset` | after | Muslim 634 |
| dhuhr | `prayer-expiates-what-came-before` | before | Muslim 228 |
| dhuhr | `dearest-places-to-allah` | before | Muslim 671 |
| dhuhr | `dua-after-the-adhan` | before | Bukhari 614 |
| dhuhr | `dhuhr-hasten-early` | before | Bukhari 615, Muslim 437 |
| dhuhr | `dhuhr-four-before-never-left` | before | Bukhari 1182 |
| dhuhr | `leaving-prayer` | before | Muslim 82 |
| asr | `blessings-and-wasila` | before | Muslim 384 |
| asr | `two-cool-prayers` | after | Bukhari 574, Muslim 635 |
| asr | `angels-meet-at-fajr-and-asr` | after | Bukhari 555, Muslim 632 |
| asr | `missing-asr-loses-family-and-wealth` | before | Bukhari 552, Muslim 626 |
| asr | `asr-left-deeds-lost` | before | Bukhari 553 |
| asr | `blind-man-answer-the-call` | before | Muslim 653 |
| maghrib | `congregation-twenty-seven` | before | Bukhari 645, Muslim 650 |
| maghrib | `adhan-and-first-row` | before | Bukhari 615, Muslim 437 |
| maghrib | `best-deed-prayer-on-time` | before | Bukhari 527, Muslim 85 |
| maghrib | `twelve-rakahs-a-house-in-paradise` | after | Muslim 728 |
| maghrib | `ten-rakahs-ibn-umar-kept` | after | Bukhari 1180, Muslim 729 |
| isha | `between-the-two-calls` | before | Bukhari 624, Muslim 838 |
| isha | `five-prayers-like-a-river` | after | Bukhari 528, Muslim 667 |
| isha | `isha-in-congregation-half-the-night` | before | Muslim 656 |
| isha | `fajr-isha-heaviest-on-hypocrites` | before | Bukhari 657, Muslim 651 |
| isha | `isha-and-fajr-even-crawling` | before | Bukhari 615, Muslim 437 |
| jumuah | `friday-hour-of-answer` | after | Muslim 852, Bukhari 935 |
| jumuah | `friday-best-day` | before | Muslim 854 |
| jumuah | `friday-silence-during-the-sermon` | before | Bukhari 934, Muslim 851 |

## Before a prayer

| Only | Id | Suits | Source |
|---|---|---|---|
| jumuah | `friday-bath-and-early-going` | before | Bukhari 881, Muslim 850 |
| jumuah | `friday-wudu-listen-and-be-silent` | before | Muslim 857 |
| jumuah | `friday-bath-for-everyone` | before | Bukhari 877, Muslim 844 |
| jumuah | `friday-purity-perfume-and-quiet` | before | Bukhari 883 |
| any | `wudu-sins-leave` | before | Muslim 245 |
| any | `wudu-forgiven-until-prayer` | before | Bukhari 160, Muslim 227 |
| any | `wudu-bright-limbs` | before | Bukhari 136, Muslim 246 |
| any | `wudu-ribat` | before | Muslim 251 |
| any | `wudu-limbs-sins` | before | Muslim 244 |
| any | `wudu-gates-of-paradise` | before | Muslim 234 |
| any | `purity-half-faith` | before | Muslim 223 |
| any | `no-prayer-without-wudu` | before | Bukhari 135, Muslim 225 |
| any | `walk-one-step-lifts-one-step-erases` | before | Muslim 666 |
| any | `wudu-then-mosque-step-by-step` | before | Bukhari 647, Muslim 649 |
| any | `morning-and-evening-to-the-mosque` | before | Bukhari 662, Muslim 669 |
| any | `farthest-walker-greatest-reward` | before | Bukhari 651, Muslim 662 |
| any | `straight-rows` | before | Bukhari 723, Muslim 433 |
| any | `rows-like-the-angels` | before | Muslim 430 |
| any | `walk-to-prayer-with-calm` | before | Bukhari 636, Muslim 602 |
| any | `two-rakahs-on-entering` | before | Bukhari 444, Muslim 714 |
| any | `wudu-walk-to-the-obligatory` | before | Muslim 232 |

## After a prayer

| Only | Id | Suits | Source |
|---|---|---|---|
| isha | `witr-last-of-the-night-prayer` | after | Bukhari 998, Muslim 751 |
| isha | `last-third-of-the-night` | after | Bukhari 1145, Muslim 758 |
| any | `angels-pray-for-the-sitter` | after | Bukhari 659, Muslim 649 |
| any | `waiting-counts-as-prayer` | after | Bukhari 659, Muslim 649 |
| any | `tasbih-after-prayer` | after | Muslim 597 |
| any | `istighfar-after-the-salam` | after | Muslim 591 |
| any | `words-that-do-not-disappoint` | after | Muslim 596 |

## In no notice

| Only | Id | Suits | Source |
|---|---|---|---|
| any | `nearest-in-prostration` | before | Muslim 482 |
| any | `pray-as-you-saw-me` | before | Bukhari 631 |
| any | `two-rakahs-of-fajr-better-than-the-world` | before | Muslim 725 |

## Where they are read

In the notices the person already has, when the prayer's alert is on, the hadith switch is on (prayer settings, default
on) and the Remote Config feature `prayer_hadith` is on; a tap opens that hadith's page. There is no notice of a
hadith's own (`docs/DECISIONS.md` D-198).

- The reminder before a prayer (on by default): on Android the countdown keeps its line and opens out to the hadith;
  elsewhere, and without the countdown, the hadith is under the words.
- The notice at the prayer's time, under what it already says. Where the adhan plays, in the adhan's own notice.
- The reminder after a prayer (off by default), under its words; a tap still opens the adhkar.

## How to change the list

1. Edit `tool/prayer_hadith_spec.json`.
2. Run `python3 -I tool/build_prayer_hadith.py --cache <folder>` with the two editions in `<folder>` (the
   script checks their SHA-256 against the pins). It writes the source, the asset and the checksum in
   `lib/features/prayer_hadith/data/prayer_hadith_source.dart`.
3. `python3 -I tool/build_prayer_hadith.py --check` fails when any of the three is stale.
4. Run the tests in `test/features/prayer_hadith`.
