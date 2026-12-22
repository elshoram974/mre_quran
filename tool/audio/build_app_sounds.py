#!/usr/bin/env python3
"""Synthesises the app's own sounds: counting, and notifications.

Nothing is recorded or sampled: every sound is a few decaying sine waves
(soft bell and wood tones) computed here. No sound has more than one pitch,
so none is a tune. Each starts at zero and rises over a few milliseconds,
dies away by itself, and is faded to exact zero, so none clicks or is cut off.

Everything is uncompressed 16-bit PCM, so what plays is exactly what was
computed: no codec, no added noise or peaks.

Counting (adhkar, duas, tasbih), WAV in android/app/src/main/res/raw, which
iOS bundles too (pubspec.yaml):

  count_tick  one repeat: a soft tap on wood
  count_step  a dhikr or a lap is done: one wooden chime
  count_done  the list or the day's goal is done: the chime twice

Notifications, WAV in android/app/src/main/res/raw and the same samples in a
CAF in assets/adhan/ios (put in Library/Sounds by the app). Each kind has its
own rhythm, pitch and material, so it is known by ear without looking:

  notify_adhkar   one long warm bell
  notify_fasting  two quick light chimes, high
  notify_custom   three knocks on wood
  notify_prayer   two slow strokes of a deep bell, the fullest
  notify_hadith   one low tone that swells in with no stroke, the calmest,
                  and the only one kept below the full level

Needs numpy and ffmpeg. Run from the repository root:

  python3 tool/audio/build_app_sounds.py
"""

import hashlib
import pathlib
import re
import subprocess
import wave

import numpy as np

ROOT = pathlib.Path(__file__).resolve().parents[2]
RAW = ROOT / "android/app/src/main/res/raw"
IOS = ROOT / "assets/adhan/ios"

# Sample rates: the short counting sounds, and the longer notification ones,
# whose highest partial is under 6 kHz.
RATE = 44100
NOTICE_RATE = 22050

# The loudest sample, in dBFS: the true peak stays at about -1.
PEAK = -1.1

# The hadith's: a tone that holds sounds much louder than a stroke at the same
# peak, so it is kept lower to stay the calmest.
CALM_PEAK = -8.0

# The partials of a sound: (ratio to the pitch, strength, share of the
# sound's decay time). A bell's are not whole multiples, and two close ones
# beat slowly, which makes it warm; wood dies quickly.
BELL = [
    (1.0, 1.0, 1.0),
    (1.003, 0.30, 0.90),
    (2.0, 0.30, 0.55),
    (2.76, 0.14, 0.35),
    (5.40, 0.03, 0.10),
]
WOOD = [
    (1.0, 1.0, 1.0),
    (2.57, 0.28, 0.35),
    (4.20, 0.09, 0.18),
]
TAP = [
    (1.0, 1.0, 1.0),
    (2.42, 0.45, 0.60),
    (4.10, 0.18, 0.35),
]
CHIME = [
    (1.0, 1.0, 1.0),
    (2.0, 0.22, 0.65),
    (2.76, 0.22, 0.45),
    (5.40, 0.05, 0.15),
]
SOFT = [
    (1.0, 1.0, 1.0),
    (2.0, 0.35, 0.60),
    (3.0, 0.08, 0.35),
]


def rise(samples: int) -> np.ndarray:
    """A smooth step from 0 to 1."""
    return 0.5 - 0.5 * np.cos(np.linspace(0.0, np.pi, samples))


def strike(pitch: float, partials: list, decay: float, attack: float,
           length: int, rate: int) -> np.ndarray:
    """One stroke of [length] samples that falls to 1/e in [decay] seconds."""
    time = np.arange(length) / rate
    sound = np.zeros(length)
    for ratio, strength, share in partials:
        sound += (strength * np.sin(2 * np.pi * pitch * ratio * time)
                  * np.exp(-time / (decay * share)))
    ramp = min(int(attack * rate), length)
    sound[:ramp] *= rise(ramp)
    return sound


def compose(seconds: float, taper: float, strokes: list, rate: int = RATE,
            peak: float = PEAK) -> np.ndarray:
    """Strokes, each (start, strength, pitch, partials, decay, attack), in a
    sound of [seconds] whose last [taper] seconds fade to exact zero."""
    total = int(seconds * rate)
    sound = np.zeros(total)
    for start, strength, pitch, partials, decay, attack in strokes:
        first = int(start * rate)
        sound[first:] += strength * strike(pitch, partials, decay, attack,
                                           total - first, rate)
    tail = int(taper * rate)
    sound[-tail:] *= rise(tail)[::-1]
    sound *= 10 ** (peak / 20) / np.max(np.abs(sound))
    sound[0] = sound[-1] = 0.0
    return sound


