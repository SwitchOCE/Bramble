#!/usr/bin/env python3
"""Run the Android build on an emulator and play one whole game by touch (tools/phone/README.md).

    tools/phone/phone run                      # build a test APK, then every phone shape
    tools/phone/phone run --shapes phone-20x9  # one shape
    tools/phone/phone shapes                   # the shapes it knows

Exit 0 only when, on every shape asked for, the game booted, a tap on Play opened the recruit
screen, a swipe bought a card, the game was played by touch to its result screen, the game logged
no problem line and no screenshot was blank.
"""

from __future__ import annotations

import argparse
import contextlib
import io
import json
import os
import re
import shutil
import signal
import socket
import subprocess
import sys
import time
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
PACKAGE = "com.switchoce.bramble"
PRESET = "Android APK"
READY_LINE = "boot: main scene ready"
PROBE = "phone-probe: "
PROBE_FILES = "files"
# What scripts/godot_log.sh counts as a problem line in a Godot log.
PROBLEM_RE = re.compile(
    r"(^|[^A-Za-z_])(ERROR|WARNING|SCRIPT ERROR|Parse Error)[: ]|\[GUT (ERROR|WARNING)\]|handle_crash"
)
ALLOWLIST = Path(__file__).with_name("log_allowlist.txt")
# The versions this tool was proved with (README.md, "Needs"); others get a note, not a failure.
PROVED_WITH = {"emulator": "37.3.10", "platform-tools": "37.0.3", "system image": "android-34 default x86_64 r4"}
SYSTEM_IMAGE = "system-images/android-34/default/x86_64"

# Android's guideline for a touch target, and the smallest text this tool calls readable.
MIN_TARGET_DP = 48.0
MIN_TEXT_SP = 12.0

# name: (width, height, dpi, what it stands for). Width and height are the device's own, as its
# maker gives them; the game turns a phone on its side.
SHAPES: dict[str, tuple[int, int, int, str]] = {
    "phone-16x9": (1080, 1920, 420, "16:9 phone, 411 x 731 dp (a 2017 flagship)"),
    "phone-20x9": (1080, 2400, 420, "20:9 phone, 411 x 914 dp (most phones sold since 2020)"),
    "phone-small": (720, 1280, 320, "small 16:9 phone, 360 x 640 dp"),
    "tablet-16x10": (2560, 1600, 320, "16:10 tablet, 1280 x 800 dp"),
}
DEFAULT_SHAPES = ["phone-20x9", "phone-16x9", "phone-small"]
GPU_DEFAULT = "swangle_indirect"
PLANTS = ("no-play-tap", "wrong-tap")

BOOT_TIMEOUT = 300
READY_TIMEOUT = 240
SCREEN_TIMEOUT = 180
FIGHT_TIMEOUT = 600
PLAY_OUT_TIMEOUT = 900
GAME_TIMEOUT = 3600
MAX_ROUNDS = 60
EMULATOR_MEMORY_CAP = "8G"
# The node a panel over the game hangs from, by the probe's name for the screen.
OVERLAYS = {"pause": "/PauseLayer/", "cards": "/BrowserLayer/"}


class CheckError(Exception):
    """A check of the run did not hold: the shape fails with this as its reason."""


def log(message: str) -> None:
    print(f"phone: {message}", flush=True)


def run(
    cmd: list[str],
    *,
    timeout: float,
    env: dict[str, str] | None = None,
    cwd: Path | None = None,
    log_to: Path | None = None,
) -> subprocess.CompletedProcess[str]:
    """Runs a command to its end; its output goes to log_to when given, else is returned.

    The command gets its own process group, and the whole group is stopped when it runs out of
    time or this tool is stopped, so a script's own children (cargo, Godot) do not outlive it.
    """
    out = log_to.open("w") if log_to is not None else subprocess.PIPE
    try:
        process = subprocess.Popen(
            cmd, env=env, cwd=cwd, stdout=out, stderr=subprocess.STDOUT, text=True, start_new_session=True
        )
        try:
            output, _ = process.communicate(timeout=timeout)
        except BaseException:
            for stop in (signal.SIGTERM, signal.SIGKILL):
                with contextlib.suppress(ProcessLookupError, PermissionError):
                    os.killpg(process.pid, stop)
                with contextlib.suppress(subprocess.TimeoutExpired):
                    process.wait(5)
            raise
    finally:
        if log_to is not None:
            out.close()  # type: ignore[union-attr]
    return subprocess.CompletedProcess(cmd, process.returncode, output or "", "")


def problem_lines(text: str) -> list[str]:
    """The lines of a Godot log that count as problems, less tools/phone/log_allowlist.txt."""
    allowed = [
        re.compile(line)
        for line in ALLOWLIST.read_text().splitlines()
        if line.strip() and not line.lstrip().startswith("#")
    ]
    return [
        line
        for line in text.splitlines()
        if PROBLEM_RE.search(line) and not any(pattern.search(line) for pattern in allowed)
    ]


def is_blank(image: object) -> tuple[bool, str]:
    """Whether a screenshot shows nothing: (blank, the numbers it was judged by)."""
    from PIL import ImageStat

    small = image.convert("RGB").resize((160, 90))  # type: ignore[attr-defined]
    colours = len(small.getcolors(160 * 90) or [])
    spread = ImageStat.Stat(small.convert("L")).stddev[0]
    return colours < 32 or spread < 3.0, f"{colours} colours, brightness spread {spread:.1f}"


# ---- where things are on this machine ----


class Setup:
    """The tools this run uses, from the environment (README.md, "Needs")."""

    def __init__(self) -> None:
        env = os.environ
        self.godot = env.get("GODOT", "godot")
        self.java_home = Path(env.get("JAVA_HOME") or "/usr/lib/jvm/java-17-openjdk-amd64")
        self.build_sdk = Path(env.get("ANDROID_HOME") or "/opt/android-sdk")
        self.emu_sdk = Path(env.get("BRAMBLE_PHONE_SDK") or self.build_sdk)
        data_home = Path(env.get("XDG_DATA_HOME") or Path.home() / ".local/share")
        self.templates = Path(env.get("BRAMBLE_PHONE_TEMPLATES") or data_home / "godot/export_templates")
        state_home = Path(env.get("XDG_STATE_HOME") or Path.home() / ".local/state")
        self.home = Path(env.get("BRAMBLE_PHONE_DIR") or state_home / "bramble/phone")
        self.versions = dict(
            line.split("=", 1)
            for line in (ROOT / "tools/versions.env").read_text().splitlines()
            if "=" in line and not line.startswith("#")
        )
        self.adb = self.emu_sdk / "platform-tools/adb"
        self.emulator = self.emu_sdk / "emulator/emulator"

    def check(self, need_build: bool) -> None:
        """Stops with every missing piece named at once."""
        missing: list[str] = []
        godot_version = self.versions["GODOT_VERSION"]
        try:
            got = run([self.godot, "--headless", "--version"], timeout=60).stdout.strip().splitlines()[0]
        except (OSError, IndexError):
            got = ""
        if not got.startswith(godot_version + ".stable"):
            missing.append(f"godot {godot_version} (GODOT={self.godot} is '{got or 'missing'}')")
        if need_build:
            if not (self.java_home / "bin/java").exists():
                missing.append(f"a JDK at JAVA_HOME ({self.java_home})")
            tools = self.build_sdk / "build-tools" / self.versions["ANDROID_BUILD_TOOLS"]
            if not tools.is_dir():
                missing.append(f"Android build-tools at {tools} (ANDROID_HOME)")
            template = self.templates / f"{godot_version}.stable/android_debug.apk"
            if not template.exists():
                missing.append(
                    f"the Android export template {template} "
                    "(scripts/install_export_templates.sh; BRAMBLE_PHONE_TEMPLATES)"
                )
            if shutil.which("cargo") is None:
                missing.append("cargo, to make the ghost field (or pass --ghost-field)")
        for tool in (self.adb, self.emulator):
            if not tool.exists():
                missing.append(f"{tool} (BRAMBLE_PHONE_SDK)")
        if not (self.emu_sdk / SYSTEM_IMAGE / "system.img").exists():
            missing.append(f"the system image {self.emu_sdk / SYSTEM_IMAGE} (BRAMBLE_PHONE_SDK)")
        if not os.access("/dev/kvm", os.R_OK | os.W_OK):
            missing.append("read and write access to /dev/kvm (the emulator needs KVM)")
        try:
            import PIL  # noqa: F401
        except ImportError:
            missing.append("Pillow (python3 -m pip install pillow)")
        if missing:
            raise SystemExit("phone: cannot run here; missing:\n  " + "\n  ".join(missing))

    def found_versions(self) -> dict[str, str]:
        """The emulator parts found, as the SDK manager records them (package.xml), for the report."""
        out: dict[str, str] = {}
        for name, folder in (
            ("emulator", self.emu_sdk / "emulator"),
            ("platform-tools", self.emu_sdk / "platform-tools"),
            ("system image", self.emu_sdk / SYSTEM_IMAGE),
        ):
            package = folder / "package.xml"
            found = re.search(r"<revision>(.*?)</revision>", package.read_text() if package.exists() else "", re.S)
            revision = ".".join(re.findall(r">(\d+)<", found.group(1))) if found else "?"
            out[name] = f"android-34 default x86_64 r{revision}" if name == "system image" else revision
        return out


