#!/usr/bin/env python3
"""Finds the ayah files that end with the start of the next ayah, and writes
`late_cuts.dart` (D-251).

    python3 tool/recitation_timing/late_cuts.py all

Stages, each cached in --work and resumable:

  measure  the level at the end of every ayah file (187,000 downloads)
  detect   files ending with a silence and then a short burst
  heard    whether the ayah is heard to end the same way without the burst
  align    where the next ayah's first words are, by two words of each side
  confirm  the same by four words
  write    the decision, into lib/features/recitation/data/late_cuts.dart
"""

from __future__ import annotations

import difflib
import re

import numpy as np

from common import (RECITATION, Cache, Reciter, arguments, ayah_keys, ayah_url, decode,
                    fetch, levels, next_key, reciters, sound, write_dart)
from speech import BASMALA, RATE, Model, quran_text

STAGES = ['measure', 'detect', 'heard', 'align', 'confirm', 'write']

_key = lambda job: (job[0].id, job[1])
_row_key = lambda row: (row['r'], row['k'])


def measure(work, voices: dict[str, Reciter]) -> None:
    def one(job):
        reciter, key = job
        samples = sound(ayah_url(reciter, key), 8000)
        db, speech = levels(samples, 8000)
        # `tail`: the last 40 ms against the level of speech.
        return {'r': reciter.id, 'k': key, 'ms': int(len(samples) * 1000 / 8000),
                'tail': round(float(db[-4:].mean() - speech), 1)}

    jobs = [(r, k) for r in voices.values() if not r.whole_surahs for k in ayah_keys()]
    Cache(work, 'measure').fill(jobs, _key, _row_key, one, threads=28)


def detect(work, voices: dict[str, Reciter]) -> None:
    def one(job):
        reciter, key = job
        none = {'r': reciter.id, 'k': key}
        db, speech = levels(sound(ayah_url(reciter, key)))
        below = speech - db
        end = len(below)
        while end > 0 and below[end - 1] > 50:  # trailing digital silence
            end -= 1
        # The last quiet run of 80 ms or more before the end.
        i, quiet = end - 1, None
        while i > end - 90 and i > 0:
            if below[i] < 10:
                i -= 1
                continue
            j = i
            while j > 0 and below[j - 1] >= 10:
                j -= 1
            if i - j + 1 >= 8:
                quiet = (j, i)
                break
            i = j - 1
        if not quiet:
            return none
        j, i = quiet
        burst = below[i + 1:end]
        if len(burst) < 2 or burst.min() > 6 or len(burst) > 70:
            return none
        depth = float(below[j:i + 1].max() - np.median(burst))
        if depth < 9:
            return none
        return {**none, 'onset': (i + 1) * 10, 'end': end * 10, 'quiet': (i - j + 1) * 10}

    jobs = [(voices[row['r']], row['k']) for row in Cache(work, 'measure').rows()
            if row['tail'] > -15]
    Cache(work, 'detect').fill(jobs, _key, _row_key, one, threads=20)


def _candidates(work) -> dict[tuple[str, str], dict]:
    return {_row_key(row): row for row in Cache(work, 'detect').rows() if 'onset' in row}


# The consonants alone, so that the text and what is heard can be compared.
_SKELETON = {
    'ب': 'b', 'ت': 't', 'ث': 't', 'ج': 'j', 'ح': 'h', 'خ': 'k', 'د': 'd', 'ذ': 'd', 'ر': 'r',
    'ز': 'z', 'س': 's', 'ش': 's', 'ص': 's', 'ض': 'd', 'ط': 't', 'ظ': 'z', 'غ': 'g', 'ف': 'f',
    'ق': 'k', 'ك': 'k', 'ل': 'l', 'م': 'm', 'ن': 'n', 'ه': 'h', 'ة': 'h',
}


def _skeleton_of_text(word: str) -> str:
    letters = ''.join(_SKELETON.get(c, '') for c in word)
    return re.sub(r'(.)\1+', r'\1', letters)


def _skeleton_of_heard(text: str) -> str:
    for old, new in (('kh', 'k'), ('gh', 'g'), ('th', 't'), ('dh', 'd'), ('sh', 's'),
                     ('q', 'k'), ('c', 'k'), ('v', 'f'), ('p', 'b')):
        text = text.replace(old, new)
    return re.sub(r'(.)\1+', r'\1', re.sub(r"[aeiouwy']", '', text))


