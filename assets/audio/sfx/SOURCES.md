# Bramble Sound Sources & Licences

The 39 fight sounds use the **CC0 1.0 Universal (Public Domain)** foley listed below and original synthesis. No reference audio from other games is used.

## Living Grove masters

Run `python tools/sound/grove.py` from the checkout root with NumPy and SciPy. Add `--check` to compare the rendered PCM against the shipped bank without writing it. The generator reads the original Wave 1 and 2 mono mixes from Git commit `9308a3dda9a8702369dd6f0b9a9ff877f3c3d387`. A shallow checkout can use `--source PATH` with that revision's `assets/audio/sfx` directory. No separate sound library or network access is needed for the Grove pass.

All masters are 48 kHz stereo 16-bit PCM. The generator adds wood resonances, glass, plucked strings, filtered air and stereo reflections. It measures maximum K-weighted 400 ms loudness and checks peaks at four times the sample rate. The softer falls are takes 02 and 03. The levels in `../cues.json` apply before runtime gain and pitch changes.

Each contact weight has five takes, from landing squarely to glancing off an edge. The game chooses a family from the damage in both directions and pans gently toward the defender’s slot. Both side buses return to the Sfx limiter. The three weights share the same resonant oak surface and room reflections. The plucks, summons, blocks, destroys and results retain the PCM of `e4bf6c78`.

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
