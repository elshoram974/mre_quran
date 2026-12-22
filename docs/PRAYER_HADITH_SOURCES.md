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
| `tool/prayer_hadith_spec.json` | The list as chosen: for each hadith its id, book and number, the first and last words of the part quoted, the narrator (and the word of the text that shows it), the prayers it suits, whether it suits before or after the prayer, and the numbers it is checked against in the other Sahih | `cf54078fa848a67fcc84e16258b9f74d22b815eb205dd5df54b4581b995654d4` |
| `tool/prayer_hadith_source.json` | The records of the editions that are cited, whole and word for word (81 records), with the pinned commit and the SHA-256 of both editions | `04d235b5ba2541247f4a8dda10ae401e06ea911a041e5f232c02c99c3d59acba` |
| `assets/prayer_hadith/prayer_hadith.ar.json` | Built by `tool/build_prayer_hadith.py`. Never edit by hand. Each hadith: id, text (a verbatim cut, with its vowel marks), narrator in Arabic and English, references, the prayers it suits, before or after, and the pool it is read from | `62d6b97b418ce4c48ee973e2ec94632061dca143d64f3f62541354183c1c0c01` |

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
  prayer's pool has fewer than 7 hadith (6 for the Friday prayer). All problems are listed before it stops.
- **English:** the hadith are in Arabic only; no licensed English translation of them is in the data. The
  narrator and the source line are in English (`Narrated by Abu Hurayrah · Recorded by al-Bukhari (645)`).
- **The words are not changed.** A hadith that has two sayings (for example Muslim 656: Isha and Fajr in
  congregation) is cut into the saying that suits each prayer; the cut is a run of the record's own words.

## How a hadith is chosen

Each hadith belongs to one pool, the prayer it suits first (a hadith that suits all five is given to one of them in
turn when the list is built, so no two prayers share one on a day). `HadithSlot.of(prayer, day)` names the pool
(Dhuhr uses the Friday pool on Fridays). A pool is read in order, one hadith per day, and starts again when
it ends, so none comes twice before the whole pool has: Fajr 13 days, Dhuhr 7, Asr 10, Maghrib 8, Isha 10, the Friday
prayer 7 weeks. The day is counted on the calendar (UTC dates between two days), never as 24 hours, so a change of
the clock or summer time moves nothing. The same day gives the same hadith on every plan and every phone.

## Every hadith, by pool