# ---- the test APK ----


def patch_project(project: Path, seed: int) -> None:
    """In the copy only: the probe as an autoload, and the APK preset for this machine's emulator."""
    probe_dir = project / "phone_probe"
    probe_dir.mkdir()
    shutil.copy(Path(__file__).with_name("phone_probe.gd"), probe_dir / "phone_probe.gd")
    settings = project / "project.godot"
    text = settings.read_text()
    if "[autoload]\n" not in text:
        raise CheckError("project.godot has no [autoload] section to add the probe to")
    settings.write_text(
        text.replace("[autoload]\n", '[autoload]\n\nPhoneProbe="*res://phone_probe/phone_probe.gd"\n', 1)
    )
    presets = project / "export_presets.cfg"
    text = presets.read_text()
    start = text.index(f'name="{PRESET}"')
    end = text.find("\n[preset.", text.index(".options]", start))
    end = len(text) if end < 0 else end
    section = text[start:end]
    changes = {
        "architectures/armeabi-v7a": "false",
        "architectures/arm64-v8a": "false",
        "architectures/x86": "false",
        "architectures/x86_64": "true",
        "command_line/extra_args": f'"-- --seed {seed}"',
    }
    for key, value in changes.items():
        section, count = re.subn(rf"^{re.escape(key)}=.*$", f"{key}={value}", section, flags=re.M)
        if count != 1:
            raise CheckError(f"export_presets.cfg: the '{PRESET}' preset has no {key} line")
    presets.write_text(text[:start] + section + text[end:])


def build_apk(setup: Setup, out: Path, seed: int, field: Path | None) -> Path:
    """Exports an x86_64 debug APK of the working tree, with the probe, from a scratch copy."""
    build = out / "build"
    project = build / "project"
    project.mkdir(parents=True)
    log("copying the working tree (tracked and untracked files, not ignored ones)")
    listed = subprocess.run(
        ["git", "ls-files", "-z", "-co", "--exclude-standard"], cwd=ROOT, capture_output=True, check=True
    ).stdout
    names = b"\0".join(name for name in listed.split(b"\0") if name and (ROOT / os.fsdecode(name)).is_file())
    subprocess.run(["rsync", "-a", "--from0", "--files-from=-", f"{ROOT}/", f"{project}/"], input=names, check=True)
    patch_project(project, seed)

    godot_env = dict(os.environ)
    config = build / "xdg-config/godot"
    data = build / "xdg-data/godot"
    config.mkdir(parents=True)
    data.mkdir(parents=True)
    # Android export reads the JDK and SDK from editor settings: a private file, written here,
    # so this machine's own Godot settings are neither read nor changed.
    series = setup.versions["GODOT_VERSION"].rsplit(".", 1)[0]
    (config / f"editor_settings-{series}.tres").write_text(
        '[gd_resource type="EditorSettings" format=3]\n\n[resource]\n'
        f'export/android/java_sdk_path = "{setup.java_home}"\n'
        f'export/android/android_sdk_path = "{setup.build_sdk}"\n'
    )
    (data / "export_templates").symlink_to(setup.templates)
    godot_env.update(XDG_CONFIG_HOME=str(build / "xdg-config"), XDG_DATA_HOME=str(build / "xdg-data"))
    godot_env.setdefault("CARGO_TARGET_DIR", str(ROOT / "tools/league/target"))
    godot_env["GODOT"] = setup.godot

    # The first import can log errors from a cold class cache (check.sh, step import): judge a second.
    log("importing the copy")
    run(
        [setup.godot, "--headless", "--path", str(project), "--import"],
        timeout=900,
        env=godot_env,
        log_to=build / "import-1.log",
    )
    done = run(
        [setup.godot, "--headless", "--path", str(project), "--import"],
        timeout=900,
        env=godot_env,
        log_to=build / "import-2.log",
    )
    found = problem_lines((build / "import-2.log").read_text())
    if done.returncode != 0 or found:
        raise CheckError(f"import failed (exit {done.returncode}, log {build / 'import-2.log'}): {found[:3]}")

    if field is None:
        log("making a two-game ghost field")
        field = build / "field/store"
        made = run(
            [str(project / "tools/league/proof/make_field.sh"), str(field), "2"],
            timeout=1800,
            env=godot_env,
            log_to=build / "field.log",
        )
        if made.returncode != 0:
            raise CheckError(f"could not make a ghost field (log {build / 'field.log'})")
    staged = run(
        [str(project / "scripts/stage_ghost_field.sh"), str(project), str(field)],
        timeout=900,
        env=godot_env,
        log_to=build / "stage-field.log",
    )
    if staged.returncode != 0:
        raise CheckError(f"the ghost field does not fit this tree's rules (log {build / 'stage-field.log'})")

    log("exporting the x86_64 test APK")
    apk = out / "bramble-x86_64-test.apk"
    exported = run(
        [setup.godot, "--headless", "--path", str(project), "--export-debug", PRESET, str(apk)],
        timeout=1200,
        env=godot_env,
        log_to=build / "export.log",
    )
    found = problem_lines((build / "export.log").read_text())
    if exported.returncode != 0 or found or not apk.exists():
        raise CheckError(f"export failed (exit {exported.returncode}, log {build / 'export.log'}): {found[:3]}")
    # Godot's export may start an adb server of its own SDK; nothing of this run needs it.
    run([str(setup.build_sdk / "platform-tools/adb"), "kill-server"], timeout=30, env=godot_env)
    # The copy, the import cache and the field are scratch; the APK and the logs stay.
    for scratch in ("project", "xdg-config", "xdg-data", "field"):
        shutil.rmtree(build / scratch, ignore_errors=True)
    log(f"built {apk} ({apk.stat().st_size // 1048576} MB)")
    return apk


# ---- the emulator ----


def free_port() -> int:
    with socket.socket() as sock:
        sock.bind(("127.0.0.1", 0))
        return int(sock.getsockname()[1])


def free_console_port() -> int:
    """An even port the emulator accepts (5554 to 5682) with the next one free too."""
    for port in range(5682, 5553, -2):
        try:
            with socket.socket() as first, socket.socket() as second:
                first.bind(("127.0.0.1", port))
                second.bind(("127.0.0.1", port + 1))
            return port
        except OSError:
            continue
    raise CheckError("no free emulator port between 5554 and 5682")


