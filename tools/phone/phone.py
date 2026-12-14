#!/usr/bin/env python3
"""Run the Android build on an emulated phone and play one whole game by touch (README.md).

    tools/phone/phone                       # build a test APK, then every phone shape
    tools/phone/phone --shapes phone-small  # one shape

Exit 0 only when, on every shape, in one launch of the app: a tap on Play opened the buy screen,
a swipe put a shop card on the board, the game was played by touch to its result screen, the
game logged no problem line, and the start, buy and result screenshots are three different
pictures, none of them blank.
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
SYSTEM_IMAGE = "system-images/android-34/default/x86_64"
# What scripts/godot_log.sh counts as a problem line in a Godot log.
PROBLEM_RE = re.compile(
    r"(^|[^A-Za-z_])(ERROR|WARNING|SCRIPT ERROR|Parse Error)[: ]|\[GUT (ERROR|WARNING)\]|handle_crash"
)
# The one line of the game's log on a phone that is tolerated. Godot 4.7.2's Android start-up
# asks for an XR project setting the project does not define and logs this once on every start,
# before the main scene loads; no file of this project names the setting. It is tolerated in the
# phone's log only: import and export logs are judged as the gate judges them.
PHONE_LOG_TOLERATED = (re.compile(r"WARNING: Property not found: 'xr/shaders/enabled'\."),)

# name: (width, height, dpi, what it stands for), as the maker gives them: the game turns a
# phone on its side.
SHAPES: dict[str, tuple[int, int, int, str]] = {
    "phone-20x9": (1080, 2400, 420, "20:9 phone, 914 x 411 dp (most phones sold since 2020)"),
    "phone-16x9": (1080, 1920, 420, "16:9 phone, 731 x 411 dp"),
    "phone-small": (720, 1280, 320, "small 16:9 phone, 640 x 360 dp"),
}
PLANTS = ("no-play-tap", "wrong-tap", "frozen-frame")
# The screens whose probe answer and picture every run must have, each a different picture.
REQUIRED = ("start", "recruit", "result")
# Two screenshots count as the same picture under this mean difference (0 to 255) between their
# 160 x 90 grey copies. Measured on 5 Dec's runs: one still screen captured twice differs by 0.0
# to 0.6; the start and result screens, which share a backdrop, by 5.0 to 6.4; either and the
# buy screen by about 20.
SAME_PICTURE = 2.0
EMULATOR_MEMORY_CAP = "8G"

BOOT_TIMEOUT = 300
READY_TIMEOUT = 240
SCREEN_TIMEOUT = 180
FIGHT_TIMEOUT = 600
GAME_TIMEOUT = 3600


class CheckError(Exception):
    """A check of the run did not hold: the shape fails with this as its reason."""


class WaitTimeoutError(CheckError):
    """A wait for a screen ran out. The one CheckError a caller may choose to carry on from."""


def own_adb(env: dict[str, str]) -> dict[str, str]:
    """Drops the settings adb puts before ANDROID_ADB_SERVER_PORT, so a private port is the one used."""
    for name in ("ADB_SERVER_SOCKET", "ANDROID_ADB_SERVER_ADDRESS"):
        env.pop(name, None)
    return env


def log(message: str) -> None:
    print(f"phone: {message}", flush=True)


def run(cmd: list[str], *, timeout: float, env: dict[str, str] | None = None, log_to: Path | None = None) -> int:
    """Runs a command to its end, its output in log_to, and returns its exit code.

    The command gets its own process group, stopped as a whole when it runs out of time or this
    tool is stopped, so a script's own children (cargo, Godot) do not outlive it.
    """
    with log_to.open("w") if log_to else contextlib.nullcontext(subprocess.DEVNULL) as out:
        process = subprocess.Popen(cmd, env=env, stdout=out, stderr=subprocess.STDOUT, start_new_session=True)
        try:
            return process.wait(timeout)
        except BaseException:
            for stop in (signal.SIGTERM, signal.SIGKILL):
                with contextlib.suppress(ProcessLookupError, PermissionError):
                    os.killpg(process.pid, stop)
                with contextlib.suppress(subprocess.TimeoutExpired):
                    process.wait(5)
            raise


def problem_lines(text: str, tolerated: tuple[re.Pattern[str], ...] = ()) -> list[str]:
    """The lines of a Godot log that count as problems."""
    return [
        line
        for line in text.splitlines()
        if PROBLEM_RE.search(line) and not any(pattern.search(line) for pattern in tolerated)
    ]


def gate_allowlist() -> tuple[re.Pattern[str], ...]:
    """What the gate tolerates in any Godot log (tools/checks/log_allowlist.txt)."""
    lines = (ROOT / "tools/checks/log_allowlist.txt").read_text().splitlines()
    return tuple(re.compile(line) for line in lines if line.strip() and not line.lstrip().startswith("#"))


def grey(image: object) -> list[int]:
    """A screenshot as a 160 x 90 grey copy, for telling pictures apart."""
    return list(image.convert("L").resize((160, 90)).tobytes())  # type: ignore[attr-defined]


def is_blank(pixels: list[int]) -> bool:
    """Whether a grey copy shows nothing: next to one flat shade."""
    mean = sum(pixels) / len(pixels)
    spread = (sum((value - mean) ** 2 for value in pixels) / len(pixels)) ** 0.5
    return spread < 3.0 or len(set(pixels)) < 8


def difference(first: list[int], second: list[int]) -> float:
    """The mean difference between two grey copies, 0 to 255."""
    return sum(abs(a - b) for a, b in zip(first, second, strict=True)) / len(first)


def check_picture(name: str, pixels: list[int], seen: dict[str, list[int]]) -> None:
    """A required screen's picture must show something, and not be one already taken as another screen."""
    if is_blank(pixels):
        raise CheckError(f"the screenshot of '{name}' is blank")
    for other, earlier in seen.items():
        apart = difference(pixels, earlier)
        if apart < SAME_PICTURE:
            raise CheckError(
                f"the screenshot of '{name}' is the same picture as that of '{other}' "
                f"(mean difference {apart:.1f} of 255): the picture on the phone is not changing"
            )


