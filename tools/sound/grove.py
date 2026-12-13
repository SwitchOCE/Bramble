"""Render the fight bank from Bramble's CC0 foley and original physical models.

Run python tools/sound/grove.py with NumPy and SciPy. Add --check to verify PCM.
The input is pinned in Git so re-rendering never processes yesterday's master.
For a shallow checkout use --source pointing at the original Wave 1/2 sfx folder.
"""
import argparse
import io
import json
import subprocess
import tarfile
from pathlib import Path

import numpy as np
from scipy import signal
from scipy.io import wavfile

ROOT = Path(__file__).resolve().parents[2]
SFX = Path("assets/audio/sfx")
ORIGINAL = "9308a3dda9a8702369dd6f0b9a9ff877f3c3d387"
RATE = 48000
BANK = {}
RNG = np.random.default_rng(192)


def load_bank(source):
    if source:
        for file in source.glob("*.wav"):
            rate, data = wavfile.read(file)
            assert rate == RATE and data.ndim == 1 and data.dtype == np.int16, file
            BANK[file.stem] = data / 32768.0
        return
    archive = subprocess.check_output(
        ["git", "archive", ORIGINAL, SFX.as_posix()], cwd=ROOT
    )
    with tarfile.open(fileobj=io.BytesIO(archive)) as tar:
        for member in tar.getmembers():
            if member.name.endswith(".wav"):
                rate, data = wavfile.read(io.BytesIO(tar.extractfile(member).read()))
                assert rate == RATE and data.ndim == 1
                BANK[Path(member.name).stem] = data / 32768.0


def axis(seconds):
    return np.arange(round(seconds * RATE)) / RATE


def band(x, low, high):
    return signal.sosfilt(signal.butter(2, [low, high], "bandpass", fs=RATE, output="sos"), x)


def norm(x):
    return x / max(np.max(np.abs(x)), 1e-9)


def sample(kind, i, speed, low, high, start=0, length=0.27):
    """Lift a piece of the original recording away from the old kick / bell."""
    raw = BANK[f"{kind}_{i + 1:02}"]
    t = axis(length)
    grains = np.interp((start + t * speed) * RATE, np.arange(len(raw)), raw, right=0)
    return norm(band(grains, low, high) * np.minimum(t / .001, 1) * np.minimum((length - t) / .016, 1))


def place(mix, x, at, gain, pan=0):
    start = round(at * RATE)
    part = mix[start:start + len(x)]
    part += x[:len(part), None] * gain * np.sqrt([1 - pan, 1 + pan])


def wood(hz, decay, strike=.0005):
    """Two coupled pieces, with short non-harmonic bending and edge resonances."""
    t = axis(.35)
    modes = [(1, 1, 1), (1.48, .65, .67), (2.74, .6, .57), (4.23, .44, .44),
             (5.83, .31, .33), (8.2, .26, .24), (12.7, .15, .17), (15.83, .11, .15)]
    x = np.zeros_like(t)
    for ratio, level, tail in modes:
        f = hz * ratio * RNG.uniform(.95, 1.05)
        x += level * np.sin(2 * np.pi * f * t + RNG.normal(0, .32)) * np.exp(-t / (tail * decay))
    return norm(x * (1 - np.exp(-t / strike)))


def glass(hz, decay=.10):
    """Leaded pane vibrating in close pairs with a fingertip damping the rim."""
    t = axis(decay * 6)
    x = np.zeros_like(t)
    for ratio, level, tail in [(1, .54, 1), (1.008, .35, .84), (1.41, .32, .41),
                               (2.51, .65, .62), (2.534, .28, .55), (4.12, .26, .27), (5.42, .1, .21)]:
        x += level * np.sin(2 * np.pi * hz * ratio * t) * np.exp(-t / (decay * tail))
    return norm(x * (1 - np.exp(-t / .0016)))


def brush(length, peak, start, end):
    t = axis(length)
    x = RNG.normal(size=len(t))
    # Shift the centre of the swish as the cloth peels off the wood.
    lo = norm(band(x, start * .48, start * 1.55))
    hi = norm(band(x, end * .52, end * 1.66))
    env = np.exp(-((t - peak) / np.where(t < peak, peak * .5, (length - peak) * .47))**2)
    return norm(((1 - t / length) * lo + hi * t / length) * env * np.minimum(t / .007, 1))


