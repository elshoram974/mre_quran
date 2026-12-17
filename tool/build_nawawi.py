#!/usr/bin/env python3
"""Builds assets/arbaeen/nawawi.ar.json: the forty hadith of an-Nawawi.

The text is the Arabic edition `ara-nawawi` of
https://github.com/fawazahmed0/hadith-api (The Unlicense), pinned to the commit
in tool/adhkar_spec.json and to the checksum in tool/nawawi_spec.json. Nothing
religious is typed here. Each hadith is cut into three parts, in the order the
edition gives them, and the three put together are the edition's text again:

* `lead`: who narrated it, up to where the Prophet's words (or the story) begin;
* `spoken`: from the anchor in `starts` to the end of the words;
* `takhrij`: from the first "رواه" or "حديث حسن" after them to the end: who
  collected it and what the author says of it.

An anchor is a few words of the hadith itself, matched without tashkeel or
punctuation. The build stops when an anchor is missing, when a part is empty,
when a hadith has no takhrij, or when the parts do not add up to the text.

Usage:
    python3 tool/build_nawawi.py --cache DIR          # write the file
    python3 tool/build_nawawi.py --cache DIR --check  # fail if stale

DIR holds the downloaded editions (the same folder build_adhkar.py uses). Run
it from the repository root. The new SHA-256 is written into
lib/features/arbaeen/data/arbaeen_source.dart.
"""

import argparse
import hashlib
import json
import re
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent))
from build_adhkar import Editions, fold, folded_with_map  # noqa: E402

ROOT = Path(__file__).resolve().parent.parent
SPEC = ROOT / "tool" / "nawawi_spec.json"
PINS = ROOT / "tool" / "adhkar_spec.json"
OUT = ROOT / "assets" / "arbaeen" / "nawawi.ar.json"
SOURCE = ROOT / "lib" / "features" / "arbaeen" / "data" / "arbaeen_source.dart"

# Where the author's reference to who collected it begins.
TAKHRIJ = re.compile(r"\[?\s*(?:رَوَاهُ|رَوَيْنَاهُ|حَدِيثٌ حَسَنٌ|حديث حسن)")
QUOTES = "\"'“”«»"


def fail(message):
    raise SystemExit(message)


def tidy(text):
    """The edition's line breaks and spacing, nothing else."""
    text = text.replace("<br>", " ").replace("‏", "").replace("‎", "")
    text = re.sub(r"\s+", " ", text)
    text = re.sub(r"\s+([.،؛:!؟\]])", r"\1", text)
    return text.strip()


def split(number, text, start):
    letters, index = folded_with_map(text)
    at = letters.find(fold(start))
    if at < 0:
        fail(f"hadith {number}: anchor not found: {start!r}")
    cut = index[at]
    # A quotation mark that opens the words belongs to them.
    before = cut
    while before > 0 and text[before - 1] == " ":
        before -= 1
    if before > 0 and text[before - 1] in QUOTES:
        cut = before - 1
    marker = TAKHRIJ.search(text, cut)
    if marker is None:
        fail(f"hadith {number}: no takhrij after the words")
    lead = text[:cut].strip()
    spoken = re.sub(r"^([{q}])\s+".format(q=QUOTES), r"\1", text[cut : marker.start()].strip())
    takhrij = text[marker.start() :].strip()
    if not lead.startswith("عَنْ"):
        fail(f"hadith {number}: it does not begin with its narrator")
    if len(fold(spoken)) < 10 or len(fold(takhrij)) < 6:
        fail(f"hadith {number}: a part is empty")
    if fold(lead + spoken + takhrij) != fold(text):
        fail(f"hadith {number}: the parts are not the text")
    return {"number": number, "lead": lead, "spoken": spoken, "takhrij": takhrij}


def build(cache):
    spec = json.loads(SPEC.read_text(encoding="utf-8"))
    pins = json.loads(PINS.read_text(encoding="utf-8"))
    editions = Editions(
        cache,
        {
            "hadithApiRef": pins["hadithApiRef"],
            "editionSha256": {spec["edition"]: spec["sha256"]},
        },
    )
    hadiths = []
    for number in range(1, spec["count"] + 1):
        start = spec["starts"].get(str(number))
        if start is None:
            fail(f"hadith {number}: no anchor in the spec")
        found = editions.hadith({"edition": spec["edition"], "number": str(number)})
        hadiths.append(split(number, tidy(found["text"]), start))
    if len(editions.get(spec["edition"])) // 2 < spec["count"]:
        fail("the edition has fewer hadith than the spec says")
    book = {"schema": 1, "language": "ar", "hadiths": hadiths}
    return json.dumps(book, ensure_ascii=False, indent=1) + "\n"


def update_source(digest):
    """Records the new checksum where the app checks it."""
    text = SOURCE.read_text(encoding="utf-8")
    updated = re.sub(
        r"(static const String sha256Hex =\s*')[0-9a-f]{64}(')",
        lambda match: match.group(1) + digest + match.group(2),
        text,
    )
    if updated != text:
        SOURCE.write_text(updated, encoding="utf-8")
        print(f"updated the checksum in {SOURCE.name}")


def main():
    parser = argparse.ArgumentParser()
    parser.add_argument("--cache", required=True)
    parser.add_argument("--check", action="store_true")
    args = parser.parse_args()
    built = build(args.cache)
    if args.check:
        if not OUT.exists() or OUT.read_text(encoding="utf-8") != built:
            fail(f"{OUT} is out of date")
        print("up to date")
        return
    OUT.parent.mkdir(parents=True, exist_ok=True)
    OUT.write_text(built, encoding="utf-8")
    digest = hashlib.sha256(built.encode()).hexdigest()
    print(f"wrote {OUT} ({len(json.loads(built)['hadiths'])} hadith)")
    print("sha256", digest)
    if SOURCE.exists():
        update_source(digest)


if __name__ == "__main__":
    main()
