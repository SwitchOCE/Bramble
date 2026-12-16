# Bramble sound sources and licences

Fight sounds use [CC0 1.0](https://creativecommons.org/publicdomain/zero/1.0/) recordings and original synthesis. No reference audio from other games is used.

## Card contacts

[Riffle](riffle.wav), [Palm](palm.wav) and [Flick](flick.wav) are three performances of a card striking the table. The game shares these takes across damage weights. Each has a different approach, pressure sound and release. They share a centred low end, six short reflections from 8 to 37 ms and a stereo room that opens after contact.

- **Riffle** starts with sliding cards. The faces flex over leather and a low wood response. Two short, irregular creases fill the middle. A filtered reply follows about 67 ms after contact.
- **Palm** opens directly on leather and a box slap. The card closes over the thud and a short fibre snap releases it. There is no pickup.
- **Flick** pairs two quick slides with a higher deck snap, a catch in a mitt and a short wood knock. A different card edge sounds on the rebound.

The renderer matches the one-second performances to −21 LUFS over a 400 ms window starting 60 ms before contact. At 48 kHz, contact is frame 7,680. Each impact WAV starts at frame 7,440, with a 36-frame fade-in. The optional `riffle_lead.wav` and `flick_lead.wav` contain the first 155 ms and fade out over their final 96 frames. A pickup can play on its own without committing a future hit. After matching, the exposed start of Palm gets a 1.5 dB trim through 35 ms, returning to unity by 80 ms. Levels after splitting can vary slightly from the full performance. The game applies its own gain and pitch in [cues.json](../cues.json).

### Rebuild and verify

Save each high-quality preview below in one directory outside the checkout, named with the Freesound ID and `.mp3` extension. The offline [renderer](../../../tools/sound/card_contact.py) verifies the input hashes before mixing. Run from the checkout root. Omit `--check` to replace the five WAVs. The game needs only the rendered files.

```bash
python3 -B tools/sound/card_contact.py --source /path/to/previews --check
```

The verified render used NumPy 2.5.5, SciPy 1.18.1, pyloudnorm 0.2.0 and SoundFile 0.14.0 with libsndfile 1.2.2. Source cuts and intermediate stems use 24-bit PCM. The script checks loudness, oversampled peak and exact output PCM. Decoder and DSP library versions can affect the last bit.

| Recording and author | CC0 preview file | Used by |
|---|---|---|
| [Playing cards on a wooden table by snuq](https://freesound.org/people/snuq/sounds/564128/) | [564128.mp3](https://cdn.freesound.org/previews/564/564128_398110-hq.mp3) | All three |
| [Crunchy Paper by Breviceps](https://freesound.org/people/Breviceps/sounds/447926/) | [447926.mp3](https://cdn.freesound.org/previews/447/447926_9159316-hq.mp3) | All three |
| [Leather couch impacts by rsellick](https://freesound.org/people/rsellick/sounds/545545/) | [545545.mp3](https://cdn.freesound.org/previews/545/545545_6233742-hq.mp3) | Riffle, Palm |
| [Thumps on a large hollow wooden surface by craigsmith](https://freesound.org/people/craigsmith/sounds/481106/) | [481106.mp3](https://cdn.freesound.org/previews/481/481106_2524442-hq.mp3) | Riffle, Palm |
| [Book dropped on table by Valerie-Vivegnis](https://freesound.org/people/Valerie-Vivegnis/sounds/836521/) | [836521.mp3](https://cdn.freesound.org/previews/836/836521_15375955-hq.mp3) | Riffle |
| [Slapping a medium box by sadlyshoe](https://freesound.org/people/sadlyshoe/sounds/544268/) | [544268.mp3](https://cdn.freesound.org/previews/544/544268_6073184-hq.mp3) | Palm |
| [Paper card crinkling by simosco](https://freesound.org/people/simosco/sounds/235556/) | [235556.mp3](https://cdn.freesound.org/previews/235/235556_4258636-hq.mp3) | Palm |
| [Mitt by 180007](https://freesound.org/people/180007/sounds/445527/) | [445527.mp3](https://cdn.freesound.org/previews/445/445527_8287416-hq.mp3) | Flick |
| [Wood hitting blocks by Sheyvan](https://freesound.org/people/Sheyvan/sounds/521010/) | [521010.mp3](https://cdn.freesound.org/previews/521/521010_3248005-hq.mp3) | Flick |

## Living Grove masters

Run `python tools/sound/grove.py` from the checkout root with NumPy and SciPy. Add `--check` to compare the rendered PCM against the Grove cues without writing it. The generator reads the original Wave 1 and 2 mono mixes from Git commit `9308a3dda9a8702369dd6f0b9a9ff877f3c3d387`. A shallow checkout can use `--source PATH` with that revision's `assets/audio/sfx` directory. No separate sound library or network access is needed for the Grove pass.

Grove masters are 48 kHz stereo 16-bit PCM. The generator adds wood resonances, glass, plucked strings, filtered air and stereo reflections. It measures maximum K-weighted 400 ms loudness and checks peaks at four times the sample rate. The softer falls are takes 02 and 03. The levels in `../cues.json` apply before runtime gain and pitch changes.

The earlier Grove contact bank used five takes per weight. The tables below retain the history of those earlier sounds, including sources still used for other cues. The plucks, summons, blocks, destroys and results retain the PCM of `e4bf6c78`.

| Grove masters | Source mixes used, before synthesis and room reflections |
|---|---|
| `hit_light_*`, `hit_medium_*`, `hit_heavy_*` | Original `hit_medium_*` and `summon_*` recordings. Depending on the contact, the attack and bounce also use `hit_light_*`, `hit_heavy_*`, `hit_blocked_*`, `death_*` or `destroy_*`. |
| `destroy_*` | Corresponding original destroy, `summon_*`, `hit_blocked_01` on take 01 and fragments of `death_*`. |
| `death_*` | Original `death_*`, `hit_medium_*` and `summon_*` recordings, with progressively shorter bounces. |
| `hit_blocked_*`, `trigger_*` | The corresponding original `hit_blocked_*` recording. |
| `summon_*`, `ability_*`, `lift_*` | The corresponding original `summon_*` recording. |
| `fight_win`, `fight_lose`, `fight_tie` | Original `summon_*` recordings supply the pick and board contact. All string and glass notes are synthesized. |

## Original mono layers

The following historical commands rebuild **the original layers** from the full CC0 library. Run them in a separate checkout because they overwrite the shared filenames.

```bash
/data/sound-tools/venv/bin/python tools/sound/generate_hits.py
/data/sound-tools/venv/bin/python tools/sound/generate_wave2.py
```

## CC0 Sample Packs Used

All packs live locally on the Optiplex in `/data/sound-library/` (mirrored verbatim from `/data/sound-library/SOURCES.md`).

| Pack | Source URL | Licence | Verbatim Licence Statement | Date Verified |
|---|---|---|---|---|
| `kenney-impact-sounds` | `https://kenney.nl/assets/impact-sounds` | CC0 1.0 Universal | Page `og:description`: `"Download this package (130 assets) for free, CC0 licensed!"` and page License table: `"Creative Commons CC0"` (`https://creativecommons.org/publicdomain/zero/1.0/`); bundled `License.txt`: `"License: (Creative Commons Zero, CC0) http://creativecommons.org/publicdomain/zero/1.0/ This content is free to use in personal, educational and commercial projects."` | 2026-11-21 |
| `kenney-rpg-audio` | `https://kenney.nl/assets/rpg-audio` | CC0 1.0 Universal | Page `og:description`: `"Download this package (50 assets) for free, CC0 licensed!"` and page License table: `"Creative Commons CC0"` (`https://creativecommons.org/publicdomain/zero/1.0/`); bundled `License.txt`: `"License (Creative Commons Zero, CC0) http://creativecommons.org/publicdomain/zero/1.0/ You may use these assets in personal and commercial projects."` | 2026-11-21 |
| `oga-100-cc0-wood-metal-sfx` | `https://opengameart.org/content/100-cc0-metal-and-wood-sfx` | CC0 1.0 Universal | Page `field-name-field-art-licenses`: `"License(s): CC0"` linking directly to `http://creativecommons.org/publicdomain/zero/1.0/` | 2026-11-21 |
| `oga-10-impactshield-blocks` | `https://opengameart.org/content/10-impactshield-blocks` | CC0 1.0 Universal | Page `field-name-field-art-licenses`: `"License(s): CC0"` linking directly to `http://creativecommons.org/publicdomain/zero/1.0/` | 2026-11-21 |
| `oga-75-cc0-breaking-falling-hit-sfx` | `https://opengameart.org/content/75-cc0-breaking-falling-hit-sfx` | CC0 1.0 Universal | Page `field-name-field-art-licenses`: `"License(s): CC0"` linking directly to `http://creativecommons.org/publicdomain/zero/1.0/` | 2026-11-21 |
| `oga-100-cc0-sfx` | `https://opengameart.org/content/100-cc0-sfx` | CC0 1.0 Universal | Page `field-name-field-art-licenses`: `"License(s): CC0"` linking directly to `http://creativecommons.org/publicdomain/zero/1.0/` | 2026-11-21 |

## Per-file provenance of the original layers

### Wave 1 — Combat Hits (`tools/sound/generate_hits.py`)

| Asset | CC0 Source Samples Used |
|---|---|
| `hit_light_01.wav` | `kenney-impact-sounds/Audio/impactPunch_heavy_003.ogg`, `kenney-rpg-audio/Audio/bookClose.ogg`, `kenney-impact-sounds/Audio/impactWood_heavy_000.ogg`, `oga-100-cc0-wood-metal-sfx/wood_hit_01.ogg` |
| `hit_light_02.wav` | `kenney-impact-sounds/Audio/impactPunch_heavy_000.ogg`, `kenney-rpg-audio/Audio/bookPlace1.ogg`, `kenney-impact-sounds/Audio/impactWood_heavy_001.ogg`, `oga-100-cc0-wood-metal-sfx/wood_hit_02.ogg` |
| `hit_light_03.wav` | `kenney-impact-sounds/Audio/impactPunch_heavy_001.ogg`, `kenney-rpg-audio/Audio/bookPlace2.ogg`, `kenney-impact-sounds/Audio/impactWood_heavy_002.ogg`, `oga-100-cc0-wood-metal-sfx/wood_hit_03.ogg` |
| `hit_light_04.wav` | `kenney-impact-sounds/Audio/impactPunch_heavy_002.ogg`, `kenney-rpg-audio/Audio/bookPlace3.ogg`, `kenney-impact-sounds/Audio/impactWood_heavy_003.ogg`, `oga-100-cc0-wood-metal-sfx/wood_hit_04.ogg` |
| `hit_light_05.wav` | `kenney-impact-sounds/Audio/impactPunch_heavy_004.ogg`, `kenney-rpg-audio/Audio/bookClose.ogg`, `kenney-impact-sounds/Audio/impactWood_heavy_004.ogg`, `oga-100-cc0-wood-metal-sfx/wood_hit_05.ogg` |
| `hit_medium_01.wav` | `kenney-impact-sounds/Audio/impactPunch_heavy_003.ogg`, `kenney-rpg-audio/Audio/bookClose.ogg`, `kenney-impact-sounds/Audio/impactWood_heavy_000.ogg`, `oga-100-cc0-wood-metal-sfx/wood_hit_01.ogg` |
| `hit_medium_02.wav` | `kenney-impact-sounds/Audio/impactPunch_heavy_000.ogg`, `kenney-rpg-audio/Audio/bookPlace1.ogg`, `kenney-impact-sounds/Audio/impactWood_heavy_001.ogg`, `oga-100-cc0-wood-metal-sfx/wood_hit_02.ogg` |
| `hit_medium_03.wav` | `kenney-impact-sounds/Audio/impactPunch_heavy_001.ogg`, `kenney-rpg-audio/Audio/bookPlace2.ogg`, `kenney-impact-sounds/Audio/impactWood_heavy_002.ogg`, `oga-100-cc0-wood-metal-sfx/wood_hit_04.ogg` |
| `hit_medium_04.wav` | `kenney-impact-sounds/Audio/impactPunch_heavy_002.ogg`, `kenney-rpg-audio/Audio/bookPlace3.ogg`, `kenney-impact-sounds/Audio/impactWood_heavy_003.ogg`, `oga-100-cc0-wood-metal-sfx/wood_hit_03.ogg` |
| `hit_medium_05.wav` | `kenney-impact-sounds/Audio/impactPunch_heavy_004.ogg`, `kenney-rpg-audio/Audio/bookClose.ogg`, `kenney-impact-sounds/Audio/impactWood_heavy_004.ogg`, `oga-100-cc0-wood-metal-sfx/wood_hit_05.ogg` |
| `hit_heavy_01.wav` | `kenney-impact-sounds/Audio/impactPunch_heavy_003.ogg`, `kenney-rpg-audio/Audio/bookClose.ogg`, `kenney-impact-sounds/Audio/impactWood_heavy_000.ogg`, `oga-100-cc0-wood-metal-sfx/wood_hit_01.ogg`, `oga-100-cc0-wood-metal-sfx/wood_slam_01.ogg`, `kenney-rpg-audio/Audio/chop.ogg` |
| `hit_heavy_02.wav` | `kenney-impact-sounds/Audio/impactPunch_heavy_004.ogg`, `kenney-rpg-audio/Audio/bookPlace1.ogg`, `kenney-impact-sounds/Audio/impactWood_heavy_001.ogg`, `oga-100-cc0-wood-metal-sfx/wood_hit_02.ogg`, `oga-100-cc0-wood-metal-sfx/wood_slam_02.ogg`, `oga-100-cc0-wood-metal-sfx/wood_breaking_01.ogg` |
| `hit_heavy_03.wav` | `kenney-impact-sounds/Audio/impactPunch_heavy_002.ogg`, `kenney-rpg-audio/Audio/bookPlace2.ogg`, `kenney-impact-sounds/Audio/impactWood_heavy_002.ogg`, `oga-100-cc0-wood-metal-sfx/wood_hit_04.ogg`, `oga-10-impactshield-blocks/impact.1.ogg`, `kenney-rpg-audio/Audio/chop.ogg` |
| `hit_heavy_04.wav` | `kenney-impact-sounds/Audio/impactPunch_heavy_000.ogg`, `kenney-rpg-audio/Audio/bookPlace3.ogg`, `kenney-impact-sounds/Audio/impactWood_heavy_003.ogg`, `oga-100-cc0-wood-metal-sfx/wood_hit_03.ogg`, `oga-100-cc0-wood-metal-sfx/wood_slam_03.ogg`, `oga-10-impactshield-blocks/impact.2.ogg` |
| `hit_heavy_05.wav` | `kenney-impact-sounds/Audio/impactPunch_heavy_001.ogg`, `kenney-rpg-audio/Audio/bookClose.ogg`, `kenney-impact-sounds/Audio/impactWood_heavy_004.ogg`, `oga-100-cc0-wood-metal-sfx/wood_hit_05.ogg`, `oga-10-impactshield-blocks/impact.3.ogg`, `oga-100-cc0-wood-metal-sfx/wood_breaking_01.ogg` |

### Wave 2 — Combat Blocked, Deaths, Destroy, Summon, Triggers & Round Result (`tools/sound/generate_wave2.py`)

| Asset | CC0 Source Samples Used (+ Original Procedural Synthesis) |
|---|---|
| `hit_blocked_01.wav` | `kenney-impact-sounds/Audio/impactPlate_medium_000.ogg`, `kenney-impact-sounds/Audio/impactMetal_light_000.ogg`, `kenney-impact-sounds/Audio/impactGlass_medium_000.ogg` |
| `hit_blocked_02.wav` | `kenney-impact-sounds/Audio/impactPlate_medium_001.ogg`, `kenney-impact-sounds/Audio/impactMetal_light_001.ogg`, `kenney-impact-sounds/Audio/impactGlass_medium_001.ogg` |
| `hit_blocked_03.wav` | `kenney-impact-sounds/Audio/impactPlate_medium_002.ogg`, `kenney-impact-sounds/Audio/impactMetal_light_002.ogg`, `kenney-impact-sounds/Audio/impactGlass_medium_002.ogg` |
| `death_01.wav` | `oga-75-cc0-breaking-falling-hit-sfx/bfh1_wood_breaking_01.ogg`, `oga-75-cc0-breaking-falling-hit-sfx/bfh1_glass_breaking_01.ogg`, `oga-75-cc0-breaking-falling-hit-sfx/bfh1_rock_breaking_01.ogg` |
| `death_02.wav` | `oga-75-cc0-breaking-falling-hit-sfx/bfh1_wood_breaking_02.ogg`, `oga-75-cc0-breaking-falling-hit-sfx/bfh1_glass_breaking_02.ogg`, `oga-75-cc0-breaking-falling-hit-sfx/bfh1_rock_breaking_02.ogg` |
| `death_03.wav` | `oga-75-cc0-breaking-falling-hit-sfx/bfh1_wood_breaking_03.ogg`, `oga-75-cc0-breaking-falling-hit-sfx/bfh1_glass_breaking_03.ogg`, `oga-75-cc0-breaking-falling-hit-sfx/bfh1_rock_breaking_03.ogg` |
| `death_04.wav` | `oga-75-cc0-breaking-falling-hit-sfx/bfh1_wood_breaking_04.ogg`, `oga-75-cc0-breaking-falling-hit-sfx/bfh1_glass_breaking_04.ogg`, `oga-75-cc0-breaking-falling-hit-sfx/bfh1_wood_falling_01.ogg` |
| `destroy_01.wav` | `kenney-impact-sounds/Audio/impactPunch_heavy_004.ogg`, `kenney-impact-sounds/Audio/impactSoft_heavy_000.ogg`, `oga-75-cc0-breaking-falling-hit-sfx/bfh1_glass_breaking_05.ogg`, `oga-100-cc0-wood-metal-sfx/wood_breaking_01.ogg` |
| `destroy_02.wav` | `kenney-impact-sounds/Audio/impactPunch_heavy_002.ogg`, `kenney-impact-sounds/Audio/impactSoft_heavy_001.ogg`, `oga-75-cc0-breaking-falling-hit-sfx/bfh1_glass_breaking_06.ogg`, `oga-100-cc0-wood-metal-sfx/wood_breaking_02.ogg` |
| `summon_01.wav` | `kenney-rpg-audio/Audio/bookPlace1.ogg`, `kenney-rpg-audio/Audio/cloth1.ogg`, `kenney-impact-sounds/Audio/impactPlank_medium_000.ogg` |
| `summon_02.wav` | `kenney-rpg-audio/Audio/bookPlace2.ogg`, `kenney-rpg-audio/Audio/cloth2.ogg`, `kenney-impact-sounds/Audio/impactPlank_medium_001.ogg` |
| `summon_03.wav` | `kenney-rpg-audio/Audio/bookPlace3.ogg`, `kenney-rpg-audio/Audio/bookOpen.ogg`, `kenney-impact-sounds/Audio/impactPlank_medium_002.ogg` |
| `trigger_01.wav` | `oga-100-cc0-sfx/bell_01.ogg`, `kenney-rpg-audio/Audio/bookPlace1.ogg` (+ original stained-glass chime synthesis) |
| `trigger_02.wav` | `oga-100-cc0-sfx/bell_02.ogg`, `kenney-rpg-audio/Audio/bookPlace2.ogg` (+ original stained-glass chime synthesis) |
| `trigger_03.wav` | `oga-100-cc0-sfx/bell_03.ogg`, `kenney-rpg-audio/Audio/bookPlace3.ogg` (+ original stained-glass chime synthesis) |
| `fight_win.wav` | `kenney-impact-sounds/Audio/impactWood_heavy_000.ogg` (+ original woodland harp & stained-glass synthesis) |
| `fight_lose.wav` | `kenney-impact-sounds/Audio/impactSoft_heavy_000.ogg` (+ original woodland harp & stained-glass synthesis) |
| `fight_tie.wav` | `kenney-rpg-audio/Audio/bookPlace1.ogg` (+ original woodland harp & stained-glass synthesis) |
