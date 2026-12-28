#!/usr/bin/env python3
"""Makes the sounds of nature an ayah video may have under its recitation (D-271).

    python3 tool/build_ayah_video_sounds.py [<the mre_quran_global folder>]

It reads the recordings in `sounds` of `mre_quran_global` (the National Park Service's, in the public domain; see the
README there) and writes `assets/ayah_video/sounds/*.m4a`: each goes round without a seam and is as loud as the others.
A recording of a few steady seconds is made longer by laying pieces of it over each other in no order, so that nothing
is heard to come back. The three winds are no recordings: they are made here from noise. Needs ffmpeg and numpy.
"""

import pathlib
import subprocess
import sys

import numpy as np

ROOT = pathlib.Path(__file__).resolve().parent.parent
RATE = 44100
SECONDS = 40
LOUDNESS = -23


def read(path, start=0.0, end=None):
    """The recording as mono samples, from `start` to `end` seconds."""
    raw = subprocess.run(
        ['ffmpeg', '-v', 'error', '-i', path, '-ac', '1', '-ar', str(RATE), '-f', 'f32le', '-'],
        check=True,
        capture_output=True,
    ).stdout
    sound = np.frombuffer(raw, np.float32).astype(np.float64)
    return sound[int(start * RATE) : None if end is None else int(end * RATE)]


def spread(sound, rng, grain=1.6):
    """Forty seconds, round, of pieces of a steady `sound`, each fading into the next."""
    size, hop, total = int(grain * RATE), int(grain * RATE / 2), SECONDS * RATE // int(grain * RATE / 2)
    window = np.sin(np.pi * (np.arange(size) + 0.5) / size)
    out = np.zeros(total * hop)
    last = -size
    for i in range(total):
        at = last
        while abs(at - last) < size // 3:
            at = int(rng.integers(0, len(sound) - size))
        last = at
        np.add.at(out, (np.arange(size) + i * hop) % len(out), sound[at : at + size] * window)
    return out


def rounded(sound, fade=3.0):
    """`sound` with its end fading into its start."""
    n = int(fade * RATE)
    k = np.linspace(0, np.pi / 2, n)
    out = sound[:-n].copy()
    out[:n] = out[:n] * np.sin(k) + sound[-n:] * np.cos(k)
    return out


def without_calls(sound, low=900, high=9000, size=2048):
    """`sound` with what stands out for a moment (a gull) brought down to what is always there."""
    hop = size // 4
    window = np.hanning(size)
    frames = np.stack([np.fft.rfft(sound[i : i + size] * window) for i in range(0, len(sound) - size, hop)])
    size_of = np.abs(frames)
    # Against its neighbours in pitch: a call is narrow, a wave is broad.
    near = np.stack([np.median(np.roll(size_of, s, axis=1), axis=0) for s in range(-6, 7, 3)]).mean(0)
    level = np.median(size_of, axis=1, keepdims=True) / np.median(size_of)
    pitch = np.fft.rfftfreq(size, 1 / RATE)
    most = np.where((pitch > low) & (pitch < high), 1.4 * near * level, np.inf)
    frames *= np.minimum(1, most / np.maximum(size_of, 1e-12))
    out = np.zeros(len(sound))
    for i, frame in enumerate(frames):
        out[i * hop : i * hop + size] += np.fft.irfft(frame) * window
    return out[size:-size] / 1.5


def swell(seconds, rng):
    """How the sea comes and goes: a slow rise and fall that is round over `seconds`."""
    t = np.arange(int(seconds * RATE)) / (seconds * RATE)
    waves = sum(a * np.sin(2 * np.pi * (n * t + rng.random())) for n, a in ((5, 1), (4, 0.6), (7, 0.4)))
    return 10 ** (5 * waves / 2 / 20)