COUNTING = {
    "count_tick": compose(0.070, 0.020, [
        (0.0, 1.0, 1100.0, TAP, 0.012, 0.0015),
    ]),
    "count_step": compose(0.340, 0.090, [
        (0.0, 1.0, 880.0, CHIME, 0.085, 0.003),
    ]),
    "count_done": compose(0.780, 0.250, [
        (0.00, 0.75, 880.0, CHIME, 0.075, 0.003),
        (0.15, 1.00, 880.0, CHIME, 0.170, 0.003),
    ]),
}

def notice(seconds: float, taper: float, strokes: list,
           peak: float = PEAK) -> np.ndarray:
    return compose(seconds, taper, strokes, NOTICE_RATE, peak)


NOTIFICATIONS = {
    "notify_adhkar": notice(2.0, 0.8, [
        (0.0, 1.0, 659.3, BELL, 0.60, 0.008),
    ]),
    "notify_fasting": notice(1.3, 0.5, [
        (0.00, 0.85, 1046.5, CHIME, 0.16, 0.004),
        (0.17, 1.00, 1046.5, CHIME, 0.34, 0.004),
    ]),
    "notify_custom": notice(1.2, 0.4, [
        (0.00, 0.85, 740.0, WOOD, 0.09, 0.003),
        (0.20, 0.85, 740.0, WOOD, 0.09, 0.003),
        (0.40, 1.00, 740.0, WOOD, 0.22, 0.003),
    ]),
    "notify_prayer": notice(3.2, 1.0, [
        (0.00, 0.85, 523.3, BELL, 0.70, 0.008),
        (1.00, 1.00, 523.3, BELL, 0.85, 0.008),
    ]),
    "notify_hadith": notice(2.4, 1.1, [
        (0.0, 1.0, 440.0, SOFT, 1.20, 0.350),
    ], CALM_PEAK),
}


def write_wav(path: pathlib.Path, sound: np.ndarray, rate: int) -> None:
    with wave.open(str(path), "wb") as file:
        file.setnchannels(1)
        file.setsampwidth(2)
        file.setframerate(rate)
        file.writeframes(np.round(sound * 32767).astype("<i2").tobytes())


def measure(path: pathlib.Path) -> tuple[float, float]:
    """The loudest 400 ms in LUFS and the true peak in dBTP. A sound shorter
    than that is measured with silence after it, as it is heard."""
    report = subprocess.run(
        ["ffmpeg", "-hide_banner", "-nostats", "-i", str(path), "-af",
         "apad=whole_dur=1,ebur128=peak=true:framelog=info", "-f", "null",
         "-"], capture_output=True, text=True, check=True).stderr
    momentary = max(float(value) for value in
                    re.findall(r"M:\s*(-?[\d.]+)", report))
    peak = float(re.findall(r"Peak:\s+(-?[\d.]+) dBFS", report)[-1])
    return momentary, peak


def report(path: pathlib.Path) -> None:
    raw = subprocess.run(
        ["ffmpeg", "-v", "error", "-i", str(path), "-f", "s16le", "-"],
        capture_output=True, check=True).stdout
    samples = np.frombuffer(raw, dtype="<i2")
    momentary, peak = measure(path)
    rate = NOTICE_RATE if path.stem.startswith("notify_") else RATE
    print(f"{path.relative_to(ROOT)!s:48} {len(samples) / rate:5.2f} s "
          f"{momentary:6.1f} LUFS-M {peak:5.1f} dBTP "
          f"first {samples[0]} last {samples[-1]} "
          f"{path.stat().st_size:>7,} B "
          f"{hashlib.sha256(path.read_bytes()).hexdigest()}")
    if peak >= 0:
        raise SystemExit(f"{path.name} clips")


def main() -> None:
    RAW.mkdir(parents=True, exist_ok=True)
    IOS.mkdir(parents=True, exist_ok=True)
    for name, sound in COUNTING.items():
        write_wav(RAW / f"{name}.wav", sound, RATE)
        report(RAW / f"{name}.wav")
    for name, sound in NOTIFICATIONS.items():
        android = RAW / f"{name}.wav"
        write_wav(android, sound, NOTICE_RATE)
        report(android)
        apple = IOS / f"{name}.caf"
        # The same samples, in the container iOS names its sounds by.
        subprocess.run(
            ["ffmpeg", "-y", "-v", "error", "-i", str(android), "-c:a",
             "pcm_s16le", "-map_metadata", "-1", "-fflags", "+bitexact",
             str(apple)], check=True)
        report(apple)


if __name__ == "__main__":
    main()
