"""Turn a stock single-threaded Godot export into one pinned HTML page and immutable objects."""

import argparse
import gzip
import hashlib
import json
import re
import struct
from pathlib import Path

ENGINE = ("index.js", "index.wasm", "index.audio.worklet.js", "index.audio.position.worklet.js")
IMAGES = ("index.png", "index.icon.png", "index.apple-touch-icon.png")


def loop_samples(script: bytes) -> bytes:
    # Godot 4.7.2 restarts looping samples from an "ended" event on the game thread.
    # Bramble's score and room beds loop the whole buffer. Let the audio clock wrap
    # them even mid-frame, including when Godot rebuilds a source after a pause.
    hook = b"_addEndedListener(){"
    if script.count(hook) != 1 or b'case"forward":case"backward":self.restart()' not in script:
        raise ValueError("Review Web Audio looping in the new Godot template")
    return script.replace(hook, hook + b'if(this.loopMode==="forward"){this._source.loop=true;return}')


def chunks(data: bytes):
    """Split at Godot 4 PCK file boundaries so edits don't shift all later chunks."""
    if data[:8] != b"GDPC\x04\0\0\0":
        raise ValueError("Expected a Godot format 4 pack")
    base, directory = struct.unpack_from("<QQ", data, 24)
    count = struct.unpack_from("<I", data, directory)[0]
    cursor = directory + 4
    offsets = []
    for _ in range(count):
        cursor += 4 + struct.unpack_from("<I", data, cursor)[0]
        offset, size = struct.unpack_from("<QQ", data, cursor)
        if base + offset + size > directory:
            raise ValueError("Pack entry outside data region")
        offsets.append(base + offset)
        cursor += 36
    start = 0
    for offset in sorted(offsets):
        if offset - start >= 3 * 1024 * 1024:
            yield data[start:offset]
            start = offset
    yield data[start:]


def package(export: Path, site: Path, revision: str):
    if not re.fullmatch("[0-9a-f]{40}", revision):
        raise ValueError("Expected a full Git revision")
    site.mkdir(parents=True, exist_ok=True)
    if any(site.iterdir()):
        raise ValueError("Use an empty output directory")
    objects = []

    def encode(body):
        return gzip.compress(body, compresslevel=6, mtime=0)

    def save(name, body, group=None):
        key = group or hashlib.sha256(body).hexdigest()
        path = site / "objects" / key / name
        path.parent.mkdir(parents=True, exist_ok=True)
        path.write_bytes(body)
        url = "/" + path.relative_to(site).as_posix()
        objects.append(url)
        return url

    # Godot derives both worklet URLs and the WASM URL from one executable stem.
    engine = {}
    for name in ENGINE:
        data = (export / name).read_bytes()
        engine[name] = encode(loop_samples(data) if name == "index.js" else data)
    group = hashlib.sha256(b"".join(hashlib.sha256(b).digest() for b in engine.values())).hexdigest()
    paths = {name: save(name, body, group) for name, body in engine.items()}
    paths.update({name: save(name, (export / name).read_bytes()) for name in IMAGES})
    pack = (export / "index.pck").read_bytes()
    parts = [save("part.pck", encode(part)) for part in chunks(pack)]
    html = (export / "index.html").read_text(encoding="utf-8")
    for name in (*IMAGES, "index.js"):
        html = html.replace(f'"{name}"', f'"{paths[name]}"')
    html = re.sub(r"<title>.*?</title>", f"<title>Bramble · {revision[:10]}</title>", html)
    manifest = f'<script id="objects" type="application/json">{json.dumps(objects)}</script>'
    html = html.replace("</head>", f'<meta name="revision" content="{revision}">{manifest}</head>')
    if html.count("engine.startGame({") != 1 or "const engine = new Engine(GODOT_CONFIG);" not in html:
        raise ValueError("Unexpected Godot shell, review startup code")
    loader = Path(__file__).with_name("loader.js").read_text(encoding="utf-8")
    script = f"const parts = {json.dumps(parts)};\nconst executable = '{paths['index.js'][:-3]}';\n"
    html = html.replace("const engine = new Engine(GODOT_CONFIG);", script + loader)
    html = html.replace("engine.startGame({", "startGame({")
    (site / "index.html").write_text(html, encoding="utf-8")
    print(f"{len(parts)} pack parts, {sum(p.stat().st_size for p in site.rglob('*') if p.is_file()):,} bytes")


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("export", type=Path)
    parser.add_argument("site", type=Path)
    parser.add_argument("revision")
    package(**vars(parser.parse_args()))
