#!/usr/bin/env python3
"""Makes the word start times ayah videos are written by (D-271).

    python3 tool/build_word_timings.py <folder of the quran-align json files>

The files are the timing package of https://github.com/cpfair/quran-align (CC BY 4.0). For each reciter below it writes
`assets/recitation/words/<reciter id>.bin`: for each of the 6236 ayahs in Mushaf order, a byte with the number of words,
then when each starts and when the last one ends, as unsigned LEB128 steps of 10 ms from the time before. No words (0)
means the ayah's times are not known. The checksums go to `lib/features/ayah_video/data/word_timing_checksums.dart`.

An ayah is left out where the package does not time every word the app writes, or where it does not fit the length of the
recording the app plays (`assets/recitation/durations`).
"""

import hashlib
import json
import pathlib
import struct
import sys

ROOT = pathlib.Path(__file__).resolve().parent.parent
RECITERS = {
    'abdulbasit': 'Abdul_Basit_Murattal_64kbps',
    'abdulbasit-mujawwad': 'Abdul_Basit_Mujawwad_128kbps',
    'alafasy': 'Alafasy_128kbps',
    'husary': 'Husary_64kbps',
    'husary-muallim': 'Husary_Muallim_128kbps',
    'minshawi': 'Minshawy_Murattal_128kbps',
    'minshawi-mujawwad': 'Minshawy_Mujawwad_192kbps',
    'rifai': 'Hani_Rifai_192kbps',
    'shatri': 'Abu_Bakr_Ash-Shaatree_128kbps',
    'shuraym': 'Saood_ash-Shuraym_128kbps',
    'sudais': 'Abdurrahmaan_As-Sudais_192kbps',
    'tablawi': 'Mohammad_al_Tablaway_128kbps',
}
AYAHS = 6236


def word_counts():
    """How many words the app writes in each ayah, as `ayahWords` counts them: a quarter mark is not one."""
    counts = {}
    source = ROOT / 'assets/quran/kfgqpc/tafseerMouaser_v03.txt'
    for line in source.read_text(encoding='utf-8').split('\n')[1:]:
        if not line.strip():
            continue
        cells = line.split('\t')
        text = cells[9][: cells[9].rindex('\u00a0')]
        words = [w for w in text.split() if any('\u0621' <= c <= '\u064a' or c == '\u0671' for c in w)]
        counts[int(cells[3]), int(cells[8])] = len(words)
    assert len(counts) == AYAHS, len(counts)
    return counts


def leb(value):
    out = bytearray()
    while value > 127:
        out.append(value & 127 | 128)
        value >>= 7
    out.append(value)
    return out


def table(ayahs, counts, lengths):
    out = bytearray()
    known = 0
    for (ref, words), units in zip(sorted(counts.items()), lengths):
        starts = {}
        for first, last, start, end in ayahs.get(ref, []):
            for word in range(first, last):
                starts.setdefault(word, start + (end - start) * (word - first) // (last - first))
        times = [starts.get(i) for i in range(words)]
        length = units * 20
        good = words < 256 and None not in times and max(starts, default=0) == words - 1
        good = good and all(a < b for a, b in zip(times, times[1:]))
        end = max((s[3] for s in ayahs.get(ref, [])), default=0)
        good = good and length - max(4000, length * 0.6) < end < length + 150 and times[-1] < length - 100
        if not good:
            out.append(0)
            continue
        known += 1
        out.append(words)
        at = 0
        for time in [*times, end]:
            step = time // 10 - at
            out += leb(step)
            at += step
    return out, known


def main():
    source = pathlib.Path(sys.argv[1])
    folder = ROOT / 'assets/recitation/words'
    folder.mkdir(parents=True, exist_ok=True)
    counts = word_counts()
    sums = []
    for reciter, name in sorted(RECITERS.items()):
        text = (source / f'{name}.json').read_text()
        # A crash report of the aligner may stand before the list (As-Sudais).
        rows = json.loads(text[text.index('[{"') :])
        ayahs = {(row['surah'], row['ayah']): row.get('segments', []) for row in rows}
        data = (ROOT / f'assets/recitation/durations/{reciter}.bin').read_bytes()
        out, known = table(ayahs, counts, struct.unpack(f'<{AYAHS}H', data[: AYAHS * 2]))
        print(f'{reciter}: {known} of {AYAHS} ayahs, {len(out) // 1024} KB')
        if known < AYAHS * 0.9:
            print('  left out: the times are not of the recording the app plays')
            continue
        (folder / f'{reciter}.bin').write_bytes(out)
        sums.append((reciter, hashlib.sha256(out).hexdigest()))
    lines = ''.join(f"  '{r}':\n      '{s}',\n" for r, s in sums)
    target = ROOT / 'lib/features/ayah_video/data/word_timing_checksums.dart'
    target.parent.mkdir(parents=True, exist_ok=True)
    target.write_text(
        '// Written by tool/build_word_timings.py; do not edit.\n\n'
        '/// The SHA-256 of each bundled table of word start times, by reciter id\n/// (D-271).\n'
        f'const Map<String, String> wordTimingSha256 = <String, String>{{\n{lines}}};\n',
        encoding='utf-8',
    )


if __name__ == '__main__':
    main()
