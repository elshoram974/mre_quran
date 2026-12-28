#!/usr/bin/env python3
"""Writes the prayer alarm's own tones: plain signals, with no melody.

They are made here from sine waves, so nothing is taken from anyone. Run from
the repository's root; needs ffmpeg.
"""

import math
import struct
import subprocess
import tempfile
import wave
from pathlib import Path

RATE = 44100
OUT = Path("android/app/src/main/res/raw")


def pulse(pitch: float, seconds: float, edge: float, loud: float) -> list[float]:
    """One tone, faded in and out over [edge] seconds."""
    count = int(RATE * seconds)
    fade = max(1, int(RATE * edge))
    return [
        loud
        * min(1.0, i / fade, (count - i) / fade)
        * math.sin(2 * math.pi * pitch * i / RATE)
        for i in range(count)
    ]


def rest(seconds: float) -> list[float]:
    return [0.0] * int(RATE * seconds)


TONES = {
    # An alarm clock's four quick beeps.
    "prayer_alarm_beeps": (pulse(1568, 0.09, 0.005, 0.8) + rest(0.07)) * 4 + rest(0.6),
    # Two slow, soft swells of one pitch.
    "prayer_alarm_soft": (pulse(660, 0.7, 0.3, 0.6) + rest(0.25)) * 2 + rest(0.9),
}


def main() -> None:
    with tempfile.TemporaryDirectory() as folder:
        for name, samples in TONES.items():
            plain = Path(folder) / f"{name}.wav"
            with wave.open(str(plain), "wb") as file:
                file.setnchannels(1)
                file.setsampwidth(2)
                file.setframerate(RATE)
                file.writeframes(b"".join(struct.pack("<h", int(s * 32767)) for s in samples))
            subprocess.run(
                ["ffmpeg", "-y", "-loglevel", "error", "-i", str(plain), "-c:a", "aac",
                 "-b:a", "96k", "-fflags", "+bitexact", "-flags:a", "+bitexact",
                 "-map_metadata", "-1", str(OUT / f"{name}.m4a")],
                check=True,
            )


if __name__ == "__main__":
    main()
