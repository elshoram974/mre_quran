#!/usr/bin/env python3
"""Builds the hadith the prayer reminders show.

The words are read from the Arabic editions `ara-bukhari` and `ara-muslim` of
https://github.com/fawazahmed0/hadith-api (The Unlicense), pinned to the commit
and the checksums in tool/adhkar_spec.json. Nothing religious is typed: the
curated list (tool/prayer_hadith_spec.json) names a hadith by its collection
and number, and the two phrases between which its words are cut.

Two files come out of it:

* tool/prayer_hadith_source.json: the source. The cited hadith as the edition
  holds them, whole and untouched, one record for each. A test reads it, and
  each entry's words must stand inside its record.
* assets/prayer_hadith/prayer_hadith.ar.json: what the app reads. For each
  entry its words (the cut of its record, with tashkeel), the narrator, the
  references, the prayers it suits and when.

The build stops when a number does not exist, when an anchor or the phrase of
another collection is not in the hadith, when the narrator's name is not in its
text, when an id is used twice, or when a prayer is left with too few hadith.

Usage:
    python3 tool/build_prayer_hadith.py --cache DIR          # read the editions, write both files
    python3 tool/build_prayer_hadith.py                      # write the asset from the source
    python3 tool/build_prayer_hadith.py [--cache DIR] --check  # fail if a file is stale

DIR holds the downloaded editions (the folder build_adhkar.py uses). Run it
from the repository root. The new SHA-256 of the asset is written into
lib/features/prayer_hadith/data/prayer_hadith_source.dart.
"""

import argparse
import hashlib
import json
import re
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent))
from build_adhkar import Editions, fold, slice_text  # noqa: E402
from build_prayer_guide import Hadith, tidy  # noqa: E402

ROOT = Path(__file__).resolve().parent.parent
SPEC = ROOT / "tool" / "prayer_hadith_spec.json"
PINS = ROOT / "tool" / "adhkar_spec.json"
SOURCE_FILE = ROOT / "tool" / "prayer_hadith_source.json"
OUT = ROOT / "assets" / "prayer_hadith" / "prayer_hadith.ar.json"
DART = ROOT / "lib" / "features" / "prayer_hadith" / "data" / "prayer_hadith_source.dart"

BOOKS = ("bukhari", "muslim")
PRAYERS = ("fajr", "dhuhr", "asr", "maghrib", "isha")
MOMENTS = ("before", "after")
OCCASIONS = ("adhan", "before", "after", "none")
# Fewest hadith a prayer must have to itself. Only those that urge to pray
# rotate (D-212), so a round is shorter than a week for some.
MIN_POOL = 5
MIN_FRIDAY = 3
# Fewest for the reminders before and after a prayer: five a day, no two alike.
MIN_AROUND = 5


PROBLEMS = []


def fail(message):
    raise SystemExit(message)


def problem(message):
    """Notes a fault and goes on, so one run shows them all."""
    PROBLEMS.append(message)


def stop_on_problems():
    if PROBLEMS:
        fail("\n".join(PROBLEMS))


def references(entry):
    yield entry["book"], entry["number"], entry["from"]
    for other in entry.get("also", []):
        yield other["book"], other["number"], other["check"]


def read_source(spec, editions):
    """The cited hadith as the editions hold them, one record for each."""
    wanted = {}
    for entry in spec["entries"]:
        for book, number, phrase in references(entry):
            if book not in BOOKS:
                fail(f"{entry['id']}: unknown collection {book!r}")
            wanted.setdefault((book, number), []).append((entry["id"], phrase))
    records = []
    for (book, number), phrases in sorted(wanted.items()):
        hadith = Hadith(editions, f"{book}:{number}")
        # A printed number of Muslim holds several wordings: each phrase is
        # read from the first that has it, and a wording is kept once.
        kept = []
        for who, phrase in phrases:
            found = hadith.containing(phrase)
            if found is None:
                problem(f"{who}: {phrase!r} is not in {book} {number}")
            elif found["text"] not in kept:
                kept.append(found["text"])
        records.extend({"book": book, "number": number, "text": text} for text in kept)
    stop_on_problems()
    pins = json.loads(PINS.read_text(encoding="utf-8"))
    return {
        "schema": 1,
        "from": "https://github.com/fawazahmed0/hadith-api",
        "ref": pins["hadithApiRef"],
        "editions": {name: pins["editionSha256"][name] for name in ("ara-bukhari", "ara-muslim")},
        "records": records,
    }


def assigned(entries):
    """The pool each entry is shown from. In the adhan's notice: the only
    prayer it names; else, of the several it suits, the one with the fewest so
    far, so the pools do not overlap and no hadith comes twice on one day.
    Before and after a prayer the five share one round, so there is no pool
    but Friday's own, and Isha's own after it."""
    out = {entry["id"]: None for entry in entries}
    sizes = dict.fromkeys(PRAYERS, 0)
    several = []
    for entry in entries:
        prayers = entry["prayers"]
        if entry["at"] != "adhan":
            if entry["at"] != "none" and prayers in (["jumuah"], ["isha"]):
                out[entry["id"]] = prayers[0]
            continue
        names = list(PRAYERS) if prayers == ["all"] else prayers
        if prayers == ["jumuah"]:
            out[entry["id"]] = "jumuah"
        elif len(names) == 1:
            out[entry["id"]] = names[0]
            sizes[names[0]] += 1
        else:
            several.append((entry["id"], names))
    # The choosiest first, so those that suit anything even out the rest.
    for ident, names in sorted(several, key=lambda pair: len(pair[1])):
        name = min(names, key=sizes.__getitem__)
        out[ident] = name
        sizes[name] += 1
    return out