def free_port() -> int:
    with socket.socket() as sock:
        sock.bind(("127.0.0.1", 0))
        return int(sock.getsockname()[1])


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

    def check(self, build: bool) -> None:
        """Stops with every missing piece named at once."""
        missing: list[str] = []
        version = self.versions["GODOT_VERSION"]
        tools = self.versions["ANDROID_BUILD_TOOLS"]
        if build:
            if not shutil.which(self.godot):
                missing.append(f"godot {version} (GODOT={self.godot})")
            if not (self.java_home / "bin/java").exists():
                missing.append(f"a JDK at JAVA_HOME ({self.java_home})")
            if not (self.build_sdk / "build-tools" / tools).is_dir():
                missing.append(f"Android build-tools {tools} in ANDROID_HOME ({self.build_sdk})")
            if not (self.templates / f"{version}.stable/android_debug.apk").exists():
                missing.append(f"the Android export template under {self.templates} (BRAMBLE_PHONE_TEMPLATES)")
            if shutil.which("cargo") is None:
                missing.append("cargo: the ghost field is made, and always checked, by the league's Rust tools")
        for needed in (self.adb, self.emulator, self.emu_sdk / SYSTEM_IMAGE / "system.img"):
            if not needed.exists():
                missing.append(f"{needed} (BRAMBLE_PHONE_SDK)")
        if not os.access("/dev/kvm", os.R_OK | os.W_OK):
            missing.append("read and write access to /dev/kvm (the emulator needs KVM)")
        try:
            import PIL  # noqa: F401
        except ImportError:
            missing.append("Pillow (python3 -m pip install pillow)")
        if missing:
            raise SystemExit("phone: cannot run here; missing:\n  " + "\n  ".join(missing))


# ---- the test APK ----


def patch_project(project: Path, seed: int) -> None:
    """In the copy only: the probe as an autoload, and the APK preset for this machine's emulator."""
    (project / "phone_probe").mkdir()
    shutil.copy(Path(__file__).with_name("phone_probe.gd"), project / "phone_probe/phone_probe.gd")
    settings = project / "project.godot"
    text = settings.read_text()
    if "[autoload]\n" not in text:
        raise CheckError("project.godot has no [autoload] section to add the probe to")
    probe = '[autoload]\n\nPhoneProbe="*res://phone_probe/phone_probe.gd"\n'
    settings.write_text(text.replace("[autoload]\n", probe, 1))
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
        "command_line/extra_args": f'"-- --seed {seed} --ghost-field res://ghosts/field"',
    }
    for key, value in changes.items():
        section, count = re.subn(rf"^{re.escape(key)}=.*$", f"{key}={value}", section, flags=re.M)
        if count != 1:
            raise CheckError(f"export_presets.cfg: the '{PRESET}' preset has no {key} line")
    presets.write_text(text[:start] + section + text[end:])


def build_env(setup: Setup, build: Path) -> tuple[dict[str, str], dict[str, str]]:
    """The environment of the build's scripts, and of the Godot runs among them.

    Godot gets folders of its own under the build: its Android export reads the JDK and SDK from
    editor settings, so this machine's settings are neither read nor changed. Godot's export also
    runs adb, so that gets a server port, a home and a temp folder of its own too: the build can
    never reach an adb server that another job is using.
    """
    for folder in ("xdg-config/godot", "xdg-data/godot", "xdg-cache", "home", "tmp"):
        (build / folder).mkdir(parents=True)
    series = setup.versions["GODOT_VERSION"].rsplit(".", 1)[0]
    (build / f"xdg-config/godot/editor_settings-{series}.tres").write_text(
        '[gd_resource type="EditorSettings" format=3]\n\n[resource]\n'
        f'export/android/java_sdk_path = "{setup.java_home}"\n'
        f'export/android/android_sdk_path = "{setup.build_sdk}"\n'
    )
    (build / "xdg-data/godot/export_templates").symlink_to(setup.templates)
    env = own_adb(dict(os.environ))
    env.update(
        XDG_CONFIG_HOME=str(build / "xdg-config"),
        XDG_DATA_HOME=str(build / "xdg-data"),
        XDG_CACHE_HOME=str(build / "xdg-cache"),
        ANDROID_ADB_SERVER_PORT=str(free_port()),
        GODOT=setup.godot,
    )
    # The field scripts build Rust: cargo and rustup keep the real home.
    env.setdefault("CARGO_TARGET_DIR", str(ROOT / "tools/league/target"))
    return env, dict(env, HOME=str(build / "home"), TMPDIR=str(build / "tmp"))


