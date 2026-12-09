# Prayer guide sources and how to change the data

**Status: بانتظار مراجعة عالم شرعي (pending review by a qualified scholar).** The owner must have the
whole guide read and approved by a qualified scholar before it is released. Until then it is a draft.

The prayer guide (`lib/features/prayer_guide`) explains the five prayers, how to pray, the Sunnah prayers,
Witr and Shaf', Tarawih and the night prayer, the two Eids, the funeral prayer, Duha, Istikhara, Tahiyyat
al-Masjid, the times when voluntary prayer is not offered, the prostrations of forgetfulness and of
recitation, and the prayer of the traveller and of the sick. It is driven by one file.

It is the prayer section of the Tools tab (`/tools/prayer`): a search of the guide alone
(`/tools/prayer/search`), a table of the five prayers and Jumu'ah (`/tools/prayer/compare`), and a page per
topic (`/tools/prayer/topic/<id>`). The tab's own search finds its topics too.

## Files

| File | What it is | SHA-256 |
|---|---|---|
| `tool/prayer_guide_spec.json` | The guide as written: sections, topics, text blocks, and for each topic its evidence (Quran surah and ayahs; hadith collection, number, a phrase the hadith must contain, and the two phrases a quote is cut between). Edit this file | not checked |
| `assets/prayer_guide/guide.ar.json` | Built from the spec by `tool/build_prayer_guide.py`. Never edit by hand | `fc3e889a64ca89d3068f2047bb12d9effa94a53e95924cde23b81337ab56ecbf` |

The app refuses the asset when its SHA-256 differs from `PrayerGuideSource.sha256Hex`, and a test fails when
a topic has no evidence, an id is used twice, an ayah does not exist, or an adhkar link is unknown.

## Provenance

- **The explanations were written for the app** from the primary sources each topic cites. They keep to
  matters of broad agreement, or say plainly where the schools of law differ ("عند الجمهور", "عند الحنفية",
  …). They give no personal rulings. Nothing was copied from a book or website.