def scatter(mix, at, duration, weight, pan, count, gleam):
    """Fragments race away from the break, losing treble and momentum."""
    for j in range(count):
        u = RNG.random()**1.4
        t = at + duration * u
        level = weight * RNG.uniform(.2, 1) * (1 - u)**1.25
        skew = np.clip(pan * RNG.uniform(-2.3, 2.3), -.85, .85)
        timbre = RNG.integers(4)
        grain = sample("death", timbre, RNG.uniform(.48, 1.48), 510,
                      8100 - 4200 * u, RNG.uniform(.009, .093), RNG.uniform(.018, .044))
        place(mix, grain, t, level, skew)
        if j < gleam:
            place(mix, glass(RNG.uniform(880, 2110), RNG.uniform(.025, .085)), t, level * .65, -skew)


def resonant(hz, decay, rise):
    """Bowed glass harmonic with independent narrow strands and a cloud of overtones."""
    t = axis(decay * 5)
    x = np.zeros_like(t)
    for ratio, weight in [(1, .54), (1.501, .17), (2.006, .31), (2.988, .14), (4.17, .054)]:
        f = hz * ratio
        ph = RNG.random(4) * np.pi
        motion = 1.8 * np.sin(t * 12 + ph[0])
        for p in ph:
            x += weight * np.sin(2 * np.pi * (f + RNG.normal(0, 4)) * t + p + motion)
    return norm(x * np.exp(-t / decay) * (1 - np.exp(-t / rise)))


def strike(i, kind):
    w = ["hit_light", "hit_medium", "hit_heavy", "destroy"].index(kind)
    tune = [1.06, .92, 1.18, .97, .87][i]
    scale = [.86, 1.2, .62, 1, .74][i]
    duration = [.36, .52, .69, .82][w] * scale**.48
    mix = np.zeros((round(duration * RATE), 2))
    body = [202, 141, 94, 112][w] * tune
    side = [-.18, .14, .09, -.09, .21][i]
    # A nearer wooden rim, a lower board, and real fibres breaking under the weight.
    place(mix, wood(body, .045 * scale), .0002, [.81, .45, .58, .67, .41][i], side)
    place(mix, wood(body * .59, .079 * scale + .009 * w, .003), .004, .47 + .13 * w)
    place(mix, sample(kind, i, [.88, .77, .72, .65][w] * tune, 110, 5000), .001, .75, -side)
    place(mix, sample("summon", i % 3, .92 * tune, 385, 5400), .001, [.32, .53, .94, .5, .27][i], -side)
    # Air displaced by the falling card, the tone of its surface, then the room.
    place(mix, brush(.128 * scale + .063 * w, .023, 790, 177), 0, .33 + .08 * w)
    place(mix, brush(.18 * scale, .029, 2300, 415), 0, .19 + .034 * w, -side)
    if i in (0, 2):
        place(mix, wood(body * 1.94, .021), [.025, 0, .044][i], .38, -side)
        place(mix, sample("hit_blocked", i, .63 * tune, 704, 5300), .005, .35, -side)
        place(mix, glass(664 * tune, .047), .01, .12, side)
    else:
        scatter(mix, .004, .084 * scale, .31, side, 10, 1)
    if i in (1, 4):
        place(mix, sample("death", i % 4, .69, 750, 4800, .008), .013, .64, side)
        place(mix, wood(259 * tune, .028), .051, .22, -side)
    if i == 3:
        place(mix, sample("destroy", 1, .82, 130, 4100), .008, .53, side)
    if w > 1:
        place(mix, sample("death", i % 4, .66 * tune, 450, 4700, .021), .022, .42, side)
        scatter(mix, .026, .26, .26, side, 19, 3)
        place(mix, wood(113 * tune, .056), .075, .42, -side)
    if kind == "destroy":
        place(mix, glass(544 * tune, .17), .022, .42)
        place(mix, sample("death", i, .66, 700, 5600), .068, .51, -side)
    return mix


