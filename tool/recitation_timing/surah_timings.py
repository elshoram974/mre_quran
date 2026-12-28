#!/usr/bin/env python3
"""Takes mp3quran's ayah start times for the reciters who have whole-surah
recordings, sets each on the pause it belongs to, and writes
`assets/recitation/timings/<reciterId>.txt`.

    python3 tool/recitation_timing/surah_timings.py all

Stages, each cached in --work and resumable:

  fetch  each surah's times from mp3quran's API and its recording's levels;
         every start moves to the middle of the nearest real pause within
         0.6 s, else to the quietest moment within 0.3 s (the rule of D-180)
  write  the timing files of the reciters whose every surah is sound, and says
         what is not: a surah with a count or an order that is wrong, and the
         starts that fall in no pause (to be aligned by `surah_starts.py`)
"""

from __future__ import annotations

import json
import pathlib

import numpy as np

from common import (APP, TIMINGS, Cache, arguments, ayah_keys, fetch, levels, sound)

STAGES = ['fetch', 'write']
API = 'https://www.mp3quran.net/api/v3/ayat_timing'
AUDIO = 'https://cdn.mp3quran.net/audio/'
#: The starts mp3quran does not give, or gives wrongly, found in the sound,
#: and the recordings the app serves in place of mp3quran's.
FILLED = pathlib.Path(__file__).with_name('filled_times.json')
#: Reciter id in the app: (mp3quran's read, its folder).
READS = {
    'alafasy': (123, 'mishary-alafasy/r1'),
    'husary': (118, 'mahmoud-husary/r1'),
    'husary-mujawwad': (119, 'mahmoud-husary/r2'),
    'husary-muallim': (332, 'mahmoud-husary/r6'),
    'minshawi': (112, 'muhammad-minshawi/r1'),
    'minshawi-mujawwad': (113, 'muhammad-minshawi/r2'),
    'minshawi-teacher': (114, 'muhammad-minshawi/r3'),
    'abdulbasit': (53, 'abdulbasit-abdulsamad/r3'),
    'abdulbasit-mujawwad': (51, 'abdulbasit-abdulsamad/r1'),
    'hudhaify': (74, 'ali-hudhaifi/r1'),
    'sudais': (54, 'abdulrahman-sudais/r1'),
    'shuraym': (31, 'saud-shuraim/r1'),
    'muaiqly': (102, 'maher-muaiqly/r1'),
    'shatri': (4, 'abubakr-shatri/r1'),
    'rifai': (89, 'hani-rifai/r1'),
    'ghamdi': (30, 'saad-ghamdi/r1'),
    'ayyoub': (109, 'muhammad-ayyub/r1'),
    'budair': (43, 'salah-budair/r1'),
    'tablawi': (106, 'muhammad-tablawi/r1'),
    'dussary': (92, 'yasser-dosari/r1'),
    'ajmi': (5, 'ahmad-ajmi/r1'),
    'fares-abbad': (81, 'fares-abbad/r1'),
    'qatami': (86, 'nasser-qatami/r1'),
    'matroud': (59, 'abdullah-matrood/r1'),
    'ali-jaber': (76, 'ali-jaber/r1'),
    'jibreel': (111, 'muhammad-jibreel/r1'),
    'bukhatir': (46, 'salah-bukhatir/r1'),
    'basfar': (60, 'abdullah-basfar/r1'),
    'warsh-jazaery': (14, 'yassen-jazairi/r1'),
    'salimi': (245, 'mansour-salimi/r1'),
    'jalil': (20, 'khalid-jalil/r1'),
    'baleela': (217, 'bandar-baleela/r1'),
    'abkar': (12, 'idrees-abkar/r1'),
    'kurdi': (221, 'raad-kurdi/r1'),
    'luhaidan': (107, 'muhammad-luhaidan/r1'),
    'yamani': (219, 'wadee-yamani/r1'),
    'oosi': (225, 'abdulrahman-oosi/r1'),
    'banna': (121, 'mahmoud-banna/r1'),
    'mustafa-ismail-surah': (125, 'mustafa-ismail/r1'),
}