- **Hadith** are read from the Arabic editions of [fawazahmed0/hadith-api](https://github.com/fawazahmed0/hadith-api)
  (The Unlicense), pinned to commit `df57907` with a SHA-256 per edition (the same pins as the adhkar, in
  `tool/adhkar_spec.json`). For every reference the build checks that the number exists, that the hadith
  contains the phrase it is cited for, and, outside Bukhari and Muslim, that Al-Albani grades it sahih or
  hasan in the data (a missing or weak grading stops the build). The source line ("أخرجه البخاري (1180)،
  ومسلم (729).") and the quoted words, with their tashkeel, come from the edition. Bukhari is numbered as on
  Sunnah.com; Muslim by its printed number (Fuad Abd al-Baqi).
- **Quran** evidence stores only surah and ayah numbers, checked against `assets/quran/quran-data.xml`. The
  app draws the words from the verified Tanzil text.
- **English:** the guide's text is Arabic only. The interface around it (titles, the comparison table's
  headings and values, labels) is localized.

## Every reference cited

| Topic | Quran | Hadith |
|---|---|---|
| five_overview | 4:103; 2:238 | Bukhari 8, Muslim 16; Bukhari 46, Muslim 11; Bukhari 349, Muslim 162; Muslim 335, Bukhari 321; Muslim 627; Bukhari 645, Muslim 650; Bukhari 597, Muslim 684 |
| fajr | 17:78 | Muslim 612; Bukhari 579, Muslim 608; Bukhari 574, Muslim 635; Bukhari 1163, Muslim 724; Muslim 725; Muslim 726 |
| dhuhr | 17:78 | Tirmidhi 149, Abu Dawud 393; Muslim 612; Bukhari 536, Muslim 615; Bukhari 746; Bukhari 776, Muslim 451; Bukhari 1182; Abu Dawud 1269, Tirmidhi 428, Nasa'i 1816 |
| asr | 2:238 | Muslim 627; Tirmidhi 149, Abu Dawud 393; Muslim 612; Bukhari 579, Muslim 608; Bukhari 553; Abu Dawud 1271, Tirmidhi 430; Bukhari 586, Muslim 827 |
| maghrib | — | Tirmidhi 149, Abu Dawud 393; Muslim 612; Bukhari 765, Muslim 463; Bukhari 1180, Muslim 729; Bukhari 1183 |
| isha | — | Muslim 612; Tirmidhi 149, Abu Dawud 393; Bukhari 767, Muslim 464; Bukhari 1180, Muslim 729; Bukhari 624, Muslim 838; Bukhari 998, Muslim 751 |
| jumuah | 62:9–10 | Bukhari 904; Bukhari 928; Abu Dawud 1067; Bukhari 877, Muslim 844; Bukhari 881; Muslim 857; Bukhari 934, Muslim 851; Muslim 875; Muslim 877; Muslim 878; Muslim 881; Bukhari 937, Muslim 882 |
| conditions | 5:6; 7:31; 2:144; 4:103 | Bukhari 135, Muslim 225; Bukhari 1, Muslim 1907; Bukhari 1094 |
| steps | 16:98 | Bukhari 631; Bukhari 757, Muslim 397; Bukhari 735, Muslim 390; Muslim 391; Bukhari 740; Bukhari 744; Bukhari 756, Muslim 394; Bukhari 780, Muslim 410; Bukhari 828; Muslim 772; Bukhari 796, Muslim 409; Bukhari 812, Muslim 490; Ibn Majah 897, Nasa'i 1069, Abu Dawud 874; Bukhari 831, Muslim 402; Bukhari 3370, Muslim 406; Muslim 588; Abu Dawud 996, Tirmidhi 295, Nasa'i 1322 |
| pillars | — | Bukhari 757, Muslim 397; Abu Dawud 61, Tirmidhi 3, Ibn Majah 275; Bukhari 756, Muslim 394; Bukhari 1224, Muslim 570; Bukhari 735, Muslim 390 |
| sahw | — | Bukhari 1229, Muslim 573; Bukhari 1224, Muslim 570; Muslim 571; Bukhari 1226, Muslim 572 |
| tilawa | 96:19 | Bukhari 1075, Muslim 575; Bukhari 1073, Muslim 577; Bukhari 1077 |
| rawatib | — | Muslim 728; Tirmidhi 415; Bukhari 1180, Muslim 729; Bukhari 1182; Bukhari 1163, Muslim 724; Muslim 725; Bukhari 731, Muslim 781 |
| nonconfirmed | — | Abu Dawud 1271, Tirmidhi 430; Bukhari 1183; Bukhari 624, Muslim 838; Abu Dawud 1269, Tirmidhi 428, Nasa'i 1816 |
| tahiyya | — | Bukhari 444, Muslim 714; Muslim 875 |
| duha | — | Bukhari 1981, Muslim 721; Muslim 748; Muslim 719; Muslim 336, Bukhari 357 |
| istikhara | — | Bukhari 1166 |
| forbidden | — | Bukhari 586, Muslim 827; Muslim 831; Bukhari 597, Muslim 684 |
| witr | — | Tirmidhi 453; Bukhari 998, Muslim 751; Muslim 755; Abu Dawud 1422, Nasa'i 1710, Ibn Majah 1190; Bukhari 990, Muslim 749; Abu Dawud 1423, Nasa'i 1730; Nasa'i 1745, Abu Dawud 1425; Abu Dawud 1439, Tirmidhi 470, Nasa'i 1679; Bukhari 1147, Muslim 738 |
| shaf | — | Bukhari 991; Nasa'i 1699; Bukhari 990, Muslim 749; Muslim 736 |
| tarawih | — | Bukhari 37, Muslim 759; Bukhari 2012, Muslim 761; Bukhari 2010; Bukhari 1147, Muslim 738; Bukhari 990, Muslim 749 |
| qiyam | 73:2–4; 32:16; 17:79 | Muslim 1163; Bukhari 1145, Muslim 758; Muslim 768; Bukhari 990, Muslim 749; Bukhari 1147, Muslim 738 |
| eid | 2:185 | Muslim 887; Bukhari 963, Muslim 888; Abu Dawud 1135; Tirmidhi 536, Ibn Majah 1279, Abu Dawud 1151; Muslim 878; Muslim 891; Bukhari 964; Bukhari 953; Bukhari 986; Muslim 890, Bukhari 974 |
| janazah | — | Bukhari 1333, Muslim 951; Bukhari 1335; Bukhari 3370, Muslim 406; Muslim 963; Abu Dawud 3201, Ibn Majah 1498; Abu Dawud 3199, Ibn Majah 1497; Bukhari 1331; Ibn Majah 1503; Bukhari 1325, Muslim 945; Bukhari 1315, Muslim 944 |
| travel | 4:101 | Bukhari 1090, Muslim 685; Bukhari 1081; Bukhari 1111, Muslim 704; Bukhari 1101; Bukhari 999 |
| sick | 2:286; 64:16; 5:6 | Bukhari 1117 |

Links to the adhkar: the steps of the prayer (`hisn_21`, `hisn_25`, `after_prayer`), prostration of
recitation (`hisn_23`), Istikhara (`hisn_28`), the qunut of Witr (`hisn_32`), and the funeral prayer
(`hisn_55`).

## Funeral prayer (janazah), step by step

The topic gives the method in six steps (conditions and the imam's place, four takbirs with Al-Fatiha after
the first, the salawat after the second, the dua for the deceased after the third, a short pause with dua
after the fourth, one taslim), and says it has no ruku', sujud, tashahhud, adhan or iqama. It was added on
the owner's request (2026-12-09) by editing `tool/prayer_guide_spec.json` and rebuilding, like every other
topic; the new evidence was checked by the build: Bukhari 1331 (the imam stands at the middle of a woman)
and Ibn Majah 1503 (Ibn Abi Awfa: four takbirs, then a pause for dua, then the taslim; graded hasan by
Al-Albani in the data). The dua of 'Awf ibn Malik is Muslim 963 and the dua "اللهم اغفر لحيّنا وميّتنا" is
Abu Dawud 3201 / Ibn Majah 1498, both already cited. The man's place (at the head, the majority) and the
words "no adhan, no iqama" are stated without a hadith of their own (as consensus of the schools); the
scholar should confirm them. Still pending scholar review like the rest of the guide.

## What the scholar should check first

- Every statement of what a school holds (in the "notes" and the lines with "عند …"), above all: the
  classification of pillars, obligations and Sunnahs; the place of the prostration of forgetfulness; the
  number of the extra takbirs of Eid; Fatiha and the taslim in the funeral prayer; the ruling on Witr and on
  the Eid prayer; combining for the sick.
- The times of the prayers and the definition of the twilight (الشفق).
- The number of rak'at of Tarawih (the note keeps 11 and 20 side by side and says the matter is wide).
- The word "الشفع" (described as the usage of the Maliki school and of many people).
- Statements made without a hadith of their own: Maghrib and Fajr are not shortened (consensus); the Jumu'ah
  is not obligatory on the traveller (the majority); the meaning of "تراويح".
- That each quoted hadith supports the line it is shown under ("وجه الدلالة").

## Open items

- English text of the guide is not written; only the interface is localized.
- The comparison table's "before Isha" entry is the general "between every adhan and iqama" prayer, not a
  Sunnah of Isha itself; the scholar should confirm showing it there.

## How to change the data

1. Edit `tool/prayer_guide_spec.json`. A hadith reference is `"book:number"` with one `check` phrase per
   reference; `quote` gives the phrases its words are cut between (from the first reference).
2. Run `python3 tool/build_prayer_guide.py --cache <folder with the editions>` (the same folder
   `tool/build_adhkar.py` uses; it downloads the editions once). It writes the asset and the new SHA-256 into
   `lib/features/prayer_guide/data/prayer_guide_source.dart`.
3. Update the SHA-256 in this file and run `flutter test test/features/prayer_guide`.

Check that the asset is current: `python3 tool/build_prayer_guide.py --cache <folder> --check`.