def build_apk(setup: Setup, out: Path, seed: int, field: Path | None, built_from: str) -> Path:
    """Exports an x86_64 debug APK of the working tree, with the probe, from a scratch copy."""
    build = out / "build"
    project = build / "project"
    project.mkdir(parents=True)
    log("copying the working tree (tracked and untracked files, not ignored ones)")
    listed = subprocess.run(
        ["git", "ls-files", "-z", "-co", "--exclude-standard"], cwd=ROOT, capture_output=True, check=True
    ).stdout.split(b"\0")
    names = b"\0".join(name for name in listed if name and (ROOT / os.fsdecode(name)).is_file())
    subprocess.run(["rsync", "-a", "--from0", "--files-from=-", f"{ROOT}/", f"{project}/"], input=names, check=True)
    patch_project(project, seed)
    env, godot_env = build_env(setup, build)
    godot = [setup.godot, "--headless", "--path", str(project)]
    apk = out / "bramble-x86_64-test.apk"
    try:
        # The first import can log errors from a cold class cache (check.sh, step import): judge a second.
        log("importing the copy")
        run([*godot, "--import"], timeout=900, env=godot_env, log_to=build / "import-1.log")
        status = run([*godot, "--import"], timeout=900, env=godot_env, log_to=build / "import-2.log")
        found = problem_lines((build / "import-2.log").read_text(), gate_allowlist())
        if status != 0 or found:
            raise CheckError(f"import failed (exit {status}, log {build / 'import-2.log'}): {found[:3]}")
        if field is None:
            log("making a two-game ghost field")
            field = build / "field/store"
            maker = [str(project / "tools/league/proof/make_field.sh"), str(field), "2"]
            if run(maker, timeout=1800, env=env, log_to=build / "field.log") != 0:
                raise CheckError(f"could not make a ghost field (log {build / 'field.log'})")
        stage = [str(project / "scripts/stage_ghost_field.sh"), str(project), str(field)]
        if run(stage, timeout=900, env=env, log_to=build / "stage-field.log") != 0:
            raise CheckError(f"the ghost field does not fit this tree's rules (log {build / 'stage-field.log'})")
        log("exporting the x86_64 test APK")
        export = [*godot, "--export-debug", PRESET, str(apk)]
        status = run(export, timeout=1200, env=godot_env, log_to=build / "export.log")
        found = problem_lines((build / "export.log").read_text(), gate_allowlist())
        if status != 0 or found or not apk.exists():
            raise CheckError(f"export failed (exit {status}, log {build / 'export.log'}): {found[:3]}")
    finally:
        # whatever adb server the export started, on this build's own port
        with contextlib.suppress(subprocess.TimeoutExpired, OSError):
            run([str(setup.build_sdk / "platform-tools/adb"), "kill-server"], timeout=30, env=godot_env)
    # The copy, its import cache and the field are scratch; the APK and the logs stay.
    for scratch in ("project", "xdg-config", "xdg-data", "xdg-cache", "home", "tmp", "field"):
        shutil.rmtree(build / scratch, ignore_errors=True)
    # which build the APK is, kept beside it for a later run that is given this APK
    Path(f"{apk}.json").write_text(json.dumps({"built_from": built_from}))
    log(f"built {apk} ({apk.stat().st_size // 1048576} MB)")
    return apk


# ---- the emulator ----


