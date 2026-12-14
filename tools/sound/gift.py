"""Hand-me-down in three parts, synthesized with the practice table's materials.

Run python tools/sound/gift.py to render, or add --check to verify shipped PCM.
No recordings. NumPy 2.5.1 and SciPy 1.18.1. Times are in milliseconds.
"""

import argparse
from pathlib import Path

import numpy as np
from scipy.io import wavfile
from scipy.signal import resample_poly

from shop_foley import SR, Table, loudness

OUT = Path(__file__).resolve().parents[2] / "src" / "table" / "grove_gift_sound"


def send():
    # Felt on a thin wooden rib. The air opens a little as the bead leaves it.
    c = Table(325, 2120)
    c.wood(0, .31, .77)
    c.modes(0, .46, 440, 1.9, [(1, .88, 69), (1.99, .39, 34), (3.94, .29, 21),
                               (5.73, .14, 16), (8.25, .065, 8)])
    c.pane(6, .19, 880, .49)
    c.fan(8, .059, 142, .97)
    return c


def receive():
    # A softer contact on the leading. The two sides of the pane ring together.
    c = Table(585, 2121)
    c.wood(0, .28, .72)
    c.burst(2, .096, 1410, 6770, .61, 6.1)
    c.modes(0, .42, 587.33, 1.4, [(1, .92, 67), (2.01, .38, 34), (3.97, .30, 14)])
    c.pane(1, .37, 587.33, .85)
    c.pane(9, .24, 1174.66, .57)
    c.pane(28, .094, 1763.25, .44)
    c.modes(8, .3, 293.66, 3.1, [(1, .74, 95), (3, .46, 76), (5.02, .23, 27)])
    return c


def ring():
    # The pane vibrates in sympathy with a blow. Let the wooden attack sound first.
    c = Table(423, 2122)
    c.modes(16, .37, 587.33, 51, [(1, .62, 116), (1.008, .33, 96), (2.008, .41, 91),
                                (2.72, .26, 51), (4.11, .11, 43)])
    c.pane(69, .083, 1174.66, .52)
    c.modes(27, .25, 293.66, 35, [(1, .41, 75), (3, .35, 66), (7.1, .15, 45)])
    return c


def main(check):
    for make, target in [(send, -28.8), (receive, -25.8), (ring, -25.8)]:
        path = OUT / (make.__name__ + ".wav")
        pcm = make().finish(target, make is receive)
        x = pcm / 32768.0
        peak = 20 * np.log10(np.max(np.abs(resample_poly(x, 4, 1))))
        level = loudness(x)
        assert abs(level - target) < .1 and peak < -3 and x[0] == x[-1] == 0, path
        if check:
            rate, actual = wavfile.read(path)
            assert rate == SR and actual.dtype == np.int16 and np.array_equal(pcm, actual), path
        else:
            wavfile.write(path, SR, pcm)
        print(f"{path.stem:9} {level:5.1f} LUFS  {peak:5.1f} dBTP")


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--check", action="store_true")
    main(parser.parse_args().check)
