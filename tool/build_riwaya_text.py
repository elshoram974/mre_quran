#!/usr/bin/env python3
"""Builds assets/quran/riwayat/<edition>.txt from the King Fahd Complex's
data file of that reading.

The source is the KFGQPC developer data ("Unicode Uthmanic Font (<reading>
Narration)", version 2, https://qurancomplex.gov.sa/quran-dev/), from the
Complex's own zip, whose md5 matches the one the Complex publishes (see
docs/QURAN_SOURCES.md, section 15). Each ayah's text is kept byte for byte.
The only change is the layout: one ayah per line,

  surah|ayah|page|text|mark

where `mark` is the ayah's number as the source writes it at the end of
`aya_text`: one glyph of the reading's font (U+FC00 for ayah 1, U+FC01 for
ayah 2, and so on), as in the Hafs file. The source puts a no-break space
before it, except in Warsh 16:123 (none). Shu'bah 2:286 writes its number
in Arabic-Indic digits instead. Both are kept as written.
`page` is the source's first page of the ayah.

The data file has no basmala line. The first line of the output is the
basmala that opens the surahs in this reading, `basmala|<text>`, taken
verbatim from the Complex's own document of the whole Quran in the same zip
(`uthmanic_<reading>_v<N>.docx`): the line it sets above every surah but
At-Tawbah, which is the same in all but two of them (those two carry a
shadda on the first letter, where the basmala joins the surah before).

Usage:
  python3 tool/build_riwaya_text.py <edition> <source json> <source docx>
e.g. python3 tool/build_riwaya_text.py warsh-kfqc warshData_v2-1.json \
       uthmanic_warsh_v21.docx
"""
import collections
import hashlib
import json
import re
import sys
import zipfile
from pathlib import Path

NBSP = " "


def basmala_of(docx: Path) -> str:
    """The basmala line the Complex's document sets above the surahs."""
    xml = zipfile.ZipFile(docx).read("word/document.xml").decode("utf-8")
    paragraphs = [
        "".join(re.findall(r"<w:t[^>]*>([^<]*)</w:t>", p)).strip()
        for p in re.findall(r"<w:p[ >].*?</w:p>", xml, flags=re.S)
    ]
    # A basmala line: four words, the first the letter ba with sin and mim.
    lines = collections.Counter(
        p for p in paragraphs if p.startswith("ب") and len(p.split()) == 4
    )
    (line, count), = lines.most_common(1)
    if count < 100:
        sys.exit(f"{docx}: no basmala line found ({count} at most)")
    return line


def main() -> None:
    edition, source, docx = sys.argv[1], Path(sys.argv[2]), Path(sys.argv[3])
    rows = json.loads(source.read_text(encoding="utf-8"))
    lines = [f"basmala|{basmala_of(docx)}"]
    for row in rows:
        text = row["aya_text"].rstrip()
        number = row["aya_no"]
        if ord(text[-1]) == 0xFC00 + number - 1:
            body, mark = text[:-1], text[-1]
            body = body.removesuffix(NBSP)
        else:
            body, _, mark = text.rpartition(NBSP)
            if not mark or not all("٠" <= c <= "٩" for c in mark):
                sys.exit(f"{row['sura_no']}:{number} has no number")
        if not body or "|" in text or "\n" in text:
            sys.exit(f"{row['sura_no']}:{number} holds a separator")
        page = int(str(row["page"]).split("-")[0].split("–")[0])
        lines.append(f"{row['sura_no']}|{number}|{page}|{body}|{mark}")
    out = Path(f"assets/quran/riwayat/{edition.replace('-', '_')}.txt")
    out.parent.mkdir(parents=True, exist_ok=True)
    data = ("\n".join(lines) + "\n").encode("utf-8")
    out.write_bytes(data)
    print(f"{out}: {len(lines) - 1} ayahs, basmala {lines[0][8:]!r}")
    print(f"  source sha256 {hashlib.sha256(source.read_bytes()).hexdigest()}")
    print(f"  docx sha256 {hashlib.sha256(docx.read_bytes()).hexdigest()}")
    print(f"  output sha256 {hashlib.sha256(data).hexdigest()}")


if __name__ == "__main__":
    main()
