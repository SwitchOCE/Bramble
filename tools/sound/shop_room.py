"""Make the practice shop's stereo enclosure, glass and calls from scratch.

Run python tools/sound/shop_room.py with NumPy, SciPy and ffmpeg (libvorbis).
The 24 kHz stereo assets are stored at 16 times playback level. See
grove_room_tone.gd for the random offsets, timing, gain and playback rate.
"""
import subprocess
from pathlib import Path

import numpy as np
from scipy.signal import butter, fftconvolve, sosfilt
from scipy.interpolate import PchipInterpolator


RATE = 24000
TAU = 2 * np.pi
rng = np.random.default_rng(151406)
rand = rng.uniform


def frames(seconds):
    return round(seconds * RATE)


def clock(seconds):
    return np.arange(frames(seconds)) / RATE


def unit(x):
    return x / np.sqrt(np.mean(x * x))


def noise(n, low, high, source=rng):
    filt = butter(2, [low, high], fs=RATE, btype="bandpass", output="sos")
    return unit(sosfilt(filt, source.normal(size=n)))


def drift(t, gap, a, b):
    count = max(4, round(t[-1] / gap) + 1)
    return PchipInterpolator(np.linspace(0, t[-1], count), rand(a, b, count))(t)


def pan(x, pos):
    return np.column_stack([x * np.sqrt(1 - pos), x * np.sqrt(1 + pos)])


def add(out, at, sound):
    part = out[frames(at):frames(at) + len(sound)]
    part += sound[:len(part)]


def splice(x, seconds):
    """Continue through zero, crossfading only low, diffuse air across the join."""
    n = frames(seconds)
    a = np.linspace(0, np.pi/2, n)[:, None]
    x[:n] = x[:n] * np.sin(a) + x[-n:] * np.cos(a)
    return x[:-n]


def canopy():
    t = clock(44)
    breeze = drift(t, 3, .42, 1.3) * drift(t, .36, .82, 1.08)
    x = np.zeros((len(t), 2))
    # Near the floor the sides agree. Higher up the air moves independently
    # around the eaves, and the occasional branch moves through the opening.
    for lo, hi, gain, movement in [(56, 139, .72, .09), (123, 266, .58, .26),
                                   (244, 497, .39, .45), (458, 926, .2, .54),
                                   (840, 1760, .13, .77), (1390, 3860, .044, .82)]:
        for side in [-1, 1]:
            body = noise(len(t), lo, hi) * drift(t, rand(.6, 1.7), .42, 1.12)
            body *= (breeze ** movement) * drift(t, 4.8, .57, 1.22)
            x += pan(gain * body, side * movement)
    scatter = np.random.default_rng(94)
    for at, duration, side in [(3.4, 2.4, -.54), (7.6, 4.1, .35), (14, 1.4, -.28),
                                (18, 4.7, -.64), (21.5, 1.9, -.36), (30.9, 3.7, .54),
                                (36.1, .8, .38)]:
        u = clock(duration)
        edge = np.sin(np.pi * u / duration) ** 1.45 * drift(u, .32, .51, .91)
        leaves = noise(len(u), 630, 1570) * .25 + noise(len(u), 1230, 3420) * .099
        for _ in range(round(duration * 34)):
            a = clock(rand(.012, .105))
            flutter = np.maximum(0, np.sin(np.pi * a / a[-1]))**1.5 * noise(len(a), rand(700, 2000), rand(2400, 5700))
            add(leaves, rand(0, duration), flutter * rand(.028, .133))
        # Scatter any individual dry crackle back into the canopy.
        tap = clock(.62)
        ir = noise(len(tap), 550, 2500, scatter) * np.exp(-tap * 8.2) * (1 - np.exp(-tap * 45))
        reflected = fftconvolve(edge * leaves, ir)
        add(x, at, pan(edge * leaves * .65, side + .17 * u / duration))
        add(x, at, pan(unit(reflected) * .057, -side * .68))
    return unit(splice(x, 3)) * .0058