def build_entries(spec, source):
    def find(book, number, phrase):
        """The wording of the record that holds [phrase], or None."""
        for record in source["records"]:
            if (record["book"], record["number"]) == (book, number) and fold(phrase) in fold(record["text"]):
                return record["text"]
        return None

    ids = set()
    entries = []
    for item in spec["entries"]:
        ident = item["id"]
        if ident in ids or not re.fullmatch(r"[a-z0-9]+(-[a-z0-9]+)*", ident):
            problem(f"{ident}: not a unique kebab-case id")
            continue
        ids.add(ident)
        prayers = item["prayers"]
        if prayers not in (["all"], ["jumuah"]) and not (
            prayers and len(set(prayers)) == len(prayers) and set(prayers) <= set(PRAYERS)
        ):
            problem(f"{ident}: bad prayers {prayers}")
            continue
        if item.get("at", "adhan") not in OCCASIONS:
            problem(f"{ident}: bad occasion {item['at']!r}")
            continue
        if item["when"] not in MOMENTS:
            problem(f"{ident}: bad moment {item['when']!r}")
            continue
        text = find(item["book"], item["number"], item["from"])
        if text is None:
            problem(f"{ident}: its record is not in the source")
            continue
        try:
            words = tidy(slice_text(text, item["from"], item["to"]))
        except SystemExit as error:
            problem(f"{ident}: {error}")
            continue
        if not 20 <= len(fold(words)) <= 400:
            problem(f"{ident}: its words are {len(fold(words))} letters")
        narrator = item["narrator"]
        if fold(narrator["seen"]) not in fold(text):
            problem(f"{ident}: {narrator['seen']!r} is not in the text of {item['book']} {item['number']}")
        refs = [{"book": item["book"], "number": item["number"]}]
        for other in item.get("also", []):
            if find(other["book"], other["number"], other["check"]) is None:
                problem(f"{ident}: {other['check']!r} is not in {other['book']} {other['number']}")
                continue
            refs.append({"book": other["book"], "number": other["number"]})
        entries.append(
            {
                "id": ident,
                "text": words,
                "narrator": {"ar": narrator["ar"], "en": narrator["en"]},
                "refs": refs,
                "prayers": prayers,
                "when": item["when"],
                "at": item.get("at", "adhan"),
                "slot": None,
            }
        )
    stop_on_problems()
    slots = assigned(entries)
    pools = {}
    for entry in entries:
        entry["slot"] = slots[entry["id"]]
        if entry["at"] == "none":
            entry["at"] = None
            continue
        pool = (entry["at"], entry["slot"])
        pools[pool] = pools.get(pool, 0) + 1
    for occasion, slot, least in [
        *(("adhan", prayer, MIN_POOL) for prayer in PRAYERS),
        ("adhan", "jumuah", MIN_FRIDAY),
        ("before", "jumuah", MIN_FRIDAY),
        ("before", None, MIN_AROUND),
        ("after", None, MIN_AROUND),
    ]:
        if pools.get((occasion, slot), 0) < least:
            fail(f"{occasion} {slot or ''} has {pools.get((occasion, slot), 0)} hadith, fewer than {least}")
    print("hadith in each pool:", pools, file=sys.stderr)
    return entries


def dump(value):
    return json.dumps(value, ensure_ascii=False, indent=1) + "\n"


def update_source(digest):
    """Records the new checksum where the app checks it."""
    text = DART.read_text(encoding="utf-8")
    updated = re.sub(
        r"(static const String sha256Hex =\s*')[0-9a-f]{64}(')",
        lambda match: match.group(1) + digest + match.group(2),
        text,
    )
    if updated != text:
        DART.write_text(updated, encoding="utf-8")
        print(f"updated the checksum in {DART.name}")


def main():
    parser = argparse.ArgumentParser()
    parser.add_argument("--cache")
    parser.add_argument("--check", action="store_true")
    args = parser.parse_args()
    spec = json.loads(SPEC.read_text(encoding="utf-8"))
    source_text = SOURCE_FILE.read_text(encoding="utf-8") if SOURCE_FILE.exists() else None
    if args.cache:
        pins = json.loads(PINS.read_text(encoding="utf-8"))
        editions = Editions(args.cache, pins)
        source_text = dump(read_source(spec, editions))
    elif source_text is None:
        fail("no source file: give --cache with the editions")
    source = json.loads(source_text)
    built = dump({"schema": 1, "hadiths": build_entries(spec, source)})
    if args.check:
        stale = [
            str(path)
            for path, text in ((SOURCE_FILE, source_text), (OUT, built))
            if not path.exists() or path.read_text(encoding="utf-8") != text
        ]
        if stale:
            fail(f"out of date: {', '.join(stale)}")
        print("up to date")
        return
    SOURCE_FILE.write_text(source_text, encoding="utf-8")
    OUT.parent.mkdir(parents=True, exist_ok=True)
    OUT.write_text(built, encoding="utf-8")
    print(f"wrote {SOURCE_FILE.name} ({len(source['records'])} records) and {OUT.name} ({len(json.loads(built)['hadiths'])} hadith)")
    print("source sha256", hashlib.sha256(source_text.encode()).hexdigest())
    print("sha256", hashlib.sha256(built.encode()).hexdigest())
    if DART.exists():
        update_source(hashlib.sha256(built.encode()).hexdigest())


if __name__ == "__main__":
    main()