def free_console_port() -> int:
    """An even port the emulator accepts (5554 to 5682) with the next one free too."""
    for port in range(5682, 5553, -2):
        with contextlib.suppress(OSError), socket.socket() as first, socket.socket() as second:
            first.bind(("127.0.0.1", port))
            second.bind(("127.0.0.1", port + 1))
            return port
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
        # Everything the emulator and adb write goes under this folder, deleted at the end: the
        # phone's disks, adb's key and port file (in HOME), temp files and crash reports.
        self.home = work / "emulator"
        for folder in ("avd", "home/.android", "tmp"):
            (self.home / folder).mkdir(parents=True)
        self.env = own_adb(dict(os.environ))
        self.env.update(
            HOME=str(self.home / "home"),
            TMPDIR=str(self.home / "tmp"),
            ANDROID_TMP=str(self.home / "tmp"),
            ANDROID_SDK_ROOT=str(setup.emu_sdk),
            ANDROID_HOME=str(setup.emu_sdk),
            ANDROID_AVD_HOME=str(self.home / "avd"),
            ANDROID_USER_HOME=str(self.home / "home/.android"),
            ANDROID_EMULATOR_HOME=str(self.home / "home/.android"),
            ANDROID_ADB_SERVER_PORT=str(free_port()),
        )

    def _write_avd(self) -> None:
        avd = self.home / "avd" / f"{self.shape}.avd"
        avd.mkdir()
        about = f"avd.ini.encoding=UTF-8\npath={avd}\ntarget=android-34\n"
        (self.home / "avd" / f"{self.shape}.ini").write_text(about)
        config = {
            "avd.ini.encoding": "UTF-8",
            "abi.type": "x86_64",
            "hw.cpu.arch": "x86_64",
            "hw.cpu.ncore": 3,
            "hw.ramSize": 3072,
            "vm.heapSize": 256,
            "disk.dataPartition.size": "2G",
            "hw.lcd.width": self.width,
            "hw.lcd.height": self.height,
            "hw.lcd.density": self.dpi,
            "hw.initialOrientation": "portrait",
            "hw.keyboard": "no",
            "hw.mainKeys": "no",
            "hw.gpu.enabled": "yes",
            "hw.audioInput": "no",
            "hw.audioOutput": "no",
            "hw.camera.back": "none",
            "hw.camera.front": "none",
            "hw.sdCard": "no",
            "image.sysdir.1": f"{SYSTEM_IMAGE}/",
            "tag.id": "default",
            "tag.display": "Default Android System Image",
            "PlayStore.enabled": "no",
            "fastboot.forceColdBoot": "yes",
        }
        (avd / "config.ini").write_text("".join(f"{key}={value}\n" for key, value in config.items()))

    def adb(self, *args: str, timeout: float = 60, binary: bool = False) -> subprocess.CompletedProcess:
        cmd = [str(self.setup.adb), "-s", self.serial, *args]
        return subprocess.run(cmd, timeout=timeout, env=self.env, capture_output=True, text=not binary, check=False)

    def shell(self, command: str, timeout: float = 60) -> str:
        return str(self.adb("shell", command, timeout=timeout).stdout)

    def start(self) -> None:
        self._write_avd()
        adb = str(self.setup.adb)
        subprocess.run([adb, "start-server"], env=self.env, capture_output=True, timeout=60, check=False)
        began = time.monotonic()
        # Its own scope with a memory cap where a user systemd is available, as tools/look runs
        # its games. (On the Optiplex that scope also has its own share of the CPU, apart from
        # the agents' other jobs: without it a busy machine starves the emulator.)
        cap = ["systemd-run", "--user", "--scope", "-q", "-p", f"MemoryMax={EMULATOR_MEMORY_CAP}"]
        if not shutil.which("systemd-run") or subprocess.run([*cap, "true"], capture_output=True).returncode:
            cap = []
        options = ["-no-window", "-no-audio", "-no-boot-anim", "-no-snapshot", "-wipe-data", "-no-metrics"]
        emulator = [str(self.setup.emulator), "-avd", self.shape, *options, "-gpu", self.gpu, "-port", str(self.port)]
        log_path = self.work / "emulator.log"
        with log_path.open("wb") as out:
            self.process = subprocess.Popen(
                [*cap, *emulator], env=self.env, stdout=out, stderr=subprocess.STDOUT, start_new_session=True
            )
        while time.monotonic() - began < BOOT_TIMEOUT:
            if self.process.poll() is not None:
                raise CheckError(f"the emulator exited with code {self.process.returncode} (log {log_path})")
            # booted, and the package service answers (an install just after boot fails otherwise)
            with contextlib.suppress(subprocess.TimeoutExpired):
                booted = self.shell("getprop sys.boot_completed", 10).strip() == "1"
                if booted and "package:" in self.shell("pm path android", 10):
                    seconds = time.monotonic() - began
                    log(f"{self.shape}: emulator up in {seconds:.0f} s ({self.serial}, gpu {self.gpu})")
                    return
            time.sleep(2)
        raise CheckError(f"the emulator did not boot in {BOOT_TIMEOUT} s (gpu {self.gpu}, log {log_path})")

    def start_logcat(self, path: Path) -> None:
        self.adb("logcat", "-c")
        tags = ["godot:V", "AndroidRuntime:E", "DEBUG:E", "*:S"]
        command = [str(self.setup.adb), "-s", self.serial, "logcat", "-v", "time", *tags]
        with path.open("wb") as out:
            self.logcat = subprocess.Popen(command, env=self.env, stdout=out, stderr=subprocess.STDOUT)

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
            for stop in (signal.SIGTERM, signal.SIGKILL):
                with contextlib.suppress(ProcessLookupError, PermissionError):
                    os.killpg(self.process.pid, stop)
                    time.sleep(2)
            with contextlib.suppress(subprocess.TimeoutExpired):
                self.process.wait(10)
        with contextlib.suppress(subprocess.TimeoutExpired, OSError):
            adb = str(self.setup.adb)
            subprocess.run([adb, "kill-server"], env=self.env, capture_output=True, timeout=20, check=False)
        shutil.rmtree(self.home, ignore_errors=True)


# ---- one game, by touch ----


