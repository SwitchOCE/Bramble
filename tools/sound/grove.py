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


# The first two takes land on the flat face. The last two bounce on the rim.
# Pairs give the relative weights of the moving and stationary pieces. The
# player selects from these families using the actual exchange and pans it.
CONTACTS = {
    "hit_light": [(4, 2), (4, 4), (3, 4), (2, 4), (1, 3)],
    "hit_medium": [(13, 8), (9, 3), (10, 13), (6, 13), (3, 9)],
    "hit_heavy": [(18, 6), (18, 11), (12, 18), (9, 18), (4, 18)],
}


def modes(frequencies, levels, tails, rise=.0002):
    """Strike a cluster of non-harmonic modes with separate damping times."""
    t = axis(5 * max(tails))
    x = np.zeros_like(t)
    for f, a, tail in zip(frequencies, levels, tails, strict=True):
        wave = np.sin(2 * np.pi * f * t + RNG.uniform(-.36, .36))
        x += a * RNG.uniform(.67, 1.2) * wave * np.exp(-t / (tail * RNG.uniform(.85, 1.15)))
    return norm(x * (1 - np.exp(-t / rise)))


def piece(hz, damping):
    ratios = np.array([1, 1.72, 2.88, 3.67, 4.48, 5.73, 6.79, 8.13, 10, 12.13])
    freqs = ratios * hz * RNG.uniform(.978, 1.022, len(ratios))
    tails = damping * np.array([1, .7, .82, .32, .26, .37, .41, .21, .17, .15])
    return modes(freqs, [.76, .91, .66, .42, .35, .31, .21, .21, .14, .07], tails)


def tap(mix, at, hz, damping, level, i, pan=0):
    place(mix, piece(hz, damping), at, level, pan)
    fibre = sample("summon", i % 3, RNG.uniform(.65, 1.23), 650, 5200, .006, .037)
    place(mix, fibre, at + .0007, .4 * level, pan)


def board(mix, at, level, weight, i):
    # A common set of resonances ties all the pieces to the same surface.
    freqs = np.array([83, 114, 161, 198, 244, 303, 345, 475, 520, 638, 753, 971, 1191, 1478])
    amps = [.43, .8, .95, .74, .76, .45, .63, .32, .36, .25, .18, .15, .1, .08]
    tails = np.linspace(.059, .009, len(freqs)) * weight
    oak = modes(freqs * RNG.uniform(.985, 1.014), amps, tails, .00056)
    place(mix, oak, at, level)
    grain = sample("hit_medium", i % 5, RNG.uniform(.66, 1.13), 182, 1790, .005, .085)
    place(mix, grain, at + .002, .55 * level)