class Emulator:
    """One headless emulator of one shape, with its own adb server, started and always stopped."""

    def __init__(self, setup: Setup, shape: str, work: Path, gpu: str) -> None:
        self.setup = setup
        self.shape = shape
        self.work = work
        self.gpu = gpu
        self.width, self.height, self.dpi, _ = SHAPES[shape]
        self.port = free_console_port()
        self.serial = f"emulator-{self.port}"
        self.process: subprocess.Popen[bytes] | None = None
        self.logcat: subprocess.Popen[bytes] | None = None
        self.home = work / "emulator"
        (self.home / "tmp").mkdir(parents=True)
        self.env = dict(os.environ)
        self.env.update(
            ANDROID_SDK_ROOT=str(setup.emu_sdk),
            ANDROID_HOME=str(setup.emu_sdk),
            ANDROID_AVD_HOME=str(self.home / "avd"),
            ANDROID_USER_HOME=str(self.home / "user"),
            ANDROID_EMULATOR_HOME=str(self.home / "user"),
            ANDROID_ADB_SERVER_PORT=str(free_port()),
            TMPDIR=str(self.home / "tmp"),
        )

    def _write_avd(self) -> None:
        avd = self.home / "avd" / f"{self.shape}.avd"
        avd.mkdir(parents=True)
        (self.home / "user").mkdir()
        (self.home / "avd" / f"{self.shape}.ini").write_text(f"avd.ini.encoding=UTF-8\npath={avd}\ntarget=android-34\n")
        wide = self.width > self.height
        (avd / "config.ini").write_text(
            "\n".join(
                [
                    "avd.ini.encoding=UTF-8",
                    "abi.type=x86_64",
                    "hw.cpu.arch=x86_64",
                    "hw.cpu.ncore=3",
                    "hw.ramSize=3072",
                    "vm.heapSize=256",
                    "disk.dataPartition.size=2G",
                    f"hw.lcd.width={self.width}",
                    f"hw.lcd.height={self.height}",
                    f"hw.lcd.density={self.dpi}",
                    f"hw.initialOrientation={'landscape' if wide else 'portrait'}",
                    "hw.keyboard=no",
                    "hw.mainKeys=no",
                    "hw.gpu.enabled=yes",
                    "hw.audioInput=no",
                    "hw.audioOutput=no",
                    "hw.camera.back=none",
                    "hw.camera.front=none",
                    "hw.sdCard=no",
                    f"image.sysdir.1={SYSTEM_IMAGE}/",
                    "tag.id=default",
                    "tag.display=Default Android System Image",
                    "PlayStore.enabled=no",
                    "fastboot.forceColdBoot=yes",
                    "",
                ]
            )
        )

    def adb(self, *args: str, timeout: float = 60, binary: bool = False) -> subprocess.CompletedProcess:
        cmd = [str(self.setup.adb), "-s", self.serial, *args]
        return subprocess.run(cmd, timeout=timeout, env=self.env, capture_output=True, text=not binary, check=False)

    def shell(self, command: str, timeout: float = 60) -> str:
        return str(self.adb("shell", command, timeout=timeout).stdout)

    def start(self) -> None:
        self._write_avd()
        subprocess.run(
            [str(self.setup.adb), "start-server"], env=self.env, capture_output=True, timeout=60, check=False
        )
        began = time.monotonic()
        # Its own scope with a memory cap where a user systemd is available, as tools/look runs
        # its games. (On the Optiplex that scope also has its own share of the CPU, apart from
        # the agents' other jobs: without it a busy machine starves the emulator.)
        cap = ["systemd-run", "--user", "--scope", "-q", "-p", f"MemoryMax={EMULATOR_MEMORY_CAP}"]
        if not shutil.which("systemd-run") or subprocess.run([*cap, "true"], capture_output=True).returncode:
            cap = []
        with (self.work / "emulator.log").open("wb") as out:
            self.process = subprocess.Popen(
                [
                    *cap,
                    str(self.setup.emulator),
                    "-avd",
                    self.shape,
                    "-no-window",
                    "-no-audio",
                    "-no-boot-anim",
                    "-no-snapshot",
                    "-wipe-data",
                    "-no-metrics",
                    "-gpu",
                    self.gpu,
                    "-port",
                    str(self.port),
                ],
                env=self.env,
                stdout=out,
                stderr=subprocess.STDOUT,
                start_new_session=True,
            )
        while time.monotonic() - began < BOOT_TIMEOUT:
            if self.process.poll() is not None:
                raise CheckError(
                    f"the emulator exited with code {self.process.returncode} (log {self.work / 'emulator.log'})"
                )
            # booted, and the package service answers (an install just after boot fails otherwise)
            with contextlib.suppress(subprocess.TimeoutExpired):
                if self.shell("getprop sys.boot_completed", 10).strip() == "1" and "package:" in self.shell(
                    "pm path android", 10
                ):
                    log(
                        f"{self.shape}: emulator up in {time.monotonic() - began:.0f} s ({self.serial}, gpu {self.gpu})"
                    )
                    return
            time.sleep(2)
        raise CheckError(
            f"the emulator did not boot in {BOOT_TIMEOUT} s (gpu {self.gpu}, log {self.work / 'emulator.log'})"
        )

    def start_logcat(self, path: Path) -> None:
        self.adb("logcat", "-c")
        with path.open("wb") as out:
            self.logcat = subprocess.Popen(
                [
                    str(self.setup.adb),
                    "-s",
                    self.serial,
                    "logcat",
                    "-v",
                    "time",
                    "godot:V",
                    "AndroidRuntime:E",
                    "DEBUG:E",
                    "*:S",
                ],
                env=self.env,
                stdout=out,
                stderr=subprocess.STDOUT,
            )

    def stop(self) -> None:
        """Stops the emulator, the log reader and this run's adb server, whatever state they are in."""
        if self.logcat is not None and self.logcat.poll() is None:
            self.logcat.terminate()
            with contextlib.suppress(subprocess.TimeoutExpired):
                self.logcat.wait(10)
        if self.process is not None:
            if self.process.poll() is None:
                with contextlib.suppress(subprocess.TimeoutExpired, OSError):
                    self.adb("emu", "kill", timeout=20)
                with contextlib.suppress(subprocess.TimeoutExpired):
                    self.process.wait(30)
            # the emulator's helpers (netsimd, crashpad) share its session
            for sig in (signal.SIGTERM, signal.SIGKILL):
                with contextlib.suppress(ProcessLookupError, PermissionError):
                    os.killpg(self.process.pid, sig)
                    time.sleep(2)
            with contextlib.suppress(subprocess.TimeoutExpired):
                self.process.wait(10)
        with contextlib.suppress(subprocess.TimeoutExpired, OSError):
            subprocess.run(
                [str(self.setup.adb), "kill-server"], env=self.env, capture_output=True, timeout=20, check=False
            )
        # the phone's disks are scratch (the run wiped them at start anyway)
        shutil.rmtree(self.home, ignore_errors=True)


# ---- one game, by touch ----