def heard(work, voices: dict[str, Reciter]) -> None:
    model = Model(work, 5)
    text = quran_text('quran-uthmani')

    def ending(key: str) -> str:
        out = ''
        for word in reversed(text[key].split()):
            out = _skeleton_of_text(word) + out
            if len(out) >= 4:
                break
        return re.sub(r'(.)\1+', r'\1', out[-7:])

    def score(samples: np.ndarray, target: str) -> tuple[float, str]:
        padded = np.concatenate([samples, np.zeros(3200, np.float32)])
        tail = _skeleton_of_heard(model.heard(padded, from_end=True))[-(len(target) + 2):]
        matcher = difflib.SequenceMatcher(None, target, tail, autojunk=False)
        matched = sum(block.size for block in matcher.get_matching_blocks())
        return matched / max(1, len(target)), tail

    def one(job):
        reciter, key, onset = job
        samples = sound(ayah_url(reciter, key))
        target = ending(key)
        cut, cut_tail = score(samples[:onset * 16], target)
        whole, whole_tail = score(samples, target)
        return {'r': reciter.id, 'k': key, 'target': target, 'trunc': round(cut, 2),
                'full': round(whole, 2), 'tt': cut_tail, 'ft': whole_tail}

    jobs = [(voices[r], k, row['onset']) for (r, k), row in _candidates(work).items()]
    Cache(work, 'heard').fill(jobs, _key, _row_key, one, threads=6)


def _words(text: dict[str, str], key: str) -> list[str]:
    words = text[key].split()
    opens = key.endswith('001') and key[:3] not in ('001', '009')
    return words[4:] if opens and ' '.join(words[:4]) == BASMALA else words


def _both_sides(model: Model, text: dict[str, str], reciter: Reciter, key: str,
                count: int) -> tuple[np.ndarray, float, float, float] | None:
    """Aligns the last [count] words of the ayah and the first [count] of the
    next over the end of one file and the start of the other. Gives the file's
    sound, where its words end, where the next start, and how sure that is, all
    on the file's own clock. None for the last ayah of a surah."""
    after = next_key(key)
    if after is None:
        return None
    samples = sound(ayah_url(reciter, key))
    following = sound(ayah_url(reciter, after))
    nonzero = np.nonzero(np.abs(following) > 2e-4)[0]
    following = following[nonzero[0] if len(nonzero) else 0:][:RATE * 3]
    tail = samples[-RATE * 5:]
    (_, last_end, _), (next_start, _, sure) = model.align(
        np.concatenate([tail, following]),
        [_words(text, key)[-count:], _words(text, after)[:count]])
    offset = (len(samples) - len(tail)) / RATE
    return samples, offset + last_end, offset + next_start, sure


def align(work, voices: dict[str, Reciter]) -> None:
    model = Model(work, 8)
    text = quran_text('quran-simple-clean')

    def one(job):
        reciter, key = job
        found = _both_sides(model, text, reciter, key, 2)
        if found is None:
            return {'r': reciter.id, 'k': key, 'last': True}
        samples, last_end, next_start, sure = found
        return {'r': reciter.id, 'k': key, 'dur': round(len(samples) / RATE, 3),
                'last_end': round(last_end, 3), 'next_start': round(next_start, 3),
                'c2': round(sure, 2)}

    jobs = [(voices[r], k) for r, k in _candidates(work)]
    Cache(work, 'align').fill(jobs, _key, _row_key, one)


def confirm(work, voices: dict[str, Reciter]) -> None:
    model = Model(work, 8)
    text = quran_text('quran-simple-clean')

    def one(job):
        reciter, row = job
        samples, last_end, next_start, _ = _both_sides(model, text, reciter, row['k'], 4)
        db, speech = levels(samples)
        first = max(0, int((max(row['last_end'], last_end) - 0.04) * 100))
        last = min(len(db), int(min(row['next_start'], next_start, len(samples) / RATE) * 100) + 1)
        if last <= first:
            last = min(len(db), first + 4)
        # The quietest 10 ms between the two ayahs.
        at = first + int(np.argmin(db[first:last])) if last > first else len(db) - 1
        return {'r': reciter.id, 'k': row['k'], 'last_end4': round(last_end, 3),
                'next_start4': round(next_start, 3), 'q': at * 10 + 5,
                'qdepth': round(speech - float(db[at]), 1)}

    jobs = [(voices[row['r']], row) for row in Cache(work, 'align').rows()
            if 'next_start' in row and row['next_start'] < row['dur'] + 0.08]
    Cache(work, 'confirm').fill(jobs, lambda job: (job[0].id, job[1]['k']), _row_key, one)


def _passed_hearing(candidate: dict, said: dict) -> bool:
    if candidate['quiet'] < 150:
        return False
    cut, whole, target = said['tt'], said['ft'], said['target']
    if len(cut) >= 2 and cut[-2:] == whole[-2:]:
        return True
    return (said['trunc'] >= 0.75 and said['trunc'] >= said['full'] - 0.2
            and cut[-1:] == target[-1:])