class Game:
    """Installs the APK on a running emulator and plays one game through the touch screen."""

    def __init__(self, emulator: Emulator, apk: Path, work: Path, plant: str) -> None:
        self.emu = emulator
        self.apk = apk
        self.work = work
        self.plant = plant
        self.shots = work / "shots"
        self.probes = work / "probe"
        self.shots.mkdir()
        self.probes.mkdir()
        self.logcat = work / "logcat.txt"
        self.asked = 0
        self.frozen: bytes = b""
        self.last_dialog_check = time.monotonic()
        self.transform: list[float] = [1.0, 0.0, 0.0, 1.0, 0.0, 0.0]
        self.turn: object = None
        self.tried: set[str] = set()
        # the pictures of the required screens, as grey copies, for telling them apart
        self.pictures: dict[str, list[int]] = {}
        self.result: dict = {
            "shape": emulator.shape,
            "device": {"width": emulator.width, "height": emulator.height, "dpi": emulator.dpi},
            "checks": {},
            "screens": [],
            "shots": [],
            "taps": 0,
            "swipes": 0,
        }

    # -- the log and the probe --

    def log_text(self) -> str:
        return self.logcat.read_text(errors="replace") if self.logcat.exists() else ""

    def screen(self) -> str:
        """The screen the probe last named."""
        found = re.findall(re.escape(PROBE) + r"screen (\S+)", self.log_text())
        return found[-1] if found else "none"

    def wait_screen(self, test: object, timeout: float, what: str) -> str:
        """Waits until `test` holds of the screen's name."""
        deadline = time.monotonic() + timeout
        while time.monotonic() < deadline:
            now = self.screen()
            if test(now):  # type: ignore[operator]
                return now
            self.alive()
            time.sleep(0.5)
        raise WaitTimeoutError(f"{what}: waited {timeout:.0f} s, the screen is still '{self.screen()}'")

    def alive(self, now: bool = False) -> None:
        """Fails when the emulator has stopped, or Android says the game is not responding."""
        if self.emu.process is not None and self.emu.process.poll() is not None:
            raise CheckError("the emulator stopped during the game")
        if not now and time.monotonic() - self.last_dialog_check < 15:
            return
        self.last_dialog_check = time.monotonic()
        with contextlib.suppress(subprocess.TimeoutExpired):
            if "Application Not Responding" in self.emu.shell("dumpsys window | grep mCurrentFocus", 30):
                raise CheckError(
                    'Android put up its "isn\'t responding" dialog over the game (host load '
                    f"{os.getloadavg()[0]:.0f} on {os.cpu_count()} cores; the emulator needs about four free)"
                )

    def ask(self, timeout: float = 60) -> dict:
        """Asks the probe what is on screen (phone_probe.gd) and reads its answer."""
        self.asked += 1
        ask_id = f"a{self.asked}"
        self.emu.shell(f"run-as {PACKAGE} sh -c 'echo {ask_id} > files/phone_probe_ask'")
        deadline = time.monotonic() + timeout
        while time.monotonic() < deadline:
            raw = self.emu.adb("exec-out", "run-as", PACKAGE, "cat", "files/phone_probe_answer.json").stdout
            with contextlib.suppress(ValueError):
                answer = json.loads(raw)
                if answer.get("id") == ask_id:
                    self.transform = answer["display"]["final_transform"]
                    return dict(answer)
            self.alive()
            time.sleep(0.4)
        raise CheckError(f"the probe did not answer in {timeout:.0f} s (screen '{self.screen()}')")

    # -- touch --

    def to_device(self, at: list[float]) -> tuple[int, int]:
        """A point of the game's viewport as a point of the phone's screen."""
        xx, xy, yx, yy, ox, oy = self.transform
        return round(xx * at[0] + yx * at[1] + ox), round(xy * at[0] + yy * at[1] + oy)

    def tap(self, at: list[float], what: str) -> None:
        x, y = self.to_device(at)
        log(f"{self.emu.shape}: tap {what} at {x},{y}")
        self.result["taps"] += 1
        self.emu.shell(f"input tap {x} {y}")

    def swipe(self, start: list[float], end: list[float], what: str) -> None:
        x1, y1 = self.to_device(start)
        x2, y2 = self.to_device(end)
        log(f"{self.emu.shape}: swipe {what} from {x1},{y1} to {x2},{y2}")
        self.result["swipes"] += 1
        self.emu.shell(f"input swipe {x1} {y1} {x2} {y2} 700")

    def tap_control(self, state: dict, name: str) -> bool:
        """Taps the middle of a control the probe listed by its node name."""
        for control in state["controls"]:
            if control["name"] == name:
                x, y, w, h = control["rect"]
                self.tap([x + w / 2, y + h / 2], name)
                return True
        return False

    # -- looking --

    def shot(self, name: str) -> list[int]:
        """A screenshot, kept as a JPEG; returns its grey copy."""
        from PIL import Image

        raw = self.emu.adb("exec-out", "screencap", "-p", binary=True, timeout=60).stdout
        if self.plant == "frozen-frame":
            # PLANT: every picture after the first is the first again, as a frozen renderer gives
            self.frozen = self.frozen or raw
            raw = self.frozen
        try:
            image = Image.open(io.BytesIO(raw))
            image.load()
        except OSError as error:
            raise CheckError(f"screenshot '{name}' could not be read: {error}") from error
        path = self.shots / f"{len(self.result['shots']) + 1:02d}-{name}.jpg"
        image.convert("RGB").save(path, quality=88)
        pixels = grey(image)
        blank = is_blank(pixels)
        self.result["shots"].append({"file": path.name, "size": list(image.size), "blank": blank})
        log(f"{self.emu.shape}: shot {path.name} {image.size[0]}x{image.size[1]}{' BLANK' if blank else ''}")
        return pixels

    def look(self, name: str) -> dict | None:
        """The first time a screen is reached: the probe's answer and a screenshot, both kept.

        The answer must name the screen asked for. Of a required screen (start, buy, result) the
        picture must not be blank and must differ from the other required screens' pictures. A
        screen that has gone by the time the probe answers (a short fight) is not kept.
        """
        if name in self.result["screens"]:
            return None
        time.sleep(2.0)
        state = self.ask()
        if state["screen"] != name:
            if name in REQUIRED:
                raise CheckError(f"the probe was asked about '{name}' and answered for '{state['screen']}'")
            return None
        self.result["screens"].append(name)
        (self.probes / f"{name.replace(':', '-')}.json").write_text(json.dumps(state, indent=1))
        pixels = self.shot(name.replace(":", "-"))
        if name not in REQUIRED:
            return state
        check_picture(name, pixels, self.pictures)
        self.pictures[name] = pixels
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
        self.emu.start_logcat(self.logcat)
        self.emu.shell(f"am start -n {launcher}")
        deadline = time.monotonic() + READY_TIMEOUT
        while READY_LINE not in self.log_text():
            if time.monotonic() > deadline:
                raise CheckError(f"the game did not print '{READY_LINE}' in {READY_TIMEOUT} s (log {self.logcat})")
            self.alive()
            time.sleep(1)
        log(f"{self.emu.shape}: '{READY_LINE}'")

    def play(self) -> None:
        began = time.monotonic()
        self.install_and_start()
        self.wait_screen(lambda name: name == "start", SCREEN_TIMEOUT, "start screen")
        start = self.look("start") or self.ask()
        self.result["display"] = start["display"]

        # Touch check 1: a tap on Play must open the buy screen.
        if self.plant == "no-play-tap":
            log(f"{self.emu.shape}: PLANT no-play-tap: Play is not tapped")
        elif self.plant == "wrong-tap":
            log(f"{self.emu.shape}: PLANT wrong-tap: tapping beside Play")
            self.tap([200.0, 1000.0], "beside Play (planted)")
        elif not self.tap_control(start, "Button_Play"):
            raise CheckError("the start screen has no Play button the probe can see")
        try:
            self.wait_screen(lambda name: name.startswith("recruit"), 90, "touch")
        except CheckError as error:
            raise CheckError(f"touch check: a tap on Play did not open the buy screen ({error})") from error
        self.result["checks"]["tap_opened_recruit"] = True

        turns = fights = stuck = 0
        while self.screen() != "result":
            if time.monotonic() - began > GAME_TIMEOUT:
                raise CheckError(f"the game was not finished after {GAME_TIMEOUT} s (screen '{self.screen()}')")
            now = self.screen()
            if now.startswith("recruit"):
                before = self.asked
                turns += self._recruit(now)
                stuck = stuck + 1 if self.asked == before else 0
                if stuck > 20:
                    raise CheckError(f"the game is not moving on (screen '{now}', turn {turns})")
            elif now == "fight":
                fights += 1
                self._fight(fights)
            elif now in ("start", "none"):
                # one game in one launch: the checks must not be pieced together from two
                raise CheckError(f"the game went back to '{now}' before its result screen")
            else:
                self.look(now)
                self.alive()
                time.sleep(1)
        self.look("result")
        self.alive(now=True)  # the dialog is looked for every 15 s: look once more before the pass
        self.result["checks"]["reached_result"] = True
        self.result["turns"] = turns
        self.result["seconds"] = round(time.monotonic() - began)
        log(f"{self.emu.shape}: the game reached its result screen after {turns} turns, {self.result['seconds']} s")

    def _fight(self, number: int) -> None:
        """The first fight is watched to its end; later ones are skipped with the Skip button."""
        if number == 1:
            time.sleep(4)
            self.look("fight")
            self.wait_screen(lambda name: name != "fight", FIGHT_TIMEOUT, "the first fight")
            return
        time.sleep(2)
        state = self.ask()
        if state["screen"] == "fight":
            self.tap_control(state, "SkipButton")
            self.wait_screen(lambda name: name != "fight", FIGHT_TIMEOUT, "the fight")

    def _wait_change(self, before: dict, timeout: float = 60) -> dict | None:
        """The probe's answer once the buy screen has drawn a new state, else None."""
        deadline = time.monotonic() + timeout
        while time.monotonic() < deadline and self.screen().startswith("recruit"):
            time.sleep(1.0)
            now = self.ask()
            if now["screen"] != before["screen"] or now["game"].get("shown") != before["game"].get("shown"):
                return now
        return None

    def _recruit(self, name: str) -> int:
        """One touch on the buy screen; returns 1 when it ended the turn."""
        state = self.look(name) or self.ask()
        if not state["screen"].startswith("recruit"):
            return 0
        game = state["game"]
        turn = game.get("turn")
        if turn != self.turn:
            self.turn = turn
            self.tried = set()
            now = f"turn {turn}, gold {game.get('gold')}, tier {game.get('tier')}, health {game.get('health')}"
            log(f"{self.emu.shape}: {now}")
        targets = state["targets"]
        legal = [action for action in game.get("legal_actions", []) if isinstance(action, dict)]
        if state["screen"] == "recruit:discover" and "pick" not in self.tried:
            self.tried.add("pick")
            for target in targets:
                if target["kind"] == "discover":
                    self.tap(target["at"], "the first Discover pick")
                    self._wait_change(state)
                    return 0
        empty = [slot for slot in state["slots"] if slot["empty"]]
        # a shop unit the gold reaches is bought onto an empty slot
        for target in targets if empty else []:
            index, card = target["index"], target.get("card")
            buyable = any(a.get("type") == "buy" and not a.get("spell") and a.get("index") == index for a in legal)
            if target["kind"] == "shop" and buyable and f"buy{index}:{card}" not in self.tried:
                self.tried.add(f"buy{index}:{card}")
                slot = empty[0]["index"]
                self.swipe(target["at"], empty[0]["at"], f"'{card}' from the shop to slot {slot}")
                self._check_buy(state, str(card), slot, self._wait_change(state))
                return 0
        # gold left over goes on the next tier
        cost = game.get("upgrade_cost")
        affordable = cost is not None and int(game.get("gold") or 0) >= int(cost)
        if affordable and any(action.get("type") == "upgrade" for action in legal) and "tier" not in self.tried:
            self.tried.add("tier")
            for target in targets:
                if target["kind"] == "button" and target["id"] == "tier":
                    self.tap(target["at"], "the tier button")
                    self._wait_change(state)
                    return 0
        for target in targets:
            if target["kind"] == "button" and target["id"] == "end_turn":
                self.tap(target["at"], "End turn")
                with contextlib.suppress(WaitTimeoutError):
                    self.wait_screen(lambda screen: not screen.startswith("recruit"), 40, "ending the turn")
                    return 1
                # no fight this round: the next turn is a buy screen again
                return 1 if self.ask()["game"].get("turn") != turn else 0
        raise CheckError("the buy screen has no End turn button the probe can see")

    def _check_buy(self, before: dict, card: str, slot: int, after: dict | None) -> None:
        """Touch check 2, on the first swipe from the shop: that card is on that slot, paid for."""
        if "swipe_bought_card" in self.result["checks"]:
            return
        gold = int(before["game"].get("gold") or 0)
        board = (after or before)["game"].get("board") or []
        there = (board[slot] if slot < len(board) else None) or {}
        gold_after = int(after["game"].get("gold") or 0) if after else gold
        if after is None or there.get("id") != card or gold_after >= gold:
            raise CheckError(
                f"touch check: a swipe of '{card}' from the shop to slot {slot} did not buy it "
                f"(slot {slot} holds {there.get('id', 'nothing')}; gold {gold} before, {gold_after} after)"
            )
        self.result["checks"]["swipe_bought_card"] = True
        self.result["checks"]["bought"] = {"card": card, "slot": slot, "gold": [gold, gold_after]}
        log(f"{self.emu.shape}: the swipe bought '{card}' onto slot {slot}: gold {gold} -> {gold_after}")
        time.sleep(2)
        self.shot("recruit-after-buy")


