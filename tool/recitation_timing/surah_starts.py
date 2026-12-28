#!/usr/bin/env python3
"""Checks the ayah starts of the surah recordings against their words, and writes
`timing_fixes.dart` (D-251).

    python3 tool/recitation_timing/surah_starts.py all

Stages, each cached in --work and resumable:

  align  the words on both sides of a start, by two and by four of each: every
         start that lies in speech, a sample of 2% of the rest, and every start
         of the recordings named in WHOLLY
  verify reads the sound from the old and the new start of each doubted one
  write  keeps those whose new start reads as well, into
         lib/features/recitation/data/timing_fixes.dart
"""

from __future__ import annotations

import concurrent.futures
import difflib
import random
import re

import numpy as np

from common import (APP, RECITATION, TIMINGS, Cache, Reciter, arguments, levels,
                    reciters, sound, surah_url, write_dart)
from speech import RATE, READING_LETTERS, Model, quran_text, romanize

STAGES = ['align', 'verify', 'write']
#: Recordings whose every start is aligned: the sample found many silent errors.
WHOLLY = {'warsh-abdulbasit-surah'}


def _timings(voice: str) -> dict[tuple[int, int], int]:
    lines = (TIMINGS / f'{voice}.txt').read_text(encoding='utf-8').split()
    return {(int(s), int(a)): int(ms) for s, a, ms in (line.split('|') for line in lines)}


def _text(qiraa: str) -> dict[tuple[int, int], list[str]]:
    if qiraa == 'hafs':
        return {(int(k[:3]), int(k[3:])): v.split()
                for k, v in quran_text('quran-simple-clean').items()}
    words = {}
    path = APP / f'assets/quran/riwayat/{qiraa}_kfqc.txt'
    for line in path.read_text(encoding='utf-8').split('\n'):
        parts = line.split('|')
        if len(parts) >= 4 and parts[0].isdigit():
            words[int(parts[0]), int(parts[1])] = parts[3].split()
    return words


def _surah_voices() -> dict[str, Reciter]:
    return {i: r for i, r in reciters().items() if r.whole_surahs}


def align(work) -> None:
    model = Model(work, 8)

    def check(samples, words, surah, ayah, ms, count):
        low = max(0, ms / 1000 - 4)
        part = samples[int(low * RATE):int((ms / 1000 + 4) * RATE)]
        (_, end, _), (start, _, sure) = model.align(
            part, [words[surah, ayah - 1][-count:], words[surah, ayah][:count]],
            READING_LETTERS)
        return low + end, low + start, sure

    cache = Cache(work, 'starts')
    for voice, reciter in _surah_voices().items():
        words = _text(reciter.qiraa)
        surahs: dict[int, list[tuple[int, int]]] = {}
        for (surah, ayah), ms in _timings(voice).items():
            surahs.setdefault(surah, []).append((ayah, ms))
        done = {(row['r'], row['s'], row['a']) for row in cache.rows()}
        for surah, starts in surahs.items():
            todo = [(a, ms) for a, ms in starts if a > 1 and (voice, surah, a) not in done]
            if not todo:
                continue
            samples = sound(surah_url(reciter, surah))
            db, speech = levels(samples)
            chosen = []
            for ayah, ms in todo:
                i = ms // 10
                around = db[max(0, i - 15):i + 6]
                # How far below speech the quietest moment at the start is.
                depth = round(float(speech - around.min()), 1) if len(around) else 0
                sampled = random.Random(f'{voice}{surah}:{ayah}').random() < 0.02
                if depth < 15 or sampled or voice in WHOLLY:
                    chosen.append((ayah, ms, depth))

            def one(item):
                ayah, ms, depth = item
                end, start, sure = check(samples, words, surah, ayah, ms, 2)
                end4, start4, sure4 = check(samples, words, surah, ayah, ms, 4)
                first = max(0, int((max(end, end4) - 0.04) * 100))
                last = min(len(db), int(min(start, start4) * 100) + 1)
                if last <= first:
                    last = min(len(db), first + 4)
                at = first + int(np.argmin(db[first:last]))
                return {'r': voice, 's': surah, 'a': ayah, 't': ms, 'depth': depth,
                        'le': round(end, 3), 'ns': round(start, 3),
                        'le4': round(end4, 3), 'ns4': round(start4, 3),
                        'c2': round(sure, 2), 'c24': round(sure4, 2), 'q': at * 10 + 5,
                        'qdepth': round(speech - float(db[at]), 1)}

            cache.fill(chosen, lambda c: (voice, surah, c[0]),
                       lambda row: (row['r'], row['s'], row['a']), one, threads=6)


