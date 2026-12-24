#!/usr/bin/env python3
"""Builds the bundled recording lengths (D-229) from the audio audit's results.

    python3 tool/build_audio_durations.py ../audio_audit/results

Reads `<reciter id>.json.gz` for each finished reciter and writes
`assets/recitation/durations/<id>.bin` (the format is described in
`lib/features/recitation/data/duration_table.dart`) and the checksums in
`lib/features/recitation/data/duration_tables.dart`. A reciter whose results
are not complete gets no table and is estimated by the app.
"""

from __future__ import annotations

import gzip
import hashlib
import json
import pathlib
import re
import struct
import sys

APP = pathlib.Path(__file__).resolve().parent.parent
FEATURE = APP / "lib/features/recitation/data"
ASSETS = APP / "assets/recitation/durations"
AYAH_UNIT_MS = 20


def surah_starts() -> list[int]:
    """How many ayahs come before each surah, as the app counts them."""
    source = (FEATURE / "ayah_clip_url.dart").read_text()
    block = source[source.index("_surahStarts = <int>["):]
    block = block[: block.index("];")]
    starts = [int(n) for n in re.findall(r"^\s*(\d+),", block, re.M)]
    assert len(starts) == 114
    return starts


def table(result: dict, starts: list[int]) -> bytes | None:
    """The table of one reciter's results, None when they are not complete."""
    if "boundaries" in result.get("1", {}):
        lengths = [result.get(str(s), {}).get("ms") for s in range(1, 115)]
        if None in lengths:
            return None
        return struct.pack("<114I", *lengths)
    counts = [b - a for a, b in zip(starts, starts[1:] + [6236])]
    units = []
    for surah, count in enumerate(counts, start=1):
        for ayah in range(1, count + 1):
            entry = result.get(f"{surah}:{ayah}")
            if entry is None:
                return None
            value = round(entry.get("ms", 0) / AYAH_UNIT_MS)
            if value > 0xFFFF:
                # Far longer than any ayah: the host's file is wrong.
                print(f"{surah}:{ayah} is too long for the table, left unknown")
                value = 0
            units.append(value)
    return struct.pack("<6236H", *units)


def main() -> None:
    results = pathlib.Path(sys.argv[1])
    catalogue = (FEATURE / "reciters_catalogue.dart").read_text()
    known = set(re.findall(r"id: '([^']+)'", catalogue))
    starts = surah_starts()
    ASSETS.mkdir(parents=True, exist_ok=True)
    checksums = {}
    for path in sorted(results.glob("*.json.gz")):
        reciter = path.name.removesuffix(".json.gz")
        if reciter not in known:
            continue
        with gzip.open(path, "rt") as file:
            data = table(json.load(file), starts)
        if data is None:
            print(f"{reciter}: incomplete, left out")
            continue
        (ASSETS / f"{reciter}.bin").write_bytes(data)
        checksums[reciter] = hashlib.sha256(data).hexdigest()
    for stale in ASSETS.glob("*.bin"):
        if stale.stem not in checksums:
            stale.unlink()
    entries = ""
    for name, digest in checksums.items():
        entry = f"  '{name}': '{digest}',"
        # Laid out as `dart format` would.
        if len(entry) > 80:
            entry = f"  '{name}':\n      '{digest}',"
        entries += entry + "\n"
    (FEATURE / "duration_tables.dart").write_text(
        "// Written by tool/build_audio_durations.py; do not edit.\n\n"
        "/// The SHA-256 of each bundled table of recording lengths, by reciter\n"
        "/// id (D-229).\n"
        "const Map<String, String> durationTableSha256 = <String, String>{\n"
        f"{entries}}};\n"
    )
    size = sum(f.stat().st_size for f in ASSETS.glob("*.bin"))
    print(f"{len(checksums)} reciters, {size} bytes")


if __name__ == "__main__":
    main()
