#!/usr/bin/env python3
"""Finds where the basmala ends in each surah's first file of a reciter who says
both there, and writes `opening_basmalas.dart` (D-251).

    python3 tool/recitation_timing/basmalas.py all

`listen` says which files open with the basmala at all; `write` places the end
of it at the quietest moment between its last word and the ayah's first.
"""

from __future__ import annotations

import re

import numpy as np

from common import (RECITATION, Cache, arguments, ayah_url, levels, reciters, sound,
                    write_dart)
from speech import BASMALA, RATE, Model, quran_text

STAGES = ['listen', 'write']
#: Whose first files hold the basmala.
VOICE = 'warsh-jazaery'


def _quietest(samples: np.ndarray, start: float, end: float) -> float:
    """The middle of the quietest 20 ms between [start] and [end] seconds."""
    width, first = 320, int(start * RATE)
    part = samples[first:int(end * RATE) + width]
    if len(part) < width * 2:
        return (start + end) / 2
    energy = [(part[i:i + width] ** 2).mean() for i in range(0, len(part) - width, 160)]
    return (first + int(np.argmin(energy)) * 160 + width // 2) / RATE


def listen(work) -> None:
    model = Model(work, 8)
    text = quran_text('quran-simple-clean')
    reciter = reciters()[VOICE]

    def one(surah: int):
        key = f'{surah:03d}001'
        samples = sound(ayah_url(reciter, key))
        words = text[key].split()
        if ' '.join(words[:4]) == BASMALA:
            words = words[4:]
        (_, end, _), (start, _, _) = model.align(samples, [BASMALA.split(), words[:2]])
        rough = _quietest(samples, end, max(end + 0.04, start))
        # Settled on the quietest 10 ms within 150 ms of there.
        db, _ = levels(samples)
        i = int(rough * 100)
        first = max(0, i - 15)
        at = first + int(np.argmin(db[first:i + 15]))
        return {'s': surah, 'ms': int(round((at / 100 + 0.005) * 1000)),
                'heard': model.heard(samples[:RATE * 8])[:40]}

    surahs = [s for s in range(2, 115) if s != 9]
    Cache(work, 'basmalas').fill(surahs, lambda s: s, lambda row: row['s'], one)


def write(work) -> None:
    rows = sorted(Cache(work, 'basmalas').rows(), key=lambda row: row['s'])
    data = ''.join(f"    {row['s']}: {row['ms']},\n" for row in rows)
    path = RECITATION / 'opening_basmalas.dart'
    text = path.read_text(encoding='utf-8')
    changed, count = re.subn(r'(_jazaery = <int, int>\{\n).*?(  \};)',
                             lambda m: m[1] + data + m[2], text, flags=re.S)
    if count != 1:
        raise SystemExit('the table of opening_basmalas.dart was not found')
    write_dart(path, changed)
    print(f'{len(rows)} basmalas')


def main() -> None:
    options = arguments(__doc__, STAGES)
    for stage in STAGES if options.stage == 'all' else [options.stage]:
        globals()[stage](options.work)


if __name__ == '__main__':
    main()