def decide(candidates, said, aligned, confirmed) -> dict[tuple[str, str], int]:
    """Where each late cut file's own words are over, in milliseconds."""
    cuts = {}
    for key, candidate in candidates.items():
        heard_same = _passed_hearing(candidate, said[key])
        two, four = aligned[key], confirmed.get(key)
        onset, length = candidate['onset'] / 1000, candidate['end'] / 1000
        at_burst = candidate['onset'] - min(60, candidate['quiet'] // 2)
        if 'last' in two:
            if heard_same:
                cuts[key] = at_burst
            continue
        # Both alignments put the ayah's own words past the burst's start.
        own = four is not None and min(two['last_end'], four['last_end4']) > onset + 0.05
        if heard_same:
            if not own:
                cuts[key] = at_burst
            continue
        if four is None or own or two['c2'] < 0.1:
            continue
        in_file = two['next_start'] < two['dur'] and four['next_start4'] < two['dur']
        if not in_file or abs(two['next_start'] - four['next_start4']) > 0.15:
            continue
        next_start = min(two['next_start'], four['next_start4'])
        last_end = max(two['last_end'], four['last_end4'])
        if last_end > next_start - 0.02:
            continue
        if -0.1 <= next_start - onset <= 0.2 and last_end <= onset + 0.02:
            cuts[key] = at_burst
        elif four['qdepth'] >= 8 and last_end - 0.05 <= four['q'] / 1000 <= next_start:
            cuts[key] = four['q']
    return cuts


def _skip(reciter: Reciter, key: str) -> int:
    """The digital silence the next file begins with, up to 100 ms."""
    after = next_key(key)
    if after is None:
        return 0
    samples = decode(fetch(ayah_url(reciter, after)), seconds=0.3)
    nonzero = np.nonzero(np.abs(samples) > 2e-4)[0]
    return min(int(nonzero[0] / 16) if len(nonzero) else 0, 100)


def write(work, voices: dict[str, Reciter]) -> None:
    aligned = {_row_key(r): r for r in Cache(work, 'align').rows()}
    confirmed = {_row_key(r): r for r in Cache(work, 'confirm').rows()}
    said = {_row_key(r): r for r in Cache(work, 'heard').rows()}
    cuts = decide(_candidates(work), said, aligned, confirmed)

    # Files already cut by hand, and the pair that is repaired instead.
    clip_cuts = (RECITATION / 'clip_cuts.dart').read_text(encoding='utf-8').split('_splits')[0]
    by_hand = {(r, f'{int(s):03d}{int(a):03d}') for r, s, a in
               re.findall(r"'([a-z\-]+)/(\d+)/(\d+)': Duration", clip_cuts)}
    cuts = {(r, k): cut for (r, k), cut in cuts.items()
            if (r, k) not in by_hand
            and not (r == 'minshawi-teacher' and k.startswith('04302'))}

    lengths = {_row_key(row): row['ms'] for row in Cache(work, 'measure').rows()}
    Cache(work, 'skip').fill(
        [(voices[r], k) for r, k in cuts], _key, _row_key,
        lambda job: {'r': job[0].id, 'k': job[1], 'skip': _skip(*job)}, threads=20)
    skips = {_row_key(row): row['skip'] for row in Cache(work, 'skip').rows()}

    listed: dict[str, list[str]] = {}
    for (r, k), cut in cuts.items():
        length = lengths[r, k] - cut
        if not (cut > 0 and 0 < length < 2000):
            raise SystemExit(f'{r}/{k}: a cut at {cut} ms leaves {length} ms')
        listed.setdefault(r, []).append(f'{k},{cut},{length},{skips[r, k]}')

    rows = ''
    for voice in voices:
        if voice not in listed:
            continue
        lines, line = [], ''
        for entry in sorted(listed[voice]):
            if len(line) + len(entry) + 1 > 70:
                lines.append(line)
                line = ''
            line += entry + ' '
        lines.append(line.rstrip())
        rows += f"    '{voice}':\n" + '\n'.join(f"        '{x}'" for x in lines) + ',\n'

    # Only the data is made here; the code around it is written by hand.
    path = RECITATION / 'late_cuts.dart'
    text = path.read_text(encoding='utf-8')
    head = text[:text.index('_byReciter = <String, String>{\n')]
    write_dart(path, f'{head}_byReciter = <String, String>{{\n{rows}  }};\n}}\n')
    print(f'{sum(map(len, listed.values()))} late cuts')


def main() -> None:
    options = arguments(__doc__, STAGES)
    voices = reciters()
    for stage in STAGES if options.stage == 'all' else [options.stage]:
        globals()[stage](options.work, voices)


if __name__ == '__main__':
    main()
