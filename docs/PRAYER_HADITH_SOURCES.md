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
| `tool/prayer_hadith_spec.json` | The list as chosen: for each hadith its id, book and number, the first and last words of the part quoted, the narrator (and the word of the text that shows it), the prayers it suits, whether it suits before or after the prayer, and the numbers it is checked against in the other Sahih | `56cbc791628e21f1a7ccd250f0ecdf04c5186975753d051bb9904cac45f769c5` |
| `tool/prayer_hadith_source.json` | The records of the editions that are cited, whole and word for word (86 records), with the pinned commit and the SHA-256 of both editions | `1e021ad0b6937a6c2eb074a2854b7707ff580bf55a6712f5fa18e4adb4cde372` |
| `assets/prayer_hadith/prayer_hadith.ar.json` | Built by `tool/build_prayer_hadith.py`. Never edit by hand. Each hadith: id, text (a verbatim cut, with its vowel marks), narrator in Arabic and English, references, the prayers it suits, before or after, and the pool it is read from | `245310c63e0aa2524412e16ee2f90da4f33b23d151e4214eb93d2f243c409880` |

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
  prayer's pool has fewer than 5 hadith (6 for the Friday prayer). All problems are listed before it stops.
- **English:** the hadith are in Arabic only; no licensed English translation of them is in the data. The
  narrator and the source line are in English (`Narrated by Abu Hurayrah · Recorded by al-Bukhari (645)`).
- **The words are not changed.** A hadith that has two sayings (for example Muslim 656: Isha and Fajr in
  congregation) is cut into the saying that suits each prayer; the cut is a run of the record's own words.

## How a hadith is chosen

Only a hadith that urges to pray rotates (D-212): one about a ruling, a manner, the adhan's answer or what is said
after the prayer has `"rotates": false` in the list and is never chosen. It stays in the asset, so a notice already on
a phone still opens it. Each of the others belongs to one pool: the only prayer it names, else the one of the prayers
it suits that has the fewest, so no two prayers share one on a day. `HadithSlot.of(prayer, day)` names the pool (Dhuhr
uses the Friday pool on Fridays). A pool is read in order, one hadith per day, and starts again when it ends, so none
comes twice before the whole pool has: Fajr 7 days, Dhuhr 7, Asr 6, Maghrib 6, Isha 6, the Friday prayer 7 weeks. The day is
counted on the calendar (UTC dates between two days), never as 24 hours, so a change of the clock or summer time moves
nothing. The same day gives the same hadith on every plan and every phone.

## Every hadith, by pool

| Pool | Id | Suits | Source |
|---|---|---|---|
| fajr | `morning-and-evening-to-the-mosque` | before | Bukhari 662, Muslim 669 |
| fajr | `between-the-two-calls` | before | Bukhari 624, Muslim 838 |
| fajr | `fajr-in-congregation-all-the-night` | before | Muslim 656 |
| fajr | `fajr-sunnah-kept-most` | before | Bukhari 1163, Muslim 724 |
| fajr | `fajr-in-the-care-of-allah` | after | Muslim 657 |
| fajr | `before-sunrise-and-before-sunset` | after | Muslim 634 |
| fajr | `blind-man-answer-the-call` | before | Muslim 653 |
| dhuhr | `wudu-forgiven-until-prayer` | before | Bukhari 160, Muslim 227 |
| dhuhr | `prayer-expiates-what-came-before` | before | Muslim 228 |
| dhuhr | `congregation-twenty-seven` | before | Bukhari 645, Muslim 650 |
| dhuhr | `best-deed-prayer-on-time` | before | Bukhari 527, Muslim 85 |
| dhuhr | `dhuhr-hasten-early` | before | Bukhari 615, Muslim 437 |
| dhuhr | `dhuhr-four-before-never-left` | before | Bukhari 1182 |
| dhuhr | `wudu-walk-to-the-obligatory` | before | Muslim 232 |
| asr | `farthest-walker-greatest-reward` | before | Bukhari 651, Muslim 662 |
| asr | `five-prayers-like-a-river` | after | Bukhari 528, Muslim 667 |
| asr | `two-cool-prayers` | after | Bukhari 574, Muslim 635 |
| asr | `angels-meet-at-fajr-and-asr` | after | Bukhari 555, Muslim 632 |
| asr | `missing-asr-loses-family-and-wealth` | before | Bukhari 552, Muslim 626 |
| asr | `asr-left-deeds-lost` | before | Bukhari 553 |
| maghrib | `wudu-ribat` | before | Muslim 251 |
| maghrib | `walk-one-step-lifts-one-step-erases` | before | Muslim 666 |
| maghrib | `dearest-places-to-allah` | before | Muslim 671 |
| maghrib | `five-prayers-expiate` | after | Muslim 233 |
| maghrib | `twelve-rakahs-a-house-in-paradise` | after | Muslim 728 |
| maghrib | `ten-rakahs-ibn-umar-kept` | after | Bukhari 1180, Muslim 729 |
| isha | `wudu-then-mosque-step-by-step` | before | Bukhari 647, Muslim 649 |
| isha | `adhan-and-first-row` | before | Bukhari 615, Muslim 437 |
| isha | `isha-in-congregation-half-the-night` | before | Muslim 656 |
| isha | `fajr-isha-heaviest-on-hypocrites` | before | Bukhari 657, Muslim 651 |
| isha | `isha-and-fajr-even-crawling` | before | Bukhari 615, Muslim 437 |
| isha | `leaving-prayer` | before | Muslim 82 |
| jumuah | `friday-bath-and-early-going` | before | Bukhari 881, Muslim 850 |
| jumuah | `friday-wudu-listen-and-be-silent` | before | Muslim 857 |
| jumuah | `friday-hour-of-answer` | after | Muslim 852, Bukhari 935 |
| jumuah | `friday-bath-for-everyone` | before | Bukhari 877, Muslim 844 |
| jumuah | `friday-best-day` | before | Muslim 854 |
| jumuah | `friday-silence-during-the-sermon` | before | Bukhari 934, Muslim 851 |
| jumuah | `friday-purity-perfume-and-quiet` | before | Bukhari 883 |