# ---- judging and reporting ----


def judge(text: str, result: dict) -> list[str]:
    """Every reason a shape fails, from the game's log on the phone and the run's record."""
    reasons: list[str] = []
    ready = text.find(READY_LINE)
    done = text.rfind(PROBE + "screen result")
    if ready < 0:
        reasons.append(f"the log has no '{READY_LINE}'")
    elif text.count(READY_LINE) > 1:
        reasons.append("the game started more than once: the checks must come from one launch")
    if done < 0 or done < ready:
        reasons.append(f"the log has no '{PROBE}screen result' after '{READY_LINE}': the game was not finished")
    for check in ("tap_opened_recruit", "swipe_bought_card"):
        if not result["checks"].get(check):
            reasons.append(f"touch check '{check}' did not pass")
    found = problem_lines(text, PHONE_LOG_TOLERATED)
    if found:
        reasons.append(f"the game logged {len(found)} problem line(s), the first: {found[0].strip()}")
    crashed = [line for line in text.splitlines() if "FATAL EXCEPTION" in line or "Fatal signal" in line]
    if crashed:
        reasons.append(f"the app crashed: {crashed[0].strip()}")
    blank = [shot["file"] for shot in result["shots"] if shot["blank"]]
    if blank:
        reasons.append(f"blank screenshot(s): {', '.join(blank)}")
    missing = [name for name in REQUIRED if name not in result["screens"]]
    if missing:
        reasons.append(f"no probe answer and screenshot kept for: {', '.join(missing)}")
    return reasons


