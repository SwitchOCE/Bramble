# Run the Android build on an emulated phone and play a game by touch

`tools/phone/phone run` builds a test APK of this checkout, starts a headless Android emulator
at each phone shape, installs the game, plays one whole game through the touch screen, takes a
screenshot of every screen it reaches, and measures what a player would meet there: black bars,
touch targets under 48 dp, text under 12 sp. It exits 0 only when every shape passes.

```bash
tools/phone/phone run                           # the three phone shapes, about half an hour
tools/phone/phone run --shapes phone-small      # one shape, about 12 minutes
tools/phone/phone run --shapes tablet-16x10     # the tablet shape is not in the default run
tools/phone/phone run --apk <run>/bramble-x86_64-test.apk   # reuse an earlier run's APK
tools/phone/phone shapes                        # the shapes it knows
```

On the Optiplex the emulator parts and the Android export templates are not in the usual
places, so say where they are:

```bash
BRAMBLE_PHONE_SDK=/data/bramble-scout/android-sdk \
BRAMBLE_PHONE_TEMPLATES=/data/bramble-scout/xdg-data/godot/export_templates \
BRAMBLE_PHONE_DIR=/data/weekend/b1/runs \
tools/phone/phone run
```

**What an emulator cannot show:** real touch feel, a real GPU, real speed and sound. The
emulator here draws with software on the CPU: a frame of the game takes one to two seconds, so
frame time, smoothness and how a drag feels mean nothing in these runs. Fingers are not a
scripted pointer: a tap here always lands on the middle of its target. See
`docs/AGENT-BLIND-SPOTS.md`.

## What passes

A shape passes only when all of these hold, and the run exits non-zero otherwise:

1. The game's log has `boot: main scene ready` (`src/main/main.gd`).
2. **A tap on Play opens the recruit screen.** The screen is read from the probe (below), not
   guessed from a picture.
3. **A swipe from a shop card to an empty slot buys it:** the gold goes down.
4. The game is then played, by taps and swipes only, until the game's own result screen is up:
   the log has `phone-probe: screen result` after the ready line.
5. The game logged no problem line: `ERROR`, `WARNING`, `SCRIPT ERROR`, a parse error or a
   crash, the same pattern as `scripts/godot_log.sh`, less the two engine lines in
   [`log_allowlist.txt`](log_allowlist.txt), each with its reason.
6. No screenshot is blank (fewer than 32 colours, or a brightness spread under 3, in a 160 x 90
   copy).
7. Nothing of the run is left running: no emulator and no adb.

`boot: ghost game finished` is **not** used. The game prints that line only for a headless
autoplay run (`src/main/main.gd`, `_headless_autoplay`), which a phone never is; step 4's line
is the probe's, printed when the game's result screen replaces the game.

Three planted breaks prove the checks can fail:

- `--plant no-play-tap`: Play is never tapped; the run must fail at step 2.
- `--plant wrong-tap`: the tap lands beside Play; the run must fail at step 2.
- `--gpu swiftshader_indirect`: this graphics mode draws the game as a blank grey screen; the
  run must fail at steps 5 and 6 (the game logs shader errors, and the first screenshot is
  blank, where the run stops).

Each takes about three minutes with `--shapes phone-small --apk <an earlier run's APK>`.

## How it plays

The game is driven only through the touch screen: `adb shell input tap` and `input swipe`
(Android turns them into real touch events; Godot turns touches into the mouse events the game's
screens read, `emulate_mouse_from_touch`). Each turn it swipes any unit in the hand onto an
empty slot, swipes each shop unit it can afford onto an empty slot, taps the tier button with
gold left over, picks the first option of a Discover, and taps End turn. The first fight is
watched to its end; later ones are skipped with a tap on Skip. It casts no spells, sells
nothing and never refreshes: it is there to reach every screen and finish, not to play well.
The game's seed is fixed (`--seed`, 7 by default), so two runs see the same shop; the ghosts come from
a field made afresh for each build, so the fights differ from build to build.

On the first shape (`--extras`) it also tries what a phone player's other gestures do, and
records each with a screenshot. These are observations in the report, not checks:

- in the first fight, a short tap on a card;
- on turn 2: a short tap on a shop card, a tap on the bare table, a five-second press on another
  card, a spell let go on the bare table and a tap elsewhere to give its target choice up, the
  settings cog, Home and back, turning the phone a quarter at a time, and Android's Back. Back
  quits the app, so the tool then starts it again and plays a new game to the end;
- after the result: a tap on the card browser's search box and letters typed into it, and
  Android's font size setting made larger.

## The probe

The tool cannot see the screen, so the test build carries a probe:
[`phone_probe.gd`](phone_probe.gd), added as an autoload to the tool's scratch copy of the
project and to nothing else. **It only reads.** It never sends input and never changes a node.
It prints `phone-probe: screen <name>` whenever the screen showing changes, and on request
writes one JSON file: the screen, the display, the recruit state (gold, shop, legal actions),
every pointer target, every control that takes a press, every piece of text and every keyword
symbol on a card, with their places. The tool asks by writing a file into the app's own data
folder (`run-as`, which a debug build allows) and reads the answer the same way.

So the APK tested is not byte for byte the one that ships. It differs in three ways, all made
in the scratch copy when the tool runs, none committed:

- the probe autoload (`project.godot`);
- the `Android APK` preset exports `x86_64` only, because the emulator on an Intel machine
  cannot run the shipped ARM libraries (`export_presets.cfg` itself is not touched);