class Game:
    """Installs the APK on a running emulator and plays one game through the touch screen."""

    def __init__(self, emulator: Emulator, apk: Path, work: Path, plant: str, extras: bool) -> None:
        self.emu = emulator
        self.apk = apk
        self.work = work
        self.plant = plant
        self.extras = extras
        self.shots = work / "shots"
        self.probes = work / "probe"
        self.shots.mkdir()
        self.probes.mkdir()
        self.logcat = work / "logcat.txt"
        self.shot_count = 0
        self.ask_count = 0
        self.seen: set[str] = set()
        self.blank: list[str] = []
        self.transform: list[float] = [1.0, 0.0, 0.0, 1.0, 0.0, 0.0]
        self.launcher = ""
        self.last_dialog_check = time.monotonic()
        self.turn: object = None
        self.tried: set[str] = set()
        self.extras_done = False
        self.result: dict = {
            "shape": emulator.shape,
            "device": {"width": emulator.width, "height": emulator.height, "dpi": emulator.dpi},
            "gpu": emulator.gpu,
            "checks": {},
            "observations": {},
            "screens": [],
            "shots": [],
            "taps": 0,
            "swipes": 0,
        }

    # -- the log --

    def log_text(self) -> str:
        return self.logcat.read_text(errors="replace") if self.logcat.exists() else ""

    def screen(self) -> str:
        """The screen the probe last named."""
        found = re.findall(re.escape(PROBE) + r"screen (\S+)", self.log_text())
        return found[-1] if found else "none"

    def wait_screen(self, want: object, timeout: float, what: str) -> str:
        """Waits for a screen named in `want` (a set of names, or a test of a name)."""
        test = want if callable(want) else (lambda name: name in want)  # type: ignore[operator]
        deadline = time.monotonic() + timeout
        while time.monotonic() < deadline:
            now = self.screen()
            if test(now):
                return now
            self.alive()
            time.sleep(0.5)
        raise CheckError(f"{what}: waited {timeout:.0f} s, the screen is still '{self.screen()}'")

    def alive(self) -> None:
        if self.emu.process is not None and self.emu.process.poll() is not None:
            raise CheckError("the emulator stopped during the game")
        if time.monotonic() - self.last_dialog_check < 15:
            return
        self.last_dialog_check = time.monotonic()
        # Android's "isn't responding" dialog takes every touch until it is answered. It means
        # the emulator is too slow here (a busy machine): answer Wait, count it, carry on.
        with contextlib.suppress(subprocess.TimeoutExpired):
            if "Application Not Responding" not in self.emu.shell("dumpsys window | grep mCurrentFocus", 30):
                return
            self.result["not_responding_dialogs"] = self.result.get("not_responding_dialogs", 0) + 1
            log(f"{self.emu.shape}: Android says the game is not responding (host load {os.getloadavg()[0]:.0f}): Wait")
            layout = self.emu.shell(
                "uiautomator dump /sdcard/phone-dialog.xml >/dev/null; cat /sdcard/phone-dialog.xml", 90
            )
            button = re.search(
                r'resource-id="android:id/aerr_wait"[^>]*bounds="\[(\d+),(\d+)\]\[(\d+),(\d+)\]"', layout
            )
            if button:
                left, top, right, bottom = (int(value) for value in button.groups())
                self.emu.shell(f"input tap {(left + right) // 2} {(top + bottom) // 2}")

    # -- the probe --

    def ask(self, save_as: str = "", timeout: float = 60) -> dict:
        """Asks the probe what is on screen (phone_probe.gd) and reads its answer."""
        self.ask_count += 1
        ask_id = f"a{self.ask_count}"
        self.emu.shell(f"run-as {PACKAGE} sh -c 'echo {ask_id} > {PROBE_FILES}/phone_probe_ask'")
        deadline = time.monotonic() + timeout
        while time.monotonic() < deadline:
            raw = self.emu.adb("exec-out", "run-as", PACKAGE, "cat", f"{PROBE_FILES}/phone_probe_answer.json").stdout
            with contextlib.suppress(ValueError):
                answer = json.loads(raw)
                if answer.get("id") == ask_id:
                    self.transform = answer["display"]["final_transform"]
                    if save_as:
                        (self.probes / f"{save_as}.json").write_text(json.dumps(answer, indent=1))
                    return dict(answer)
            self.alive()
            time.sleep(0.4)
        raise CheckError(f"the probe did not answer in {timeout:.0f} s (screen '{self.screen()}')")

    def to_device(self, at: list[float]) -> tuple[int, int]:
        """A point of the game's viewport as a point of the phone's screen."""
        xx, xy, yx, yy, ox, oy = self.transform
        return round(xx * at[0] + yx * at[1] + ox), round(xy * at[0] + yy * at[1] + oy)

    # -- touch --

    def tap(self, at: list[float], what: str) -> None:
        x, y = self.to_device(at)
        log(f"{self.emu.shape}: tap {what} at {x},{y}")
        self.result["taps"] += 1
        self.emu.shell(f"input tap {x} {y}")

    def swipe(self, start: list[float], end: list[float], what: str, ms: int = 700) -> None:
        x1, y1 = self.to_device(start)
        x2, y2 = self.to_device(end)
        log(f"{self.emu.shape}: swipe {what} from {x1},{y1} to {x2},{y2}")
        self.result["swipes"] += 1
        self.emu.shell(f"input swipe {x1} {y1} {x2} {y2} {ms}")

    def tap_control(self, state: dict, name: str) -> bool:
        """Taps the middle of a control the probe listed by its node name."""
        for control in state["controls"]:
            if control["name"] == name:
                x, y, w, h = control["rect"]
                self.tap([x + w / 2, y + h / 2], name)
                return True
        return False

    # -- screenshots --

    def shot(self, name: str) -> Path:
        """A screenshot, kept as a JPEG; a blank one is remembered and fails the shape."""
        from PIL import Image

        self.shot_count += 1
        raw = self.emu.adb("exec-out", "screencap", "-p", binary=True, timeout=60).stdout
        try:
            image = Image.open(io.BytesIO(raw))
            image.load()
        except OSError as error:
            raise CheckError(f"screenshot '{name}' could not be read: {error}") from error
        path = self.shots / f"{self.shot_count:02d}-{name}.jpg"
        image.convert("RGB").save(path, quality=88)
        blank, numbers = is_blank(image)
        self.result["shots"].append({"file": path.name, "size": list(image.size), "blank": blank, "numbers": numbers})
        if blank:
            self.blank.append(f"{path.name} ({numbers})")
        log(f"{self.emu.shape}: shot {path.name} {image.size[0]}x{image.size[1]}, {numbers}{' BLANK' if blank else ''}")
        if blank and name != "at-failure":
            raise CheckError("stopped at a blank screenshot")
        return path

    def first_look(self, name: str) -> dict | None:
        """The first time a screen is reached: a screenshot and the probe's full answer."""
        if name in self.seen:
            return None
        self.seen.add(name)
        self.result["screens"].append(name)
        time.sleep(2.0)
        label = name.replace(":", "-")
        state = self.ask(save_as=label)
        self.shot(label)
        return state

    # -- the run --

    def install_and_start(self) -> None:
        for attempt in (1, 2, 3):
            done = self.emu.adb("install", "--no-incremental", "-r", str(self.apk), timeout=300)
            if "Success" in done.stdout:
                break
            if attempt == 3:
                raise CheckError(f"the APK did not install: {(done.stdout + done.stderr).strip()[-300:]}")
            time.sleep(5)
        # Android's own "Viewing full screen" notice, shown once per phone over the game: taken as read.
        self.emu.shell("settings put secure immersive_mode_confirmations confirmed")
        launcher = self.emu.shell(f"cmd package resolve-activity --brief {PACKAGE}").strip().splitlines()[-1]
        if "/" not in launcher:
            raise CheckError(f"the APK has no launcher activity ({launcher})")
        self.launcher = launcher
        self.emu.start_logcat(self.logcat)
        self.emu.shell(f"am start -n {launcher}")
        deadline = time.monotonic() + READY_TIMEOUT
        while READY_LINE not in self.log_text():
            if time.monotonic() > deadline:
                raise CheckError(f"the game did not print '{READY_LINE}' in {READY_TIMEOUT} s (log {self.logcat})")
            self.alive()
            time.sleep(1)
        self.result["checks"]["ready"] = True
        log(f"{self.emu.shape}: '{READY_LINE}'")

    def play(self) -> None:
        began = time.monotonic()
        self.install_and_start()
        self.wait_screen({"start"}, SCREEN_TIMEOUT, "start screen")
        start = self.first_look("start") or self.ask()
        self.result["display"] = start["display"]
        if self.extras:
            self._look_at_cards(start)

        # Touch check 1: a tap on Play must open the recruit screen.
        if self.plant == "no-play-tap":
            log(f"{self.emu.shape}: PLANT no-play-tap: Play is not tapped")
        elif self.plant == "wrong-tap":
            log(f"{self.emu.shape}: PLANT wrong-tap: tapping beside Play")
            self.tap([200.0, 1000.0], "beside Play (planted)")
        elif not self.tap_control(start, "Button_Play"):
            raise CheckError("the start screen has no Play button the probe can see")
        try:
            self.wait_screen(lambda name: name.startswith("recruit"), 90, "touch")
        except CheckError as failure:
            raise CheckError(f"touch check: a tap on Play did not open the recruit screen ({failure})") from failure
        self.result["checks"]["tap_opened_recruit"] = True

        rounds = 0
        fights = 0
        stuck = 0
        while True:
            if time.monotonic() - began > GAME_TIMEOUT:
                raise CheckError(f"the game was not finished after {GAME_TIMEOUT} s (screen '{self.screen()}')")
            now = self.screen()
            if now == "result":
                break
            if now.startswith("recruit"):
                before = self.ask_count
                rounds += self._recruit(now)
                stuck = stuck + 1 if self.ask_count == before else 0
                if rounds > MAX_ROUNDS or stuck > 20:
                    raise CheckError(f"the game is not moving on (screen '{now}', round {rounds})")
            elif now == "fight":
                fights += 1
                self._fight(fights)
            elif now in ("fight_result", "over"):
                self.first_look(now)
                self.wait_screen(lambda name, was=now: name != was, SCREEN_TIMEOUT, "after the fight")
            elif now == "play_out":
                self.first_look(now)
                self.wait_screen({"result"}, PLAY_OUT_TIMEOUT, "the ghosts playing the game out")
            elif now == "pause":
                self.tap_control(self.ask(), "Button_Resume")
                time.sleep(3)
            elif now == "cards":
                self._close_cards()
            elif now == "start":
                # the app was quit and started again (Android's Back does that): a new game
                rounds = 0
                self.result["games_started"] = self.result.get("games_started", 1) + 1
                time.sleep(3)
                self.tap_control(self.ask(), "Button_Play")
                self.wait_screen(lambda name: name.startswith("recruit"), 90, "starting a new game")
            elif now == "past_boards":
                self.tap_control(self.ask(), "Button_Back_to_recruit")
                time.sleep(3)
            else:
                time.sleep(1)
        result = self.first_look("result") or self.ask()
        self.result["checks"]["reached_result"] = True
        self.result["rounds"] = rounds
        self.result["seconds"] = round(time.monotonic() - began)
        if self.extras:
            self._try_search(result)
        log(f"{self.emu.shape}: the game reached its result screen after {rounds} turns, {self.result['seconds']} s")

    # -- screens --

    def _look_at_cards(self, start: dict) -> None:
        """The card browser from the start screen: opened, shot, closed."""
        if not self.tap_control(start, "Button_Cards"):
            return
        try:
            self.wait_screen({"cards"}, 60, "card browser")
        except CheckError:
            self.result["observations"]["cards_browser"] = "a tap on Cards did not open the browser"
            return
        self.first_look("cards")
        self._close_cards()

    def _try_search(self, result: dict) -> None:
        """After the game, the card browser's search box: does a tap bring a keyboard, do letters search?"""
        seen = self.result["observations"]
        if not self.tap_control(result, "Button_Start_screen"):
            return
        with contextlib.suppress(CheckError):
            self.wait_screen({"start"}, 60, "the start screen after the result")
            self.tap_control(self.ask(), "Button_Cards")
            self.wait_screen({"cards"}, 60, "card browser")
            time.sleep(3)
            before = self.ask()
            count = [text["words"] for text in before["texts"] if text["words"].endswith(" units")]
            if not self.tap_control(before, "Search"):
                seen["search"] = "the card browser has no Search box the probe can see"
                return
            time.sleep(5)
            keyboard = self.emu.shell("dumpsys input_method | grep -m1 mInputShown")
            self.shot("x-cards-search-tapped")
            self.emu.shell("input text sentry")
            time.sleep(5)
            after = self.ask(save_as="x-cards-search")
            seen["search"] = {
                "keyboard_shown_after_tap": "mInputShown=true" in keyboard,
                "android_says": keyboard.strip(),
                "count_before": count[0] if count else "?",
                "count_after_typing_sentry": next(
                    (text["words"] for text in after["texts"] if text["words"].endswith((" units", " unit"))), "?"
                ),
            }
            self.shot("x-cards-search-typed")
            self._try_font_size(after)

    def _try_font_size(self, before: dict) -> None:
        """Android's own font size setting, made larger while the game is open: what happens to it?"""
        pid = self.emu.shell(f"pidof {PACKAGE}").strip()
        starts = self.log_text().count(READY_LINE)
        self.emu.shell("settings put system font_scale 1.3")
        time.sleep(15)
        now = self.emu.shell(f"pidof {PACKAGE}").strip()
        seen: dict = {
            "font_scale_set": 1.3,
            "process": "the same" if now == pid else ("a new one" if now else "gone"),
            "app_in_front": PACKAGE in self.emu.shell("dumpsys window | grep mCurrentFocus"),
            "game_started_again": self.log_text().count(READY_LINE) > starts,
            "screen_before": before["screen"],
        }
        self.shot("x-font-size-larger")
        if now:
            with contextlib.suppress(CheckError):
                after = self.ask(save_as="x-font-size-larger", timeout=30)
                sizes = {text["path"]: text["px"] for text in before["texts"]}
                seen["screen_after"] = after["screen"]
                seen["texts_compared"] = len([text for text in after["texts"] if text["path"] in sizes])
                seen["texts_that_grew"] = len(
                    [text for text in after["texts"] if text["px"] > sizes.get(text["path"], text["px"]) + 0.01]
                )
        self.result["observations"]["android_font_size"] = seen
        self.emu.shell("settings put system font_scale 1.0")

    def _close_cards(self) -> None:
        state = self.ask()
        for text in state["texts"]:
            if text["words"] in ("Back", "Close"):
                x, y, w, h = text["rect"]
                self.tap([x + w / 2, y + h / 2], text["words"])
                break
        self.wait_screen(lambda name: name != "cards", 60, "closing the card browser")

    def _fight(self, number: int) -> None:
        """The first fight is watched to its end; later ones are skipped with the Skip button."""
        if number == 1:
            time.sleep(4)
            state = self.first_look("fight")
            if self.extras and state:
                self._tap_in_fight(state)
            self.wait_screen(lambda name: name != "fight", FIGHT_TIMEOUT, "the first fight")
            return
        time.sleep(2)
        state = self.ask()
        if state["screen"] != "fight":
            return
        if not self.tap_control(state, "SkipButton"):
            self.result["observations"].setdefault("skip_button", "no Skip button on the fight screen for the probe")
        try:
            self.wait_screen(lambda name: name != "fight", 45, "skipping the fight")
            self.result["observations"]["skip_by_tap"] = True
        except CheckError:
            self.result["observations"].setdefault("skip_by_tap", False)
            self.wait_screen(lambda name: name != "fight", FIGHT_TIMEOUT, "the fight")

    def _tap_in_fight(self, state: dict) -> None:
        """A short tap on a card during the fight: does its detail show? (On a PC it shows on hover.)"""
        cards = [target for target in state["targets"] if target["kind"] == "board"]
        if not cards:
            return
        card = cards[-1]
        self.tap(card["at"], f"the card '{card.get('name', '')}' in the fight (a short tap)")
        time.sleep(4)
        after = self.ask(save_as="x-fight-tap")
        x, y = card["at"]
        # the same card, with the tapped point still inside it (cards move as they strike)
        there = [
            target
            for target in after["targets"]
            if target["kind"] == "board"
            and target["index"] == card["index"]
            and target["rect"][0] <= x <= target["rect"][0] + target["rect"][2]
            and target["rect"][1] <= y <= target["rect"][1] + target["rect"][3]
        ]
        self.result["observations"]["tap_in_fight"] = {
            "card_detail_shown": bool(after.get("detail", {}).get("shown")),
            "card_still_in_its_place": bool(there),
        }
        self.shot("x-fight-tap")

    def _wait_change(self, before: dict, timeout: float = 60) -> dict | None:
        """The probe's answer once the recruit state has moved on from `before`, else None."""
        deadline = time.monotonic() + timeout
        while time.monotonic() < deadline:
            if not self.screen().startswith("recruit"):
                return None
            time.sleep(1.0)
            now = self.ask()
            game = now["game"]
            if now["screen"] != before["screen"] or game.get("shown") != before["game"].get("shown"):
                return now
        return None

    def _recruit(self, name: str) -> int:
        """One touch on the recruit screen; returns 1 when it ended the turn."""
        state = self.first_look(name) or self.ask()
        if not state["screen"].startswith("recruit"):
            return 0
        game = state["game"]
        turn = game.get("turn")
        if turn != self.turn:
            self.turn = turn
            self.tried = set()
            log(
                f"{self.emu.shape}: turn {turn}, gold {game.get('gold')}, tier {game.get('tier')}, "
                f"health {game.get('health')}"
            )
            if self.extras and turn == 2 and not self.extras_done:
                self.extras_done = True
                self._extras(state)
                return 0
        targets = state["targets"]
        legal = [action for action in game.get("legal_actions", []) if isinstance(action, dict)]
        kinds = {str(action.get("type")) for action in legal}

        if state["screen"] == "recruit:discover":
            picks = [target for target in targets if target["kind"] == "discover"]
            if picks:
                self.tap(picks[0]["at"], f"the Discover pick '{picks[0].get('name', '')}'")
                self._wait_change(state)
                return 0
        if state["screen"] == "recruit:aim" and "aim" not in self.tried:
            self.tried.add("aim")
            wanted = {action.get("target") for action in legal if action.get("type") == "recruit_target"}
            for target in targets:
                if target["kind"] in ("board", "hand") and target.get("uid") in wanted:
                    self.tap(target["at"], f"the target '{target.get('name', '')}'")
                    self._wait_change(state)
                    return 0

        empty = [slot for slot in state["slots"] if slot["empty"]]
        gold = int(game.get("gold") or 0)
        if empty and not state["screen"].endswith(":aim"):
            # a unit in the hand goes to the board
            for target in targets:
                key = f"play{target['index']}"
                playable = any(
                    a.get("type") == "play" and a.get("hand") == target["index"] and "slot" in a for a in legal
                )
                if target["kind"] == "hand" and playable and key not in self.tried:
                    self.tried.add(key)
                    self.swipe(
                        target["at"],
                        empty[0]["at"],
                        f"'{target.get('name', '')}' from the hand to slot {empty[0]['index']}",
                    )
                    self._wait_change(state)
                    return 0
            # a unit the gold reaches is bought onto the board
            for target in targets:
                key = f"buy{target['index']}:{target.get('card')}"
                buyable = any(
                    a.get("type") == "buy" and not a.get("spell") and a.get("index") == target["index"] for a in legal
                )
                if target["kind"] == "shop" and buyable and key not in self.tried:
                    self.tried.add(key)
                    self.swipe(
                        target["at"],
                        empty[0]["at"],
                        f"'{target.get('name', '')}' from the shop to slot {empty[0]['index']}",
                    )
                    after = self._wait_change(state)
                    self._check_buy(gold, after)
                    return 0
        # gold left over goes on the next tier
        cost = game.get("upgrade_cost")
        if "upgrade" in kinds and cost is not None and gold >= int(cost) and "tier" not in self.tried:
            self.tried.add("tier")
            for target in targets:
                if target["kind"] == "button" and target["id"] == "tier":
                    self.tap(target["at"], "the tier button")
                    self._wait_change(state)
                    return 0
        for target in targets:
            if target["kind"] == "button" and target["id"] == "end_turn":
                self.tap(target["at"], "End turn")
                with contextlib.suppress(CheckError):
                    self.wait_screen(lambda screen: not screen.startswith("recruit"), 40, "ending the turn")
                    return 1
                # no fight this round: the next turn is a recruit screen again
                return 1 if self.ask()["game"].get("turn") != turn else 0
        raise CheckError("the recruit screen has no End turn button the probe can see")

    def _check_buy(self, gold_before: int, after: dict | None) -> None:
        """Touch check 2, on the first swipe from the shop: a card is bought and gold goes down."""
        if "swipe_bought_card" in self.result["checks"]:
            return
        gold_after = int(after["game"].get("gold") or 0) if after else gold_before
        if after is None or gold_after >= gold_before:
            raise CheckError(
                "touch check: a swipe from the shop to an empty slot bought nothing "
                f"(gold {gold_before} before, {gold_after} after)"
            )
        self.result["checks"]["swipe_bought_card"] = True
        self.result["checks"]["gold"] = [gold_before, gold_after]
        log(f"{self.emu.shape}: the swipe bought a card: gold {gold_before} -> {gold_after}")
        time.sleep(2)
        self.shot("recruit-after-buy")

    # -- what a player's other gestures do (observations, not checks) --

    def _try_target_choice(self) -> None:
        """A spell that needs a target, let go on the bare table: can the choice be given up by touch?"""
        seen = self.result["observations"]
        state = self.ask()
        game = state["game"]
        bare = [1500.0, 700.0]
        spell = None
        for target in state["targets"]:
            offers = game.get("shop_spells") or []
            offer = offers[target["index"]] if target["kind"] == "spell" and target["index"] < len(offers) else None
            if (
                offer
                and offer.get("target_kind") == "unit"
                and int(offer.get("cost") or 0) <= int(game.get("gold") or 0)
            ):
                spell = target
                break
        if spell is None or not any(card for card in game.get("board") or []):
            seen["target_choice"] = "not tried: no spell with a target to buy, or no unit to aim at"
            return
        self.swipe(spell["at"], [960.0, 1000.0], f"the spell '{spell.get('name', '')}' from the shop into the hand")
        bought = self._wait_change(state)
        held = [target for target in (bought or state)["targets"] if target["kind"] == "hand"]
        if not held:
            seen["target_choice"] = "not tried: the spell did not reach the hand"
            return
        self.swipe(held[0]["at"], bare, "the spell from the hand onto the bare table")
        time.sleep(5)
        asked = self.screen() == "recruit:aim"
        seen["spell_on_bare_table_asks_for_a_target"] = asked
        if not asked:
            return
        self.first_look("recruit:aim")
        self.tap(bare, "the bare table (to give the target choice up)")
        time.sleep(5)
        seen["target_choice_given_up_by_a_tap_elsewhere"] = self.screen() != "recruit:aim"
        aiming = self.ask()
        units = [target for target in aiming["targets"] if target["kind"] == "board"]
        if aiming["screen"] == "recruit:aim" and units:
            self.tap(units[0]["at"], f"the target '{units[0].get('name', '')}'")
            self._wait_change(aiming)
        seen["target_choice_ended_by_tapping_a_target"] = self.screen() != "recruit:aim"

    def _extras(self, state: dict) -> None:
        """A tap, a long press, the cog, Home, turning the phone and Back, each with a screenshot."""
        seen = self.result["observations"]
        cards = [target for target in state["targets"] if target["kind"] == "shop"]
        if len(cards) >= 2:
            card = cards[0]
            self.tap(card["at"], f"the card '{card.get('name', '')}' (a short tap)")
            time.sleep(4)
            seen["tap_shows_card_detail"] = bool(self.ask(save_as="x-tap-card").get("detail", {}).get("shown"))
            self.shot("x-tap-card")
            # a tap on the bare table: does the detail go away?
            self.tap([400.0, 980.0], "the bare table")
            time.sleep(4)
            seen["tap_elsewhere_hides_card_detail"] = not self.ask().get("detail", {}).get("shown")
            # another card, held for five seconds without moving
            card = cards[-1]
            x, y = self.to_device(card["at"])
            log(f"{self.emu.shape}: long press on '{card.get('name', '')}' at {x},{y}")
            self.emu.shell(f"input motionevent DOWN {x} {y}")
            time.sleep(5)
            held = self.ask(save_as="x-long-press")
            seen["card_detail_while_held"] = bool(held.get("detail", {}).get("shown"))
            seen["long_press_picks_card_up"] = bool(held["game"].get("holding"))
            self.shot("x-long-press")
            self.emu.shell(f"input motionevent UP {x} {y}")
            time.sleep(3)
            seen["card_detail_after_letting_go"] = bool(self.ask().get("detail", {}).get("shown"))
            self.shot("x-long-press-let-go")
        self._try_target_choice()
        # the settings cog
        cog = self.ask().get("cog") or {}
        if cog:
            self.tap(cog["at"], "the settings cog")
            time.sleep(4)
            seen["cog_opens_pause"] = self.screen() == "pause"
            if self.screen() == "pause":
                self.first_look("pause")
                self.tap_control(self.ask(), "Button_Resume")
                time.sleep(4)
        pid = self.emu.shell(f"pidof {PACKAGE}").strip()
        # Home, then back to the game from its icon
        gold = self.ask()["game"].get("gold")
        self.emu.shell("input keyevent HOME")
        time.sleep(8)
        away_pid = self.emu.shell(f"pidof {PACKAGE}").strip()
        self.emu.shell(f"am start -n {self.launcher}")
        time.sleep(10)
        back_pid = self.emu.shell(f"pidof {PACKAGE}").strip()
        returned = self.ask(save_as="x-after-home") if back_pid else {"screen": "none", "game": {}}
        seen["home_and_return"] = {
            "same_process": bool(back_pid) and back_pid == pid and away_pid == pid,
            "screen_after": returned["screen"],
            "game_kept": returned["game"].get("gold") == gold
            and returned["game"].get("turn") == state["game"].get("turn"),
            "paused_logged": PROBE + "app paused" in self.log_text(),
            "resumed_logged": PROBE + "app resumed" in self.log_text(),
        }
        self.shot("x-after-home")
        # turning the phone: auto-rotate on, then the emulator turned a quarter at a time
        self.emu.shell("settings put system accelerometer_rotation 1")
        turns = []
        for quarter in (1, 2, 3, 4):
            self.emu.adb("emu", "rotate")
            time.sleep(8)
            rotation = re.search(r"mCurrentRotation=(\S+)", self.emu.shell("dumpsys window displays"))
            # the emulated phone's own gravity reading, to show that it did turn
            gravity = self.emu.adb("emu", "sensor", "get", "acceleration").stdout.strip().splitlines()
            shot = self.shot(f"x-turned-{quarter * 90}")
            turns.append(
                {
                    "turned_degrees": quarter * 90,
                    "display_rotation": rotation.group(1) if rotation else "?",
                    "gravity": gravity[0] if gravity else "?",
                    "screenshot": self.result["shots"][-1]["size"],
                    "screen": self.screen(),
                    "file": shot.name,
                }
            )
        seen["turning_the_phone"] = turns
        self.emu.shell("settings put system accelerometer_rotation 0")
        time.sleep(3)
        # Android's Back, last: when it quits the app, the game in play is gone
        before = self.screen()
        self.emu.shell("input keyevent BACK")
        time.sleep(8)
        after_pid = self.emu.shell(f"pidof {PACKAGE}").strip()
        focus = self.emu.shell("dumpsys window | grep mCurrentFocus").strip()
        seen["back"] = {
            "screen_before": before,
            "app_still_running": bool(after_pid) and after_pid == pid,
            "app_in_front": PACKAGE in focus,
            "back_request_logged": PROBE + "back request" in self.log_text(),
        }
        self.shot("x-after-back")
        if PACKAGE not in focus:
            self.emu.shell(f"am start -n {self.launcher}")
            time.sleep(10)
        seen["back"]["screen_after_return"] = self.screen()
        if self.screen() == "pause":
            self.tap_control(self.ask(), "Button_Resume")
            time.sleep(4)


