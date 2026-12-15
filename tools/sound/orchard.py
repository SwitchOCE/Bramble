"""Render Orchard Light, an original score for the Bramble table.

Use python3 tools/sound/orchard.py with NumPy and FFmpeg (libvorbis).
Only the resulting Ogg is needed to play. All sound is synthesized here.
The 32 bars of 4/4 last 96 seconds at 80 quarter notes per minute.
"""

import subprocess
from pathlib import Path

import numpy as np

RATE = 32000
BEAT = RATE * 60 // 80
BAR = 4 * BEAT
TAU = np.pi * 2
DEST = Path(__file__).resolve().parents[2] / "assets/audio/orchard_light.ogg"

# Root, low and high strings, then the harp's answering note. D major.
# Keep the common tones still while the bass walks under them.
VOICINGS = {
    "D": (38, 57, 66, 62),
    "G": (43, 59, 62, 67),
    "Bm": (35, 54, 62, 59),
    "A": (45, 57, 64, 61),
    "Em": (40, 55, 64, 59),
    "D/F#": (42, 57, 62, 66),
    "A/C#": (37, 57, 64, 61),
    "Asus": (45, 57, 62, 64),
}

# Each bar pairs a chord with flute notes on beats one and three. A lone
# note lasts three beats. Empty bars leave a gap between the phrases.
SCORE = [
    # Bars 1 to 8
    ("D", ()),
    ("G", ()),
    ("D/F#", (69, 66)),
    ("A", (64,)),
    ("Bm", (66, 69)),
    ("G", (71, 69)),
    ("Em", (67,)),
    ("Asus", ()),
    # Bars 9 to 16
    ("D", (66, 69)),
    ("A/C#", (73,)),
    ("Bm", (74, 71)),
    ("G", (69,)),
    ("D/F#", (66, 62)),
    ("Em", (64,)),
    ("Asus", ()),
    ("A", ()),
    # Bars 17 to 24
    ("G", (71, 74)),
    ("D/F#", (69,)),
    ("Em", (67, 64)),
    ("Bm", (66,)),
    ("G", ()),
    ("D/F#", ()),
    ("Em", (64, 67)),
    ("A", (69,)),
    # Bars 25 to 32
    ("D", (69, 66)),
    ("G", (67,)),
    ("Bm", (66, 62)),
    ("A", (64,)),
    ("G", ()),
    ("Em", (64, 67)),
    ("Asus", (64,)),
    ("D", (62,)),
]


def note(midi, beats, voice, rng):
    """The envelope, vibrato and overtones belong to one instrument."""
    t = np.arange(BEAT * beats) / RATE
    freq = 440 * 2 ** ((midi - 69) / 12)
    phase = TAU * freq * t
    end = t[-1] - t
    if voice in ("bass", "harp"):
        bass = voice == "bass"
        # Plucked strings lose their upper harmonics first. Include a little
        # unpitched finger noise, filtered to keep the shop clicks distinct.
        x = np.zeros_like(t)
        for harmonic, weight in enumerate([1, 0.55, 0.24, 0.12, 0.06, 0.04], 1):
            rate = (1.45 if bass else 1.9) * harmonic**0.68
            angle = phase * harmonic * (1 + 0.00004 * harmonic**2)
            x += weight * np.sin(angle + rng.uniform(-0.5, 0.5)) * np.exp(-rate * t)
        brush = np.convolve(rng.normal(size=len(t)), np.hanning(18) / 8, mode="same")
        x += 0.12 * np.exp(-60 * t) * brush
        return x * (1 - np.exp(-t / (0.02 if bass else 0.008))) * np.minimum(1, end / 0.11)
    if voice == "flute":
        # A narrow breath sound follows the pitch. The player settles into
        # the sustained note before a gentle vibrato appears.
        air = rng.normal(size=len(t))
        breath = np.convolve(air, np.hanning(13) / 6, mode="same")
        phase += 0.19 * np.exp(-t / 0.075) + 0.13 * np.minimum(1, t * 2) * np.sin(TAU * 4.7 * t)
        x = np.sin(phase) + 0.18 * np.sin(2 * phase) + 0.085 * np.sin(3 * phase)
        x += breath * (0.043 + 0.11 * np.exp(-t * 18))
        return x * (1 - np.exp(-t / 0.07)) * np.minimum(1, end / 0.4) ** 2 * np.exp(-t * 0.19)
    # Two soft bowed voices. Each has a gentle independent change of pitch.
    bow = phase + 0.33 * np.sin(TAU * rng.uniform(3.4, 4.2) * t)
    x = np.sin(bow) + 0.36 * np.sin(bow * 2) + 0.14 * np.sin(bow * 3)
    x += 0.57 * np.sin(phase * 1.0017 + 1.2)
    return x * np.sin(np.pi * t / t[-1]) ** 1.4


def arrange():
    rng = np.random.default_rng(291)
    out = np.zeros((len(SCORE) * BAR, 2), dtype=np.float32)

    def play(beat, pitch, beats, voice, level, pan):
        assert 0 <= beat < beat + beats <= 4
        start = (4 * bar + beat) * BEAT
        tone = note(pitch, beats, voice, rng) * level
        stereo = np.sqrt([1 - pan, 1 + pan])
        out[start : start + len(tone)] += tone[:, None] * stereo

    for bar, (chord, tune) in enumerate(SCORE):
        root, low, high, answer = VOICINGS[chord]
        final = bar == len(SCORE) - 1
        play(0, root, 3, "bass", 0.29, -0.05)
        play(0, low, 3 if final else 4, "strings", 0.088, -0.43)
        if 3 <= bar < 28:
            play(0, high, 4, "strings", 0.073, 0.49)
        if not final:
            play(2, answer, 2, "harp", 0.145, -0.25)
        # A quiet four-note pattern fills only the spaces between phrases.
        if not tune and bar % 4 != 3:
            play(1, low, 2, "harp", 0.087, -0.25)
            play(3, high, 1, "harp", 0.069, -0.25)
        for i, pitch in enumerate(tune):
            play(2 * i, pitch, 3 if len(tune) == 1 else 2, "flute", 0.118, 0.21)

    # Diffuse reflections use the same performance. Short taps are irregular
    # and low enough to fuse into the room. Leave the bar line free of echoes.
    dry = out.mean(axis=1)
    for channel in range(2):
        for delay in rng.uniform(0.024, 0.60, 48):
            offset = round(delay * RATE)
            gain = rng.choice([-1, 1]) * 0.082 * np.exp(-4.8 * delay)
            out[offset:, channel] += dry[:-offset] * gain
    return out * 0.22


if __name__ == "__main__":
    samples = arrange()
    assert len(samples) == 96 * RATE and np.max(np.abs(samples)) < 1
    assert np.all(samples[0] == 0) and np.all(samples[-RATE // 8 :] == 0)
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
            str(DEST),
        ],
        input=samples.astype("<f4").tobytes(),
        check=True,
    )
