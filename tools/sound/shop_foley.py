"""Build the practice shop's original 48 kHz mono takes with NumPy and SciPy.

Run python tools/sound/shop_foley.py to render, or add --check to verify the
shipped PCM without writing. Rendered with NumPy 2.5.1 and SciPy 1.18.1.
No sample library, network or game RNG needed.
Timing in the recipes below is in milliseconds from the player's gesture.
"""

import argparse
from pathlib import Path

import numpy as np
from scipy.io import wavfile
from scipy.signal import butter, fftconvolve, lfilter, resample_poly, sosfilt


OUT = Path(__file__).resolve().parents[2] / "src" / "table" / "grove_shop_sound"
SR = 48000
TAU = 2 * np.pi


def samples(ms):
    return round(ms * SR / 1000)


def clock(ms):
    return np.arange(samples(ms)) * 1000 / SR


def band(x, lo, hi):
    return sosfilt(butter(2, (lo, hi), "bandpass", fs=SR, output="sos"), x)


def rms(x):
    return np.sqrt(np.mean(x**2))


def envelope(t, rise, fall):
    return (1 - np.exp(-t / rise)) * np.exp(-t / fall)


def loudness(x):
    # K-weighting biquads at 48 kHz, maximum ungated 400 ms per the audio spec.
    width = samples(400)
    y = lfilter(
        [1.53512485958697, -2.69169618940638, 1.19839281085285],
        [1.0, -1.69065929318241, 0.73248077421585],
        np.pad(x, (0, width)),
    )
    y = lfilter([1.0, -2.0, 1.0], [1.0, -1.99004745483398, 0.99007225036621], y)
    energy = np.cumsum(np.r_[0.0, y**2])
    return -0.691 + 10 * np.log10(np.max(energy[width:] - energy[:-width]) / width)


