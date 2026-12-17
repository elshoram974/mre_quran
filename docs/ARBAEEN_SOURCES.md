# The forty hadith of an-Nawawi: source and how to change the data

The page (`lib/features/arbaeen`) is under the Tools tab (`/tools/arbaeen`, one page per hadith at
`/tools/arbaeen/<number>`). It is turned on by `arbaeen` in `enabled_features`
(`docs/REMOTE_CONFIG_KEYS.md`) and found by the tab's search.

## Files

| File | What it is | SHA-256 |
|---|---|---|
| `tool/nawawi_spec.json` | The edition's name and checksum, and for each hadith the few words where its saying begins | not checked |
| `assets/arbaeen/nawawi.ar.json` | Built by `tool/build_nawawi.py`. Never edit by hand | `34a049c04450e494921fbc0d2803a4cda86a2d96300e41e2cd6322168bade797` |

The app refuses the asset when its SHA-256 differs from `ArbaeenSource.sha256Hex`.

## Provenance

- **The text** is the Arabic edition `ara-nawawi` ("Forty Hadith of an-Nawawi", 42 hadith) of
  [fawazahmed0/hadith-api](https://github.com/fawazahmed0/hadith-api) (The Unlicense), at the commit pinned in
  `tool/adhkar_spec.json` (`df57907`), with SHA-256
  `91f559b90422005b768bb449426d87d2e6fabbb43ac3a31e5c24c50ca77465e6` (`tool/nawawi_spec.json`). The edition is
  the text of the book as the project holds it; it has no grading and no explanation.
- **Nothing religious is typed.** The build cuts each hadith in three, in the order of the edition: `lead` (who
  narrated it), `spoken` (the saying, or the story) and `takhrij` (who collected it, and what an-Nawawi says of it).
  It cuts `spoken` at the anchor in the spec, a few words of the hadith itself, matched without tashkeel; it cuts
  `takhrij` at the first "رواه" or "حديث حسن" after. It stops when an anchor is missing, a part is empty, or the
  three parts are not the edition's text again. The only changes to the text are the line breaks and the spaces
  before a stop.
- **What it holds that is more than the saying.** Some hadith carry, after the first reference, a second wording or
  a second hadith (19, 27, 32); it is in the `takhrij`, which the page shows under its own heading, and is not cut.
- **Not in the app:** a translation, an explanation (sharh), or a grading. They would each need a source, a licence
  and a checksum first (`AGENTS.md`).
- **Shown in the licences page** (`creditsArbaeen`).

## What the page does

A hadith of the day (one a calendar day, round the book); a button that goes on from the hadith read last; a search
through the narrator and the words, without tashkeel; every hadith in order, each marked once it is learnt; one page
per hadith, swiped or stepped to the next; copy and share (the book's name and the number above the text); a mark for
"learnt"; and a test, where the saying is cut into parts (at each stop, a part of one word going with the next, a part
of more than nine words cut in two) that hide until touched. What is learnt and where the person stopped are kept on
the phone only (`arbaeen.memorised`, `arbaeen.last`).

## Rebuild

`python3 tool/build_nawawi.py --cache <folder with the editions>`; check with `--check`. The new SHA-256 is written
into `lib/features/arbaeen/data/arbaeen_source.dart` and must be written above.
