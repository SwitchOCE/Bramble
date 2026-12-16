"""Render the three card contacts from hash-checked CC0 previews. See assets/audio/sfx/SOURCES.md."""

import argparse
import hashlib
import io
from pathlib import Path

import numpy as np
import pyloudnorm as ln
import soundfile as sf
from scipy import signal

RATE = 48_000
CONTACT = 7_680
SPLIT = CONTACT - 240  # Leave 5 ms of the attack in the independently triggered hit.
TIME = (np.arange(RATE) - CONTACT) / 48  # ms relative to contact
METER = ln.Meter(RATE)
OUT = Path(__file__).resolve().parents[2] / "assets/audio/sfx"
# Freesound IDs and SHA-256 of the high-quality MP3 previews.
SOURCES = {
    235556: "f7a12d2d86cc14561f0101147a8b25c749c9dbb2509ecf9c52d7dac8b9be703c",
    445527: "22373d94b3a9e0693226d79e1320ad653b362b284fbaf21072e1f95feb9798b8",
    447926: "721b1b824654f3f670dc5c3900f17bdc670a6197b7899babe78199db95e8fb16",
    481106: "4dfcba9e992ba1256853272b9dba4d86530f2ad8e5707be48dd72cb1cfcf2d4b",
    521010: "5bb8d2035d9f9d6f26ddc7f2e7d6f213de61bcbdd2b9e600649448642e6639ed",
    544268: "183d71dbe9a5648c406d8029a4e8daf43676ab505baf6658c480c0c165177308",
    545545: "4faea6c9fca2fd93b266db4a62ad0690b610eb779dbe15c18b4783f097d50fe6",
    564128: "b45f9daaab4e567e6588546627470eaa6413530b2d68c2db6005bcb53b6fa5a9",
    836521: "6b36f13d01693e43fee6628e5c9c220f8404b5f87faadfe8fe33f0634bed1a62",
}
REFLECTIONS = [(8, 0.83, 0.36), (12, 0.22, 0.74), (19, 0.5, 0.12), (23, 0.16, 0.44), (32, 0.38, 0.16), (37, 0.15, 0.29)]