| Pool | Id | Suits | Source |
|---|---|---|---|
| fajr | `wudu-sins-leave` | before | Muslim 245 |
| fajr | `wudu-gates-of-paradise` | before | Muslim 234 |
| fajr | `wudu-then-mosque-step-by-step` | before | Bukhari 647, Muslim 649 |
| fajr | `adhan-and-first-row` | before | Bukhari 615, Muslim 437 |
| fajr | `between-the-two-calls` | before | Bukhari 624, Muslim 838 |
| fajr | `nearest-in-prostration` | before | Muslim 482 |
| fajr | `waiting-counts-as-prayer` | after | Bukhari 659, Muslim 649 |
| fajr | `fajr-in-congregation-all-the-night` | before | Muslim 656 |
| fajr | `fajr-isha-heaviest-on-hypocrites` | before | Bukhari 657, Muslim 651 |
| fajr | `two-rakahs-of-fajr-better-than-the-world` | before | Muslim 725 |
| fajr | `fajr-sunnah-kept-most` | before | Bukhari 1163, Muslim 724 |
| fajr | `fajr-in-the-care-of-allah` | after | Muslim 657 |
| fajr | `before-sunrise-and-before-sunset` | after | Muslim 634 |
| dhuhr | `wudu-forgiven-until-prayer` | before | Bukhari 160, Muslim 227 |
| dhuhr | `purity-half-faith` | before | Muslim 223 |
| dhuhr | `morning-and-evening-to-the-mosque` | before | Bukhari 662, Muslim 669 |
| dhuhr | `straight-rows` | before | Bukhari 723, Muslim 433 |
| dhuhr | `say-as-the-muadhdhin-says` | before | Bukhari 611, Muslim 383 |
| dhuhr | `pray-as-you-saw-me` | before | Bukhari 631 |
| dhuhr | `tasbih-after-prayer` | after | Muslim 597 |
| asr | `wudu-bright-limbs` | before | Bukhari 136, Muslim 246 |
| asr | `no-prayer-without-wudu` | before | Bukhari 135, Muslim 225 |
| asr | `congregation-twenty-seven` | before | Bukhari 645, Muslim 650 |
| asr | `rows-like-the-angels` | before | Muslim 430 |
| asr | `dua-after-the-adhan` | before | Bukhari 614 |
| asr | `five-prayers-like-a-river` | after | Bukhari 528, Muslim 667 |
| asr | `istighfar-after-the-salam` | after | Muslim 591 |
| asr | `two-cool-prayers` | after | Bukhari 574, Muslim 635 |
| asr | `angels-meet-at-fajr-and-asr` | after | Bukhari 555, Muslim 632 |
| asr | `missing-asr-loses-family-and-wealth` | before | Bukhari 552, Muslim 626 |
| maghrib | `wudu-ribat` | before | Muslim 251 |
| maghrib | `prayer-expiates-what-came-before` | before | Muslim 228 |
| maghrib | `farthest-walker-greatest-reward` | before | Bukhari 651, Muslim 662 |
| maghrib | `walk-to-prayer-with-calm` | before | Bukhari 636, Muslim 602 |
| maghrib | `blessings-and-wasila` | before | Muslim 384 |
| maghrib | `five-prayers-expiate` | after | Muslim 233 |
| maghrib | `words-that-do-not-disappoint` | after | Muslim 596 |
| maghrib | `twelve-rakahs-a-house-in-paradise` | after | Muslim 728 |
| isha | `wudu-limbs-sins` | before | Muslim 244 |
| isha | `walk-one-step-lifts-one-step-erases` | before | Muslim 666 |
| isha | `dearest-places-to-allah` | before | Muslim 671 |
| isha | `two-rakahs-on-entering` | before | Bukhari 444, Muslim 714 |
| isha | `best-deed-prayer-on-time` | before | Bukhari 527, Muslim 85 |
| isha | `angels-pray-for-the-sitter` | after | Bukhari 659, Muslim 649 |
| isha | `ten-rakahs-ibn-umar-kept` | after | Bukhari 1180, Muslim 729 |
| isha | `witr-last-of-the-night-prayer` | after | Bukhari 998, Muslim 751 |
| isha | `last-third-of-the-night` | after | Bukhari 1145, Muslim 758 |
| isha | `isha-in-congregation-half-the-night` | before | Muslim 656 |
| jumuah | `friday-bath-and-early-going` | before | Bukhari 881, Muslim 850 |
| jumuah | `friday-wudu-listen-and-be-silent` | before | Muslim 857 |
| jumuah | `friday-hour-of-answer` | after | Muslim 852, Bukhari 935 |
| jumuah | `friday-bath-for-everyone` | before | Bukhari 877, Muslim 844 |
| jumuah | `friday-best-day` | before | Muslim 854 |
| jumuah | `friday-silence-during-the-sermon` | before | Bukhari 934, Muslim 851 |
| jumuah | `friday-purity-perfume-and-quiet` | before | Bukhari 883 |

## Where the notices are

Notices are kept to the prayers whose alert is on, and only when the person has the switch on (prayer settings,
default on) and the Remote Config feature `prayer_hadith` is on. A notice before the prayer is 30 minutes before
the adhan (25, 35, 40, 20 or 45 when another notice is within 8 minutes of that time); a notice after the prayer
is 8 minutes after the time the adhkar reminder takes (16, 24 or 32 when another is near), and no later than 25
minutes before the next adhan. A notice that finds no time that keeps 8 minutes from every other notice is not
made. Ids are `7007000 + day * 5 + prayer` (160 ids). On an iPhone, where 64 notifications are held, at most
5 of the 47 left after the notice to open the app are hadith (`PrayerAlertPlan.within`); the prayer times keep
their place first.

The notice uses its own channel (`prayer_hadith_v2`: a soft tone of its own, no banner on Android, and not
time-sensitive on iOS), so a Focus mode or Do Not Disturb silences it. The app has no quiet-hours setting of its
own (D-186).

## How to change the list

1. Edit `tool/prayer_hadith_spec.json`.
2. Run `python3 -I tool/build_prayer_hadith.py --cache <folder>` with the two editions in `<folder>` (the
   script checks their SHA-256 against the pins). It writes the source, the asset and the checksum in
   `lib/features/prayer_hadith/data/prayer_hadith_source.dart`.
3. `python3 -I tool/build_prayer_hadith.py --check` fails when any of the three is stale.
4. Run the tests in `test/features/prayer_hadith`.