def smaller(i, kind):
    tune = [1, .89, 1.12, .95][i]
    side = [-.33, .44, -.25, .29][i]
    length = {"death":[.56, .75, .46, .69][i], "trigger": .65, "summon": .54,
              "lift": .38, "hit_blocked": .57}[kind]
    mix = np.zeros((round(length * RATE), 2))
    if kind == "death":
        # A brittle edge sometimes breaks. Others collapse softly into a settling cloud.
        dry = i in (1, 2)
        place(mix, sample(kind, i, .61 * tune, 260, 2840 if dry else 4460, .013), 0, .24)
        place(mix, wood([185, 147, 218, 162][i], .033, .001), .001, .35)
        place(mix, brush(length * .65, .048 * tune, 890 if dry else 1460, 225), 0, .51)
        place(mix, brush(length * .79, .064 * tune, 515, 176), 0, .37, side)
        scatter(mix, .002, length * .69, .19 if dry else .33, side, [31, 43, 26, 38][i], [3, 1, 0, 4][i])
        if dry:
            for channel in range(2):
                mix[:, channel] = band(mix[:, channel], 83, 1850)
        place(mix, resonant([330, 220, 440, 293.66][i], .087, .036), .006, .087, -side)
    if kind == "lift":
        scale = [.86, 1.32, 1][i]
        place(mix, brush(.175 * scale, .065 * scale, 316 * tune, 970 * tune), 0, .36, side * .4)
        place(mix, brush(.142 * scale, .05 * scale, 650, 190), .007, .36, -side * .36)
        place(mix, sample("summon", i, .58, 320, 4500, .022, .12), .001, .61, side)
        place(mix, wood(244 * tune, .019, .001), .003, .28, side)
    if kind == "trigger":
        hz = [880, 739.99, 659.25][i]
        place(mix, sample("hit_blocked", i, .74, 720, 4600, .021), 0, .23, side)
        place(mix, brush(.26, .035, 1120, 2620), 0, .32)
        place(mix, resonant(hz, .147, .048), .006, .21, side)
        place(mix, resonant(hz * 1.5, .138, .054), .017, .115, -side)
        place(mix, glass(hz, .112), .008, .19, -side)
    if kind == "summon":
        place(mix, sample(kind, i, .82 * tune, 490, 4600), .001, .48)
        place(mix, brush(.26, .078, 370, 1470), 0, .4)
        place(mix, wood(220 * tune, .036), .0002, .63, side)
        place(mix, wood(407 * tune, .033), .048, .32, -side)
        place(mix, resonant([440, 494, 330][i], .122, .038), .045, .26, -side)
    if kind == "hit_blocked":
        place(mix, wood(223 * tune, .044), .0004, .67)
        place(mix, sample(kind, i, .72 * tune, 260, 5500), .001, .63)
        place(mix, glass(731 * tune, .12), .003, .57, side)
        place(mix, glass(1030 * tune, .091), .024, .29, -side)
    return mix


def string(hz, decay):
    """Plucked courses. Position of the pick and stiff-string inharmonicity colour each note."""
    t = axis(decay * 5)
    contact = RNG.uniform(.12, .27)
    x = np.zeros_like(t)
    for k in range(1, min(48, int(11500 / hz))):
        f = hz * k * (1 + .000049 * k * k)
        envelope = np.exp(-t * (1 + .15 * k + .007 * k * k) / decay)
        x += np.sin(np.pi * k * contact) * np.sin(2 * np.pi * f * t) * envelope / k**1.19
    return norm(x * (1 - np.exp(-t / .0012)))


def result(kind):
    notes = {
        "win": [(0, 146.83), (.084, 220), (.165, 329.63), (.31, 440), (.336, 369.99), (.365, 587.33)],
        "lose": [(0, 146.83), (.036, 293.66), (.23, 220), (.36, 130.81), (.395, 195.998)],
        "tie": [(0, 146.83), (.050, 220), (.256, 293.66), (.274, 329.63)]
    }[kind]
    mix = np.zeros((round(1.65 * RATE), 2))
    place(mix, wood(123, .058), 0, .64)
    place(mix, sample("summon", 2, .71, 650, 4200), .001, .26)
    for j, (at, hz) in enumerate(notes):
        pan = RNG.uniform(-.32, .32)
        place(mix, string(hz, .36), at, .46, pan)
        place(mix, string(hz * 1.003, .31), at + .006, .29, -pan)
        place(mix, sample("summon", j % 3, 1.14, 1250, 6600, .022, .046), at, .13, pan)
    place(mix, glass(notes[-1][1] * 2, .23), notes[-1][0], .16, -.3)
    return mix


def ability(i):
    """A thorn flexes, then flicks a pair of short, taut strings over the board."""
    mix = np.zeros((round(.43 * RATE), 2))
    pan = [-.25, .17, .27][i]
    hz = [293.66, 220, 329.63][i]
    place(mix, sample("summon", i, 1.15, 650, 6200, .01, .093), .0002, .41)
    place(mix, wood(304 + 28 * i, .021), .0003, .56, -pan)
    place(mix, brush(.085, .013, 1600, 480), 0, .22)
    place(mix, string(hz, .084), .002, .54, pan)
    place(mix, string(hz * 1.503, .069), .023, .42, -pan)
    place(mix, glass(hz * 3, .046), .031, .17, pan)
    return mix


