# Test the recorded-opponent game on an emulated phone by touch

This driver checks the earlier start screen and the staged field. The ordinary table has its own menu and a Keepsake choice. Touch coverage of that path is still open.

```bash
tools/phone/phone
```

It builds a test APK of this checkout, then at each of three phone shapes starts a headless
Android emulator, installs the game and plays one whole game through the touch screen. It exits
0 only when every shape passes. About 25 minutes on a quiet machine: five for the build, five to
eight a shape. `--shapes phone-small` runs one shape, and `--apk <run>/bramble-x86_64-test.apk`
skips the build.

On the Optiplex the emulator and the export templates are not in the usual places:

```bash
BRAMBLE_PHONE_SDK=/data/bramble-scout/android-sdk \
BRAMBLE_PHONE_TEMPLATES=/data/bramble-scout/xdg-data/godot/export_templates \
BRAMBLE_PHONE_DIR=/data/weekend/b1/runs CARGO_TARGET_DIR=/data/weekend/b1/cargo-target \
tools/phone/phone
```

**What an emulator cannot show:** touch feel, a real GPU, real speed, sound. This one draws with
software, one to two seconds a frame, and its taps always land on the middle of their target.
A pass says the screens work by touch, not that a finger can use them. iPhone needs a Mac.
What the tool found is in [docs/workstreams/phone/findings.md](../../docs/workstreams/phone/findings.md).

## Requirements

- `godot` at the version in `tools/versions.env`, with its Android export template.
- A JDK 17 (`JAVA_HOME`) and an Android SDK with the build-tools in `tools/versions.env`
  (`ANDROID_HOME`, default `/opt/android-sdk`).
- An Android SDK with the emulator, platform-tools and the system image
  `system-images;android-34;default;x86_64` (`BRAMBLE_PHONE_SDK`, default `ANDROID_HOME`).
  Proved with emulator 37.3.10, platform-tools 37.0.3 and revision 4 of the image.
- `/dev/kvm` readable and writable by the user.
- `cargo`, `rsync`, Python 3 with Pillow. `cargo` is needed even with `--ghost-field`: staging a
  field checks it with the league's Rust tools.
- About 4.5 GB of memory and four free cores. The emulator starts in its own systemd scope
  (memory capped at 8 GB) where a user systemd is available. On the Optiplex that scope sits
  outside the T3 agents' shared CPU allowance, so a running shape takes CPU ahead of other
  agents' jobs, and `nice` on the tool does not change that.

No display, no sudo and no AVD made beforehand. The build's Godot, the build's adb and each
emulator's adb get a settings folder, home folder, temp folder and adb server port of their
own: this machine's Godot settings and any other adb server are not touched.

## What passes

A shape passes only when all of this holds, in one launch of the app:

1. The game's log has `boot: main scene ready`, once.
2. A tap on Play opens the buy screen.
3. A swipe from a shop card to an empty slot buys it: that card stands on that slot, and the
   gold is lower.
4. The game is played on by taps and swipes to its result screen (`phone-probe: screen result`
   in the log). Going back to the start screen on the way fails.
5. The game logged no problem line (`ERROR`, `WARNING`, `SCRIPT ERROR`, a parse error, a crash),
   by the pattern of `scripts/godot_log.sh`. One engine line is tolerated, in the phone's log
   only: `PHONE_LOG_TOLERATED` in `phone.py`, with its reason.
6. The start, buy and result screenshots are three different pictures, none blank, and the
   game named each of those screens when asked. Two pictures are the same under a mean
   difference of 2 (of 255) between their 160 x 90 grey copies: one still screen taken twice
   measures 0.0 to 0.6, start against result 5.0 to 6.4, either against the buy screen about 20.
7. Android did not put up "isn't responding" over the game, and no emulator or adb is left
   running.

The screen is read from a probe, [`phone_probe.gd`](phone_probe.gd), which the tool adds as an
autoload to its scratch copy of the project. It only reads; all input is `adb shell input`. So
the APK tested differs from the shipped one by that autoload, by exporting `x86_64` instead of
ARM, and by selecting the staged field (`--ghost-field`) and a fixed seed (`--seed`).

Four planted breaks prove the checks can fail (each about three minutes with
`--shapes phone-small --apk <an earlier run's APK>`):

| Break | Must fail at |
|---|---|
| `--plant no-play-tap`: Play is never tapped | 2 |
| `--plant wrong-tap`: the tap lands beside Play | 2 |
| `--plant frozen-frame`: every screenshot after the first is the first again | 6 |
| `--gpu swiftshader_indirect`: this graphics mode draws the game blank | 5 and 6 |

How it plays: each turn it swipes every shop unit it can afford onto an empty slot, taps the
tier button with gold left over, picks the first option of a Discover and taps End turn. The
first fight is watched, later ones skipped with Skip. One short game: spells, selling, late
boards, the Compost and aura panels and the past-boards screen are not reached.

The report gives, per shape, the bars around the game's picture, the size in dp of what the run
pressed, and the nominal font size in sp of a sample of text (text nodes with a plain font size,
and cards' attack and health; not coin prices or keyword symbols).

## What a run leaves behind

In a new folder under `BRAMBLE_PHONE_DIR` (default `~/.local/state/bramble/phone/`), or `--out`:

```
report.md, report.json           what passed, why anything failed, the measurements
bramble-x86_64-test.apk          the test APK (about 156 MB), with its signature (.idsig)
bramble-x86_64-test.apk.json     the build it came from, which a later --apk run reports
build/*.log                      import, ghost field and export logs
<shape>/shots, probe, logcat.txt, emulator.log, result.json
```

Old run folders are never deleted: remove them yourself. The scratch project copy, the ghost
field and each emulated phone's disks are deleted as the run goes; a run killed while building
keeps its copy (about 280 MB).

Outside that folder:

- The Rust build of the ghost field tools, in `CARGO_TARGET_DIR` (default
  `tools/league/target`, ignored by Git; about 120 MB), and cargo's own cache in `~/.cargo`.
- Nothing else, checked on 5 Dec 2026 by listing them before and after a run. The build's
  Godot and adb, and each emulator and its adb, run with `HOME`, `TMPDIR` and the `XDG_*`
  folders inside the run folder, so the adb port file (`~/.android/adb.<port>`), the emulator's
  crash-report folder (`/tmp/android-<user>/`) and adb's log (`/tmp/adb.<uid>.log`) land there
  and go with it.

## Trying the gestures by hand

The tool used to try other gestures too; what they showed is on the findings page. To try one
again, start a run, and while the game is up use that run's adb (`ANDROID_ADB_SERVER_PORT` of
the emulator process) with `adb -s emulator-<port> shell`:

- a long press: `input motionevent DOWN x y`, wait, `input motionevent UP x y`
- Android's Back and Home: `input keyevent BACK`, `input keyevent HOME`
- turning the phone: `settings put system accelerometer_rotation 1`, then `adb emu rotate`
- a larger font: `settings put system font_scale 1.3`
- typing: `input text sentry`; is the keyboard up: `dumpsys input_method | grep mInputShown`