def _snap(db: np.ndarray, speech: float, ms: int) -> tuple[int, float]:
    """Where the start at [ms] belongs, and how far below speech it is there."""
    at = min(len(db) - 1, ms // 10)
    low, high = max(0, at - 60), min(len(db), at + 60)
    quiet = db[low:high] < speech - 30
    runs, first = [], None
    for i, q in enumerate([*quiet, False]):
        if q and first is None:
            first = i
        elif not q and first is not None:
            if i - first >= 8:  # a pause of 80 ms or more
                runs.append((low + first, low + i))
            first = None
    if runs:
        a, b = min(runs, key=lambda r: 0 if r[0] <= at < r[1] else min(abs(r[0] - at), abs(r[1] - at)))
        best = (a + b) // 2
    else:
        low, high = max(0, at - 30), min(len(db), at + 31)
        best = low + int(np.argmin(db[low:high]))
    return best * 10 + 5, round(speech - float(db[best]), 1)


def _counts(voice: str) -> list[int]:
    """The ayahs of each surah in the reading of [voice]."""
    counts = [0] * 115
    if voice.startswith('warsh'):
        text = (APP / 'assets/quran/riwayat/warsh_kfqc.txt').read_text(encoding='utf-8')
        for line in text.split('\n'):
            parts = line.split('|')
            if len(parts) >= 4 and parts[0].isdigit():
                counts[int(parts[0])] += 1
    else:
        for key in ayah_keys():
            counts[int(key[:3])] += 1
    return counts


def fetch_stage(work) -> None:
    counts = {voice: _counts(voice) for voice in READS}
    known = json.loads(FILLED.read_text(encoding='utf-8'))
    filled, hosted = known['starts'], known.get('audio', {})

    def one(job):
        voice, surah = job
        read, folder = READS[voice]
        given = json.loads(fetch(f'{API}?surah={surah}&read={read}'))
        starts = {int(x['ayah']): int(x['start_time']) for x in given if int(x['ayah']) >= 1}
        own = filled.get(f'{voice}/{surah}', {})
        starts.update({int(ayah): ms for ayah, ms in own.items()})
        starts = {a: ms for a, ms in starts.items() if a <= counts[voice][surah]}
        count = counts[voice][surah]
        row = {'r': voice, 's': surah, 'count': count}
        if sorted(starts) != list(range(1, count + 1)):
            return {**row, 'bad': f'{len(starts)} times for {count} ayahs'}
        url = hosted.get(f'{voice}/{surah}', f'{AUDIO}{folder}/{surah:03d}.mp3')
        samples = sound(url, 8000)
        db, speech = levels(samples, 8000)
        length = len(samples) // 8
        times, depths = [], []
        for ayah in range(1, count + 1):
            ms, depth = _snap(db, speech, starts[ayah])
            times.append(ms)
            depths.append(depth)
        row |= {'ms': length, 'given': [starts[a] for a in sorted(starts)],
                't': times, 'depth': depths}
        if any(b <= a for a, b in zip(times, times[1:])) or times[-1] >= length:
            row['bad'] = 'times out of order or past the end'
        return row

    jobs = [(v, s) for v in READS for s in range(1, 115)]
    Cache(work, 'surah_timings').fill(
        jobs, lambda j: j, lambda r: (r['r'], r['s']), one, threads=10)


def write(work) -> None:
    rows: dict[str, dict[int, dict]] = {}
    for row in Cache(work, 'surah_timings').rows():
        rows.setdefault(row['r'], {})[row['s']] = row
    for voice, surahs in rows.items():
        bad = {s: r['bad'] for s, r in surahs.items() if 'bad' in r}
        doubted = sum(d < 15 for r in surahs.values() for d in r.get('depth', [])[1:])
        print(f'{voice}: {len(surahs)} surahs, {doubted} starts in no pause, bad {bad}')
        if len(surahs) == 114 and not bad:
            (TIMINGS / f'{voice}.txt').write_text(''.join(
                f'{s}|{a}|{ms}\n' for s in range(1, 115)
                for a, ms in enumerate(surahs[s]['t'], 1)), encoding='utf-8')


def main() -> None:
    options = arguments(__doc__, STAGES)
    for stage in STAGES if options.stage == 'all' else [options.stage]:
        (fetch_stage if stage == 'fetch' else write)(options.work)


if __name__ == '__main__':
    main()
