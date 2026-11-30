#!/usr/bin/env python3
"""Builds assets/prayer_guide/guide.ar.json from tool/prayer_guide_spec.json.

The explanations in the spec were written for the app from the sources each
topic cites (see docs/PRAYER_GUIDE_SOURCES.md). The evidence is not typed:

* a hadith is cited by collection and number. The build reads it from the
  Arabic editions of https://github.com/fawazahmed0/hadith-api (The Unlicense),
  pinned to the commit and checksums in tool/adhkar_spec.json, and stops when a
  number does not exist, when the hadith does not contain the phrase it is
  cited for, or when Al-Albani grades it weak (books other than Bukhari and
  Muslim must carry his grading);
* the words quoted from a hadith are cut out of its own text, with its
  tashkeel, between two anchor phrases;
* a Quran reference stores only a surah and ayah range, checked against
  assets/quran/quran-data.xml. The app draws the words from the verified
  Tanzil text.

Usage:
    python3 tool/build_prayer_guide.py --cache DIR          # write the file
    python3 tool/build_prayer_guide.py --cache DIR --check  # fail if stale

DIR holds the downloaded editions (the same folder build_adhkar.py uses). Run
it from the repository root. The new SHA-256 is written into
lib/features/prayer_guide/data/prayer_guide_source.dart.
"""

import argparse
import hashlib
import json
import re
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent))
from build_adhkar import (  # noqa: E402
    COLLECTIONS,
    GRADES,
    Editions,
    fold,
    slice_text,
    whole_number,
)

ROOT = Path(__file__).resolve().parent.parent
SPEC = ROOT / "tool" / "prayer_guide_spec.json"
PINS = ROOT / "tool" / "adhkar_spec.json"
OUT = ROOT / "assets" / "prayer_guide" / "guide.ar.json"
SOURCE = ROOT / "lib" / "features" / "prayer_guide" / "data" / "prayer_guide_source.dart"
QURAN_DATA = ROOT / "assets" / "quran" / "quran-data.xml"
ADHKAR = ROOT / "assets" / "adhkar"

ICONS = {"mosque", "steps", "sunnah", "night", "eid", "special"}
PRAYERS = {"fajr", "dhuhr", "asr", "maghrib", "isha", "jumuah"}
RECITATIONS = {"aloud", "silent", "aloudFirstTwo"}
KINDS = {"confirmed", "optional"}
SAHIHAYN = {"bukhari", "muslim"}


def fail(message):
    raise SystemExit(f"prayer guide: {message}")


def ayah_counts():
    text = QURAN_DATA.read_text(encoding="utf-8")
    counts = {}
    for match in re.finditer(r'<sura index="(\d+)" ayas="(\d+)"', text):
        counts[int(match.group(1))] = int(match.group(2))
    if len(counts) != 114:
        fail("could not read the ayah counts")
    return counts


def adhkar_ids():
    ids = set()
    for path in ADHKAR.glob("*manifest.json"):
        for collection in json.loads(path.read_text(encoding="utf-8")).get("collections", []):
            ids.add(collection["id"])
    return ids


class Hadith:
    """Every narration of one cited number, as the edition splits it."""

    def __init__(self, editions, ref):
        book, _, number = ref.partition(":")
        if book not in {name for name in COLLECTIONS} or not number.isdigit():
            fail(f"bad reference {ref!r}")
        self.book = book
        self.number = int(number)
        edition = f"ara-{book}"
        key = "arabicnumber" if book == "muslim" else "hadithnumber"
        by_number = editions.get(edition)
        self.variants = [
            hadith
            for (kind, value), hadith in by_number.items()
            if kind == key and whole_number(value) == number
        ]
        if not self.variants:
            fail(f"{ref} does not exist")

    def containing(self, phrase):
        folded = fold(phrase)
        for hadith in self.variants:
            if folded in fold(hadith["text"]):
                return hadith
        return None


def tidy(text):
    """Drops the quotation marks the editions put around sayings inside a
    quote; the words and their tashkeel are untouched."""
    text = re.sub(r'\s*"\s*', " ", text)
    text = re.sub(r"\s+([.،؛:])", r"\1", text)
    return re.sub(r"\s+", " ", text).strip()


def grading_of(hadith, ref):
    for grade in hadith.get("grades", []):
        if grade.get("name") == "Al-Albani":
            if grade["grade"] not in GRADES:
                fail(f"{ref} is graded {grade['grade']!r} by Al-Albani")
            return GRADES[grade["grade"]]
    return None