def glass():
    # Woolly resonances ring up at slightly different rates, then fall away.
    # Detune pairs of partials by a fraction of a Hz to let the light move.
    x = np.zeros((frames(47), 2))
    for at, duration, hz, gain, side in [
        (0, 11, 146.83, 1, -.1), (2.6, 10.7, 220, .76, .18), (5, 5.5, 659.25, .16, -.45),
        (14, 9, 110, .72, -.1), (16, 8.1, 329.63, .38, .24),
        (20, 7.7, 293.66, .48, -.31), (27, 12, 146.83, .93, .04),
        (31, 8.6, 440, .28, .33), (36.5, 8.7, 220, .47, -.14)]:
        t = clock(duration)
        for h, amp in [(1, 1), (2, .39), (3, .18), (4.006, .077), (6.002, .03)]:
            for s in [-1, 1]:
                f = h * hz * (1 + rand(-.0019, .0019) + drift(t, 1.9, -.001, .001))
                phase = TAU * np.cumsum(f) / RATE + rand(-3, 3)
                env = np.sin(np.pi * t / duration)**rand(1.35, 3.2) * drift(t, 1.7, .58, .91)
                breath = noise(len(t), h * hz * .982, h * hz * 1.018)
                add(x, at, pan((np.sin(phase) + breath * .22) * gain * amp * env, side + s * .33))
    return unit(x) * .004


# Swallow, fluted blackbird and two more distant answers.
CALLS = [
    (-.51, [(0, .12, [1800, 2260, 2480, 2180], .54),
            (.15, .19, [1820, 2120, 2170, 1890, 1410], .85),
            (.56, .097, [1570, 2100, 2380], .44),
            (.697, .086, [1770, 2380, 2050], .41)]),
    (.48, [(0, .216, [1290, 1670, 1720, 1750, 2070, 1790], .84),
           (.306, .155, [1700, 1490, 1380, 1300, 1100], .77),
           (.55, .082, [1580, 1910, 2100], .57),
           (.65, .116, [1990, 1820, 1340], .51)]),
    (-.33, [(0, .136, [2400, 3050, 2860, 2210], .42),
            (.214, .176, [2100, 2950, 2390, 1900], .53),
            (.42, .087, [2010, 2580, 1780], .31),
            (1.32, .099, [2180, 3120, 2800, 2270], .27)]),
    (.36, [(0, .197, [1910, 1640, 1650, 1710, 1860], .79),
           (.25, .116, [1610, 1800, 2100, 2600], .55),
           (.424, .108, [2210, 1800, 1780, 1690], .48),
           (.8, .087, [2390, 2500, 1890], .37),
           (.915, .122, [1880, 2230, 2410, 2210], .42)]),
]


def bird(side, notes):
    x = np.zeros(frames(notes[-1][0] + notes[-1][1] + 1.4))
    for at, duration, contour, amp in notes:
        t = clock(duration)
        pitch = PchipInterpolator(np.linspace(0, duration, len(contour)), contour)(t)
        pitch *= 1 + .013 * np.sin(TAU * rand(22, 44) * t) + drift(t, .008, -.01, .01)
        phase = TAU * np.cumsum(pitch) / RATE
        env = np.sin(np.pi * (t / duration)**.77)**.85
        breath = noise(len(t), 1350, 3300)
        voice = np.sin(phase) + .067 * np.sin(2*phase) + .035 * breath
        add(x, at, amp * voice * env * drift(t, .02, .63, 1))
    # Diffuse reflections from the other side of the opening arrive late.
    result = pan(x, side)
    t = clock(1.35)
    for channel in range(2):
        ir = noise(len(t), 650, 2500) * np.exp(-t * 5.5) * (1 - np.exp(-t * 34))
        echo = fftconvolve(x, ir)[:len(x)]
        result[:, channel] += echo * np.linalg.norm(x) / np.linalg.norm(echo) * .9
    return result * .011


def render():
    yield "canopy", canopy()
    yield "glass", glass()
    for i, call in enumerate(CALLS):
        yield f"call_{i}", bird(*call)


def write(out):
    out.mkdir(parents=True, exist_ok=True)
    for name, x in render():
        assert np.isfinite(x).all() and np.max(np.abs(x)) < 1/16
        path = out / f"{name}.ogg"
        subprocess.run(["ffmpeg", "-loglevel", "error", "-y", "-f", "f32le", "-ar", str(RATE),
                        "-ac", "2", "-i", "-", "-c:a", "libvorbis", "-q:a", "6", "-fflags", "+bitexact", str(path)],
                       input=(x * 16).astype("<f4").tobytes(), check=True)
        print(path.name, path.stat().st_size)


if __name__ == "__main__":
    write(Path(__file__).resolve().parents[2] / "src" / "table" / "grove_room_tone")
