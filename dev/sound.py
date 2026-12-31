#!/usr/bin/env python3
"""Makes assets/sounds/notify.oga, the sound of notifications: two soft notes like a kalimba, a fourth apart.
Their overtones lie between 1 and 5 kHz, where the ear is keen and small speakers work, so it carries at a low volume without being loud.
Needs python-numpy and ffmpeg.
"""
import os
import subprocess

import numpy as np

RATE = 48000
OUT = os.path.join(os.path.dirname(os.path.dirname(os.path.realpath(__file__))), "assets/sounds/notify.oga")
# frequency ratio, strength, how fast it fades (1/s)
PARTIALS = [(1, 1.0, 7.5), (2, 0.42, 11), (3.01, 0.2, 17), (5.4, 0.07, 34)]


def note(freq, start, gain, length=0.85):
    t = np.arange(int(length * RATE)) / RATE
    wave = sum(a * np.sin(2 * np.pi * freq * r * t) * np.exp(-d * t) for r, a, d in PARTIALS)
    wave *= np.minimum(1, t / 0.006) * np.clip((length - t) / 0.12, 0, 1)      # no click at either end
    return np.concatenate([np.zeros(int(start * RATE)), wave * gain])


a, b = note(880, 0.02, 0.8), note(1174.66, 0.13, 1.0)
mix = np.zeros(max(len(a), len(b)))
mix[:len(a)] += a
mix[:len(b)] += b
mix *= 0.89 / np.abs(mix).max()         # -1 dB; how loud it is played is up to Settings
subprocess.run(["ffmpeg", "-y", "-loglevel", "error", "-f", "f32le", "-ar", str(RATE), "-ac", "1", "-i", "-", "-map_metadata", "-1", "-fflags", "+bitexact", "-c:a", "libvorbis", "-q:a", "4", OUT],
               input=mix.astype("<f4").tobytes(), check=True)
print(OUT, os.path.getsize(OUT), "bytes,", round(len(mix) / RATE, 2), "s")