- `command_line/extra_args` carries the seed.

The copy is the working tree as it stands: tracked and untracked files, not ignored ones.
A two-game ghost field is made for it (`tools/league/proof/make_field.sh`), or pass
`--ghost-field`.

## Shapes

| Name | Device | As the game sees it | Stands for |
|---|---|---|---|
| `phone-20x9` | 1080 x 2400 at 420 dpi | 2400 x 1080, 914 x 411 dp | most phones sold since 2020 |
| `phone-16x9` | 1080 x 1920 at 420 dpi | 1920 x 1080, 731 x 411 dp | a 2017 flagship; the game's own shape |
| `phone-small` | 720 x 1280 at 320 dpi | 1280 x 720, 640 x 360 dp | a small phone |
| `tablet-16x10` | 2560 x 1600 at 320 dpi | 2560 x 1600, 1280 x 800 dp | a tablet (not in the default run) |

A dp is 1/160 inch: device pixels x 160 / dpi. An sp is a dp at Android's default font size.
The emulator has no notch or punch-hole camera, so none of the shapes shows what a cutout does.

## Where output goes

Outside Git, in a new folder under `BRAMBLE_PHONE_DIR` (default
`${XDG_STATE_HOME:-~/.local/state}/bramble/phone/`), or `--out`:

```
report.md, report.json      what passed, why anything failed, and the measurements
bramble-x86_64-test.apk     the test APK (about 156 MB)
build/*.log                 import, ghost field and export logs
<shape>/shots/NN-name.jpg   a screenshot per screen reached, and one at a failure
<shape>/probe/name.json     the probe's answer for each of those screens
<shape>/logcat.txt          the game's log on the phone
<shape>/emulator.log        the emulator's own log
<shape>/result.json         this shape's checks, observations and measurements
```

The scratch project copy, its import cache, the ghost field and each emulated phone's disks are
deleted as the run goes: they are rebuilt every time. Nothing else is deleted, so remove old run
folders yourself. A run stopped while it is building keeps its project copy (about 280 MB).

Two things land outside the run's folder, both written by the Android tools themselves: adb
leaves a 50-byte file, `~/.android/adb.<port>`, for each run's own adb server, and the emulator
keeps an empty crash-report folder in `/tmp/android-<user>/`.

## What it cannot be trusted for

- **Feel, speed, sound, a real GPU**, as said at the top.
- **A pass says the screens work by touch, not that they are usable.** The driver always hits
  the middle of a target and never misses. The sizes in the report are what say whether a
  finger could.
- **One short game.** The driver buys and ends turns; it reaches Discover only when the cards
  it buys cause one. Late-game boards, spells, selling, the Compost and aura panels and the past
  boards screen are not reached.
- **Text drawn by a node's own `_draw`** is measured only where the probe knows the node:
  `GlassText`, `Label`, `RichTextLabel`, a card's attack and health, coin prices and keyword
  marks. Text drawn any other way is not in the report.
- **The log allowlist hides its two lines on every shape.**
- **Only this Android version (14) and this emulator.** Older phones, other makers' skins,
  gesture navigation, split screen, a notch, fold or stylus: not run.
- **iPhone:** building for iOS needs a Mac with Xcode; nothing here runs it.

## Needs

Proved on the Optiplex on 5 Dec 2026: the three phone shapes passed twice in a row (28 to 35
minutes a run, the longer ones on a machine busy with other jobs), and each of the three planted
breaks failed. What it found is in
[docs/workstreams/phone/findings.md](../../docs/workstreams/phone/findings.md). It ran with:

- `godot` at the version in `tools/versions.env`, with its Android export template
  (`android_debug.apk`; `scripts/install_export_templates.sh`).
- A JDK 17 (`JAVA_HOME`, default `/usr/lib/jvm/java-17-openjdk-amd64`) and an Android SDK with
  the build-tools and platform in `tools/versions.env` (`ANDROID_HOME`, default
  `/opt/android-sdk`): what any Android export needs.
- An Android SDK with the **emulator 37.3.10**, **platform-tools 37.0.3** and the system image
  **`system-images;android-34;default;x86_64` revision 4** (`BRAMBLE_PHONE_SDK`, default
  `ANDROID_HOME`). Install them with that SDK's `sdkmanager`. These three are not pinned in
  `tools/versions.env`; the tool prints a note when it finds other versions.
- `/dev/kvm` readable and writable by the user (the `kvm` group).
- `cargo` (the Rust version in `tools/versions.env`) for the ghost field, `rsync`, Python 3
  with Pillow.

It needs no display, no sudo and no AVD made beforehand: it writes each phone's configuration
itself. It leaves this machine's own Godot settings alone, with a private settings file for the
export. Each run uses its own adb server on a free port, so it does not disturb another adb.

The emulator takes about 4.5 GB of memory and three to four cores while it runs, one shape at
a time. Like the look tool's games, it is started in its own systemd scope where a user systemd
is available, with memory capped at 8 GB.

**It needs those cores to itself.** On a machine busy with other jobs the emulator slows until
Android puts up "Bramble isn't responding", which takes every touch. The tool answers Wait,
counts the dialog in the report with the host's load, and carries on, but a run under such load
can take several times as long or run out of time. On the Optiplex the emulator's scope sits
outside the T3 agents' shared CPU allowance (`app-t3code.slice`, CPU weight 10), so while a
shape runs it takes CPU ahead of the agents' other jobs.