# What the run presses, by the probe's own names: (screen, list in the answer, what names it there).
PRESSED = {
    "Play": ("start", "controls", {"name": "Button_Play"}),
    "a shop card": ("recruit", "targets", {"kind": "shop"}),
    "a board slot": ("recruit", "slots", {}),
    "the tier button": ("recruit", "targets", {"kind": "button", "id": "tier"}),
    "End turn": ("recruit", "targets", {"kind": "button", "id": "end_turn"}),
    "Skip": ("fight", "controls", {"name": "SkipButton"}),
}


def measure(result: dict, probes: Path) -> dict:
    """How the game sits on this screen, and the sizes of what the run pressed and of text it saw."""
    display = result.get("display")
    if not display:
        return {}
    per_dp = result["device"]["dpi"] / 160.0
    xx, _, _, yy, ox, oy = display["final_transform"]
    window_w, window_h = display["window"]
    game_w, game_h = display["viewport"][0] * xx, display["viewport"][1] * yy
    out: dict = {
        "window_px": [window_w, window_h],
        "screen_dp": [round(window_w / per_dp), round(window_h / per_dp)],
        "game_px": [round(game_w), round(game_h)],
        "scale": round(yy, 4),
        "bars_px": {
            "left": round(ox),
            "right": round(window_w - ox - game_w),
            "top": round(oy),
            "bottom": round(window_h - oy - game_h),
        },
        "unused_share": round(max(0.0, 1.0 - (game_w * game_h) / (window_w * window_h)), 3),
        "pressed_dp": {},
        "text_sp": {},
    }
    answers = {path.stem: json.loads(path.read_text()) for path in sorted(probes.glob("*.json"))}
    for what, (screen, kind, wanted) in PRESSED.items():
        for entry in answers.get(screen, {}).get(kind, []):
            if all(entry.get(key) == value for key, value in wanted.items()):
                rect = entry["rect"]
                out["pressed_dp"][what] = [round(rect[2] * xx / per_dp, 1), round(rect[3] * yy / per_dp, 1)]
                break
    # a sample of text: each nominal font size seen, with one example
    for screen, answer in answers.items():
        for text in answer.get("texts", []):
            size = round(text["px"] * yy / per_dp, 1)
            out["text_sp"].setdefault(str(size), f"{text['words']!r} on {screen}")
    return out


def report_lines(result: dict, out: Path) -> list[str]:
    """One shape's part of report.md."""
    shape = result["shape"]
    played = f"{result.get('turns', '?')} turns in {result.get('seconds', '?')} s"
    lines = [f"## {shape}: {'PASS' if result['passed'] else 'FAIL'}", "", SHAPES[shape][3] + "."]
    lines.append(f"{played}, {result['taps']} taps and {result['swipes']} swipes.")
    lines += [f"- FAIL: {reason}" for reason in result["reasons"]]
    measured = result.get("measured")
    if measured:
        bars, window, dp, game = measured["bars_px"], measured["window_px"], measured["screen_dp"], measured["game_px"]
        lines.append(
            f"- Screen {window[0]} x {window[1]} px ({dp[0]} x {dp[1]} dp); "
            f"the game fills {game[0]} x {game[1]} px at scale {measured['scale']}."
        )
        lines.append(
            f"- Bars: left {bars['left']}, right {bars['right']}, top {bars['top']}, bottom {bars['bottom']} px; "
            f"{measured['unused_share'] * 100:.0f}% of the screen is unused."
        )
        pressed = "; ".join(f"{what} {size[0]} x {size[1]} dp" for what, size in measured["pressed_dp"].items())
        lines.append(f"- What the run pressed (Android's guideline is 48 dp): {pressed}")
        lines.append("- Text sizes seen, in sp: the nominal font size of a sample of text nodes, one example each")
        sizes = sorted(measured["text_sp"].items(), key=lambda item: float(item[0]))
        lines += [f"  - {size} sp: {example}" for size, example in sizes]
    lines.append(f"- Screens kept: {', '.join(result['screens'])}; screenshots and probe answers in {out / shape}")
    return [*lines, ""]