def doubted(rows: list[dict]) -> list[dict]:
    """The starts both alignments put somewhere else, where it is quieter."""
    found = []
    for row in rows:
        sure = (row['c2'] >= 0.3 and row['c24'] >= 0.3
                and abs(row['ns'] - row['ns4']) < 0.3 and abs(row['le'] - row['le4']) < 0.3)
        start = row['t'] / 1000
        # Speech of the ayah before runs past the start, or the next began.
        off = max(max(row['le'], row['le4']) - start, start - min(row['ns'], row['ns4']))
        if sure and off > 0.15 and row['qdepth'] >= 25 and row['qdepth'] - row['depth'] >= 10:
            found.append(row)
    return found


def verify(work) -> None:
    model = Model(work, 8)
    voices = _surah_voices()
    by_surah: dict[tuple[str, int], list[dict]] = {}
    for row in doubted(Cache(work, 'starts').rows()):
        by_surah.setdefault((row['r'], row['s']), []).append(row)
    cache = Cache(work, 'verify')
    done = {(row['r'], row['s'], row['a']) for row in cache.rows()}

    def one(voice: str, surah: int, rows: list[dict]) -> list[dict]:
        words = _text(voices[voice].qiraa)
        samples = sound(surah_url(voices[voice], surah))
        results = []
        for row in rows:
            want = ''.join(romanize(w, READING_LETTERS) for w in words[surah, row['a']][:2])

            def score(ms: int) -> float:
                part = samples[ms * 16:ms * 16 + RATE * 6]
                heard = model.heard(part)[:len(want)]
                return difflib.SequenceMatcher(None, want, heard, autojunk=False).ratio()

            results.append({'r': voice, 's': surah, 'a': row['a'], 'q': row['q'],
                            'old': round(score(row['t']), 2), 'new': round(score(row['q']), 2)})
        return results

    by_surah: dict[tuple[str, int], list[dict]] = {}
    cache = Cache(work, 'verify')
    done = {(row['r'], row['s'], row['a']) for row in cache.rows()}
    for row in doubted(Cache(work, 'starts').rows()):
        if (row['r'], row['s'], row['a']) not in done:
            by_surah.setdefault((row['r'], row['s']), []).append(row)
    with concurrent.futures.ThreadPoolExecutor(6) as pool:
        for results in pool.map(lambda item: one(*item[0], item[1]), by_surah.items()):
            cache.add(results)


def write(work) -> None:
    fixes: dict[str, dict[tuple[int, int], int]] = {}
    starts: dict[str, dict[tuple[int, int], int]] = {}
    for row in Cache(work, 'verify').rows():
        if row['new'] < row['old'] - 0.05:
            continue
        voice, at = row['r'], (row['s'], row['a'])
        starts.setdefault(voice, _timings(voice))[at] = row['q']
        fixes.setdefault(voice, {})[at] = row['q']
    for voice, found in fixes.items():
        own = starts[voice]
        for surah, ayah in list(found):
            if not (own.get((surah, ayah - 1), -1) < found[surah, ayah]
                    < own.get((surah, ayah + 1), 10 ** 10)):
                del found[surah, ayah]

    def name(voice: str) -> str:
        first, *rest = voice.split('-')
        return '_' + first + ''.join(word.title() for word in rest)

    data = ''.join(f"        '{v}': {name(v)},\n" for v in sorted(fixes)) + '      };\n'
    for voice in sorted(fixes):
        data += f'\n  static const Map<int, Map<int, int>> {name(voice)} = <int, Map<int, int>>{{\n'
        by_surah: dict[int, list[str]] = {}
        for (surah, ayah), ms in sorted(fixes[voice].items()):
            by_surah.setdefault(surah, []).append(f'{ayah}: {ms}')
        for surah, entries in by_surah.items():
            data += f"    {surah}: <int, int>{{{', '.join(entries)}}},\n"
        data += '  };\n'

    path = RECITATION / 'timing_fixes.dart'
    text = path.read_text(encoding='utf-8')
    head, count = re.subn(r'(<String, Map<int, Map<int, int>>>\{\n).*', lambda m: m[1], text,
                          flags=re.S)
    if count != 1:
        raise SystemExit('the table of timing_fixes.dart was not found')
    write_dart(path, head + data + '}\n')
    print(f'{sum(map(len, fixes.values()))} starts moved')


def main() -> None:
    options = arguments(__doc__, STAGES)
    for stage in STAGES if options.stage == 'all' else [options.stage]:
        globals()[stage](options.work)


if __name__ == '__main__':
    main()
