"""Export the tracked game files in this checkout with the pinned Web release template.

    python3 tools/web/build.py build/web [--baseline]

Use an empty output directory. Only the temporary import copy gets web compression.
Use a clean checkout of the intended commit for deployment.
"""

from __future__ import annotations

import argparse
import os
import re
import shutil
import subprocess
import sys
import tempfile
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
GAME = ("project.godot", "export_presets.cfg", "icon.svg", "icon.svg.import", "assets", "src")
CHECKS = ROOT / "tools/checks"


def stage(project: Path, baseline: bool) -> None:
    """Do not import local experiments, development resources or a desktop import cache."""
    tracked = subprocess.check_output(["git", "ls-files", "-z", "--", *GAME], cwd=ROOT, text=True)
    for name in tracked.rstrip("\0").split("\0"):
        source = ROOT / name
        if source.is_symlink() or not source.is_file():
            raise ValueError(f"Expected a tracked game file at {name}")
        target = project / name
        target.parent.mkdir(parents=True, exist_ok=True)
        shutil.copyfile(source, target)
    if baseline:
        return

    # Use the same bus effects as native. The default Web sample path delivered silence
    # on the destination in Chromium. Keep this override out of native exports.
    with (project / "project.godot").open("a", encoding="utf-8") as settings:
        settings.write("\n[audio]\ngeneral/default_playback_type.web=0\n")
    # Preserve original dimensions and mipmaps for inspection. Room, UI and type stay lossless.
    for folder in ("assets/units", "assets/glass/art"):
        for image in (project / folder).rglob("*.jpg"):
            record = image.with_suffix(".jpg.import")
            text = record.read_text(encoding="utf-8")
            text, count = re.subn(r"^compress/lossy_quality=.*$", "compress/lossy_quality=0.88", text, flags=re.M)
            if count != 1 or "compress/mode=0" not in text.splitlines():
                raise ValueError(f"Review new compression settings in {record.relative_to(project)}")
            text = text.replace("compress/mode=0", "compress/mode=1")
            record.write_text(text, encoding="utf-8")


def godot(project: Path, *args: str | Path) -> str:
    command = ["timeout", "-k", "10", "600", os.getenv("GODOT", "godot"), "--headless", "--path", project, *args]
    result = subprocess.run(command, stdout=subprocess.PIPE, stderr=subprocess.STDOUT, text=True)
    if result.returncode or re.search(r"\b(ERROR|WARNING|Parse Error):|handle_crash", result.stdout):
        sys.exit(f"Web export failed at {args[0]} (exit {result.returncode})\n{result.stdout}")
    return result.stdout


def build(work: Path, output: Path, baseline: bool) -> None:
    project = work / "project"
    stage(project, baseline)
    godot(project, "--import")
    payload = work / "payload"
    payload.mkdir()
    godot(project, "--export-release", "Web", payload / "index.html")

    # Mount in an empty project so missing resources can't be satisfied by the source tree.
    empty = work / "empty"
    empty.mkdir()
    (empty / "project.godot").touch()
    pack = payload / "index.pck"
    files = godot(empty, "-s", CHECKS / "pck_files.gd", "--", pack)
    listing = work / "pack.files"
    listing.write_text(
        "\n".join(line.removeprefix("res://") for line in files.splitlines() if line.startswith("res://")),
        encoding="utf-8",
    )
    subprocess.run([sys.executable, CHECKS / "pack_contents.py", listing, project], check=True)
    for name in ("index.html", "index.wasm", "index.js", "index.pck"):
        size = (payload / name).stat().st_size
        if not size:
            sys.exit(f"Empty {name}")
        print(f"{name} {size:,} bytes")
    output.mkdir(parents=True, exist_ok=True)
    for file in payload.iterdir():
        shutil.move(file, output / file.name)


def main() -> None:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("output", type=Path)
    parser.add_argument("--baseline", action="store_true", help="keep desktop texture import settings")
    args = parser.parse_args()
    if args.output.exists() and (not args.output.is_dir() or any(args.output.iterdir())):
        parser.error("choose an empty output directory")
    scratch = ROOT / ".copies"
    scratch.mkdir(exist_ok=True)
    with tempfile.TemporaryDirectory(prefix="web-export-", dir=scratch) as work:
        build(Path(work), args.output, args.baseline)


if __name__ == "__main__":
    main()