def room(mix, long):
    mono = mix.mean(axis=1)
    for i in range(2):
        t = axis(.77 if long else .29)
        ir = band(RNG.normal(size=len(t)), 165, 4300)
        ir *= np.exp(-t / (.19 if long else .082)) * np.clip((t - .011) / .019, 0, 1)
        ir *= (.40 if long else .36) / np.linalg.norm(ir)
        for ms, amp in [(8, .14), (13, -.1), (23, .09), (37, -.065)]:
            ir[round((ms + i * RNG.uniform(-2, 2)) * 48)] += amp
        mix[:, i] += signal.fftconvolve(mono, ir)[:len(mix)]


def m400(mix):
    # Standard K-weighting coefficients for 48 kHz.
    x = signal.lfilter([1.53512486, -2.69169619, 1.19839281], [1, -1.69065929, .73248077], mix, axis=0)
    x = signal.lfilter([1, -2, 1], [1, -1.99004745, .99007225], x, axis=0)
    n = 19200
    s = np.cumsum(np.pad(np.sum(x * x, axis=1), (n, n)))
    return -0.691 + 10 * np.log10(np.max(s[n:] - s[:-n]) / n)


def master(mix, name, target):
    room(mix, name.startswith("fight"))
    mix[-1800:] *= np.linspace(1, 0, 1800)[:, None]
    mix *= 10**((target - m400(mix)) / 20)
    # Round only the tallest peaks, then leave space for the next cue.
    for _ in range(3):
        magnitude = np.abs(mix)
        rounded = .59 + .17 * np.tanh((magnitude - .59) / .17)
        mix = np.sign(mix) * np.where(magnitude < .59, magnitude, rounded)
        mix *= 10**((target - m400(mix)) / 20)
    peak = np.max(np.abs(signal.resample_poly(mix, 4, 1, axis=0)))
    mix *= min(1, .83 / peak)
    pcm = np.int16(np.rint(mix * 32767))
    onset = np.flatnonzero(np.max(np.abs(pcm), axis=1) > .008 * 32768)[0] * 1000 / RATE
    assert onset <= 5 and not pcm[0].any() and not pcm[-1].any(), name
    assert abs(m400(mix) - target) < .1, name
    print(f"{name:17} {m400(mix):5.1f} LUFS  {20 * np.log10(min(.83, peak)):5.1f} dBTP  {onset:4.1f} ms")
    return pcm


def render():
    # A fixed order gives the same seeded variation independently of the cue table order.
    table = json.loads((ROOT / "assets/audio/cues.json").read_text(encoding="utf-8"))["cues"]
    order = [
        "hit.light", "hit.medium", "hit.heavy", "destroy", "death", "hit.blocked",
        "summon", "trigger", "lift", "win", "lose", "tie", "ability",
    ]
    for cue in order:
        spec = table["fight." + cue]
        kind = cue.replace(".", "_")
        for i, source in enumerate(spec["files"]):
            name = Path(source).stem
            if kind in ("hit_light", "hit_medium", "hit_heavy", "destroy"):
                mix = strike(i, kind)
            elif kind in ("win", "lose", "tie"):
                mix = result(kind)
            elif kind == "ability":
                mix = ability(i)
            else:
                mix = smaller(i, kind)
            soft = kind == "death" and i in (1, 2)
            target = spec["soft_take_m400_lufs" if soft else "target_m400_lufs"]
            yield name, master(mix, name, target)


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--source", type=Path, help="Original mono Wave 1/2 folder instead of Git")
    parser.add_argument("--out", type=Path, default=ROOT / SFX)
    parser.add_argument("--check", action="store_true", help="Verify the shipped PCM without writing it")
    args = parser.parse_args()
    load_bank(args.source)
    if not args.check:
        args.out.mkdir(parents=True, exist_ok=True)
    for name, pcm in render():
        path = args.out / (name + ".wav")
        if args.check:
            rate, actual = wavfile.read(path)
            assert rate == RATE and actual.dtype == np.int16 and np.array_equal(pcm, actual), path
        else:
            wavfile.write(path, RATE, pcm)


if __name__ == "__main__":
    main()