# ---- judging and reporting ----


def judge(game: Game) -> list[str]:
    """Every reason this shape fails; empty when it passes."""
    reasons: list[str] = []
    text = game.log_text()
    ready = text.find(READY_LINE)
    result = text.rfind(PROBE + "screen result")
    if ready < 0:
        reasons.append(f"the log has no '{READY_LINE}'")
    if result < 0 or result < ready:
        reasons.append(
            f"the log has no '{PROBE}screen result' after '{READY_LINE}': the game was not played to its result screen"
        )
    for check in ("tap_opened_recruit", "swipe_bought_card"):
        if not game.result["checks"].get(check):
            reasons.append(f"touch check '{check}' did not pass")
    found = problem_lines(text)
    game.result["problem_lines"] = found
    if found:
        reasons.append(f"the game logged {len(found)} problem line(s), the first: {found[0].strip()}")
    crashed = [line for line in text.splitlines() if "FATAL EXCEPTION" in line or "Fatal signal" in line]
    if crashed:
        reasons.append(f"the app crashed: {crashed[0].strip()}")
    if game.blank:
        reasons.append(f"blank screenshot(s): {', '.join(game.blank)}")
    if not game.result["shots"]:
        reasons.append("no screenshot was taken")
    return reasons


def measure(result: dict, probes: Path) -> dict:
    """What a player would meet at this shape, measured from the probe's answers."""
    device = result["device"]
    per_dp = device["dpi"] / 160.0
    display = result.get("display")
    if not display:
        return {}
    xx, _, _, yy, ox, oy = display["final_transform"]
    window_w, window_h = display["window"]
    view_w, view_h = display["viewport"]
    game_w, game_h = view_w * xx, view_h * yy
    out: dict = {
        "window_px": [window_w, window_h],
        "screen_dp": [round(window_w / per_dp), round(window_h / per_dp)],
        "game_px": [round(game_w), round(game_h)],
        "scale": round(yy, 4),
        "px_per_dp": per_dp,
        "bars_px": {
            "left": round(ox),
            "right": round(window_w - ox - game_w),
            "top": round(oy),
            "bottom": round(window_h - oy - game_h),
        },
        "unused_share": round(1.0 - (game_w * game_h) / (window_w * window_h), 3),
    }
    targets: dict[str, dict] = {}
    texts: dict[str, dict] = {}
    marks: dict | None = None
    view = (0.0, 0.0, view_w, view_h)
    cut: dict[str, dict] = {}
    # the screens by their own names first, so a size is named for the plain screen it is on
    for path in sorted(
        probes.glob("*.json"), key=lambda found: (found.stem.startswith("x-"), "-" in found.stem, found.stem)
    ):
        answer = json.loads(path.read_text())
        screen = path.stem
        # a panel over the game (pause, the card browser) covers what is under it
        layer = OVERLAYS.get(answer["screen"], "")
        controls = [control for control in answer["controls"] if layer in control["path"]]
        answer["texts"] = [text for text in answer["texts"] if layer in text["path"]]
        things = []
        if not layer:
            things = [
                (f"{target['kind']} {target.get('id') or target.get('name') or target['index']}", target["rect"])
                for target in answer["targets"]
            ]
            if answer.get("cog"):
                things.append(("settings cog", answer["cog"]["rect"]))
        # controls that take a press, less the screens themselves
        things += [
            (control["name"], control["rect"])
            for control in controls
            if control["rect"][2] < view_w * 0.9 or control["rect"][3] < view_h * 0.9
        ]
        for name, rect in things:
            # anything a player can press that reaches past the edge of the game's picture
            if (
                rect[0] < view[0] - 1
                or rect[1] < view[1] - 1
                or rect[0] + rect[2] > view_w + 1
                or rect[1] + rect[3] > view_h + 1
            ):
                cut.setdefault(name, {"what": name, "screen": screen, "rect": [round(value) for value in rect]})
            size_dp = [round(rect[2] * xx / per_dp, 1), round(rect[3] * yy / per_dp, 1)]
            if min(size_dp) >= MIN_TARGET_DP:
                continue
            # cards and slots are counted by kind; a named button is its own kind
            kind = name if name.startswith(("button ", "settings ")) else name.split(" ")[0]
            entry = targets.setdefault(
                kind, {"what": kind, "screen": screen, "dp": size_dp, "example": name, "count": 0}
            )
            entry["count"] += 1
            if min(size_dp) < min(entry["dp"]):
                entry.update(dp=size_dp, example=name, screen=screen)
        for text in answer["texts"]:
            sp = text["px"] * yy / per_dp
            if sp >= MIN_TEXT_SP or text.get("alpha", 1.0) <= 0.05:
                continue
            key = f"{text['class']}:{round(text['px'], 1)}"
            entry = texts.setdefault(
                key,
                {
                    "sp": round(sp, 1),
                    "px": round(text["px"] * yy, 1),
                    "words": text["words"],
                    "screen": screen,
                    "count": 0,
                },
            )
            entry["count"] += 1
        for mark in [] if layer else answer.get("marks", []):
            side = round(min(mark["rect"][2] * xx, mark["rect"][3] * yy) / per_dp, 1)
            if marks is None or side < marks["dp"]:
                marks = {"dp": side, "words": mark["words"], "screen": screen}
    for entry in targets.values():
        entry["px"] = [round(entry["dp"][0] * per_dp), round(entry["dp"][1] * per_dp)]
    out["small_targets"] = sorted(targets.values(), key=lambda entry: min(entry["dp"]))
    out["small_text"] = sorted(texts.values(), key=lambda entry: entry["sp"])
    out["smallest_keyword_symbol"] = marks
    out["past_the_edge"] = list(cut.values())
    return out