class Table:
    """Several points of contact on the same slab, in the same small room."""

    def __init__(self, ms, seed):
        self.rng = np.random.default_rng(seed)
        self.rand = self.rng.uniform
        self.x = np.zeros(samples(ms))

    def add(self, at, signal):
        start = samples(at + 1.6)
        part = self.x[start : start + len(signal)]
        part += signal[: len(part)]

    def dust(self, t, lo, hi):
        x = band(self.rng.normal(size=len(t)), lo, hi)
        return x / rms(x)

    def burst(self, at, gain, lo, hi, rise, decay):
        t = clock(6 * decay)
        self.add(at, gain * self.dust(t, lo, hi) * envelope(t, rise, decay))

    def modes(self, at, gain, hz, rise, modes):
        for ratio, amp, decay in modes:
            t = clock(6 * decay)
            phase = TAU * hz * ratio * t / 1000 + self.rand(-0.6, 0.6)
            self.add(at, gain * amp * envelope(t, rise, decay) * np.sin(phase))

    def wood(self, at, gain, size=1.0):
        # Impulse and loose grain over a few quickly damped soundboard modes.
        self.burst(at, gain * 0.22, 440, 3100 / size, 0.65, 4.9)
        self.burst(at, gain * 0.31, 146, 950 / size, 1.54, 9)
        self.burst(at + 1, gain * 0.33, 84, 460 / size, 2.9, 21)
        for f, amp, life in [(116, .43, 28), (178, .58, 21), (271, .4, 13),
                             (392, .34, 15), (525, .19, 8), (788, .12, 6)]:
            self.modes(at, gain * self.rand(.68, 1.23), f / size, 1.1, [(1, amp, life)])

    def brush(self, at, gain, ms, size=1.0):
        # Irregular stick-slip under a card edge. Uneven fibres pass underneath
        # more quickly in the middle of the stroke and slow as it settles.
        t = clock(ms)
        u = t / ms
        speed = np.sin(np.pi * u) ** 0.75
        force = speed * np.interp(u, np.linspace(0, 1, 15), self.rand(.52, 1.12, 15))
        grains = self.rng.normal(size=len(t)) * (self.rng.random(len(t)) < .045 + .14 * speed)
        rasp = np.zeros_like(t)
        for lo, hi, amp in [(175, 540, .35), (620, 1300, .4), (1680, 3150, .25),
                            (2970, 6200, .17), (6600, 12100, .092)]:
            colour = band(grains, lo / size, hi / size)
            rasp += amp * colour / rms(colour)
        self.add(at, gain * rasp * force)
        for offset in self.rand(.06, .9, 7):
            self.burst(at + ms * offset, gain * self.rand(.06, .24), 880, 6400, .23, 2.8)

    def fan(self, at, gain, ms, size=1.0):
        # Air just ahead of the paper, then a hiss sweeping up and away.
        t = clock(ms)
        u = t / ms
        pink = self.dust(t, 280 / size, 940 / size)
        silk = self.dust(t, 1190 / size, 3990 / size)
        air = self.dust(t, 4870 / size, 11400 / size)
        wave = .56 * pink * (1 - u) ** 1.4 + .32 * silk + .31 * air * u
        self.add(at, gain * wave * np.sin(np.pi * u) ** 1.3)
        self.brush(at + .09 * ms, gain * .6, ms * .77, size)

    def card(self, at, gain, size=1.0):
        # One corner catches, then the broad face seats and the free edge flexes.
        slap = at + self.rand(29, 48)
        self.burst(at, gain * .11, 1470, 7600, .5, 3)
        self.burst(at, gain * .18, 430, 1790, .76, 7)
        self.brush(at, gain * .114, slap - at + 28, 1.4)
        self.wood(slap, gain * .58, size * self.rand(.92, 1.08))
        self.burst(slap + 1, gain * .08, 1460, 9900, .55, 4.2)
        self.burst(slap + self.rand(13, 22), gain * .21, 830, 3840, .43, 5)
        self.brush(slap + 18, gain * .057, self.rand(59, 97), 1.25)

    def coin(self, at, gain, pitch, life=1):
        # The rim rings in close pairs. Each bounce damps sooner against the pile.
        self.burst(at, gain * .51, 1760, 9700, .15, 1.9)
        self.burst(at, gain * .26, 430, 2400, .2, 4.6)
        self.wood(at + .4, gain * .43, .74)
        modes = [(1117, .12, 10), (1898, .14, 13), (2840, .29, 49), (2905, .14, 34),
                 (4210, .14, 27), (5012, .12, 48), (5073, .095, 31), (6650, .10, 28),
                 (7730, .096, 39), (10193, .06, 32)]
        self.modes(at, gain, pitch, .32, [(f, v, d * life) for f, v, d in modes])

    def pay(self, at, gain):
        pitch = self.rand(.84, 1.02)
        self.coin(at, gain, pitch)
        self.coin(at + self.rand(24, 37), gain * .54, pitch * 1.31, .64)
        self.coin(at + self.rand(52, 66), gain * .19, pitch, .39)

    def pane(self, at, gain, hz, length=1.0):
        # Paired modes for a slightly wandering sustain. High modes die first.
        modes = [(1, .59, 234), (1.004, .30, 172), (2.01, .16, 117), (2.71, .13, 61),
                 (2.733, .09, 77), (4.23, .09, 53), (6.65, .037, 32), (8.37, .027, 27)]
        self.modes(at, gain, hz, 6.4, [(f, v, d * length) for f, v, d in modes])
        self.burst(at, gain * .095, 1340, 6500, 2.1, 4.5)
        self.burst(at, gain * .16, 270, 1800, 3, 12)

    def pluck(self, at, gain, hz):
        # A soft thumb against a string. Its upper harmonics disappear quickly.
        self.modes(at, gain, hz, 3.3, [
            (1, .83, 219), (2.002, .36, 169), (3.009, .16, 117), (4.02, .11, 84),
            (5.039, .083, 62), (6.063, .04, 52), (7.099, .04, 34),
        ])
        self.burst(at, gain * .13, 230, 1650, 1.6, 12)

    def finish(self, target, ring=False):
        t = clock(580 if ring else 190)
        # Multiple points of reflection, darker and less distinct with distance.
        ir = np.zeros_like(t)
        for delay, level in [(3.7, .14), (7.4, -.10), (12.1, .076), (21, .052)]:
            ir[samples(delay)] = level
        diffuse = self.dust(t, 145, 6740) * envelope(t, 11, 131 if ring else 44)
        ir += (.48 if ring else .21) * diffuse / np.linalg.norm(diffuse)
        x = self.x + fftconvolve(self.x, ir)[: len(self.x)]
        x = np.tanh(band(x, 65, 14600) * .73)
        fade = samples(192 if ring else 50)
        x[-fade:] *= np.linspace(1, 0, fade) ** 2
        x *= 10 ** ((target - loudness(x)) / 20)
        x *= min(1.0, .77 / np.max(np.abs(resample_poly(x, 4, 1))))
        return np.round(x * 32767).astype(np.int16)