## Kept, but never chosen

| Pool | Id | Suits | Source |
|---|---|---|---|
| none | `wudu-sins-leave` | before | Muslim 245 |
| none | `wudu-bright-limbs` | before | Bukhari 136, Muslim 246 |
| none | `wudu-limbs-sins` | before | Muslim 244 |
| none | `wudu-gates-of-paradise` | before | Muslim 234 |
| none | `purity-half-faith` | before | Muslim 223 |
| none | `no-prayer-without-wudu` | before | Bukhari 135, Muslim 225 |
| none | `straight-rows` | before | Bukhari 723, Muslim 433 |
| none | `rows-like-the-angels` | before | Muslim 430 |
| none | `walk-to-prayer-with-calm` | before | Bukhari 636, Muslim 602 |
| none | `two-rakahs-on-entering` | before | Bukhari 444, Muslim 714 |
| none | `say-as-the-muadhdhin-says` | before | Bukhari 611, Muslim 383 |
| none | `dua-after-the-adhan` | before | Bukhari 614 |
| none | `blessings-and-wasila` | before | Muslim 384 |
| none | `nearest-in-prostration` | before | Muslim 482 |
| none | `pray-as-you-saw-me` | before | Bukhari 631 |
| none | `angels-pray-for-the-sitter` | after | Bukhari 659, Muslim 649 |
| none | `waiting-counts-as-prayer` | after | Bukhari 659, Muslim 649 |
| none | `tasbih-after-prayer` | after | Muslim 597 |
| none | `istighfar-after-the-salam` | after | Muslim 591 |
| none | `words-that-do-not-disappoint` | after | Muslim 596 |
| none | `witr-last-of-the-night-prayer` | after | Bukhari 998, Muslim 751 |
| none | `last-third-of-the-night` | after | Bukhari 1145, Muslim 758 |
| none | `two-rakahs-of-fajr-better-than-the-world` | before | Muslim 725 |

## Where they are read

In the notice at a prayer's time, under what it already says, when the prayer's alert is on, the person has the switch
on (prayer settings, default on) and the Remote Config feature `prayer_hadith` is on; a tap on the notice opens that
hadith's page. There is no notice of a hadith's own (`docs/DECISIONS.md` D-198, which replaces D-183's). Where the
adhan plays, the words are in the adhan's own notice.

## How to change the list

1. Edit `tool/prayer_hadith_spec.json`.
2. Run `python3 -I tool/build_prayer_hadith.py --cache <folder>` with the two editions in `<folder>` (the
   script checks their SHA-256 against the pins). It writes the source, the asset and the checksum in
   `lib/features/prayer_hadith/data/prayer_hadith_source.dart`.
3. `python3 -I tool/build_prayer_hadith.py --check` fails when any of the three is stale.
4. Run the tests in `test/features/prayer_hadith`.
