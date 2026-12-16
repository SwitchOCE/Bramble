"""Render the two original Bramble fight loops.

Run python3 tools/sound/fight_score.py with NumPy, SciPy, pyloudnorm and
FFmpeg with libvorbis. Both scores count in eighth notes. The clock stays
regular while each musician pushes or pulls individual notes a few ms.
"""

import subprocess
from pathlib import Path

import numpy as np
import orchard
import pyloudnorm as pyln
from scipy import signal as sig

RATE = 48000
TAU = np.pi * 2
DEST = Path(__file__).resolve().parents[2] / "assets/audio"


def filt(y, a, b):
    return sig.sosfilt(sig.butter(2, [a, b], fs=RATE, btype="bandpass", output="sos"), y, axis=0)


class Band:
    def __init__(self, unit, n, seed):
        self.unit = unit
        self.rng = np.random.default_rng(seed)
        self.out = np.zeros((round(RATE * n * unit), 2), dtype=np.float32)

    def add(self, when, voice, pitch, duration, level, pan=0, lag=0):
        rng = self.rng
        p = round(RATE * max(0.003, self.unit * when + lag + rng.normal(0, 0.004)))
        sec = duration * self.unit
        hz = 440 * 2 ** ((pitch - 69 + rng.normal(0, 0.017)) / 12)
        t = np.arange(round(sec * RATE)) / RATE
        end = t[-1] - t
        phase = t * TAU * hz
        if voice in ("strings", "harp", "bass"):
            x = orchard.note(pitch + rng.normal(0, 0.016), sec, voice, rng)
        elif voice in ("pipe", "reed"):
            # A little lip pressure and a rise to the centre of the note.
            reed = voice == "reed"
            q = phase + 0.45 * np.exp(-t / 0.026) + np.minimum(t * 4, 1) * 0.12 * np.sin(TAU * 5.13 * t)
            air = filt(rng.normal(size=len(t)), 650, 3850)
            x = np.sin(q) + (0.12 if reed else 0.24) * np.sin(2 * q) + (0.31 if reed else 0.058) * np.sin(3 * q)
            x += 0.072 * np.sin(5 * q) * reed + (0.046 + 0.12 * np.exp(-26 * t)) * air
            x *= (1 - np.exp(-t / 0.027)) * np.minimum(1, end / min(0.17, 0.42 * sec)) ** 1.2 * np.exp(-t * 0.36)
        elif voice == "stroke":
            # Downbow, with two quiet near-unison players following the leader.
            x = np.zeros_like(t)
            for detune, offset in [(-0.0032, 0.2), (0, 1.2), (0.0028, -0.92)]:
                ang = phase * (1 + detune) + offset + 0.115 * np.sin(TAU * 4.37 * t + offset)
                for j, g in enumerate([0.46, 0.245, 0.13, 0.082, 0.044, 0.026, 0.019, 0.012], 1):
                    x += g * np.sin(j * ang + 0.32 * j) * np.exp(-(0.18 + j * 0.42) * t)
            x += 0.085 * filt(rng.normal(size=len(t)), 600, 3600)
            x *= (1 - np.exp(-t / 0.024)) * np.minimum(1, end / min(0.124, 0.6 * sec)) ** 1.25
        elif voice == "drum":
            q = TAU * hz * (t + 0.010 * (1 - np.exp(-t / 0.019)))
            x = (np.sin(q) + 0.40 * np.sin(q * 1.56) + 0.19 * np.sin(q * 2.37)) * np.exp(-17 * t)
            x += 0.42 * filt(rng.normal(size=len(t)), 120, 1000) * np.exp(-37 * t)
            x *= (1 - np.exp(-t / 0.006)) * np.minimum(1, end / 0.037)
        elif voice == "brush":
            x = filt(rng.normal(size=len(t)), 3200, 7700)
            x *= np.minimum(1, t / 0.034) * np.exp(-17 * t) * np.minimum(1, end / 0.03)
        else:
            raise ValueError(voice)

        # Sustain through the bar line, including the seam of the loop.
        y = x * level * rng.uniform(0.946, 1.054)
        pan += rng.uniform(-0.028, 0.028)
        stereo = y[:, None] * np.sqrt([1 - pan, 1 + pan])
        length = min(len(y), len(self.out) - p)
        self.out[p : p + length] += stereo[:length]
        self.out[: len(y) - length] += stereo[length:]

    def finish(self, name):
        # Prime the filters with the end of the performance. Wrap the room
        # reflections too so they don't vanish on the next downbeat.
        y = self.out
        lead = RATE // 4
        dry = filt(np.concatenate((y[-lead:], y)).mean(1), 210, 5200)[lead:]
        for i in range(2):
            for d in self.rng.uniform(0.014, 0.095, 10):
                y[:, i] += np.roll(dry, round(RATE * d)) * 0.054 * self.rng.choice([-1, 1])
            t = np.arange(round(0.95 * RATE)) / RATE
            ir = self.rng.normal(size=len(t)) * np.exp(-t * 7.9) * np.minimum(t / 0.037, 1)
            ir[: round(RATE * 0.017)] = 0
            ir /= np.linalg.norm(ir)
            wet = sig.oaconvolve(dry, ir)
            y[:, i] += 0.192 * wet[: len(y)]
            y[: len(ir) - 1, i] += 0.192 * wet[len(y) :]
        y = filt(np.concatenate((y[-lead:], y)), 48, 10400)[lead:]
        y = np.tanh(y * 1.03).astype(np.float32)
        # Match the two pieces before the game's shared volume and fades.
        y *= 10 ** ((-24 - pyln.Meter(RATE).integrated_loudness(y)) / 20)
        assert np.isfinite(y).all() and np.max(abs(y)) < 0.75
        subprocess.run(
            [
                "ffmpeg",
                "-nostdin",
                "-loglevel",
                "error",
                "-y",
                "-f",
                "f32le",
                "-ar",
                str(RATE),
                "-ac",
                "2",
                "-i",
                "-",
                "-c:a",
                "libvorbis",
                "-q:a",
                "4",
                "-fflags",
                "+bitexact",
                str(DEST / (name + ".ogg")),
            ],
            input=y.astype("<f4", copy=False).tobytes(),
            check=True,
        )