def hadith_evidence(editions, item, where):
    refs = item["hadith"]
    checks = item.get("check", [])
    if not refs or len(checks) != len(refs):
        fail(f"{where}: every reference needs a phrase to check")
    numbers = {}
    gradings = []
    out_refs = []
    first = None
    for ref, phrase in zip(refs, checks):
        hadith = Hadith(editions, ref)
        found = hadith.containing(phrase)
        if found is None:
            fail(f"{where}: {phrase!r} is not in {ref}")
        if first is None:
            first = hadith
        name = COLLECTIONS[hadith.book]
        numbers.setdefault(name, []).append(hadith.number)
        out_refs.append({"book": hadith.book, "number": hadith.number})
        if hadith.book not in SAHIHAYN:
            grade = grading_of(found, ref)
            if grade is None:
                fail(f"{ref} has no grading by Al-Albani")
            gradings.append((name, grade))
    parts = [
        f"{name} ({'، '.join(str(n) for n in sorted(set(values)))})"
        for name, values in numbers.items()
    ]
    line = "أخرجه " + "، و".join(parts) + "."
    if gradings:
        by_grade = {}
        for name, grade in gradings:
            by_grade.setdefault(grade, []).append(name)
        if len(by_grade) == 1:
            line += f" قال الألباني: {gradings[0][1]}."
        else:
            line += " قال الألباني: " + "، ".join(
                f"{grade} ({'، '.join(names)})" for grade, names in by_grade.items()
            ) + "."
    out = {"type": "hadith", "source": line, "refs": out_refs, "about": item["about"]}
    if "quote" in item:
        start, end = item["quote"]
        for hadith in first.variants:
            letters = fold(hadith["text"])
            at = letters.find(fold(start))
            if at >= 0 and letters.find(fold(end), at) >= 0:
                out["text"] = tidy(slice_text(hadith["text"], start, end))
                break
        else:
            fail(f"{where}: quote {start!r} … {end!r} is not in {refs[0]}")
    return out


def quran_evidence(item, counts, where):
    surah, start, end = item["quran"]
    if surah not in counts or not 1 <= start <= end <= counts[surah]:
        fail(f"{where}: no ayahs {surah}:{start}-{end}")
    return {"type": "quran", "surah": surah, "from": start, "to": end, "about": item["about"]}


def block(item, where):
    if "p" in item:
        return {"type": "paragraph", "text": item["p"]}
    if "h" in item:
        return {"type": "heading", "text": item["h"]}
    if "note" in item:
        return {"type": "note", "text": item["note"]}
    if "steps" in item:
        return {"type": "steps", "items": item["steps"]}
    if "list" in item:
        return {"type": "bullets", "items": item["list"]}
    if "facts" in item:
        return {"type": "facts", "items": [{"label": label, "value": value} for label, value in item["facts"]]}
    fail(f"{where}: unknown block {item!r}")


def sunnah(cell, where):
    for entry in cell:
        if entry["kind"] not in KINDS or not entry["counts"]:
            fail(f"comparison {where}: bad sunnah {entry!r}")
    return cell


def build(cache):
    spec = json.loads(SPEC.read_text(encoding="utf-8"))
    pins = json.loads(PINS.read_text(encoding="utf-8"))
    editions = Editions(cache, pins)
    counts = ayah_counts()
    known_adhkar = adhkar_ids()
    ids = set()
    sections = []
    for section in spec["sections"]:
        if section["icon"] not in ICONS:
            fail(f"{section['id']}: unknown icon")
        topics = []
        for topic in section["topics"]:
            where = topic["id"]
            for key in ("title", "summary"):
                if not topic.get(key, "").strip():
                    fail(f"{where}: no {key}")
            if not topic["blocks"]:
                fail(f"{where}: no text")
            if not topic["evidence"]:
                fail(f"{where}: no evidence")
            evidence = [
                quran_evidence(item, counts, where) if "quran" in item else hadith_evidence(editions, item, where)
                for item in topic["evidence"]
            ]
            for link in topic.get("adhkar", []):
                if link not in known_adhkar:
                    fail(f"{where}: no adhkar collection {link!r}")
            out = {
                "id": topic["id"],
                "title": topic["title"],
                "summary": topic["summary"],
                "blocks": [block(item, where) for item in topic["blocks"]],
                "evidence": evidence,
            }
            if topic.get("adhkar"):
                out["adhkar"] = topic["adhkar"]
            topics.append(out)
        sections.append({
            "id": section["id"],
            "icon": section["icon"],
            "title": section["title"],
            "summary": section["summary"],
            "topics": topics,
        })
    every = [section["id"] for section in sections] + [
        topic["id"] for section in sections for topic in section["topics"]
    ]
    if len(set(every)) != len(every):
        fail("an id is used twice")
    topic_ids = {topic["id"] for section in sections for topic in section["topics"]}
    rows = []
    for row in spec["comparison"]["rows"]:
        if row["prayer"] not in PRAYERS or row["recitation"] not in RECITATIONS:
            fail(f"comparison: bad row {row['prayer']!r}")
        if row["topic"] not in topic_ids:
            fail(f"comparison: no topic {row['topic']!r}")
        rows.append({
            "prayer": row["prayer"],
            "topic": row["topic"],
            "rakat": row["rakat"],
            "recitation": row["recitation"],
            "before": sunnah(row["before"], row["prayer"]),
            "after": sunnah(row["after"], row["prayer"]),
        })
    guide = {
        "schema": 1,
        "language": "ar",
        "sections": sections,
        "comparison": {"rows": rows, "notes": spec["comparison"]["notes"]},
    }
    return json.dumps(guide, ensure_ascii=False, indent=1) + "\n"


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
    guide = json.loads(built)
    topics = sum(len(section["topics"]) for section in guide["sections"])
    evidence = sum(len(t["evidence"]) for s in guide["sections"] for t in s["topics"])
    print(f"wrote {OUT} ({len(guide['sections'])} sections, {topics} topics, {evidence} references)")
    print("sha256", digest)
    if SOURCE.exists():
        update_source(digest)


if __name__ == "__main__":
    main()