def write_report(out: Path, results: list[dict], header: dict) -> None:
    (out / "report.json").write_text(json.dumps({"run": header, "shapes": results}, indent=1))
    planted = f"; PLANT {header['plant']}" if header["plant"] else ""
    lines = [
        "# Phone run",
        "",
        f"{header['when']}; gpu {header['gpu']}{planted}.",
        f"APK: {header['apk']}, built from {header['apk_built_from']}.",
        "",
    ]
    for result in results:
        lines += report_lines(result, out)
    (out / "report.md").write_text("\n".join(lines))


def run_shape(setup: Setup, shape: str, apk: Path, out: Path, gpu: str, plant: str) -> dict:
    work = out / shape
    work.mkdir(parents=True)
    emulator = Emulator(setup, shape, work, gpu)
    game = Game(emulator, apk, work, plant)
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
    result = game.result
    result["reasons"] = ([failure] if failure else []) + judge(game.log_text(), result)
    result["passed"] = not result["reasons"]
    result["measured"] = measure(result, game.probes)
    (work / "result.json").write_text(json.dumps(result, indent=1))
    for reason in result["reasons"]:
        log(f"{shape}: FAIL {reason}")
    if result["passed"]:
        log(f"{shape}: PASS")
    return result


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


def git(*args: str) -> str:
    return subprocess.run(["git", *args], cwd=ROOT, capture_output=True, text=True, check=True).stdout.strip()


def command_run(args: argparse.Namespace) -> int:
    shapes = args.shapes.split(",")
    for shape in shapes:
        if shape not in SHAPES:
            raise SystemExit(f"phone: unknown shape '{shape}' (one of: {', '.join(SHAPES)})")
    setup = Setup()
    setup.check(build=args.apk is None)
    out = Path(args.out).resolve() if args.out else setup.home / time.strftime("%m%d-%H%M%S")
    if out.exists() and any(out.iterdir()):
        raise SystemExit(f"phone: {out} is not empty")
    out.mkdir(parents=True, exist_ok=True)
    log(f"output: {out}")
    header = {"when": time.strftime("%Y-%m-%d %H:%M"), "gpu": args.gpu, "plant": args.plant}
    try:
        if args.apk:
            # the build an APK came from is the one its note names, not this checkout as it stands now
            apk = Path(args.apk).resolve()
            note = Path(f"{apk}.json")
            unknown = "an unknown build (no note beside the APK)"
            header["apk_built_from"] = json.loads(note.read_text())["built_from"] if note.exists() else unknown
        else:
            dirty = " with uncommitted changes" if git("status", "--porcelain") else ""
            header["apk_built_from"] = f"commit {git('rev-parse', '--short=9', 'HEAD')}{dirty}, on {header['when']}"
            field = Path(args.ghost_field).resolve() if args.ghost_field else None
            apk = build_apk(setup, out, args.seed, field, header["apk_built_from"])
    except CheckError as error:
        log(f"FAIL build: {error}")
        return 1
    header["apk"] = str(apk)
    results: list[dict] = []
    for shape in shapes:
        results.append(run_shape(setup, shape, apk, out, args.gpu, args.plant))
        write_report(out, results, header)
    alive = leftovers(out)
    for line in alive:
        log(f"FAIL left running: {line}")
    log(f"report: {out / 'report.md'}")
    failed = [result["shape"] for result in results if not result["passed"]]
    if failed or alive:
        log(f"FAILED: {', '.join(failed) or 'processes left running'}")
        return 1
    log(f"all {len(results)} shape(s) passed: {', '.join(shapes)}")
    return 0


def _stopped(signum: int, _frame: object) -> None:
    raise KeyboardInterrupt(f"signal {signum}")


def main() -> int:
    parser = argparse.ArgumentParser(
        prog="phone", description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter
    )
    parser.add_argument("--shapes", default=",".join(SHAPES), help="comma-separated (default: %(default)s)")
    parser.add_argument("--out", help="an empty folder for this run (default: a new one under BRAMBLE_PHONE_DIR)")
    parser.add_argument("--apk", help="a test APK from an earlier run, instead of building one")
    parser.add_argument("--ghost-field", help="a field made with make_field.sh (default: a two-game one is made)")
    parser.add_argument("--seed", type=int, default=7, help="the game's seed (default: %(default)s)")
    parser.add_argument("--gpu", default="swangle_indirect", help="the emulator's -gpu mode (default: %(default)s)")
    parser.add_argument("--plant", choices=PLANTS, default="", help="break the run on purpose, to prove it fails")
    args = parser.parse_args()
    # A stop from outside (also when started in the background, where Ctrl-C is ignored) still
    # runs the clean-up that stops the emulator.
    for stop in (signal.SIGINT, signal.SIGTERM, signal.SIGHUP):
        signal.signal(stop, _stopped)
    try:
        return command_run(args)
    except KeyboardInterrupt:
        log("stopped; the emulator and adb of this run were shut down")
        return 130


if __name__ == "__main__":
    sys.exit(main())