def wind(rng, low, high, gusts, depth, howl=0.0):
    """Forty seconds, round, of wind made from noise: its body between `low` and `high` hertz, `gusts` of them that
    rise by `depth` decibels and grow brighter as they do, and a `howl` in the strongest.

    All of it is shaped in the frequencies of the whole loop, so its end runs into its start.
    """
    n = SECONDS * RATE
    t = np.arange(n) / n
    pitch = np.fft.rfftfreq(n, 1 / RATE)
    pitch[0] = pitch[1]

    def band(bottom, top, tilt):
        shape = pitch**-tilt / (1 + (bottom / pitch) ** 4) / (1 + (pitch / top) ** 4)
        sound = np.fft.irfft(shape * np.fft.rfft(rng.standard_normal(n)), n)
        return sound / np.sqrt(np.mean(sound**2))

    def rise():
        """A slow wandering between 0 and 1 that is round over the loop."""
        line = sum(np.sin(2 * np.pi * (k * t + rng.random())) / (1 + k / gusts) for k in range(1, 3 * gusts))
        return (line - line.min()) / (line.max() - line.min())

    gust = rise()
    sound = band(low, high, 0.8) + (gust**2) * 0.6 * band(low * 3, high * 2.5, 0.6)
    if howl:
        for centre in (420, 610):
            sound = sound + howl * rise() ** 3 * band(centre * 0.93, centre * 1.07, 0.0)
    return sound * 10 ** (depth * (gust - 0.5) / 20)


def write(sound, path, loudness=LOUDNESS):
    """Writes `sound` at `loudness` LUFS with its peaks held."""
    raw = (sound / np.max(np.abs(sound)) * 0.5).astype(np.float32).tobytes()
    given = ['ffmpeg', '-hide_banner', '-y', '-f', 'f32le', '-ar', str(RATE), '-ac', '1', '-i', '-']
    told = subprocess.run([*given, '-af', 'ebur128', '-f', 'null', '-'], input=raw, capture_output=True, check=True)
    now = float(told.stderr.decode().split('Integrated loudness:')[1].split('I:')[1].split('LUFS')[0])
    chain = f'volume={loudness - now}dB,alimiter=limit=0.6:level=false'
    subprocess.run([*given, '-af', chain, '-c:a', 'aac', '-b:a', '64k', path], input=raw, capture_output=True, check=True)


def main():
    source = pathlib.Path(sys.argv[1] if len(sys.argv) > 1 else ROOT.parent / 'mre_quran_global') / 'sounds'
    target = ROOT / 'assets/ayah_video/sounds'
    target.mkdir(parents=True, exist_ok=True)
    rng = np.random.default_rng(271)
    rain = spread(read(source / 'rain.mp3', 0.4, 4.6), rng)
    clap = rounded(read(source / 'thunder.mp3', 0, 43))
    # The first clap is far louder than the rolling after it.
    quiet = np.sqrt(np.convolve(clap**2, np.ones(RATE // 2) / (RATE // 2), 'same')) + 1e-4
    clap = clap / quiet**0.55
    rain_under = rain[: len(clap)] if len(rain) >= len(clap) else np.resize(rain, len(clap))
    storm = clap / np.sqrt(np.mean(clap**2)) + 0.45 * rain_under / np.sqrt(np.mean(rain_under**2))
    sea = spread(without_calls(read(source / 'waves.mp3', 0.4, 6.2)), rng, grain=2.4)
    sounds = {
        'thunder': storm,
        'rain': rain,
        'waves': sea * swell(len(sea) / RATE, rng),
        'river': spread(read(source / 'river.mp3', 0.3, 4.8), rng),
        'crickets': rounded(read(source / 'crickets.mp3', 5, 25)),
        'birds': rounded(read(source / 'birds.mp3', 2, 42)),
        'breeze': wind(rng, 90, 700, gusts=3, depth=8),
        'wind': wind(rng, 120, 1100, gusts=5, depth=12, howl=0.12),
        'gale': wind(rng, 140, 1700, gusts=7, depth=14, howl=0.45),
    }
    for name, sound in sounds.items():
        write(sound, target / f'{name}.m4a')
        print(name, round(len(sound) / RATE, 1), 's', (target / f'{name}.m4a').stat().st_size // 1024, 'KB')


if __name__ == '__main__':
    main()