def contact(i, kind):
    moving, resting = CONTACTS[kind][i]
    heavy = kind == "hit_heavy"
    square = moving >= resting
    small = moving <= 4
    mix = np.zeros((round((.83 if heavy else .62) * RATE), 2))
    hz = RNG.uniform(335, 412) * np.clip((6 / moving)**.63, .63, 1.76)
    tap(mix, .0003, hz, RNG.uniform(.011, .026), .68 if square else .92, i)
    # A light attacker glances off the rim before the board answers.
    at = .0014 if square else RNG.uniform(.007, .022)
    mass = .68 * np.sqrt((moving + resting) / 21) + .32 * np.sqrt(moving / 13)
    weight = (1.35 if heavy else 1) * RNG.uniform(.75, 1.12)
    board(mix, at, mass * (.63 if small and not heavy else 1), weight, i)
    tick = sample("hit_light" if small else "hit_medium", i, .86 if square else 1.13, 1120, 6100, .001, .047)
    place(mix, tick, .001, .85 if heavy else .67)
    if heavy:
        # Keep the force of the slab underneath the contact, including on a glancing strike.
        place(mix, sample("hit_heavy", i, .98, 640, 5600, .004, .097), .001, .91)
        place(mix, sample("hit_heavy", i, .85, 52, 1240, 0, .2), .0002, 1.45)
        low = modes([65, 93, 146, 181], [1, .9, .46, .21], [.083, .082, .064, .058], .003)
        place(mix, low, .003, .73)
        tap(mix, RNG.uniform(.034, .06), RNG.uniform(214, 327), .023, .41, i)
        place(mix, sample("death", i % 4, .75, 430, 3140, .028, .102), .015, .32)
    elif moving * 2 < resting:
        place(mix, sample("hit_blocked", i % 3, .69, 1320, 4600, .007, .066), .003, .4)
        place(mix, piece(hz * .7, .018), .037, .34, -.14)
    elif not square:
        place(mix, sample("death", i % 4, .78, 594, 4400, .017, .097), .004, .47)
        place(mix, piece(314, .026), .014, .4, .09)
    else:
        place(mix, sample("destroy", i % 2, .88, 260, 4300, .003, .094), .004, .71)
        place(mix, piece(610, .013), .001, .29)
    if not square:
        bounce = RNG.uniform(.034, .056) if small else RNG.uniform(.016, .025)
        for j in range(2 + (resting > moving * 2)):
            level = (.69 if small else .32) * .59**j
            tap(mix, bounce, hz * RNG.uniform(1.08, 1.69), RNG.uniform(.008, .02), level, i + j + 1, .07)
            bounce += RNG.uniform(.018, .038) * .66**j
    elif small:
        tap(mix, RNG.uniform(.02, .046), hz * .78, .02, .38, i + 1, -.05)
    else:
        board(mix, RNG.uniform(.014, .037), .29 * np.sqrt(moving / 13), .55, i + 2)
    return mix


def noise(seconds, low, high):
    return norm(band(RNG.normal(size=round(RATE * seconds)), low, high))


def gesture(i, kind):
    if kind == "death":
        # Tip, roll along the rim, come to rest. Little hard contacts instead of a hiss.
        mix = np.zeros((round(.57 * RATE), 2))
        hz = RNG.uniform(300, 710)
        at, gap = .001, RNG.uniform(.023, .064)
        for j in range(2 + i % 3):
            level = .7 * .61**j
            tap(mix, at, hz * RNG.uniform(.92, 1.15), RNG.uniform(.009, .019), level, i + j, .028 * j)
            board(mix, at + .001, level * .47, .45, i)
            at += gap
            gap *= .67
        place(mix, sample("death", i, .62, 340, 3400, .014, .095), .004, .22)
    elif kind == "trigger":
        # A finger on the pane with a little breath around the pitch.
        mix = np.zeros((round(.69 * RATE), 2))
        t = axis(.46)
        hz = [740, 880, 660][i]
        for j, (f, level, tail) in enumerate([(hz, .18, .124), (hz * 2, .13, .149), (hz * 3, .07, .08)]):
            tone = np.sin(2 * np.pi * t * f) * .47 + noise(.46, f * .72, f * 1.4)
            swell = (1 - np.exp(-t / .023)) * np.exp(-t / tail)
            place(mix, tone * swell, .004 * j, level, .26 * (-1)**j)
        place(mix, sample("hit_blocked", i, .69, 1020, 4000, .019, .091), .002, .04, .21)
    else:
        mix = np.zeros((round(.36 * RATE), 2))
        t = axis(.146)
        place(mix, sample("summon", i, .62, 550, 2780, .019, .108), .003, .23, -.14)
        place(mix, piece(RNG.uniform(360, 540), .017), .001, .12, .14)
        place(mix, noise(.146, 295, 1810) * np.sin(np.pi * t / .146)**2, .007, .2, -.11)
    return mix


def oak_room(mix, kind):
    """Fixed early reflections across the table, then the larger room."""
    cutoff = {"death": 3030, "trigger": 3650, "lift": 2760}.get(kind, 4900)
    mix[:] = signal.sosfilt(signal.butter(2, [54, cutoff], "bandpass", fs=RATE, output="sos"), mix, axis=0)
    mono = mix.mean(axis=1)
    reflections = np.random.default_rng(143)
    t = axis(.66)
    for channel in range(2):
        ir = np.zeros(len(t))
        for ms, gain in [(4, .12), (10, -.09), (17, .11), (29, .07), (37, -.066), (50, .054), (66, .027)]:
            ir[round(48 * (ms + reflections.uniform(-1.75, 1.75)))] = gain
        tail = band(reflections.normal(size=len(t)), 135, 3590) * np.clip((t - .024) / .032, 0, 1) * np.exp(-t / .12)
        ir += .24 * tail / np.linalg.norm(tail)
        mix[:, channel] += signal.fftconvolve(mono, ir)[:len(mix)]