def source(folder, number):
    path = folder / f"{number}.mp3"
    if hashlib.sha256(path.read_bytes()).hexdigest() != SOURCES[number]:
        raise ValueError(f"Unexpected recording: {path}")
    x, rate = sf.read(path, always_2d=True)
    if x.shape[1] == 1:
        x = x.repeat(2, axis=1)
    if rate != RATE:
        factor = np.gcd(rate, RATE)
        x = signal.resample_poly(x, RATE // factor, rate // factor, axis=0)
    return x


def bounce(x):
    """Keep the original intermediate quantization for the foley cuts, stems and masters."""
    buf = io.BytesIO()
    sf.write(buf, x, RATE, format="WAV", subtype="PCM_24")
    buf.seek(0)
    return sf.read(buf)[0]


def cut(source_audio, ms):
    """A level-matched 600 ms foley excerpt with 100 ms of preroll."""
    at = ms * 48
    x = source_audio[at - 4800 : at + 24000].copy()
    x[:576] *= np.sin(np.linspace(0, np.pi / 2, 576))[:, None] ** 2
    x[-2304:] *= np.cos(np.linspace(0, np.pi / 2, 2304))[:, None] ** 2
    return bounce(x * db(-METER.integrated_loudness(x[2400:21600])) * db(-23.5))


def db(d):
    return 10 ** (d / 20)


def level(x):
    return METER.integrated_loudness(x[4800:24000])


def match(x, target):
    return x * db(target - level(x))


def width(x, side=0):
    if x.ndim == 1:
        return np.stack([x, x], axis=1)
    return side * x + (1 - side) * x.mean(axis=1)[:, None]


def envelope(*points):
    return np.interp(TIME, *zip(*points, strict=True))[:, None]


def play(x, origin, speed=1, delay=0):
    """Place a source marker (ms) at delay (ms) relative to contact."""
    positions = (origin + (TIME - delay) * speed) * 48
    indices = np.arange(len(x))
    return np.stack([np.interp(positions, indices, channel, left=0, right=0) for channel in x.T], axis=1)


def band(x, low, high):
    return signal.sosfilt(signal.butter(3, [low, high], "bandpass", fs=RATE, output="sos"), x, axis=0)


def saturate(x, drive, bias=0):
    y = signal.resample_poly(x, 3, 1, axis=0)
    amount = drive / np.max(abs(y))
    return signal.resample_poly((np.tanh(amount * y + bias) - np.tanh(bias)) / amount, 1, 3, axis=0)


def compressor(x, rms_samples, ratio, attack_ms):
    """Linked gain curve. Preserve the initial snap and ease back over 76 ms."""
    a = np.exp(-1 / rms_samples)
    rms = np.sqrt(signal.lfilter([1 - a], [1, -a], np.mean(x * x, axis=1)))
    reduction = np.maximum(0, 20 * np.log10(1e-9 + rms) + 21) * ratio
    result = np.empty_like(rms)
    gain = 0
    for i, value in enumerate(reduction):
        gain += (value - gain) * (1 - np.exp(-1 / (48 * (attack_ms if value > gain else 76))))
        result[i] = gain
    return db(-result[:, None])


def early(x):
    return sum(play(x, 160, 1, delay) * [left, right] for delay, left, right in REFLECTIONS)


def diffuse(feed, rng, frames, decay, spread, delay):
    t = np.arange(frames) / 48
    ir = rng.normal(size=(frames, 3)) * np.exp(-6.91 * t[:, None] / decay)
    y = signal.fftconvolve(feed, ir[:, :2] + spread * ir[:, 2, None], axes=0)[:RATE]
    return play(y, 160, 1, delay)


def table(wood, bass):
    """Slow the hollow board under load. Fill the gap before the table resonance."""
    q = np.maximum(TIME - 4, 0)
    pos = 0.456 * q + 0.439 * 47 * (1 - np.exp(-q / 47))
    board = np.interp((98 + pos) * 48, np.arange(len(wood)), wood.mean(1), left=0, right=0)
    board = band(width(board), 51, 218) * envelope(
        (4, 0), (18, 0.19), (42, 0.56), (81, 0.98), (125, 1), (166, 0.84), (215, 0.13), (260, 0)
    )
    bass = band(play(width(bass), 99, 0.855, 71), 40, 111) * envelope(
        (6, 0), (38, 0.15), (68, 1), (114, 0.89), (166, 0.37), (215, 0)
    )
    bridge = band(play(width(wood), 100, 0.57, 39), 61, 157) * envelope((33, 0), (44, 0.2), (62, 1), (83, 0.4), (99, 0))
    # Invert a layer if the shared frequencies would otherwise cancel.
    if np.sum(board * bass) < 0:
        bass = -bass
    mass = match(board, -28) + match(bass, -30)
    if np.sum(mass * bridge) < 0:
        bridge = -bridge
    mass += match(bridge, -34.2)
    harmonics = band(saturate(mass, 3.6, 0.48), 154, 640)
    return match(saturate(mass, 1.6), -25) + match(harmonics, -34)


def landing(deck, leather, wood, bass):
    """Print the six stems that Riffle reshapes."""
    slide = width(band(play(deck, 56810, 0.47), 710, 6600), 0.5) * envelope(
        (-132, 0), (-92, 0.18), (-44, 0.59), (-13, 1), (2, 0.13), (11, 0)
    )
    tail = width(band(play(deck, 63385, 0.61, 91), 1200, 7500), 0.68) * envelope(
        (54, 0), (108, 1), (176, 0.55), (244, 0)
    )
    paper = slide * db(-39 - METER.integrated_loudness(slide[:19200])) + match(tail, -39)

    edge = band(play(cut(deck, 38110), 100, 0.945, 2.6), 480, 10300) * envelope((-10, 0), (-3, 1), (16, 1), (58, 0))
    flex = band(play(deck, 43765, 0.82, 11), 800, 9200) * envelope((-3, 0), (16, 0.8), (42, 1), (91, 0))
    grain = width(band(play(deck, 56592, 0.76, 32), 2850, 9400), 0.8)
    grain *= envelope((-8, 0), (5, 0.23), (24, 0.96), (43, 1), (67, 0.59), (96, 0.19), (145, 0))
    face = (
        match(width(saturate(edge, 2.65), 0.52), -29.6)
        + match(width(saturate(flex, 2.1), 0.6), -31.4)
        + match(grain, -34.7)
    )

    pad = band(width(play(leather, 100, 0.865, 1.5)), 128, 1550) * envelope(
        (-7, 0), (0, 0.86), (16, 1), (57, 0.93), (120, 0)
    )
    pad = match(saturate(pad, 2, 0.11), -28)
    body = table(wood, bass)
    reply = band(play(pad + 0.75 * face, 160, 0.865, 77), 164, 2570) * envelope(
        (72, 0), (85, 0.8), (95, 1), (145, 0.66), (185, 0)
    )
    reply = match(width(saturate(reply, 1.85), 0.4), -32.1)

    feed = width(face + 0.84 * pad + 0.33 * body + 0.76 * reply)
    rng = np.random.default_rng(98)
    room = match(diffuse(band(feed, 185, 1760), rng, 30720, 630, 0.53, 22), -33)
    room += match(diffuse(band(feed, 1700, 6400), rng, 30720, 360, 0.53, 22), -37.4)
    room *= envelope((0, 0.22), (45, 0.56), (88, 1), (195, 1), (460, 0.65), (645, 0))
    room += match(early(band(feed, 250, 5200)), -37.8)

    stems = (paper, face, pad, body, reply, room)
    mix = sum(stems)
    curve = compressor(mix, 240, 0.39, 12)
    curve *= db(-21 - level(mix * curve))
    return [bounce(stem * curve) for stem in stems]


def piece(x, origin, rate, peak, start, end, lo, hi, drive):
    z = band(play(x, origin, rate, peak), lo, hi)
    z *= envelope((start, 0), (start + min(9, (peak - start) * 0.6), 1), (end - 12, 0.75), (end, 0))
    return width(saturate(z, drive), 0.53)


def riffle(deck, crunch, leather, wood, bass):
    """Long pickup, uneven creases, and one dark reply."""
    paper, face, pad, body, reply, room = landing(deck, leather, wood, bass)
    paper = play(paper, 160, 0.87) * envelope(
        (-160, 0), (-134, db(3.7)), (-43, db(3.7)), (-9, db(3.7 * 0.55)), (9, 1), (30, 1), (125, db(-1))
    )
    pull = band(play(deck, 56680, 0.87 * 0.45, -32), 660, 5250)
    pull *= envelope((-152, 0), (-102, 0.26), (-58, 0.7), (-24, 1), (-9, 0.35), (1, 0))
    paper += pull * db(-47 + 3.7 - METER.integrated_loudness(pull[:19200]))
    edge = piece(deck, 21164, 1.038 * 0.95, 2, -6, 83, 530, 8300, 2.2)
    face = match(play(face, 160, 1.038) + match(edge, -32), -27.25)
    pad = play(pad, 160, 1.043, -1.2)
    body = play(body, 160, 1.048, -3.8)
    reply = play(reply, 160, 1, -10) * db(-0.8)
    room = play(room, 160, 0.935)

    def crease(origin, rate, peak, start, end):
        z = piece(crunch, origin, rate, peak, start, end, 440, 4640, 2.8)
        return match(z, -33) + match(saturate(band(z, 650, 2080), 2.15), -38)

    texture = match(crease(4339, 0.695, 54, 9, 108) + match(crease(3522, 0.73, 27, 5, 70), -36), -30.1)
    texture += play(band(texture, 480, 2700), 160, 0.965, 13) * [0.17, 0.06] + play(
        band(texture, 520, 3900), 160, 0.94, 22
    ) * [0.04, 0.14]
    mix = paper + face + pad + body + reply + room + texture
    mid = band(mix, 340, 2550)
    return match(mix + 0.19 * (saturate(mid, 2.6) - mid), -21)


def shape(x, origin, speed, delay, low, high, target, points, side=0.46, drive=2.55):
    y = band(play(x, origin, speed, delay), low, high) * envelope(*points)
    y = width(saturate(y, drive, 0.12), side)
    y = y * 0.66 / np.max(abs(y))
    return y * db(target - METER.integrated_loudness(y[:19200])) if delay < 0 else match(y, target)


def transient(x, origin, speed, delay, low, high, target, length=80, side=0.42, drive=2.5):
    points = [(delay - 7, 0), (delay - 1, 1), (delay + 0.36 * length, 0.93), (delay + length, 0)]
    return shape(x, origin, speed, delay, low, high, target, points, side, drive)


def finish(face, low, other, seed, tail, volume, predelay):
    """A centred thud, its upper harmonics and the same table reflections in both takes."""
    mass = width(low)
    body = match(saturate(mass, 1.85, 0.12), -26.1) + match(band(saturate(mass, 4.3, 0.55), 150, 612), -34.8)
    feed = band(width(face, 0.15), 245, 4100)
    room = diffuse(feed, np.random.default_rng(seed), 48 * tail, tail, 0.48, predelay)
    room *= envelope((0, 0.16), (50, 0.6), (84, 1), (245, 1), (550, 0))
    mix = face + body + other + match(early(feed), -38.4) + match(room, volume)
    return match(mix * compressor(mix, 192, 0.41, 10), -21)


def palm(deck, crunch, leather, wood, box, fibre):
    """Leather arrives first. Fold the paper over it and let the fibres spring back."""
    pad = transient(leather, 101, 0.715, 1, 107, 2020, -27.1, 107, 0, 2.1)
    edge = transient(deck, 49622, 0.835, 6, 530, 8500, -29.6, 82)
    fold = shape(crunch, 2694, 0.67, 36, 490, 4200, -29.8, [(6, 0), (16, 0.67), (36, 1), (97, 0.7), (112, 0)], 0.5, 3.1)
    heel = transient(box, 104, 0.815, 3, 132, 765, -33.4, 85, 0.12)
    low = shape(
        wood, 101, 0.61, 12, 50, 198, -26, [(-2, 0), (16, 0.63), (48, 0.98), (105, 1), (153, 0.37), (190, 0)], 0, 1.45
    )
    spring = shape(deck, 58216, 0.48, 106, 1300, 6100, -38.8, [(35, 0), (67, 0.28), (95, 1), (154, 0)], 0.59)
    snap = transient(fibre, 518, 0.51, 58, 735, 4400, -36.2, 30)
    return finish(pad + edge + heel + fold + snap, low, spring, 20, 396, -34.4, 13)


def flick(deck, crunch, mitt, block):
    """A double pickup and a quick, higher return."""
    lead = shape(deck, 69589, 0.69, -19, 960, 6800, -34.6, [(-70, 0), (-44, 0.23), (-29, 1), (-14, 0.43), (0, 0)], 0.61)
    drag = shape(deck, 62356, 0.83, -5, 1200, 7100, -39, [(-25, 0), (-7, 1), (6, 0)])
    snap = transient(deck, 27688, 1.086, 2, 406, 7350, -29.1, 75, 0.58, 2.7)
    crack = shape(crunch, 7377, 0.86, 29, 490, 4780, -30.3, [(1, 0), (11, 0.67), (29, 1), (74, 0.7), (89, 0)], 0.5, 3.1)
    pad = transient(mitt, 103, 0.672, 4, 195, 1450, -30.0, 79, 0.15, 2.6)
    knock = transient(block, 103, 0.805, 14, 135, 790, -31.5, 86, 0.1)
    low = shape(block, 103, 0.884, 9, 50, 162, -29, [(-2, 0), (9, 0.62), (45, 0.88), (90, 1), (141, 0)], 0, 1.8)
    flip = transient(deck, 25856, 0.87, 52, 550, 4100, -34.7, 63, 0.36)
    trail = shape(deck, 72065, 0.58, 132, 920, 6680, -38.8, [(76, 0), (126, 1), (196, 0)], 0.72)
    return finish(snap + crack + pad + knock + flip, low, lead + drag + trail, 24, 457, -33.7, 18)


def render(folder):
    deck = source(folder, 564128)
    crunch = source(folder, 447926)
    leather = cut(source(folder, 545545), 8660)
    wood = cut(source(folder, 481106), 14885)
    return {
        "riffle": riffle(deck, crunch, leather, wood, cut(source(folder, 836521), 1300)),
        "palm": palm(deck, crunch, leather, wood, cut(source(folder, 544268), 15470), source(folder, 235556)),
        "flick": flick(deck, crunch, cut(source(folder, 445527), 1895), cut(source(folder, 521010), 1765)),
    }


def split(name, master):
    """Cut a cancellable lead-in and de-click both sides before the contact."""
    lead, hit = np.split(bounce(master), [SPLIT])
    lead[-96:] *= np.cos(np.linspace(0, np.pi / 2, 96))[:, None] ** 2
    hit[:36] *= np.sin(np.linspace(0, np.pi / 2, 36))[:, None] ** 2
    if name != "palm":
        yield name + "_lead", lead
    else:
        # Palm has no pickup. Ease its exposed first 35 ms, keeping the full body and release.
        hit *= envelope((35, db(-1.5)), (80, 1.0))[SPLIT:]
    yield name, hit


def main():
    cli = argparse.ArgumentParser(description=__doc__)
    cli.add_argument("--source", type=Path, required=True, help="Directory of <Freesound ID>.mp3 previews")
    cli.add_argument("--check", action="store_true", help="Compare with committed PCM without writing")
    args = cli.parse_args()
    for name, master in render(args.source).items():
        peak = 20 * np.log10(np.max(abs(signal.resample_poly(master, 4, 1, axis=0))))
        if not (abs(level(master) + 21) < 0.01 and peak < -1.2):
            raise ValueError(f"{name} failed level or peak check")
        print(f"{name} {level(master):.2f} LUFS, {peak:.2f} dBTP")
        for part, audio in split(name, master):
            path = OUT / f"{part}.wav"
            pcm = np.rint(audio * 32768).astype(np.int16)
            if args.check:
                actual, rate = sf.read(path, dtype="int16")
                if rate != RATE or sf.info(path).subtype != "PCM_16" or not np.array_equal(actual, pcm):
                    raise ValueError(f"Master differs: {path}")
            else:
                sf.write(path, pcm, RATE, subtype="PCM_16")


if __name__ == "__main__":
    main()