def report_lines(result: dict, out: Path) -> list[str]:
    """One shape's part of report.md."""
    measured = result.get("measured", {})
    shape = result["shape"]
    lines = [f"## {shape}: {'PASS' if result['passed'] else 'FAIL'}", "", SHAPES[shape][3] + "."]
    lines.append(
        f"{result.get('rounds', '?')} turns in {result.get('seconds', '?')} s, "
        f"{result['taps']} taps and {result['swipes']} swipes."
    )
    lines += [f"- FAIL: {reason}" for reason in result["reasons"]]
    if result.get("not_responding_dialogs"):
        lines.append(
            f"- NOTE: Android said the game was not responding {result['not_responding_dialogs']} time(s). "
            "The emulator was too slow on this machine (see the host load); the tool answered Wait."
        )
    lines.append(f"- Host load when the shape ended: {result.get('host_load', '?')} on {os.cpu_count()} cores")
    if measured:
        bars = measured["bars_px"]
        window, dp, game = measured["window_px"], measured["screen_dp"], measured["game_px"]
        lines.append(
            f"- Screen {window[0]} x {window[1]} px ({dp[0]} x {dp[1]} dp); "
            f"the game fills {game[0]} x {game[1]} px at scale {measured['scale']}."
        )
        lines.append(
            f"- Bars: left {bars['left']}, right {bars['right']}, top {bars['top']}, bottom {bars['bottom']} px; "
            f"{max(0.0, measured['unused_share']) * 100:.0f}% of the screen is unused."
        )
        lines.append(f"- Kinds of touch target under {MIN_TARGET_DP:.0f} dp: {len(measured['small_targets'])}")
        sizes: dict[tuple[float, float], list[dict]] = {}
        for entry in measured["small_targets"]:
            sizes.setdefault((entry["dp"][0], entry["dp"][1]), []).append(entry)
        for (wide, high), entries in sizes.items():
            names = ", ".join(f"{entry['what']} ({entry['screen']})" for entry in entries[:8])
            more = f" and {len(entries) - 8} more" if len(entries) > 8 else ""
            lines.append(f"  - {wide} x {high} dp ({entries[0]['px'][0]} x {entries[0]['px'][1]} px): {names}{more}")
        lines.append(f"- Text sizes under {MIN_TEXT_SP:.0f} sp: {len(measured['small_text'])}")
        for entry in measured["small_text"]:
            lines.append(
                f'  - {entry["sp"]} sp ({entry["px"]} px), e.g. "{entry["words"]}" on {entry["screen"]}; '
                f"{entry['count']} pieces"
            )
        cut = measured.get("past_the_edge", [])
        lines.append(f"- Things to press that reach past the edge of the game's picture: {len(cut)}")
        lines += [f"  - {entry['what']} on {entry['screen']}: {entry['rect']}" for entry in cut]
        symbol = measured.get("smallest_keyword_symbol")
        if symbol:
            lines.append(
                f"- Smallest keyword symbol on a card: {symbol['dp']} dp across ({symbol['words']}, {symbol['screen']})"
            )
    lines += [f"- {name}: {json.dumps(seen)}" for name, seen in result.get("observations", {}).items()]
    lines.append(f"- Screens reached: {', '.join(result.get('screens', []))}")
    lines.append(f"- Screenshots: {out / shape / 'shots'}")
    return [*lines, ""]