def gesture(c, name):
    if name == "buy":
        c.pay(0, .52)
        c.brush(32, .074, c.rand(73, 124), 1.2)
        c.burst(c.rand(86, 115), .147, 390, 3600, .3, 5)
    elif name == "board":
        c.pay(0, .41)
        c.brush(15, .067, 92, 1.16)
        c.card(c.rand(62, 78), .78, 1.16)
    elif name == "place":
        c.card(0, .91, 1.07)
    elif name == "move":
        c.burst(0, .082, 310, 1480, 1, 6)
        ms = c.rand(78, 132)
        size = c.rand(1.21, 1.6)
        c.brush(0, .154, ms, size)
        c.burst(5, .112, 221, 590, 13, 32)
        c.burst(ms * .68, .102, 860, 3300, .45, 4)
        c.wood(ms * .71, .196, 1.12)
    elif name == "sell":
        c.burst(0, .11, 540, 2600, .46, 4)
        c.brush(0, .136, 142)
        c.coin(13, .46, c.rand(.96, 1.13))
        at = c.rand(63, 92)
        c.coin(at, .5, c.rand(.76, .84), .92)
        c.coin(at + 19, .13, 1.01, .52)
        pitch = c.rand(.86, .96)
        at += c.rand(50, 84)
        for delay, gain in [(0, .44), (37, .31), (63, .19), (80, .09), (92, .068)]:
            c.coin(at + delay, gain, pitch, .51 + gain)
    elif name == "refresh":
        c.burst(0, .057, 420, 2300, .63, 6)
        c.fan(0, .227, 139, 1.22)
        at = 72
        for i in range(5):
            at += c.rand(20, 34)
            c.brush(at, .106, 53, 1.18 - .071 * i)
            c.burst(at + 14, c.rand(.11, .215), 630, 4450, .29, 3)
            c.burst(at + 17, .151, 450, 940, .45, 4)
        c.fan(at + 4, .17, 88, .91)
        c.burst(at + 63, .14, 530, 3500, .22, 6)
        c.wood(at + 66, .108, .83)
    elif name == "freeze":
        c.burst(0, .028, 760, 5900, .42, 7)
        c.pane(0, .095, 880, .72)
        c.pane(28, .061, 1318.51, .67)
        c.pane(68, .035, 1760, .58)
        for _ in range(14):
            c.burst(c.rand(17, 173), .036, 2500, 10900, .08, 1.4)
    elif name == "thaw":
        c.burst(0, .029, 330, 3500, .49, 8)
        c.pane(0, .048, 1318.51, .22)
        c.pane(42, .071, 880, .31)
        c.pane(84, .087, 587.33, .37)
        c.brush(54, .02, 103, 1.25)
    elif name == "upgrade":
        c.wood(0, .145, 1.07)
        c.pluck(0, .24, 220)
        c.pane(9, .13, 440)
        c.pluck(115, .18, 293.66)
        c.pane(122, .17, 587.33)
        c.pane(230, .13, 880, 1.08)
    elif name == "keepsake":
        c.burst(0, .099, 450, 3330, .5, 7)
        c.brush(12, .022, 105, 1.16)
        c.pluck(0, .24, 146.83)
        c.pane(12, .12, 880)
        c.pane(134, .11, 739.99)
        c.pluck(240, .18, 220)
        c.pane(248, .139, 659.26, 1.11)
    elif name == "triple":
        c.wood(0, .164, .86)
        c.pluck(6, .23, 293.66)
        c.pane(11, .135, 587.33)
        c.pluck(115, .18, 369.99)
        c.pane(118, .13, 739.99)
        c.wood(231, .29, 1.17)
        c.pluck(239, .34, 146.83)
        c.pane(238, .19, 880, 1.23)
        c.pane(383, .09, 1174.66, 1.18)
    else:
        raise ValueError(name)


# Cue, takes, maximum duration, target momentary LUFS, seed.
BANK = [
    ("buy", 3, 320, -24.5, 1120),
    ("board", 3, 355, -23.5, 1130),
    ("place", 4, 270, -24.7, 1140),
    ("move", 4, 277, -29.3, 1150),
    ("sell", 3, 445, -23.3, 1160),
    ("refresh", 3, 467, -25.5, 1170),
    ("freeze", 1, 722, -27.0, 1180),
    ("thaw", 1, 554, -28.0, 1190),
    ("upgrade", 1, 1160, -20.3, 1200),
    ("keepsake", 1, 1230, -20.5, 1210),
    ("triple", 1, 1470, -18.7, 1220),
]


def main(check):
    for name, count, ms, target, seed in BANK:
        for i in range(count):
            c = Table(ms, seed + i)
            gesture(c, name)
            pcm = c.finish(target, ms > 500)
            path = OUT / (name + (f"_{i + 1}" if i else "") + ".wav")
            x = pcm / 32768.0
            peak = 20 * np.log10(np.max(np.abs(resample_poly(x, 4, 1))))
            level = loudness(x)
            onset = np.flatnonzero(abs(x) > .008)[0] * 1000 / SR
            assert peak < -1.2 and onset < 5 and x[0] == x[-1] == 0, path
            assert abs(level - target) < .1, path
            if check:
                rate, actual = wavfile.read(path)
                assert rate == SR and actual.dtype == np.int16, path
                assert np.array_equal(pcm, actual), path
            else:
                wavfile.write(path, SR, pcm)
            print(f"{path.stem:12} {ms:3} ms  {level:5.1f} LUFS  {peak:5.1f} dBTP  {onset:3.1f} ms")


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--check", action="store_true")
    main(parser.parse_args().check)