# Each voicing gives the bass, its passing note, then the four upper pitches.
D = (38, 45, 54, 57, 62, 66)
A = (45, 40, 52, 57, 61, 64)
A_CS = (37, 40, 52, 57, 61, 64)
G = (43, 38, 55, 59, 62, 67)
BM = (35, 42, 54, 59, 62, 66)
EM = (40, 47, 55, 59, 64, 67)
D_FS = (42, 45, 54, 57, 62, 66)
SUS = (45, 40, 52, 57, 62, 64)


def hedge_run():
    """24 bars of 6/8 at 90 dotted quarter notes per minute."""
    score = Band(60 / 90 / 3, 24 * 6, 907)
    put = score.add
    # Root and inversions walk down, then the pipe and harp trade answers.
    chords = [D, A_CS, BM, G, D_FS, EM, SUS, A, G, D_FS, EM, BM, G, A, D, D_FS, EM, BM, G, D_FS, EM, G, SUS, A]
    tune = [
        [(0, 69, 2.1), (2, 66, 1), (3, 64, 1.75), (5, 62, 1.2)],
        [(0, 64, 3.2)],
        [(0, 66, 1.8), (2, 69, 1.1), (3, 71, 2.85)],
        [(1, 69, 1.8), (3, 67, 2.6)],
        [(0, 66, 2.2), (2.1, 62, 1.2), (3, 69, 2.35)],
        [(0, 67, 1.6), (2, 66, 1), (3, 64, 2.75)],
        [],
        [(3, 64, 1.65), (5, 66, 1)],
        [(0, 67, 2.4), (2, 71, 1.15), (3, 74, 2.55)],
        [(0, 69, 3.85)],
        [(1, 67, 1.8), (3, 64, 2.4)],
        [(0, 62, 2.2), (2, 64, 1), (3, 66, 2.3)],
        [(0, 71, 1.95), (2, 69, 1.1), (3, 67, 2.13)],
        [(0, 64, 2.32), (2, 61, 1.2), (3, 64, 2.25)],
        [(0, 62, 4.5)],
        [],
        [(3, 59, 1.6), (5, 64, 1)],
        [(0, 66, 2.9), (3, 62, 2.2)],
        [(1, 67, 1.8), (3, 71, 2.8)],
        [(0, 69, 3.8), (4, 66, 1.7)],
        [(0, 64, 2.5), (3, 67, 1.65), (5, 71, 1.0)],
        [(0, 74, 2.6), (3, 71, 2.1)],
        [(0, 69, 1.88), (2, 67, 1.0), (3, 64, 2.45)],
        [],
    ]
    for i, ((root, step, lo, mid, hi, top), melody) in enumerate(zip(chords, tune, strict=True)):
        k = i * 6
        put(k, "bass", root, 2.97, 0.219, -0.035)
        put(k, "strings", mid, 6.4, 0.061, 0.38)
        put(k + 0.08, "strings", hi, 5.85, 0.044, -0.47)
        put(k + 3.02, "bass", step, 2.18, 0.116, -0.01)
        put(k, "drum", 46, 1.45, 0.085)
        if i not in (15, 16):
            put(k + 3, "drum", 51, 1.2, 0.057)
            if i % 4 in (1, 3):
                put(k + 4.98, "drum", 55, 0.84, 0.029)
            for at, amp in [(1.90, 0.027), (4.82, 0.034)]:
                put(k + at, "brush", 60, 0.85, amp, 0.49)
        pattern = [
            (0, lo, 0.084),
            (1.03, mid, 0.093),
            (2.01, hi, 0.081),
            (3, top, 0.112),
            (4.02, hi, 0.076),
            (5, mid, 0.08),
        ]
        if i % 4 == 1:
            pattern = [
                (0, lo, 0.088),
                (1.12, hi, 0.089),
                (2.02, mid, 0.079),
                (3, top, 0.116),
                (4, hi, 0.081),
                (5, top, 0.067),
            ]
        if i in (6, 7, 15, 16, 22, 23):
            pattern = [
                (0, mid, 0.089),
                (1, hi, 0.11),
                (2, top, 0.088),
                (3, mid + 12, 0.133),
                (4, top, 0.083),
                (5, hi, 0.098),
            ]
        for j, (at, pitch, gain) in enumerate(pattern):
            put(k + at, "harp", pitch, 2.08, gain, -0.32 if j % 2 == 0 else 0.25)
        for at, pitch, span in melody:
            put(k + at, "pipe", pitch, span, 0.119 if span > 1.7 else 0.104, 0.135, 0.012)
    score.finish("hedge_run")


