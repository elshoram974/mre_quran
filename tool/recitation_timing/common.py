"""What the recitation timing tools share: the app's own catalogue, the files the
reciters' hosts serve, their sound, and a cache of what each stage found."""

from __future__ import annotations

import argparse
import concurrent.futures
import functools
import json
import pathlib
import re
import subprocess
import urllib.error
import urllib.request
from collections.abc import Callable, Iterable

import numpy as np

APP = pathlib.Path(__file__).resolve().parents[2]
RECITATION = APP / 'lib/features/recitation/data'
TIMINGS = APP / 'assets/recitation/timings'


@functools.cache
def _source(name: str) -> str:
    return (RECITATION / name).read_text(encoding='utf-8')


def _address(name: str) -> str:
    """An outside address, as `app_config.dart` holds it."""
    text = (APP / 'lib/core/config/app_config.dart').read_text(encoding='utf-8')
    values: dict[str, str] = {}
    for key, value in re.findall(r"static const String (\w+) =\s*'([^']*)';", text):
        values[key] = re.sub(r'\$\{(\w+)\}', lambda m: values[m[1]], value)
    return values[name]


class Reciter:
    def __init__(self, block: str) -> None:
        field = lambda name: re.search(rf"{name}: '([^']+)'", block).group(1)
        self.id = field('id')
        self.folder = field('folder')
        self.qiraa = field('qiraaId')
        self.basmala_file = 'bismillah.mp3' in block
        self.whole_surahs = 'SurahRecording' in block
        #: Surahs served from the app's own media rather than mp3quran.
        self.hosted = {int(s) for s in re.findall(r'(\d+): HostedSurah', block)}


def reciters() -> dict[str, Reciter]:
    text = _source('reciters_catalogue.dart').split('static const List<Sheikh> sheikhs')[0]
    return {r.id: r for r in map(Reciter, text.split('    Reciter(\n')[1:])}


def ayah_keys() -> list[str]:
    """Every ayah file's name, `SSSAAA`, in Hafs numbering."""
    text = _source('ayah_clip_url.dart')
    text = text[text.index('_surahStarts = <int>['):]
    starts = [int(n) for n in re.findall(r'^\s*(\d+),', text[:text.index('];')], re.M)]
    starts.append(6236)
    return [
        f'{s + 1:03d}{a + 1:03d}'
        for s in range(114)
        for a in range(starts[s + 1] - starts[s])
    ]


@functools.cache
def _keys() -> frozenset[str]:
    return frozenset(ayah_keys())


def next_key(key: str) -> str | None:
    """The file of the next ayah of the same surah, or None."""
    after = f'{key[:3]}{int(key[3:]) + 1:03d}'
    return after if after in _keys() else None


@functools.cache
def _repaired() -> frozenset[str]:
    return frozenset(re.findall(r"'([a-z\-]+/\d{6})'", _source('repaired_clips.dart')))


def ayah_url(reciter: Reciter, key: str) -> str:
    repaired = f'{reciter.id}/{key}' in _repaired()
    base = _address('repairedClipBase' if repaired else 'recitationBase')
    return f'{base}{reciter.folder}/{key}.mp3'


def surah_url(reciter: Reciter, surah: int) -> str:
    base = _address('hostedRecordingBase' if surah in reciter.hosted else 'surahRecordingBase')
    return f'{base}{reciter.folder}/{surah:03d}.mp3'


def fetch(url: str) -> bytes:
    failure = ''
    for _ in range(3):
        try:
            request = urllib.request.Request(url, headers={'User-Agent': 'audio-check'})
            with urllib.request.urlopen(request, timeout=60) as response:
                return response.read()
        except urllib.error.HTTPError as error:
            failure = str(error.code)
            if error.code == 404:
                break
        except OSError as error:
            failure = type(error).__name__
    raise RuntimeError(f'{url}: {failure}')


def decode(data: bytes, rate: int = 16000, seconds: float | None = None) -> np.ndarray:
    limit = ['-t', str(seconds)] if seconds else []
    done = subprocess.run(
        ['ffmpeg', '-v', 'error', '-i', 'pipe:0', *limit,
         '-ac', '1', '-ar', str(rate), '-f', 'f32le', 'pipe:1'],
        input=data, capture_output=True, check=False)
    return np.frombuffer(done.stdout, np.float32)


def sound(url: str, rate: int = 16000) -> np.ndarray:
    return decode(fetch(url), rate)


def levels(samples: np.ndarray, rate: int = 16000) -> tuple[np.ndarray, float]:
    """The level of every 10 ms in dB, and the level of speech in the file."""
    step = rate // 100
    count = len(samples) // step
    db = 10 * np.log10((samples[:count * step].reshape(count, step) ** 2).mean(1) + 1e-12)
    return db, float(np.percentile(db, 95))


class Cache:
    """What one stage found, one JSON object a line, so that a run can resume."""

    def __init__(self, work: pathlib.Path, name: str) -> None:
        work.mkdir(parents=True, exist_ok=True)
        self.path = work / f'{name}.jsonl'

    def rows(self) -> list[dict]:
        if not self.path.exists():
            return []
        with self.path.open(encoding='utf-8') as lines:
            return [json.loads(line) for line in lines]

    def add(self, rows: Iterable[dict]) -> None:
        with self.path.open('a', encoding='utf-8') as out:
            for row in rows:
                out.write(json.dumps(row, ensure_ascii=False) + '\n')

    def fill(self, jobs: Iterable, key: Callable, row_key: Callable,
             work: Callable, threads: int = 8) -> None:
        """Adds `work(job)` for every job with no row yet. A job that fails is
        reported and left for the next run."""
        done = {row_key(row) for row in self.rows()}
        todo = [job for job in jobs if key(job) not in done]
        print(f'{self.path.name}: {len(todo)} to do', flush=True)
        with self.path.open('a', encoding='utf-8') as out, \
                concurrent.futures.ThreadPoolExecutor(threads) as pool:
            futures = {pool.submit(work, job): job for job in todo}
            for future in concurrent.futures.as_completed(futures):
                try:
                    out.write(json.dumps(future.result(), ensure_ascii=False) + '\n')
                    out.flush()
                except Exception as error:  # noqa: BLE001
                    print(f'{key(futures[future])}: {error}', flush=True)


def arguments(description: str, stages: list[str]) -> argparse.Namespace:
    parser = argparse.ArgumentParser(
        description=description, formatter_class=argparse.RawDescriptionHelpFormatter)
    parser.add_argument('stage', choices=[*stages, 'all'])
    parser.add_argument('--work', type=pathlib.Path,
                        default=pathlib.Path.home() / '.cache/mre_quran_recitation',
                        help='where the model and what each stage found are kept')
    return parser.parse_args()


def write_dart(path: pathlib.Path, text: str) -> None:
    path.write_text(text, encoding='utf-8')
    subprocess.run(['dart', 'format', str(path)], check=True)