def write_report(out: Path, results: list[dict], header: dict) -> None:
    (out / "report.json").write_text(json.dumps({"run": header, "shapes": results}, indent=1))
    lines = [
        "# Phone run",
        "",
        f"Commit {header['commit']}{' with uncommitted changes' if header['dirty'] else ''}; "
        f"{header['when']}; gpu {header['gpu']}{'; PLANT ' + header['plant'] if header['plant'] else ''}.",
        f"Touch targets under {MIN_TARGET_DP:.0f} dp and text under {MIN_TEXT_SP:.0f} sp are listed, "
        "at the size drawn on that phone.",
        "",
    ]
    for result in results:
        lines += report_lines(result, out)
    (out / "report.md").write_text("\n".join(lines))


def run_shape(setup: Setup, shape: str, apk: Path, out: Path, args: argparse.Namespace, extras: bool) -> dict:
    work = out / shape
    work.mkdir(parents=True)
    emulator = Emulator(setup, shape, work, args.gpu)
    game = Game(emulator, apk, work, args.plant, extras)
    failure = ""
    try:
        emulator.start()
        game.play()
    except CheckError as error:
        failure = str(error)
        with contextlib.suppress(Exception):
            game.shot("at-failure")
    except subprocess.TimeoutExpired as error:
        failure = f"a command to the phone hung: {' '.join(str(part) for part in error.cmd)[:120]}"
    finally:
        emulator.stop()
    reasons = ([failure] if failure else []) + [reason for reason in judge(game) if reason not in failure]
    game.result["reasons"] = reasons
    game.result["host_load"] = round(os.getloadavg()[0], 1)
    game.result["passed"] = not reasons
    game.result["measured"] = measure(game.result, game.probes)
    (work / "result.json").write_text(json.dumps(game.result, indent=1))
    for reason in reasons:
        log(f"{shape}: FAIL {reason}")
    if not reasons:
        log(f"{shape}: PASS")
    return dict(game.result)