def bracken_march():
    """16 bars of 4/4 at 108 quarter notes per minute."""
    score = Band(60 / 108 / 2, 16 * 8, 641)
    put = score.add
    # Bow accents grouped 3 + 3 + 2. A reed takes the gaps. The second
    # phrase lets the harp lead before the bass walks down to the repeat.
    chords = [BM, G, D, A, BM, EM, SUS, D, G, D_FS, EM, A, D, A_CS, SUS, A]
    tune = [
        [(0.07, 66, 2.78), (3, 62, 1.8), (5, 61, 1.3), (6, 59, 2.05)],
        [(1, 62, 2.24), (3, 64, 1.25), (4, 67, 3.2)],
        [(0, 66, 3.55), (4, 69, 2.65)],
        [(0, 64, 3.66), (6, 61, 1.85)],
        [(0, 62, 1.7), (2, 66, 1.26), (3, 71, 2.56), (6, 69, 1.7)],
        [(0, 67, 3.0), (3, 64, 1.74), (5, 62, 1.1), (6, 64, 1.75)],
        [(0, 62, 2.7), (3, 61, 1.89), (5, 64, 2.15)],
        [(0, 62, 5.3)],
        [],
        [(3, 62, 2.25), (6, 66, 1.85)],
        [(0, 67, 2.32), (3, 64, 2.56), (6, 59, 1.85)],
        [(0, 61, 3.2), (5, 64, 1.4), (6, 69, 1.78)],
        [(0, 74, 3.2), (4, 69, 2.57)],
        [(0, 64, 2.25), (3, 61, 1.97), (6, 64, 1.75)],
        [(0, 62, 2.7), (3, 61, 1.75), (5, 64, 2.35)],
        [(0, 69, 2.65), (3, 64, 2.27)],
    ]
    for i, ((root, step, lo, mid, hi, top), melody) in enumerate(zip(chords, tune, strict=True)):
        k = i * 8
        put(k, "strings", lo, 8.15, 0.079, -0.38)
        put(k, "strings", mid, 7.5, 0.055, 0.47)
        put(k, "bass", root, 2.72, 0.191)
        put(k, "drum", 43, 1.6, 0.088, -0.02)
        put(k, "stroke", root + 12, 1.65, 0.147, -0.21, 0.009)
        put(k + 3, "bass", step, 2.54, 0.13)
        put(k + 6, "bass", root, 1.92, 0.137)
        # Resolve the suspended fourth to C-sharp on the second accent.
        if i not in (7, 8):
            for j, midi, dur, v in [
                (1, mid, 1.11, 0.069),
                (2, lo, 0.89, 0.087),
                (3, hi, 1.45, 0.122),
                (4.99, mid, 0.91, 0.079),
                (6, lo, 1.18, 0.129),
                (7, mid, 0.95, 0.068),
            ]:
                if chords[i] == SUS and midi == 62 and j >= 3:
                    midi = 61
                put(k + j, "stroke", midi, dur, v, -0.24, 0.007)
        for j, p, v in [(0.04, mid, 0.082), (1.99, top, 0.066), (3.08, mid, 0.094), (4, hi, 0.10), (6.02, top, 0.098)]:
            if chords[i] == SUS and p == 62 and j > 2:
                p = 61
            put(k + j, "harp", p, 2.46, v, 0.42)
        if i in (7, 8):
            for j, p in [(1, hi), (3, top), (5, mid + 12), (7, top)]:
                put(k + j, "harp", p, 2.33, 0.115, -0.24)
        put(k + 3, "drum", 52, 1.25, 0.057)
        put(k + 6, "drum", 47, 1.35, 0.079)
        for bt, amp in [(1.83, 0.021), (3.87, 0.029), (6.89, 0.019)]:
            put(k + bt, "brush", 60, 0.86, amp, -0.42)
        for at, pitch, span in melody:
            put(k + at, "reed", pitch, span, 0.116, 0.185, 0.009)
    score.finish("bracken_march")


if __name__ == "__main__":
    # At this render rate one unit passed to Orchard's instruments is a second.
    orchard.RATE = orchard.BEAT = RATE
    hedge_run()
    bracken_march()