def destroy(i):
    # The original splintering and glass accent belongs to a full shatter.
    tune, scale, side = [(1.06, .86, -.18), (.92, 1.2, .14)][i]
    body = 112 * tune
    mix = np.zeros((round(.82 * scale**.48 * RATE), 2))
    place(mix, wood(body, .045 * scale), .0002, [.81, .45][i], side)
    place(mix, wood(body * .59, .079 * scale + .027, .003), .004, .86)
    place(mix, sample("destroy", i, .65 * tune, 110, 5000), .001, .75, -side)
    place(mix, sample("summon", i, .92 * tune, 385, 5400), .001, [.32, .53][i], -side)
    place(mix, brush(.128 * scale + .189, .023, 790, 177), 0, .57)
    place(mix, brush(.18 * scale, .029, 2300, 415), 0, .292, -side)
    if i == 0:
        place(mix, wood(body * 1.94, .021), .025, .38, -side)
        place(mix, sample("hit_blocked", i, .63 * tune, 704, 5300), .005, .35, -side)
        place(mix, glass(664 * tune, .047), .01, .12, side)
    else:
        scatter(mix, .004, .084 * scale, .31, side, 10, 1)
        place(mix, sample("death", i, .69, 750, 4800, .008), .013, .64, side)
        place(mix, wood(259 * tune, .028), .051, .22, -side)
    place(mix, sample("death", i, .66 * tune, 450, 4700, .021), .022, .42, side)
    scatter(mix, .026, .26, .26, side, 19, 3)
    place(mix, wood(113 * tune, .056), .075, .42, -side)
    place(mix, glass(544 * tune, .17), .022, .42)
    place(mix, sample("death", i, .66, 700, 5600), .068, .51, -side)
    return mix


def smaller(i, kind):
    tune = [1, .89, 1.12][i]
    side = [-.33, .44, -.25][i]
    length = .54 if kind == "summon" else .57
    mix = np.zeros((round(length * RATE), 2))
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


def master(mix, name, target, kind):
    if kind in CONTACTS or kind in ("death", "trigger", "lift"):
        oak_room(mix, kind)
    else:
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
    # Freeze the random stream at the original boundaries of the unchanged takes.
    # e4bf6c78 left one 32-bit draw in the cache at each boundary.
    offsets = {"destroy": 675768, "hit.blocked": 1071719, "win": 1539836}
    table = json.loads((ROOT / "assets/audio/cues.json").read_text(encoding="utf-8"))["cues"]
    order = [
        "hit.light", "hit.medium", "hit.heavy", "destroy", "death", "hit.blocked",
        "summon", "trigger", "lift", "win", "lose", "tie", "ability",
    ]
    for cue in order:
        if cue in offsets:
            RNG.bit_generator.state = np.random.PCG64(192).state
            RNG.bit_generator.advance(offsets[cue] - 1)
            RNG.integers(4)
        spec = table["fight." + cue]
        kind = cue.replace(".", "_")
        for i, source in enumerate(spec["files"]):
            name = Path(source).stem
            if kind in CONTACTS:
                mix = contact(i, kind)
            elif kind in ("death", "trigger", "lift"):
                mix = gesture(i, kind)
            elif kind == "destroy":
                mix = destroy(i)
            elif kind in ("win", "lose", "tie"):
                mix = result(kind)
            elif kind == "ability":
                mix = ability(i)
            else:
                mix = smaller(i, kind)
            soft = kind == "death" and i in (1, 2)
            target = spec["soft_take_m400_lufs" if soft else "target_m400_lufs"]
            yield name, master(mix, name, target, kind)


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
