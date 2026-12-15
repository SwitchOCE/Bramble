# Rose Window · How a fighter gets a place in the glass

15 December 2026 · UI study against playable revision `a4cea49e`

**The most promising experiment was to design the character first and use its pose as the reference for one finished painting.** Draw the lead frame, stats and changing marks in the UI. Keep the isolated character as a source. The final card shows the whole scene painted together.

After comparing these methods the owner said “I think this is a good method” and asked us to “document all of these methods and what we tried and examples”. In the full turn the owner liked the lantern-lit Relic Seeker but found much of the new artwork noisier. The playable table keeps the original catalogue and fits it to the new opening. Use this record to revisit the experiment, especially when a pose needs a different composition. There is no roster-wide repaint planned.

![Relic Seeker as an isolated character, in the neutral aperture and in the unified illustration](examples/process.webp)

## Reproduce one card

For a dry run, download the [original transparent Relic Seeker](examples/relic-seeker-source.png) and open the [staging tool](stage.html) in a browser. Choose **Plain**. The tool should report a top left of (−59, −82.30) and dimensions of 107.77 × 113.50. The exported PNG is the middle picture above. This checks the fit without generating any art.

The [prompt collection](prompts.json) preserves all 19 character briefs, four painting briefs, three dusk variations and the earlier one-piece experiment. The three character-led stages each have a shared paragraph and an entry per subject. The earlier one-piece experiment preserves its common brief. Join the subject text, a blank line and the common text. For a new fighter, write a new subject in the same spirit. The examples are evidence of what worked. The wording, numbers and colours can evolve with the frame.

1. **Find the gesture.** Read the unit in [content](../../../../src/content/). Decide what the player should recognise from across the board. For Relic Seeker, a raised lantern, an apprehensive glance and a trailing cloak tell the story. Generate one full figure on actual transparency with `character.subjects["relic-seeker"]` followed by `character.common`. The input is text alone. Save the original PNG, including alpha. Check the expression, hands, boots, props and silhouette on both dark and light grounds.
2. **Stage the figure.** Open [stage.html](stage.html) locally, choose the transparent PNG and select the space needed for its right-edge marks. Sentry uses the diamonds option. The other three worked examples use Plain. Save the resulting 896 × 1120 stage PNG. The tool runs offline. It fits the actual silhouette and leaves the art uncut. A stray opaque speck can shrink the whole pose, so check the output.
3. **Paint the scene together.** Give the stage PNG as the sole visual reference, with `painting.subjects["relic-seeker"]` followed by `painting.common`. Request an opaque 4∶5 illustration. The empty taupe area identifies where the scene is missing. Ask for the artist to repaint the figure too. Keep its expression, stance, scale and the outline of the opening. Here the lantern is the only light. Its reflection on the monocle, nose and step is what connects the pieces.
4. **Check the light on the board.** Render the painting in the real opening, among neighbouring cards. If the entire card reads as selected, try a quieter setting. For Crab-apple, Sentry and Harvest Piper the dusk pass used the **finished painting** as its sole reference, then `dusk.subjects[id]`, one line break and `dusk.common`. Keep both versions. Dusk is a fresh rendering and can change other details. Relic Seeker already had its own light source.
5. **Keep a comparison.** Save the subject, shared prompts, source, stage, painting, optional alternate and a framed example at play size. Record which copy was chosen and why. A new generation can vary. The same source and fit produce the same staging geometry. The historical examples below travel with this document.

### Geometry used in the trial

At 1920 × 1080 the card is 130 × 220 on 184 px centres. Coordinates below are in card pixels from the centre, positive down. The artwork stops above the Attack and Health panes.

| Part | Construction |
| --- | --- |
| Stage | 896 × 1120, origin (448, 728), 6 stage pixels per card pixel. Surround `#111315`, opening `#938a7c`. |
| Opening with bleed | (0, −114), (69, −74), (69, 35), (0, 57), (−69, 35), (−69, −74). |
| Visible art before lead | (0, −110), (65, −72.47), (65, 32), (0, 53), (−65, 32), (−65, −72.47). |
| Fitting | Trace the first and last pixel with alpha at least 32/255 on each row. Scale uniformly. Keep x between −59 and 59, reducing the right limit to 55 for diamonds or 51 for an action. Keep y between −103 + 0.57735 × abs(x) and 46 − 0.319 × abs(x). |
| Placement | Draw the whole returned painting at (−448/6, −728/6), size 896/6 × 1120/6. Clip to the face. Draw the stat panes and lead over it. The seven finished examples were 1122 × 1402. Use the placement ratios independently of source resolution. |

The four reference placements below give a quick check on the tool. The dimensions describe the entire transparent image in card coordinates. The measured clearance applies to the cutout before repainting. Always check the finished picture again.

| Fighter | Left | Top | Width | Height |
| --- | ---: | ---: | ---: | ---: |
| Sentry | −51 | −98.55 | 121.68 | 141 |
| Crab-apple | −53 | −83.51 | 112.43 | 125.5 |
| Harvest Piper | −55 | −84.40 | 114.75 | 128.5 |
| Relic Seeker | −59 | −82.30 | 107.77 | 113.5 |

## How we got here

### The table changed the shape of the picture

