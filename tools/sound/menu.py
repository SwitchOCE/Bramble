"""Render the practice menu's two gestures, or use --check to compare the PCM.

Original synthesis using the shop table's wood, paper and glass. Times in ms.
Run python tools/sound/menu.py with NumPy 2.5.1 and SciPy 1.18.1.
"""

import argparse
from pathlib import Path

import numpy as np
from scipy.io import wavfile
from scipy.signal import resample_poly

from shop_foley import SR, Table, loudness, samples

OUT = Path(__file__).resolve().parents[2] / "src" / "table" / "grove_menu_sound"


def edge(c, at, hz, gain):
    # A bent corner slips off the thumb. The wood responds more than the glass.
    c.wood(at, gain * .54, 336 / hz)
    c.burst(at, gain * .24, 1050, 6100, .32, 3.5)
    c.modes(at, gain, hz, 1.3, [(1, .92, 55), (2.03, .40, 26), (3.19, .23, 12)])


def deal():
    c = Table(635, 2850)
    edge(c, 0, 293.66, .22)
    c.fan(4, .086, 153, 1.24)
    edge(c, 92, 369.99, .145)
    c.brush(94, .075, 112, 1.18)
    c.card(149, .37, .86)
    c.pane(193, .143, 440, .57)
    return c


def retry():
    c = Table(635, 2851)
    # Draw the fan back into a stack. Reverse just the paper and its resonance,
    # so the click on press and the card that lands have clean forward attacks.
    c.fan(7, .088, 200, 1.16)
    c.pane(9, .105, 587.33, .35)
    n = samples(224)
    c.x[n:] = 0
    c.x[:n] = c.x[:n][::-1] * np.minimum(np.arange(n) / samples(26), 1)
    edge(c, 0, 440, .2)
    edge(c, 92, 369.99, .145)
    for at, size in [(140, 1), (173, 1.17), (197, 1.27)]:
        c.burst(at, .062, 710 / size, 5100 / size, .24, 3.6)
        c.wood(at, .06, size)
    c.card(193, .394, 1.13)
    c.pane(228, .173, 293.66, .565)
    return c


def main(check):
    for make in (deal, retry):
        path = OUT / (make.__name__ + ".wav")
        pcm = make().finish(-25.5, ring=True)
        x = pcm / 32768.0
        level = loudness(x)
        peak = 20 * np.log10(np.max(np.abs(resample_poly(x, 4, 1))))
        onset = np.flatnonzero(abs(x) > .008)[0] * 1000 / SR
        assert abs(level + 25.5) < .1 and peak < -3, path
        assert onset < 5 and x[0] == x[-1] == 0, path
        if check:
            rate, actual = wavfile.read(path)
            assert rate == SR and actual.dtype == np.int16 and np.array_equal(pcm, actual), path
        else:
            wavfile.write(path, SR, pcm)
        print(f"{path.stem:6} {level:5.1f} LUFS  {peak:5.1f} dBTP  {onset:3.1f} ms")


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--check", action="store_true")
    main(parser.parse_args().check)