def leftovers(out: Path) -> list[str]:
    """Emulator and adb processes of this run that are still alive."""
    alive = []
    for proc in Path("/proc").iterdir():
        if not proc.name.isdigit():
            continue
        try:
            environ = (proc / "environ").read_bytes()
            cmdline = (proc / "cmdline").read_bytes().replace(b"\0", b" ").decode(errors="replace")
        except OSError:
            continue
        if os.fsencode(str(out)) in environ and re.search(r"emulator|qemu|adb|netsimd|crashpad", cmdline):
            alive.append(f"{proc.name} {cmdline[:100]}")
    return alive


def command_run(args: argparse.Namespace) -> int:
    shapes = args.shapes.split(",")
    for shape in shapes:
        if shape not in SHAPES:
            raise SystemExit(f"phone: unknown shape '{shape}' (tools/phone/phone shapes)")
    setup = Setup()
    setup.check(need_build=args.apk is None)
    commit = subprocess.run(
        ["git", "rev-parse", "--short=9", "HEAD"], cwd=ROOT, capture_output=True, text=True, check=True
    ).stdout.strip()
    dirty = bool(
        subprocess.run(
            ["git", "status", "--porcelain"], cwd=ROOT, capture_output=True, text=True, check=True
        ).stdout.strip()
    )
    out = Path(args.out).resolve() if args.out else setup.home / f"{time.strftime('%m%d-%H%M%S')}-{commit}"
    if out.exists() and any(out.iterdir()):
        raise SystemExit(f"phone: {out} is not empty")
    out.mkdir(parents=True, exist_ok=True)
    found = setup.found_versions()
    for name, version in found.items():
        if version != PROVED_WITH[name]:
            log(f"note: {name} is {version}; this tool was proved with {PROVED_WITH[name]}")
    log(f"output: {out}")
    header = {
        "commit": commit,
        "dirty": dirty,
        "when": time.strftime("%Y-%m-%d %H:%M"),
        "gpu": args.gpu,
        "plant": args.plant,
        "versions": found,
    }
    results: list[dict] = []
    try:
        apk = (
            Path(args.apk).resolve()
            if args.apk
            else build_apk(setup, out, args.seed, Path(args.ghost_field).resolve() if args.ghost_field else None)
        )
    except CheckError as error:
        log(f"FAIL build: {error}")
        return 1
    header["apk"] = str(apk)
    for index, shape in enumerate(shapes):
        extras = args.extras == "all" or (args.extras == "first" and index == 0)
        results.append(run_shape(setup, shape, apk, out, args, extras and not args.plant))
        write_report(out, results, header)
    alive = leftovers(out)
    for line in alive:
        log(f"FAIL left running: {line}")
    passed = [result["shape"] for result in results if result["passed"]]
    log(f"report: {out / 'report.md'}")
    if len(passed) == len(results) and not alive:
        log(f"all {len(results)} shape(s) passed: {', '.join(passed)}")
        return 0
    failed = [result["shape"] for result in results if not result["passed"]]
    log(f"FAILED: {', '.join(failed) or 'processes left running'}")
    return 1


def _stopped(signum: int, _frame: object) -> None:
    raise KeyboardInterrupt(f"signal {signum}")


def main() -> int:
    parser = argparse.ArgumentParser(
        prog="phone", description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter
    )
    commands = parser.add_subparsers(dest="command", required=True)
    runner = commands.add_parser("run", help="build the test APK and play a game by touch on each shape")
    runner.add_argument("--shapes", default=",".join(DEFAULT_SHAPES), help="comma-separated (default: %(default)s)")
    runner.add_argument("--out", help="an empty folder for this run (default: a new one under BRAMBLE_PHONE_DIR)")
    runner.add_argument("--apk", help="a test APK from an earlier run, instead of building one")
    runner.add_argument("--ghost-field", help="a field made with make_field.sh (default: a two-game one is made)")
    runner.add_argument("--seed", type=int, default=7, help="the game's seed (default: %(default)s)")
    runner.add_argument("--gpu", default=GPU_DEFAULT, help="the emulator's -gpu mode (default: %(default)s)")
    runner.add_argument(
        "--extras",
        choices=("first", "all", "none"),
        default="first",
        help="which shapes also try Back, Home, a long press and turning the phone (default: %(default)s)",
    )
    runner.add_argument("--plant", choices=PLANTS, default="", help="break the run on purpose, to prove it fails")
    commands.add_parser("shapes", help="list the phone shapes")
    args = parser.parse_args()
    # A stop from outside (also when started in the background, where Ctrl-C is ignored) still
    # runs the clean-up that stops the emulator.
    for stop in (signal.SIGINT, signal.SIGTERM, signal.SIGHUP):
        signal.signal(stop, _stopped)
    if args.command == "shapes":
        for name, (width, height, dpi, what) in SHAPES.items():
            print(
                f"{name:14} {width} x {height} px at {dpi} dpi: {what}"
                f"{'' if name in DEFAULT_SHAPES else ' (not in the default run)'}"
            )
        return 0
    try:
        return command_run(args)
    except KeyboardInterrupt:
        log("stopped; the emulator and adb of this run were shut down")
        return 130


if __name__ == "__main__":
    sys.exit(main())