The [November L1 recipe](../card-art-recipe.md) aimed a single scene into a tall 560 × 1000 window. The UI drew the lead and lower corner discs. In December we compared the same crowded shop in three rooms. Chapel kept a central shop, Oak recessed the board, and Canopy moved the shop to the side. The owner liked Oak and the vertical opposition of a centred shop. Rose Window combined those strengths, paired the side windows and moved the standings and turn into the top rail.

![The playable shop and the Chapel, Oak and Canopy studies](examples/tables.webp)

Moving the Guard post to the back row exposed a collision with the lower icons. We compared spacing, a side shield and 132 × 236, 140 × 250 and 148 × 264 faces. Rose Window eventually used a shorter face with a separate stat chevron. The shield and Renown belong to the slot. A fighter can leave them behind.

![Rear Guard post at the same moment with alternative sizes, gaps and shield locations](examples/guard.webp)

### Six ways of treating the illustration

| Trial | What we did | What we learned |
| --- | --- | --- |
| Reuse the tall paintings | Put the previous artwork under the new lead and stat panes. Two early replacements tried the old tall guide. | The new chevron cut through legs. The available art area had changed. |
| Fit a single painting | Paint 19 full figures directly into the shorter opening with quieter backgrounds. The [earlier brief](prompts.json) is under `formerSinglePainting`. Its [grey guide](examples/earlier-guide.png) used the same bleed polygon at 7×, origin (512, 968) on 1024 × 1536. | Feet survived. Asking for restraint across the scene also took energy out of the poses. The owner still preferred the unity of these pictures to the next attempt. |
| Separate figure and setting | Make 19 transparent characters. Draw five families of settings in code, with per-card details. Vary the setting light independently. The comparison opened at 61%. | Stronger character acting. The scenery seldom acknowledged the gesture. Turning the light down did little for an unsupported foot or an unlit stair. |
| Draw around a particular pose | Draw four bespoke vector settings using the exact cutout positions. Compare original colour with 72% saturation, 91% contrast and 96% brightness on the figure. | The specific contact points helped. The figure and its surroundings could still look as though they used different materials. |
| Repaint from the staged figure | Repaint the whole window as one scene, preserving the figure's expression and placement. | One set of seams, shared light and weight. Relic Seeker is the clearest example. The original simpler silhouette still has advantages at small sizes. |
| Compare daylight and dusk | Repaint the three brighter scenes with deeper backgrounds. Leave Relic Seeker unchanged. | Less competition with selection and stat cues. Check the cape against dark green and the lifted foot against the roofs. Keep the daylight option where it reads better. |

![The same offers as the opening, fit and compositing methods changed](examples/change.webp)

[Earlier layered cards](examples/layers.webp) · [Four custom settings without figures](examples/settings.webp) · [Daylight](examples/daylight.webp) · [Dusk](examples/dusk.webp)

### Revisit the vector experiments

Open [the earlier settings](settings.html) locally from this checkout. Its source contains the original drawings. Select Relic Seeker and switch from **Shared scenery** to **Drawn for the pose**. Hide the figure to see where the arch and the light meet. Then show the figure and soften its colours. The brightness slider starts at 61% for the earlier settings and 100% for the later ones. It approximates the old table blend with a dark overlay. The archived pictures above show the actual comparison.

The first set assigned a palette, a sun and a few landmarks to each of 19 fighters. Some shared a reflected landscape. Draw the panes behind the character in card coordinates and add the texture before placing the cutout. For the second set we drew in the larger stage coordinates, marked the sun, branch, stem or lamp directly against the pose, then grew the composition away from that point. Compare the styles with the same frame and silhouette. This is a useful way to try a composition cheaply before painting the final card.

### Four worked examples

Each row compares the shorter single painting, a bespoke vector setting with the softer foreground, and the character-led repaint. The lead and printed stats stay fixed.

**Relic Seeker.** Look for one amber source in the face, arch and stone.

![Relic Seeker with three settings](examples/relic-seeker.webp)

**Crab-apple.** The curve of the cape continues down to the briar that takes his weight.

![Crab-apple with three settings](examples/crab-apple.webp)

**Harvest Piper.** A bent ear of wheat supports one toe. The field moves with the ribbons.

![Harvest Piper with three settings](examples/piper.webp)

**Sentry.** The buildings sit below the saluting wing. Leave clear air around the lifted foot and room for six uses on the right.

![Sentry with three settings](examples/sentry.webp)

### Last check at play size

![Turn seven with the four trial paintings among the original fitted cards](examples/table.webp)

Compare both Relic Seekers, the fourth offer and the slot it could replace. Can you pick out each face and both stats, find the Guard post and read the price without mistaking a bright sky for a selection cue? Check the empty slot, a crowded fight and the hand thumbnail too. The four-card study changed five occupied faces. It establishes a direction to try in play, with no automatic decision about the rest of the catalogue.

The Optiplex originals live under the ignored `.copies/table-look-dec/` directory. The local history runs through `index.html`, `guard.html`, `rose-window.html`, `fitted.html`, `separate-glass.html` and `composition.html`. The cutouts are under `glass/cast/`, the vector drawings in `composition/panes.js`, and the stage and painting masters in `composition/`. These are optional working files. The examples, prompts and staging tool here stand alone.
